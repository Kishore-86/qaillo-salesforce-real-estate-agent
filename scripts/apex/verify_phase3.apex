Savepoint sp = Database.setSavepoint();
try {
    // 1. Create valid Property__c (accommodate pre-existing org fields if present)
    Map<String, Schema.SObjectField> propFields = Schema.SObjectType.Property__c.fields.getMap();
    Property__c prop = new Property__c(
        Name = 'Phase3 Verify Apt',
        Property_Type__c = 'Apartment',
        City__c = 'Chennai',
        Location__c = 'Adyar',
        Price__c = 5500000,
        Bedrooms__c = 2,
        Bathrooms__c = 2,
        Area_SqFt__c = 1050,
        Amenities__c = 'Near Schools;Parking',
        Availability_Status__c = 'Available'
    );
    if (propFields.containsKey('Address__c')) prop.put('Address__c', '12 Gandhi Nagar, Adyar');
    if (propFields.containsKey('State__c')) prop.put('State__c', 'Tamil Nadu');
    if (propFields.containsKey('Postal_Code__c')) prop.put('Postal_Code__c', '600020');
    if (propFields.containsKey('Country__c')) prop.put('Country__c', 'India');
    if (propFields.containsKey('Rent__c')) prop.put('Rent__c', 25000);
    insert prop;

    // 2. Create valid Lead + Buyer_Profile__c
    String uniq = String.valueOf(System.now().getTime());
    Lead ld = new Lead(FirstName = 'Qaillo', LastName = 'Verify' + uniq, Company = 'Qaillo Verify Co ' + uniq, Email = 'qaillo.verify.' + uniq + '@example.com', Status = 'Open - Not Contacted');
    insert ld;

    Buyer_Profile__c bp = new Buyer_Profile__c(
        Buyer_Name__c = 'Test Buyer',
        Lead__c = ld.Id,
        Budget_Min__c = 4000000,
        Budget_Max__c = 6000000,
        Preferred_City__c = 'Chennai',
        Property_Type__c = 'Apartment',
        Bedrooms_Required__c = 2,
        Buyer_Status__c = 'Active'
    );
    insert bp;

    // 3. Create valid Property_Interest__c, Property_Visit__c, Property_Feedback__c
    Property_Interest__c interest = new Property_Interest__c(
        Buyer_Profile__c = bp.Id,
        Property__c = prop.Id,
        Match_Score__c = 95.0,
        Interest_Status__c = 'Interested',
        Last_Interaction_Date__c = System.now()
    );
    insert interest;

    Property_Visit__c visit = new Property_Visit__c(
        Buyer_Profile__c = bp.Id,
        Property__c = prop.Id,
        Visit_DateTime__c = System.now().addDays(2),
        Visit_Status__c = 'Scheduled',
        Assigned_Rep__c = UserInfo.getUserId()
    );
    insert visit;

    Property_Feedback__c fb = new Property_Feedback__c(
        Buyer_Profile__c = bp.Id,
        Property__c = prop.Id,
        Property_Visit__c = visit.Id,
        Rating__c = 5,
        Comments__c = 'Great location',
        Interest_Level__c = 'High'
    );
    insert fb;

    // Update check
    bp.Buyer_Status__c = 'Shortlisting';
    update bp;
    Buyer_Profile__c bpRead = [SELECT Id, Buyer_Status__c, Lead__c FROM Buyer_Profile__c WHERE Id = :bp.Id];
    System.assertEquals('Shortlisting', bpRead.Buyer_Status__c);
    System.debug('POSITIVE_CRUD_OK');

    // 4. Negative validation rule checks
    Integer vrPassed = 0;

    try {
        Property__c badPrice = new Property__c(Name = 'Bad Price', Price__c = 0);
        if (propFields.containsKey('Address__c')) badPrice.put('Address__c', 'Test');
        if (propFields.containsKey('State__c')) badPrice.put('State__c', 'TN');
        if (propFields.containsKey('Postal_Code__c')) badPrice.put('Postal_Code__c', '600001');
        if (propFields.containsKey('Country__c')) badPrice.put('Country__c', 'India');
        if (propFields.containsKey('Rent__c')) badPrice.put('Rent__c', 1000);
        insert badPrice;
    } catch (DmlException e) { vrPassed++; System.debug('VR1_OK: ' + e.getMessage()); }

    try {
        insert new Buyer_Profile__c(Buyer_Name__c = 'No Link');
    } catch (DmlException e) { vrPassed++; System.debug('VR2_OK: ' + e.getMessage()); }

    try {
        insert new Buyer_Profile__c(Buyer_Name__c = 'Bad Budget', Lead__c = ld.Id, Budget_Min__c = 7000000, Budget_Max__c = 5000000);
    } catch (DmlException e) { vrPassed++; System.debug('VR3_OK: ' + e.getMessage()); }

    try {
        insert new Property_Visit__c(Buyer_Profile__c = bp.Id, Property__c = prop.Id, Visit_DateTime__c = System.now().addDays(-1));
    } catch (DmlException e) { vrPassed++; System.debug('VR4_OK: ' + e.getMessage()); }

    try {
        visit.Visit_Status__c = 'Cancelled';
        update visit;
    } catch (DmlException e) { vrPassed++; System.debug('VR5_OK: ' + e.getMessage()); }

    try {
        insert new Property_Feedback__c(Buyer_Profile__c = bp.Id, Property__c = prop.Id, Property_Visit__c = visit.Id, Rating__c = 6);
    } catch (DmlException e) { vrPassed++; System.debug('VR6_OK: ' + e.getMessage()); }

    try {
        insert new Property_Interest__c(Buyer_Profile__c = bp.Id, Property__c = prop.Id, Match_Score__c = 105);
    } catch (DmlException e) { vrPassed++; System.debug('VR7_OK: ' + e.getMessage()); }

    // Cross-record feedback integrity check
    Buyer_Profile__c bp2 = new Buyer_Profile__c(Buyer_Name__c = 'Other Buyer', Lead__c = ld.Id);
    insert bp2;
    try {
        insert new Property_Feedback__c(Buyer_Profile__c = bp2.Id, Property__c = prop.Id, Property_Visit__c = visit.Id, Rating__c = 4);
    } catch (DmlException e) { vrPassed++; System.debug('VR8_OK: ' + e.getMessage()); }

    System.debug('VR_PASSED_COUNT=' + vrPassed + '/8');
    System.assertEquals(8, vrPassed, 'Expected all 8 validation rule checks to reject invalid data.');
} finally {
    Database.rollback(sp);
}
