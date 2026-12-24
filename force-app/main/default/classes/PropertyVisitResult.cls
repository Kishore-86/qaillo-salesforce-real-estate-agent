/**
 * @description Structured result DTO for PropertyVisitService availability and DML operations.
 */
public class PropertyVisitResult {
    @AuraEnabled public Boolean isSuccess;
    @AuraEnabled public Boolean isAvailable;
    @AuraEnabled public Id visitId;
    @AuraEnabled public String visitStatus;
    @AuraEnabled public Datetime visitDateTime;
    @AuraEnabled public String message;
    @AuraEnabled public List<Datetime> availableSlots;

    public PropertyVisitResult() {
        this.isSuccess = false;
        this.isAvailable = false;
        this.availableSlots = new List<Datetime>();
    }
}
