# Qaillo v1.0.0 — Unlocked Package Readiness Assessment

**Status:** Assessment Only (No package, namespace, or version created)  
**Source Configuration:** `sfdx-project.json` (`namespace: ""`, `sourceApiVersion: "68.0"`, single package directory `force-app`)

---

## 1. Existing Packaging Inspection
- **Namespace:** Unnamespaced (`""`). Unlocked Packages can be created without a namespace, or with a namespace if desired.
- **Package Directories:** Single `force-app` directory (`default: true`).
- **Core Metadata (Package-Friendly):**
  - `5` Custom Objects (`Property__c`, `Buyer_Profile__c`, `Property_Visit__c`, `Property_Feedback__c`, `Property_Interest__c`) + `16` Validation Rules
  - `Qaillo_Scoring_Weight__mdt` + `5` Custom Metadata records
  - `47` Apex Classes (`with sharing`, `WITH USER_MODE`)
  - `9` `Qaillo_*` Autolaunched Flows
  - `7` Lightning Web Components + `Qaillo_Workspace` FlexiPage & CustomTab
  - `3` Permission Sets (`Qaillo_Administrator`, `Qaillo_Sales_Representative`, `Qaillo_Agent_User`)
- **Org-Specific / Packaging-Sensitive Metadata:**
  - `AiAuthoringBundle: Qaillo` (`Qaillo.agent`) — embeds org-specific `default_agent_user` (`case_support_agent@00dg5000001dayg1611846316.ext`), which will fail installation in any other org if packaged verbatim.
  - `Group: Qaillo_Agent_Readers` + `4` `SharingRules` — `Group` membership (`GroupMember` for `Einstein Agent User`) cannot be packaged and must be configured post-install.

---

## 2. Distribution Options Comparison

| Option | Feasibility for Qaillo `v1.0.0` | Pros | Cons / Blockers |
|---|---|---|---|
| **A. Salesforce DX Source Deployment** | **READY** | Works today with `sf project deploy start --source-dir force-app/main/default`; supports updating `default_agent_user` in `Qaillo.agent` before deploy. | Requires CLI/source access; no `sf package install` upgrade tracking. |
| **B. Single Unlocked Package (Everything)** | **BLOCKED** | Single artifact install. | `AiAuthoringBundle: Qaillo` embeds org-specific `default_agent_user`, and `Einstein Agent User` `GroupMember` is org-specific. |
| **C. Hybrid: Core Unlocked Package + Separate Agentforce/Org-Config Deploy** | **RECOMMENDED (Future `v1.1.0`+)** | Core objects, CMT, Apex, Flows, LWCs, Permission Sets, and `Qaillo_Agent_Readers` group/sharing rules install cleanly as an Unlocked Package; `Qaillo.agent` (with target `default_agent_user`) + `GroupMember` deploy as a small post-install step. | Requires splitting `aiAuthoringBundles/` into a separate directory/deploy step (`sfdx-project.json` would need a second non-packaged directory). |

---

## 3. Recommendation
- **For `v1.0.0`:** Use **Option A (Salesforce DX Source Deployment)** as the primary, verified distribution method.
- **For `v1.1.0`+:** Adopt **Option C (Hybrid Unlocked Package)** by packaging `force-app` core metadata without `AiAuthoringBundle`, and deploying `Qaillo.agent` + `GroupMember` per target org.
