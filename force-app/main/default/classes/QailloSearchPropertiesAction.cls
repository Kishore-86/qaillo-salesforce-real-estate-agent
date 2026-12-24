/**
 * @description Agentforce invocable action: Search Available Properties.
 *              Delegates to PropertySearchService with strict availability and max-budget filtering.
 */
public with sharing class QailloSearchPropertiesAction {
    public class Request {
        @InvocableVariable(required=false label='City' description='Target city (e.g., Chennai).')
        public String city;

        @InvocableVariable(required=false label='Maximum Budget' description='Strict maximum budget.')
        public Decimal maximumBudget;

        @InvocableVariable(required=false label='Minimum Budget' description='Optional minimum budget.')
        public Decimal minimumBudget;

        @InvocableVariable(required=false label='Property Type' description='Property type (e.g., Apartment, Villa).')
        public String propertyType;

        @InvocableVariable(required=false label='Bedrooms' description='Minimum bedrooms required.')
        public Decimal bedrooms;

        @InvocableVariable(required=false label='Location' description='Preferred locality or neighborhood.')
        public String location;

        @InvocableVariable(required=false label='Result Limit' description='Maximum number of properties to return.')
        public Decimal resultLimit;
    }

    public class Response {
        @InvocableVariable(label='Success' description='True if search executed successfully.')
        public Boolean success;

        @InvocableVariable(label='Properties Found' description='True if one or more matching properties were found.')
        public Boolean propertiesFound;

        @InvocableVariable(label='Property Results' description='JSON-serialized list of matching PropertySummary records.')
        public String propertyResults;

        @InvocableVariable(label='Result Count' description='Number of properties returned.')
        public Decimal resultCount;

        @InvocableVariable(label='Message' description='Human-readable summary of search results.')
        public String message;
    }

    @InvocableMethod(
        label='Search Available Properties'
        description='Searches Salesforce property inventory for available properties matching supplied criteria.'
    )
    public static List<Response> searchProperties(List<Request> requests) {
        List<Response> responses = new List<Response>();
        if (requests == null) {
            return responses;
        }
        for (Request req : requests) {
            Response res = new Response();
            res.success = false;
            res.propertiesFound = false;
            res.resultCount = 0;

            try {
                PropertySearchRequest svcReq = new PropertySearchRequest();
                if (req != null) {
                    svcReq.city = req.city;
                    svcReq.maxPrice = req.maximumBudget;
                    svcReq.minPrice = req.minimumBudget;
                    svcReq.propertyType = req.propertyType;
                    svcReq.bedrooms = req.bedrooms == null ? null : req.bedrooms.intValue();
                    svcReq.location = req.location;
                    svcReq.maxResults = req.resultLimit == null ? null : req.resultLimit.intValue();
                }
                svcReq.onlyAvailable = true;

                PropertySearchResult svcRes = PropertySearchService.searchProperties(svcReq);
                res.success = true;
                res.resultCount = svcRes.totalCount;
                res.propertiesFound = svcRes.totalCount > 0;
                res.propertyResults = JSON.serialize(svcRes.properties);
                res.message = res.propertiesFound
                    ? 'Found ' + res.resultCount + ' available properties matching your criteria.'
                    : 'No available properties matched the specified criteria.';
            } catch (QailloValidationException e) {
                res.message = e.getMessage();
            } catch (QailloPropertyException e) {
                res.message = e.getMessage();
            } catch (Exception e) {
                res.message = 'Unable to search property inventory.';
            }
            responses.add(res);
        }
        return responses;
    }
}