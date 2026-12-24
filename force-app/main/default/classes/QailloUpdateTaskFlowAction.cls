/**
 * @description Invocable Apex adapter used by Qaillo_UpdateTask Flow.
 *              Performs ownership-aware, Qaillo-scoped updates and completion on Task records
 *              without bypassing CRUD, FLS, or record-level sharing.
 */
public with sharing class QailloUpdateTaskFlowAction {
    private static final Set<String> VALID_STATUSES = new Set<String>{
        'Not Started', 'In Progress', 'Completed', 'Waiting on someone else', 'Deferred'
    };
    private static final Set<String> VALID_PRIORITIES = new Set<String>{
        'High', 'Normal', 'Low'
    };

    public class Request {
        @InvocableVariable(required=true label='Task ID')
        public String taskId;

        @InvocableVariable(required=false label='Subject')
        public String subject;

        @InvocableVariable(required=false label='Description')
        public String description;

        @InvocableVariable(required=false label='Due Date')
        public Date activityDate;

        @InvocableVariable(required=false label='Status')
        public String status;

        @InvocableVariable(required=false label='Priority')
        public String priority;

        @InvocableVariable(required=false label='Mark Completed')
        public Boolean markCompleted;

        @InvocableVariable(required=false label='Is Confirmed')
        public Boolean isConfirmed;
    }

    public class Response {
        @InvocableVariable(label='Success')
        public Boolean outSuccess;

        @InvocableVariable(label='Message')
        public String outMessage;

        @InvocableVariable(label='Record ID')
        public String outRecordId;

        @InvocableVariable(label='Error Code')
        public String outErrorCode;
    }

    @InvocableMethod(
        label='Qaillo Update Task Flow Action'
        description='Updates or completes an authorized Qaillo-related Task in user mode.'
    )
    public static List<Response> updateTask(List<Request> requests) {
        List<Response> responses = new List<Response>();
        if (requests == null) {
            return responses;
        }
        for (Request req : requests) {
            responses.add(processSingle(req));
        }
        return responses;
    }

    private static Response processSingle(Request req) {
        Response res = new Response();
        res.outSuccess = false;

        try {
            if (req == null || req.isConfirmed != true) {
                res.outErrorCode = 'CONFIRMATION_REQUIRED';
                res.outMessage = 'Explicit confirmation (isConfirmed = true) is required before updating or completing a Task.';
                return res;
            }
            if (!Schema.sObjectType.Task.isAccessible() || !Schema.sObjectType.Task.isUpdateable()) {
                res.outErrorCode = 'INSUFFICIENT_ACCESS';
                res.outMessage = 'Insufficient permissions to update Task records.';
                return res;
            }
            if (req == null || String.isBlank(req.taskId)) {
                res.outErrorCode = 'MISSING_REQUIRED_INPUT';
                res.outMessage = 'Task ID is required.';
                return res;
            }

            Id targetId = Id.valueOf(req.taskId.trim());
            if (targetId.getSObjectType() != Task.SObjectType) {
                res.outErrorCode = 'INVALID_ID';
                res.outMessage = 'Invalid Task ID.';
                return res;
            }

            List<Task> existingList = [
                SELECT Id, Subject, Description, ActivityDate, Status, Priority, WhoId, WhatId
                FROM Task
                WHERE Id = :targetId
                WITH USER_MODE
                LIMIT 1
            ];
            if (existingList.isEmpty()) {
                res.outErrorCode = 'NOT_FOUND';
                res.outMessage = 'Task record not found or inaccessible.';
                return res;
            }
            Task existing = existingList[0];

            Set<Id> allowedWhoIds = new Set<Id>();
            Set<Id> allowedWhatIds = new Set<Id>();
            QailloGetTasksAction.collectQailloScope(allowedWhoIds, allowedWhatIds);
            Boolean isQailloTask = (existing.WhoId != null && allowedWhoIds.contains(existing.WhoId))
                || (existing.WhatId != null && allowedWhatIds.contains(existing.WhatId));
            if (!isQailloTask) {
                res.outErrorCode = 'UNRELATED_TASK';
                res.outMessage = 'This Task is not associated with a Qaillo buyer, property, or visit and cannot be modified.';
                return res;
            }

            List<UserRecordAccess> accessList = [
                SELECT RecordId, HasEditAccess
                FROM UserRecordAccess
                WHERE UserId = :UserInfo.getUserId() AND RecordId = :targetId
                LIMIT 1
            ];
            if (accessList.isEmpty() || !accessList[0].HasEditAccess) {
                res.outErrorCode = 'INSUFFICIENT_ACCESS';
                res.outMessage = 'You do not have edit access to this Task record.';
                return res;
            }

            String targetStatus = !String.isBlank(req.status) ? req.status.trim() : null;
            if (req.markCompleted == true) {
                if (existing.Status == 'Completed') {
                    res.outErrorCode = 'ALREADY_COMPLETED';
                    res.outMessage = 'Task is already marked Completed.';
                    return res;
                }
                targetStatus = 'Completed';
            }
            if (targetStatus != null && !VALID_STATUSES.contains(targetStatus)) {
                res.outErrorCode = 'INVALID_STATUS';
                res.outMessage = 'Invalid Task Status: ' + targetStatus;
                return res;
            }

            String targetPriority = !String.isBlank(req.priority) ? req.priority.trim() : null;
            if (targetPriority != null && !VALID_PRIORITIES.contains(targetPriority)) {
                res.outErrorCode = 'INVALID_PRIORITY';
                res.outMessage = 'Invalid Task Priority: ' + targetPriority;
                return res;
            }

            Task toUpdate = new Task(Id = existing.Id);
            Boolean hasChanges = false;
            if (!String.isBlank(req.subject)) {
                toUpdate.Subject = req.subject.trim();
                hasChanges = true;
            }
            if (!String.isBlank(req.description)) {
                toUpdate.Description = req.description.trim();
                hasChanges = true;
            }
            if (req.activityDate != null) {
                toUpdate.ActivityDate = req.activityDate;
                hasChanges = true;
            }
            if (targetStatus != null) {
                toUpdate.Status = targetStatus;
                hasChanges = true;
            }
            if (targetPriority != null) {
                toUpdate.Priority = targetPriority;
                hasChanges = true;
            }

            if (!hasChanges) {
                res.outErrorCode = 'NO_CHANGES';
                res.outMessage = 'Provide at least one Task field to update or set markCompleted=true.';
                return res;
            }

            SObjectAccessDecision decision = Security.stripInaccessible(
                AccessType.UPDATABLE,
                new List<Task>{ toUpdate }
            );
            Database.SaveResult sr = Database.update(decision.getRecords(), false, AccessLevel.USER_MODE)[0];
            if (!sr.isSuccess()) {
                res.outErrorCode = 'UPDATE_FAILED';
                res.outMessage = sr.getErrors()[0].getMessage();
                return res;
            }

            res.outSuccess = true;
            res.outRecordId = String.valueOf(existing.Id);
            res.outMessage = targetStatus == 'Completed'
                ? 'Task marked Completed successfully.'
                : 'Task updated successfully.';
        } catch (StringException e) {
            res.outErrorCode = 'INVALID_ID';
            res.outMessage = 'Invalid Task ID format.';
        } catch (Exception e) {
            res.outErrorCode = 'UPDATE_FAILED';
            res.outMessage = 'Unable to update Task record.';
        }
        return res;
    }
}
