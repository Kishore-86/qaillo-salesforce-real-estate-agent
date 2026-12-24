@IsTest
private class QailloGetPropertyVisitsActionTest {
    @TestSetup
    static void setupData() {
        Property__c p1 = QailloTestDataFactory.buildProperty(
            'Green Haven Residency', 'Chennai', 'Sholinganallur', 'Apartment', 4800000, 2, 'Near Schools;Lift', 'Available'
        );
        Property__c p2 = QailloTestDataFactory.buildProperty(
            'Royal Crest Towers', 'Chennai', 'Velachery', 'Apartment', 9500000, 3, 'Lift;Gym', 'Available'
        );
        Property__c p3 = QailloTestDataFactory.buildProperty(
            'Ocean Pearl Homes', 'Chennai', 'Navalur', 'Apartment', 5500000, 2, 'Parking;Lift', 'Available'
        );
        insert new List<Property__c>{ p1, p2, p3 };

        Buyer_Profile__c bpArjun = QailloTestDataFactory.createBuyerProfile(
            'Arjun Kumar', 3500000, 6000000, 'Chennai', 'Sholinganallur', 'Apartment', 2, 'Near Schools'
        );
        Buyer_Profile__c bpPriya = QailloTestDataFactory.createBuyerProfile(
            'Priya Raman', 6500000, 10000000, 'Chennai', 'Velachery', 'Apartment', 3, 'Lift'
        );
        Buyer_Profile__c bpKarthik = QailloTestDataFactory.createBuyerProfile(
            'Karthik Raj', 4000000, 6500000, 'Chennai', 'Navalur', 'Apartment', 2, 'Parking'
        );

        // Beyond 7 days to verify no 7-day cap
        Property_Visit__c vArjun = new Property_Visit__c(
            Buyer_Profile__c = bpArjun.Id,
            Property__c = p1.Id,
            Visit_DateTime__c = Datetime.newInstanceGmt(2027, 1, 5, 18, 0, 0),
            Visit_Status__c = 'Scheduled',
            Notes__c = 'Arjun future visit'
        );
        Property_Visit__c vPriya = new Property_Visit__c(
            Buyer_Profile__c = bpPriya.Id,
            Property__c = p2.Id,
            Visit_DateTime__c = System.now().addDays(18),
            Visit_Status__c = 'Scheduled',
            Notes__c = 'Priya future visit'
        );
        Property_Visit__c vKarthik = new Property_Visit__c(
            Buyer_Profile__c = bpKarthik.Id,
            Property__c = p3.Id,
            Visit_DateTime__c = System.now().addDays(1),
            Visit_Status__c = 'Completed',
            Notes__c = 'Karthik completed visit'
        );
        insert new List<Property_Visit__c>{ vArjun, vPriya, vKarthik };

        insert new Property_Feedback__c(
            Buyer_Profile__c = bpKarthik.Id,
            Property__c = p3.Id,
            Property_Visit__c = vKarthik.Id,
            Rating__c = 4,
            Interest_Level__c = 'High',
            Comments__c = 'Great layout and location',
            Next_Action__c = 'Share floor plan'
        );
    }

