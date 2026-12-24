/**
 * @description Agentforce invocable action: Get Buyer Activity.
 *              Read-only retrieval of Property_Interest__c, Property_Visit__c,
 *              Property_Feedback__c, and Task records for a Buyer_Profile__c.
 */
public with sharing class QailloGetBuyerActivityAction {
    public class Request {
        @InvocableVariable(required=false label='Buyer Profile ID' description='Optional Salesforce ID of the Buyer_Profile__c record. Omit to retrieve all active Property_Interest__c records.')
        public String buyerProfileId;

        @InvocableVariable(required=false label='Start Date' description='Optional start date filter.')
        public Date startDate;

        @InvocableVariable(required=false label='End Date' description='Optional end date filter.')
        public Date endDate;
    }

    public class Response {
        @InvocableVariable(label='Success' description='True if activity was retrieved.')
        public Boolean success;

        @InvocableVariable(label='Property Interests' description='JSON-serialized list of Property_Interest__c records.')
        public String propertyInterests;

        @InvocableVariable(label='Property Visits' description='JSON-serialized list of Property_Visit__c records.')
        public String propertyVisits;

        @InvocableVariable(label='Feedback Records' description='JSON-serialized list of Property_Feedback__c records.')
        public String feedbackRecords;

        @InvocableVariable(label='Follow-up Tasks' description='JSON-serialized list of Task records.')
        public String followUpTasks;

        @InvocableVariable(label='Message' description='Human-readable activity summary.')
        public String message;
    }

    public class ActivityBundle {
        public BuyerRequirementsDTO buyer;
        public List<Property_Interest__c> interests;
        public List<Property_Visit__c> visits;
        public List<Property_Feedback__c> feedback;
        public List<Task> tasks;
    }

    @InvocableMethod(
        label='Get Buyer Activity'
        description='Retrieves property interests, visits, feedback, and follow-up tasks for a buyer without modifying records.'
    )
    public static List<Response> getBuyerActivity(List<Request> requests) {
        List<Response> responses = new List<Response>();
        if (requests == null) {
            return responses;
        }
        for (Request req : requests) {
            Response res = new Response();
            res.success = false;
            try {
                if (req == null || String.isBlank(req.buyerProfileId)) {
                    List<Property_Interest__c> activeInterests = fetchAllActiveInterests();
                    res.success = true;
                    res.propertyInterests = JSON.serialize(activeInterests);
                    res.propertyVisits = '[]';
                    res.feedbackRecords = '[]';
                    res.followUpTasks = '[]';
                    res.message = 'Retrieved ' + activeInterests.size() + ' active buyer interest(s).';
                    responses.add(res);
                    continue;
                }
                Id bpId = Id.valueOf(req.buyerProfileId.trim());
                ActivityBundle bundle = fetchBuyerActivity(bpId, req.startDate, req.endDate);
                res.success = true;
                res.propertyInterests = JSON.serialize(bundle.interests);
                res.propertyVisits = JSON.serialize(bundle.visits);
                res.feedbackRecords = JSON.serialize(bundle.feedback);
                res.followUpTasks = JSON.serialize(bundle.tasks);
                res.message = 'Retrieved ' + bundle.interests.size() + ' interests, ' +
                    bundle.visits.size() + ' visits, ' +
                    bundle.feedback.size() + ' feedback records, and ' +
                    bundle.tasks.size() + ' tasks.';
            } catch (QailloValidationException e) {
                res.message = e.getMessage();
            } catch (StringException e) {
                res.message = 'Invalid Buyer Profile ID format.';
            } catch (Exception e) {
                res.message = 'Unable to retrieve buyer activity.';
            }
            responses.add(res);
        }
        return responses;
    }

    /**
     * @description Retrieves active Property_Interest__c records across active buyers in user mode.
     */
    public static List<Property_Interest__c> fetchAllActiveInterests() {
        if (!Schema.sObjectType.Property_Interest__c.isAccessible()) {
            return new List<Property_Interest__c>();
        }
        List<Property_Interest__c> raw = [
            SELECT Id, Name, Buyer_Profile__c, Buyer_Profile__r.Buyer_Name__c,
                   Buyer_Profile__r.Buyer_Status__c, Buyer_Profile__r.Purchase_Timeline__c,
                   Property__c, Property__r.Name, Match_Score__c, Interest_Status__c, Last_Interaction_Date__c
            FROM Property_Interest__c
            WHERE Buyer_Profile__r.Buyer_Status__c = 'Active'
              AND Interest_Status__c != 'Withdrawn'
            WITH USER_MODE
            ORDER BY Match_Score__c DESC, LastModifiedDate DESC
            LIMIT 50
        ];
        SObjectAccessDecision decision = Security.stripInaccessible(AccessType.READABLE, raw);
        return (List<Property_Interest__c>) decision.getRecords();
    }

    /**
     * @description Reusable read-only activity loader shared with QailloGetBuyerJourneySummaryAction.
     */
    public static ActivityBundle fetchBuyerActivity(Id buyerProfileId, Date startDate, Date endDate) {
        ActivityBundle bundle = new ActivityBundle();
        bundle.buyer = BuyerProfileService.getBuyerProfileById(buyerProfileId);

        Datetime startDt = startDate == null ? null : Datetime.newInstance(startDate, Time.newInstance(0, 0, 0, 0));
        Datetime endDt = endDate == null ? null : Datetime.newInstance(endDate, Time.newInstance(23, 59, 59, 999));

        bundle.interests = new List<Property_Interest__c>();
        if (Schema.sObjectType.Property_Interest__c.isAccessible()) {
            bundle.interests = [
                SELECT Id, Name, Property__c, Property__r.Name, Match_Score__c, Interest_Status__c, Last_Interaction_Date__c
                FROM Property_Interest__c
                WHERE Buyer_Profile__c = :buyerProfileId
                WITH USER_MODE
                ORDER BY LastModifiedDate DESC
                LIMIT 25
            ];
        }

        bundle.visits = new List<Property_Visit__c>();
        if (Schema.sObjectType.Property_Visit__c.isAccessible()) {
            if (startDt != null && endDt != null) {
                bundle.visits = [
                    SELECT Id, Name, Property__c, Property__r.Name, Visit_DateTime__c, Visit_Status__c, Cancellation_Reason__c, Notes__c
                    FROM Property_Visit__c
                    WHERE Buyer_Profile__c = :buyerProfileId
                      AND Visit_DateTime__c >= :startDt AND Visit_DateTime__c <= :endDt
                    WITH USER_MODE
                    ORDER BY Visit_DateTime__c DESC
                    LIMIT 25
                ];
            } else {
                bundle.visits = [
                    SELECT Id, Name, Property__c, Property__r.Name, Visit_DateTime__c, Visit_Status__c, Cancellation_Reason__c, Notes__c
                    FROM Property_Visit__c
                    WHERE Buyer_Profile__c = :buyerProfileId
                    WITH USER_MODE
                    ORDER BY Visit_DateTime__c DESC
                    LIMIT 25
                ];
            }
        }

        bundle.feedback = new List<Property_Feedback__c>();
        if (Schema.sObjectType.Property_Feedback__c.isAccessible()) {
            bundle.feedback = [
                SELECT Id, Name, Property__c, Property__r.Name, Property_Visit__c, Rating__c, Comments__c, Interest_Level__c, Next_Action__c
                FROM Property_Feedback__c
                WHERE Buyer_Profile__c = :buyerProfileId
                WITH USER_MODE
                ORDER BY CreatedDate DESC
                LIMIT 25
            ];
        }

        bundle.tasks = new List<Task>();
        if (Schema.sObjectType.Task.isAccessible()) {
            Id whoId = bundle.buyer.leadId != null ? bundle.buyer.leadId : bundle.buyer.contactId;
            if (whoId != null) {
                bundle.tasks = [
                    SELECT Id, Subject, Status, Priority, ActivityDate, Description, OwnerId
                    FROM Task
                    WHERE WhoId = :whoId OR WhatId = :buyerProfileId
                    WITH USER_MODE
                    ORDER BY ActivityDate ASC NULLS LAST
                    LIMIT 25
                ];
            } else {
                bundle.tasks = [
                    SELECT Id, Subject, Status, Priority, ActivityDate, Description, OwnerId
                    FROM Task
                    WHERE WhatId = :buyerProfileId
                    WITH USER_MODE
                    ORDER BY ActivityDate ASC NULLS LAST
                    LIMIT 25
                ];
            }
        }
        return bundle;
    }
}