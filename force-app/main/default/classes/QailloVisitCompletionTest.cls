@IsTest
private class QailloVisitCompletionTest {
    @IsTest
    static void testCompleteVisitCancelledInvalidFeedbackAndSecurity() {
        Property__c prop = QailloTestDataFactory.buildProperty(
            'Visit Complete Apt', 'Chennai', 'Adyar', 'Apartment', 5500000, 2, 'Near Schools', 'Available'
        );
        insert prop;
        Buyer_Profile__c bp = QailloTestDataFactory.createBuyerProfile(
            'Visit Buyer', 4000000, 6000000, 'Chennai', 'Adyar', 'Apartment', 2, 'Near Schools'
        );
        Property_Visit__c eligibleVisit = new Property_Visit__c(
            Buyer_Profile__c = bp.Id,
            Property__c = prop.Id,
            Visit_DateTime__c = System.now().addDays(2),
            Visit_Status__c = 'Scheduled',
            Notes__c = 'Initial scheduled visit'
        );
        Property_Visit__c cancelledVisit = new Property_Visit__c(
            Buyer_Profile__c = bp.Id,
            Property__c = prop.Id,
            Visit_DateTime__c = System.now().addDays(5),
            Visit_Status__c = 'Cancelled',
            Cancellation_Reason__c = 'Buyer rescheduled'
        );
        insert new List<Property_Visit__c>{ eligibleVisit, cancelledVisit };

        Test.startTest();
        // 0. Unconfirmed visit completion rejected by Flow and Apex without modifying record
        Flow.Interview unconfFlow = Flow.Interview.createInterview(
            'Qaillo_CompletePropertyVisit',
            new Map<String, Object>{
                'inVisitId' => String.valueOf(eligibleVisit.Id),
                'isConfirmed' => false
            }
        );
        unconfFlow.start();
        System.assertEquals(false, (Boolean) unconfFlow.getVariableValue('outSuccess'));
        System.assertEquals('CONFIRMATION_REQUIRED', (String) unconfFlow.getVariableValue('outErrorCode'));
        System.assertEquals('Scheduled', [SELECT Visit_Status__c FROM Property_Visit__c WHERE Id = :eligibleVisit.Id].Visit_Status__c);

        QailloCompleteVisitAction.Request unconfApex = new QailloCompleteVisitAction.Request();
        unconfApex.visitId = String.valueOf(eligibleVisit.Id);
        QailloCompleteVisitAction.Response unconfApexRes = QailloCompleteVisitAction.completeVisit(
            new List<QailloCompleteVisitAction.Request>{ unconfApex }
        )[0];
        System.assertEquals(false, unconfApexRes.outSuccess);
        System.assertEquals('CONFIRMATION_REQUIRED', unconfApexRes.outErrorCode);

        // 1. Complete eligible Scheduled visit via Flow
        Flow.Interview compFlow = Flow.Interview.createInterview(
            'Qaillo_CompletePropertyVisit',
            new Map<String, Object>{
                'inVisitId' => String.valueOf(eligibleVisit.Id),
                'inCompletionNotes' => 'Buyer attended walkthrough.',
                'isConfirmed' => true
            }
        );
        compFlow.start();
        System.assertEquals(true, (Boolean) compFlow.getVariableValue('outSuccess'));
        Property_Visit__c saved = [SELECT Visit_Status__c, Notes__c FROM Property_Visit__c WHERE Id = :eligibleVisit.Id];
        System.assertEquals('Completed', saved.Visit_Status__c);
        System.assert(saved.Notes__c.contains('Buyer attended walkthrough.'));

        // 2. Reject cancelled visit
        Flow.Interview cancFlow = Flow.Interview.createInterview(
            'Qaillo_CompletePropertyVisit',
            new Map<String, Object>{ 'inVisitId' => String.valueOf(cancelledVisit.Id), 'isConfirmed' => true }
        );
        cancFlow.start();
        System.assertEquals(false, (Boolean) cancFlow.getVariableValue('outSuccess'));
        System.assertEquals('INVALID_TRANSITION', (String) cancFlow.getVariableValue('outErrorCode'));

        // 3. Reject invalid visit ID, missing ID, not found, and null list
        Flow.Interview badFlow = Flow.Interview.createInterview(
            'Qaillo_CompletePropertyVisit',
            new Map<String, Object>{ 'inVisitId' => 'bad-visit-id', 'isConfirmed' => true }
        );
        badFlow.start();
        System.assertEquals(false, (Boolean) badFlow.getVariableValue('outSuccess'));
        System.assertEquals('INVALID_ID', (String) badFlow.getVariableValue('outErrorCode'));

        QailloCompleteVisitAction.Request missingReq = new QailloCompleteVisitAction.Request();
        missingReq.isConfirmed = true;
        QailloCompleteVisitAction.Request wrongTypeReq = new QailloCompleteVisitAction.Request();
        wrongTypeReq.visitId = String.valueOf(bp.Id);
        wrongTypeReq.isConfirmed = true;
        List<QailloCompleteVisitAction.Response> extraComp = QailloCompleteVisitAction.completeVisit(
            new List<QailloCompleteVisitAction.Request>{ missingReq, wrongTypeReq }
        );
        System.assertEquals('MISSING_REQUIRED_INPUT', extraComp[0].outErrorCode);
        System.assertEquals('INVALID_ID', extraComp[1].outErrorCode);
        System.assertEquals(0, QailloCompleteVisitAction.completeVisit(null).size());

        // 4. Preserve existing feedback functionality
        Flow.Interview fbFlow = Flow.Interview.createInterview(
            'Qaillo_RecordPropertyFeedback',
            new Map<String, Object>{
                'inBuyerProfileId' => String.valueOf(bp.Id),
                'inPropertyId' => String.valueOf(prop.Id),
                'inVisitId' => String.valueOf(eligibleVisit.Id),
                'inRating' => 5,
                'inComments' => 'Great apartment',
                'inInterestLevel' => 'High',
                'inNextAction' => 'Prepare offer'
            }
        );
        fbFlow.start();
        System.assertEquals(true, (Boolean) fbFlow.getVariableValue('outSuccess'));

        // 5. Reject unauthorized update via System.runAs
        Profile stdProf = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        User restricted = new User(
            FirstName = 'VisitComp', LastName = 'Denied', Email = 'vcompdenied@qaillotest.example.com',
            Username = 'vcompdenied.' + System.currentTimeMillis() + '@qaillotest.example.com',
            Alias = 'vcden', TimeZoneSidKey = 'Asia/Kolkata', LocaleSidKey = 'en_IN',
            EmailEncodingKey = 'UTF-8', LanguageLocaleKey = 'en_US', ProfileId = stdProf.Id
        );
        System.runAs(restricted) {
            QailloCompleteVisitAction.Request rReq = new QailloCompleteVisitAction.Request();
            rReq.visitId = String.valueOf(eligibleVisit.Id);
            rReq.isConfirmed = true;
            QailloCompleteVisitAction.Response rRes = QailloCompleteVisitAction.completeVisit(
                new List<QailloCompleteVisitAction.Request>{ rReq }
            )[0];
            System.assertEquals(false, rRes.outSuccess);
        }
        Test.stopTest();
    }
}
