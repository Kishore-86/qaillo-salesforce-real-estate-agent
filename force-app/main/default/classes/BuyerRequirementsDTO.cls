/**
 * @description Buyer requirements and profile DTO shared across BuyerProfileService,
 *              PropertyMatchingService, and PropertyRecommendationController.
 */
public class BuyerRequirementsDTO {
    @AuraEnabled public Id buyerProfileId;
    @AuraEnabled public String buyerName;
    @AuraEnabled public Id leadId;
    @AuraEnabled public Id contactId;
    @AuraEnabled public String email;
    @AuraEnabled public String phone;
    @AuraEnabled public Decimal budgetMin;
    @AuraEnabled public Decimal budgetMax;
    @AuraEnabled public String preferredCity;
    @AuraEnabled public String preferredLocations;
    @AuraEnabled public String propertyType;
    @AuraEnabled public Integer bedroomsRequired;
    @AuraEnabled public String preferredAmenities;
    @AuraEnabled public String purchaseTimeline;
    @AuraEnabled public String buyerStatus;

    /**
     * @description Maps a Buyer_Profile__c SObject into a BuyerRequirementsDTO.
     * @param profile Source Buyer_Profile__c record.
     * @return BuyerRequirementsDTO Mapped DTO.
     */
    public static BuyerRequirementsDTO fromSObject(Buyer_Profile__c profile) {
        if (profile == null) {
            return null;
        }
        BuyerRequirementsDTO dto = new BuyerRequirementsDTO();
        dto.buyerProfileId = profile.Id;
        dto.buyerName = profile.Buyer_Name__c;
        dto.leadId = profile.Lead__c;
        dto.contactId = profile.Contact__c;
        dto.email = profile.Email__c;
        dto.phone = profile.Phone__c;
        dto.budgetMin = profile.Budget_Min__c;
        dto.budgetMax = profile.Budget_Max__c;
        dto.preferredCity = profile.Preferred_City__c;
        dto.preferredLocations = profile.Preferred_Locations__c;
        dto.propertyType = profile.Property_Type__c;
        dto.bedroomsRequired = profile.Bedrooms_Required__c == null ? null : profile.Bedrooms_Required__c.intValue();
        dto.preferredAmenities = profile.Preferred_Amenities__c;
        dto.purchaseTimeline = profile.Purchase_Timeline__c;
        dto.buyerStatus = profile.Buyer_Status__c;
        return dto;
    }
}