    @IsTest
    static void testAllUpcomingAndBuyerSpecificAndCompletedVisits() {
        Buyer_Profile__c bpArjun = [SELECT Id FROM Buyer_Profile__c WHERE Buyer_Name__c = 'Arjun Kumar' LIMIT 1];

        Test.startTest();
        // 1. All upcoming visits (no 7-day cap)
        QailloGetPropertyVisitsAction.Request allUpcomingReq = new QailloGetPropertyVisitsAction.Request();
        allUpcomingReq.upcomingOnly = true;

        // 2. Upcoming visits for Priya Raman by buyerName
        QailloGetPropertyVisitsAction.Request priyaReq = new QailloGetPropertyVisitsAction.Request();
        priyaReq.buyerName = 'Priya Raman';
        priyaReq.upcomingOnly = true;

        // 3. Upcoming visits for Arjun Kumar by buyerProfileId
        QailloGetPropertyVisitsAction.Request arjunReq = new QailloGetPropertyVisitsAction.Request();
        arjunReq.buyerProfileId = String.valueOf(bpArjun.Id);
        arjunReq.upcomingOnly = true;

        // 4. All completed visits
        QailloGetPropertyVisitsAction.Request completedReq = new QailloGetPropertyVisitsAction.Request();
        completedReq.visitStatus = 'Completed';

        // 5. Missing optional filters (returns all 3 visits)
        QailloGetPropertyVisitsAction.Request allReq = new QailloGetPropertyVisitsAction.Request();

        List<QailloGetPropertyVisitsAction.Response> res = QailloGetPropertyVisitsAction.getPropertyVisits(
            new List<QailloGetPropertyVisitsAction.Request>{
                allUpcomingReq, priyaReq, arjunReq, completedReq, allReq
            }
        );
        Test.stopTest();

        System.assertEquals(true, res[0].success);
        System.assertEquals(2, res[0].visitCount);

        System.assertEquals(true, res[1].success);
        System.assertEquals(1, res[1].visitCount);
        System.assert(res[1].visits.contains('Priya Raman'));

        System.assertEquals(true, res[2].success);
        System.assertEquals(1, res[2].visitCount);
        System.assert(res[2].visits.contains('Arjun Kumar'));
        List<QailloGetPropertyVisitsAction.VisitSummaryDTO> arjunDtos =
            (List<QailloGetPropertyVisitsAction.VisitSummaryDTO>) JSON.deserialize(
                res[2].visits, List<QailloGetPropertyVisitsAction.VisitSummaryDTO>.class
            );
        System.assertEquals(false, arjunDtos[0].hasFeedback);
        System.assertEquals(0, arjunDtos[0].feedback.size());
        System.assertEquals('Asia/Kolkata', arjunDtos[0].displayTimezone);
        System.assertEquals('2027-01-05 11:30 PM IST', arjunDtos[0].visitDateTimeIST);
        System.assertEquals(Datetime.newInstanceGmt(2027, 1, 5, 18, 0, 0), arjunDtos[0].visitDateTime);

        System.assertEquals(true, res[3].success);
        System.assertEquals(1, res[3].visitCount);
        System.assert(res[3].visits.contains('Karthik Raj'));
        List<QailloGetPropertyVisitsAction.VisitSummaryDTO> completedDtos =
            (List<QailloGetPropertyVisitsAction.VisitSummaryDTO>) JSON.deserialize(
                res[3].visits, List<QailloGetPropertyVisitsAction.VisitSummaryDTO>.class
            );
        System.assertEquals(true, completedDtos[0].hasFeedback);
        System.assertEquals(1, completedDtos[0].feedback.size());
        System.assertEquals(4, completedDtos[0].feedback[0].rating);
        System.assertEquals('High', completedDtos[0].feedback[0].interestLevel);
        System.assertEquals('Great layout and location', completedDtos[0].feedback[0].comments);

        System.assertEquals(true, res[4].success);
        System.assertEquals(3, res[4].visitCount);
    }

    @IsTest
    static void testNegativeFiltersBoundariesAndSecurityRunAs() {
        Test.startTest();
        QailloGetPropertyVisitsAction.Request noMatchStatus = new QailloGetPropertyVisitsAction.Request();
        noMatchStatus.visitStatus = 'Cancelled';

        QailloGetPropertyVisitsAction.Request conflictFilters = new QailloGetPropertyVisitsAction.Request();
        conflictFilters.visitStatus = 'Completed';
        conflictFilters.upcomingOnly = true;

        QailloGetPropertyVisitsAction.Request unknownBuyer = new QailloGetPropertyVisitsAction.Request();
        unknownBuyer.buyerName = 'Nonexistent Buyer';

        QailloGetPropertyVisitsAction.Request badStatus = new QailloGetPropertyVisitsAction.Request();
        badStatus.visitStatus = 'InvalidStatus';

        QailloGetPropertyVisitsAction.Request badId = new QailloGetPropertyVisitsAction.Request();
        badId.buyerProfileId = 'not-an-id';

        List<QailloGetPropertyVisitsAction.Response> res = QailloGetPropertyVisitsAction.getPropertyVisits(
            new List<QailloGetPropertyVisitsAction.Request>{
                noMatchStatus, conflictFilters, unknownBuyer, badStatus, badId
            }
        );

        System.assertEquals(true, res[0].success);
        System.assertEquals(0, res[0].visitCount);
        System.assertEquals(true, res[1].success);
        System.assertEquals(0, res[1].visitCount);
        System.assertEquals(true, res[2].success);
        System.assertEquals(0, res[2].visitCount);
        System.assertEquals(false, res[3].success);
        System.assertEquals(false, res[4].success);
        System.assertEquals(0, QailloGetPropertyVisitsAction.getPropertyVisits(null).size());

        Profile stdProf = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        User restrictedUser = new User(
            FirstName = 'Visit', LastName = 'Restricted', Email = 'visitrestricted@qaillotest.example.com',
            Username = 'visitrestricted.' + System.currentTimeMillis() + '@qaillotest.example.com',
            Alias = 'vrest', TimeZoneSidKey = 'Asia/Kolkata', LocaleSidKey = 'en_IN',
            EmailEncodingKey = 'UTF-8', LanguageLocaleKey = 'en_US', ProfileId = stdProf.Id
        );
        System.runAs(restrictedUser) {
            QailloGetPropertyVisitsAction.Request rReq = new QailloGetPropertyVisitsAction.Request();
            rReq.upcomingOnly = true;
            List<QailloGetPropertyVisitsAction.Response> rRes = QailloGetPropertyVisitsAction.getPropertyVisits(
                new List<QailloGetPropertyVisitsAction.Request>{ rReq }
            );
            System.assertEquals(false, rRes[0].success);
        }
        Test.stopTest();
    }
}
