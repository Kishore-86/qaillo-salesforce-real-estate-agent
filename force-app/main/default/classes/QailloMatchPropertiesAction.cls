/**
 * @description Agentforce invocable action: Match Properties.
 *              Delegates to PropertyMatchingService and PropertyScoringService.
 */
public with sharing class QailloMatchPropertiesAction {
    public class Request {
        @InvocableVariable(required=false label='Buyer Profile ID' description='Optional Buyer_Profile__c ID to load saved requirements.')
        public String buyerProfileId;

        @InvocableVariable(required=false label='Preferred City' description='Optional explicit city override.')
        public String preferredCity;

        @InvocableVariable(required=false label='Preferred Locations' description='Optional comma-separated preferred localities.')
        public String preferredLocations;

        @InvocableVariable(required=false label='Maximum Budget' description='Optional strict maximum budget.')
        public Decimal budgetMax;

        @InvocableVariable(required=false label='Minimum Budget' description='Optional minimum budget.')
        public Decimal budgetMin;

        @InvocableVariable(required=false label='Property Type' description='Optional property type.')
        public String propertyType;

        @InvocableVariable(required=false label='Bedrooms Required' description='Optional minimum bedrooms.')
        public Decimal bedroomsRequired;

        @InvocableVariable(required=false label='Preferred Amenities' description='Optional semicolon-separated amenities.')
        public String preferredAmenities;
    }

    public class Response {
        @InvocableVariable(label='Success' description='True if matching completed successfully.')
        public Boolean success;

        @InvocableVariable(label='Recommendations' description='JSON-serialized ranked PropertyMatchResult list with scores, breakdowns, and reasons.')
        public String recommendations;

        @InvocableVariable(label='Recommendation Count' description='Total ranked recommendations returned.')
        public Decimal recommendationCount;

        @InvocableVariable(label='Message' description='Human-readable matching summary.')
        public String message;
    }

    @InvocableMethod(
        label='Match Properties'
        description='Calculates deterministic Apex match scores and ranks available properties for buyer requirements.'
    )
    public static List<Response> matchProperties(List<Request> requests) {
        List<Response> responses = new List<Response>();
        if (requests == null) {
            return responses;
        }
        for (Request req : requests) {
            Response res = new Response();
            res.success = false;
            res.recommendationCount = 0;

            try {
                BuyerRequirementsDTO dto;
                if (req != null && !String.isBlank(req.buyerProfileId)) {
                    dto = BuyerProfileService.getBuyerProfileById(Id.valueOf(req.buyerProfileId.trim()));
                } else {
                    dto = new BuyerRequirementsDTO();
                }

                if (req != null) {
                    if (!String.isBlank(req.preferredCity)) dto.preferredCity = req.preferredCity;
                    if (!String.isBlank(req.preferredLocations)) dto.preferredLocations = req.preferredLocations;
                    if (req.budgetMax != null) dto.budgetMax = req.budgetMax;
                    if (req.budgetMin != null) dto.budgetMin = req.budgetMin;
                    if (!String.isBlank(req.propertyType)) dto.propertyType = req.propertyType;
                    if (req.bedroomsRequired != null) dto.bedroomsRequired = req.bedroomsRequired.intValue();
                    if (!String.isBlank(req.preferredAmenities)) dto.preferredAmenities = req.preferredAmenities;
                }

                List<PropertyMatchResult> ranked = PropertyMatchingService.matchRequirements(dto);
                res.success = true;
                res.recommendationCount = ranked.size();
                res.recommendations = JSON.serialize(ranked);
                res.message = ranked.isEmpty()
                    ? 'No available properties matched the buyer requirements.'
                    : 'Ranked ' + ranked.size() + ' matching properties using Apex weighted scoring.';
            } catch (QailloValidationException e) {
                res.message = e.getMessage();
            } catch (QailloPropertyException e) {
                res.message = e.getMessage();
            } catch (StringException e) {
                res.message = 'Invalid Buyer Profile ID format.';
            } catch (Exception e) {
                res.message = 'Unable to calculate property matches.';
            }
            responses.add(res);
        }
        return responses;
    }
}