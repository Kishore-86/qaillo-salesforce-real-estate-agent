/**
 * @description Unit tests for QailloWorkspaceController covering dashboard aggregates,
 *              buyer overview, visit management, error handling, and RunAs security.
 */
@IsTest
private class QailloWorkspaceControllerTest {
    @IsTest
    static void testDashboardBuyerOverviewAndVisitLifecycle() {
        Property__c prop = QailloTestDataFactory.buildProperty('Workspace Apt', 'Chennai', 'Adyar', 'Apartment', 5800000, 2, 'Near Schools', 'Available');
        insert prop;
        Buyer_Profile__c bp = QailloTestDataFactory.createBuyerProfile('Workspace Buyer', 4500000, 6000000, 'Chennai', 'Adyar', 'Apartment', 2, 'Near Schools');

        insert new Property_Interest__c(
            Buyer_Profile__c = bp.Id,
            Property__c = prop.Id,
            Match_Score__c = 95,
            Interest_Status__c = 'Offer Stage',
            Last_Interaction_Date__c = System.now()
        );
        insert new Task(
            Subject = 'Workspace Follow-up',
            ActivityDate = Date.today().addDays(1),
            OwnerId = UserInfo.getUserId(),
            WhoId = bp.Lead__c,
            Status = 'Not Started'
        );

        Datetime slot1 = System.now().addDays(2);
        Datetime slot2 = System.now().addDays(3);

        Test.startTest();
        PropertyVisitResult avail = QailloWorkspaceController.checkVisitSlot(prop.Id, slot1, UserInfo.getUserId());
        System.assertEquals(true, avail.isAvailable);

        PropertyVisitResult sched = QailloWorkspaceController.scheduleVisit(bp.Id, prop.Id, slot1, UserInfo.getUserId(), 'Initial visit');
        System.assertEquals(true, sched.isSuccess);

        insert new Property_Feedback__c(
            Buyer_Profile__c = bp.Id,
            Property__c = prop.Id,
            Property_Visit__c = sched.visitId,
            Rating__c = 5,
            Comments__c = 'Great unit',
            Interest_Level__c = 'High'
        );

        QailloWorkspaceController.DashboardSummaryDTO dash = QailloWorkspaceController.getDashboardSummary();
        System.assert(dash.totalAvailableProperties >= 1);
        System.assert(dash.totalRegisteredBuyers >= 1);
        System.assert(dash.upcomingVisitsCount >= 1);
        System.assert(dash.pendingFollowUpsCount >= 1);
        System.assertEquals(false, dash.highPriorityBuyers.isEmpty());

        QailloWorkspaceController.BuyerOverviewDTO overview = QailloWorkspaceController.getBuyerOverview(bp.Id);
        System.assertEquals('Workspace Buyer', overview.profile.buyerName);
        System.assertEquals(1, overview.interests.size());
        System.assert(overview.timeline.size() >= 4);

        List<QailloWorkspaceController.VisitRowDTO> visits = QailloWorkspaceController.getVisits('All');
        System.assertEquals(false, visits.isEmpty());

        PropertyVisitResult resched = QailloWorkspaceController.rescheduleVisit(sched.visitId, slot2, 'Moved slot');
        System.assertEquals('Rescheduled', resched.visitStatus);

        PropertyVisitResult cancel = QailloWorkspaceController.cancelVisit(sched.visitId, 'Buyer postponed');
        System.assertEquals('Cancelled', cancel.visitStatus);
        Test.stopTest();
    }

    @IsTest
    static void testSalesRepAndRestrictedUserSecurity() {
        User rep = QailloTestDataFactory.createSalesRepUser();
        Profile stdProf = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        User restricted = new User(
            FirstName = 'Restricted', LastName = 'User', Email = 'restricted@qaillotest.example.com',
            Username = 'restricted.' + System.currentTimeMillis() + '@qaillotest.example.com',
            Alias = 'restr', TimeZoneSidKey = 'Asia/Kolkata', LocaleSidKey = 'en_IN',
            EmailEncodingKey = 'UTF-8', LanguageLocaleKey = 'en_US', ProfileId = stdProf.Id
        );

        System.runAs(new User(Id = UserInfo.getUserId())) {
            insert QailloTestDataFactory.buildProperty('Shared Inventory', 'Chennai', 'Adyar', 'Apartment', 5500000, 2, 'Near Schools', 'Available');
        }

        System.runAs(rep) {
            QailloWorkspaceController.DashboardSummaryDTO repDash = QailloWorkspaceController.getDashboardSummary();
            System.assert(repDash.totalAvailableProperties >= 1, 'Sales Rep can read Property__c inventory.');
            System.assertEquals(0, repDash.totalRegisteredBuyers, 'Sales Rep must not see Admin private Buyer_Profile__c.');
        }

        System.runAs(restricted) {
            Boolean threwVisits = false;
            try {
                QailloWorkspaceController.getVisits('All');
            } catch (AuraHandledException e) {
                threwVisits = true;
            }
            System.assertEquals(true, threwVisits, 'Restricted user without object access must be rejected.');

            Boolean threwOverview = false;
            try {
                QailloWorkspaceController.getBuyerOverview(null);
            } catch (AuraHandledException e) {
                threwOverview = true;
            }
            System.assertEquals(true, threwOverview);
        }
    }
}
