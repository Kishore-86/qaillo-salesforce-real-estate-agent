/**
 * @description Structured side-by-side comparison result returned by PropertyComparisonService.
 */
public class PropertyComparisonResult {
    @AuraEnabled public Boolean isSuccess;
    @AuraEnabled public String errorMessage;
    @AuraEnabled public List<PropertySummary> properties;
    @AuraEnabled public List<String> differencesSummary;

    public PropertyComparisonResult() {
        this.isSuccess = true;
        this.properties = new List<PropertySummary>();
        this.differencesSummary = new List<String>();
    }
}
