/**
 * @description Agentforce invocable action: Get Property Details.
 *              Retrieves a single Property__c by ID, distinguishing missing vs. inaccessible.
 */
public with sharing class QailloGetPropertyDetailsAction {
    public class Request {
        @InvocableVariable(required=true label='Property ID' description='Salesforce ID of the Property__c record.')
        public String propertyId;
    }

    public class Response {
        @InvocableVariable(label='Success' description='True if property details were retrieved.')
        public Boolean success;

        @InvocableVariable(label='Property Details' description='JSON-serialized PropertySummary for the requested property.')
        public String propertyDetails;

        @InvocableVariable(label='Message' description='Human-readable retrieval status.')
        public String message;
    }

    @InvocableMethod(
        label='Get Property Details'
        description='Retrieves full Salesforce details for a specific Property__c record by ID.'
    )
    public static List<Response> getPropertyDetails(List<Request> requests) {
        List<Response> responses = new List<Response>();
        if (requests == null) {
            return responses;
        }
        for (Request req : requests) {
            Response res = new Response();
            res.success = false;
            try {
                if (req == null || String.isBlank(req.propertyId)) {
                    res.message = 'Property ID is required.';
                    responses.add(res);
                    continue;
                }
                if (!Schema.sObjectType.Property__c.isAccessible()) {
                    res.message = 'Insufficient permissions to read Property records.';
                    responses.add(res);
                    continue;
                }
                Id pid = Id.valueOf(req.propertyId.trim());
                List<Property__c> props = PropertySearchService.getPropertiesByIds(new List<Id>{ pid });
                if (props.isEmpty()) {
                    res.message = 'Property not found or inaccessible.';
                } else {
                    res.success = true;
                    res.propertyDetails = JSON.serialize(PropertySummary.fromSObject(props[0]));
                    res.message = 'Retrieved details for ' + props[0].Name + '.';
                }
            } catch (StringException e) {
                res.message = 'Invalid Property ID format.';
            } catch (QailloPropertyException e) {
                res.message = e.getMessage();
            } catch (Exception e) {
                res.message = 'Unable to retrieve property details.';
            }
            responses.add(res);
        }
        return responses;
    }
}