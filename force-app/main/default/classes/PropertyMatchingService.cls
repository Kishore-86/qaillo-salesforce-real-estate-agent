/**
 * @description Matches buyer requirements against available Property__c inventory,
 *              enforces strict budget/availability gates, and ranks results deterministically.
 */
public with sharing class PropertyMatchingService {
    /**
     * @description Matches an existing Buyer_Profile__c record against available properties.
     * @param buyerProfileId Salesforce ID of Buyer_Profile__c.
     * @return List<PropertyMatchResult> Ranked property match results.
     */
    public static List<PropertyMatchResult> matchBuyerProfile(Id buyerProfileId) {
        BuyerRequirementsDTO req = BuyerProfileService.getBuyerProfileById(buyerProfileId);
        return matchRequirements(req);
    }

    /**
     * @description Matches validated buyer requirements against available properties.
     *              Excludes unavailable properties and properties above budgetMax.
     * @param req Validated BuyerRequirementsDTO.
     * @return List<PropertyMatchResult> Ranked property match results.
     */
    public static List<PropertyMatchResult> matchRequirements(BuyerRequirementsDTO req) {
        BuyerProfileService.validateBuyerRequirements(req);
        Map<String, Decimal> weights = PropertyScoringService.getValidatedWeights();

        PropertySearchRequest searchReq = new PropertySearchRequest();
        searchReq.city = req.preferredCity;
        searchReq.maxPrice = req.budgetMax;
        searchReq.onlyAvailable = true;
        searchReq.maxResults = 100;

        PropertySearchResult searchResult = PropertySearchService.searchProperties(searchReq);
        if (searchResult.properties.isEmpty()) {
            return new List<PropertyMatchResult>();
        }

        List<MatchSortWrapper> wrappers = new List<MatchSortWrapper>();
        for (PropertySummary prop : searchResult.properties) {
            if (prop.availabilityStatus != 'Available') {
                continue;
            }
            if (req.budgetMax != null && prop.price != null && prop.price > req.budgetMax) {
                continue;
            }
            PropertyScoreBreakdown breakdown = PropertyScoringService.scoreProperty(prop, req, weights);
            PropertyMatchResult matchRes = new PropertyMatchResult();
            matchRes.property = prop;
            matchRes.scoreBreakdown = breakdown;
            matchRes.overallScore = breakdown.totalScore;
            matchRes.reasons = breakdown.matchingReasons;
            matchRes.nonMatchingReasons = breakdown.nonMatchingReasons;
            wrappers.add(new MatchSortWrapper(matchRes));
        }

        wrappers.sort();

        List<PropertyMatchResult> ranked = new List<PropertyMatchResult>();
        Integer rankNum = 1;
        for (MatchSortWrapper w : wrappers) {
            w.result.rank = rankNum++;
            ranked.add(w.result);
        }
        return ranked;
    }

    /**
     * @description Deterministic comparator: highest score first, then lowest price, then Name ASC.
     */
    private class MatchSortWrapper implements Comparable {
        public PropertyMatchResult result;

        public MatchSortWrapper(PropertyMatchResult result) {
            this.result = result;
        }

        public Integer compareTo(Object otherObj) {
            MatchSortWrapper other = (MatchSortWrapper) otherObj;
            Decimal s1 = this.result.overallScore == null ? 0 : this.result.overallScore;
            Decimal s2 = other.result.overallScore == null ? 0 : other.result.overallScore;
            if (s1 != s2) {
                return s1 > s2 ? -1 : 1;
            }
            Decimal p1 = this.result.property.price == null ? 999999999999.0 : this.result.property.price;
            Decimal p2 = other.result.property.price == null ? 999999999999.0 : other.result.property.price;
            if (p1 != p2) {
                return p1 < p2 ? -1 : 1;
            }
            String n1 = this.result.property.name == null ? '' : this.result.property.name;
            String n2 = other.result.property.name == null ? '' : other.result.property.name;
            return n1.compareTo(n2);
        }
    }
}
