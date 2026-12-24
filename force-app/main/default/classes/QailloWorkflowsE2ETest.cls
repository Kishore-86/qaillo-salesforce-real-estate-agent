/**
 * @description End-to-end Apex tests covering all 6 Phase 8 multi-action workflows,
 *              QailloSalesRepBriefingAction, and restricted-access RunAs security.
 */
@IsTest
private class QailloWorkflowsE2ETest {
    @IsTest
    static void testWorkflow1To5EndToEndAndBriefing() {
        Property__c p1 = QailloTestDataFactory.buildProperty('Adyar Crest 2BHK', 'Chennai', 'Adyar', 'Apartment', 5800000, 2, 'Near Schools;Parking', 'Available');
        Property__c p2 = QailloTestDataFactory.buildProperty('Velachery Lakeview', 'Chennai', 'Velachery', 'Apartment', 5400000, 2, 'Near Schools;Gym', 'Available');
        Property__c p3 = QailloTestDataFactory.buildProperty('Over Budget 2BHK', 'Chennai', 'Adyar', 'Apartment', 6500000, 2, 'Near Schools', 'Available');
        insert new List<Property__c>{ p1, p2, p3 };

        Lead ld = new Lead(
            FirstName = 'Ananya',
            LastName = 'WorkflowTest',
            Company = 'Individual',
            Email = 'ananya.wf@qaillotest.example.com',
            Phone = '9840099887',
            Status = 'Open - Not Contacted'
        );
        Database.DMLOptions dml = new Database.DMLOptions();
        dml.DuplicateRuleHeader.allowSave = true;
        Database.insert(ld, dml);

        Test.startTest();
        // WF1: New buyer -> Find (no match) -> Create Buyer Profile -> Match
        QailloFindBuyerProfileAction.Request fReq1 = new QailloFindBuyerProfileAction.Request();
        fReq1.email = ld.Email;
        System.assertEquals(false, QailloFindBuyerProfileAction.findBuyerProfile(new List<QailloFindBuyerProfileAction.Request>{ fReq1 })[0].buyerFound);

        Flow.Interview createBp = Flow.Interview.createInterview(
            'Qaillo_CreateBuyerProfile',
            new Map<String, Object>{
                'inBuyerName' => 'Ananya WorkflowTest',
                'inLeadId' => String.valueOf(ld.Id),
                'inEmail' => ld.Email,
                'inPhone' => ld.Phone,
                'inBudgetMin' => 4500000,
                'inBudgetMax' => 6000000,
                'inPreferredCity' => 'Chennai',
                'inPreferredLocations' => 'Adyar, Velachery',
                'inPropertyType' => 'Apartment',
                'inBedroomsRequired' => 2,
                'inPreferredAmenities' => 'Near Schools;Parking'
            }
        );
        createBp.start();
        System.assertEquals(true, (Boolean) createBp.getVariableValue('outSuccess'));
        String bpId = (String) createBp.getVariableValue('outRecordId');

        // WF2: Existing buyer -> Find (unique match) -> Match
        System.assertEquals(true, QailloFindBuyerProfileAction.findBuyerProfile(new List<QailloFindBuyerProfileAction.Request>{ fReq1 })[0].buyerFound);

        QailloMatchPropertiesAction.Request mReq = new QailloMatchPropertiesAction.Request();
        mReq.buyerProfileId = bpId;
        QailloMatchPropertiesAction.Response mRes = QailloMatchPropertiesAction.matchProperties(new List<QailloMatchPropertiesAction.Request>{ mReq })[0];
        System.assertEquals(2, mRes.recommendationCount, 'Over-budget listing must be excluded.');

        // WF3: Compare Properties + Register Interest
        QailloComparePropertiesAction.Request cReq = new QailloComparePropertiesAction.Request();
        cReq.propertyIds = new List<String>{ String.valueOf(p1.Id), String.valueOf(p2.Id) };
        System.assertEquals(true, QailloComparePropertiesAction.compareProperties(new List<QailloComparePropertiesAction.Request>{ cReq })[0].success);

        Flow.Interview regInt = Flow.Interview.createInterview(
            'Qaillo_RegisterPropertyInterest',
            new Map<String, Object>{
                'inBuyerProfileId' => bpId,
                'inPropertyId' => String.valueOf(p1.Id),
                'inMatchScore' => 98.0,
                'inInterestStatus' => 'Shortlisted'
            }
        );
        regInt.start();
        System.assertEquals(true, (Boolean) regInt.getVariableValue('outSuccess'));
        String interestId = (String) regInt.getVariableValue('outRecordId');

        // WF4: Check Availability -> Schedule Visit
        Datetime slot = System.now().addDays(2);
        QailloCheckVisitAvailabilityAction.Request aReq = new QailloCheckVisitAvailabilityAction.Request();
        aReq.propertyId = String.valueOf(p1.Id);
        aReq.requestedDateTime = slot;
        aReq.assignedRepId = String.valueOf(UserInfo.getUserId());
        System.assertEquals(true, QailloCheckVisitAvailabilityAction.checkAvailability(new List<QailloCheckVisitAvailabilityAction.Request>{ aReq })[0].isAvailable);

        Flow.Interview schedVisit = Flow.Interview.createInterview(
            'Qaillo_SchedulePropertyVisit',
            new Map<String, Object>{
                'inBuyerProfileId' => bpId,
                'inPropertyId' => String.valueOf(p1.Id),
                'inVisitDateTime' => slot,
                'inAssignedRepId' => String.valueOf(UserInfo.getUserId())
            }
        );
        schedVisit.start();
        System.assertEquals(true, (Boolean) schedVisit.getVariableValue('outSuccess'));
        String visitId = (String) schedVisit.getVariableValue('outRecordId');

        // WF5: Record Feedback -> Update Interest -> Create Follow-Up Task
        Flow.Interview recFb = Flow.Interview.createInterview(
            'Qaillo_RecordPropertyFeedback',
            new Map<String, Object>{
                'inBuyerProfileId' => bpId,
                'inPropertyId' => String.valueOf(p1.Id),
                'inVisitId' => visitId,
                'inRating' => 5,
                'inComments' => 'Great schools nearby',
                'inInterestLevel' => 'High',
                'inNextAction' => 'Prepare offer'
            }
        );
        recFb.start();
        System.assertEquals(true, (Boolean) recFb.getVariableValue('outSuccess'));

        Flow.Interview updInt = Flow.Interview.createInterview(
            'Qaillo_UpdatePropertyInterest',
            new Map<String, Object>{ 'inInterestId' => interestId, 'inNewStatus' => 'Offer Stage' }
        );
        updInt.start();
        System.assertEquals(true, (Boolean) updInt.getVariableValue('outSuccess'));

        Flow.Interview mkTask = Flow.Interview.createInterview(
            'Qaillo_CreateFollowUpTask',
            new Map<String, Object>{
                'inSubject' => 'Send offer sheet to Ananya',
                'inDueDate' => Date.today().addDays(-1),
                'inAssignedUserId' => String.valueOf(UserInfo.getUserId()),
                'inWhoId' => String.valueOf(ld.Id)
            }
        );
        mkTask.start();
        System.assertEquals(true, (Boolean) mkTask.getVariableValue('outSuccess'));

        // WF6: Sales Rep Daily Briefing
        QailloSalesRepBriefingAction.Request bReq = new QailloSalesRepBriefingAction.Request();
        bReq.salesRepUserId = String.valueOf(UserInfo.getUserId());
        QailloSalesRepBriefingAction.Response bRes = QailloSalesRepBriefingAction.getDailyBriefing(
            new List<QailloSalesRepBriefingAction.Request>{ bReq }
        )[0];
        Test.stopTest();

        System.assertEquals(true, bRes.success);
        System.assert(bRes.upcomingVisitCount >= 1, 'Briefing should include the scheduled visit.');
        System.assert(bRes.overdueTaskCount >= 1, 'Briefing should include the overdue task.');
        System.assert(bRes.highPriorityBuyerCount >= 1, 'Briefing should identify Offer Stage buyer as high priority.');
    }

