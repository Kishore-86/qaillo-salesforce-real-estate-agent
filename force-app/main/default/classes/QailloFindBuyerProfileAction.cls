/**
 * @description Agentforce invocable action: Find Buyer Profile.
 *              Searches Buyer_Profile__c (and Lead/Contact when buyerId is provided)
 *              without creating records or assuming uniqueness when multiple matches exist.
 */
public with sharing class QailloFindBuyerProfileAction {
    public class Request {
        @InvocableVariable(required=false label='Buyer ID' description='Optional Salesforce Lead, Contact, or Buyer_Profile__c ID.')
        public String buyerId;

        @InvocableVariable(required=false label='Email' description='Optional buyer email address.')
        public String email;

        @InvocableVariable(required=false label='Phone' description='Optional buyer phone number.')
        public String phone;

        @InvocableVariable(required=false label='Buyer Name' description='Optional buyer full name to search Buyer_Name__c.')
        public String buyerName;

        @InvocableVariable(required=false label='List Active Buyers' description='Optional flag; set true to retrieve all accessible active buyer profiles.')
        public Boolean listActiveBuyers;
    }

    public class Response {
        @InvocableVariable(label='Success' description='True if lookup completed without errors.')
        public Boolean success;

        @InvocableVariable(label='Buyer Found' description='True if a unique matching buyer profile was found.')
        public Boolean buyerFound;

        @InvocableVariable(label='Buyer ID' description='Matched Lead or Contact Salesforce ID.')
        public String buyerId;

        @InvocableVariable(label='Buyer Profile ID' description='Matched Buyer_Profile__c Salesforce ID.')
        public String buyerProfileId;

        @InvocableVariable(label='Buyer Name' description='Matched buyer full name.')
        public String buyerName;

        @InvocableVariable(label='Buyer Details' description='Structured buyer profile preferences and contact summary.')
        public String buyerDetails;

        @InvocableVariable(label='Message' description='Human-readable lookup outcome.')
        public String message;
    }

    @InvocableMethod(
        label='Find Buyer Profile'
        description='Finds an existing buyer using buyerId, email, phone, or buyerName without creating records.'
    )
    public static List<Response> findBuyerProfile(List<Request> requests) {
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
        res.buyerFound = false;

        try {
            if (req != null && req.listActiveBuyers == true) {
                List<BuyerRequirementsDTO> activeBuyers = BuyerProfileService.getActiveBuyerProfiles();
                res.success = true;
                res.buyerFound = !activeBuyers.isEmpty();
                res.buyerDetails = JSON.serialize(activeBuyers);
                res.message = activeBuyers.isEmpty()
                    ? 'No active buyer profiles were found.'
                    : 'Retrieved ' + activeBuyers.size() + ' active buyer profile(s).';
                return res;
            }

            if (
                req == null ||
                (String.isBlank(req.buyerId) &&
                 String.isBlank(req.email) &&
                 String.isBlank(req.phone) &&
                 String.isBlank(req.buyerName))
            ) {
                res.message = 'Provide at least one identifier (buyerId, email, phone, or buyerName).';
                return res;
            }

            Id profileIdParam;
            Id leadOrContactId;
            if (!String.isBlank(req.buyerId)) {
                Id parsedId = Id.valueOf(req.buyerId.trim());
                Schema.SObjectType sType = parsedId.getSObjectType();
                if (sType == Buyer_Profile__c.SObjectType) {
                    profileIdParam = parsedId;
                } else if (sType == Lead.SObjectType || sType == Contact.SObjectType) {
                    leadOrContactId = parsedId;
                } else {
                    res.message = 'Unsupported buyerId record type. Expected Lead, Contact, or Buyer_Profile__c ID.';
                    return res;
                }
            }

            Boolean nameOnlyLookup = (leadOrContactId == null && profileIdParam == null && String.isBlank(req.email) && String.isBlank(req.phone) && !String.isBlank(req.buyerName));
            List<BuyerRequirementsDTO> matches;
            if (leadOrContactId != null) {
                matches = queryByLeadOrContact(leadOrContactId);
            } else {
                matches = BuyerProfileService.findBuyerProfiles(req.email, req.phone, profileIdParam, req.buyerName);
            }

            if (matches.isEmpty()) {
                res.success = true;
                res.buyerFound = false;
                res.message = 'No matching buyer profile was found.';
                return res;
            }

            if (nameOnlyLookup) {
                String targetName = req.buyerName.trim();
                List<BuyerRequirementsDTO> exactMatches = new List<BuyerRequirementsDTO>();
                for (BuyerRequirementsDTO dto : matches) {
                    if (dto.buyerName != null && dto.buyerName.trim().equalsIgnoreCase(targetName)) {
                        exactMatches.add(dto);
                    }
                }
                if (exactMatches.isEmpty()) {
                    res.success = true;
                    res.buyerFound = false;
                    res.buyerDetails = JSON.serialize(matches);
                    res.message = 'No exact match found for "' + targetName + '", but ' + matches.size() +
                        ' partial candidate(s) matched. Please confirm the full name or provide an email or phone.';
                    return res;
                }
                if (exactMatches.size() > 1) {
                    res.success = true;
                    res.buyerFound = false;
                    res.buyerDetails = JSON.serialize(exactMatches);
                    res.message = 'Multiple buyer profiles (' + exactMatches.size() + ') matched "' + targetName +
                        '". Please provide an email, phone, or Buyer Profile ID to disambiguate.';
                    return res;
                }
                matches = exactMatches;
            } else if (matches.size() > 1) {
                res.success = true;
                res.buyerFound = false;
                res.buyerDetails = JSON.serialize(matches);
                res.message = 'Multiple buyer profiles (' + matches.size() + ') matched the supplied identifier. Please provide an additional identifier to disambiguate.';
                return res;
            }

            BuyerRequirementsDTO found = matches[0];
            res.success = true;
            res.buyerFound = true;
            res.buyerProfileId = String.valueOf(found.buyerProfileId);
            res.buyerId = found.leadId != null ? String.valueOf(found.leadId) : (found.contactId != null ? String.valueOf(found.contactId) : null);
            res.buyerName = found.buyerName;
            res.buyerDetails = JSON.serialize(found);
            res.message = 'Unique buyer profile found: ' + found.buyerName;
        } catch (QailloValidationException e) {
            res.message = e.getMessage();
        } catch (StringException e) {
            res.message = 'Invalid Salesforce ID format provided for buyerId.';
        } catch (Exception e) {
            res.message = 'Unable to look up buyer profile.';
        }
        return res;
    }

    private static List<BuyerRequirementsDTO> queryByLeadOrContact(Id leadOrContactId) {
        if (!Schema.sObjectType.Buyer_Profile__c.isAccessible()) {
            throw new QailloValidationException('Insufficient permissions to read Buyer Profile records.');
        }
        List<BuyerRequirementsDTO> results = new List<BuyerRequirementsDTO>();
        for (Buyer_Profile__c rec : [
            SELECT Id, Buyer_Name__c, Lead__c, Contact__c, Email__c, Phone__c,
                   Budget_Min__c, Budget_Max__c, Preferred_City__c, Preferred_Locations__c,
                   Property_Type__c, Bedrooms_Required__c, Preferred_Amenities__c,
                   Purchase_Timeline__c, Buyer_Status__c
            FROM Buyer_Profile__c
            WHERE Lead__c = :leadOrContactId OR Contact__c = :leadOrContactId
            WITH USER_MODE
            LIMIT 10
        ]) {
            results.add(BuyerRequirementsDTO.fromSObject(rec));
        }
        return results;
    }
}