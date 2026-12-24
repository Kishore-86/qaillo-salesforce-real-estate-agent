/**
 * @description Service for side-by-side comparison of selected Property__c records
 *              using actual Salesforce inventory data without inventing missing values.
 */
public with sharing class PropertyComparisonService {
    private static final Integer MIN_COMPARE_COUNT = 2;
    private static final Integer MAX_COMPARE_COUNT = 5;

    /**
     * @description Compares between 2 and 5 properties by ID.
     * @param propertyIds List of Property__c record IDs.
     * @return PropertyComparisonResult Structured comparison result and factual differences.
     */
    public static PropertyComparisonResult compareProperties(List<Id> propertyIds) {
        if (propertyIds == null) {
            throw new QailloValidationException('Property IDs are required for comparison.');
        }

        List<Id> uniqueIds = new List<Id>();
        Set<Id> seen = new Set<Id>();
        for (Id pid : propertyIds) {
            if (pid != null && !seen.contains(pid)) {
                seen.add(pid);
                uniqueIds.add(pid);
            }
        }

        if (uniqueIds.size() < MIN_COMPARE_COUNT) {
            throw new QailloValidationException('Select at least 2 distinct properties to compare.');
        }
        if (uniqueIds.size() > MAX_COMPARE_COUNT) {
            throw new QailloValidationException('Cannot compare more than ' + MAX_COMPARE_COUNT + ' properties at once.');
        }

        List<Property__c> records = PropertySearchService.getPropertiesByIds(uniqueIds);
        if (records.size() < MIN_COMPARE_COUNT) {
            throw new QailloPropertyException('Fewer than 2 accessible properties were found for comparison.');
        }

        PropertyComparisonResult result = new PropertyComparisonResult();
        Decimal minPrice;
        Decimal maxPrice;
        Decimal minArea;
        Decimal maxArea;
        Set<String> statuses = new Set<String>();

        for (Property__c prop : records) {
            PropertySummary summary = PropertySummary.fromSObject(prop);
            result.properties.add(summary);

            if (prop.Price__c != null) {
                minPrice = (minPrice == null || prop.Price__c < minPrice) ? prop.Price__c : minPrice;
                maxPrice = (maxPrice == null || prop.Price__c > maxPrice) ? prop.Price__c : maxPrice;
            }
            if (prop.Area_SqFt__c != null) {
                minArea = (minArea == null || prop.Area_SqFt__c < minArea) ? prop.Area_SqFt__c : minArea;
                maxArea = (maxArea == null || prop.Area_SqFt__c > maxArea) ? prop.Area_SqFt__c : maxArea;
            }
            if (!String.isBlank(prop.Availability_Status__c)) {
                statuses.add(prop.Availability_Status__c);
            }
        }

        if (minPrice != null && maxPrice != null) {
            result.differencesSummary.add('Price range: ' + minPrice.setScale(0) + ' to ' + maxPrice.setScale(0));
        }
        if (minArea != null && maxArea != null) {
            result.differencesSummary.add('Area range (Sq Ft): ' + minArea.setScale(0) + ' to ' + maxArea.setScale(0));
        }
        if (!statuses.isEmpty()) {
            result.differencesSummary.add('Availability statuses: ' + String.join(new List<String>(statuses), ', '));
        }
        return result;
    }
}
