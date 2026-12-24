/**
 * @description Agentforce invocable action for Workflow 6 (Sales Representative Daily Briefing).
 *              Retrieves upcoming Property_Visit__c records (next 7 days), overdue/due-today Tasks,
 *              and high-priority buyers (Immediate timeline or Offer Stage / High-score interest)
 *              in user mode without modifying any records.
 */
public with sharing class QailloSalesRepBriefingAction {
    private static final String BRIEFING_TIMEZONE = 'Asia/Kolkata';

    public class Request {
        @InvocableVariable(required=false label='Sales Rep User ID' description='Optional Salesforce User ID; defaults to current user.')
        public String salesRepUserId;
    }

    public class Response {
        @InvocableVariable(label='Success' description='True if briefing was retrieved.')
        public Boolean success;

        @InvocableVariable(label='Upcoming Visit Count' description='Count of upcoming visits in the next 7 days.')
        public Decimal upcomingVisitCount;

        @InvocableVariable(label='Overdue Task Count' description='Count of overdue or due-today open Tasks.')
        public Decimal overdueTaskCount;

        @InvocableVariable(label='High Priority Buyer Count' description='Count of high-priority buyers.')
        public Decimal highPriorityBuyerCount;

        @InvocableVariable(label='Briefing Details' description='JSON-serialized briefing payload.')
        public String briefingDetails;

        @InvocableVariable(label='Message' description='Human-readable briefing summary.')
        public String message;
    }

    @InvocableMethod(
        label='Get Sales Rep Daily Briefing'
        description='Retrieves assigned upcoming visits, overdue follow-up tasks, and high-priority buyers for a sales representative.'
    )
    public static List<Response> getDailyBriefing(List<Request> requests) {
        List<Response> responses = new List<Response>();
        if (requests == null) {
            return responses;
        }
        for (Request req : requests) {
            responses.add(buildBriefing(req));
        }
        return responses;
    }

    private static Response buildBriefing(Request req) {
        Response res = new Response();
        res.success = false;
        res.upcomingVisitCount = 0;
        res.overdueTaskCount = 0;
        res.highPriorityBuyerCount = 0;

        try {
            Boolean filterByRep = (req != null && !String.isBlank(req.salesRepUserId));
            Id repId = filterByRep ? Id.valueOf(req.salesRepUserId.trim()) : null;

            Datetime nowDt = System.now();
            Datetime nextWeekDt = nowDt.addDays(7);
            Date todayDt = Date.valueOf(nowDt.format('yyyy-MM-dd', BRIEFING_TIMEZONE));

            List<Property_Visit__c> upcomingVisits = new List<Property_Visit__c>();
            if (Schema.sObjectType.Property_Visit__c.isAccessible()) {
                if (filterByRep) {
                    upcomingVisits = [
                        SELECT Id, Name, Buyer_Profile__c, Buyer_Profile__r.Buyer_Name__c,
                               Property__c, Property__r.Name, Visit_DateTime__c, Visit_Status__c, Notes__c
                        FROM Property_Visit__c
                        WHERE Visit_Status__c IN ('Scheduled', 'Rescheduled')
                          AND Visit_DateTime__c >= :nowDt
                          AND Visit_DateTime__c <= :nextWeekDt
                          AND (Assigned_Rep__c = :repId OR OwnerId = :repId)
                        WITH USER_MODE
                        ORDER BY Visit_DateTime__c ASC
                        LIMIT 25
                    ];
                } else {
                    upcomingVisits = [
                        SELECT Id, Name, Buyer_Profile__c, Buyer_Profile__r.Buyer_Name__c,
                               Property__c, Property__r.Name, Visit_DateTime__c, Visit_Status__c, Notes__c
                        FROM Property_Visit__c
                        WHERE Visit_Status__c IN ('Scheduled', 'Rescheduled')
                          AND Visit_DateTime__c >= :nowDt
                        WITH USER_MODE
                        ORDER BY Visit_DateTime__c ASC
                        LIMIT 25
                    ];
                }
            }

            List<Property_Interest__c> activeInterests = new List<Property_Interest__c>();
            if (Schema.sObjectType.Property_Interest__c.isAccessible()) {
                if (filterByRep) {
                    activeInterests = [
                        SELECT Id, Buyer_Profile__c, Buyer_Profile__r.Buyer_Name__c,
                               Buyer_Profile__r.Purchase_Timeline__c, Property__c, Property__r.Name,
                               Match_Score__c, Interest_Status__c, Last_Interaction_Date__c
                        FROM Property_Interest__c
                        WHERE OwnerId = :repId
                          AND (Interest_Status__c = 'Offer Stage'
                               OR Match_Score__c >= 85
                               OR Buyer_Profile__r.Purchase_Timeline__c = 'Immediate')
                          AND Interest_Status__c != 'Withdrawn'
                        WITH USER_MODE
                        ORDER BY Match_Score__c DESC NULLS LAST
                        LIMIT 25
                    ];
                } else {
                    activeInterests = [
                        SELECT Id, Buyer_Profile__c, Buyer_Profile__r.Buyer_Name__c,
                               Buyer_Profile__r.Purchase_Timeline__c, Property__c, Property__r.Name,
                               Match_Score__c, Interest_Status__c, Last_Interaction_Date__c
                        FROM Property_Interest__c
                        WHERE Interest_Status__c != 'Withdrawn'
                        WITH USER_MODE
                        ORDER BY Match_Score__c DESC NULLS LAST
                        LIMIT 25
                    ];
                }
            }

            List<Task> openTasks = new List<Task>();
            if (Schema.sObjectType.Task.isAccessible()) {
                if (filterByRep) {
                    openTasks = [
                        SELECT Id, Subject, ActivityDate, Priority, Status, WhoId, WhatId, Description
                        FROM Task
                        WHERE OwnerId = :repId
                          AND IsClosed = false
                          AND ActivityDate <= :todayDt
                        WITH USER_MODE
                        ORDER BY ActivityDate ASC NULLS LAST
                        LIMIT 25
                    ];
                } else {
                    Set<Id> qailloWhoIds = new Set<Id>();
                    Set<Id> qailloWhatIds = new Set<Id>();
                    if (Schema.sObjectType.Buyer_Profile__c.isAccessible()) {
                        for (Buyer_Profile__c bp : [
                            SELECT Id, Lead__c, Contact__c
                            FROM Buyer_Profile__c
                            WITH USER_MODE
                            LIMIT 200
                        ]) {
                            qailloWhatIds.add(bp.Id);
                            if (bp.Lead__c != null) qailloWhoIds.add(bp.Lead__c);
                            if (bp.Contact__c != null) qailloWhoIds.add(bp.Contact__c);
                        }
                    }
                    for (Property_Visit__c pv : upcomingVisits) {
                        qailloWhatIds.add(pv.Id);
                        if (pv.Property__c != null) qailloWhatIds.add(pv.Property__c);
                    }
                    for (Property_Interest__c pi : activeInterests) {
                        if (pi.Property__c != null) qailloWhatIds.add(pi.Property__c);
                    }
                    if (!qailloWhoIds.isEmpty() || !qailloWhatIds.isEmpty()) {
                        openTasks = [
                            SELECT Id, Subject, ActivityDate, Priority, Status, WhoId, WhatId, Description
                            FROM Task
                            WHERE IsClosed = false
                              AND (WhoId IN :qailloWhoIds OR WhatId IN :qailloWhatIds)
                            WITH USER_MODE
                            ORDER BY ActivityDate ASC NULLS LAST
                            LIMIT 50
                        ];
                    }
                }
            }

            List<Task> overdueTasks = new List<Task>();
            List<Task> dueTodayTasks = new List<Task>();
            List<Task> futureTasks = new List<Task>();
            List<Task> undatedTasks = new List<Task>();
            List<Task> dueTasks = new List<Task>();
            for (Task t : openTasks) {
                if (t.ActivityDate == null) {
                    undatedTasks.add(t);
                } else if (t.ActivityDate < todayDt) {
                    overdueTasks.add(t);
                    dueTasks.add(t);
                } else if (t.ActivityDate == todayDt) {
                    dueTodayTasks.add(t);
                    dueTasks.add(t);
                } else {
                    futureTasks.add(t);
                }
            }

            Set<Id> highPriorityBuyerIds = new Set<Id>();
            for (Property_Interest__c pi : activeInterests) {
                if (pi.Buyer_Profile__c != null &&
                    (pi.Interest_Status__c == 'Offer Stage' ||
                     (pi.Match_Score__c != null && pi.Match_Score__c >= 85) ||
                     (pi.Buyer_Profile__r != null && pi.Buyer_Profile__r.Purchase_Timeline__c == 'Immediate'))) {
                    highPriorityBuyerIds.add(pi.Buyer_Profile__c);
                }
            }

            List<Map<String, Object>> formattedVisits = new List<Map<String, Object>>();
            for (Property_Visit__c pv : upcomingVisits) {
                formattedVisits.add(new Map<String, Object>{
                    'Id' => pv.Id,
                    'Name' => pv.Name,
                    'Buyer_Profile__c' => pv.Buyer_Profile__c,
                    'buyerName' => pv.Buyer_Profile__r != null ? pv.Buyer_Profile__r.Buyer_Name__c : null,
                    'Property__c' => pv.Property__c,
                    'propertyName' => pv.Property__r != null ? pv.Property__r.Name : null,
                    'Visit_DateTime__c' => pv.Visit_DateTime__c,
                    'visitDateTimeIST' => pv.Visit_DateTime__c != null
                        ? pv.Visit_DateTime__c.format('yyyy-MM-dd hh:mm a z', BRIEFING_TIMEZONE)
                        : null,
                    'displayTimezone' => BRIEFING_TIMEZONE,
                    'Visit_Status__c' => pv.Visit_Status__c,
                    'Notes__c' => pv.Notes__c
                });
            }

            Map<String, Object> payload = new Map<String, Object>{
                'referenceDate' => String.valueOf(todayDt),
                'referenceTimezone' => BRIEFING_TIMEZONE,
                'upcomingVisits' => formattedVisits,
                'dueTasks' => dueTasks,
                'overdueTasks' => overdueTasks,
                'dueTodayTasks' => dueTodayTasks,
                'futureTasks' => futureTasks,
                'undatedTasks' => undatedTasks,
                'activeInterests' => activeInterests,
                'highPriorityInterests' => activeInterests
            };

            res.success = true;
            res.upcomingVisitCount = upcomingVisits.size();
            res.overdueTaskCount = dueTasks.size();
            res.highPriorityBuyerCount = highPriorityBuyerIds.size();
            res.briefingDetails = JSON.serialize(payload);
            res.message = 'Daily briefing (' + String.valueOf(todayDt) + ' ' + BRIEFING_TIMEZONE + '): ' +
                upcomingVisits.size() + ' upcoming visits, ' +
                overdueTasks.size() + ' overdue tasks, ' +
                dueTodayTasks.size() + ' due-today tasks, ' +
                futureTasks.size() + ' future tasks, ' +
                undatedTasks.size() + ' undated tasks, ' +
                activeInterests.size() + ' active interests (' +
                highPriorityBuyerIds.size() + ' high-priority buyers).';
        } catch (StringException e) {
            res.message = 'Invalid Sales Rep User ID format.';
        } catch (Exception e) {
            res.message = 'Unable to generate sales representative daily briefing.';
        }
        return res;
    }
}