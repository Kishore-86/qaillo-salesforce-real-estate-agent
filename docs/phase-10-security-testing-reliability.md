# Qaillo — Phase 10: Security, Testing and Reliability

**Release:** `v1.0.0`  
**Phase:** Phase 10 — Security Hardening, Regression Testing & Reliability Verification  
**Target Org:** `qaillo-dev` (`00Dg5000001DayGEAS`, Developer Edition — no separate sandbox available in this environment)  

---

## 1. Security Architecture Review

| Layer | Verified Controls |
|---|---|
| **Apex Services & Controllers** | All service, action wrapper, and controller classes declared `with sharing`; all SOQL queries use `WITH USER_MODE` and bind variables; DML uses `Security.stripInaccessible()` + explicit `isCreateable()` / `isUpdateable()` checks; no hardcoded IDs. |
| **Salesforce Flows (9 `Qaillo_*`)** | All 9 autolaunched Flows execute in default **User Context**, validate inputs via Decisions/Formulas, and include `<faultConnector>` error handlers returning sanitized messages. |
| **Permission Sets (3)** | `Qaillo_Administrator` (full CRUD + View/Modify All), `Qaillo_Sales_Representative` (read-only `Property__c` & `Match_Score__c`, no delete), `Qaillo_Agent_User` (read-only `Property__c`, no delete, explicit `<classAccesses>` + `RunFlow`). |
| **OWDs** | `Property__c` (`Read`), `Buyer_Profile__c` / `Property_Visit__c` / `Property_Feedback__c` / `Property_Interest__c` (`Private`), preserving existing org OWDs. |
| **LWC Workspace** | Server-side `with sharing` + `WITH USER_MODE` enforcement; confirmation modals required for visit schedule/reschedule/cancel; user-safe `AuraHandledException` messages. |

---

## 2. Apex & Flow Test Results

- **Full Suite Execution** (`Deploy ID: 0Afg500000Hyl3tCAB`, `17,513 ms`, plus baseline coverage run `707g500001FAlMG`):
  - **27 / 27 Apex & Flow Tests Passed (100% Pass Rate, 0 Failures)** across all 9 test classes:
    - `QailloSecurityAndReliabilityTest` (3/3): Exact max-budget boundary, 0-BHK Plot, Rating 1/5 & Score 0/100 boundaries, multi-request invocable bulk search, partial-failure isolation (visit preserved when follow-up task fails), `System.runAs(agentSim)` with `Qaillo_Agent_User`.
    - `QailloWorkspaceControllerTest` (2/2): Dashboard aggregates, buyer overview, visit lifecycle, Sales Rep & restricted user `System.runAs()` tests.
    - `QailloWorkflowsE2ETest` (3/3): WF1–WF6 end-to-end + `System.runAs(rep)` restricted-access isolation.
    - `QailloAgentActionsTest` (4/4): All 8 `@InvocableMethod` wrappers + `Qaillo_UpdatePropertyInterest` Flow + negative/permission boundaries.
    - `QailloFlowAutomationTest` (3/3): All 8 Phase 5 Flows (positive, negative, fault, duplicate interest, unsupplied field preservation).
    - `PropertySearchAndScoringTest` (5/5): Filters, unavailable/over-budget exclusion, canonical scoring, 200-record bulk tie-breaking, invalid CMT weights.
    - `PropertyComparisonAndBuyerTest` (4/4): Comparison, buyer lookup/validation, LWC controller, `System.runAs(rep)`.
    - `PropertyVisitServiceTest` (2/2): 60-minute conflict window, schedule/reschedule/cancel, status transition & past-date rejection.
    - `QailloSetupVerifierTest` (1/1): Environment baseline.
- **Per-Class Coverage**: All Qaillo service, controller, and action classes are **75%–100%** covered (`PropertyRecommendationController: 100%`, `PropertyComparisonService: 98%`, `QailloSalesRepBriefingAction: 96%`, `QailloWorkspaceController: 91%`, `PropertyVisitService: 90%`, `PropertyMatchingService: 88%`, `PropertySearchService: 85%`, `BuyerProfileService: 80%`, `PropertyScoringService: 79%`).

---

## 3. LWC Regression Testing (`npm test`)

- **LWC Jest (`sfdx-lwc-jest`)**: **7 / 7 Test Suites Passed, 10 / 10 Tests Passed** (`30.24 s`), covering `qailloDashboard`, `propertyInventory`, `propertyRecommendations`, `buyerOverview`, `propertyComparison`, `propertyVisitManager`, and `buyerActivityTimeline`.

