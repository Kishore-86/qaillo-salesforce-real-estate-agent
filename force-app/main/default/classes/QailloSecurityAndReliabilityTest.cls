/**
 * @description Phase 10 security, boundary, multi-request bulk, partial-failure,
 *              and Qaillo_Agent_User permission verification tests.
 */
@IsTest
private class QailloSecurityAndReliabilityTest {
    @IsTest
    static void testBoundaryValuesBudgetBedroomsRatingScore() {
        Property__c exactMax = QailloTestDataFactory.buildProperty('Exact 60L Apt', 'Chennai', 'Adyar', 'Apartment', 6000000, 2, 'Near Schools', 'Available');
        Property__c plotZeroBhk = QailloTestDataFactory.buildProperty('Pallavaram Plot', 'Chennai', 'Pallavaram', 'Plot', 4800000, 0, 'Park', 'Available');
        insert new List<Property__c>{ exactMax, plotZeroBhk };

        Buyer_Profile__c bp = QailloTestDataFactory.createBuyerProfile('Boundary Buyer', 4000000, 6000000, 'Chennai', 'Adyar', 'Apartment', 2, 'Near Schools');

        Test.startTest();
        // Exact max budget boundary (Price__c == Budget_Max__c)
        List<PropertyMatchResult> matches = PropertyMatchingService.matchBuyerProfile(bp.Id);
        System.assertEquals(2, matches.size());
        System.assertEquals('Exact 60L Apt', matches[0].property.name);
        System.assertEquals(100.00, matches[0].scoreBreakdown.budgetScore, 'Price == BudgetMax must score 100% on budget.');

        // Match_Score__c boundaries 0 and 100
        Property_Interest__c pi0 = new Property_Interest__c(Buyer_Profile__c = bp.Id, Property__c = plotZeroBhk.Id, Match_Score__c = 0, Interest_Status__c = 'Interested');
        Property_Interest__c pi100 = new Property_Interest__c(Buyer_Profile__c = bp.Id, Property__c = exactMax.Id, Match_Score__c = 100, Interest_Status__c = 'Shortlisted');
        insert new List<Property_Interest__c>{ pi0, pi100 };

        // Rating boundaries 1 and 5
        Property_Visit__c v = new Property_Visit__c(
            Buyer_Profile__c = bp.Id,
            Property__c = exactMax.Id,
            Visit_DateTime__c = System.now().addDays(2),
            Visit_Status__c = 'Scheduled'
        );
        insert v;
        Property_Feedback__c fb1 = new Property_Feedback__c(Buyer_Profile__c = bp.Id, Property__c = exactMax.Id, Property_Visit__c = v.Id, Rating__c = 1, Interest_Level__c = 'Not Interested');
        Property_Feedback__c fb5 = new Property_Feedback__c(Buyer_Profile__c = bp.Id, Property__c = exactMax.Id, Property_Visit__c = v.Id, Rating__c = 5, Interest_Level__c = 'High');
        insert new List<Property_Feedback__c>{ fb1, fb5 };
        Test.stopTest();

        System.assertEquals(2, [SELECT COUNT() FROM Property_Feedback__c WHERE Property_Visit__c = :v.Id]);
    }

