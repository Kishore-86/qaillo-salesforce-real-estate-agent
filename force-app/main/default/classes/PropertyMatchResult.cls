/**
 * @description Ranked property match result combining PropertySummary and PropertyScoreBreakdown.
 */
public class PropertyMatchResult {
    @AuraEnabled public Integer rank;
    @AuraEnabled public PropertySummary property;
    @AuraEnabled public PropertyScoreBreakdown scoreBreakdown;
    @AuraEnabled public Decimal overallScore;
    @AuraEnabled public List<String> reasons;
    @AuraEnabled public List<String> nonMatchingReasons;

    public PropertyMatchResult() {
        this.reasons = new List<String>();
        this.nonMatchingReasons = new List<String>();
        this.overallScore = 0;
    }
}
