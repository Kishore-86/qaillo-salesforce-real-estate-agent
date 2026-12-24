/**
 * @description Service for searching and retrieving Property__c inventory records
 *              with CRUD, FLS, and record-level security enforcement.
 */
public with sharing class PropertySearchService {
    private static final Integer DEFAULT_MAX_RESULTS = 50;
    private static final Integer HARD_MAX_RESULTS = 200;

    /**
     * @description Searches Property__c records matching the supplied filters.
     *              Excludes unavailable properties when onlyAvailable is true (default)
     *              and enforces maxPrice as a strict upper bound.
     * @param request Search filter parameters.
     * @return PropertySearchResult Structured search result with PropertySummary list.
     */
    public static PropertySearchResult searchProperties(PropertySearchRequest request) {
        if (!Schema.sObjectType.Property__c.isAccessible()) {
            throw new QailloPropertyException('Insufficient permissions to read Property records.');
        }

        PropertySearchRequest req = request == null ? new PropertySearchRequest() : request;
        if (req.minPrice != null && req.minPrice < 0) {
            throw new QailloValidationException('Minimum price cannot be negative.');
        }
        if (req.maxPrice != null && req.maxPrice <= 0) {
            throw new QailloValidationException('Maximum price must be greater than zero.');
        }
        if (req.minPrice != null && req.maxPrice != null && req.minPrice > req.maxPrice) {
            throw new QailloValidationException('Minimum price cannot exceed maximum price.');
        }
        if (req.bedrooms != null && req.bedrooms < 0) {
            throw new QailloValidationException('Bedrooms filter cannot be negative.');
        }

        Boolean onlyAvailable = req.onlyAvailable == null ? true : req.onlyAvailable;
        Integer limitSize = req.maxResults == null || req.maxResults <= 0
            ? DEFAULT_MAX_RESULTS
            : Math.min(req.maxResults, HARD_MAX_RESULTS);

        List<String> whereClauses = new List<String>();
        String statusFilter = 'Available';
        if (onlyAvailable) {
            whereClauses.add('Availability_Status__c = :statusFilter');
        }

        String cityFilter = String.isBlank(req.city) ? null : req.city.trim();
        if (cityFilter != null) {
            whereClauses.add('City__c = :cityFilter');
        }

        String locationPattern = String.isBlank(req.location)
            ? null
            : '%' + req.location.trim() + '%';
        if (locationPattern != null) {
            whereClauses.add('Location__c LIKE :locationPattern');
        }

        String typeFilter = String.isBlank(req.propertyType) ? null : req.propertyType.trim();
        if (typeFilter != null) {
            whereClauses.add('Property_Type__c = :typeFilter');
        }

        Integer minBedrooms = req.bedrooms;
        if (minBedrooms != null) {
            whereClauses.add('Bedrooms__c >= :minBedrooms');
        }

        Decimal minPriceFilter = req.minPrice;
        if (minPriceFilter != null) {
            whereClauses.add('Price__c >= :minPriceFilter');
        }

        Decimal maxPriceFilter = req.maxPrice;
        if (maxPriceFilter != null) {
            whereClauses.add('Price__c <= :maxPriceFilter');
        }

        String soql =
            'SELECT Id, Name, Property_Type__c, City__c, Location__c, Price__c, ' +
            'Bedrooms__c, Bathrooms__c, Area_SqFt__c, Amenities__c, Availability_Status__c, Description__c ' +
            'FROM Property__c';
        if (!whereClauses.isEmpty()) {
            soql += ' WHERE ' + String.join(whereClauses, ' AND ');
        }
        soql += ' WITH USER_MODE ORDER BY Price__c ASC, Name ASC LIMIT :limitSize';

        List<Property__c> records = Database.query(soql);

        // Optional in-memory filter for requested amenities (Multi-Select Picklist)
        Set<String> requestedAmenities = normalizeSet(req.amenities);

        PropertySearchResult result = new PropertySearchResult();
        for (Property__c prop : records) {
            if (!requestedAmenities.isEmpty() && !hasAnyMatchingAmenity(prop.Amenities__c, requestedAmenities)) {
                continue;
            }
            result.properties.add(PropertySummary.fromSObject(prop));
        }
        result.totalCount = result.properties.size();
        return result;
    }

    /**
     * @description Retrieves Property__c records by IDs in user mode.
     * @param propertyIds List of Property__c record IDs.
     * @return List<Property__c> Accessible Property__c records.
     */
    public static List<Property__c> getPropertiesByIds(List<Id> propertyIds) {
        if (!Schema.sObjectType.Property__c.isAccessible()) {
            throw new QailloPropertyException('Insufficient permissions to read Property records.');
        }
        if (propertyIds == null || propertyIds.isEmpty()) {
            return new List<Property__c>();
        }
        return [
            SELECT Id, Name, Property_Type__c, City__c, Location__c, Price__c,
                   Bedrooms__c, Bathrooms__c, Area_SqFt__c, Amenities__c,
                   Availability_Status__c, Description__c
            FROM Property__c
            WHERE Id IN :propertyIds
            WITH USER_MODE
            ORDER BY Name ASC
        ];
    }

    private static Set<String> normalizeSet(List<String> values) {
        Set<String> normalized = new Set<String>();
        if (values == null) {
            return normalized;
        }
        for (String val : values) {
            if (!String.isBlank(val)) {
                normalized.add(val.trim().toLowerCase());
            }
        }
        return normalized;
    }

    private static Boolean hasAnyMatchingAmenity(String propertyAmenities, Set<String> requested) {
        if (String.isBlank(propertyAmenities)) {
            return false;
        }
        for (String token : propertyAmenities.split(';')) {
            if (requested.contains(token.trim().toLowerCase())) {
                return true;
            }
        }
        return false;
    }
}
