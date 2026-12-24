# Qaillo — Deployment Guide

## 1. Development Org vs. Clean Target Org

| Environment | Org Alias | Status | Notes |
|---|---|---|---|
| **Development Org** | `qaillo-dev` (`00Dg5000001DayGEAS`) | **Deployed & Validated** | `139/139` components validated (`Deploy ID: 0Afg500000Hyj5LCAR`), `27/27` Apex tests passing (`707g500001FBOXO`), `Qaillo` agent Inactive/Draft. |
| **Clean Target Org** | `qaillo-release-test` | **Blocked** | Alias does not exist in `sf org list`. Must be authorized by user before deployment. |

## 2. Manifest & Dependency Ordering
Deployment is driven by [manifest/package.xml](file:///c:/Users/smran/qaillo/manifest/package.xml) (`v68.0`), containing:
- Custom Objects (`Property__c`, `Buyer_Profile__c`, `Property_Visit__c`, `Property_Feedback__c`, `Property_Interest__c`, `Qaillo_Scoring_Weight__mdt`) & `16` Validation Rules
- Custom Metadata (`Qaillo_Scoring_Weight__mdt.*`)
- Apex Classes (`44`)
- Autolaunched Flows (`9`)
- LWC Bundles (`7`), FlexiPage (`Qaillo_Workspace`), CustomTab (`Qaillo_Workspace`)
- Permission Sets (`3`)
- Agentforce Bundle (`AiAuthoringBundle: Qaillo`)

## 3. Clean Target Org Deployment Steps
1. Authorize target org: `sf org login web --alias qaillo-release-test`
2. Update `default_agent_user` in `force-app/main/default/aiAuthoringBundles/Qaillo/Qaillo.agent` to the target org's `Einstein Agent User`.
3. Validate deployment (`sf project deploy validate --manifest manifest/package.xml --target-org qaillo-release-test ...`).
4. Execute deployment (`sf project deploy start --manifest manifest/package.xml --target-org qaillo-release-test --wait 15`).
5. Assign `Qaillo_Administrator`, `Qaillo_Sales_Representative`, and `Qaillo_Agent_User` Permission Sets.
6. Optionally load sample data from `data/` (see [installation-guide.md](installation-guide.md)).
7. Preview and verify `Qaillo` in Agentforce Studio, then activate only after acceptance tests pass.

## 4. Rollback Considerations
- If a validation fails, no metadata is committed to the org.
- If a post-deployment issue occurs, deactivate `Qaillo` in Agentforce Studio first, then revert metadata via source-tracked redeployment or `sf project delete source`.
