/**
 * @description Agentforce invocable action: Get Qaillo Tasks (Read-Only).
 *              Retrieves Qaillo-related Tasks by taskId, buyerProfileId, buyerName, propertyId,
 *              or visitId with sharing, CRUD, FLS, and Qaillo-scope enforcement.
 */
public with sharing class QailloGetTasksAction {
    private static final Integer MAX_RESULTS = 50;

    public class Request {
        @InvocableVariable(required=false label='Task ID' description='Optional Salesforce Task ID.')
        public String taskId;

        @InvocableVariable(required=false label='Buyer Profile ID' description='Optional Buyer_Profile__c Salesforce ID.')
        public String buyerProfileId;

        @InvocableVariable(required=false label='Buyer Name' description='Optional buyer full name.')
        public String buyerName;

        @InvocableVariable(required=false label='Property ID' description='Optional Property__c Salesforce ID.')
        public String propertyId;

        @InvocableVariable(required=false label='Visit ID' description='Optional Property_Visit__c Salesforce ID.')
        public String visitId;
    }

    public class Response {
        @InvocableVariable(label='Success' description='True if Task retrieval completed without errors.')
        public Boolean success;

        @InvocableVariable(label='Task Count' description='Number of Qaillo Tasks returned.')
        public Decimal taskCount;

        @InvocableVariable(label='Tasks' description='JSON-serialized list of TaskSummaryDTO records.')
        public String tasks;

        @InvocableVariable(label='Message' description='Human-readable retrieval outcome.')
        public String message;
    }

    public class TaskSummaryDTO {
        public Id id;
        public String subject;
        public String description;
        public Date activityDate;
        public String status;
        public String priority;
        public Id ownerId;
        public Id whoId;
        public Id whatId;
    }

    @InvocableMethod(
        label='Get Qaillo Tasks'
        description='Retrieves Qaillo-related follow-up Tasks by taskId, buyer, property, or visit without modifying records.'
    )
    public static List<Response> getTasks(List<Request> requests) {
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
        res.success = false;
        res.taskCount = 0;

        try {
            if (!Schema.sObjectType.Task.isAccessible()) {
                res.message = 'Insufficient permissions to read Task records.';
                return res;
            }

            Set<Id> allowedWhoIds = new Set<Id>();
            Set<Id> allowedWhatIds = new Set<Id>();
            collectQailloScope(allowedWhoIds, allowedWhatIds);

            if (allowedWhoIds.isEmpty() && allowedWhatIds.isEmpty()) {
                res.success = true;
                res.tasks = '[]';
                res.message = 'No accessible Qaillo buyer, property, or visit records found.';
                return res;
            }

            Id targetTaskId = null;
            if (req != null && !String.isBlank(req.taskId)) {
                Id parsed = Id.valueOf(req.taskId.trim());
                if (parsed.getSObjectType() != Task.SObjectType) {
                    res.message = 'Invalid taskId. Expected a Salesforce Task ID.';
                    return res;
                }
                targetTaskId = parsed;
            }

            Id resolvedBuyerId = null;
            if (req != null && !String.isBlank(req.buyerProfileId)) {
                Id parsedBp = Id.valueOf(req.buyerProfileId.trim());
                if (parsedBp.getSObjectType() != Buyer_Profile__c.SObjectType) {
                    res.message = 'Invalid buyerProfileId. Expected a Buyer_Profile__c ID.';
                    return res;
                }
                resolvedBuyerId = parsedBp;
            } else if (req != null && !String.isBlank(req.buyerName)) {
                String targetName = req.buyerName.trim();
                List<BuyerRequirementsDTO> candidates = BuyerProfileService.findBuyerProfiles(null, null, null, targetName);
                List<BuyerRequirementsDTO> exact = new List<BuyerRequirementsDTO>();
                for (BuyerRequirementsDTO dto : candidates) {
                    if (dto.buyerName != null && dto.buyerName.trim().equalsIgnoreCase(targetName)) {
                        exact.add(dto);
                    }
                }
                if (exact.isEmpty()) {
                    res.success = true;
                    res.tasks = '[]';
                    res.message = 'No exact buyer profile matched "' + targetName + '".';
                    return res;
                }
                if (exact.size() > 1) {
                    res.success = true;
                    res.tasks = '[]';
                    res.message = 'Multiple buyer profiles matched "' + targetName + '". Please disambiguate.';
                    return res;
                }
                resolvedBuyerId = exact[0].buyerProfileId;
            }

            Id targetPropertyId = null;
            if (req != null && !String.isBlank(req.propertyId)) {
                Id parsedProp = Id.valueOf(req.propertyId.trim());
                if (parsedProp.getSObjectType() != Property__c.SObjectType) {
                    res.message = 'Invalid propertyId. Expected a Property__c ID.';
                    return res;
                }
                targetPropertyId = parsedProp;
            }

            Id targetVisitId = null;
            if (req != null && !String.isBlank(req.visitId)) {
                Id parsedVisit = Id.valueOf(req.visitId.trim());
                if (parsedVisit.getSObjectType() != Property_Visit__c.SObjectType) {
                    res.message = 'Invalid visitId. Expected a Property_Visit__c ID.';
                    return res;
                }
                targetVisitId = parsedVisit;
            }

            Set<Id> buyerWhoIds = new Set<Id>();
            if (resolvedBuyerId != null) {
                BuyerRequirementsDTO bpDto = BuyerProfileService.getBuyerProfileById(resolvedBuyerId);
                if (bpDto.leadId != null) buyerWhoIds.add(bpDto.leadId);
                if (bpDto.contactId != null) buyerWhoIds.add(bpDto.contactId);
            }

            List<String> filters = new List<String>();
            filters.add('(WhoId IN :allowedWhoIds OR WhatId IN :allowedWhatIds)');
            if (targetTaskId != null) {
                filters.add('Id = :targetTaskId');
            }
            if (resolvedBuyerId != null) {
                if (buyerWhoIds.isEmpty()) {
                    filters.add('WhatId = :resolvedBuyerId');
                } else {
                    filters.add('(WhatId = :resolvedBuyerId OR WhoId IN :buyerWhoIds)');
                }
            }
            if (targetPropertyId != null) {
                filters.add('WhatId = :targetPropertyId');
            }
            if (targetVisitId != null) {
                filters.add('WhatId = :targetVisitId');
            }

            String soql =
                'SELECT Id, Subject, Description, ActivityDate, Status, Priority, OwnerId, WhoId, WhatId ' +
                'FROM Task WHERE ' + String.join(filters, ' AND ') +
                ' WITH USER_MODE ORDER BY ActivityDate ASC NULLS LAST, LastModifiedDate DESC LIMIT ' + MAX_RESULTS;

            List<Task> rawTasks = Database.query(soql);
            SObjectAccessDecision decision = Security.stripInaccessible(AccessType.READABLE, rawTasks);

            List<TaskSummaryDTO> dtos = new List<TaskSummaryDTO>();
            for (SObject sObj : decision.getRecords()) {
                Task t = (Task) sObj;
                TaskSummaryDTO dto = new TaskSummaryDTO();
                dto.id = t.Id;
                dto.subject = t.Subject;
                dto.description = t.Description;
                dto.activityDate = t.ActivityDate;
                dto.status = t.Status;
                dto.priority = t.Priority;
                dto.ownerId = t.OwnerId;
                dto.whoId = t.WhoId;
                dto.whatId = t.WhatId;
                dtos.add(dto);
            }

            res.success = true;
            res.taskCount = dtos.size();
            res.tasks = JSON.serialize(dtos);
            res.message = dtos.isEmpty()
                ? 'No matching Qaillo Tasks were found.'
                : 'Retrieved ' + dtos.size() + ' Qaillo Task(s).';
        } catch (QailloValidationException e) {
            res.message = e.getMessage();
        } catch (StringException e) {
            res.message = 'Invalid Salesforce ID format.';
        } catch (Exception e) {
            res.message = 'Unable to retrieve Qaillo Tasks.';
        }
        return res;
    }

    /**
     * @description Collects accessible Qaillo WhoId and WhatId sets so unrelated org Tasks are never exposed.
     */
    public static void collectQailloScope(Set<Id> allowedWhoIds, Set<Id> allowedWhatIds) {
        if (Schema.sObjectType.Buyer_Profile__c.isAccessible()) {
            for (Buyer_Profile__c bp : [
                SELECT Id, Lead__c, Contact__c
                FROM Buyer_Profile__c
                WITH USER_MODE
                LIMIT 200
            ]) {
                allowedWhatIds.add(bp.Id);
                if (bp.Lead__c != null) allowedWhoIds.add(bp.Lead__c);
                if (bp.Contact__c != null) allowedWhoIds.add(bp.Contact__c);
            }
        }
        if (Schema.sObjectType.Property__c.isAccessible()) {
            for (Property__c p : [SELECT Id FROM Property__c WITH USER_MODE LIMIT 200]) {
                allowedWhatIds.add(p.Id);
            }
        }
        if (Schema.sObjectType.Property_Visit__c.isAccessible()) {
            for (Property_Visit__c pv : [SELECT Id FROM Property_Visit__c WITH USER_MODE LIMIT 200]) {
                allowedWhatIds.add(pv.Id);
            }
        }
    }
}
