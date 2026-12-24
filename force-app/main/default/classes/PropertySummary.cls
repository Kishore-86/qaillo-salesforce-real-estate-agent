/**
 * @description Strongly typed property summary DTO for Agentforce and LWC consumption.
 */
public class PropertySummary {
    @AuraEnabled public Id id;
    @AuraEnabled public String name;
    @AuraEnabled public String propertyType;
    @AuraEnabled public String city;
    @AuraEnabled public String location;
    @AuraEnabled public Decimal price;
    @AuraEnabled public Decimal bedrooms;
    @AuraEnabled public Decimal bathrooms;
    @AuraEnabled public Decimal areaSqFt;
    @AuraEnabled public String amenities;
    @AuraEnabled public String availabilityStatus;
    @AuraEnabled public String description;

    /**
     * @description Maps a Property__c SObject into a PropertySummary DTO without inventing missing values.
     * @param prop Source Property__c record.
     * @return PropertySummary Mapped DTO.
     */
    public static PropertySummary fromSObject(Property__c prop) {
        if (prop == null) {
            return null;
        }
        PropertySummary dto = new PropertySummary();
        dto.id = prop.Id;
        dto.name = prop.Name;
        dto.propertyType = prop.Property_Type__c;
        dto.city = prop.City__c;
        dto.location = prop.Location__c;
        dto.price = prop.Price__c;
        dto.bedrooms = prop.Bedrooms__c;
        dto.bathrooms = prop.Bathrooms__c;
        dto.areaSqFt = prop.Area_SqFt__c;
        dto.amenities = prop.Amenities__c;
        dto.availabilityStatus = prop.Availability_Status__c;
        dto.description = prop.Description__c;
        return dto;
    }
}