    @IsTest
    static void testBriefingNegativeInvalidId() {
        QailloSalesRepBriefingAction.Request bad = new QailloSalesRepBriefingAction.Request();
        bad.salesRepUserId = 'not-a-user-id';
        Test.startTest();
        List<QailloSalesRepBriefingAction.Response> res = QailloSalesRepBriefingAction.getDailyBriefing(
            new List<QailloSalesRepBriefingAction.Request>{ bad }
        );
        Test.stopTest();
        System.assertEquals(false, res[0].success);
        System.assertEquals(0, QailloSalesRepBriefingAction.getDailyBriefing(null).size());
    }

    @IsTest
    static void testBriefingRestrictedAccessRunAs() {
        User rep = QailloTestDataFactory.createSalesRepUser();
        Property__c prop;
        Buyer_Profile__c adminBp;
        System.runAs(new User(Id = UserInfo.getUserId())) {
            prop = QailloTestDataFactory.buildProperty('Admin Only Visit Apt', 'Chennai', 'Adyar', 'Apartment', 5800000, 2, 'Near Schools', 'Available');
            insert prop;
            adminBp = QailloTestDataFactory.createBuyerProfile('Admin Buyer', 4500000, 6000000, 'Chennai', 'Adyar', 'Apartment', 2, 'Near Schools');
            insert new Property_Visit__c(
                Buyer_Profile__c = adminBp.Id,
                Property__c = prop.Id,
                Visit_DateTime__c = System.now().addDays(2),
                Visit_Status__c = 'Scheduled',
                Assigned_Rep__c = UserInfo.getUserId()
            );
        }

        System.runAs(rep) {
            Test.startTest();
            QailloSalesRepBriefingAction.Response repBriefing = QailloSalesRepBriefingAction.getDailyBriefing(
                new List<QailloSalesRepBriefingAction.Request>{ new QailloSalesRepBriefingAction.Request() }
            )[0];
            Test.stopTest();

            System.assertEquals(true, repBriefing.success);
            System.assertEquals(0, repBriefing.upcomingVisitCount, 'Rep must not see another rep/admin private visit.');
            System.assertEquals(0, repBriefing.overdueTaskCount);
            System.assertEquals(0, repBriefing.highPriorityBuyerCount);
        }
    }

