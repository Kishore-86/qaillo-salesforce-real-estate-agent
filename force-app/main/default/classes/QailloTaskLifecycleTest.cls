@IsTest
private class QailloTaskLifecycleTest {
    @IsTest
    static void testRetrieveUpdateCompleteAndSecurity() {
        Buyer_Profile__c bp = QailloTestDataFactory.createBuyerProfile(
            'Task Buyer', 4000000, 6000000, 'Chennai', 'Adyar', 'Apartment', 2, 'Near Schools'
        );
        Task qailloTask = new Task(
            Subject = 'Initial Follow-up',
            Description = 'Call buyer',
            WhoId = bp.Lead__c,
            ActivityDate = Date.today().addDays(2),
            Status = 'Not Started',
            Priority = 'Normal'
        );
        Task unrelatedTask = new Task(
            Subject = 'Unrelated Org Task',
            ActivityDate = Date.today().addDays(1),
            Status = 'Not Started',
            Priority = 'Normal'
        );
        insert new List<Task>{ qailloTask, unrelatedTask };

        Test.startTest();
        // 1. Retrieve Qaillo Task by buyerProfileId
        QailloGetTasksAction.Request getReq = new QailloGetTasksAction.Request();
        getReq.buyerProfileId = String.valueOf(bp.Id);
        QailloGetTasksAction.Response getRes = QailloGetTasksAction.getTasks(
            new List<QailloGetTasksAction.Request>{ getReq }
        )[0];
        System.assertEquals(true, getRes.success);
        System.assertEquals(1, getRes.taskCount);
        System.assert(!getRes.tasks.contains('Unrelated Org Task'));

        // 1b. Unconfirmed Task update rejected by Flow and Apex without modifying record
        Flow.Interview unconfFlow = Flow.Interview.createInterview(
            'Qaillo_UpdateTask',
            new Map<String, Object>{
                'inTaskId' => String.valueOf(qailloTask.Id),
                'inSubject' => 'Should Not Save',
                'isConfirmed' => false
            }
        );
        unconfFlow.start();
        System.assertEquals(false, (Boolean) unconfFlow.getVariableValue('outSuccess'));
        System.assertEquals('CONFIRMATION_REQUIRED', (String) unconfFlow.getVariableValue('outErrorCode'));
        System.assertEquals('Initial Follow-up', [SELECT Subject FROM Task WHERE Id = :qailloTask.Id].Subject);

        QailloUpdateTaskFlowAction.Request unconfApex = new QailloUpdateTaskFlowAction.Request();
        unconfApex.taskId = String.valueOf(qailloTask.Id);
        unconfApex.markCompleted = true;
        QailloUpdateTaskFlowAction.Response unconfApexRes = QailloUpdateTaskFlowAction.updateTask(
            new List<QailloUpdateTaskFlowAction.Request>{ unconfApex }
        )[0];
        System.assertEquals(false, unconfApexRes.outSuccess);
        System.assertEquals('CONFIRMATION_REQUIRED', unconfApexRes.outErrorCode);

        // 2. Update Task fields via Flow
        Flow.Interview updFlow = Flow.Interview.createInterview(
            'Qaillo_UpdateTask',
            new Map<String, Object>{
                'inTaskId' => String.valueOf(qailloTask.Id),
                'inSubject' => 'Updated Follow-up',
                'inPriority' => 'High',
                'inStatus' => 'In Progress',
                'inActivityDate' => Date.today().addDays(4),
                'isConfirmed' => true
            }
        );
        updFlow.start();
        System.assertEquals(true, (Boolean) updFlow.getVariableValue('outSuccess'));

        // 3. Complete Task via Flow
        Flow.Interview compFlow = Flow.Interview.createInterview(
            'Qaillo_UpdateTask',
            new Map<String, Object>{
                'inTaskId' => String.valueOf(qailloTask.Id),
                'inMarkCompleted' => true,
                'isConfirmed' => true
            }
        );
        compFlow.start();
        System.assertEquals(true, (Boolean) compFlow.getVariableValue('outSuccess'));
        Task saved = [SELECT Subject, Priority, Status FROM Task WHERE Id = :qailloTask.Id];
        System.assertEquals('Updated Follow-up', saved.Subject);
        System.assertEquals('High', saved.Priority);
        System.assertEquals('Completed', saved.Status);

        // 4. Reject already completed Task
        Flow.Interview recompFlow = Flow.Interview.createInterview(
            'Qaillo_UpdateTask',
            new Map<String, Object>{
                'inTaskId' => String.valueOf(qailloTask.Id),
                'inMarkCompleted' => true,
                'isConfirmed' => true
            }
        );
        recompFlow.start();
        System.assertEquals(false, (Boolean) recompFlow.getVariableValue('outSuccess'));
        System.assertEquals('ALREADY_COMPLETED', (String) recompFlow.getVariableValue('outErrorCode'));

        // 5. Reject unrelated Task
        Flow.Interview unrelFlow = Flow.Interview.createInterview(
            'Qaillo_UpdateTask',
            new Map<String, Object>{
                'inTaskId' => String.valueOf(unrelatedTask.Id),
                'inMarkCompleted' => true,
                'isConfirmed' => true
            }
        );
        unrelFlow.start();
        System.assertEquals(false, (Boolean) unrelFlow.getVariableValue('outSuccess'));
        System.assertEquals('UNRELATED_TASK', (String) unrelFlow.getVariableValue('outErrorCode'));

        // 6. Invalid Task ID
        Flow.Interview badIdFlow = Flow.Interview.createInterview(
            'Qaillo_UpdateTask',
            new Map<String, Object>{
                'inTaskId' => 'bad-id',
                'inMarkCompleted' => true,
                'isConfirmed' => true
            }
        );
        badIdFlow.start();
        System.assertEquals(false, (Boolean) badIdFlow.getVariableValue('outSuccess'));
        System.assertEquals('INVALID_ID', (String) badIdFlow.getVariableValue('outErrorCode'));

        // 6b. Additional getTasks filters & invalid inputs
        QailloGetTasksAction.Request byTaskId = new QailloGetTasksAction.Request();
        byTaskId.taskId = String.valueOf(qailloTask.Id);
        QailloGetTasksAction.Request byBuyerName = new QailloGetTasksAction.Request();
        byBuyerName.buyerName = 'Task Buyer';
        QailloGetTasksAction.Request missingBuyerName = new QailloGetTasksAction.Request();
        missingBuyerName.buyerName = 'No Such Buyer Name';
        QailloGetTasksAction.Request badBuyerId = new QailloGetTasksAction.Request();
        badBuyerId.buyerProfileId = 'bad-buyer-id';
        QailloGetTasksAction.Request badPropId = new QailloGetTasksAction.Request();
        badPropId.propertyId = 'bad-prop-id';
        QailloGetTasksAction.Request badVisitId = new QailloGetTasksAction.Request();
        badVisitId.visitId = 'bad-visit-id';
        QailloGetTasksAction.Request badTaskId = new QailloGetTasksAction.Request();
        badTaskId.taskId = 'bad-task-id';
        Property__c prop = QailloTestDataFactory.buildProperty(
            'Task Prop', 'Chennai', 'Adyar', 'Apartment', 5000000, 2, 'Near Schools', 'Available'
        );
        insert prop;
        QailloGetTasksAction.Request byPropId = new QailloGetTasksAction.Request();
        byPropId.propertyId = String.valueOf(prop.Id);
        List<QailloGetTasksAction.Response> extraGets = QailloGetTasksAction.getTasks(
            new List<QailloGetTasksAction.Request>{ byTaskId, byBuyerName, missingBuyerName, byPropId, badBuyerId, badPropId, badVisitId, badTaskId }
        );
        System.assertEquals(true, extraGets[0].success);
        System.assertEquals(true, extraGets[1].success);
        System.assertEquals(true, extraGets[2].success);
        System.assertEquals(0, extraGets[2].taskCount);
        System.assertEquals(true, extraGets[3].success);
        System.assertEquals(false, extraGets[4].success);
        System.assertEquals(false, extraGets[5].success);
        System.assertEquals(false, extraGets[6].success);
        System.assertEquals(false, extraGets[7].success);
        System.assertEquals(0, QailloGetTasksAction.getTasks(null).size());

        // 6c. Additional updateTask validations
        QailloUpdateTaskFlowAction.Request missingIdReq = new QailloUpdateTaskFlowAction.Request();
        missingIdReq.isConfirmed = true;
        QailloUpdateTaskFlowAction.Request badStatusReq = new QailloUpdateTaskFlowAction.Request();
        badStatusReq.taskId = String.valueOf(qailloTask.Id);
        badStatusReq.status = 'NotAValidStatus';
        badStatusReq.isConfirmed = true;
        QailloUpdateTaskFlowAction.Request badPrioReq = new QailloUpdateTaskFlowAction.Request();
        badPrioReq.taskId = String.valueOf(qailloTask.Id);
        badPrioReq.priority = 'NotAValidPriority';
        badPrioReq.isConfirmed = true;
        QailloUpdateTaskFlowAction.Request noChangesReq = new QailloUpdateTaskFlowAction.Request();
        noChangesReq.taskId = String.valueOf(qailloTask.Id);
        noChangesReq.isConfirmed = true;
        List<QailloUpdateTaskFlowAction.Response> extraUpds = QailloUpdateTaskFlowAction.updateTask(
            new List<QailloUpdateTaskFlowAction.Request>{ missingIdReq, badStatusReq, badPrioReq, noChangesReq }
        );
        System.assertEquals('MISSING_REQUIRED_INPUT', extraUpds[0].outErrorCode);
        System.assertEquals('INVALID_STATUS', extraUpds[1].outErrorCode);
        System.assertEquals('INVALID_PRIORITY', extraUpds[2].outErrorCode);
        System.assertEquals('NO_CHANGES', extraUpds[3].outErrorCode);
        System.assertEquals(0, QailloUpdateTaskFlowAction.updateTask(null).size());

        // 7. Record access failure via System.runAs
        Profile stdProf = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        User otherUser = new User(
            FirstName = 'Task', LastName = 'Denied', Email = 'taskdenied@qaillotest.example.com',
            Username = 'taskdenied.' + System.currentTimeMillis() + '@qaillotest.example.com',
            Alias = 'tden', TimeZoneSidKey = 'Asia/Kolkata', LocaleSidKey = 'en_IN',
            EmailEncodingKey = 'UTF-8', LanguageLocaleKey = 'en_US', ProfileId = stdProf.Id
        );
        System.runAs(otherUser) {
            QailloUpdateTaskFlowAction.Request secReq = new QailloUpdateTaskFlowAction.Request();
            secReq.taskId = String.valueOf(qailloTask.Id);
            secReq.status = 'In Progress';
            secReq.isConfirmed = true;
            QailloUpdateTaskFlowAction.Response secRes = QailloUpdateTaskFlowAction.updateTask(
                new List<QailloUpdateTaskFlowAction.Request>{ secReq }
            )[0];
            System.assertEquals(false, secRes.outSuccess);
        }
        Test.stopTest();
    }
}
