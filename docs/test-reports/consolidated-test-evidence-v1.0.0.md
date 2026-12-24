# Qaillo v1.0.0 — Consolidated Test Evidence Report

This report consolidates all verified **Apex**, **Agentforce Preview**, **LWC Jest**, and **Security** test evidence for **Qaillo v1.0.0**, clearly distinguishing the latest post-change executions from historical baseline runs.

---

## 1. Apex Test Evidence (`qaillo-dev`)

### Latest Validation Execution (Post-`Qaillo.agent` Briefing Routing Fix)
- **Validation Job ID:** `0Afg500000I1DP3CAN` | **Deployment ID:** `0Afg500000I1DTtCAN` (`Succeeded`)
- **Test Class Executed:** `QailloWorkflowsE2ETest`
- **Result:** `4/4` **Passed** (`0` failing, `4,498 ms`)

### Historical Full-Suite Baseline (Prior to Final `Qaillo.agent`-Only Edit)
- **Validation Job ID:** `0Afg500000Hzq9aCAB` (`Succeeded`, `14,926 ms`)
- **Result:** `30/30` **Passed** (`100%`, `0` failing) across `10` test suites (`QailloBuyerLookupTest`, `QailloWorkflowsE2ETest`, `QailloGetPropertyVisitsActionTest`, `QailloAgentActionsTest`, `PropertySearchAndScoringTest`, `PropertyComparisonAndBuyerTest`, `PropertyVisitServiceTest`, `QailloFlowAutomationTest`, `QailloWorkspaceControllerTest`, `QailloSecurityAndReliabilityTest`).
- **Additional Historical Baseline (`707g500001FBOXO` / `0Afg500000Hyj5LCAR`):** `27/27` passed (`16,775 ms`), including `QailloSetupVerifierTest` (`1` method) and `testTieBreakingAndBulk200Properties` (200+ record bulkification).

### Apex Test Coverage Summary (All `11` Test Classes in `force-app/main/default/classes/`)
1. `PropertySearchAndScoringTest` (5 methods: search filters, strict max budget, no-results, CMT weight validation, canonical scoring, 200-record bulk)
2. `PropertyComparisonAndBuyerTest` (4 methods: comparison, buyer lookup/validation, controller errors, `System.runAs`)
3. `PropertyVisitServiceTest` (2 methods: availability, conflict detection, schedule/reschedule/cancel, past-date/unavailable rejection)
4. `QailloFlowAutomationTest` (3 methods: all `Qaillo_*` Flows positive & negative)
5. `QailloAgentActionsTest` (4 methods: Phase 7 invocable wrappers & negative boundaries)
6. `QailloBuyerLookupTest` (1 comprehensive method: exact, case-insensitive, partial candidate, duplicate disambiguation, `listActiveBuyers`, email/phone/ID, `System.runAs`)
7. `QailloGetPropertyVisitsActionTest` (2 methods: upcoming >7 days, buyer-filtered, completed, missing/invalid filters, `System.runAs`)
8. `QailloWorkflowsE2ETest` (4 methods: Workflows 1–6 E2E, unrelated Task exclusion, `Asia/Kolkata` Task date buckets, `System.runAs` isolation)
9. `QailloWorkspaceControllerTest` (2 methods: dashboard/workspace data & restricted-user `System.runAs`)
10. `QailloSecurityAndReliabilityTest` (3 methods: `Qaillo_Agent_User` isolation, boundary values, bulk invocable partial failure isolation)
11. `QailloSetupVerifierTest` (1 method: environment verifier)

---

## 2. Live Agentforce Preview Evidence (`qaillo-dev`, `--use-live-actions`)

### Latest Live Preview (Session `01a2a6cb-2f58-7151-9eab-4c223e2c5007`) — `3/3` Passed
1. **Daily Sales Briefing:** *"Give me today's sales briefing with buyer interests, upcoming property visits, and follow-up tasks."* → Invoked `get_sales_rep_briefing` directly with no clarification; returned `5` active buyer interests, `3` January 2027 visits, `1` overdue Task (`Arjun Kumar`), `1` due-today Task (`Priya Raman`), `1` future Task (`Divya Srinivasan`), `0` undated Tasks (`2026-12-24 Asia/Kolkata`).
2. **Org-Wide Upcoming Visits:** *"Show all upcoming property visits across the organization."* → Routed to `visit_management` (`get_property_visits`), returned all `3` upcoming visits.
3. **Buyer Property Interests:** *"Show all properties Arjun Kumar is interested in."* → Routed to `lead_interest_management`, returned `Green Haven Residency` (`Match Score: 95`, `Interested`).

### Historical Live Preview Sessions (Prior to Final `Qaillo.agent` Routing Edit)
- **Session `01a2a6a6-37c9-7901-8b98-0598481e8dab` (`3/3` Passed):** Active buyer budget mismatch analysis across all 5 buyers; automatic recommendations for Naveen Kumar (`Lake View Residency` 100/100, `Harmony Heights` 100/100, `Bluebell Enclave` 69.17/100); sales briefing.
- **Session `01a2a23d-d641-7b13-963a-31fd594a9cd4` (`6/6` Passed):** Arjun Kumar profile lookup; top 3 matches for Arjun Kumar; Priya Raman recommendations; org-wide upcoming visits; completed visits; Arjun Kumar interests.
- **Phase 10 Preview Sessions (`01a29dcb...`, `01a29dd1...`, `01a29de2...`):** Confirmation gate before record-changing Flows (`Qaillo_RegisterPropertyInterest`, `Qaillo_SchedulePropertyVisit`) verified.

---

## 3. LWC Jest Evidence (Historical Local Verification)
- **Command:** `npx sfdx-lwc-jest`
- **Result:** `7/7` test suites **Passed**, `10/10` tests **Passed** (`22.989 s`) across `qailloDashboard`, `propertyInventory`, `propertyRecommendations`, `buyerOverview`, `propertyComparison`, `propertyVisitManager`, `buyerActivityTimeline`.

---

## 4. Security Verification Evidence
- **CRUD / FLS & Sharing:** `with sharing`, `WITH USER_MODE`, `Security.stripInaccessible()`, and bind-variable SOQL verified across services, controllers, and actions.
- **Record-Level Access (`UserRecordAccess` for `005g50000076SGvAAM`):** `HasReadAccess = true`, `HasEditAccess = false`, `HasDeleteAccess = false` via `Qaillo_Agent_Readers` + 4 read-only `SharingCriteriaRule`s.
- **User Isolation:** Verified via `System.runAs` in `QailloSecurityAndReliabilityTest`, `QailloWorkspaceControllerTest`, `QailloWorkflowsE2ETest`, `QailloBuyerLookupTest`, and `QailloGetPropertyVisitsActionTest`.
