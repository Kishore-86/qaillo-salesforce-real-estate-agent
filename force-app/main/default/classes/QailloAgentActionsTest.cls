/**
 * @description Comprehensive unit tests for all Phase 7 Agentforce @InvocableMethod wrappers
 *              and Qaillo_UpdatePropertyInterest Flow.
 */
@IsTest
private class QailloAgentActionsTest {
    @IsTest
    static void testFindBuyerProfileAction() {
        Buyer_Profile__c bp = QailloTestDataFactory.createBuyerProfile(
            'Ananya',
            4500000,
            6000000,
            'Chennai',
            'Adyar',
            'Apartment',
            2,
            'Near Schools'
        );

        // 1. Unique match by email
        QailloFindBuyerProfileAction.Request req1 = new QailloFindBuyerProfileAction.Request();
        req1.email = bp.Email__c;

        // 2. Match by Lead ID
        QailloFindBuyerProfileAction.Request req2 = new QailloFindBuyerProfileAction.Request();
        req2.buyerId = String.valueOf(bp.Lead__c);

        // 3. No match
        QailloFindBuyerProfileAction.Request req3 = new QailloFindBuyerProfileAction.Request();
        req3.email = 'nobody@qaillotest.example.com';

        // 4. Missing input & invalid ID
        QailloFindBuyerProfileAction.Request req4 = new QailloFindBuyerProfileAction.Request();
        QailloFindBuyerProfileAction.Request req5 = new QailloFindBuyerProfileAction.Request();
        req5.buyerId = 'invalid-id';

        Test.startTest();
        List<QailloFindBuyerProfileAction.Response> res = QailloFindBuyerProfileAction.findBuyerProfile(
            new List<QailloFindBuyerProfileAction.Request>{ req1, req2, req3, req4, req5 }
        );
        Test.stopTest();

        System.assertEquals(true, res[0].buyerFound);
        System.assertEquals(String.valueOf(bp.Id), res[0].buyerProfileId);
        System.assertEquals(true, res[1].buyerFound);
        System.assertEquals(false, res[2].buyerFound);
        System.assertEquals(true, res[2].success);
        System.assertEquals(false, res[3].success);
        System.assertEquals(false, res[4].success);
    }

    @IsTest
    static void testPropertyActionsSearchMatchCompareDetails() {
        Property__c p1 = QailloTestDataFactory.buildProperty('Adyar Apt', 'Chennai', 'Adyar', 'Apartment', 5800000, 2, 'Near Schools;Parking', 'Available');
        Property__c p2 = QailloTestDataFactory.buildProperty('Velachery Apt', 'Chennai', 'Velachery', 'Apartment', 5400000, 2, 'Near Schools', 'Available');
        Property__c p3 = QailloTestDataFactory.buildProperty('Sold Apt', 'Chennai', 'Adyar', 'Apartment', 5000000, 2, 'Near Schools', 'Sold');
        insert new List<Property__c>{ p1, p2, p3 };

        Buyer_Profile__c bp = QailloTestDataFactory.createBuyerProfile('Ananya', 4500000, 6000000, 'Chennai', 'Adyar', 'Apartment', 2, 'Near Schools');

        Test.startTest();
        // Search
        QailloSearchPropertiesAction.Request sReq = new QailloSearchPropertiesAction.Request();
        sReq.city = 'Chennai';
        sReq.maximumBudget = 6000000;
        List<QailloSearchPropertiesAction.Response> sRes = QailloSearchPropertiesAction.searchProperties(
            new List<QailloSearchPropertiesAction.Request>{ sReq }
        );
        System.assertEquals(true, sRes[0].propertiesFound);
        System.assertEquals(2, sRes[0].resultCount);

        // Match
        QailloMatchPropertiesAction.Request mReq = new QailloMatchPropertiesAction.Request();
        mReq.buyerProfileId = String.valueOf(bp.Id);
        List<QailloMatchPropertiesAction.Response> mRes = QailloMatchPropertiesAction.matchProperties(
            new List<QailloMatchPropertiesAction.Request>{ mReq }
        );
        System.assertEquals(true, mRes[0].success);
        System.assertEquals(2, mRes[0].recommendationCount);

        // Compare (positive & negative)
        QailloComparePropertiesAction.Request cReq = new QailloComparePropertiesAction.Request();
        cReq.propertyIds = new List<String>{ String.valueOf(p1.Id), String.valueOf(p2.Id) };
        QailloComparePropertiesAction.Request cBad = new QailloComparePropertiesAction.Request();
        cBad.propertyIds = new List<String>{ String.valueOf(p1.Id) };
        List<QailloComparePropertiesAction.Response> cRes = QailloComparePropertiesAction.compareProperties(
            new List<QailloComparePropertiesAction.Request>{ cReq, cBad }
        );
        System.assertEquals(true, cRes[0].success);
        System.assertEquals(false, cRes[1].success);

        // Details (positive & negative)
        QailloGetPropertyDetailsAction.Request dReq = new QailloGetPropertyDetailsAction.Request();
        dReq.propertyId = String.valueOf(p1.Id);
        QailloGetPropertyDetailsAction.Request dBad = new QailloGetPropertyDetailsAction.Request();
        dBad.propertyId = 'bad-id';
        List<QailloGetPropertyDetailsAction.Response> dRes = QailloGetPropertyDetailsAction.getPropertyDetails(
            new List<QailloGetPropertyDetailsAction.Request>{ dReq, dBad }
        );
        System.assertEquals(true, dRes[0].success);
        System.assertEquals(false, dRes[1].success);
        Test.stopTest();
    }

