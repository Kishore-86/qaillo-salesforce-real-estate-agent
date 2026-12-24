# Qaillo Features & Subagent Workflows (`v1.1.2`)

Qaillo exposes **25 Agentforce actions** across **5 specialized subagents** in `force-app/main/default/aiAuthoringBundles/Qaillo/Qaillo.agent`.

---

## 1. Buyer Intelligence (`buyer_intelligence`)
- **Find Buyer Profile (`find_buyer_profile`):** Exact and candidate lookup by Buyer Name, Email, Phone, or Lead/Contact/Buyer ID; supports `listActiveBuyers=true`.
- **Update Buyer Status (`update_buyer_status` → `Qaillo_UpdateBuyerStatus`):** Transitions `Buyer_Profile__c.Buyer_Status__c` between `Active` and `Inactive` (`isConfirmed` gated) without altering preferences, interests, or visit history.

## 2. Property Intelligence (`property_intelligence`)
- **Search Properties (`search_properties`):** Filters `Available` `Property__c` inventory by city, location, property type, bedrooms, and maximum budget.
- **Match Properties (`match_properties`):** Ranks properties using `PropertyMatchingService` and `PropertyScoringService` (`30/25/20/15/10` weights), grouping results into **Exact Matches** and **Alternative Options (with Trade-offs)**.
- **Compare Properties (`compare_properties`) & Property Details (`get_property_details`):** Side-by-side comparison including `Price_Per_SqFt` and amenity differences.

## 3. Lead & Interest Management (`lead_interest_management`)
- **Search Lead (`search_lead`):** Read-only `Lead` lookup by `leadId`, `name`, `email`, or `phone`.
- **Create Lead (`create_lead` → `Qaillo_CreateLead`):** Duplicate-checked `Lead` creation returning `outRecordId` for downstream `Buyer_Profile__c` linking (`isConfirmed` gated).
- **Create / Update Buyer Profile (`create_buyer_profile`, `update_buyer_preferences`):** Enforces Lead-or-Contact exclusivity and confirmation.
- **Register / Update Property Interest (`register_property_interest`, `update_property_interest`):** Persists buyer interest records and status transitions.
- **Get Buyer Activity (`get_buyer_activity`):** Retrieves buyer interests, visits, feedback, and tasks for a `buyerProfileId`, or retrieves all active stored `Property_Interest__c` records across active buyers when `buyerProfileId` is omitted.

## 4. Visit Management (`visit_management`)
- **Get Property Visits (`get_property_visits`):** Retrieves upcoming (`Scheduled`/`Rescheduled`) or `Completed` visits formatted in `Asia/Kolkata` (`visitDateTimeIST`), including associated `Property_Feedback__c` (`rating`, `interestLevel`, `comments`, `nextAction`).
- **Check Availability (`check_visit_availability`):** Prevents conflicting slot bookings.
- **Schedule / Reschedule / Cancel / Complete Visit (`schedule_property_visit`, `reschedule_property_visit`, `cancel_property_visit`, `complete_property_visit`):** Full visit lifecycle with conflict validation and `isConfirmed` confirmation on completion.

## 5. Engagement Management (`engagement_management`)
- **Record Feedback (`record_property_feedback`):** Captures rating, interest level, comments, and next action.
- **Get / Update / Create Tasks (`get_tasks`, `update_task`, `create_follow_up_task`):** Scopes all Task reads and writes strictly to Qaillo-related `WhoId`/`WhatId` records, rejecting unrelated organization Tasks (`UNRELATED_TASK`).
- **Daily Sales Briefing (`get_sales_rep_briefing`) & Buyer Journey Summary (`get_buyer_journey_summary`):** Produces `Asia/Kolkata`-aligned briefings with active interests, upcoming visits (`visitDateTimeIST`), and `Overdue` / `Due Today` / `Future` / `Undated` Task buckets.