    @IsTest
    static void testBriefingBeyondSevenDaysAndTaskBuckets() {
        Property__c prop = QailloTestDataFactory.buildProperty(
            'Briefing Apt', 'Chennai', 'Adyar', 'Apartment', 5500000, 2, 'Near Schools', 'Available'
        );
        insert prop;
        Buyer_Profile__c bp = QailloTestDataFactory.createBuyerProfile(
            'Briefing Buyer', 4000000, 6000000, 'Chennai', 'Adyar', 'Apartment', 2, 'Near Schools'
        );
        insert new Property_Interest__c(
            Buyer_Profile__c = bp.Id, Property__c = prop.Id, Match_Score__c = 80, Interest_Status__c = 'Interested'
        );
        insert new Property_Visit__c(
            Buyer_Profile__c = bp.Id, Property__c = prop.Id, Visit_DateTime__c = System.now().addDays(14), Visit_Status__c = 'Scheduled'
        );
        Date istToday = Date.valueOf(System.now().format('yyyy-MM-dd', 'Asia/Kolkata'));
        insert new List<Task>{
            new Task(Subject = 'Overdue Task', WhoId = bp.Lead__c, ActivityDate = istToday.addDays(-1), Status = 'Not Started'),
            new Task(Subject = 'Due Today Task', WhoId = bp.Lead__c, ActivityDate = istToday, Status = 'Not Started'),
            new Task(Subject = 'Future Task', WhoId = bp.Lead__c, ActivityDate = istToday.addDays(3), Status = 'Not Started'),
            new Task(Subject = 'Undated Qaillo Task', WhoId = bp.Lead__c, ActivityDate = null, Status = 'Not Started'),
            new Task(Subject = 'Unrelated Org Task', WhoId = null, WhatId = null, ActivityDate = istToday, Status = 'Not Started')
        };

        Test.startTest();
        QailloSalesRepBriefingAction.Response res = QailloSalesRepBriefingAction.getDailyBriefing(
            new List<QailloSalesRepBriefingAction.Request>{ new QailloSalesRepBriefingAction.Request() }
        )[0];
        Test.stopTest();

        System.assertEquals(true, res.success);
        System.assertEquals(1, res.upcomingVisitCount, 'Visit >7 days must be included.');
        System.assertEquals(2, res.overdueTaskCount, 'Overdue + due-today Qaillo tasks must be counted.');
        Map<String, Object> parsed = (Map<String, Object>) JSON.deserializeUntyped(res.briefingDetails);
        System.assertEquals(String.valueOf(istToday), (String) parsed.get('referenceDate'));
        System.assertEquals('Asia/Kolkata', (String) parsed.get('referenceTimezone'));
        System.assertEquals(1, ((List<Object>) parsed.get('overdueTasks')).size());
        System.assertEquals(1, ((List<Object>) parsed.get('dueTodayTasks')).size());
        System.assertEquals(1, ((List<Object>) parsed.get('futureTasks')).size());
        System.assertEquals(1, ((List<Object>) parsed.get('undatedTasks')).size());
        System.assert(!res.briefingDetails.contains('Unrelated Org Task'), 'Unrelated org Tasks must be excluded.');
        System.assert(res.briefingDetails.contains('Undated Qaillo Task'));
        System.assert(res.briefingDetails.contains('Briefing Buyer'));
    }

