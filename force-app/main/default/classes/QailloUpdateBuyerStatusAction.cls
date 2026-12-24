/**
 * @description Invocable Apex adapter used by Qaillo_UpdateBuyerStatus Flow.
 *              Activates or deactivates Buyer_Profile__c.Buyer_Status__c without modifying
 *              preferences, interests, visits, or feedback, and enforces CRUD/FLS and UserRecordAccess.
 */
public with sharing class QailloUpdateBuyerStatusAction {
    private static final Set<String> LIFECYCLE_STATUSES = new Set<String>{ 'Active', 'Inactive' };

    public class Request {
        @InvocableVariable(required=true label='Buyer Profile ID')
        public String buyerProfileId;

        @InvocableVariable(required=true label='New Status')
        public String newStatus;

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
        label='Qaillo Update Buyer Status Flow Action'
        description='Activates or deactivates a Buyer_Profile__c record via Buyer_Status__c.'
    )
    public static List<Response> updateBuyerStatus(List<Request> requests) {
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
                res.outMessage = 'Explicit confirmation (isConfirmed = true) is required before updating Buyer Profile status.';
                return res;
            }
            if (!Schema.sObjectType.Buyer_Profile__c.isAccessible() || !Schema.sObjectType.Buyer_Profile__c.isUpdateable()) {
                res.outErrorCode = 'INSUFFICIENT_ACCESS';
                res.outMessage = 'Insufficient permissions to update Buyer Profile records.';
                return res;
            }
            if (req == null || String.isBlank(req.buyerProfileId) || String.isBlank(req.newStatus)) {
                res.outErrorCode = 'MISSING_REQUIRED_INPUT';
                res.outMessage = 'Buyer Profile ID and New Status (Active or Inactive) are required.';
                return res;
            }

            Id targetId = Id.valueOf(req.buyerProfileId.trim());
            if (targetId.getSObjectType() != Buyer_Profile__c.SObjectType) {
                res.outErrorCode = 'INVALID_ID';
                res.outMessage = 'Invalid Buyer Profile ID.';
                return res;
            }

            String targetStatus = req.newStatus.trim();
            if (!LIFECYCLE_STATUSES.contains(targetStatus)) {
                res.outErrorCode = 'INVALID_STATUS';
                res.outMessage = 'Invalid lifecycle status: ' + targetStatus + '. Allowed values: Active, Inactive.';
                return res;
            }

            List<Buyer_Profile__c> profiles = [
                SELECT Id, Buyer_Name__c, Buyer_Status__c
                FROM Buyer_Profile__c
                WHERE Id = :targetId
                WITH USER_MODE
                LIMIT 1
            ];
            if (profiles.isEmpty()) {
                res.outErrorCode = 'NOT_FOUND';
                res.outMessage = 'Buyer Profile not found or inaccessible.';
                return res;
            }
            Buyer_Profile__c existing = profiles[0];

            if (existing.Buyer_Status__c == targetStatus) {
                res.outErrorCode = 'INVALID_TRANSITION';
                res.outMessage = 'Buyer Profile is already ' + targetStatus + '.';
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
                res.outMessage = 'You do not have edit access to this Buyer Profile record.';
                return res;
            }

            Buyer_Profile__c toUpdate = new Buyer_Profile__c(
                Id = existing.Id,
                Buyer_Status__c = targetStatus
            );
            SObjectAccessDecision decision = Security.stripInaccessible(
                AccessType.UPDATABLE,
                new List<Buyer_Profile__c>{ toUpdate }
            );
            Database.SaveResult sr = Database.update(decision.getRecords(), false, AccessLevel.USER_MODE)[0];
            if (!sr.isSuccess()) {
                res.outErrorCode = 'UPDATE_FAILED';
                res.outMessage = sr.getErrors()[0].getMessage();
                return res;
            }

            res.outSuccess = true;
            res.outRecordId = String.valueOf(existing.Id);
            res.outMessage = 'Buyer Profile for ' + existing.Buyer_Name__c + ' updated to ' + targetStatus + '.';
        } catch (StringException e) {
            res.outErrorCode = 'INVALID_ID';
            res.outMessage = 'Invalid Buyer Profile ID format.';
        } catch (Exception e) {
            res.outErrorCode = 'UPDATE_FAILED';
            res.outMessage = 'Unable to update Buyer Profile status.';
        }
        return res;
    }
}
