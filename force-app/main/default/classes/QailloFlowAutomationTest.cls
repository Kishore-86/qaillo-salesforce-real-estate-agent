/**
 * @description Comprehensive end-to-end tests for all 8 Qaillo autolaunched Flows
 *              and their supporting @InvocableMethod Apex actions.
 */
@IsTest
private class QailloFlowAutomationTest {
    @IsTest
    static void testCreateAndUpdateBuyerProfileFlows() {
        Lead ld = new Lead(
            FirstName = 'Priya',
            LastName = 'Raman',
            Company = 'Individual',
            Email = 'priya.raman@qaillotest.example.com',
            Phone = '9840012345',
            Status = 'Open - Not Contacted'
        );
        insert ld;

        // 1. Negative: missing Lead/Contact
        Flow.Interview badCreate = Flow.Interview.createInterview(
            'Qaillo_CreateBuyerProfile',
            new Map<String, Object>{ 'inBuyerName' => 'Priya Raman' }
        );
        badCreate.start();
        System.assertEquals(false, (Boolean) badCreate.getVariableValue('outSuccess'));
        System.assertEquals('VALIDATION_ERROR', (String) badCreate.getVariableValue('outErrorCode'));

        // 2. Positive: Qaillo_CreateBuyerProfile
        Flow.Interview goodCreate = Flow.Interview.createInterview(
            'Qaillo_CreateBuyerProfile',
            new Map<String, Object>{
                'inBuyerName' => 'Priya Raman',
                'inLeadId' => String.valueOf(ld.Id),
                'inEmail' => ld.Email,
                'inPhone' => ld.Phone,
                'inBudgetMin' => 4000000,
                'inBudgetMax' => 6000000,
                'inPreferredCity' => 'Chennai',
                'inPreferredLocations' => 'Adyar, Velachery',
                'inPropertyType' => 'Apartment',
                'inBedroomsRequired' => 2,
                'inPreferredAmenities' => 'Near Schools;Parking'
            }
        );
        Test.startTest();
        goodCreate.start();
        String profileId = (String) goodCreate.getVariableValue('outRecordId');
        System.assertEquals(true, (Boolean) goodCreate.getVariableValue('outSuccess'));
        System.assertNotEquals(null, profileId);

        // 3. Positive: Qaillo_UpdateBuyerProfile (only update BudgetMax, preserve City & Amenities!)
        Flow.Interview goodUpdate = Flow.Interview.createInterview(
            'Qaillo_UpdateBuyerProfile',
            new Map<String, Object>{
                'inBuyerProfileId' => profileId,
                'inBudgetMax' => 6500000
            }
        );
        goodUpdate.start();
        Test.stopTest();

        System.assertEquals(true, (Boolean) goodUpdate.getVariableValue('outSuccess'));
        Buyer_Profile__c updated = [
            SELECT Budget_Min__c, Budget_Max__c, Preferred_City__c, Preferred_Amenities__c
            FROM Buyer_Profile__c
            WHERE Id = :profileId
        ];
        System.assertEquals(6500000, updated.Budget_Max__c);
        System.assertEquals(4000000, updated.Budget_Min__c, 'Unsupplied Budget_Min must be preserved.');
        System.assertEquals('Chennai', updated.Preferred_City__c, 'Unsupplied Preferred_City must be preserved.');
        System.assertEquals('Near Schools;Parking', updated.Preferred_Amenities__c, 'Unsupplied Amenities must be preserved.');

        // 4. Negative: Qaillo_UpdateBuyerProfile with invalid budget
        Flow.Interview badUpdate = Flow.Interview.createInterview(
            'Qaillo_UpdateBuyerProfile',
            new Map<String, Object>{
                'inBuyerProfileId' => profileId,
                'inBudgetMax' => 1000000
            }
        );
        badUpdate.start();
        System.assertEquals(false, (Boolean) badUpdate.getVariableValue('outSuccess'));
    }

