@IsTest
private class QailloLeadManagementTest {
    @IsTest
    static void testCreateAndSearchLeadAndBuyerProfileLink() {
        // 0. Unconfirmed Lead creation rejected by Flow and Apex without DML
        Flow.Interview unconfirmedFlow = Flow.Interview.createInterview(
            'Qaillo_CreateLead',
            new Map<String, Object>{
                'inFirstName' => 'Unconfirmed',
                'inLastName' => 'Lead',
                'inEmail' => 'unconfirmed.v11@example.com',
                'inPhone' => '+91-9840990000',
                'isConfirmed' => false
            }
        );
        Test.startTest();
        unconfirmedFlow.start();
        System.assertEquals(false, (Boolean) unconfirmedFlow.getVariableValue('outSuccess'));
        System.assertEquals('CONFIRMATION_REQUIRED', (String) unconfirmedFlow.getVariableValue('outErrorCode'));
        System.assertEquals(0, [SELECT COUNT() FROM Lead WHERE Email = 'unconfirmed.v11@example.com']);

        QailloCreateLeadFlowAction.Request unconfApex = new QailloCreateLeadFlowAction.Request();
        unconfApex.firstName = 'Unconfirmed';
        unconfApex.lastName = 'Apex';
        unconfApex.email = 'unconfirmed.v11@example.com';
        unconfApex.phone = '+91-9840990000';
        QailloCreateLeadFlowAction.Response unconfApexRes = QailloCreateLeadFlowAction.createLead(
            new List<QailloCreateLeadFlowAction.Request>{ unconfApex }
        )[0];
        System.assertEquals(false, unconfApexRes.outSuccess);
        System.assertEquals('CONFIRMATION_REQUIRED', unconfApexRes.outErrorCode);

        // 1. Valid Lead creation via Flow
        Flow.Interview createFlow = Flow.Interview.createInterview(
            'Qaillo_CreateLead',
            new Map<String, Object>{
                'inFirstName' => 'Rohan',
                'inLastName' => 'Mehta',
                'inCompany' => 'Individual Buyer',
                'inEmail' => 'rohan.mehta.v11@example.com',
                'inPhone' => '+91-9840990001',
                'inStatus' => 'Open - Not Contacted',
                'inDescription' => 'Looking for 2BHK in Chennai',
                'isConfirmed' => true
            }
        );
        createFlow.start();
        Boolean createdOk = (Boolean) createFlow.getVariableValue('outSuccess');
        String createdLeadId = (String) createFlow.getVariableValue('outRecordId');
        System.assertEquals(true, createdOk);
        System.assertNotEquals(null, createdLeadId);

        // 2. Duplicate Lead detection (same email)
        Flow.Interview dupFlow = Flow.Interview.createInterview(
            'Qaillo_CreateLead',
            new Map<String, Object>{
                'inFirstName' => 'Rohan',
                'inLastName' => 'Mehta',
                'inEmail' => 'rohan.mehta.v11@example.com',
                'inPhone' => '+91-9840990002',
                'isConfirmed' => true
            }
        );
        dupFlow.start();
        System.assertEquals(false, (Boolean) dupFlow.getVariableValue('outSuccess'));
        System.assertEquals('DUPLICATE_LEAD', (String) dupFlow.getVariableValue('outErrorCode'));

        // 3. Missing mandatory fields
        Flow.Interview missingFlow = Flow.Interview.createInterview(
            'Qaillo_CreateLead',
            new Map<String, Object>{ 'inFirstName' => 'NoLast', 'isConfirmed' => true }
        );
        missingFlow.start();
        System.assertEquals(false, (Boolean) missingFlow.getVariableValue('outSuccess'));
        System.assertEquals('MISSING_REQUIRED_INPUT', (String) missingFlow.getVariableValue('outErrorCode'));

        // 4. Search Lead by email, phone, Lead ID, and multiple matching Leads
        Lead secondRohan = new Lead(
            FirstName = 'Rohan',
            LastName = 'Mehta',
            Company = 'Individual Buyer',
            Email = 'rohan.other.v11@example.com',
            Phone = '+91-9840990003',
            Status = 'Open - Not Contacted'
        );
        Database.DMLOptions opts = new Database.DMLOptions();
        opts.DuplicateRuleHeader.allowSave = true;
        Database.insert(secondRohan, opts);

        QailloSearchLeadAction.Request byEmail = new QailloSearchLeadAction.Request();
        byEmail.email = 'rohan.mehta.v11@example.com';

        QailloSearchLeadAction.Request byPhone = new QailloSearchLeadAction.Request();
        byPhone.phone = '+91-9840990001';

        QailloSearchLeadAction.Request byId = new QailloSearchLeadAction.Request();
        byId.leadId = createdLeadId;

        QailloSearchLeadAction.Request multiName = new QailloSearchLeadAction.Request();
        multiName.name = 'Rohan Mehta';

        QailloSearchLeadAction.Request badId = new QailloSearchLeadAction.Request();
        badId.leadId = 'bad-id';

        QailloSearchLeadAction.Request wrongTypeId = new QailloSearchLeadAction.Request();
        wrongTypeId.leadId = String.valueOf(UserInfo.getUserId());

        QailloSearchLeadAction.Request emptyReq = new QailloSearchLeadAction.Request();

        QailloSearchLeadAction.Request notFoundReq = new QailloSearchLeadAction.Request();
        notFoundReq.email = 'nobody.nowhere.v11@example.com';

        List<QailloSearchLeadAction.Response> sRes = QailloSearchLeadAction.searchLeads(
            new List<QailloSearchLeadAction.Request>{ byEmail, byPhone, byId, multiName, badId, wrongTypeId, emptyReq, notFoundReq }
        );
        System.assertEquals(true, sRes[0].leadFound);
        System.assertEquals(createdLeadId, sRes[0].leadId);
        System.assertEquals(true, sRes[1].leadFound);
        System.assertEquals(true, sRes[2].leadFound);
        System.assertEquals(true, sRes[3].success);
        System.assertEquals(false, sRes[3].leadFound);
        System.assert(sRes[3].leadCount >= 2);
        System.assertEquals(false, sRes[4].success);
        System.assertEquals(false, sRes[5].success);
        System.assertEquals(false, sRes[6].success);
        System.assertEquals(true, sRes[7].success);
        System.assertEquals(false, sRes[7].leadFound);
        System.assertEquals(0, QailloSearchLeadAction.searchLeads(null).size());

        // Invalid status & null input on createLead
        QailloCreateLeadFlowAction.Request badStatusReq = new QailloCreateLeadFlowAction.Request();
        badStatusReq.firstName = 'Bad';
        badStatusReq.lastName = 'Status';
        badStatusReq.email = 'badstatus.v11@example.com';
        badStatusReq.phone = '+91-9840990077';
        badStatusReq.status = 'Invalid Status';
        badStatusReq.isConfirmed = true;
        QailloCreateLeadFlowAction.Response badStatusRes = QailloCreateLeadFlowAction.createLead(
            new List<QailloCreateLeadFlowAction.Request>{ badStatusReq }
        )[0];
        System.assertEquals(false, badStatusRes.outSuccess);
        System.assertEquals('INVALID_STATUS', badStatusRes.outErrorCode);
        System.assertEquals(0, QailloCreateLeadFlowAction.createLead(null).size());

        // 5. Link new Lead to Buyer_Profile__c via existing Qaillo_CreateBuyerProfile Flow
        Flow.Interview bpFlow = Flow.Interview.createInterview(
            'Qaillo_CreateBuyerProfile',
            new Map<String, Object>{
                'inBuyerName' => 'Rohan Mehta',
                'inLeadId' => createdLeadId,
                'inEmail' => 'rohan.mehta.v11@example.com',
                'inPhone' => '+91-9840990001',
                'inBudgetMin' => 4000000,
                'inBudgetMax' => 6000000,
                'inPreferredCity' => 'Chennai'
            }
        );
        bpFlow.start();
        System.assertEquals(true, (Boolean) bpFlow.getVariableValue('outSuccess'));

        // 6. Permission failure via System.runAs
        Profile minProf = [SELECT Id FROM Profile WHERE Name = 'Minimum Access - Salesforce' LIMIT 1];
        User restricted = new User(
            FirstName = 'Lead', LastName = 'Restricted', Email = 'leadrest@qaillotest.example.com',
            Username = 'leadrest.' + System.currentTimeMillis() + '@qaillotest.example.com',
            Alias = 'lrest', TimeZoneSidKey = 'Asia/Kolkata', LocaleSidKey = 'en_IN',
            EmailEncodingKey = 'UTF-8', LanguageLocaleKey = 'en_US', ProfileId = minProf.Id
        );
        System.runAs(restricted) {
            QailloCreateLeadFlowAction.Request rReq = new QailloCreateLeadFlowAction.Request();
            rReq.firstName = 'Test';
            rReq.lastName = 'Denied';
            rReq.email = 'denied@example.com';
            rReq.phone = '+91-9840990099';
            rReq.isConfirmed = true;
            QailloCreateLeadFlowAction.Response rRes = QailloCreateLeadFlowAction.createLead(
                new List<QailloCreateLeadFlowAction.Request>{ rReq }
            )[0];
            System.assertEquals(false, rRes.outSuccess);
            System.assertEquals(false, QailloSearchLeadAction.searchLeads(new List<QailloSearchLeadAction.Request>{ byEmail })[0].success);
        }
        Test.stopTest();
    }
}
