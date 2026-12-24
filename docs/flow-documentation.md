# Qaillo — Salesforce Flow Documentation

**Location:** `force-app/main/default/flows/`  
**Total Flows:** `9` Autolaunched Flows (no screens)

---

## 1. Standard Flow Contract & Security

Every `Qaillo_*` Flow follows a uniform contract:
- **Invocation Type:** Autolaunched Flow (`AutoLaunchedFlow`), callable from Agentforce actions, Apex (`Flow.Interview`), and LWC workflows.
- **Standard Outputs:** `outSuccess` (`Boolean`), `outMessage` (`String`), `outRecordId` (`String`), `outErrorCode` (`String`).
- **Validation & Fault Handling:** Every Flow validates required inputs before DML, includes **Fault paths** on all DML/action elements, and never exposes raw stack traces.
- **Apex Delegation:** Complex duplicate detection and visit conflict validation are delegated to Apex (`QailloInterestFlowAction`, `QailloScheduleVisitAction`, `QailloRescheduleVisitAction`, `QailloCancelVisitAction` → `PropertyVisitService`).

---

## 2. Implemented Flows (9)

| # | Flow API Name | Purpose | Key Inputs | Apex Dependencies | Test Coverage |
|---|---|---|---|---|---|
| 1 | `Qaillo_CreateBuyerProfile` | Create a new `Buyer_Profile__c` linked exclusively to `Lead` or `Contact` | `inBuyerName`, `inLeadId`, `inContactId`, `inEmail`, `inPhone`, `inBudgetMin`, `inBudgetMax`, `inPreferredCity`, `inPreferredLocations`, `inPropertyType`, `inBedroomsRequired`, `inPreferredAmenities`, `inPurchaseTimeline` | None (Flow validation + DML) | `QailloFlowAutomationTest` |
| 2 | `Qaillo_UpdateBuyerProfile` | Update supplied preference fields on an existing `Buyer_Profile__c` without clearing omitted fields | `inBuyerProfileId`, `inBudgetMin`, `inBudgetMax`, `inPreferredCity`, `inPreferredLocations`, `inPropertyType`, `inBedroomsRequired`, `inPreferredAmenities`, `inPurchaseTimeline` | None (Flow validation + DML) | `QailloFlowAutomationTest` |
| 3 | `Qaillo_RegisterPropertyInterest` | Register or upsert `Property_Interest__c` while rejecting unavailable properties and preventing duplicate buyer-property records | `inBuyerProfileId`, `inPropertyId`, `inMatchScore`, `inInterestStatus` | `QailloInterestFlowAction` | `QailloFlowAutomationTest` |
| 4 | `Qaillo_UpdatePropertyInterest` | Update `Interest_Status__c` and `Last_Interaction_Date__c` on an existing `Property_Interest__c` | `inInterestId`, `inNewStatus` | None (Flow validation + DML) | `QailloAgentActionsTest` |
| 5 | `Qaillo_SchedulePropertyVisit` | Validate property availability and slot conflicts, then create `Property_Visit__c` | `inBuyerProfileId`, `inPropertyId`, `inVisitDateTime`, `inAssignedRepId`, `inNotes` | `QailloScheduleVisitAction` → `PropertyVisitService` | `QailloFlowAutomationTest` |
| 6 | `Qaillo_ReschedulePropertyVisit` | Validate visit eligibility and new slot conflicts, then reschedule `Property_Visit__c` | `inVisitId`, `inNewVisitDateTime`, `inAssignedRepId`, `inNotes` | `QailloRescheduleVisitAction` → `PropertyVisitService` | `QailloFlowAutomationTest` |
| 7 | `Qaillo_CancelPropertyVisit` | Validate visit status and cancellation reason, then mark `Property_Visit__c` as `Cancelled` (preserving record) | `inVisitId`, `inCancellationReason` | `QailloCancelVisitAction` → `PropertyVisitService` | `QailloFlowAutomationTest` |
| 8 | `Qaillo_RecordPropertyFeedback` | Validate buyer, property, visit alignment, rating (`1-5`), and create `Property_Feedback__c` | `inBuyerProfileId`, `inPropertyId`, `inVisitId`, `inRating`, `inComments`, `inInterestLevel`, `inNextAction` | None (Flow validation + DML) | `QailloFlowAutomationTest` |
| 9 | `Qaillo_CreateFollowUpTask` | Validate required fields and create a standard `Task` linked via `WhoId` / `WhatId` | `inSubject`, `inDescription`, `inDueDate`, `inAssignedUserId`, `inWhoId`, `inWhatId`, `inStatus`, `inPriority` | None (Flow validation + DML) | `QailloFlowAutomationTest` |

---

## 3. Security Considerations

- Flow execution respects user permissions and object/field-level access when invoked by authorized Sales Users (`Qaillo_Sales_Representative`) or the Agent User (`Qaillo_Agent_User`).
- Confirmation is enforced before invocation in Agentforce and LWC; Flows validate all record references and reject invalid states (e.g., unavailable properties, past visit dates, mismatched visit/buyer/property on feedback).
