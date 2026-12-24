/**
 * @description Service for retrieving, looking up, and validating Buyer_Profile__c records
 *              and buyer requirements with CRUD, FLS, and sharing enforcement.
 */
public with sharing class BuyerProfileService {
    /**
     * @description Retrieves a Buyer_Profile__c record by ID and maps it to BuyerRequirementsDTO.
     * @param buyerProfileId Salesforce ID of Buyer_Profile__c.
     * @return BuyerRequirementsDTO Mapped buyer profile and requirements.
     */
    public static BuyerRequirementsDTO getBuyerProfileById(Id buyerProfileId) {
        if (buyerProfileId == null) {
            throw new QailloValidationException('Buyer Profile ID is required.');
        }
        if (!Schema.sObjectType.Buyer_Profile__c.isAccessible()) {
            throw new QailloValidationException('Insufficient permissions to read Buyer Profile records.');
        }

        List<Buyer_Profile__c> profiles = [
            SELECT Id, Buyer_Name__c, Lead__c, Contact__c, Email__c, Phone__c,
                   Budget_Min__c, Budget_Max__c, Preferred_City__c, Preferred_Locations__c,
                   Property_Type__c, Bedrooms_Required__c, Preferred_Amenities__c,
                   Purchase_Timeline__c, Buyer_Status__c
            FROM Buyer_Profile__c
            WHERE Id = :buyerProfileId
            WITH USER_MODE
            LIMIT 1
        ];
        if (profiles.isEmpty()) {
            throw new QailloValidationException('Buyer Profile not found or inaccessible.');
        }
        return BuyerRequirementsDTO.fromSObject(profiles[0]);
    }

    /**
     * @description Searches existing Buyer_Profile__c records by ID, email, or phone.
     * @param email Optional buyer email.
     * @param phone Optional buyer phone.
     * @param buyerProfileId Optional Buyer_Profile__c ID.
     * @return List<BuyerRequirementsDTO> Matching accessible profiles.
     */
    public static List<BuyerRequirementsDTO> findBuyerProfiles(String email, String phone, Id buyerProfileId) {
        return findBuyerProfiles(email, phone, buyerProfileId, null);
    }

    /**
     * @description Searches existing Buyer_Profile__c records by ID, email, phone, or buyer name.
     * @param email Optional buyer email.
     * @param phone Optional buyer phone.
     * @param buyerProfileId Optional Buyer_Profile__c ID.
     * @param buyerName Optional buyer name (case-insensitive exact or partial candidate match on Buyer_Name__c).
     * @return List<BuyerRequirementsDTO> Matching accessible profiles.
     */
    public static List<BuyerRequirementsDTO> findBuyerProfiles(
        String email,
        String phone,
        Id buyerProfileId,
        String buyerName
    ) {
        if (!Schema.sObjectType.Buyer_Profile__c.isAccessible()) {
            throw new QailloValidationException('Insufficient permissions to read Buyer Profile records.');
        }
        if (buyerProfileId == null && String.isBlank(email) && String.isBlank(phone) && String.isBlank(buyerName)) {
            throw new QailloValidationException('Provide at least one identifier (ID, email, phone, or buyer name) to look up a buyer.');
        }

        List<String> filters = new List<String>();
        if (buyerProfileId != null) {
            filters.add('Id = :buyerProfileId');
        }
        String emailFilter = String.isBlank(email) ? null : email.trim();
        if (emailFilter != null) {
            filters.add('Email__c = :emailFilter');
        }
        String phoneFilter = String.isBlank(phone) ? null : phone.trim();
        if (phoneFilter != null) {
            filters.add('Phone__c = :phoneFilter');
        }
        String nameFilter = String.isBlank(buyerName) ? null : buyerName.trim();
        String nameLikeFilter = nameFilter == null ? null : '%' + nameFilter + '%';
        if (nameLikeFilter != null) {
            filters.add('Buyer_Name__c LIKE :nameLikeFilter');
        }

        String soql =
            'SELECT Id, Buyer_Name__c, Lead__c, Contact__c, Email__c, Phone__c, ' +
            'Budget_Min__c, Budget_Max__c, Preferred_City__c, Preferred_Locations__c, ' +
            'Property_Type__c, Bedrooms_Required__c, Preferred_Amenities__c, ' +
            'Purchase_Timeline__c, Buyer_Status__c ' +
            'FROM Buyer_Profile__c WHERE (' + String.join(filters, ' OR ') + ') ' +
            'WITH USER_MODE ORDER BY LastModifiedDate DESC LIMIT 20';

        List<BuyerRequirementsDTO> results = new List<BuyerRequirementsDTO>();
        for (Buyer_Profile__c rec : Database.query(soql)) {
            results.add(BuyerRequirementsDTO.fromSObject(rec));
        }
        return results;
    }

    /**
     * @description Retrieves all accessible active Buyer_Profile__c records.
     * @return List<BuyerRequirementsDTO> Active buyer profiles visible to the running user.
     */
    public static List<BuyerRequirementsDTO> getActiveBuyerProfiles() {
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
            WHERE Buyer_Status__c = 'Active'
            WITH USER_MODE
            ORDER BY Buyer_Name__c ASC
            LIMIT 50
        ]) {
            results.add(BuyerRequirementsDTO.fromSObject(rec));
        }
        return results;
    }

    /**
     * @description Validates buyer requirements and Lead/Contact reference rules.
     *              Throws QailloValidationException on invalid inputs.
     * @param req BuyerRequirementsDTO to validate.
     */
    public static void validateBuyerRequirements(BuyerRequirementsDTO req) {
        if (req == null) {
            throw new QailloValidationException('Buyer requirements are required.');
        }
        if (req.budgetMin != null && req.budgetMin < 0) {
            throw new QailloValidationException('Minimum budget cannot be negative.');
        }
        if (req.budgetMax != null && req.budgetMax <= 0) {
            throw new QailloValidationException('Maximum budget must be greater than zero.');
        }
        if (req.budgetMin != null && req.budgetMax != null && req.budgetMin > req.budgetMax) {
            throw new QailloValidationException('Minimum budget cannot exceed maximum budget.');
        }
        if (req.bedroomsRequired != null && req.bedroomsRequired < 0) {
            throw new QailloValidationException('Bedrooms required cannot be negative.');
        }
        if (req.leadId != null && req.contactId != null) {
            throw new QailloValidationException('A Buyer Profile cannot reference both a Lead and a Contact.');
        }
        if (req.buyerProfileId != null && req.leadId == null && req.contactId == null) {
            throw new QailloValidationException('A persisted Buyer Profile must reference either a Lead or a Contact.');
        }
    }
}
