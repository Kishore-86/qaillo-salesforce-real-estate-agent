/**
 * @description Transparent per-criterion score breakdown returned by PropertyScoringService.
 */
public class PropertyScoreBreakdown {
    @AuraEnabled public Decimal budgetScore;
    @AuraEnabled public Decimal locationScore;
    @AuraEnabled public Decimal propertyTypeScore;
    @AuraEnabled public Decimal bedroomScore;
    @AuraEnabled public Decimal amenitiesScore;

    @AuraEnabled public Decimal budgetWeight;
    @AuraEnabled public Decimal locationWeight;
    @AuraEnabled public Decimal propertyTypeWeight;
    @AuraEnabled public Decimal bedroomWeight;
    @AuraEnabled public Decimal amenitiesWeight;

    @AuraEnabled public Decimal budgetWeighted;
    @AuraEnabled public Decimal locationWeighted;
    @AuraEnabled public Decimal propertyTypeWeighted;
    @AuraEnabled public Decimal bedroomWeighted;
    @AuraEnabled public Decimal amenitiesWeighted;

    @AuraEnabled public Decimal totalScore;
    @AuraEnabled public List<String> matchingReasons;
    @AuraEnabled public List<String> nonMatchingReasons;

    public PropertyScoreBreakdown() {
        this.budgetScore = 0;
        this.locationScore = 0;
        this.propertyTypeScore = 0;
        this.bedroomScore = 0;
        this.amenitiesScore = 0;
        this.totalScore = 0;
        this.matchingReasons = new List<String>();
        this.nonMatchingReasons = new List<String>();
    }
}
