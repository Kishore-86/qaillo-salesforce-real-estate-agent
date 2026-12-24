# Qaillo — Agentforce Action Catalogue

**Source of Truth:** `force-app/main/default/aiAuthoringBundles/Qaillo/Qaillo.agent`  
**Total Wired Actions:** `18` (`17` planned Phase 7 capabilities + `get_sales_rep_briefing` added in Phase 8 for Workflow 6)

---

## 1. Buyer Intelligence (`buyer_intelligence`)

| # | Action Name (`Qaillo.agent`) | Target Implementation | Inputs | Outputs | Confirmation Required? | Test Status |
|---|---|---|---|---|---|---|
| 1 | `find_buyer_profile` | `apex://QailloFindBuyerProfileAction` | `buyerId`, `email`, `phone` | `success`, `buyerFound`, `buyerId`, `buyerProfileId`, `buyerName`, `buyerDetails`, `message` | No (Read-Only) | Passed (`QailloAgentActionsTest`) |

---

## 2. Property Intelligence (`property_intelligence`)

| # | Action Name (`Qaillo.agent`) | Target Implementation | Inputs | Outputs | Confirmation Required? | Test Status |
|---|---|---|---|---|---|---|
| 2 | `search_available_properties` | `apex://QailloSearchPropertiesAction` | `city`, `maximumBudget`, `minimumBudget`, `propertyType`, `bedrooms`, `location`, `resultLimit` | `success`, `propertiesFound`, `propertyResults`, `resultCount`, `message` | No (Read-Only) | Passed (`QailloAgentActionsTest`) |
| 3 | `match_properties` | `apex://QailloMatchPropertiesAction` | `buyerProfileId`, `preferredCity`, `preferredLocations`, `budgetMax`, `budgetMin`, `propertyType`, `bedroomsRequired`, `preferredAmenities` | `success`, `recommendations`, `recommendationCount`, `message` | No (Read-Only) | Passed (`QailloAgentActionsTest`) |
| 4 | `compare_properties` | `apex://QailloComparePropertiesAction` | `propertyIds` (`list[string]`) | `success`, `comparisonResults`, `message` | No (Read-Only) | Passed (`QailloAgentActionsTest`) |
| 5 | `get_property_details` | `apex://QailloGetPropertyDetailsAction` | `propertyId` | `success`, `propertyDetails`, `message` | No (Read-Only) | Passed (`QailloAgentActionsTest`) |

---

## 3. Lead & Interest Management (`lead_interest_management`)

| # | Action Name (`Qaillo.agent`) | Target Implementation | Inputs | Outputs | Confirmation Required? | Test Status |
|---|---|---|---|---|---|---|
| 6 | `create_buyer_profile` | `flow://Qaillo_CreateBuyerProfile` | `inBuyerName`, `inLeadId`, `inContactId`, `inEmail`, `inPhone`, `inBudgetMin`, `inBudgetMax`, `inPreferredCity`, `inPreferredLocations`, `inPropertyType`, `inBedroomsRequired`, `inPreferredAmenities`, `inPurchaseTimeline` | `outSuccess`, `outMessage`, `outRecordId`, `outErrorCode` | **Yes** | Passed (`QailloFlowAutomationTest`) |
| 7 | `update_buyer_preferences` | `flow://Qaillo_UpdateBuyerProfile` | `inBuyerProfileId`, `inBudgetMin`, `inBudgetMax`, `inPreferredCity`, `inPreferredLocations`, `inPropertyType`, `inBedroomsRequired`, `inPreferredAmenities`, `inPurchaseTimeline` | `outSuccess`, `outMessage`, `outRecordId`, `outErrorCode` | **Yes** | Passed (`QailloFlowAutomationTest`) |
| 8 | `register_property_interest` | `flow://Qaillo_RegisterPropertyInterest` | `inBuyerProfileId`, `inPropertyId`, `inMatchScore`, `inInterestStatus` | `outSuccess`, `outMessage`, `outRecordId`, `outErrorCode` | **Yes** | Passed (`QailloFlowAutomationTest`) |
| 9 | `update_property_interest` | `flow://Qaillo_UpdatePropertyInterest` | `inInterestId`, `inNewStatus` | `outSuccess`, `outMessage`, `outRecordId`, `outErrorCode` | **Yes** | Passed (`QailloAgentActionsTest`) |
| 10 | `get_buyer_activity` | `apex://QailloGetBuyerActivityAction` | `buyerProfileId` | `success`, `propertyInterests`, `propertyVisits`, `feedbackRecords`, `followUpTasks`, `message` | No (Read-Only) | Passed (`QailloAgentActionsTest`) |