    @IsTest
    static void testRegisterPropertyInterestFlow() {
        Property__c avail = QailloTestDataFactory.buildProperty('Interest Apt', 'Chennai', 'Adyar', 'Apartment', 5800000, 2, 'Near Schools', 'Available');
        Property__c sold = QailloTestDataFactory.buildProperty('Sold Apt', 'Chennai', 'Adyar', 'Apartment', 5800000, 2, 'Near Schools', 'Sold');
        insert new List<Property__c>{ avail, sold };
        Buyer_Profile__c bp = QailloTestDataFactory.createBuyerProfile('Ananya', 4500000, 6000000, 'Chennai', 'Adyar', 'Apartment', 2, 'Near Schools');

        Test.startTest();
        // 1. Register new interest
        Flow.Interview reg1 = Flow.Interview.createInterview(
            'Qaillo_RegisterPropertyInterest',
            new Map<String, Object>{
                'inBuyerProfileId' => String.valueOf(bp.Id),
                'inPropertyId' => String.valueOf(avail.Id),
                'inMatchScore' => 96.0,
                'inInterestStatus' => 'Interested'
            }
        );
        reg1.start();
        System.assertEquals(true, (Boolean) reg1.getVariableValue('outSuccess'));
        String interestId1 = (String) reg1.getVariableValue('outRecordId');

        // 2. Duplicate prevention: re-registering updates existing record instead of creating a second one
        Flow.Interview reg2 = Flow.Interview.createInterview(
            'Qaillo_RegisterPropertyInterest',
            new Map<String, Object>{
                'inBuyerProfileId' => String.valueOf(bp.Id),
                'inPropertyId' => String.valueOf(avail.Id),
                'inInterestStatus' => 'Shortlisted'
            }
        );
        reg2.start();
        System.assertEquals(true, (Boolean) reg2.getVariableValue('outSuccess'));
        System.assertEquals(interestId1, (String) reg2.getVariableValue('outRecordId'));

        // 3. Reject unavailable property
        Flow.Interview regSold = Flow.Interview.createInterview(
            'Qaillo_RegisterPropertyInterest',
            new Map<String, Object>{
                'inBuyerProfileId' => String.valueOf(bp.Id),
                'inPropertyId' => String.valueOf(sold.Id)
            }
        );
        regSold.start();
        Test.stopTest();

        System.assertEquals(false, (Boolean) regSold.getVariableValue('outSuccess'));
        System.assertEquals('PROPERTY_UNAVAILABLE', (String) regSold.getVariableValue('outErrorCode'));
        System.assertEquals(1, [SELECT COUNT() FROM Property_Interest__c WHERE Buyer_Profile__c = :bp.Id]);

        // 4. Reject invalid match score (> 100)
        Flow.Interview regBadScore = Flow.Interview.createInterview(
            'Qaillo_RegisterPropertyInterest',
            new Map<String, Object>{
                'inBuyerProfileId' => String.valueOf(bp.Id),
                'inPropertyId' => String.valueOf(avail.Id),
                'inMatchScore' => 150
            }
        );
        regBadScore.start();
        System.assertEquals(false, (Boolean) regBadScore.getVariableValue('outSuccess'));
        System.assertEquals('INVALID_SCORE', (String) regBadScore.getVariableValue('outErrorCode'));
    }

