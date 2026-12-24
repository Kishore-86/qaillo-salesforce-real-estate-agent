# Qaillo v1.0.0 — Installation Guide

This guide provides step-by-step instructions for installing, configuring, and verifying **Qaillo v1.0.0** in a clean target Salesforce organization using Salesforce DX source deployment.

---

## 1. Prerequisites

- **Salesforce Edition**: Enterprise, Unlimited, or Agentforce-enabled Developer Edition org.
- **API Version**: `68.0` (compatible with [sfdx-project.json](file:///c:/Users/smran/qaillo/sfdx-project.json) and [manifest/package.xml](file:///c:/Users/smran/qaillo/manifest/package.xml)).
- **Salesforce CLI**: `@salesforce/cli` `v2.161.16` or later.
- **Agentforce Enablement**: Einstein Generative AI and Agentforce enabled in Setup, with an active `Einstein Agent User` (or equivalent Agentforce service agent user) in the target org.
- **User Permissions**:
  - **Installer**: System Administrator with Apex authoring, Flow management, Permission Set assignment, and Agentforce Builder access.
  - **Sales Representatives**: Assigned `Qaillo_Sales_Representative`.
  - **Agentforce Execution User**: Assigned `Qaillo_Agent_User`.

---

## 2. Permission Assignment Checklist

| User Persona | Permission Set(s) Required | Purpose |
|---|---|---|
| **Qaillo Administrator** | `Qaillo_Administrator` + Agentforce Builder permissions | Full CRUD on Qaillo objects, CMT weights, LWC workspace, and Agentforce setup |
| **Sales Representative** | `Qaillo_Sales_Representative` | Read-only `Property__c` & `Match_Score__c`; Create/Read/Edit on buyer profiles, visits, interests, feedback, and workspace controllers |
| **Agentforce Execution User** | `Qaillo_Agent_User` | Least-privilege object/FLS access, `Qaillo_Scoring_Weight__mdt`, `<classAccesses>` for Qaillo Apex actions, and `RunFlow` |

---

## 3. Step-by-Step Installation

1. **Authenticate to the Target Org**:
   ```powershell
   sf org login web --alias qaillo-release-test --instance-url https://login.salesforce.com
   ```
2. **Verify Org Readiness**:
   ```powershell
   sf org display --target-org qaillo-release-test
   ```
3. **Update Target-Org Agent User in `Qaillo.agent`**:
   - Before deploying/publishing `AiAuthoringBundle: Qaillo`, update `default_agent_user` in [Qaillo.agent](file:///c:/Users/smran/qaillo/force-app/main/default/aiAuthoringBundles/Qaillo/Qaillo.agent) to an active `Einstein Agent User` username in `qaillo-release-test`.
4. **Validate & Deploy Salesforce Metadata**:
   > **Note:** `manifest/package.xml` reflects the Phase 11 baseline (`44` Apex classes) and omits the post-Phase 11 additions (`QailloGetPropertyVisitsAction*`, `QailloBuyerLookupTest`, `Qaillo_Agent_Readers`, and 4 `SharingRules`). Deploy from `force-app/main/default` to include all components:
   ```powershell
   sf project deploy validate --source-dir force-app/main/default --target-org qaillo-release-test --test-level RunLocalTests --wait 15
   sf project deploy start --source-dir force-app/main/default --target-org qaillo-release-test --test-level RunLocalTests --wait 15
   ```
5. **Assign Permission Sets & Add Agent User to `Qaillo_Agent_Readers`**:
   ```powershell
   sf org assign permset --name Qaillo_Administrator --target-org qaillo-release-test
   sf org assign permset --name Qaillo_Sales_Representative --on-behalf-of <SALES_REP_USERNAME> --target-org qaillo-release-test
   sf org assign permset --name Qaillo_Agent_User --on-behalf-of <AGENT_USER_USERNAME> --target-org qaillo-release-test
   ```
   Then add `<AGENT_USER_USERNAME>` (the target org's `Einstein Agent User`) to the **`Qaillo_Agent_Readers`** Public Group (Setup → Public Groups → `Qaillo Agent Readers`) so the 4 read-only sharing rules grant record-level read access.
6. **Verify `Qaillo_Scoring_Weight__mdt` Records**:
   - Confirm `Budget (30%)`, `Location (25%)`, `PropertyType (20%)`, `Bedrooms (15%)`, and `Amenities (10%)` total `100%`.
7. **Load Sample Data (Optional — Only After Approval)**:
   ```powershell
   sf data import tree --target-org qaillo-release-test --plan data/qaillo-sample-data-plan.json
   ```
   *(If deploying to an org with pre-existing custom required fields on `Property__c` or `Lead`, populate those fields in a target-specific copy of `data/` before import.)*
8. **Verify Apex & Flows**:
   - Confirm all 9 `Qaillo_*` Flows are `Active` in Setup → Flows.
9. **Verify LWC Workspace**:
   - Open App Launcher → **Qaillo Workspace** (`Qaillo_Workspace` tab) and confirm `qailloDashboard` loads KPIs, inventory, recommendations, comparisons, visits, and timeline.
10. **Validate, Publish & Preview Agentforce Agent**:
    ```powershell
    sf agent validate authoring-bundle --api-name Qaillo --target-org qaillo-release-test
    sf agent publish authoring-bundle --api-name Qaillo --target-org qaillo-release-test
    sf agent preview --authoring-bundle Qaillo --use-live-actions --target-org qaillo-release-test
    ```
11. **Activate Agent (Only After Acceptance Checks Pass)**:
    ```powershell
    sf agent activate --api-name Qaillo --target-org qaillo-release-test
    ```

---

## 4. Post-Installation Verification Checklist

- [ ] Dashboard KPIs (`Available Properties`, `Registered Buyers`, `Upcoming Visits`, `Pending Follow-Ups`) load from live records.
- [ ] `propertyInventory` filters by city, type, max budget, bedrooms, and availability.
- [ ] `Qaillo` buyer lookup (`find_buyer_profile`), recommendations (`match_properties`), and comparison (`compare_properties`) return grounded Salesforce results.
- [ ] Write operations (`create_buyer_profile`, `register_property_interest`, `schedule_property_visit`, `record_property_feedback`, `create_follow_up_task`) require confirmation and persist records.
- [ ] Restricted Standard Users cannot access `Buyer_Profile__c` or `Property_Visit__c` without a Qaillo Permission Set.

---

## 5. Troubleshooting

- **`Qaillo_Scoring_Weight__mdt is not supported` for Standard User / Agent User**: Verify `Qaillo_Sales_Representative` or `Qaillo_Agent_User` is assigned (`<customMetadataTypeAccesses>` is required).
- **Agent Publish Fails on `default_agent_user`**: Ensure `default_agent_user` in `Qaillo.agent` matches an active `Einstein Agent User` in the target org.
- **LWC `AuraHandledException` on Workspace Load**: Verify `<classAccesses>` for `QailloWorkspaceController` and `PropertyRecommendationController` are present in the user's Permission Set.
