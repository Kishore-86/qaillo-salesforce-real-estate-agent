# Flow Test Report

- **Test Date:** 2026-12-22
- **Org Alias & Environment:** `qaillo-dev` (`00Dg5000001DayGEAS`)
- **Test Category:** Salesforce Autolaunched Flow Automation (via Apex `Flow.Interview` integration tests)
- **Evidence:** Apex Test Run ID `707g500001FBOXO` (`QailloFlowAutomationTest`, `QailloAgentActionsTest`, `QailloSecurityAndReliabilityTest`)

| Flow API Name | Test Coverage | Expected Result | Actual Result | Status |
|---|---|---|---|---|
| `Qaillo_CreateBuyerProfile` | `QailloFlowAutomationTest.testCreateAndUpdateBuyerProfileFlows` | Creates `Buyer_Profile__c`, enforces Lead/Contact exclusivity | `outSuccess=true`, valid `outRecordId` | **Passed** |
| `Qaillo_UpdateBuyerProfile` | `QailloFlowAutomationTest.testCreateAndUpdateBuyerProfileFlows` | Updates supplied fields, preserves omitted fields | `outSuccess=true`, fields preserved | **Passed** |
| `Qaillo_RegisterPropertyInterest` | `QailloFlowAutomationTest.testRegisterPropertyInterestFlow` | Upserts interest, rejects unavailable properties | `outSuccess=true` / duplicate prevented | **Passed** |
| `Qaillo_UpdatePropertyInterest` | `QailloAgentActionsTest.testCheckVisitAvailabilityAndActivityAndSummaryAndUpdateInterest` | Updates `Interest_Status__c` | `outSuccess=true` | **Passed** |
| `Qaillo_SchedulePropertyVisit` | `QailloFlowAutomationTest.testVisitFlowsAndFeedbackAndTaskFlows` | Validates slot & creates `Property_Visit__c` | `outSuccess=true`, valid `outRecordId` | **Passed** |
| `Qaillo_ReschedulePropertyVisit` | `QailloFlowAutomationTest.testVisitFlowsAndFeedbackAndTaskFlows` | Revalidates slot & updates `Visit_DateTime__c` | `outSuccess=true` | **Passed** |
| `Qaillo_CancelPropertyVisit` | `QailloFlowAutomationTest.testVisitFlowsAndFeedbackAndTaskFlows` | Marks `Cancelled` with reason, preserves record | `outSuccess=true` | **Passed** |
| `Qaillo_RecordPropertyFeedback` | `QailloFlowAutomationTest.testVisitFlowsAndFeedbackAndTaskFlows` | Validates visit alignment & rating (1–5), creates feedback | `outSuccess=true` | **Passed** |
| `Qaillo_CreateFollowUpTask` | `QailloFlowAutomationTest.testVisitFlowsAndFeedbackAndTaskFlows` | Validates fields & creates `Task` | `outSuccess=true` | **Passed** |
