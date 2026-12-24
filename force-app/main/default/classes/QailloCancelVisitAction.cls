/**
 * @description Invocable Apex adapter for Qaillo_CancelPropertyVisit Flow,
 *              delegating cancellation and status validation to PropertyVisitService.
 */
public with sharing class QailloCancelVisitAction {
    public class Request {
        @InvocableVariable(required=true label='Visit ID')
        public Id visitId;

        @InvocableVariable(required=true label='Cancellation Reason')
        public String cancellationReason;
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

    @InvocableMethod(label='Cancel Property Visit (Qaillo)' description='Delegates visit cancellation to PropertyVisitService.')
    public static List<Response> cancelVisit(List<Request> requests) {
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
                svcReq.cancellationReason = req.cancellationReason;

                PropertyVisitResult svcRes = PropertyVisitService.cancelVisit(svcReq);
                res.outSuccess = svcRes.isSuccess;
                res.outRecordId = svcRes.visitId == null ? null : String.valueOf(svcRes.visitId);
                res.outMessage = svcRes.message;
            } catch (QailloValidationException e) {
                res.outErrorCode = 'VALIDATION_ERROR';
                res.outMessage = e.getMessage();
            } catch (QailloVisitException e) {
                res.outErrorCode = 'CANCEL_ERROR';
                res.outMessage = e.getMessage();
            } catch (Exception e) {
                res.outErrorCode = 'CANCEL_FAILED';
                res.outMessage = 'Unable to cancel property visit.';
            }
            responses.add(res);
        }
        return responses;
    }
}
