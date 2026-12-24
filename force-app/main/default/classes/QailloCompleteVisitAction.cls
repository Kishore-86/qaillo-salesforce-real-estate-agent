/**
 * @description Invocable Apex adapter used by Qaillo_CompletePropertyVisit Flow.
 *              Validates visit eligibility (Scheduled/Rescheduled, valid buyer & property),
 *              enforces CRUD/FLS and UserRecordAccess edit checks, and marks Visit_Status__c = 'Completed'.
 */
public with sharing class QailloCompleteVisitAction {
    private static final Set<String> ELIGIBLE_STATUSES = new Set<String>{ 'Scheduled', 'Rescheduled' };

    public class Request {
        @InvocableVariable(required=true label='Visit ID')
        public String visitId;

        @InvocableVariable(required=false label='Completion Notes')
        public String completionNotes;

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
        label='Qaillo Complete Visit Flow Action'
        description='Marks an eligible Scheduled or Rescheduled Property_Visit__c record as Completed.'
    )
    public static List<Response> completeVisit(List<Request> requests) {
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
                res.outMessage = 'Explicit confirmation (isConfirmed = true) is required before completing a Property Visit.';
                return res;
            }
            if (!Schema.sObjectType.Property_Visit__c.isAccessible() || !Schema.sObjectType.Property_Visit__c.isUpdateable()) {
                res.outErrorCode = 'INSUFFICIENT_ACCESS';
                res.outMessage = 'Insufficient permissions to update Property Visit records.';
                return res;
            }
            if (req == null || String.isBlank(req.visitId)) {
                res.outErrorCode = 'MISSING_REQUIRED_INPUT';
                res.outMessage = 'Property Visit ID is required.';
                return res;
            }

            Id targetId = Id.valueOf(req.visitId.trim());
            if (targetId.getSObjectType() != Property_Visit__c.SObjectType) {
                res.outErrorCode = 'INVALID_ID';
                res.outMessage = 'Invalid Property Visit ID.';
                return res;
            }

            List<Property_Visit__c> visits = [
                SELECT Id, Name, Buyer_Profile__c, Property__c, Visit_Status__c, Notes__c
                FROM Property_Visit__c
                WHERE Id = :targetId
                WITH USER_MODE
                LIMIT 1
            ];
            if (visits.isEmpty()) {
                res.outErrorCode = 'NOT_FOUND';
                res.outMessage = 'Property Visit record not found or inaccessible.';
                return res;
            }
            Property_Visit__c existing = visits[0];

            if (existing.Buyer_Profile__c == null || existing.Property__c == null) {
                res.outErrorCode = 'INVALID_RELATIONSHIP';
                res.outMessage = 'Property Visit is missing required Buyer Profile or Property relationship.';
                return res;
            }
            if (!ELIGIBLE_STATUSES.contains(existing.Visit_Status__c)) {
                res.outErrorCode = 'INVALID_TRANSITION';
                res.outMessage = 'Only Scheduled or Rescheduled visits can be completed. Current status: ' + existing.Visit_Status__c;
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
                res.outMessage = 'You do not have edit access to this Property Visit record.';
                return res;
            }

            Property_Visit__c toUpdate = new Property_Visit__c(
                Id = existing.Id,
                Visit_Status__c = 'Completed'
            );
            if (!String.isBlank(req.completionNotes)) {
                String trimmedNote = req.completionNotes.trim();
                toUpdate.Notes__c = String.isBlank(existing.Notes__c)
                    ? trimmedNote
                    : existing.Notes__c + '\n' + trimmedNote;
            }

            SObjectAccessDecision decision = Security.stripInaccessible(
                AccessType.UPDATABLE,
                new List<Property_Visit__c>{ toUpdate }
            );
            Database.SaveResult sr = Database.update(decision.getRecords(), false, AccessLevel.USER_MODE)[0];
            if (!sr.isSuccess()) {
                res.outErrorCode = 'UPDATE_FAILED';
                res.outMessage = sr.getErrors()[0].getMessage();
                return res;
            }

            res.outSuccess = true;
            res.outRecordId = String.valueOf(existing.Id);
            res.outMessage = 'Property Visit ' + existing.Name + ' marked as Completed.';
        } catch (StringException e) {
            res.outErrorCode = 'INVALID_ID';
            res.outMessage = 'Invalid Property Visit ID format.';
        } catch (Exception e) {
            res.outErrorCode = 'UPDATE_FAILED';
            res.outMessage = 'Unable to complete Property Visit.';
        }
        return res;
    }
}
