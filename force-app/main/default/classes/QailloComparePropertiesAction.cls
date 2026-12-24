/**
 * @description Agentforce invocable action: Compare Properties.
 *              Delegates to PropertyComparisonService.
 */
public with sharing class QailloComparePropertiesAction {
    public class Request {
        @InvocableVariable(required=true label='Property IDs' description='List of two or more Property__c Salesforce IDs to compare.')
        public List<String> propertyIds;
    }

    public class Response {
        @InvocableVariable(label='Success' description='True if comparison completed successfully.')
        public Boolean success;

        @InvocableVariable(label='Comparison Results' description='JSON-serialized PropertyComparisonResult with actual property fields and differences.')
        public String comparisonResults;

        @InvocableVariable(label='Message' description='Human-readable comparison summary.')
        public String message;
    }

    @InvocableMethod(
        label='Compare Properties'
        description='Compares two or more Property__c records using actual Salesforce inventory data.'
    )
    public static List<Response> compareProperties(List<Request> requests) {
        List<Response> responses = new List<Response>();
        if (requests == null) {
            return responses;
        }
        for (Request req : requests) {
            Response res = new Response();
            res.success = false;
            try {
                List<Id> parsedIds = new List<Id>();
                if (req != null && req.propertyIds != null) {
                    for (String pid : req.propertyIds) {
                        if (!String.isBlank(pid)) {
                            parsedIds.add(Id.valueOf(pid.trim()));
                        }
                    }
                }
                PropertyComparisonResult cmp = PropertyComparisonService.compareProperties(parsedIds);
                res.success = cmp.isSuccess;
                res.comparisonResults = JSON.serialize(cmp);
                res.message = 'Compared ' + cmp.properties.size() + ' properties.';
            } catch (QailloValidationException e) {
                res.message = e.getMessage();
            } catch (QailloPropertyException e) {
                res.message = e.getMessage();
            } catch (StringException e) {
                res.message = 'One or more Property IDs are invalid.';
            } catch (Exception e) {
                res.message = 'Unable to compare properties.';
            }
            responses.add(res);
        }
        return responses;
    }
}