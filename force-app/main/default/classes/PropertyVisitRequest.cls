/**
 * @description Request DTO for PropertyVisitService operations.
 */
public class PropertyVisitRequest {
    @AuraEnabled public Id visitId;
    @AuraEnabled public Id buyerProfileId;
    @AuraEnabled public Id propertyId;
    @AuraEnabled public Datetime visitDateTime;
    @AuraEnabled public Id assignedRepId;
    @AuraEnabled public String notes;
    @AuraEnabled public String cancellationReason;
}
