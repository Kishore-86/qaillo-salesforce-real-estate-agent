/**
 * @description Reusable test data factory for Qaillo Phase 4 Apex unit tests.
 */
@IsTest
public class QailloTestDataFactory {
    private static Integer counter = 1;

    /**
     * @description Builds a Property__c record without inserting it, populating any
     *              org-specific required fields dynamically if present.
     */
    public static Property__c buildProperty(
        String name,
        String city,
        String location,
        String propType,
        Decimal price,
        Integer bedrooms,
        String amenities,
        String status
    ) {
        Map<String, Schema.SObjectField> fieldsMap = Schema.SObjectType.Property__c.fields.getMap();
        Property__c prop = new Property__c(
            Name = name,
            City__c = city,
            Location__c = location,
            Property_Type__c = propType,
            Price__c = price,
            Bedrooms__c = bedrooms,
            Bathrooms__c = bedrooms == null ? 1 : Math.max(1, bedrooms),
            Area_SqFt__c = 1000,
            Amenities__c = amenities,
            Availability_Status__c = status,
            Description__c = 'Test listing for ' + name
        );
        if (fieldsMap.containsKey('Address__c')) prop.put('Address__c', '100 Test Street, ' + (location == null ? 'Chennai' : location));
        if (fieldsMap.containsKey('State__c')) prop.put('State__c', 'Tamil Nadu');
        if (fieldsMap.containsKey('Postal_Code__c')) prop.put('Postal_Code__c', '600001');
        if (fieldsMap.containsKey('Country__c')) prop.put('Country__c', 'India');
        if (fieldsMap.containsKey('Rent__c')) prop.put('Rent__c', 25000);
        return prop;
    }

    /**
     * @description Creates and inserts a Lead + linked Buyer_Profile__c.
     */
    public static Buyer_Profile__c createBuyerProfile(
        String buyerName,
        Decimal budgetMin,
        Decimal budgetMax,
        String city,
        String locations,
        String propType,
        Integer bedrooms,
        String amenities
    ) {
        Integer idx = counter++;
        String uniq = String.valueOf(System.now().getTime()) + '_' + idx;
        Lead ld = new Lead(
            FirstName = 'Test',
            LastName = 'Buyer_' + uniq,
            Company = 'Qaillo Test Co ' + uniq,
            Email = 'buyer_' + uniq + '@qaillotest.example.com',
            Phone = '98400' + String.valueOf(10000 + idx),
            Status = 'Open - Not Contacted'
        );
        Database.DMLOptions dml = new Database.DMLOptions();
        dml.DuplicateRuleHeader.allowSave = true;
        Database.insert(ld, dml);

        Buyer_Profile__c bp = new Buyer_Profile__c(
            Buyer_Name__c = buyerName,
            Lead__c = ld.Id,
            Email__c = ld.Email,
            Phone__c = ld.Phone,
            Budget_Min__c = budgetMin,
            Budget_Max__c = budgetMax,
            Preferred_City__c = city,
            Preferred_Locations__c = locations,
            Property_Type__c = propType,
            Bedrooms_Required__c = bedrooms,
            Preferred_Amenities__c = amenities,
            Purchase_Timeline__c = '1-3 Months',
            Buyer_Status__c = 'Active'
        );
        insert bp;
        return bp;
    }

    /**
     * @description Creates a minimal standard user with Qaillo_Sales_Representative permission set.
     */
    public static User createSalesRepUser() {
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        Integer idx = counter++;
        User u = new User(
            FirstName = 'Qaillo',
            LastName = 'Rep' + idx,
            Email = 'qaillorep' + idx + '@qaillotest.example.com',
            Username = 'qaillorep' + idx + '.' + System.currentTimeMillis() + '@qaillotest.example.com',
            Alias = 'qrep' + idx,
            TimeZoneSidKey = 'Asia/Kolkata',
            LocaleSidKey = 'en_IN',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId = p.Id
        );
        insert u;

        PermissionSet ps = [SELECT Id FROM PermissionSet WHERE Name = 'Qaillo_Sales_Representative' LIMIT 1];
        insert new PermissionSetAssignment(AssigneeId = u.Id, PermissionSetId = ps.Id);
        return u;
    }
}
