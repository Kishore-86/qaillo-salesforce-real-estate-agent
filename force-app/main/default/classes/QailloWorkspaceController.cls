/**
 * @description Unified LWC workspace controller for the Qaillo Sales Workspace.
 *              Delegates business logic to existing Phase 4 services and enforces
 *              with sharing, WITH USER_MODE, CRUD/FLS, and user-safe error handling.
 */
public with sharing class QailloWorkspaceController {
    public class DashboardSummaryDTO {
        @AuraEnabled public Integer totalAvailableProperties;
        @AuraEnabled public Integer totalRegisteredBuyers;
        @AuraEnabled public Integer upcomingVisitsCount;
        @AuraEnabled public Integer pendingFollowUpsCount;
        @AuraEnabled public List<BuyerOptionDTO> buyerOptions;
        @AuraEnabled public List<HighPriorityBuyerDTO> highPriorityBuyers;
        @AuraEnabled public List<ActivityItemDTO> recentActivities;
    }

    public class BuyerOptionDTO {
        @AuraEnabled public Id id;
        @AuraEnabled public String name;
        @AuraEnabled public String preferredCity;
        @AuraEnabled public Decimal budgetMax;
        @AuraEnabled public String status;
    }

    public class HighPriorityBuyerDTO {
        @AuraEnabled public Id buyerProfileId;
        @AuraEnabled public String buyerName;
        @AuraEnabled public String timeline;
        @AuraEnabled public String propertyName;
        @AuraEnabled public String interestStatus;
        @AuraEnabled public Decimal matchScore;
        @AuraEnabled public String reason;
    }

    public class BuyerOverviewDTO {
        @AuraEnabled public BuyerRequirementsDTO profile;
        @AuraEnabled public List<ActivityItemDTO> interests;
        @AuraEnabled public List<ActivityItemDTO> timeline;
    }

    public class VisitRowDTO {
        @AuraEnabled public Id id;
        @AuraEnabled public String name;
        @AuraEnabled public Id buyerProfileId;
        @AuraEnabled public String buyerName;
        @AuraEnabled public Id propertyId;
        @AuraEnabled public String propertyName;
        @AuraEnabled public Id assignedRepId;
        @AuraEnabled public String assignedRepName;
        @AuraEnabled public Datetime visitDateTime;
        @AuraEnabled public String visitStatus;
        @AuraEnabled public String cancellationReason;
        @AuraEnabled public String notes;
    }

    public class ActivityItemDTO implements Comparable {
        @AuraEnabled public String id;
        @AuraEnabled public String itemType;
        @AuraEnabled public String title;
        @AuraEnabled public String status;
        @AuraEnabled public String detail;
        @AuraEnabled public Datetime activityDate;

        public Integer compareTo(Object otherObj) {
            ActivityItemDTO other = (ActivityItemDTO) otherObj;
            Datetime d1 = this.activityDate;
            Datetime d2 = other.activityDate;
            if (d1 == d2) return 0;
            if (d1 == null) return 1;
            if (d2 == null) return -1;
            return d1 > d2 ? -1 : 1;
        }
    }

    /**
     * @description Retrieves live aggregate dashboard metrics, buyer options, high-priority buyers,
     *              and recent buyer activity in user mode.
     */
    @AuraEnabled(cacheable=true)
    public static DashboardSummaryDTO getDashboardSummary() {
        try {
            DashboardSummaryDTO dto = new DashboardSummaryDTO();
            dto.totalAvailableProperties = Schema.sObjectType.Property__c.isAccessible()
                ? [SELECT COUNT() FROM Property__c WHERE Availability_Status__c = 'Available' WITH USER_MODE]
                : 0;
            dto.totalRegisteredBuyers = Schema.sObjectType.Buyer_Profile__c.isAccessible()
                ? [SELECT COUNT() FROM Buyer_Profile__c WITH USER_MODE]
                : 0;
            Datetime nowDt = System.now();
            dto.upcomingVisitsCount = Schema.sObjectType.Property_Visit__c.isAccessible()
                ? [SELECT COUNT() FROM Property_Visit__c WHERE Visit_Status__c IN ('Scheduled', 'Rescheduled') AND Visit_DateTime__c >= :nowDt WITH USER_MODE]
                : 0;
            Id uid = UserInfo.getUserId();
            dto.pendingFollowUpsCount = Schema.sObjectType.Task.isAccessible()
                ? [SELECT COUNT() FROM Task WHERE IsClosed = false AND OwnerId = :uid WITH USER_MODE]
                : 0;

            dto.buyerOptions = new List<BuyerOptionDTO>();
            if (Schema.sObjectType.Buyer_Profile__c.isAccessible()) {
                for (Buyer_Profile__c bp : [
                    SELECT Id, Buyer_Name__c, Preferred_City__c, Budget_Max__c, Buyer_Status__c
                    FROM Buyer_Profile__c
                    WITH USER_MODE
                    ORDER BY LastModifiedDate DESC
                    LIMIT 50
                ]) {
                    BuyerOptionDTO opt = new BuyerOptionDTO();
                    opt.id = bp.Id;
                    opt.name = bp.Buyer_Name__c;
                    opt.preferredCity = bp.Preferred_City__c;
                    opt.budgetMax = bp.Budget_Max__c;
                    opt.status = bp.Buyer_Status__c;
                    dto.buyerOptions.add(opt);
                }
            }

            dto.highPriorityBuyers = new List<HighPriorityBuyerDTO>();
            if (Schema.sObjectType.Property_Interest__c.isAccessible()) {
                for (Property_Interest__c pi : [
                    SELECT Id, Buyer_Profile__c, Buyer_Profile__r.Buyer_Name__c, Buyer_Profile__r.Purchase_Timeline__c,
                           Property__r.Name, Interest_Status__c, Match_Score__c
                    FROM Property_Interest__c
                    WHERE Interest_Status__c != 'Withdrawn'
                      AND (Interest_Status__c = 'Offer Stage'
                           OR Match_Score__c >= 85
                           OR Buyer_Profile__r.Purchase_Timeline__c = 'Immediate')
                    WITH USER_MODE
                    ORDER BY Match_Score__c DESC NULLS LAST
                    LIMIT 10
                ]) {
                    HighPriorityBuyerDTO hp = new HighPriorityBuyerDTO();
                    hp.buyerProfileId = pi.Buyer_Profile__c;
                    hp.buyerName = pi.Buyer_Profile__r.Buyer_Name__c;
                    hp.timeline = pi.Buyer_Profile__r.Purchase_Timeline__c;
                    hp.propertyName = pi.Property__r.Name;
                    hp.interestStatus = pi.Interest_Status__c;
                    hp.matchScore = pi.Match_Score__c;
                    hp.reason = pi.Interest_Status__c == 'Offer Stage'
                        ? 'Offer Stage'
                        : (pi.Buyer_Profile__r.Purchase_Timeline__c == 'Immediate' ? 'Immediate Timeline' : 'High Match Score');
                    dto.highPriorityBuyers.add(hp);
                }
            }

            dto.recentActivities = new List<ActivityItemDTO>();
            if (Schema.sObjectType.Property_Visit__c.isAccessible()) {
                for (Property_Visit__c v : [
                    SELECT Id, Name, Buyer_Profile__r.Buyer_Name__c, Property__r.Name, Visit_DateTime__c, Visit_Status__c
                    FROM Property_Visit__c
                    WITH USER_MODE
                    ORDER BY LastModifiedDate DESC
                    LIMIT 5
                ]) {
                    ActivityItemDTO item = new ActivityItemDTO();
                    item.id = v.Id;
                    item.itemType = 'Visit';
                    item.title = (v.Buyer_Profile__r.Buyer_Name__c == null ? 'Buyer' : v.Buyer_Profile__r.Buyer_Name__c) +
                        ' — ' + (v.Property__r.Name == null ? 'Property' : v.Property__r.Name);
                    item.status = v.Visit_Status__c;
                    item.detail = v.Name;
                    item.activityDate = v.Visit_DateTime__c;
                    dto.recentActivities.add(item);
                }
            }
            if (Schema.sObjectType.Property_Interest__c.isAccessible()) {
                for (Property_Interest__c pi : [
                    SELECT Id, Name, Buyer_Profile__r.Buyer_Name__c, Property__r.Name, Interest_Status__c, Last_Interaction_Date__c, Match_Score__c
                    FROM Property_Interest__c
                    WITH USER_MODE
                    ORDER BY LastModifiedDate DESC
                    LIMIT 5
                ]) {
                    ActivityItemDTO item = new ActivityItemDTO();
                    item.id = pi.Id;
                    item.itemType = 'Interest';
                    item.title = (pi.Buyer_Profile__r.Buyer_Name__c == null ? 'Buyer' : pi.Buyer_Profile__r.Buyer_Name__c) +
                        ' — ' + (pi.Property__r.Name == null ? 'Property' : pi.Property__r.Name);
                    item.status = pi.Interest_Status__c;
                    item.detail = pi.Match_Score__c == null ? pi.Name : 'Score: ' + pi.Match_Score__c + '%';
                    item.activityDate = pi.Last_Interaction_Date__c;
                    dto.recentActivities.add(item);
                }
            }
            dto.recentActivities.sort();
            return dto;
        } catch (Exception e) {
            throw buildSafeException(e);
        }
    }

    /**
     * @description Retrieves buyer profile details, interests, and chronological activity timeline.
     */
    @AuraEnabled(cacheable=true)
    public static BuyerOverviewDTO getBuyerOverview(Id buyerProfileId) {
        try {
            if (buyerProfileId == null) {
                throw new QailloValidationException('Buyer Profile ID is required.');
            }
            QailloGetBuyerActivityAction.ActivityBundle bundle =
                QailloGetBuyerActivityAction.fetchBuyerActivity(buyerProfileId, null, null);

            BuyerOverviewDTO dto = new BuyerOverviewDTO();
            dto.profile = bundle.buyer;
            dto.interests = new List<ActivityItemDTO>();
            dto.timeline = new List<ActivityItemDTO>();

            for (Property_Interest__c pi : bundle.interests) {
                ActivityItemDTO item = new ActivityItemDTO();
                item.id = pi.Id;
                item.itemType = 'Interest';
                item.title = pi.Property__r.Name;
                item.status = pi.Interest_Status__c;
                item.detail = pi.Match_Score__c == null ? pi.Name : 'Match Score: ' + pi.Match_Score__c + '%';
                item.activityDate = pi.Last_Interaction_Date__c;
                dto.interests.add(item);
                dto.timeline.add(item);
            }
            for (Property_Visit__c v : bundle.visits) {
                ActivityItemDTO item = new ActivityItemDTO();
                item.id = v.Id;
                item.itemType = 'Visit';
                item.title = v.Property__r.Name;
                item.status = v.Visit_Status__c;
                item.detail = String.isBlank(v.Notes__c) ? v.Name : v.Notes__c;
                item.activityDate = v.Visit_DateTime__c;
                dto.timeline.add(item);
            }
            for (Property_Feedback__c fb : bundle.feedback) {
                ActivityItemDTO item = new ActivityItemDTO();
                item.id = fb.Id;
                item.itemType = 'Feedback';
                item.title = fb.Property__r.Name + ' (Rating: ' + (fb.Rating__c == null ? 0 : fb.Rating__c.intValue()) + '/5)';
                item.status = fb.Interest_Level__c;
                item.detail = fb.Comments__c;
                item.activityDate = System.now();
                dto.timeline.add(item);
            }
            for (Task t : bundle.tasks) {
                ActivityItemDTO item = new ActivityItemDTO();
                item.id = t.Id;
                item.itemType = 'Task';
                item.title = t.Subject;
                item.status = t.Status;
                item.detail = t.Priority;
                item.activityDate = t.ActivityDate == null ? null : Datetime.newInstance(t.ActivityDate, Time.newInstance(9, 0, 0, 0));
                dto.timeline.add(item);
            }
            dto.timeline.sort();
            return dto;
        } catch (Exception e) {
            throw buildSafeException(e);
        }
    }

    /**
     * @description Retrieves Property_Visit__c records filtered optionally by status.
     */
    @AuraEnabled(cacheable=true)
    public static List<VisitRowDTO> getVisits(String statusFilter) {
        try {
            if (!Schema.sObjectType.Property_Visit__c.isAccessible()) {
                throw new QailloVisitException('Insufficient permissions to read Property Visits.');
            }
            String cleanStatus = String.isBlank(statusFilter) || statusFilter == 'All' ? null : statusFilter.trim();
            List<Property_Visit__c> visits = cleanStatus == null
                ? [
                    SELECT Id, Name, Buyer_Profile__c, Buyer_Profile__r.Buyer_Name__c,
                           Property__c, Property__r.Name, Assigned_Rep__c, Assigned_Rep__r.Name,
                           Visit_DateTime__c, Visit_Status__c, Cancellation_Reason__c, Notes__c
                    FROM Property_Visit__c
                    WITH USER_MODE
                    ORDER BY Visit_DateTime__c DESC
                    LIMIT 50
                ]
                : [
                    SELECT Id, Name, Buyer_Profile__c, Buyer_Profile__r.Buyer_Name__c,
                           Property__c, Property__r.Name, Assigned_Rep__c, Assigned_Rep__r.Name,
                           Visit_DateTime__c, Visit_Status__c, Cancellation_Reason__c, Notes__c
                    FROM Property_Visit__c
                    WHERE Visit_Status__c = :cleanStatus
                    WITH USER_MODE
                    ORDER BY Visit_DateTime__c DESC
                    LIMIT 50
                ];

            List<VisitRowDTO> rows = new List<VisitRowDTO>();
            for (Property_Visit__c v : visits) {
                VisitRowDTO r = new VisitRowDTO();
                r.id = v.Id;
                r.name = v.Name;
                r.buyerProfileId = v.Buyer_Profile__c;
                r.buyerName = v.Buyer_Profile__r.Buyer_Name__c;
                r.propertyId = v.Property__c;
                r.propertyName = v.Property__r.Name;
                r.assignedRepId = v.Assigned_Rep__c;
                r.assignedRepName = v.Assigned_Rep__r.Name;
                r.visitDateTime = v.Visit_DateTime__c;
                r.visitStatus = v.Visit_Status__c;
                r.cancellationReason = v.Cancellation_Reason__c;
                r.notes = v.Notes__c;
                rows.add(r);
            }
            return rows;
        } catch (Exception e) {
            throw buildSafeException(e);
        }
    }

    /**
     * @description Non-cacheable slot availability check delegating to PropertyVisitService.
     */
    @AuraEnabled
    public static PropertyVisitResult checkVisitSlot(Id propertyId, Datetime requestedDateTime, Id assignedRepId) {
        try {
            return PropertyVisitService.checkAvailability(propertyId, requestedDateTime, assignedRepId);
        } catch (Exception e) {
            throw buildSafeException(e);
        }
    }

    /**
     * @description Schedules a property visit after UI confirmation, delegating to PropertyVisitService.
     */
    @AuraEnabled
    public static PropertyVisitResult scheduleVisit(
        Id buyerProfileId,
        Id propertyId,
        Datetime visitDateTime,
        Id assignedRepId,
        String notes
    ) {
        try {
            PropertyVisitRequest req = new PropertyVisitRequest();
            req.buyerProfileId = buyerProfileId;
            req.propertyId = propertyId;
            req.visitDateTime = visitDateTime;
            req.assignedRepId = assignedRepId == null ? UserInfo.getUserId() : assignedRepId;
            req.notes = notes;
            return PropertyVisitService.scheduleVisit(req);
        } catch (Exception e) {
            throw buildSafeException(e);
        }
    }

    /**
     * @description Reschedules an existing visit after UI confirmation, delegating to PropertyVisitService.
     */
    @AuraEnabled
    public static PropertyVisitResult rescheduleVisit(Id visitId, Datetime newVisitDateTime, String notes) {
        try {
            PropertyVisitRequest req = new PropertyVisitRequest();
            req.visitId = visitId;
            req.visitDateTime = newVisitDateTime;
            req.notes = notes;
            return PropertyVisitService.rescheduleVisit(req);
        } catch (Exception e) {
            throw buildSafeException(e);
        }
    }

    /**
     * @description Cancels an existing visit after UI confirmation, delegating to PropertyVisitService.
     */
    @AuraEnabled
    public static PropertyVisitResult cancelVisit(Id visitId, String cancellationReason) {
        try {
            PropertyVisitRequest req = new PropertyVisitRequest();
            req.visitId = visitId;
            req.cancellationReason = cancellationReason;
            return PropertyVisitService.cancelVisit(req);
        } catch (Exception e) {
            throw buildSafeException(e);
        }
    }

    private static AuraHandledException buildSafeException(Exception e) {
        AuraHandledException ex = new AuraHandledException(e.getMessage());
        ex.setMessage(e.getMessage());
        return ex;
    }
}
