/**
 * @description Invocable Apex adapter for Qaillo_ReschedulePropertyVisit Flow,
 *              delegating validation and conflict checks to PropertyVisitService.
 */
public with sharing class QailloRescheduleVisitAction {
    public class Request {
        @InvocableVariable(required=true label='Visit ID')
        public Id visitId;

        @InvocableVariable(required=true label='New Visit Date and Time')
        public Datetime newVisitDateTime;

        @InvocableVariable(required=false label='Updated Representative ID')
        public Id assignedRepId;

        @InvocableVariable(required=false label='Updated Notes')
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

    @InvocableMethod(label='Reschedule Property Visit (Qaillo)' description='Delegates visit rescheduling to PropertyVisitService.')
    public static List<Response> rescheduleVisit(List<Request> requests) {
        List<Response> responses = new List<Response>();
        if (requests == null) {
            return responses;
        }
        for (Request req : requests) {
            Response res = new Response();
            res.outSuccess = false;
            try {
                PropertyVisitRequest svcReq = new PropertyVisitRequest();
                svcReq.visitId = req.visitId;
                svcReq.visitDateTime = req.newVisitDateTime;
                svcReq.assignedRepId = req.assignedRepId;
                svcReq.notes = req.notes;

                PropertyVisitResult svcRes = PropertyVisitService.rescheduleVisit(svcReq);
                res.outSuccess = svcRes.isSuccess;
                res.outRecordId = svcRes.visitId == null ? null : String.valueOf(svcRes.visitId);
                res.outMessage = svcRes.message;
            } catch (QailloValidationException e) {
                res.outErrorCode = 'VALIDATION_ERROR';
                res.outMessage = e.getMessage();
            } catch (QailloVisitException e) {
                res.outErrorCode = 'RESCHEDULE_ERROR';
                res.outMessage = e.getMessage();
            } catch (Exception e) {
                res.outErrorCode = 'RESCHEDULE_FAILED';
                res.outMessage = 'Unable to reschedule property visit.';
            }
            responses.add(res);
        }
        return responses;
    }
}
