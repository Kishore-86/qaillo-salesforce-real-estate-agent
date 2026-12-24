# Qaillo — Future Commercial Managed-Package Readiness Assessment

**Status:** Architectural Assessment Only (No managed package, namespace, or package version created in `v1.0.0`)  

---

## 1. Executive Summary

Qaillo `v1.0.0` is delivered via **Salesforce DX source deployment**. For future commercial distribution (AppExchange / 2GP Managed Package), core Salesforce metadata (Objects, CMTs, Flows, Permission Sets, LWCs, Apex) packages cleanly, whereas **Agentforce agents** require **Agent Template** / **GenAI metadata** considerations and **`global` Apex entry-point wrappers** for invocable actions.

---

## 2. Agentforce Distribution Assessment

- **Direct Agent Packaging Limitation**: A live `Bot` / `AiAuthoringBundle` referencing org-specific `default_agent_user` cannot be installed as an immediately active, zero-config agent across subscriber orgs in the same way as an Apex class.
- **Supported Distribution Route**:
  - Package custom `GenAiFunction` / `GenAiPlugin` / Agent Template metadata (where supported by the target Salesforce release) or provide a post-install Agent Script / Agentforce Builder template.
  - **Subscriber Configuration**: After package installation, the subscriber administrator must assign an active `Einstein Agent User`, assign `Qaillo_Agent_User` Permission Set, instantiate/publish the agent from the template, and activate it.

---

## 3. Apex Agentforce Action Compatibility (`global` Surface)

Salesforce managed packages require Agentforce-invoked Apex entry points to be **`global`** (whereas Qaillo `v1.0.0` uses `public with sharing` for source deployment).

### Required Minimal Changes for Future Packaging
Only the **9** `@InvocableMethod` Agentforce/Flow entry-point wrappers need `global` visibility—**not** the underlying business services:

```text
Global Agentforce Entry-Point Wrappers (global with sharing)
  ├── global static List<Response> method(List<Request>)  [@InvocableMethod]
  ├── global class Request { @InvocableVariable global ... }
  └── global class Response { @InvocableVariable global ... }
        │
        ▼
Public Internal Business Services (public with sharing — unchanged)
  (PropertySearchService, PropertyMatchingService, PropertyScoringService,
   PropertyComparisonService, BuyerProfileService, PropertyVisitService)
```

- **Important Manageability Constraint**: Once a `global` class, `@InvocableMethod`, or `@InvocableVariable` is released in a managed package, its signature and `global` members cannot be removed or breaking-changed in future package upgrades. Keeping `PropertySearchService` et al. `public` preserves full internal refactoring freedom.

---

## 4. Other Packaging Dependencies

| Metadata Type | Packaging Readiness | Notes |
|---|---|---|
| **5 Custom Objects & Fields** | Ready | Namespace prefix (`ns__`) auto-applied on 2GP; update dynamic `Schema.getMap()` lookups to handle namespace-prefixed vs. unprefixed fields |
| **`Qaillo_Scoring_Weight__mdt` & 5 Records** | Ready | `Weight__c` & `Is_Active__c` are already `SubscriberControlled`; `Criterion__c` is `DeveloperControlled` |
| **9 `Qaillo_*` Flows** | Ready | Ensure Flow `<actionName>` references namespace-qualified Apex if packaged |
| **3 Permission Sets** | Ready | Packaged without user assignments; subscriber assigns post-install |
| **7 LWC Components & `QailloWorkspaceController`** | Ready | Standard `@AuraEnabled` works inside package without `global` |
| **Custom Tab & FlexiPage (`Qaillo_Workspace`)** | Ready | Standard packaging |

---

## 5. Recommended Future Packaging Plan

1. Register a 2GP namespace in a Partner Dev Hub.
2. Convert only the `@InvocableMethod` wrapper classes + their `Request`/`Response` DTOs to `global with sharing`, keeping all Phase 4 services `public`.
3. Add explicit `@InvocableMethod(..., category='Qaillo')` metadata where helpful.
4. Package Agentforce actions via `GenAiFunction` / `GenAiPlugin` / Agent Template and document subscriber post-install steps (Agent User + PermSet + Publish/Activate).
