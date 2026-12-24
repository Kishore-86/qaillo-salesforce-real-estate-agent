/**
 * @description Invocable Apex adapter used by Qaillo_CreateLead Flow.
 *              Validates required fields, checks for duplicate Leads by Email/Phone,
 *              enforces CRUD/FLS in user mode, and creates a Salesforce Lead.
 */
public with sharing class QailloCreateLeadFlowAction {
    private static final Set<String> VALID_LEAD_STATUSES = new Set<String>{
        'Open - Not Contacted', 'Working - Contacted', 'Closed - Converted', 'Closed - Not Converted', 'Disqualified'
    };

    public class Request {
        @InvocableVariable(required=false label='First Name')
        public String firstName;

        @InvocableVariable(required=false label='Last Name')
        public String lastName;

        @InvocableVariable(required=false label='Company')
        public String company;

        @InvocableVariable(required=false label='Email')
        public String email;

        @InvocableVariable(required=false label='Phone')
        public String phone;

        @InvocableVariable(required=false label='Status')
        public String status;

        @InvocableVariable(required=false label='Description')
        public String description;

        @InvocableVariable(required=false label='Is Confirmed')
        public Boolean isConfirmed;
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

    @InvocableMethod(
        label='Qaillo Create Lead Flow Action'
        description='Validates and creates a Salesforce Lead with duplicate checking and CRUD/FLS enforcement.'
    )
    public static List<Response> createLead(List<Request> requests) {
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
        res.outSuccess = false;

        try {
            if (req == null || req.isConfirmed != true) {
                res.outErrorCode = 'CONFIRMATION_REQUIRED';
                res.outMessage = 'Explicit confirmation (isConfirmed = true) is required before creating a Lead.';
                return res;
            }
            if (!Schema.sObjectType.Lead.isCreateable()) {
                res.outErrorCode = 'INSUFFICIENT_ACCESS';
                res.outMessage = 'Insufficient permissions to create Lead records.';
                return res;
            }
            if (req == null || String.isBlank(req.firstName) || String.isBlank(req.lastName)) {
                res.outErrorCode = 'MISSING_REQUIRED_INPUT';
                res.outMessage = 'First Name and Last Name are required to create a Lead.';
                return res;
            }
            if (String.isBlank(req.email) || String.isBlank(req.phone)) {
                res.outErrorCode = 'MISSING_REQUIRED_INPUT';
                res.outMessage = 'Email and Phone are required to create a Lead.';
                return res;
            }

            String emailVal = req.email.trim();
            String phoneVal = req.phone.trim();
            String companyVal = String.isBlank(req.company) ? 'Individual Buyer' : req.company.trim();
            String statusVal = String.isBlank(req.status) ? 'Open - Not Contacted' : req.status.trim();
            if (!VALID_LEAD_STATUSES.contains(statusVal)) {
                res.outErrorCode = 'INVALID_STATUS';
                res.outMessage = 'Invalid Lead Status: ' + statusVal;
                return res;
            }

            if (Schema.sObjectType.Lead.isAccessible()) {
                List<Lead> duplicates = [
                    SELECT Id, Name, Email, Phone
                    FROM Lead
                    WHERE Email = :emailVal OR Phone = :phoneVal
                    WITH USER_MODE
                    LIMIT 5
                ];
                if (!duplicates.isEmpty()) {
                    res.outErrorCode = 'DUPLICATE_LEAD';
                    res.outRecordId = String.valueOf(duplicates[0].Id);
                    res.outMessage = 'A matching Lead already exists (' + duplicates[0].Name + ', ID: ' + duplicates[0].Id + ').';
                    return res;
                }
            }

            Lead newLead = new Lead(
                FirstName = req.firstName.trim(),
                LastName = req.lastName.trim(),
                Company = companyVal,
                Email = emailVal,
                Phone = phoneVal,
                Status = statusVal,
                Description = String.isBlank(req.description) ? null : req.description.trim()
            );

            SObjectAccessDecision decision = Security.stripInaccessible(
                AccessType.CREATABLE,
                new List<Lead>{ newLead }
            );
            Database.SaveResult sr = Database.insert(decision.getRecords(), false, AccessLevel.USER_MODE)[0];
            if (!sr.isSuccess()) {
                Database.Error err = sr.getErrors()[0];
                res.outErrorCode = err.getStatusCode() == StatusCode.DUPLICATES_DETECTED ? 'DUPLICATE_LEAD' : 'CREATE_FAILED';
                res.outMessage = err.getMessage();
                return res;
            }

            res.outSuccess = true;
            res.outRecordId = String.valueOf(sr.getId());
            res.outMessage = 'Lead created successfully for ' + newLead.FirstName + ' ' + newLead.LastName + '.';
        } catch (Exception e) {
            res.outErrorCode = 'CREATE_FAILED';
            res.outMessage = 'Unable to create Lead record.';
        }
        return res;
    }
}
