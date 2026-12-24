# Qaillo — Troubleshooting Guide

> **Note:** Items marked **(Verified in Project)** reflect actual issues encountered and resolved during Qaillo development; other items are standard Salesforce/Agentforce diagnostic guidance.

## 1. Windows Sandbox `EPERM` on `sf` CLI Config **(Verified in Project)**
- **Symptom:** `sf` commands fail with `EPERM: operation not permitted` when reading `C:\Users\smran\.sf\config.json` inside a restricted sandbox.
- **Resolution:** Run `sf` CLI commands in a standard terminal outside the restricted sandbox (`BypassSandbox: true` in Antigravity).

## 2. Deployment Validation Fails on Test Coverage **(Verified in Project)**
- **Symptom:** `sf project deploy validate` with `--test-level RunSpecifiedTests` running only 1 test class fails because all 44 Apex classes require >=75% overall coverage.
- **Resolution:** Pass all 9 Qaillo test classes (`QailloSecurityAndReliabilityTest`, `QailloWorkspaceControllerTest`, `QailloWorkflowsE2ETest`, `QailloAgentActionsTest`, `QailloFlowAutomationTest`, `PropertySearchAndScoringTest`, `PropertyComparisonAndBuyerTest`, `PropertyVisitServiceTest`, `QailloSetupVerifierTest`).

## 3. `AiAuthoringBundle` Fails on `default_agent_user` **(Verified in Project)**
- **Symptom:** Deploying `Qaillo.agent` to a new org fails if `default_agent_user` points to `case_support_agent@00dg5000001dayg1611846316.ext` from `qaillo-dev`.
- **Resolution:** Update `default_agent_user` in `force-app/main/default/aiAuthoringBundles/Qaillo/Qaillo.agent` to an active `Einstein Agent User` in the target org.

## 4. `sfdx-lwc-jest` Rejects Jest CLI Flags **(Verified in Project)**
- **Symptom:** Passing `--passWithNoTests` directly to `npx sfdx-lwc-jest` prints an unrecognized argument warning.
- **Resolution:** Run `npx sfdx-lwc-jest` without extra Jest flags, or pass Jest-specific flags after `--` (e.g., `npx sfdx-lwc-jest -- --json`).

## 5. Visit Scheduling Conflict or Past-Date Rejection
- **Symptom:** `Qaillo_SchedulePropertyVisit` returns `outSuccess = false` with an error message.
- **Cause:** Property is unavailable, visit date is in the past (`Visit_DateTime_Valid_On_Create`), or an overlapping `Scheduled`/`Rescheduled` visit exists in `PropertyVisitService`.
- **Resolution:** Run `check_visit_availability` first to retrieve open slots and confirm a valid future slot.

## 6. Agentforce Action Permission / FLS Errors
- **Symptom:** Agentforce action returns insufficient privileges or missing fields.
- **Diagnostic:** Verify `Qaillo_Agent_User` is assigned to the `Einstein Agent User` and `Qaillo_Sales_Representative` is assigned to the human user; confirm sharing rules expose the target records.
