# Agentforce Test Report

- **Test Date:** 2026-12-22
- **Org Alias & Environment:** `qaillo-dev` (`00Dg5000001DayGEAS`)
- **Agent Bundle:** `Qaillo` (`BotDefinition Id: 0Xxg5000001uw3xCAA`, Inactive/Draft)

| Test Area | Verification Method | Expected | Actual | Status |
|---|---|---|---|---|
| Bundle Deployment & Compilation | `sf project deploy validate` (`0Afg500000Hyj5LCAR`) | `Qaillo.agent` compiles with 5 subagents & 18 actions | `139/139` components validated | **Passed** |
| Invocable Action Wrappers (`18` actions) | `QailloAgentActionsTest` & `QailloFlowAutomationTest` (`707g500001FBOXO`) | All Apex & Flow actions succeed & enforce validation | `27/27` Apex tests passed | **Passed** |
| Live Preview Sessions (Phase 10) | Agentforce Preview in `qaillo-dev` (`01a29dcb...`, `01a29dd1...`, `01a29de2...`) | Subagent routing, grounded search/match, confirmation gate | Verified in `qaillo-dev` preview | **Passed (Dev Preview)** |
| End-User Runtime Activation (Clean Org) | Live activation in `qaillo-release-test` | Agent active for Sales Reps in target org | No clean target org authorized; agent kept Inactive | **Blocked** |
