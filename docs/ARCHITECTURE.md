# Qaillo Architecture (`v1.1.2`)

Qaillo is built on a layered Salesforce DX architecture (`API v68.0`) where conversational orchestration lives in Agentforce, business calculations and security-enforced queries live in Apex, and record-changing mutations run through confirmation-gated Autolaunched Flows.

---

## System Layers

```mermaid
flowchart LR
    subgraph Agentforce["Agentforce Layer (Qaillo.agent)"]
        R["agent_router"]
        S1["buyer_intelligence"]
        S2["property_intelligence"]
        S3["lead_interest_management"]
        S4["visit_management"]
        S5["engagement_management"]
        R --> S1 & S2 & S3 & S4 & S5
    end

    subgraph Automation["Flow & Invocable Layer"]
        F["13 Active Qaillo_* Autolaunched Flows"]
        I["Invocable Apex Actions & Flow Adapters"]
        F --> I
    end

    subgraph Services["Apex Business Intelligence Engine (57 Classes)"]
        PS["PropertySearchService"]
        PM["PropertyMatchingService"]
        PSC["PropertyScoringService"]
        PC["PropertyComparisonService"]
        BP["BuyerProfileService"]
        PV["PropertyVisitService"]
    end

    subgraph Storage["Salesforce Data & Security"]
        OBJ["Property__c, Buyer_Profile__c, Property_Interest__c, Property_Visit__c, Property_Feedback__c"]
        STD["Standard Lead, Contact, Account, Task"]
        CMT["Qaillo_Scoring_Weight__mdt (5 Records)"]
        SEC["3 Permission Sets + Qaillo_Agent_Readers + 4 Sharing Rules"]
    end

    Agentforce --> Automation
    Automation --> Services
    Services --> Storage
```

---

## Key Architectural Decisions

1. **Deterministic Scoring in Apex (`Qaillo_Scoring_Weight__mdt`):**
   - Budget (`30%`), Location (`25%`), Property Type (`20%`), Bedrooms (`15%`), Amenities (`10%`).
   - Strict maximum-budget exclusion and availability filtering (`Available` only) are enforced in Apex, never in LLM prompts.
2. **Server-Side Confirmation Gates (`isConfirmed`):**
   - Write Flows (`Qaillo_CreateLead`, `Qaillo_UpdateTask`, `Qaillo_CompletePropertyVisit`, `Qaillo_UpdateBuyerStatus`) and their Apex adapters reject unconfirmed calls with `CONFIRMATION_REQUIRED` before any DML runs.
3. **Timezone Normalization (`Asia/Kolkata`):**
   - `QailloGetPropertyVisitsAction` and `QailloSalesRepBriefingAction` compute `visitDateTimeIST` (`yyyy-MM-dd hh:mm a z` in `Asia/Kolkata`) directly in Apex while preserving underlying UTC `Datetime` fields.
4. **Standard Objects Preserved:**
   - Uses standard `Lead`, `Contact`, `Account`, and `Task` alongside the five Qaillo custom objects; no duplicate custom Lead/Contact objects or Data Cloud dependencies are used.
