/**
 * @description Unit tests for PropertySearchService, PropertyScoringService, and PropertyMatchingService.
 */
@IsTest
private class PropertySearchAndScoringTest {
    @IsTest
    static void testSearchFiltersAndStrictExclusions() {
        List<Property__c> props = new List<Property__c>{
            QailloTestDataFactory.buildProperty('Adyar 2BHK', 'Chennai', 'Adyar', 'Apartment', 5800000, 2, 'Near Schools;Parking', 'Available'),
            QailloTestDataFactory.buildProperty('Velachery 2BHK', 'Chennai', 'Velachery', 'Apartment', 5400000, 2, 'Near Schools;Gym', 'Available'),
            QailloTestDataFactory.buildProperty('Over Budget 2BHK', 'Chennai', 'Perungudi', 'Apartment', 6500000, 2, 'Near Schools', 'Available'),
            QailloTestDataFactory.buildProperty('Sold 2BHK', 'Chennai', 'Adyar', 'Apartment', 5000000, 2, 'Near Schools', 'Sold'),
            QailloTestDataFactory.buildProperty('Villa 4BHK', 'Chennai', 'ECR', 'Villa', 20000000, 4, 'Swimming Pool', 'Available')
        };
        insert props;

        PropertySearchRequest req = new PropertySearchRequest();
        req.city = 'Chennai';
        req.propertyType = 'Apartment';
        req.bedrooms = 2;
        req.maxPrice = 6000000;
        req.amenities = new List<String>{ 'Near Schools' };

        Test.startTest();
        PropertySearchResult res = PropertySearchService.searchProperties(req);
        Test.stopTest();

        System.assertEquals(true, res.isSuccess);
        System.assertEquals(2, res.totalCount, 'Should exclude Sold and Over-Budget listings.');
        System.assertEquals('Velachery 2BHK', res.properties[0].name, 'Ordered by Price ASC.');
        System.assertEquals('Adyar 2BHK', res.properties[1].name);
    }

    @IsTest
    static void testSearchNoResultsAndInvalidFilters() {
        PropertySearchRequest req = new PropertySearchRequest();
        req.city = 'NonExistentCity';

        Test.startTest();
        PropertySearchResult emptyRes = PropertySearchService.searchProperties(req);
        Test.stopTest();
        System.assertEquals(0, emptyRes.totalCount);

        Boolean threw = false;
        try {
            PropertySearchRequest bad = new PropertySearchRequest();
            bad.minPrice = 7000000;
            bad.maxPrice = 5000000;
            PropertySearchService.searchProperties(bad);
        } catch (QailloValidationException e) {
            threw = true;
        }
        System.assertEquals(true, threw, 'Min > Max price should throw QailloValidationException.');
    }

    @IsTest
    static void testMatchingAndScoringCanonicalScenario() {
        insert new List<Property__c>{
            QailloTestDataFactory.buildProperty('Perfect Match', 'Chennai', 'Adyar', 'Apartment', 5800000, 2, 'Near Schools;Parking', 'Available'),
            QailloTestDataFactory.buildProperty('Partial Match', 'Chennai', 'OMR', 'Apartment', 5600000, 2, 'Gym', 'Available'),
            QailloTestDataFactory.buildProperty('Missing Data', 'Chennai', null, null, 5500000, null, null, 'Available'),
            QailloTestDataFactory.buildProperty('Over Budget', 'Chennai', 'Adyar', 'Apartment', 6200000, 2, 'Near Schools;Parking', 'Available')
        };

        Buyer_Profile__c bp = QailloTestDataFactory.createBuyerProfile(
            'Ananya',
            4500000,
            6000000,
            'Chennai',
            'Adyar, Velachery',
            'Apartment',
            2,
            'Near Schools;Parking'
        );

        Test.startTest();
        List<PropertyMatchResult> matches = PropertyMatchingService.matchBuyerProfile(bp.Id);
        Test.stopTest();

        System.assertEquals(3, matches.size(), 'Over-budget property must be excluded.');
        System.assertEquals('Perfect Match', matches[0].property.name);
        System.assertEquals(100.00, matches[0].overallScore, 'All 5 criteria matched 100%.');
        System.assertEquals(1, matches[0].rank);

        System.assertEquals('Partial Match', matches[1].property.name);
        System.assert(matches[1].overallScore < 100 && matches[1].overallScore > matches[2].overallScore);

        System.assertEquals('Missing Data', matches[2].property.name);
        System.assertEquals(42.50, matches[2].overallScore, 'Only Budget (30%) + City-only Location (12.5%) should score.');
    }

    @IsTest
    static void testTieBreakingAndBulk200Properties() {
        List<Property__c> bulkProps = new List<Property__c>();
        for (Integer i = 1; i <= 200; i++) {
            bulkProps.add(
                QailloTestDataFactory.buildProperty(
                    'Bulk Apt ' + String.valueOf(i).leftPad(3, '0'),
                    'Chennai',
                    'Adyar',
                    'Apartment',
                    5000000 + (i * 1000),
                    2,
                    'Near Schools',
                    'Available'
                )
            );
        }
        insert bulkProps;

        BuyerRequirementsDTO req = new BuyerRequirementsDTO();
        req.budgetMin = 4000000;
        req.budgetMax = 6000000;
        req.preferredCity = 'Chennai';
        req.preferredLocations = 'Adyar';
        req.propertyType = 'Apartment';
        req.bedroomsRequired = 2;
        req.preferredAmenities = 'Near Schools';

        Test.startTest();
        List<PropertyMatchResult> results = PropertyMatchingService.matchRequirements(req);
        Test.stopTest();

        System.assertEquals(100, results.size(), 'Matching search caps at 100 results cleanly.');
        System.assertEquals('Bulk Apt 001', results[0].property.name, 'Tie-breaker should pick lowest price first.');
    }

    @IsTest
    static void testInvalidScoringWeightConfiguration() {
        PropertyScoringService.testWeightsOverride = new List<Qaillo_Scoring_Weight__mdt>{
            new Qaillo_Scoring_Weight__mdt(Criterion__c = 'Budget', Weight__c = 50, Is_Active__c = true),
            new Qaillo_Scoring_Weight__mdt(Criterion__c = 'Location', Weight__c = 20, Is_Active__c = true),
            new Qaillo_Scoring_Weight__mdt(Criterion__c = 'PropertyType', Weight__c = 10, Is_Active__c = true),
            new Qaillo_Scoring_Weight__mdt(Criterion__c = 'Bedrooms', Weight__c = 10, Is_Active__c = true),
            new Qaillo_Scoring_Weight__mdt(Criterion__c = 'Amenities', Weight__c = 5, Is_Active__c = true)
        };

        Boolean threw = false;
        Test.startTest();
        try {
            PropertyScoringService.getValidatedWeights();
        } catch (QailloValidationException e) {
            threw = true;
            System.assert(e.getMessage().contains('100%'));
        }
        Test.stopTest();
        PropertyScoringService.testWeightsOverride = null;

        System.assertEquals(true, threw, 'Weights not summing to 100% must throw QailloValidationException.');
    }
}
