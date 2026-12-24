# Qaillo v1.0.0 — Salesforce License & Feature Matrix

This document separates Salesforce platform features/entitlements from Qaillo Permission Sets (`Qaillo_Administrator`, `Qaillo_Sales_Representative`, `Qaillo_Agent_User`).

---

## 1. Core Salesforce Platform Requirements

| Requirement | Category | Mandatory? | Where Used | Verification Method | Limitations / Notes |
|---|---|---|---|---|---|
| **Salesforce Enterprise, Unlimited, or Developer Edition** | Platform Edition | Mandatory | All objects, Apex, Flows, LWCs | Setup → Company Information | Professional Edition lacks full Apex/Agentforce support |
| **Lightning Experience** | UI Platform | Mandatory | `qailloDashboard`, `Qaillo_Workspace` FlexiPage/Tab | Setup → Lightning Experience | Classic UI is not supported |
| **Standard CRM Objects (`Lead`, `Contact`, `Account`, `Task`)** | Core Data Model | Mandatory | `Buyer_Profile__c` links, follow-up `Task` creation | Setup → Object Manager | `Allow Activities` enabled on `Property__c`, `Buyer_Profile__c`, `Property_Visit__c` |
| **Custom Objects & Custom Metadata Types** | Platform Feature | Mandatory | 5 Qaillo objects + `Qaillo_Scoring_Weight__mdt` | Setup → Custom Metadata Types | Standard platform entitlement |
| **Apex & Autolaunched Flows (API v68.0)** | Automation | Mandatory | Business services, controllers, 9 `Qaillo_*` Flows | Setup → Apex Classes / Flows | Target org must support API `68.0` (or adjust `sfdx-project.json` & metadata `apiVersion` if deploying to an older release) |

---

## 2. Agentforce Licenses & Entitlements

| Requirement | Category | Mandatory? | Where Used | Verification Method | Limitations / Notes |
|---|---|---|---|---|---|
| **Einstein Generative AI & Agentforce Add-On / Entitlement** | License / Feature | Mandatory (for AI Agent) | `Qaillo` (`AiAuthoringBundle`), `BotDefinition`, `GenAiPlannerBundle` | Setup → Agentforce Agents / Studio | Not automatically included in all Developer Edition orgs; requires Agentforce-enabled org |
| **Agentforce Agent Script / Authoring Bundle (`AiAuthoringBundle`)** | Metadata Capability | Mandatory (for SFDX deploy) | `force-app/main/default/aiAuthoringBundles/Qaillo` | `sf org list metadata-types` | Older orgs/API versions without `AiAuthoringBundle` must configure topics/actions in Agentforce Builder UI |
| **Einstein Agent User License / Profile** | User License | Mandatory (for Agent runtime) | `default_agent_user` in `Qaillo.agent` + `Qaillo_Agent_User` PermSet | Setup → Users (Profile: `Einstein Agent User`) | Must exist and be active in target org |
| **Agentforce Consumption / Credits** | Entitlement | Mandatory (runtime) | Live LLM reasoning & action execution | Setup → Digital Wallet / Usage | Exact credit model depends on org edition & contract |

---

## 3. Role-Based Permission Sets (Not Licenses)

1. **Administrator**: `Qaillo_Administrator` Permission Set + Agentforce Builder / System Administrator permissions.
2. **Sales Representative**: `Qaillo_Sales_Representative` Permission Set (standard Salesforce CRM user license).
3. **Agent Execution User**: `Qaillo_Agent_User` Permission Set (assigned to the org's `Einstein Agent User`).
4. **Development & Testing**: Salesforce CLI (`@salesforce/cli` v2.161.16+), Node.js + `sfdx-lwc-jest` (optional for local LWC Jest tests).
