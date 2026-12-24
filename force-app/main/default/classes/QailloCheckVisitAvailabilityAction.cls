/**
 * @description Agentforce invocable action: Check Visit Availability.
 *              Delegates to PropertyVisitService.checkAvailability without creating records.
 */
public with sharing class QailloCheckVisitAvailabilityAction {
    public class Request {
        @InvocableVariable(required=true label='Property ID' description='Salesforce ID of the Property__c record.')
        public String propertyId;

        @InvocableVariable(required=true label='Requested DateTime' description='Requested visit date/time (ISO-8601 or YYYY-MM-DD HH:MM:SS).')
        public Datetime requestedDateTime;

        @InvocableVariable(required=false label='Assigned Rep ID' description='Optional sales representative User ID.')
        public String assignedRepId;
    }

    public class Response {
        @InvocableVariable(label='Success' description='True if availability check completed.')
        public Boolean success;

        @InvocableVariable(label='Is Available' description='True if the requested slot is available.')
        public Boolean isAvailable;

        @InvocableVariable(label='Available Slots' description='JSON-serialized list of suggested available Datetime slots when requested time conflicts.')
        public String availableSlots;

        @InvocableVariable(label='Message' description='Human-readable availability explanation.')
        public String message;
    }

    @InvocableMethod(
        label='Check Visit Availability'
        description='Checks whether a property visit slot is available according to scheduling conflict rules without creating a visit.'
    )
    public static List<Response> checkAvailability(List<Request> requests) {
        List<Response> responses = new List<Response>();
        if (requests == null) {
            return responses;
        }
        for (Request req : requests) {
            Response res = new Response();
            res.success = false;
            res.isAvailable = false;
            try {
                if (req == null || String.isBlank(req.propertyId) || req.requestedDateTime == null) {
                    res.message = 'Property ID and Requested Date/Time are required.';
                    responses.add(res);
                    continue;
                }
                Id propId = Id.valueOf(req.propertyId.trim());
                Id repId = String.isBlank(req.assignedRepId) ? null : Id.valueOf(req.assignedRepId.trim());

                PropertyVisitResult svcRes = PropertyVisitService.checkAvailability(propId, req.requestedDateTime, repId);
                res.success = svcRes.isSuccess;
                res.isAvailable = svcRes.isAvailable;
                res.availableSlots = JSON.serialize(svcRes.availableSlots);
                res.message = svcRes.message;
            } catch (QailloValidationException e) {
                res.message = e.getMessage();
            } catch (QailloVisitException e) {
                res.message = e.getMessage();
            } catch (StringException e) {
                res.message = 'Invalid Salesforce ID format.';
            } catch (Exception e) {
                res.message = 'Unable to check visit availability.';
            }
            responses.add(res);
        }
        return responses;
    }
}