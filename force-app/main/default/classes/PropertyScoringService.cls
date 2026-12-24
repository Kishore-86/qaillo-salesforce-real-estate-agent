/**
 * @description Deterministic weighted property scoring service backed by Qaillo_Scoring_Weight__mdt.
 */
public with sharing class PropertyScoringService {
    public static final String CRITERION_BUDGET = 'Budget';
    public static final String CRITERION_LOCATION = 'Location';
    public static final String CRITERION_PROPERTY_TYPE = 'PropertyType';
    public static final String CRITERION_BEDROOMS = 'Bedrooms';
    public static final String CRITERION_AMENITIES = 'Amenities';

    private static final Set<String> REQUIRED_CRITERIA = new Set<String>{
        CRITERION_BUDGET,
        CRITERION_LOCATION,
        CRITERION_PROPERTY_TYPE,
        CRITERION_BEDROOMS,
        CRITERION_AMENITIES
    };

    @TestVisible
    private static List<Qaillo_Scoring_Weight__mdt> testWeightsOverride;

    /**
     * @description Loads and validates active scoring weights from Qaillo_Scoring_Weight__mdt.
     *              Throws QailloValidationException if weights are missing, negative, duplicated,
     *              or do not total 100%.
     * @return Map<String, Decimal> Map of criterion name to percentage weight.
     */
    public static Map<String, Decimal> getValidatedWeights() {
        List<Qaillo_Scoring_Weight__mdt> records = testWeightsOverride != null
            ? testWeightsOverride
            : [
                SELECT Criterion__c, Weight__c, Is_Active__c
                FROM Qaillo_Scoring_Weight__mdt
                WHERE Is_Active__c = true
            ];

        if (records.isEmpty()) {
            throw new QailloValidationException('No active scoring weight metadata records found.');
        }

        Map<String, Decimal> weights = new Map<String, Decimal>();
        Decimal total = 0;

        for (Qaillo_Scoring_Weight__mdt rec : records) {
            if (!rec.Is_Active__c) {
                continue;
            }
            if (String.isBlank(rec.Criterion__c) || rec.Weight__c == null || rec.Weight__c < 0) {
                throw new QailloValidationException('Invalid scoring weight configuration record.');
            }
            String key = rec.Criterion__c.trim();
            if (weights.containsKey(key)) {
                throw new QailloValidationException('Duplicate active scoring criterion: ' + key);
            }
            weights.put(key, rec.Weight__c);
            total += rec.Weight__c;
        }

        for (String requiredKey : REQUIRED_CRITERIA) {
            if (!weights.containsKey(requiredKey)) {
                throw new QailloValidationException('Missing required scoring criterion weight: ' + requiredKey);
            }
        }

        if (Math.abs(total - 100) > 0.01) {
            throw new QailloValidationException(
                'Active scoring weights must total 100%. Current total: ' + total.setScale(2)
            );
        }
        return weights;
    }

    /**
     * @description Calculates a deterministic weighted match score (0-100) for a single property
     *              against buyer requirements. Missing property or buyer values never receive positive points.
     * @param prop PropertySummary record to score.
     * @param req Buyer requirements DTO.
     * @param weights Validated criterion weight map.
     * @return PropertyScoreBreakdown Detailed criterion scores, weighted contributions, and reasons.
     */
    public static PropertyScoreBreakdown scoreProperty(
        PropertySummary prop,
        BuyerRequirementsDTO req,
        Map<String, Decimal> weights
    ) {
        if (prop == null || req == null || weights == null) {
            throw new QailloValidationException('Property, buyer requirements, and weights are required for scoring.');
        }

        PropertyScoreBreakdown breakdown = new PropertyScoreBreakdown();
        breakdown.budgetWeight = weights.get(CRITERION_BUDGET);
        breakdown.locationWeight = weights.get(CRITERION_LOCATION);
        breakdown.propertyTypeWeight = weights.get(CRITERION_PROPERTY_TYPE);
        breakdown.bedroomWeight = weights.get(CRITERION_BEDROOMS);
        breakdown.amenitiesWeight = weights.get(CRITERION_AMENITIES);

        breakdown.budgetScore = scoreBudget(prop, req, breakdown);
        breakdown.locationScore = scoreLocation(prop, req, breakdown);
        breakdown.propertyTypeScore = scorePropertyType(prop, req, breakdown);
        breakdown.bedroomScore = scoreBedrooms(prop, req, breakdown);
        breakdown.amenitiesScore = scoreAmenities(prop, req, breakdown);

        breakdown.budgetWeighted = (breakdown.budgetScore * breakdown.budgetWeight / 100).setScale(2, RoundingMode.HALF_UP);
        breakdown.locationWeighted = (breakdown.locationScore * breakdown.locationWeight / 100).setScale(2, RoundingMode.HALF_UP);
        breakdown.propertyTypeWeighted = (breakdown.propertyTypeScore * breakdown.propertyTypeWeight / 100).setScale(2, RoundingMode.HALF_UP);
        breakdown.bedroomWeighted = (breakdown.bedroomScore * breakdown.bedroomWeight / 100).setScale(2, RoundingMode.HALF_UP);
        breakdown.amenitiesWeighted = (breakdown.amenitiesScore * breakdown.amenitiesWeight / 100).setScale(2, RoundingMode.HALF_UP);

        Decimal rawTotal = breakdown.budgetWeighted +
            breakdown.locationWeighted +
            breakdown.propertyTypeWeighted +
            breakdown.bedroomWeighted +
            breakdown.amenitiesWeighted;

        breakdown.totalScore = Math.max(0, Math.min(100, rawTotal)).setScale(2, RoundingMode.HALF_UP);
        return breakdown;
    }

    private static Decimal scoreBudget(PropertySummary prop, BuyerRequirementsDTO req, PropertyScoreBreakdown b) {
        if (prop.price == null) {
            b.nonMatchingReasons.add('Property price is missing');
            return 0;
        }
        if (req.budgetMax == null && req.budgetMin == null) {
            b.nonMatchingReasons.add('Buyer budget is not specified');
            return 0;
        }
        if (req.budgetMax != null && prop.price > req.budgetMax) {
            b.nonMatchingReasons.add('Exceeds maximum budget');
            return 0;
        }
        if (req.budgetMin != null && prop.price < req.budgetMin) {
            // Within max budget (if any), below preferred minimum: proportional score
            Decimal ratio = (prop.price / req.budgetMin) * 100;
            b.matchingReasons.add('Below minimum budget target (under max budget)');
            return ratio.setScale(2, RoundingMode.HALF_UP);
        }
        b.matchingReasons.add('Within buyer budget');
        return 100;
    }

    private static Decimal scoreLocation(PropertySummary prop, BuyerRequirementsDTO req, PropertyScoreBreakdown b) {
        if (String.isBlank(req.preferredCity) || String.isBlank(prop.city)) {
            b.nonMatchingReasons.add('City information missing');
            return 0;
        }
        if (!prop.city.trim().equalsIgnoreCase(req.preferredCity.trim())) {
            b.nonMatchingReasons.add('City does not match (' + prop.city + ')');
            return 0;
        }
        if (String.isBlank(req.preferredLocations)) {
            b.matchingReasons.add('City matches (' + prop.city + ')');
            return 100;
        }
        if (String.isBlank(prop.location)) {
            b.matchingReasons.add('City matches (' + prop.city + ')');
            b.nonMatchingReasons.add('Property locality is missing');
            return 50;
        }
        String propLoc = prop.location.trim().toLowerCase();
        for (String token : req.preferredLocations.split(',')) {
            String pref = token.trim().toLowerCase();
            if (!String.isBlank(pref) && (propLoc == pref || propLoc.contains(pref))) {
                b.matchingReasons.add('Preferred location matched (' + prop.location + ')');
                return 100;
            }
        }
        b.matchingReasons.add('City matches (' + prop.city + ')');
        b.nonMatchingReasons.add('Locality (' + prop.location + ') not in preferred locations');
        return 50;
    }

    private static Decimal scorePropertyType(PropertySummary prop, BuyerRequirementsDTO req, PropertyScoreBreakdown b) {
        if (String.isBlank(req.propertyType) || String.isBlank(prop.propertyType)) {
            b.nonMatchingReasons.add('Property type missing');
            return 0;
        }
        if (prop.propertyType.trim().equalsIgnoreCase(req.propertyType.trim())) {
            b.matchingReasons.add('Property type matches (' + prop.propertyType + ')');
            return 100;
        }
        b.nonMatchingReasons.add('Property type mismatch (' + prop.propertyType + ')');
        return 0;
    }

    private static Decimal scoreBedrooms(PropertySummary prop, BuyerRequirementsDTO req, PropertyScoreBreakdown b) {
        if (req.bedroomsRequired == null || prop.bedrooms == null) {
            b.nonMatchingReasons.add('Bedroom requirement or count missing');
            return 0;
        }
        if (prop.bedrooms == req.bedroomsRequired) {
            b.matchingReasons.add('Exact ' + prop.bedrooms.intValue() + 'BHK match');
            return 100;
        }
        if (prop.bedrooms > req.bedroomsRequired) {
            b.matchingReasons.add('Exceeds minimum bedrooms (' + prop.bedrooms.intValue() + 'BHK)');
            return 80;
        }
        b.nonMatchingReasons.add('Fewer bedrooms than required (' + prop.bedrooms.intValue() + 'BHK)');
        return 0;
    }

    private static Decimal scoreAmenities(PropertySummary prop, BuyerRequirementsDTO req, PropertyScoreBreakdown b) {
        if (String.isBlank(req.preferredAmenities)) {
            b.nonMatchingReasons.add('No preferred amenities specified');
            return 0;
        }
        if (String.isBlank(prop.amenities)) {
            b.nonMatchingReasons.add('Property amenities missing');
            return 0;
        }

        Set<String> propAmenitySet = new Set<String>();
        for (String a : prop.amenities.split(';')) {
            if (!String.isBlank(a)) {
                propAmenitySet.add(a.trim().toLowerCase());
            }
        }

        List<String> requestedList = new List<String>();
        for (String r : req.preferredAmenities.split(';')) {
            if (!String.isBlank(r)) {
                requestedList.add(r.trim());
            }
        }
        if (requestedList.isEmpty()) {
            return 0;
        }

        Integer matched = 0;
        List<String> matchedNames = new List<String>();
        for (String reqAmenity : requestedList) {
            if (propAmenitySet.contains(reqAmenity.toLowerCase())) {
                matched++;
                matchedNames.add(reqAmenity);
            }
        }

        if (matched > 0) {
            b.matchingReasons.add('Amenities matched: ' + String.join(matchedNames, ', '));
        }
        if (matched < requestedList.size()) {
            b.nonMatchingReasons.add('Matched ' + matched + ' of ' + requestedList.size() + ' requested amenities');
        }
        return ((Decimal.valueOf(matched) / Decimal.valueOf(requestedList.size())) * 100).setScale(2, RoundingMode.HALF_UP);
    }
}
