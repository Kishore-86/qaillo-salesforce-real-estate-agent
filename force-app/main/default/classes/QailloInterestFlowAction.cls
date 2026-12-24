/**
 * @description Invocable Apex action for Qaillo_RegisterPropertyInterest Flow.
 *              Validates buyer & property, rejects unavailable properties for new active interest,
 *              and prevents duplicate Property_Interest__c records for the same buyer-property pair.
 */
public with sharing class QailloInterestFlowAction {
    public class Request {
        @InvocableVariable(required=true label='Buyer Profile ID')
        public Id buyerProfileId;

        @InvocableVariable(required=true label='Property ID')
        public Id propertyId;

        @InvocableVariable(required=false label='Match Score')
        public Decimal matchScore;

        @InvocableVariable(required=false label='Interest Status')
        public String interestStatus;

        @InvocableVariable(required=false label='Last Interaction Date')
        public Datetime lastInteractionDate;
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

    /**
     * @description Registers or updates buyer interest in a property without creating duplicates.
     * @param requests List of Request DTOs from Flow.
     * @return List<Response> Standardized Flow output results.
     */
    @InvocableMethod(label='Register Property Interest (Qaillo)' description='Validates and upserts Property_Interest__c for a buyer and property.')
    public static List<Response> registerInterest(List<Request> requests) {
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
            if (req == null || req.buyerProfileId == null || req.propertyId == null) {
                res.outErrorCode = 'INVALID_INPUT';
                res.outMessage = 'Buyer Profile ID and Property ID are required.';
                return res;
            }
            if (!Schema.sObjectType.Property_Interest__c.isCreateable() || !Schema.sObjectType.Property_Interest__c.isUpdateable()) {
                res.outErrorCode = 'INSUFFICIENT_PERMISSIONS';
                res.outMessage = 'Insufficient permissions to register or update property interest.';
                return res;
            }
            if (req.matchScore != null && (req.matchScore < 0 || req.matchScore > 100)) {
                res.outErrorCode = 'INVALID_SCORE';
                res.outMessage = 'Match Score must be between 0 and 100.';
                return res;
            }

            // Reuse Phase 4 services for buyer and property verification
            BuyerProfileService.getBuyerProfileById(req.buyerProfileId);
            List<Property__c> props = PropertySearchService.getPropertiesByIds(new List<Id>{ req.propertyId });
            if (props.isEmpty()) {
                res.outErrorCode = 'PROPERTY_NOT_FOUND';
                res.outMessage = 'Property not found or inaccessible.';
                return res;
            }

            String targetStatus = String.isBlank(req.interestStatus) ? 'Interested' : req.interestStatus.trim();
            Datetime interactionDt = req.lastInteractionDate == null ? System.now() : req.lastInteractionDate;

            List<Property_Interest__c> existing = [
                SELECT Id, Interest_Status__c, Match_Score__c, Last_Interaction_Date__c
                FROM Property_Interest__c
                WHERE Buyer_Profile__c = :req.buyerProfileId
                  AND Property__c = :req.propertyId
                WITH USER_MODE
                LIMIT 1
            ];

            if (existing.isEmpty()) {
                if (props[0].Availability_Status__c != 'Available' && targetStatus != 'Withdrawn') {
                    res.outErrorCode = 'PROPERTY_UNAVAILABLE';
                    res.outMessage = 'Cannot register active interest for an unavailable property (Status: ' + props[0].Availability_Status__c + ').';
                    return res;
                }
                Property_Interest__c record = new Property_Interest__c(
                    Buyer_Profile__c = req.buyerProfileId,
                    Property__c = req.propertyId,
                    Match_Score__c = req.matchScore,
                    Interest_Status__c = targetStatus,
                    Last_Interaction_Date__c = interactionDt
                );
                SObjectAccessDecision dec = Security.stripInaccessible(AccessType.CREATABLE, new List<Property_Interest__c>{ record });
                List<Property_Interest__c> safeRecs = (List<Property_Interest__c>) dec.getRecords();
                insert safeRecs;
                res.outSuccess = true;
                res.outRecordId = String.valueOf(safeRecs[0].Id);
                res.outMessage = 'Property interest registered successfully.';
            } else {
                Property_Interest__c record = existing[0];
                record.Interest_Status__c = targetStatus;
                record.Last_Interaction_Date__c = interactionDt;
                if (req.matchScore != null) {
                    record.Match_Score__c = req.matchScore;
                }
                SObjectAccessDecision dec = Security.stripInaccessible(AccessType.UPDATABLE, new List<Property_Interest__c>{ record });
                update dec.getRecords();
                res.outSuccess = true;
                res.outRecordId = String.valueOf(record.Id);
                res.outMessage = 'Existing property interest updated successfully.';
            }
        } catch (QailloValidationException e) {
            res.outErrorCode = 'VALIDATION_ERROR';
            res.outMessage = e.getMessage();
        } catch (QailloPropertyException e) {
            res.outErrorCode = 'PROPERTY_ERROR';
            res.outMessage = e.getMessage();
        } catch (DmlException e) {
            res.outErrorCode = 'DML_ERROR';
            res.outMessage = 'Unable to save property interest: ' + e.getDmlMessage(0);
        } catch (Exception e) {
            res.outErrorCode = 'UNEXPECTED_ERROR';
            res.outMessage = 'Unable to register property interest.';
        }
        return res;
    }
}
