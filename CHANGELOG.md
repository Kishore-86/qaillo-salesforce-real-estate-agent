# Changelog

All notable changes to **Qaillo** are documented in this file.

## [1.1.2] — Public Release (`main`)

### Fixed
- **Daily Sales Briefing `Asia/Kolkata` Visit Times (`QailloSalesRepBriefingAction` + `Qaillo.agent`):** Added server-formatted `visitDateTimeIST` (`yyyy-MM-dd hh:mm a z` in `Asia/Kolkata`) and `displayTimezone` to `briefingDetails.upcomingVisits`, resolving an AM/PM inference discrepancy (`2027-01-05 11:30 PM IST`).
- **Completed Visit Feedback (`QailloGetPropertyVisitsAction` + `Qaillo.agent`):** Joined associated `Property_Feedback__c` records (`rating`, `interestLevel`, `comments`, `nextAction`) in user mode on visit retrieval.
- **Stored Active Buyer Interests (`QailloGetBuyerActivityAction` + `Qaillo.agent`):** Made `buyerProfileId` optional so omitting it retrieves active `Property_Interest__c` records with stored `Match_Score__c` and `Interest_Status__c` values.
- **Tests:** Added `testBriefingVisitTimesAsiaKolkata` in `QailloWorkflowsE2ETest` and updated `QailloGetPropertyVisitsActionTest` and `QailloAgentActionsTest` (`36/36` tests passing across `15/15` test classes).

## [1.1.0] — Lead, Task, Visit Completion & Buyer Lifecycle Capabilities

### Added
- **Lead Management (`lead_interest_management`):** `QailloSearchLeadAction` (`search_lead`) and `QailloCreateLeadFlowAction` + `Qaillo_CreateLead` Flow (`create_lead`) with duplicate detection and `isConfirmed` confirmation gate.
- **Task Lifecycle Management (`engagement_management`):** `QailloGetTasksAction` (`get_tasks`) and `QailloUpdateTaskFlowAction` + `Qaillo_UpdateTask` Flow (`update_task`) strictly scoped to Qaillo-related Tasks with `UserRecordAccess.HasEditAccess` and `isConfirmed` gate.
- **Property Visit Completion (`visit_management`):** `QailloCompleteVisitAction` + `Qaillo_CompletePropertyVisit` Flow (`complete_property_visit`) with eligibility and `isConfirmed` checks.
- **Buyer Lifecycle Management (`buyer_intelligence`):** `QailloUpdateBuyerStatusAction` + `Qaillo_UpdateBuyerStatus` Flow (`update_buyer_status`) for `Active` ↔ `Inactive` transitions with `isConfirmed` gate.
- **Permissions:** Added `<classAccesses>` for the 6 new Apex classes to `Qaillo_Agent_User`.
- **Tests:** `QailloLeadManagementTest`, `QailloTaskLifecycleTest`, `QailloVisitCompletionTest`, `QailloBuyerLifecycleTest`.

## [1.0.0] — Initial Qaillo Foundation

### Added
- **Data Model:** Five custom objects (`Property__c`, `Buyer_Profile__c`, `Property_Visit__c`, `Property_Feedback__c`, `Property_Interest__c`), `16` validation rules, and `Qaillo_Scoring_Weight__mdt` (`5` configurable scoring weights).
- **Apex Business Intelligence Engine:** Search, matching, scoring, comparison, buyer lookup, visit validation, and Agentforce invocable actions (`with sharing`, `WITH USER_MODE`).
- **Salesforce Flow Automation:** `9` `Qaillo_*` Autolaunched Flows with Fault paths.
- **Agentforce Configuration (`AiAuthoringBundle: Qaillo`):** Main `agent_router` and `5` specialized subagents.
- **Security:** `Qaillo_Administrator`, `Qaillo_Sales_Representative`, and `Qaillo_Agent_User` Permission Sets, `Qaillo_Agent_Readers` Public Group, and `4` read-only sharing rules.