    @IsTest
    static void testCheckVisitAvailabilityAndActivityAndSummaryAndUpdateInterest() {
        Property__c prop = QailloTestDataFactory.buildProperty('Activity Apt', 'Chennai', 'Adyar', 'Apartment', 5800000, 2, 'Near Schools', 'Available');
        insert prop;
        Buyer_Profile__c bp = QailloTestDataFactory.createBuyerProfile('Ananya', 4500000, 6000000, 'Chennai', 'Adyar', 'Apartment', 2, 'Near Schools');
        Buyer_Profile__c emptyBp = QailloTestDataFactory.createBuyerProfile('Empty Buyer', 4000000, 5000000, 'Chennai', 'Porur', 'Apartment', 2, null);

        Property_Interest__c interest = new Property_Interest__c(
            Buyer_Profile__c = bp.Id,
            Property__c = prop.Id,
            Match_Score__c = 95,
            Interest_Status__c = 'Interested',
            Last_Interaction_Date__c = System.now()
        );
        insert interest;

        Datetime futureSlot = System.now().addDays(2);

        Test.startTest();
        // Check Visit Availability
        QailloCheckVisitAvailabilityAction.Request vReq = new QailloCheckVisitAvailabilityAction.Request();
        vReq.propertyId = String.valueOf(prop.Id);
        vReq.requestedDateTime = futureSlot;
        List<QailloCheckVisitAvailabilityAction.Response> vRes = QailloCheckVisitAvailabilityAction.checkAvailability(
            new List<QailloCheckVisitAvailabilityAction.Request>{ vReq }
        );
        System.assertEquals(true, vRes[0].success);
        System.assertEquals(true, vRes[0].isAvailable);

        // Update Property Interest Flow (Positive + Withdrawn transition block)
        Flow.Interview updOk = Flow.Interview.createInterview(
            'Qaillo_UpdatePropertyInterest',
            new Map<String, Object>{
                'inInterestId' => String.valueOf(interest.Id),
                'inNewStatus' => 'Shortlisted'
            }
        );
        updOk.start();
        System.assertEquals(true, (Boolean) updOk.getVariableValue('outSuccess'));

        Flow.Interview updWithdraw = Flow.Interview.createInterview(
            'Qaillo_UpdatePropertyInterest',
            new Map<String, Object>{
                'inInterestId' => String.valueOf(interest.Id),
                'inNewStatus' => 'Withdrawn'
            }
        );
        updWithdraw.start();
        System.assertEquals(true, (Boolean) updWithdraw.getVariableValue('outSuccess'));

        Flow.Interview updReopen = Flow.Interview.createInterview(
            'Qaillo_UpdatePropertyInterest',
            new Map<String, Object>{
                'inInterestId' => String.valueOf(interest.Id),
                'inNewStatus' => 'Shortlisted'
            }
        );
        updReopen.start();
        System.assertEquals(false, (Boolean) updReopen.getVariableValue('outSuccess'));
        System.assertEquals('INVALID_TRANSITION', (String) updReopen.getVariableValue('outErrorCode'));

        // Get Buyer Activity (single-buyer & org-wide active interests) & Journey Summary
        QailloGetBuyerActivityAction.Request aReq = new QailloGetBuyerActivityAction.Request();
        aReq.buyerProfileId = String.valueOf(bp.Id);
        QailloGetBuyerActivityAction.Request orgInterestsReq = new QailloGetBuyerActivityAction.Request();
        List<QailloGetBuyerActivityAction.Response> aRes = QailloGetBuyerActivityAction.getBuyerActivity(
            new List<QailloGetBuyerActivityAction.Request>{ aReq, orgInterestsReq }
        );
        System.assertEquals(true, aRes[0].success);
        System.assertEquals(true, aRes[1].success);
        System.assertNotEquals(null, aRes[1].propertyInterests);

        QailloGetBuyerJourneySummaryAction.Request jReq1 = new QailloGetBuyerJourneySummaryAction.Request();
        jReq1.buyerProfileId = String.valueOf(bp.Id);
        QailloGetBuyerJourneySummaryAction.Request jReq2 = new QailloGetBuyerJourneySummaryAction.Request();
        jReq2.buyerProfileId = String.valueOf(emptyBp.Id);
        List<QailloGetBuyerJourneySummaryAction.Response> jRes = QailloGetBuyerJourneySummaryAction.getJourneySummary(
            new List<QailloGetBuyerJourneySummaryAction.Request>{ jReq1, jReq2 }
        );
        Test.stopTest();

        System.assertEquals(true, jRes[0].success);
        System.assertEquals(true, jRes[1].success);

        // Verify org-wide active Property_Interest__c retrieval returns stored score & status
        Buyer_Profile__c bpInt = QailloTestDataFactory.createBuyerProfile('Interest Buyer', 4000000, 6000000, 'Chennai', 'Adyar', 'Apartment', 2, 'Near Schools');
        Property__c propInt = QailloTestDataFactory.buildProperty('Interest Prop', 'Chennai', 'Adyar', 'Apartment', 5000000, 2, 'Near Schools', 'Available');
        insert propInt;
        insert new Property_Interest__c(
            Buyer_Profile__c = bpInt.Id, Property__c = propInt.Id, Match_Score__c = 88, Interest_Status__c = 'Shortlisted'
        );
        QailloGetBuyerActivityAction.Response activeIntRes = QailloGetBuyerActivityAction.getBuyerActivity(
            new List<QailloGetBuyerActivityAction.Request>{ new QailloGetBuyerActivityAction.Request() }
        )[0];
        System.assertEquals(true, activeIntRes.success);
        System.assert(activeIntRes.propertyInterests.contains('Shortlisted'));
        System.assert(activeIntRes.propertyInterests.contains('88'));
    }

