/**
 * @description Agentforce invocable action: Get Property Visits (Read-Only).
 *              Retrieves Property_Visit__c records visible to the running user with optional
 *              filters for buyerProfileId, buyerName, visitStatus, and upcomingOnly.
 */
public with sharing class QailloGetPropertyVisitsAction {
    private static final Integer MAX_RESULTS = 50;
    private static final Set<String> VALID_STATUSES = new Set<String>{
        'Scheduled', 'Rescheduled', 'Completed', 'Cancelled', 'No-Show'
    };
    private static final Set<String> UPCOMING_STATUSES = new Set<String>{
        'Scheduled', 'Rescheduled'
    };

    public class Request {
        @InvocableVariable(required=false label='Buyer Profile ID' description='Optional Buyer_Profile__c Salesforce ID.')
        public String buyerProfileId;

        @InvocableVariable(required=false label='Buyer Name' description='Optional buyer full name to filter visits by Buyer_Profile__c.')
        public String buyerName;

        @InvocableVariable(required=false label='Visit Status' description='Optional Visit_Status__c filter (Scheduled, Rescheduled, Completed, Cancelled, No-Show).')
        public String visitStatus;

        @InvocableVariable(required=false label='Upcoming Only' description='Set true to return only future scheduled/rescheduled visits from the current date/time.')
        public Boolean upcomingOnly;
    }

    public class Response {
        @InvocableVariable(label='Success' description='True if visit retrieval completed without errors.')
        public Boolean success;

        @InvocableVariable(label='Visit Count' description='Number of Property_Visit__c records returned.')
        public Decimal visitCount;

        @InvocableVariable(label='Visits' description='JSON-serialized list of VisitSummaryDTO records.')
        public String visits;

        @InvocableVariable(label='Message' description='Human-readable summary of visit retrieval.')
        public String message;
    }

    public class FeedbackSummaryDTO {
        public Id feedbackId;
        public Decimal rating;
        public String interestLevel;
        public String comments;
        public String nextAction;
    }

    public class VisitSummaryDTO {
        public Id visitId;
        public String visitName;
        public Id buyerProfileId;
        public String buyerName;
        public Id propertyId;
        public String propertyName;
        public Datetime visitDateTime;
        public String visitDateTimeIST;
        public String displayTimezone;
        public String visitStatus;
        public String notes;
        public Id assignedRepId;
        public Boolean hasFeedback;
        public List<FeedbackSummaryDTO> feedback;
    }

    @InvocableMethod(
        label='Get Property Visits'
        description='Read-only retrieval of Property_Visit__c records visible to the running user.'
    )
    public static List<Response> getPropertyVisits(List<Request> requests) {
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
        res.success = false;
        res.visitCount = 0;

        try {
            if (!Schema.sObjectType.Property_Visit__c.isAccessible()) {
                res.message = 'Insufficient permissions to read Property Visit records.';
                return res;
            }

            Id resolvedBuyerId = null;
            if (req != null && !String.isBlank(req.buyerProfileId)) {
                Id parsedId = Id.valueOf(req.buyerProfileId.trim());
                if (parsedId.getSObjectType() != Buyer_Profile__c.SObjectType) {
                    res.message = 'Invalid buyerProfileId. Expected a Buyer_Profile__c Salesforce ID.';
                    return res;
                }
                resolvedBuyerId = parsedId;
            } else if (req != null && !String.isBlank(req.buyerName)) {
                String targetName = req.buyerName.trim();
                List<BuyerRequirementsDTO> candidates = BuyerProfileService.findBuyerProfiles(null, null, null, targetName);
                List<BuyerRequirementsDTO> exact = new List<BuyerRequirementsDTO>();
                for (BuyerRequirementsDTO dto : candidates) {
                    if (dto.buyerName != null && dto.buyerName.trim().equalsIgnoreCase(targetName)) {
                        exact.add(dto);
                    }
                }
                if (exact.isEmpty()) {
                    res.success = true;
                    res.visits = '[]';
                    res.message = candidates.isEmpty()
                        ? 'No matching buyer profile was found for "' + targetName + '".'
                        : 'No exact buyer match found for "' + targetName + '". Please confirm the full name.';
                    return res;
                }
                if (exact.size() > 1) {
                    res.success = true;
                    res.visits = '[]';
                    res.message = 'Multiple buyer profiles matched "' + targetName + '". Please provide an email or Buyer Profile ID.';
                    return res;
                }
                resolvedBuyerId = exact[0].buyerProfileId;
            }

            String statusFilter = (req != null && !String.isBlank(req.visitStatus)) ? req.visitStatus.trim() : null;
            if (statusFilter != null && !VALID_STATUSES.contains(statusFilter)) {
                res.message = 'Invalid visitStatus: ' + statusFilter;
                return res;
            }

            Boolean onlyUpcoming = (req != null && req.upcomingOnly == true);
            if (onlyUpcoming && statusFilter == 'Completed') {
                res.success = true;
                res.visits = '[]';
                res.message = 'No visits match both upcomingOnly=true and visitStatus=Completed.';
                return res;
            }

            List<String> filters = new List<String>();
            if (resolvedBuyerId != null) {
                filters.add('Buyer_Profile__c = :resolvedBuyerId');
            }
            if (statusFilter != null) {
                filters.add('Visit_Status__c = :statusFilter');
            } else if (onlyUpcoming) {
                filters.add('Visit_Status__c IN :UPCOMING_STATUSES');
            }
            Datetime nowDt = System.now();
            if (onlyUpcoming) {
                filters.add('Visit_DateTime__c >= :nowDt');
            }

            String whereClause = filters.isEmpty() ? '' : (' WHERE ' + String.join(filters, ' AND '));
            String orderClause = onlyUpcoming ? ' ORDER BY Visit_DateTime__c ASC, Name ASC' : ' ORDER BY Visit_DateTime__c DESC, Name ASC';

            String soql =
                'SELECT Id, Name, Buyer_Profile__c, Buyer_Profile__r.Buyer_Name__c, ' +
                'Property__c, Property__r.Name, Visit_DateTime__c, Visit_Status__c, Notes__c, Assigned_Rep__c ' +
                'FROM Property_Visit__c' + whereClause +
                ' WITH USER_MODE' + orderClause + ' LIMIT ' + MAX_RESULTS;

            List<Property_Visit__c> rawVisits = Database.query(soql);
            SObjectAccessDecision decision = Security.stripInaccessible(AccessType.READABLE, rawVisits);
            Boolean canReadNotes = Schema.sObjectType.Property_Visit__c.fields.Notes__c.isAccessible();
            Boolean canReadBuyerName = Schema.sObjectType.Buyer_Profile__c.isAccessible()
                && Schema.sObjectType.Buyer_Profile__c.fields.Buyer_Name__c.isAccessible();
            Boolean canReadPropertyName = Schema.sObjectType.Property__c.isAccessible()
                && Schema.sObjectType.Property__c.fields.Name.isAccessible();

            List<Property_Visit__c> accessibleVisits = new List<Property_Visit__c>();
            Set<Id> visitIds = new Set<Id>();
            for (SObject sObj : decision.getRecords()) {
                Property_Visit__c v = (Property_Visit__c) sObj;
                accessibleVisits.add(v);
                visitIds.add(v.Id);
            }

            Map<Id, List<FeedbackSummaryDTO>> feedbackByVisit = new Map<Id, List<FeedbackSummaryDTO>>();
            if (!visitIds.isEmpty() && Schema.sObjectType.Property_Feedback__c.isAccessible()) {
                List<Property_Feedback__c> rawFeedback = [
                    SELECT Id, Property_Visit__c, Rating__c, Interest_Level__c, Comments__c, Next_Action__c
                    FROM Property_Feedback__c
                    WHERE Property_Visit__c IN :visitIds
                    WITH USER_MODE
                    ORDER BY CreatedDate DESC
                    LIMIT 200
                ];
                SObjectAccessDecision fbDecision = Security.stripInaccessible(AccessType.READABLE, rawFeedback);
                Boolean canReadRating = Schema.sObjectType.Property_Feedback__c.fields.Rating__c.isAccessible();
                Boolean canReadInterestLevel = Schema.sObjectType.Property_Feedback__c.fields.Interest_Level__c.isAccessible();
                Boolean canReadComments = Schema.sObjectType.Property_Feedback__c.fields.Comments__c.isAccessible();
                Boolean canReadNextAction = Schema.sObjectType.Property_Feedback__c.fields.Next_Action__c.isAccessible();
                for (SObject fbObj : fbDecision.getRecords()) {
                    Property_Feedback__c fb = (Property_Feedback__c) fbObj;
                    if (fb.Property_Visit__c == null) {
                        continue;
                    }
                    if (!feedbackByVisit.containsKey(fb.Property_Visit__c)) {
                        feedbackByVisit.put(fb.Property_Visit__c, new List<FeedbackSummaryDTO>());
                    }
                    FeedbackSummaryDTO fbDto = new FeedbackSummaryDTO();
                    fbDto.feedbackId = fb.Id;
                    fbDto.rating = canReadRating ? fb.Rating__c : null;
                    fbDto.interestLevel = canReadInterestLevel ? fb.Interest_Level__c : null;
                    fbDto.comments = canReadComments ? fb.Comments__c : null;
                    fbDto.nextAction = canReadNextAction ? fb.Next_Action__c : null;
                    feedbackByVisit.get(fb.Property_Visit__c).add(fbDto);
                }
            }

            List<VisitSummaryDTO> dtos = new List<VisitSummaryDTO>();
            for (Property_Visit__c v : accessibleVisits) {
                VisitSummaryDTO dto = new VisitSummaryDTO();
                dto.visitId = v.Id;
                dto.visitName = v.Name;
                dto.buyerProfileId = v.Buyer_Profile__c;
                dto.buyerName = (canReadBuyerName && v.Buyer_Profile__r != null) ? v.Buyer_Profile__r.Buyer_Name__c : null;
                dto.propertyId = v.Property__c;
                dto.propertyName = (canReadPropertyName && v.Property__r != null) ? v.Property__r.Name : null;
                dto.visitDateTime = v.Visit_DateTime__c;
                dto.visitDateTimeIST = v.Visit_DateTime__c != null
                    ? v.Visit_DateTime__c.format('yyyy-MM-dd hh:mm a z', 'Asia/Kolkata')
                    : null;
                dto.displayTimezone = 'Asia/Kolkata';
                dto.visitStatus = v.Visit_Status__c;
                dto.notes = canReadNotes ? v.Notes__c : null;
                dto.assignedRepId = v.Assigned_Rep__c;
                List<FeedbackSummaryDTO> visitFb = feedbackByVisit.containsKey(v.Id)
                    ? feedbackByVisit.get(v.Id)
                    : new List<FeedbackSummaryDTO>();
                dto.feedback = visitFb;
                dto.hasFeedback = !visitFb.isEmpty();
                dtos.add(dto);
            }

            res.success = true;
            res.visitCount = dtos.size();
            res.visits = JSON.serialize(dtos);
            res.message = dtos.isEmpty()
                ? 'No property visits matched the supplied criteria.'
                : 'Retrieved ' + dtos.size() + ' property visit(s).';
        } catch (QailloValidationException e) {
            res.message = e.getMessage();
        } catch (StringException e) {
            res.message = 'Invalid Salesforce ID format.';
        } catch (Exception e) {
            res.message = 'Unable to retrieve property visits.';
        }
        return res;
    }
}
