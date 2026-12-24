/**
 * @description Structured search output DTO returned by PropertySearchService.
 */
public class PropertySearchResult {
    @AuraEnabled public Boolean isSuccess;
    @AuraEnabled public String errorMessage;
    @AuraEnabled public Integer totalCount;
    @AuraEnabled public List<PropertySummary> properties;

    public PropertySearchResult() {
        this.isSuccess = true;
        this.totalCount = 0;
        this.properties = new List<PropertySummary>();
    }
}
