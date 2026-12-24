/**
 * @description LWC controller exposing read-only property recommendation, search,
 *              and comparison endpoints for the Qaillo sales workspace.
 */
public with sharing class PropertyRecommendationController {
    /**
     * @description Retrieves ranked property recommendations for a Buyer_Profile__c record.
     * @param buyerProfileId Target Buyer_Profile__c ID.
     * @return List<PropertyMatchResult> Ranked recommendations with score breakdowns.
     */
    @AuraEnabled(cacheable=true)
    public static List<PropertyMatchResult> getRecommendationsForBuyer(Id buyerProfileId) {
        try {
            return PropertyMatchingService.matchBuyerProfile(buyerProfileId);
        } catch (Exception e) {
            AuraHandledException ex = new AuraHandledException(e.getMessage());
            ex.setMessage(e.getMessage());
            throw ex;
        }
    }

    /**
     * @description Compares two to five properties side by side.
     * @param propertyIds List of Property__c record IDs.
     * @return PropertyComparisonResult Structured comparison result.
     */
    @AuraEnabled(cacheable=true)
    public static PropertyComparisonResult compareProperties(List<Id> propertyIds) {
        try {
            return PropertyComparisonService.compareProperties(propertyIds);
        } catch (Exception e) {
            AuraHandledException ex = new AuraHandledException(e.getMessage());
            ex.setMessage(e.getMessage());
            throw ex;
        }
    }

    /**
     * @description Searches available property inventory using filter criteria.
     * @param request PropertySearchRequest DTO.
     * @return PropertySearchResult Matching properties.
     */
    @AuraEnabled(cacheable=true)
    public static PropertySearchResult searchProperties(PropertySearchRequest request) {
        try {
            return PropertySearchService.searchProperties(request);
        } catch (Exception e) {
            AuraHandledException ex = new AuraHandledException(e.getMessage());
            ex.setMessage(e.getMessage());
            throw ex;
        }
    }
}