---

## 4. Visit Management (`visit_management`)

| # | Action Name (`Qaillo.agent`) | Target Implementation | Inputs | Outputs | Confirmation Required? | Test Status |
|---|---|---|---|---|---|---|
| 11 | `check_visit_availability` | `apex://QailloCheckVisitAvailabilityAction` | `propertyId`, `requestedDateTime`, `assignedRepId` | `success`, `isAvailable`, `availableSlots`, `message` | No (Read-Only) | Passed (`QailloAgentActionsTest`) |
| 12 | `schedule_property_visit` | `flow://Qaillo_SchedulePropertyVisit` | `inBuyerProfileId`, `inPropertyId`, `inVisitDateTime`, `inAssignedRepId`, `inNotes` | `outSuccess`, `outMessage`, `outRecordId`, `outErrorCode` | **Yes** | Passed (`QailloFlowAutomationTest`) |
| 13 | `reschedule_property_visit` | `flow://Qaillo_ReschedulePropertyVisit` | `inVisitId`, `inNewVisitDateTime`, `inAssignedRepId`, `inNotes` | `outSuccess`, `outMessage`, `outRecordId`, `outErrorCode` | **Yes** | Passed (`QailloFlowAutomationTest`) |
| 14 | `cancel_property_visit` | `flow://Qaillo_CancelPropertyVisit` | `inVisitId`, `inCancellationReason` | `outSuccess`, `outMessage`, `outRecordId`, `outErrorCode` | **Yes** | Passed (`QailloFlowAutomationTest`) |

---

## 5. Engagement Management (`engagement_management`)

| # | Action Name (`Qaillo.agent`) | Target Implementation | Inputs | Outputs | Confirmation Required? | Test Status |
|---|---|---|---|---|---|---|
| 15 | `record_property_feedback` | `flow://Qaillo_RecordPropertyFeedback` | `inBuyerProfileId`, `inPropertyId`, `inVisitId`, `inRating`, `inComments`, `inInterestLevel`, `inNextAction` | `outSuccess`, `outMessage`, `outRecordId`, `outErrorCode` | **Yes** | Passed (`QailloFlowAutomationTest`) |
| 16 | `create_follow_up_task` | `flow://Qaillo_CreateFollowUpTask` | `inSubject`, `inDescription`, `inDueDate`, `inAssignedUserId`, `inWhoId`, `inWhatId`, `inStatus`, `inPriority` | `outSuccess`, `outMessage`, `outRecordId`, `outErrorCode` | **Yes** | Passed (`QailloFlowAutomationTest`) |
| 17 | `get_buyer_journey_summary` | `apex://QailloGetBuyerJourneySummaryAction` | `buyerProfileId` | `success`, `buyerSummary`, `propertyInterests`, `visitHistory`, `feedbackSummary`, `pendingFollowUpTasks`, `message` | No (Read-Only) | Passed (`QailloAgentActionsTest`) |
| 18 | `get_sales_rep_briefing` | `apex://QailloSalesRepBriefingAction` | `salesRepUserId` | `success`, `upcomingVisitCount`, `overdueTaskCount`, `highPriorityBuyerCount`, `briefingDetails`, `message` | No (Read-Only) | Passed (`QailloWorkflowsE2ETest`) |

---

## 6. Org Verification Status

- All `18` actions are wired in `Qaillo.agent` and backed by deployed, tested Apex/Flow implementations in `qaillo-dev`.
- Live Agentforce preview was validated in Phase 10, while full end-user runtime activation remains **Inactive** (`0Xxg5000001uw3xCAA`) pending clean-org validation.
