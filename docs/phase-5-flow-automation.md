# Qaillo — Phase 5: Salesforce Flow Automation

**Release:** `v1.0.0`  
**Phase:** Phase 5 — Autolaunched Flows & Transactional Apex Adapters  
**Target Org:** `qaillo-dev` (`00Dg5000001DayGEAS`)  

---

## 1. Flow Architecture Overview

All **8** record-changing business operations are implemented as **Autolaunched Flows** (`AutoLaunchedFlow`, `Active`, API `v68.0`) under `force-app/main/default/flows/`.

### Standard Output Contract (All 8 Flows)
| Variable | Type | Purpose |
|---|---|---|
| `outSuccess` | Boolean | `true` only after Salesforce confirms the DML/Apex operation succeeded; `false` otherwise |
| `outMessage` | String | User-safe confirmation or error explanation (no stack traces) |
| `outRecordId` | String | Created or updated Salesforce record ID on success |
| `outErrorCode` | String | Structured error code on failure (e.g., `VALIDATION_ERROR`, `PROPERTY_UNAVAILABLE`, `VISIT_MISMATCH`) |

---

## 2. Flow Catalogue & Input Contracts

### A. `Qaillo_CreateBuyerProfile`
- **Purpose**: Create a `Buyer_Profile__c` record.
- **Inputs**: `inBuyerName`, `inLeadId`, `inContactId`, `inEmail`, `inPhone`, `inBudgetMin`, `inBudgetMax`, `inPreferredCity`, `inPreferredLocations`, `inPropertyType`, `inBedroomsRequired`, `inPreferredAmenities`, `inPurchaseTimeline`, `inBuyerStatus`.
- **Rules**: Requires `inBuyerName`, **exactly one** of `inLeadId` or `inContactId`, and valid budget/bedroom values; defaults `Purchase_Timeline__c` to `1-3 Months` and `Buyer_Status__c` to `Active`.

### B. `Qaillo_UpdateBuyerProfile`
- **Purpose**: Update existing `Buyer_Profile__c` preferences without clearing unsupplied fields.
- **Inputs**: `inBuyerProfileId`, `inBudgetMin`, `inBudgetMax`, `inPreferredCity`, `inPreferredLocations`, `inPropertyType`, `inBedroomsRequired`, `inPreferredAmenities`, `inPurchaseTimeline`, `inBuyerStatus`.
- **Rules**: Queries existing record, merges supplied values via Flow formulas (and a Decision/Assignment for Multi-Select Picklist `Preferred_Amenities__c`), validates merged budgets, and updates only when valid.