    @IsTest
    static void testWrapperNegativeBoundaries() {
        Test.startTest();
        // Journey Summary negative
        QailloGetBuyerJourneySummaryAction.Request jNull = new QailloGetBuyerJourneySummaryAction.Request();
        QailloGetBuyerJourneySummaryAction.Request jBad = new QailloGetBuyerJourneySummaryAction.Request();
        jBad.buyerProfileId = 'bad-id';
        List<QailloGetBuyerJourneySummaryAction.Response> jRes = QailloGetBuyerJourneySummaryAction.getJourneySummary(
            new List<QailloGetBuyerJourneySummaryAction.Request>{ jNull, jBad }
        );
        System.assertEquals(false, jRes[0].success);
        System.assertEquals(false, jRes[1].success);

        // Match Properties negative
        QailloMatchPropertiesAction.Request mBad = new QailloMatchPropertiesAction.Request();
        mBad.buyerProfileId = 'bad-id';
        List<QailloMatchPropertiesAction.Response> mRes = QailloMatchPropertiesAction.matchProperties(
            new List<QailloMatchPropertiesAction.Request>{ mBad }
        );
        System.assertEquals(false, mRes[0].success);

        // Get Property Details negative
        QailloGetPropertyDetailsAction.Request dNull = new QailloGetPropertyDetailsAction.Request();
        Id fakePropId = Property__c.SObjectType.getDescribe().getKeyPrefix() + '000000000001AAA';
        QailloGetPropertyDetailsAction.Request dMissing = new QailloGetPropertyDetailsAction.Request();
        dMissing.propertyId = String.valueOf(fakePropId);
        List<QailloGetPropertyDetailsAction.Response> dRes = QailloGetPropertyDetailsAction.getPropertyDetails(
            new List<QailloGetPropertyDetailsAction.Request>{ dNull, dMissing, null }
        );
        System.assertEquals(false, dRes[0].success);
        System.assertEquals(false, dRes[1].success);
        System.assertEquals(false, dRes[2].success);
        System.assertEquals(0, QailloGetPropertyDetailsAction.getPropertyDetails(null).size());

        Profile stdProf = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        User noAccessUser = new User(
            FirstName = 'NoAccess', LastName = 'Tester', Email = 'noaccess@qaillotest.example.com',
            Username = 'noaccess.' + System.currentTimeMillis() + '@qaillotest.example.com',
            Alias = 'noacc', TimeZoneSidKey = 'Asia/Kolkata', LocaleSidKey = 'en_IN',
            EmailEncodingKey = 'UTF-8', LanguageLocaleKey = 'en_US', ProfileId = stdProf.Id
        );
        System.runAs(noAccessUser) {
            QailloGetPropertyDetailsAction.Request dNoAcc = new QailloGetPropertyDetailsAction.Request();
            dNoAcc.propertyId = String.valueOf(fakePropId);
            List<QailloGetPropertyDetailsAction.Response> dNoAccRes = QailloGetPropertyDetailsAction.getPropertyDetails(
                new List<QailloGetPropertyDetailsAction.Request>{ dNoAcc }
            );
            System.assertEquals(false, dNoAccRes[0].success);
        }

        // Check Visit Availability negative
        QailloCheckVisitAvailabilityAction.Request vNull = new QailloCheckVisitAvailabilityAction.Request();
        QailloCheckVisitAvailabilityAction.Request vBad = new QailloCheckVisitAvailabilityAction.Request();
        vBad.propertyId = 'bad-id';
        vBad.requestedDateTime = System.now().addDays(1);
        List<QailloCheckVisitAvailabilityAction.Response> vRes = QailloCheckVisitAvailabilityAction.checkAvailability(
            new List<QailloCheckVisitAvailabilityAction.Request>{ vNull, vBad }
        );
        System.assertEquals(false, vRes[0].success);
        System.assertEquals(false, vRes[1].success);

        // Compare Properties invalid ID
        QailloComparePropertiesAction.Request cBad = new QailloComparePropertiesAction.Request();
        cBad.propertyIds = new List<String>{ 'bad-1', 'bad-2' };
        List<QailloComparePropertiesAction.Response> cRes = QailloComparePropertiesAction.compareProperties(
            new List<QailloComparePropertiesAction.Request>{ cBad }
        );
        System.assertEquals(false, cRes[0].success);

        // Flow Action wrappers negative
        QailloScheduleVisitAction.Request sReq = new QailloScheduleVisitAction.Request();
        List<QailloScheduleVisitAction.Response> sRes = QailloScheduleVisitAction.scheduleVisit(
            new List<QailloScheduleVisitAction.Request>{ sReq }
        );
        System.assertEquals(false, sRes[0].outSuccess);

        QailloRescheduleVisitAction.Request rReq = new QailloRescheduleVisitAction.Request();
        List<QailloRescheduleVisitAction.Response> rRes = QailloRescheduleVisitAction.rescheduleVisit(
            new List<QailloRescheduleVisitAction.Request>{ rReq }
        );
        System.assertEquals(false, rRes[0].outSuccess);

        QailloCancelVisitAction.Request xReq = new QailloCancelVisitAction.Request();
        QailloCancelVisitAction.Request xMissing = new QailloCancelVisitAction.Request();
        xMissing.visitId = Property_Visit__c.SObjectType.getDescribe().getKeyPrefix() + '000000000001AAA';
        xMissing.cancellationReason = 'Test';
        List<QailloCancelVisitAction.Response> xRes = QailloCancelVisitAction.cancelVisit(
            new List<QailloCancelVisitAction.Request>{ xReq, xMissing }
        );
        System.assertEquals(false, xRes[0].outSuccess);
        System.assertEquals(false, xRes[1].outSuccess);
        System.assertEquals(0, QailloCancelVisitAction.cancelVisit(null).size());

        QailloInterestFlowAction.Request iReq = new QailloInterestFlowAction.Request();
        QailloInterestFlowAction.Request iMissingProp = new QailloInterestFlowAction.Request();
        Buyer_Profile__c bpAny = QailloTestDataFactory.createBuyerProfile('Any', 4000000, 6000000, 'Chennai', 'Adyar', 'Apartment', 2, null);
        iMissingProp.buyerProfileId = bpAny.Id;
        iMissingProp.propertyId = fakePropId;
        List<QailloInterestFlowAction.Response> iRes = QailloInterestFlowAction.registerInterest(
            new List<QailloInterestFlowAction.Request>{ iReq, iMissingProp }
        );
        System.assertEquals(false, iRes[0].outSuccess);
        System.assertEquals(false, iRes[1].outSuccess);
        System.assertEquals(0, QailloInterestFlowAction.registerInterest(null).size());
        Test.stopTest();
    }
}