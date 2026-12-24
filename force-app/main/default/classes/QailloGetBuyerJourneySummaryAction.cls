/**
 * @description Agentforce invocable action: Get Buyer Journey Summary.
 *              Reuses QailloGetBuyerActivityAction.fetchBuyerActivity to summarize
 *              the buyer's interests, visit history, feedback, and pending follow-up tasks.
 */
public with sharing class QailloGetBuyerJourneySummaryAction {
    public class Request {
        @InvocableVariable(required=true label='Buyer Profile ID' description='Salesforce ID of the Buyer_Profile__c record.')
        public String buyerProfileId;
    }

    public class Response {
        @InvocableVariable(label='Success' description='True if journey summary was retrieved.')
        public Boolean success;

        @InvocableVariable(label='Buyer Summary' description='JSON-serialized BuyerRequirementsDTO summary.')
        public String buyerSummary;

        @InvocableVariable(label='Property Interests' description='JSON-serialized Property_Interest__c records.')
        public String propertyInterests;

        @InvocableVariable(label='Visit History' description='JSON-serialized Property_Visit__c records.')
        public String visitHistory;

        @InvocableVariable(label='Feedback Summary' description='JSON-serialized Property_Feedback__c records.')
        public String feedbackSummary;

        @InvocableVariable(label='Pending Follow-Up Tasks' description='JSON-serialized open Task records.')
        public String pendingFollowUpTasks;

        @InvocableVariable(label='Message' description='Human-readable journey summary.')
        public String message;
    }

    @InvocableMethod(
        label='Get Buyer Journey Summary'
        description='Retrieves a read-only summary of a buyer journey including interests, visits, feedback, and pending tasks.'
    )
    public static List<Response> getJourneySummary(List<Request> requests) {
        List<Response> responses = new List<Response>();
        if (requests == null) {
            return responses;
        }
        for (Request req : requests) {
            Response res = new Response();
            res.success = false;
            try {
                if (req == null || String.isBlank(req.buyerProfileId)) {
                    res.message = 'Buyer Profile ID is required.';
                    responses.add(res);
                    continue;
                }
                Id bpId = Id.valueOf(req.buyerProfileId.trim());
                QailloGetBuyerActivityAction.ActivityBundle bundle =
                    QailloGetBuyerActivityAction.fetchBuyerActivity(bpId, null, null);

                List<Task> pendingTasks = new List<Task>();
                for (Task t : bundle.tasks) {
                    if (t.Status != 'Completed') {
                        pendingTasks.add(t);
                    }
                }

                res.success = true;
                res.buyerSummary = JSON.serialize(bundle.buyer);
                res.propertyInterests = JSON.serialize(bundle.interests);
                res.visitHistory = JSON.serialize(bundle.visits);
                res.feedbackSummary = JSON.serialize(bundle.feedback);
                res.pendingFollowUpTasks = JSON.serialize(pendingTasks);
                res.message = 'Buyer ' + bundle.buyer.buyerName + ' (' + bundle.buyer.buyerStatus + '): ' +
                    bundle.interests.size() + ' property interests, ' +
                    bundle.visits.size() + ' visits, ' +
                    bundle.feedback.size() + ' feedback entries, ' +
                    pendingTasks.size() + ' pending follow-up tasks.';
            } catch (QailloValidationException e) {
                res.message = e.getMessage();
            } catch (StringException e) {
                res.message = 'Invalid Buyer Profile ID format.';
            } catch (Exception e) {
                res.message = 'Unable to retrieve buyer journey summary.';
            }
            responses.add(res);
        }
        return responses;
    }
}