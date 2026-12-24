/**
 * @description Service for property visit availability checks, scheduling, rescheduling,
 *              and cancellation on Property_Visit__c with conflict detection and security enforcement.
 */
public with sharing class PropertyVisitService {
    private static final Integer CONFLICT_WINDOW_MINUTES = 59;
    private static final Set<String> ACTIVE_VISIT_STATUSES = new Set<String>{ 'Scheduled', 'Rescheduled' };

    /**
     * @description Checks whether a Property__c (and optional Assigned_Rep__c) is available
     *              at the requested date/time without creating any records.
     * @param propertyId Target Property__c ID.
     * @param requestedDateTime Requested visit Datetime.
     * @param assignedRepId Optional User ID of the assigned sales representative.
     * @return PropertyVisitResult Availability status and alternative slots if busy.
     */
    public static PropertyVisitResult checkAvailability(
        Id propertyId,
        Datetime requestedDateTime,
        Id assignedRepId
    ) {
        if (!Schema.sObjectType.Property_Visit__c.isAccessible() || !Schema.sObjectType.Property__c.isAccessible()) {
            throw new QailloVisitException('Insufficient permissions to check property visit availability.');
        }
        if (propertyId == null || requestedDateTime == null) {
            throw new QailloValidationException('Property ID and requested Visit Date/Time are required.');
        }

        PropertyVisitResult res = new PropertyVisitResult();
        res.visitDateTime = requestedDateTime;

        if (requestedDateTime <= System.now()) {
            res.isSuccess = true;
            res.isAvailable = false;
            res.message = 'Requested visit time must be in the future.';
            return res;
        }

        List<Property__c> props = [
            SELECT Id, Availability_Status__c
            FROM Property__c
            WHERE Id = :propertyId
            WITH USER_MODE
            LIMIT 1
        ];
        if (props.isEmpty()) {
            throw new QailloVisitException('Property not found or inaccessible.');
        }
        if (props[0].Availability_Status__c != 'Available') {
            res.isSuccess = true;
            res.isAvailable = false;
            res.message = 'Property is not currently available for visits (Status: ' + props[0].Availability_Status__c + ').';
            return res;
        }

        Boolean hasConflict = hasSchedulingConflict(propertyId, requestedDateTime, assignedRepId, null);
        res.isSuccess = true;
        res.isAvailable = !hasConflict;
        if (hasConflict) {
            res.message = 'The requested time slot conflicts with an existing scheduled visit.';
            res.availableSlots.add(requestedDateTime.addHours(1));
            res.availableSlots.add(requestedDateTime.addHours(2));
        } else {
            res.message = 'Requested time slot is available.';
        }
        return res;
    }

    /**
     * @description Schedules a new Property_Visit__c after revalidating property availability
     *              and locking the parent Property__c record to mitigate concurrent bookings.
     * @param request Visit scheduling parameters.
     * @return PropertyVisitResult Created visit ID, status, and confirmation message.
     */
    public static PropertyVisitResult scheduleVisit(PropertyVisitRequest request) {
        if (!Schema.sObjectType.Property_Visit__c.isCreateable()) {
            throw new QailloVisitException('Insufficient permissions to schedule property visits.');
        }
        if (request == null || request.buyerProfileId == null || request.propertyId == null || request.visitDateTime == null) {
            throw new QailloValidationException('Buyer Profile, Property, and Visit Date/Time are required.');
        }

        // Lock parent Property__c row to serialize concurrent booking transactions for the same property
        List<Property__c> lockedProps = [
            SELECT Id, Availability_Status__c
            FROM Property__c
            WHERE Id = :request.propertyId
            WITH USER_MODE
            LIMIT 1
            FOR UPDATE
        ];
        if (lockedProps.isEmpty()) {
            throw new QailloVisitException('Property not found or inaccessible.');
        }
        if (lockedProps[0].Availability_Status__c != 'Available') {
            throw new QailloVisitException('Cannot schedule a visit for a property with status: ' + lockedProps[0].Availability_Status__c);
        }
        if (request.visitDateTime <= System.now()) {
            throw new QailloValidationException('Visit Date and Time must be in the future.');
        }

        // Verify buyer profile exists and is accessible
        BuyerProfileService.getBuyerProfileById(request.buyerProfileId);

        if (hasSchedulingConflict(request.propertyId, request.visitDateTime, request.assignedRepId, null)) {
            throw new QailloVisitException('Scheduling conflict: another visit is already booked within 60 minutes of the requested slot.');
        }

        Property_Visit__c visit = new Property_Visit__c(
            Buyer_Profile__c = request.buyerProfileId,
            Property__c = request.propertyId,
            Visit_DateTime__c = request.visitDateTime,
            Visit_Status__c = 'Scheduled',
            Assigned_Rep__c = request.assignedRepId,
            Notes__c = request.notes
        );

        SObjectAccessDecision decision = Security.stripInaccessible(
            AccessType.CREATABLE,
            new List<Property_Visit__c>{ visit }
        );
        List<Property_Visit__c> safeRecords = (List<Property_Visit__c>) decision.getRecords();
        insert safeRecords;

        PropertyVisitResult res = new PropertyVisitResult();
        res.isSuccess = true;
        res.isAvailable = true;
        res.visitId = safeRecords[0].Id;
        res.visitStatus = 'Scheduled';
        res.visitDateTime = request.visitDateTime;
        res.message = 'Property visit scheduled successfully.';
        return res;
    }

    /**
     * @description Reschedules an existing Scheduled or Rescheduled Property_Visit__c
     *              after checking conflicts for the new slot.
     * @param request Visit reschedule parameters (visitId and new visitDateTime required).
     * @return PropertyVisitResult Updated visit details.
     */
    public static PropertyVisitResult rescheduleVisit(PropertyVisitRequest request) {
        if (!Schema.sObjectType.Property_Visit__c.isUpdateable()) {
            throw new QailloVisitException('Insufficient permissions to reschedule property visits.');
        }
        if (request == null || request.visitId == null || request.visitDateTime == null) {
            throw new QailloValidationException('Visit ID and new Visit Date/Time are required for rescheduling.');
        }
        if (request.visitDateTime <= System.now()) {
            throw new QailloValidationException('New Visit Date and Time must be in the future.');
        }

        List<Property_Visit__c> visits = [
            SELECT Id, Property__c, Buyer_Profile__c, Assigned_Rep__c, Visit_Status__c, Notes__c
            FROM Property_Visit__c
            WHERE Id = :request.visitId
            WITH USER_MODE
            LIMIT 1
        ];
        if (visits.isEmpty()) {
            throw new QailloVisitException('Property Visit not found or inaccessible.');
        }

        Property_Visit__c existing = visits[0];
        if (!ACTIVE_VISIT_STATUSES.contains(existing.Visit_Status__c)) {
            throw new QailloVisitException('Only Scheduled or Rescheduled visits can be rescheduled. Current status: ' + existing.Visit_Status__c);
        }

        // Lock parent Property__c during conflict revalidation
        List<Property__c> lockedProps = [
            SELECT Id
            FROM Property__c
            WHERE Id = :existing.Property__c
            WITH USER_MODE
            LIMIT 1
            FOR UPDATE
        ];
        if (lockedProps.isEmpty()) {
            throw new QailloVisitException('Associated Property is inaccessible.');
        }

        Id repId = request.assignedRepId != null ? request.assignedRepId : existing.Assigned_Rep__c;
        if (hasSchedulingConflict(existing.Property__c, request.visitDateTime, repId, existing.Id)) {
            throw new QailloVisitException('Scheduling conflict: the requested new slot overlaps with an existing visit.');
        }

        existing.Visit_DateTime__c = request.visitDateTime;
        existing.Visit_Status__c = 'Rescheduled';
        if (!String.isBlank(request.notes)) {
            existing.Notes__c = request.notes;
        }

        SObjectAccessDecision decision = Security.stripInaccessible(
            AccessType.UPDATABLE,
            new List<Property_Visit__c>{ existing }
        );
        update decision.getRecords();

        PropertyVisitResult res = new PropertyVisitResult();
        res.isSuccess = true;
        res.isAvailable = true;
        res.visitId = existing.Id;
        res.visitStatus = 'Rescheduled';
        res.visitDateTime = request.visitDateTime;
        res.message = 'Property visit rescheduled successfully.';
        return res;
    }

    /**
     * @description Cancels an existing active Property_Visit__c while preserving the historical record.
     * @param request Visit cancellation parameters (visitId and cancellationReason required).
     * @return PropertyVisitResult Cancellation confirmation.
     */
    public static PropertyVisitResult cancelVisit(PropertyVisitRequest request) {
        if (!Schema.sObjectType.Property_Visit__c.isUpdateable()) {
            throw new QailloVisitException('Insufficient permissions to cancel property visits.');
        }
        if (request == null || request.visitId == null || String.isBlank(request.cancellationReason)) {
            throw new QailloValidationException('Visit ID and Cancellation Reason are required.');
        }

        List<Property_Visit__c> visits = [
            SELECT Id, Visit_Status__c, Visit_DateTime__c
            FROM Property_Visit__c
            WHERE Id = :request.visitId
            WITH USER_MODE
            LIMIT 1
        ];
        if (visits.isEmpty()) {
            throw new QailloVisitException('Property Visit not found or inaccessible.');
        }

        Property_Visit__c existing = visits[0];
        if (!ACTIVE_VISIT_STATUSES.contains(existing.Visit_Status__c)) {
            throw new QailloVisitException('Cannot cancel a visit with status: ' + existing.Visit_Status__c);
        }

        existing.Visit_Status__c = 'Cancelled';
        existing.Cancellation_Reason__c = request.cancellationReason.trim();

        SObjectAccessDecision decision = Security.stripInaccessible(
            AccessType.UPDATABLE,
            new List<Property_Visit__c>{ existing }
        );
        update decision.getRecords();

        PropertyVisitResult res = new PropertyVisitResult();
        res.isSuccess = true;
        res.visitId = existing.Id;
        res.visitStatus = 'Cancelled';
        res.visitDateTime = existing.Visit_DateTime__c;
        res.message = 'Property visit cancelled successfully.';
        return res;
    }

    private static Boolean hasSchedulingConflict(
        Id propertyId,
        Datetime targetTime,
        Id assignedRepId,
        Id excludeVisitId
    ) {
        Datetime windowStart = targetTime.addMinutes(-CONFLICT_WINDOW_MINUTES);
        Datetime windowEnd = targetTime.addMinutes(CONFLICT_WINDOW_MINUTES);

        List<Property_Visit__c> nearbyVisits = [
            SELECT Id, Property__c, Assigned_Rep__c, Visit_DateTime__c
            FROM Property_Visit__c
            WHERE Visit_Status__c IN :ACTIVE_VISIT_STATUSES
              AND Visit_DateTime__c >= :windowStart
              AND Visit_DateTime__c <= :windowEnd
              AND (Property__c = :propertyId OR (Assigned_Rep__c != null AND Assigned_Rep__c = :assignedRepId))
            WITH USER_MODE
        ];

        for (Property_Visit__c v : nearbyVisits) {
            if (excludeVisitId != null && v.Id == excludeVisitId) {
                continue;
            }
            return true;
        }
        return false;
    }
}
