# Apex Test Report

- **Test Date:** 2026-12-22
- **Org Alias & Environment:** `qaillo-dev` (`kishore341@agentforce.com`, Org ID `00Dg5000001DayGEAS`, Developer Edition)
- **Test Category:** Apex Unit, Bulk, Boundary, Negative, Security (`System.runAs`), Flow & Action Integration
- **Test Run ID:** `707g500001FBOXO`
- **Summary:** `27/27` Passed (`100%` pass rate, `0` failed, `0` skipped, `16,775 ms`)

| Test Class | Test Method | Expected | Actual | Status | Runtime (ms) |
|---|---|---|---|---|---|
| `QailloAgentActionsTest` | `testCheckVisitAvailabilityAndActivityAndSummaryAndUpdateInterest` | Visit check, activity, summary & interest update succeed | Passed | **Passed** | 762 |
| `QailloAgentActionsTest` | `testFindBuyerProfileAction` | Finds buyer by ID/email/phone without creating records | Passed | **Passed** | 100 |
| `QailloAgentActionsTest` | `testPropertyActionsSearchMatchCompareDetails` | Search, match, compare, and details return expected DTOs | Passed | **Passed** | 191 |
| `QailloAgentActionsTest` | `testWrapperNegativeBoundaries` | Invalid IDs/inputs rejected cleanly | Passed | **Passed** | 937 |
| `QailloWorkspaceControllerTest` | `testDashboardBuyerOverviewAndVisitLifecycle` | Dashboard, buyer overview & visit actions succeed | Passed | **Passed** | 1234 |
| `QailloWorkspaceControllerTest` | `testSalesRepAndRestrictedUserSecurity` | Restricted user blocked via `System.runAs` | Passed | **Passed** | 1867 |
| `QailloFlowAutomationTest` | `testCreateAndUpdateBuyerProfileFlows` | Create & update buyer profile Flows succeed | Passed | **Passed** | 1491 |
| `QailloFlowAutomationTest` | `testRegisterPropertyInterestFlow` | Interest Flow upserts & prevents duplicates | Passed | **Passed** | 607 |
| `QailloFlowAutomationTest` | `testVisitFlowsAndFeedbackAndTaskFlows` | Visit, feedback & task Flows succeed | Passed | **Passed** | 1616 |
| `PropertyVisitServiceTest` | `testUnavailablePropertyAndPastDateRejected` | Unavailable property & past visit rejected | Passed | **Passed** | 334 |
| `PropertyVisitServiceTest` | `testVisitLifecycleCheckScheduleRescheduleCancel` | Full visit lifecycle succeeds | Passed | **Passed** | 290 |
| `PropertySearchAndScoringTest` | `testInvalidScoringWeightConfiguration` | Invalid weight configuration rejected | Passed | **Passed** | 62 |
| `PropertySearchAndScoringTest` | `testMatchingAndScoringCanonicalScenario` | Weighted scoring & ranking match spec | Passed | **Passed** | 363 |
| `PropertySearchAndScoringTest` | `testSearchFiltersAndStrictExclusions` | Strict max budget & availability enforced | Passed | **Passed** | 48 |
| `PropertySearchAndScoringTest` | `testSearchNoResultsAndInvalidFilters` | Empty & invalid filters handled cleanly | Passed | **Passed** | 10 |
| `PropertySearchAndScoringTest` | `testTieBreakingAndBulk200Properties` | Deterministic tie-breaking & 200+ bulk pass | Passed | **Passed** | 1432 |
| `QailloWorkflowsE2ETest` | `testBriefingNegativeInvalidId` | Invalid user ID rejected in briefing | Passed | **Passed** | 20 |
| `QailloWorkflowsE2ETest` | `testBriefingRestrictedAccessRunAs` | Restricted user cannot view others' data | Passed | **Passed** | 1204 |
| `QailloWorkflowsE2ETest` | `testWorkflow1To5EndToEndAndBriefing` | Workflows 1–6 pass end-to-end | Passed | **Passed** | 699 |
| `PropertyComparisonAndBuyerTest` | `testBuyerProfileLookupAndValidation` | Lookup & budget/Lead/Contact rules pass | Passed | **Passed** | 237 |
| `PropertyComparisonAndBuyerTest` | `testControllerErrorHandling` | Safe AuraHandledException on bad inputs | Passed | **Passed** | 24 |
| `PropertyComparisonAndBuyerTest` | `testControllerRecommendationsAndSecurityRunAs` | Recommendations & `System.runAs` security pass | Passed | **Passed** | 1248 |
| `PropertyComparisonAndBuyerTest` | `testPropertyComparisonPositiveAndValidation` | 2+ property comparison & validation pass | Passed | **Passed** | 70 |
| `QailloSecurityAndReliabilityTest` | `testAgentUserPermissionSetIsolation` | `Qaillo_Agent_User` isolation enforced | Passed | **Passed** | 1157 |
| `QailloSecurityAndReliabilityTest` | `testBoundaryValuesBudgetBedroomsRatingScore` | Boundary values (0/100, 1–5, budget) pass | Passed | **Passed** | 287 |
| `QailloSecurityAndReliabilityTest` | `testMultiRequestInvocableAndPartialFailureIsolation` | Bulk invocable & partial failures isolated | Passed | **Passed** | 449 |
| `QailloSetupVerifierTest` | `testGetVerificationStatus` | Setup verifier returns status | Passed | **Passed** | 36 |
