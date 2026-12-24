# Qaillo — Apex Class Documentation

**Location:** `force-app/main/default/classes/`  
**Total Classes:** `44` (API `v68.0`, `with sharing` on services, controllers, and action wrappers)

---

## 1. Business Services (`6` Classes)

| Class Name | Responsibility | Security & Bulkification | Test Class |
|---|---|---|---|
| `PropertySearchService` | Dynamic SOQL search on `Property__c` with strict maximum budget, availability filtering, and deterministic ordering | `with sharing`, `WITH USER_MODE`, bind variables, `Security.stripInaccessible()` | `PropertySearchAndScoringTest` |
| `PropertyScoringService` | Weighted scoring (`30/25/20/15/10`) driven by `Qaillo_Scoring_Weight__mdt` with weight sum (`100%`) validation | `with sharing`, metadata-driven, no SOQL/DML in loops | `PropertySearchAndScoringTest` |
| `PropertyMatchingService` | Orchestrates buyer requirement matching via `PropertySearchService` + `PropertyScoringService` and returns ranked `PropertyMatchResult` | `with sharing`, strict budget & availability enforcement | `PropertySearchAndScoringTest` |
| `PropertyComparisonService` | Side-by-side comparison of `2+` `Property__c` records returning `PropertyComparisonResult` | `with sharing`, `WITH USER_MODE`, `Security.stripInaccessible()` | `PropertyComparisonAndBuyerTest` |
| `BuyerProfileService` | Lookup and validation of `Buyer_Profile__c`, `Lead`, and `Contact` references and budget rules | `with sharing`, `WITH USER_MODE`, `Security.stripInaccessible()` | `PropertyComparisonAndBuyerTest` |
| `PropertyVisitService` | Visit availability checks, conflict detection, scheduling, rescheduling, and cancellation on `Property_Visit__c` | `with sharing`, `WITH USER_MODE`, bulk-safe DML | `PropertyVisitServiceTest` |

---

## 2. LWC & Setup Controllers (`3` Classes)

| Class Name | Responsibility | Security | Test Class |
|---|---|---|---|
| `QailloWorkspaceController` | Unified `@AuraEnabled` controller for `qailloDashboard`, `propertyInventory`, `buyerOverview`, `propertyVisitManager`, `buyerActivityTimeline` | `with sharing`, `WITH USER_MODE`, `Security.stripInaccessible()`, `cacheable=true` only on read-only methods | `QailloWorkspaceControllerTest` |
| `PropertyRecommendationController` | `@AuraEnabled` controller for `propertyRecommendations` and `propertyComparison` | `with sharing`, `WITH USER_MODE`, `Security.stripInaccessible()` | `PropertyComparisonAndBuyerTest` |
| `QailloSetupVerifier` | Phase 2 environment verification utility | `with sharing` | `QailloSetupVerifierTest` |

---

## 3. Agentforce Invocable Action Wrappers & Flow Adapters (`13` Classes)

- **Read-Only Agentforce Actions (`9`):**
  - `QailloFindBuyerProfileAction` (`BuyerProfileService`)
  - `QailloSearchPropertiesAction` (`PropertySearchService`)
  - `QailloMatchPropertiesAction` (`PropertyMatchingService`)
  - `QailloComparePropertiesAction` (`PropertyComparisonService`)
  - `QailloGetPropertyDetailsAction` (`PropertySearchService`)
  - `QailloGetBuyerActivityAction` (`Buyer_Profile__c` activity queries with `WITH USER_MODE`)
  - `QailloCheckVisitAvailabilityAction` (`PropertyVisitService`)
  - `QailloGetBuyerJourneySummaryAction` (`BuyerProfileService` + activity queries)
  - `QailloSalesRepBriefingAction` (authenticated user's upcoming visits, overdue tasks, high-priority buyers)
- **Flow Invocable Adapters (`4`):**
  - `QailloInterestFlowAction` (used by `Qaillo_RegisterPropertyInterest`)
  - `QailloScheduleVisitAction` (used by `Qaillo_SchedulePropertyVisit`)
  - `QailloRescheduleVisitAction` (used by `Qaillo_ReschedulePropertyVisit`)
  - `QailloCancelVisitAction` (used by `Qaillo_CancelPropertyVisit`)

---

## 4. DTOs (`9` Classes) & Exceptions (`3` Classes)

- **DTOs:** `BuyerRequirementsDTO`, `PropertySearchRequest`, `PropertySearchResult`, `PropertySummary`, `PropertyScoreBreakdown`, `PropertyMatchResult`, `PropertyComparisonResult`, `PropertyVisitRequest`, `PropertyVisitResult`.
- **Exceptions:** `QailloValidationException`, `QailloPropertyException`, `QailloVisitException`.

---

## 5. Test Classes & Factory (`10` Classes)

- **Test Data Factory:** `QailloTestDataFactory`
- **Test Suites (`9` classes, `27` test methods total):**
  1. `QailloSetupVerifierTest` (`1` method)
  2. `PropertySearchAndScoringTest` (`5` methods)
  3. `PropertyComparisonAndBuyerTest` (`4` methods)
  4. `PropertyVisitServiceTest` (`2` methods)
  5. `QailloFlowAutomationTest` (`3` methods)
  6. `QailloAgentActionsTest` (`4` methods)
  7. `QailloWorkflowsE2ETest` (`3` methods)
  8. `QailloWorkspaceControllerTest` (`2` methods)
  9. `QailloSecurityAndReliabilityTest` (`3` methods)
