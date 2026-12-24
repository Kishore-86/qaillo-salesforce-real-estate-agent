/**
 * @description Agentforce invocable action: Search Lead (Read-Only).
 *              Searches standard Salesforce Lead records by ID, Name, Email, or Phone
 *              with sharing, CRUD, and FLS enforcement without assuming uniqueness on name matches.
 */
public with sharing class QailloSearchLeadAction {
    private static final Integer MAX_RESULTS = 20;

    public class Request {
        @InvocableVariable(required=false label='Lead ID' description='Optional Salesforce Lead ID.')
        public String leadId;

        @InvocableVariable(required=false label='Name' description='Optional Lead full or partial name.')
        public String name;

        @InvocableVariable(required=false label='Email' description='Optional Lead email address.')
        public String email;

        @InvocableVariable(required=false label='Phone' description='Optional Lead phone number.')
        public String phone;
    }

    public class Response {
        @InvocableVariable(label='Success' description='True if Lead search completed without errors.')
        public Boolean success;

        @InvocableVariable(label='Lead Found' description='True only when exactly one matching Lead is found.')
        public Boolean leadFound;

        @InvocableVariable(label='Lead Count' description='Total number of matching Leads returned.')
        public Decimal leadCount;

        @InvocableVariable(label='Lead ID' description='Matched Lead ID when exactly one Lead is found.')
        public String leadId;

        @InvocableVariable(label='Leads' description='JSON-serialized list of matching LeadSummaryDTO records.')
        public String leads;

        @InvocableVariable(label='Message' description='Human-readable search outcome.')
        public String message;
    }

    public class LeadSummaryDTO {
        public Id id;
        public String name;
        public String firstName;
        public String lastName;
        public String company;
        public String email;
        public String phone;
        public String status;
        public String description;
    }

    @InvocableMethod(
        label='Search Lead'
        description='Searches Salesforce Lead records by leadId, name, email, or phone without creating records.'
    )
    public static List<Response> searchLeads(List<Request> requests) {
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
        res.leadFound = false;
        res.leadCount = 0;

        try {
            if (!Schema.sObjectType.Lead.isAccessible()) {
                res.message = 'Insufficient permissions to read Lead records.';
                return res;
            }
            if (
                req == null ||
                (String.isBlank(req.leadId) && String.isBlank(req.name) && String.isBlank(req.email) && String.isBlank(req.phone))
            ) {
                res.message = 'Provide at least one identifier (leadId, name, email, or phone).';
                return res;
            }

            List<String> filters = new List<String>();
            Id idFilter = null;
            if (!String.isBlank(req.leadId)) {
                Id parsedId = Id.valueOf(req.leadId.trim());
                if (parsedId.getSObjectType() != Lead.SObjectType) {
                    res.message = 'Invalid leadId. Expected a Salesforce Lead ID.';
                    return res;
                }
                idFilter = parsedId;
                filters.add('Id = :idFilter');
            }
            String emailFilter = String.isBlank(req.email) ? null : req.email.trim();
            if (emailFilter != null) {
                filters.add('Email = :emailFilter');
            }
            String phoneFilter = String.isBlank(req.phone) ? null : req.phone.trim();
            if (phoneFilter != null) {
                filters.add('Phone = :phoneFilter');
            }
            String nameFilter = String.isBlank(req.name) ? null : req.name.trim();
            String nameLikeFilter = nameFilter == null ? null : '%' + nameFilter + '%';
            if (nameLikeFilter != null) {
                filters.add('Name LIKE :nameLikeFilter');
            }

            String soql =
                'SELECT Id, Name, FirstName, LastName, Company, Email, Phone, Status, Description ' +
                'FROM Lead WHERE (' + String.join(filters, ' OR ') + ') ' +
                'WITH USER_MODE ORDER BY LastModifiedDate DESC LIMIT ' + MAX_RESULTS;

            List<Lead> rawLeads = Database.query(soql);
            SObjectAccessDecision decision = Security.stripInaccessible(AccessType.READABLE, rawLeads);

            List<LeadSummaryDTO> dtos = new List<LeadSummaryDTO>();
            for (SObject sObj : decision.getRecords()) {
                Lead l = (Lead) sObj;
                LeadSummaryDTO dto = new LeadSummaryDTO();
                dto.id = l.Id;
                dto.name = l.Name;
                dto.firstName = l.FirstName;
                dto.lastName = l.LastName;
                dto.company = l.Company;
                dto.email = l.Email;
                dto.phone = l.Phone;
                dto.status = l.Status;
                dto.description = l.Description;
                dtos.add(dto);
            }

            res.success = true;
            res.leadCount = dtos.size();
            res.leads = JSON.serialize(dtos);

            if (dtos.isEmpty()) {
                res.message = 'No matching Lead was found.';
            } else if (dtos.size() == 1) {
                res.leadFound = true;
                res.leadId = String.valueOf(dtos[0].id);
                res.message = 'Unique Lead found: ' + dtos[0].name;
            } else {
                res.leadFound = false;
                res.message = 'Multiple matching Leads (' + dtos.size() + ') found. Please disambiguate using email, phone, or Lead ID.';
            }
        } catch (StringException e) {
            res.message = 'Invalid Salesforce Lead ID format.';
        } catch (Exception e) {
            res.message = 'Unable to search Lead records.';
        }
        return res;
    }
}