### C. `Qaillo_RegisterPropertyInterest`
- **Purpose**: Register or update buyer interest (`Property_Interest__c`) without duplicates.
- **Inputs**: `inBuyerProfileId`, `inPropertyId`, `inMatchScore`, `inInterestStatus`, `inLastInteractionDate`.
- **Apex Dependency**: [QailloInterestFlowAction.cls](file:///c:/Users/smran/qaillo/force-app/main/default/classes/QailloInterestFlowAction.cls) (reuses `BuyerProfileService` & `PropertySearchService`).
- **Rules**: Rejects unavailable properties for new active interest, validates `0 <= matchScore <= 100`, and updates existing `(Buyer_Profile__c, Property__c)` interest instead of creating duplicates.

### D. `Qaillo_SchedulePropertyVisit`
- **Purpose**: Schedule a new `Property_Visit__c`.
- **Inputs**: `inBuyerProfileId`, `inPropertyId`, `inVisitDateTime`, `inAssignedRepId`, `inNotes`.
- **Apex Dependency**: [QailloScheduleVisitAction.cls](file:///c:/Users/smran/qaillo/force-app/main/default/classes/QailloScheduleVisitAction.cls) → `PropertyVisitService.scheduleVisit`.

### E. `Qaillo_ReschedulePropertyVisit`
- **Purpose**: Reschedule an existing `Scheduled` or `Rescheduled` visit.
- **Inputs**: `inVisitId`, `inNewVisitDateTime`, `inAssignedRepId`, `inNotes`.
- **Apex Dependency**: [QailloRescheduleVisitAction.cls](file:///c:/Users/smran/qaillo/force-app/main/default/classes/QailloRescheduleVisitAction.cls) → `PropertyVisitService.rescheduleVisit`.

### F. `Qaillo_CancelPropertyVisit`
- **Purpose**: Cancel an existing active visit while preserving the historical record.
- **Inputs**: `inVisitId`, `inCancellationReason`.
- **Apex Dependency**: [QailloCancelVisitAction.cls](file:///c:/Users/smran/qaillo/force-app/main/default/classes/QailloCancelVisitAction.cls) → `PropertyVisitService.cancelVisit`.

### G. `Qaillo_RecordPropertyFeedback`
- **Purpose**: Capture post-visit `Property_Feedback__c`.
- **Inputs**: `inBuyerProfileId`, `inPropertyId`, `inVisitId`, `inRating`, `inComments`, `inInterestLevel`, `inNextAction`.
- **Rules**: Validates `1 <= inRating <= 5` and queries `Property_Visit__c` to verify `Buyer_Profile__c == inBuyerProfileId` and `Property__c == inPropertyId` before inserting feedback.

### H. `Qaillo_CreateFollowUpTask`
- **Purpose**: Create a standard Salesforce follow-up `Task`.
- **Inputs**: `inSubject`, `inDescription`, `inDueDate`, `inAssignedUserId`, `inWhoId`, `inWhatId`, `inStatus`, `inPriority`.
- **Rules**: Verifies `inAssignedUserId` is an active `User`, defaults `Status = 'Not Started'` and `Priority = 'Normal'`, and creates `Task`. *(Note: Per Salesforce platform rules, `WhatId` must be omitted when `WhoId` is a `Lead`.)*

---

## 3. Execution Context, Fault Handling & Transaction Boundaries

- **Execution Context**: All 8 Flows run in default **User Context** (no elevated system-context bypass), and all supporting `@InvocableMethod` Apex classes are declared `with sharing` with `WITH USER_MODE` and `Security.stripInaccessible`.
- **Fault Handling**: Every `recordLookups`, `recordCreates`, `recordUpdates`, and `actionCalls` element has an explicit `<faultConnector>` routing to a fault assignment that sets `outSuccess = false`, `outErrorCode`, and a sanitized `outMessage`.
- **Transaction Boundaries**: Each Flow executes a single atomic DML operation or delegates to a single `CurrentTransaction` Apex action (`QailloInterestFlowAction`, `PropertyVisitService`), preventing partial updates.

---

## 4. Deployment & Verification Results

- **Deployments**:
  - Flows & Invocable Actions (`Deploy ID: 0Afg500000HyiIvCAJ`): `12/12` components deployed and active.
  - Flow Test Suite (`Deploy ID: 0Afg500000HyiXRCAZ`): [QailloFlowAutomationTest.cls](file:///c:/Users/smran/qaillo/force-app/main/default/classes/QailloFlowAutomationTest.cls) deployed.
- **Test Execution** (`sf apex run test`, Run ID `707g500001FA4C1`, `7785 ms`):
  - **15 / 15 Passed (100% Pass Rate, 0 Failures)** across `QailloFlowAutomationTest` (all 8 Flows positive & negative), `PropertySearchAndScoringTest`, `PropertyComparisonAndBuyerTest`, `PropertyVisitServiceTest`, and `QailloSetupVerifierTest`.

---

## 5. Known Limitations

- Salesforce does not allow `Task.WhatId` to be populated when `Task.WhoId` is a `Lead`; callers/Agentforce (Phase 6/7) should pass `inWhoId` for `Lead` buyers and reserve `inWhatId` for `Contact` buyers or non-Lead tasks.
- Confirmation-gate parameters for conversational AI (`isConfirmed`) will be wired at the Agentforce action / orchestration layer in Phases 6–7.
