/**
 * @description Invocable Apex adapter for Qaillo_SchedulePropertyVisit Flow,
 *              delegating validation and conflict-checked booking to PropertyVisitService.
 */
public with sharing class QailloScheduleVisitAction {
    public class Request {
        @InvocableVariable(required=true label='Buyer Profile ID')
        public Id buyerProfileId;

        @InvocableVariable(required=true label='Property ID')
        public Id propertyId;

        @InvocableVariable(required=true label='Visit Date and Time')
        public Datetime visitDateTime;

        @InvocableVariable(required=false label='Assigned Representative ID')
        public Id assignedRepId;

        @InvocableVariable(required=false label='Notes')
        public String notes;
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

    @InvocableMethod(label='Schedule Property Visit (Qaillo)' description='Delegates visit scheduling to PropertyVisitService.')
    public static List<Response> scheduleVisit(List<Request> requests) {
        List<Response> responses = new List<Response>();
        if (requests == null) {
            return responses;
        }
        for (Request req : requests) {
            Response res = new Response();
            res.outSuccess = false;
            try {
                PropertyVisitRequest svcReq = new PropertyVisitRequest();
                svcReq.buyerProfileId = req.buyerProfileId;
                svcReq.propertyId = req.propertyId;
                svcReq.visitDateTime = req.visitDateTime;
                svcReq.assignedRepId = req.assignedRepId;
                svcReq.notes = req.notes;

                PropertyVisitResult svcRes = PropertyVisitService.scheduleVisit(svcReq);
                res.outSuccess = svcRes.isSuccess;
                res.outRecordId = svcRes.visitId == null ? null : String.valueOf(svcRes.visitId);
                res.outMessage = svcRes.message;
            } catch (QailloValidationException e) {
                res.outErrorCode = 'VALIDATION_ERROR';
                res.outMessage = e.getMessage();
            } catch (QailloVisitException e) {
                res.outErrorCode = 'VISIT_CONFLICT_OR_ERROR';
                res.outMessage = e.getMessage();
            } catch (Exception e) {
                res.outErrorCode = 'SCHEDULE_FAILED';
                res.outMessage = 'Unable to schedule property visit.';
            }
            responses.add(res);
        }
        return responses;
    }
}
