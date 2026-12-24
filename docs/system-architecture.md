# Qaillo — System Architecture

**Release:** `v1.0.0`  
**Source API Version:** `68.0`

---

## 1. High-Level Architecture

Qaillo is built as a unified Salesforce DX application where **Agentforce** and the **LWC Sales Workspace** share the exact same Apex services, Flows, and Salesforce records.

```mermaid
flowchart TB
    User["Buyer / Sales Representative"]

    subgraph UI["Presentation & Conversation Layer"]
        AF["Agentforce (Qaillo AiAuthoringBundle)"]
        LWC["LWC Workspace (7 Components + Qaillo_Workspace)"]
    end

    subgraph Agent["Qaillo Agent Orchestration"]
        Router["start_agent: agent_router"]
        SA1["Subagent: buyer_intelligence"]
        SA2["Subagent: property_intelligence"]
        SA3["Subagent: lead_interest_management"]
        SA4["Subagent: visit_management"]
        SA5["Subagent: engagement_management"]
    end

    subgraph Actions["Agentforce Actions (18 Wired Actions)"]
        ApexAct["9 Invocable Apex Actions"]
        FlowAct["9 Autolaunched Flow Actions"]
    end

    subgraph Logic["Business Logic & Automation Layer"]
        Ctrl["Apex UI Controllers"]
        Svc["Apex Services"]
        Flows["9 Qaillo_* Autolaunched Flows"]
    end

    subgraph Data["Salesforce Data & Security Boundary"]
        CMT["Qaillo_Scoring_Weight__mdt"]
        Obj["5 Qaillo Custom Objects"]
        Std["Lead, Contact, Account, Task"]
    end

    User --> AF
    User --> LWC
    AF --> Router
    Router --> SA1 & SA2 & SA3 & SA4 & SA5
    SA1 & SA2 & SA3 & SA4 & SA5 --> ApexAct
    SA3 & SA4 & SA5 --> FlowAct
    LWC --> Ctrl --> Svc
    ApexAct --> Svc
    FlowAct --> Flows --> Svc
    Svc --> CMT & Obj & Std
    Flows --> Obj & Std
```

*(Standalone Mermaid source: [qaillo-architecture.mmd](diagrams/qaillo-architecture.mmd))*

---

## 2. Layer Responsibilities

1. **Agentforce Layer (`force-app/main/default/aiAuthoringBundles/Qaillo/Qaillo.agent`):**
   - `agent_router` classifies intent and transitions to one of 5 specialized subagents while preserving 19 mutable conversation variables.
   - Enforces groundedness, confirmation before record changes, and separation of conversational responses from confirmed Salesforce operations.
2. **Agentforce Actions Layer (18 Wired Actions):**
   - **9 Invocable Apex Actions:** Read-only lookup, search, matching, comparison, property details, availability checking, buyer activity, journey summary, and sales rep daily briefing.
   - **9 Autolaunched Flow Actions:** Controlled record-creating and record-updating operations.
3. **Apex Business Intelligence Layer (`force-app/main/default/classes/`):**
   - `PropertySearchService`, `PropertyScoringService`, `PropertyMatchingService`, `PropertyComparisonService`, `BuyerProfileService`, `PropertyVisitService`.
   - Reads scoring weights dynamically from `Qaillo_Scoring_Weight__mdt`.
   - Enforces `with sharing`, `WITH USER_MODE`, `Security.stripInaccessible()`, bulkification, and typed DTOs.
4. **Salesforce Flow Automation Layer (`force-app/main/default/flows/`):**
   - 9 `Qaillo_*` autolaunched Flows handling input validation, DML, Fault paths, and structured `outSuccess` / `outMessage` / `outRecordId` / `outErrorCode` outputs.
   - Visit and interest Flows delegate complex conflict checks and duplicate detection to Apex.
5. **LWC Sales Workspace (`force-app/main/default/lwc/`):**
   - 7 SLDS components hosted in `Qaillo_Workspace` FlexiPage/Tab, backed by `QailloWorkspaceController` and `PropertyRecommendationController`.
6. **Salesforce Data & Security Layer:**
   - 5 custom objects + 4 standard CRM objects + 3 least-privilege Permission Sets (`Qaillo_Administrator`, `Qaillo_Sales_Representative`, `Qaillo_Agent_User`).
