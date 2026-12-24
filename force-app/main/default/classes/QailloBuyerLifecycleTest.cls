@IsTest
private class QailloBuyerLifecycleTest {
    @IsTest
    static void testActivateDeactivateBuyerAndPreserveDataAndSecurity() {
        Property__c prop = QailloTestDataFactory.buildProperty(
            'Lifecycle Apt', 'Chennai', 'Adyar', 'Apartment', 5200000, 2, 'Near Schools', 'Available'
        );
        insert prop;
        Buyer_Profile__c bp = QailloTestDataFactory.createBuyerProfile(
            'Lifecycle Buyer', 4000000, 6000000, 'Chennai', 'Adyar', 'Apartment', 2, 'Near Schools'
        );
        insert new Property_Interest__c(
            Buyer_Profile__c = bp.Id, Property__c = prop.Id, Match_Score__c = 90, Interest_Status__c = 'Interested'
        );

        Test.startTest();
        // 0. Unconfirmed buyer status change rejected by Flow and Apex without modifying record
        Flow.Interview unconfFlow = Flow.Interview.createInterview(
            'Qaillo_UpdateBuyerStatus',
            new Map<String, Object>{
                'inBuyerProfileId' => String.valueOf(bp.Id),
                'inNewStatus' => 'Inactive',
                'isConfirmed' => false
            }
        );
        unconfFlow.start();
        System.assertEquals(false, (Boolean) unconfFlow.getVariableValue('outSuccess'));
        System.assertEquals('CONFIRMATION_REQUIRED', (String) unconfFlow.getVariableValue('outErrorCode'));
        System.assertEquals('Active', [SELECT Buyer_Status__c FROM Buyer_Profile__c WHERE Id = :bp.Id].Buyer_Status__c);

        QailloUpdateBuyerStatusAction.Request unconfApex = new QailloUpdateBuyerStatusAction.Request();
        unconfApex.buyerProfileId = String.valueOf(bp.Id);
        unconfApex.newStatus = 'Inactive';
        QailloUpdateBuyerStatusAction.Response unconfApexRes = QailloUpdateBuyerStatusAction.updateBuyerStatus(
            new List<QailloUpdateBuyerStatusAction.Request>{ unconfApex }
        )[0];
        System.assertEquals(false, unconfApexRes.outSuccess);
        System.assertEquals('CONFIRMATION_REQUIRED', unconfApexRes.outErrorCode);

        // 1. Deactivate Active buyer via Flow
        Flow.Interview deactFlow = Flow.Interview.createInterview(
            'Qaillo_UpdateBuyerStatus',
            new Map<String, Object>{
                'inBuyerProfileId' => String.valueOf(bp.Id),
                'inNewStatus' => 'Inactive',
                'isConfirmed' => true
            }
        );
        deactFlow.start();
        System.assertEquals(true, (Boolean) deactFlow.getVariableValue('outSuccess'));
        Buyer_Profile__c afterDeact = [
            SELECT Buyer_Status__c, Budget_Max__c, Preferred_City__c
            FROM Buyer_Profile__c
            WHERE Id = :bp.Id
        ];
        System.assertEquals('Inactive', afterDeact.Buyer_Status__c);
        System.assertEquals(6000000, afterDeact.Budget_Max__c);
        System.assertEquals('Chennai', afterDeact.Preferred_City__c);
        System.assertEquals(1, [SELECT COUNT() FROM Property_Interest__c WHERE Buyer_Profile__c = :bp.Id]);

        // 2. Activate Inactive buyer via Flow
        Flow.Interview actFlow = Flow.Interview.createInterview(
            'Qaillo_UpdateBuyerStatus',
            new Map<String, Object>{
                'inBuyerProfileId' => String.valueOf(bp.Id),
                'inNewStatus' => 'Active',
                'isConfirmed' => true
            }
        );
        actFlow.start();
        System.assertEquals(true, (Boolean) actFlow.getVariableValue('outSuccess'));
        System.assertEquals('Active', [SELECT Buyer_Status__c FROM Buyer_Profile__c WHERE Id = :bp.Id].Buyer_Status__c);

        // 3. Reject invalid status, missing input, invalid ID, same-status transition, and null list
        Flow.Interview badStatusFlow = Flow.Interview.createInterview(
            'Qaillo_UpdateBuyerStatus',
            new Map<String, Object>{
                'inBuyerProfileId' => String.valueOf(bp.Id),
                'inNewStatus' => 'Deleted',
                'isConfirmed' => true
            }
        );
        badStatusFlow.start();
        System.assertEquals(false, (Boolean) badStatusFlow.getVariableValue('outSuccess'));
        System.assertEquals('INVALID_STATUS', (String) badStatusFlow.getVariableValue('outErrorCode'));

        QailloUpdateBuyerStatusAction.Request missingReq = new QailloUpdateBuyerStatusAction.Request();
        missingReq.isConfirmed = true;
        QailloUpdateBuyerStatusAction.Request badIdReq = new QailloUpdateBuyerStatusAction.Request();
        badIdReq.buyerProfileId = 'bad-buyer-id';
        badIdReq.newStatus = 'Inactive';
        badIdReq.isConfirmed = true;
        QailloUpdateBuyerStatusAction.Request sameStatusReq = new QailloUpdateBuyerStatusAction.Request();
        sameStatusReq.buyerProfileId = String.valueOf(bp.Id);
        sameStatusReq.newStatus = 'Active';
        sameStatusReq.isConfirmed = true;
        List<QailloUpdateBuyerStatusAction.Response> extraBuyerRes = QailloUpdateBuyerStatusAction.updateBuyerStatus(
            new List<QailloUpdateBuyerStatusAction.Request>{ missingReq, badIdReq, sameStatusReq }
        );
        System.assertEquals('MISSING_REQUIRED_INPUT', extraBuyerRes[0].outErrorCode);
        System.assertEquals('INVALID_ID', extraBuyerRes[1].outErrorCode);
        System.assertEquals('INVALID_TRANSITION', extraBuyerRes[2].outErrorCode);
        System.assertEquals(0, QailloUpdateBuyerStatusAction.updateBuyerStatus(null).size());

        // 4. Reject unauthorized update via System.runAs
        Profile stdProf = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        User restricted = new User(
            FirstName = 'BuyerLife', LastName = 'Denied', Email = 'blifedenied@qaillotest.example.com',
            Username = 'blifedenied.' + System.currentTimeMillis() + '@qaillotest.example.com',
            Alias = 'blden', TimeZoneSidKey = 'Asia/Kolkata', LocaleSidKey = 'en_IN',
            EmailEncodingKey = 'UTF-8', LanguageLocaleKey = 'en_US', ProfileId = stdProf.Id
        );
        System.runAs(restricted) {
            QailloUpdateBuyerStatusAction.Request rReq = new QailloUpdateBuyerStatusAction.Request();
            rReq.buyerProfileId = String.valueOf(bp.Id);
            rReq.newStatus = 'Inactive';
            rReq.isConfirmed = true;
            QailloUpdateBuyerStatusAction.Response rRes = QailloUpdateBuyerStatusAction.updateBuyerStatus(
                new List<QailloUpdateBuyerStatusAction.Request>{ rReq }
            )[0];
            System.assertEquals(false, rRes.outSuccess);
        }
        Test.stopTest();
    }
}
