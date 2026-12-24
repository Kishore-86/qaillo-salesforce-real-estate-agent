# Qaillo — Testing Guide

## 1. Apex Test Execution
Run all 9 Qaillo `@IsTest` suites (`27` test methods covering positive, negative, bulk, boundary, no-result, `System.runAs()` security, Flow automation, and E2E workflows):

```bash
sf apex run test --target-org qaillo-dev --tests QailloSecurityAndReliabilityTest --tests QailloWorkspaceControllerTest --tests QailloWorkflowsE2ETest --tests QailloAgentActionsTest --tests QailloFlowAutomationTest --tests PropertySearchAndScoringTest --tests PropertyComparisonAndBuyerTest --tests PropertyVisitServiceTest --tests QailloSetupVerifierTest --result-format human --wait 15
```

- **Latest Verified Result (`qaillo-dev`, Run ID `707g500001FBOXO`):** `27/27` passed (`100%`, `0` failed, `0` skipped, `16,775 ms`).

## 2. LWC Jest Unit Tests
Run all 7 LWC component test suites locally:

```bash
npx sfdx-lwc-jest
```

- **Latest Verified Result:** `7/7` test suites passed, `10/10` tests passed (`22.989 s`).

## 3. Full Manifest Deployment Validation
Validate all `139` components in `manifest/package.xml` with Apex test execution:

```bash
sf project deploy validate --manifest manifest/package.xml --target-org qaillo-dev --test-level RunSpecifiedTests --tests QailloSecurityAndReliabilityTest --tests QailloWorkspaceControllerTest --tests QailloWorkflowsE2ETest --tests QailloAgentActionsTest --tests QailloFlowAutomationTest --tests PropertySearchAndScoringTest --tests PropertyComparisonAndBuyerTest --tests PropertyVisitServiceTest --tests QailloSetupVerifierTest --wait 15
```

- **Latest Verified Result (`qaillo-dev`, Deploy ID `0Afg500000Hyj5LCAR`):** `Succeeded` (`139/139` components, `27/27` Apex tests passing).

## 4. Agentforce & Flow Testing
- **Flow Automation:** Covered via `QailloFlowAutomationTest` and `QailloSecurityAndReliabilityTest` invoking all `Qaillo_*` Flows.
- **Agentforce Preview:** Tested in `qaillo-dev` via Agentforce Builder / Preview (`BotDefinition Id: 0Xxg5000001uw3xCAA`); live end-user activation testing in a clean target org (`qaillo-release-test`) is **Blocked** until a target org is authorized.
