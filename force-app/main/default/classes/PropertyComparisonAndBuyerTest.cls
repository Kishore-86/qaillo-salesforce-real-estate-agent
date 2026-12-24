/**
 * @description Unit tests for PropertyComparisonService, BuyerProfileService,
 *              PropertyRecommendationController, and System.runAs() security enforcement.
 */
@IsTest
private class PropertyComparisonAndBuyerTest {
    @IsTest
    static void testPropertyComparisonPositiveAndValidation() {
        List<Property__c> props = new List<Property__c>{
            QailloTestDataFactory.buildProperty('Option A', 'Chennai', 'Adyar', 'Apartment', 5800000, 2, 'Near Schools', 'Available'),
            QailloTestDataFactory.buildProperty('Option B', 'Chennai', 'Velachery', 'Apartment', 5400000, 2, 'Gym', 'Available')
        };
        insert props;

        Test.startTest();
        PropertyComparisonResult res = PropertyRecommendationController.compareProperties(
            new List<Id>{ props[0].Id, props[1].Id }
        );
        Test.stopTest();

        System.assertEquals(true, res.isSuccess);
        System.assertEquals(2, res.properties.size());
        System.assertEquals(false, res.differencesSummary.isEmpty());

        Boolean threw = false;
        try {
            PropertyComparisonService.compareProperties(new List<Id>{ props[0].Id });
        } catch (QailloValidationException e) {
            threw = true;
        }
        System.assertEquals(true, threw, 'Comparing fewer than 2 properties must fail.');

        Boolean threwNotFound = false;
        try {
            // Valid prefix but non-existent IDs
            Id fake1 = Property__c.SObjectType.getDescribe().getKeyPrefix() + '000000000001AAA';
            Id fake2 = Property__c.SObjectType.getDescribe().getKeyPrefix() + '000000000002AAA';
            PropertyComparisonService.compareProperties(new List<Id>{ fake1, fake2 });
        } catch (QailloPropertyException e) {
            threwNotFound = true;
        }
        System.assertEquals(true, threwNotFound, 'Non-existent property IDs must throw QailloPropertyException.');
    }

    @IsTest
    static void testBuyerProfileLookupAndValidation() {
        Buyer_Profile__c bp = QailloTestDataFactory.createBuyerProfile(
            'Karthik',
            7000000,
            9500000,
            'Chennai',
            'Anna Nagar',
            'Apartment',
            3,
            'Metro Access'
        );

        Test.startTest();
        BuyerRequirementsDTO byId = BuyerProfileService.getBuyerProfileById(bp.Id);
        List<BuyerRequirementsDTO> byEmail = BuyerProfileService.findBuyerProfiles(byId.email, null, null);
        List<BuyerRequirementsDTO> byPhone = BuyerProfileService.findBuyerProfiles(null, byId.phone, null);
        List<BuyerRequirementsDTO> byProfileId = BuyerProfileService.findBuyerProfiles(null, null, bp.Id);
        Test.stopTest();

        System.assertEquals('Karthik', byId.buyerName);
        System.assertEquals(1, byEmail.size());
        System.assertEquals(1, byPhone.size());
        System.assertEquals(1, byProfileId.size());

        Boolean threwNoIdentifier = false;
        try {
            BuyerProfileService.findBuyerProfiles(null, null, null);
        } catch (QailloValidationException e) {
            threwNoIdentifier = true;
        }
        System.assertEquals(true, threwNoIdentifier);

        Boolean threwBudget = false;
        try {
            BuyerRequirementsDTO bad = new BuyerRequirementsDTO();
            bad.budgetMin = 9000000;
            bad.budgetMax = 5000000;
            BuyerProfileService.validateBuyerRequirements(bad);
        } catch (QailloValidationException e) {
            threwBudget = true;
        }
        System.assertEquals(true, threwBudget, 'Min > Max budget must fail.');
    }

    @IsTest
    static void testControllerRecommendationsAndSecurityRunAs() {
        User rep = QailloTestDataFactory.createSalesRepUser();
        System.runAs(new User(Id = UserInfo.getUserId())) {
            insert QailloTestDataFactory.buildProperty('Rep Visible Apt', 'Chennai', 'Adyar', 'Apartment', 5600000, 2, 'Near Schools', 'Available');
        }

        System.runAs(rep) {
            Buyer_Profile__c bp = QailloTestDataFactory.createBuyerProfile(
                'Rep Buyer',
                4000000,
                6000000,
                'Chennai',
                'Adyar',
                'Apartment',
                2,
                'Near Schools'
            );

            Test.startTest();
            List<PropertyMatchResult> recs = PropertyRecommendationController.getRecommendationsForBuyer(bp.Id);
            PropertySearchRequest sReq = new PropertySearchRequest();
            sReq.city = 'Chennai';
            PropertySearchResult searchRes = PropertyRecommendationController.searchProperties(sReq);
            Test.stopTest();

            System.assertEquals(1, recs.size());
            System.assertEquals('Rep Visible Apt', recs[0].property.name);
            System.assertEquals(1, searchRes.totalCount);
        }
    }

    @IsTest
    static void testControllerErrorHandling() {
        Boolean threw = false;
        Test.startTest();
        try {
            PropertyRecommendationController.getRecommendationsForBuyer(null);
        } catch (AuraHandledException e) {
            threw = true;
        }
        System.assertEquals(true, threw, 'Controller must wrap getRecommendationsForBuyer errors in AuraHandledException.');

        Boolean threwCompare = false;
        try {
            PropertyRecommendationController.compareProperties(null);
        } catch (AuraHandledException e) {
            threwCompare = true;
        }
        System.assertEquals(true, threwCompare, 'Controller must wrap compareProperties errors in AuraHandledException.');

        Boolean threwSearch = false;
        try {
            PropertySearchRequest badSearch = new PropertySearchRequest();
            badSearch.minPrice = -100;
            PropertyRecommendationController.searchProperties(badSearch);
        } catch (AuraHandledException e) {
            threwSearch = true;
        }
        System.assertEquals(true, threwSearch, 'Controller must wrap searchProperties errors in AuraHandledException.');
        Test.stopTest();
    }
}