    @IsTest
    static void testVisitFlowsAndFeedbackAndTaskFlows() {
        Property__c prop = QailloTestDataFactory.buildProperty('Visit Flow Apt', 'Chennai', 'Adyar', 'Apartment', 5800000, 2, 'Near Schools', 'Available');
        insert prop;
        Buyer_Profile__c bp = QailloTestDataFactory.createBuyerProfile('Ananya', 4500000, 6000000, 'Chennai', 'Adyar', 'Apartment', 2, 'Near Schools');
        Buyer_Profile__c otherBp = QailloTestDataFactory.createBuyerProfile('Other', 4500000, 6000000, 'Chennai', 'Adyar', 'Apartment', 2, 'Near Schools');

        Datetime slot1 = System.now().addDays(2);
        Datetime slot2 = System.now().addDays(4);

        Test.startTest();
        // 1. Schedule Visit
        Flow.Interview sched = Flow.Interview.createInterview(
            'Qaillo_SchedulePropertyVisit',
            new Map<String, Object>{
                'inBuyerProfileId' => String.valueOf(bp.Id),
                'inPropertyId' => String.valueOf(prop.Id),
                'inVisitDateTime' => slot1,
                'inAssignedRepId' => String.valueOf(UserInfo.getUserId()),
                'inNotes' => 'Flow visit test'
            }
        );
        sched.start();
        System.assertEquals(true, (Boolean) sched.getVariableValue('outSuccess'));
        String visitId = (String) sched.getVariableValue('outRecordId');

        // 2. Reschedule Visit
        Flow.Interview resched = Flow.Interview.createInterview(
            'Qaillo_ReschedulePropertyVisit',
            new Map<String, Object>{
                'inVisitId' => visitId,
                'inNewVisitDateTime' => slot2
            }
        );
        resched.start();
        System.assertEquals(true, (Boolean) resched.getVariableValue('outSuccess'));

        // 3. Feedback: Negative mismatch (otherBp != bp)
        Flow.Interview badFb = Flow.Interview.createInterview(
            'Qaillo_RecordPropertyFeedback',
            new Map<String, Object>{
                'inBuyerProfileId' => String.valueOf(otherBp.Id),
                'inPropertyId' => String.valueOf(prop.Id),
                'inVisitId' => visitId,
                'inRating' => 5,
                'inInterestLevel' => 'High'
            }
        );
        badFb.start();
        System.assertEquals(false, (Boolean) badFb.getVariableValue('outSuccess'));
        System.assertEquals('VISIT_MISMATCH', (String) badFb.getVariableValue('outErrorCode'));

        // 4. Feedback: Positive
        Flow.Interview goodFb = Flow.Interview.createInterview(
            'Qaillo_RecordPropertyFeedback',
            new Map<String, Object>{
                'inBuyerProfileId' => String.valueOf(bp.Id),
                'inPropertyId' => String.valueOf(prop.Id),
                'inVisitId' => visitId,
                'inRating' => 5,
                'inComments' => 'Loved the natural light',
                'inInterestLevel' => 'High',
                'inNextAction' => 'Send floor plan'
            }
        );
        goodFb.start();
        System.assertEquals(true, (Boolean) goodFb.getVariableValue('outSuccess'));
        System.assertNotEquals(null, goodFb.getVariableValue('outRecordId'));

        // 5. Cancel Visit
        Flow.Interview cancel = Flow.Interview.createInterview(
            'Qaillo_CancelPropertyVisit',
            new Map<String, Object>{
                'inVisitId' => visitId,
                'inCancellationReason' => 'Schedule changed'
            }
        );
        cancel.start();
        System.assertEquals(true, (Boolean) cancel.getVariableValue('outSuccess'));
        System.assertEquals('Cancelled', [SELECT Visit_Status__c FROM Property_Visit__c WHERE Id = :visitId].Visit_Status__c);

        // 6. Follow-Up Task: Positive & Negative
        Flow.Interview badTask = Flow.Interview.createInterview(
            'Qaillo_CreateFollowUpTask',
            new Map<String, Object>{
                'inSubject' => '',
                'inDueDate' => Date.today().addDays(2),
                'inAssignedUserId' => String.valueOf(UserInfo.getUserId())
            }
        );
        badTask.start();
        System.assertEquals(false, (Boolean) badTask.getVariableValue('outSuccess'));

        Flow.Interview goodTask = Flow.Interview.createInterview(
            'Qaillo_CreateFollowUpTask',
            new Map<String, Object>{
                'inSubject' => 'Send floor plan to Ananya',
                'inDescription' => 'Follow up after Adyar visit',
                'inDueDate' => Date.today().addDays(2),
                'inAssignedUserId' => String.valueOf(UserInfo.getUserId()),
                'inWhoId' => String.valueOf(bp.Lead__c)
            }
        );
        goodTask.start();
        Test.stopTest();

        System.assertEquals(true, (Boolean) goodTask.getVariableValue('outSuccess'), (String) goodTask.getVariableValue('outMessage'));
        String taskId = (String) goodTask.getVariableValue('outRecordId');
        Task createdTask = [SELECT Subject, WhoId, WhatId, Status FROM Task WHERE Id = :taskId];
        System.assertEquals('Send floor plan to Ananya', createdTask.Subject);
        System.assertEquals(bp.Lead__c, createdTask.WhoId);
    }
}