    @IsTest
    static void testBriefingVisitTimesAsiaKolkata() {
        Property__c prop = QailloTestDataFactory.buildProperty(
            'IST Briefing Apt', 'Chennai', 'Sholinganallur', 'Apartment', 4800000, 2, 'Near Schools', 'Available'
        );
        insert prop;
        Buyer_Profile__c bp = QailloTestDataFactory.createBuyerProfile(
            'IST Briefing Buyer', 3500000, 6000000, 'Chennai', 'Sholinganallur', 'Apartment', 2, 'Near Schools'
        );

        Property_Visit__c v1 = new Property_Visit__c(
            Buyer_Profile__c = bp.Id, Property__c = prop.Id,
            Visit_DateTime__c = Datetime.newInstanceGmt(2027, 1, 5, 18, 0, 0),
            Visit_Status__c = 'Scheduled',
            Notes__c = 'Scheduled morning visit'
        );
        Property_Visit__c v2 = new Property_Visit__c(
            Buyer_Profile__c = bp.Id, Property__c = prop.Id,
            Visit_DateTime__c = Datetime.newInstanceGmt(2027, 1, 7, 19, 30, 0),
            Visit_Status__c = 'Scheduled'
        );
        Property_Visit__c v3 = new Property_Visit__c(
            Buyer_Profile__c = bp.Id, Property__c = prop.Id,
            Visit_DateTime__c = Datetime.newInstanceGmt(2027, 1, 10, 23, 0, 0),
            Visit_Status__c = 'Scheduled'
        );
        insert new List<Property_Visit__c>{ v1, v2, v3 };

        Test.startTest();
        QailloSalesRepBriefingAction.Response res = QailloSalesRepBriefingAction.getDailyBriefing(
            new List<QailloSalesRepBriefingAction.Request>{ new QailloSalesRepBriefingAction.Request() }
        )[0];
        Test.stopTest();

        System.assertEquals(true, res.success);
        Map<String, Object> parsed = (Map<String, Object>) JSON.deserializeUntyped(res.briefingDetails);
        List<Object> visits = (List<Object>) parsed.get('upcomingVisits');
        System.assertEquals(3, visits.size());

        Map<String, Object> m1 = (Map<String, Object>) visits[0];
        Map<String, Object> m2 = (Map<String, Object>) visits[1];
        Map<String, Object> m3 = (Map<String, Object>) visits[2];
        System.assertEquals('2027-01-05 11:30 PM IST', (String) m1.get('visitDateTimeIST'));
        System.assertEquals('Asia/Kolkata', (String) m1.get('displayTimezone'));
        System.assertEquals('2027-01-08 01:00 AM IST', (String) m2.get('visitDateTimeIST'));
        System.assertEquals('2027-01-11 04:30 AM IST', (String) m3.get('visitDateTimeIST'));
    }
}