---

## 4. Agentforce Testing Results (`sf agent preview --use-live-actions`)

Verified across live-action sessions (`01a29dcb-d387-7dec-b409-05afc11301e1`, `01a29dd1-054e-76da-bf5c-2ecc161fa66f`, `01a29de2-fc1d-70cd-be02-8b603df2db47`):
- **Intent & Action Selection**: Accurately invoked `search_available_properties`, `find_buyer_profile`, `get_property_details`, and `get_sales_rep_briefing`.
- **Missing Info**: Requested missing property IDs/names for comparison and visit booking instead of guessing.
- **Confirmation Enforcement**: Declined profile creation when user cancelled mid-sentence; zero DML executed.
- **Hallucination Prevention**: Returned accurate not-found/unavailable responses for nonexistent `Property__c` ID `a00000000000001AAA` and empty inventory.
- **Recovery**: Cleanly pivoted mid-conversation to `get_sales_rep_briefing`.

---

## 5. Confirmation Enforcement & Limitations

- Conversational confirmation is enforced in `Qaillo.agent` before every write action (`create_buyer_profile`, `update_buyer_preferences`, `register_property_interest`, `update_property_interest`, `schedule_property_visit`, `reschedule_property_visit`, `cancel_property_visit`, `record_property_feedback`, `create_follow_up_task`), and UI confirmation modals are enforced in `propertyVisitManager`.
- **Platform Limitation**: Standard Agent Script actions do not cryptographically bind a conversational turn's approval token to a backend Apex/Flow signature without introducing a custom confirmation-state object (excluded by architecture rules). Backend validation (`PropertyVisitService` `FOR UPDATE` + conflict check, `QailloInterestFlowAction` duplicate prevention, `Qaillo_UpdatePropertyInterest` transition check, and Flow `Decision` gates) remains authoritative.

---

## 6. Test Traceability Table

| Requirement | Component | Test Scenario | Expected Result | Actual Result | Status |
|---|---|---|---|---|---|
| `SEC-001`, `SEC-002` | `QailloWorkspaceController`, `QailloFindBuyerProfileAction` | Restricted/rep `System.runAs()` queries | Restricted user blocked; rep cannot see admin private records | `testSalesRepAndRestrictedUserSecurity`, `testAgentUserPermissionSetIsolation` | **Pass** |
| `FR-005`, `FR-007` | `PropertySearchService`, `PropertyScoringService` | Strict max budget (`60L`), unavailable exclusion, 200-record bulk | Exact 60L included; >60L & Sold excluded; deterministic rank | `testBoundaryValuesBudgetBedroomsRatingScore`, `testTieBreakingAndBulk200Properties` | **Pass** |
| `FR-012`–`FR-017` | `PropertyVisitService`, `Qaillo_*` Flows | Schedule, 60-min conflict, reschedule, cancel, duplicate interest | Conflicts & invalid transitions rejected; history preserved | `PropertyVisitServiceTest`, `QailloFlowAutomationTest` | **Pass** |
| `FR-021` | `QailloSalesRepBriefingAction` | Daily briefing for admin vs. rep (`System.runAs`) | Admin sees assigned items; rep sees 0 admin items | `testWorkflow1To5EndToEndAndBriefing`, `testBriefingRestrictedAccessRunAs` | **Pass** |
| `FR-023`, `FR-024` | `Qaillo.agent`, `Qaillo_SchedulePropertyVisit` + `Qaillo_CreateFollowUpTask` | Declined confirmation in preview; partial failure (visit OK, task fail) | Declined = 0 DML; partial failure preserves visit & reports task failure | `session 01a29de2...`, `testMultiRequestInvocableAndPartialFailureIsolation` | **Pass** |
| `FR-022` | 7 LWC Components | Jest render, empty/error states, compare, modal confirmation | 7/7 suites, 10/10 tests pass | `npm test` (`30.24 s`) | **Pass** |

---

## 7. Known Limitations & Unresolved Risks

1. **No Separate Sandbox**: Validation was performed in the `qaillo-dev` Developer Edition org (`00Dg5000001DayGEAS`); a separate sandbox org is not configured.
2. **ESLint v10 Template Mismatch**: `npm run lint` in the base SFDX `package.json` fails with `scopeManager.addGlobals is not a function` (`eslint@10.17.0` vs `@babel/eslint-parser` peer dependency). Left `package.json` unchanged to avoid unapproved dependency edits.
3. **Agent Activation**: `Qaillo` remains **inactive** for end users until Phase 11 deployment readiness.