    @IsTest
    static void testMultiRequestInvocableAndPartialFailureIsolation() {
        Property__c p1 = QailloTestDataFactory.buildProperty('Multi Apt 1', 'Chennai', 'Adyar', 'Apartment', 5500000, 2, 'Near Schools', 'Available');
        Property__c p2 = QailloTestDataFactory.buildProperty('Multi Apt 2', 'Chennai', 'Velachery', 'Apartment', 5200000, 2, 'Parking', 'Available');
        insert new List<Property__c>{ p1, p2 };
        Buyer_Profile__c bp = QailloTestDataFactory.createBuyerProfile('Multi Buyer', 4000000, 6000000, 'Chennai', 'Adyar', 'Apartment', 2, 'Near Schools');

        Test.startTest();
        // Multi-request Search
        QailloSearchPropertiesAction.Request sr1 = new QailloSearchPropertiesAction.Request();
        sr1.city = 'Chennai';
        sr1.location = 'Adyar';
        QailloSearchPropertiesAction.Request sr2 = new QailloSearchPropertiesAction.Request();
        sr2.city = 'Chennai';
        sr2.location = 'Velachery';
        List<QailloSearchPropertiesAction.Response> sRes = QailloSearchPropertiesAction.searchProperties(
            new List<QailloSearchPropertiesAction.Request>{ sr1, sr2 }
        );
        System.assertEquals(1, sRes[0].resultCount);
        System.assertEquals(1, sRes[1].resultCount);

        // Partial Failure: Visit succeeds, Follow-up Task fails -> Visit must remain persisted!
        Flow.Interview sched = Flow.Interview.createInterview(
            'Qaillo_SchedulePropertyVisit',
            new Map<String, Object>{
                'inBuyerProfileId' => String.valueOf(bp.Id),
                'inPropertyId' => String.valueOf(p1.Id),
                'inVisitDateTime' => System.now().addDays(3),
                'inAssignedRepId' => String.valueOf(UserInfo.getUserId())
            }
        );
        sched.start();
        System.assertEquals(true, (Boolean) sched.getVariableValue('outSuccess'));
        String visitId = (String) sched.getVariableValue('outRecordId');

        Flow.Interview failTask = Flow.Interview.createInterview(
            'Qaillo_CreateFollowUpTask',
            new Map<String, Object>{
                'inSubject' => 'Follow up',
                'inDueDate' => Date.today().addDays(1),
                'inAssignedUserId' => '005000000000000AAA'
            }
        );
        failTask.start();
        Test.stopTest();

        System.assertEquals(false, (Boolean) failTask.getVariableValue('outSuccess'));
        System.assertEquals(1, [SELECT COUNT() FROM Property_Visit__c WHERE Id = :visitId], 'Earlier committed visit must remain persisted.');
    }

    @IsTest
    static void testAgentUserPermissionSetIsolation() {
        Profile stdProf = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        User agentSim = new User(
            FirstName = 'Qaillo', LastName = 'AgentSim', Email = 'agentsim@qaillotest.example.com',
            Username = 'agentsim.' + System.currentTimeMillis() + '@qaillotest.example.com',
            Alias = 'qagnt', TimeZoneSidKey = 'Asia/Kolkata', LocaleSidKey = 'en_IN',
            EmailEncodingKey = 'UTF-8', LanguageLocaleKey = 'en_US', ProfileId = stdProf.Id
        );
        insert agentSim;
        PermissionSet agentPs = [SELECT Id FROM PermissionSet WHERE Name = 'Qaillo_Agent_User' LIMIT 1];
        insert new PermissionSetAssignment(AssigneeId = agentSim.Id, PermissionSetId = agentPs.Id);

        Buyer_Profile__c adminPrivateBp;
        System.runAs(new User(Id = UserInfo.getUserId())) {
            insert QailloTestDataFactory.buildProperty('Agent Visible Apt', 'Chennai', 'Adyar', 'Apartment', 5600000, 2, 'Near Schools', 'Available');
            adminPrivateBp = QailloTestDataFactory.createBuyerProfile('Private Admin Buyer', 4500000, 6000000, 'Chennai', 'Adyar', 'Apartment', 2, 'Near Schools');
        }

        System.runAs(agentSim) {
            Test.startTest();
            // Can search public-read Property__c
            QailloSearchPropertiesAction.Request sr = new QailloSearchPropertiesAction.Request();
            sr.city = 'Chennai';
            QailloSearchPropertiesAction.Response sRes = QailloSearchPropertiesAction.searchProperties(
                new List<QailloSearchPropertiesAction.Request>{ sr }
            )[0];
            System.assertEquals(true, sRes.propertiesFound);

            // Cannot read another user's private Buyer_Profile__c
            QailloFindBuyerProfileAction.Request fr = new QailloFindBuyerProfileAction.Request();
            fr.buyerId = String.valueOf(adminPrivateBp.Id);
            QailloFindBuyerProfileAction.Response fRes = QailloFindBuyerProfileAction.findBuyerProfile(
                new List<QailloFindBuyerProfileAction.Request>{ fr }
            )[0];
            System.assertEquals(false, fRes.buyerFound, 'Agent User must not access another user private Buyer_Profile__c.');

            // Cannot delete Property__c
            System.assertEquals(false, Schema.sObjectType.Property__c.isDeletable());
            Test.stopTest();
        }
    }
}
