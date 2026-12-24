# Qaillo — Technical Architecture

**Release:** `v1.0.0`  
**Platform:** Salesforce Platform (Salesforce DX API v68.0)  

---

## 1. Architecture Overview

Qaillo is a **100% Salesforce-native** application that unifies conversational AI orchestration (**Agentforce**), deterministic business intelligence (**Apex** & **SOQL**), declarative process automation (**Salesforce Flow**), and an interactive sales workspace (**Lightning Web Components**), all backed by a single **Salesforce Data Model**.

```mermaid
flowchart TB
    subgraph Channels["User Channels"]
        U1["Buyer or Sales Rep (Agentforce Chat)"]
        U2["Sales Rep (Lightning Experience LWC)"]
    end

    subgraph Agentforce["Agentforce Orchestration Layer"]
        MAIN["Qaillo Main Agent"]
        SA1["Buyer Intelligence Subagent"]
        SA2["Property Intelligence Subagent"]
        SA3["Lead Management Subagent"]
        SA4["Visit Management Subagent"]
        SA5["Engagement Intelligence Subagent"]
        MAIN --> SA1
        MAIN --> SA2
        MAIN --> SA3
        MAIN --> SA4
        MAIN --> SA5
    end

    subgraph Logic["Business Logic and Automation Layer"]
        APEX["Apex Services (Search, Match, Score, Compare, Visit Validation, LWC Controller)"]
        FLOW["Salesforce Flows (Qaillo_* Autolaunched Flows for DML and Tasks)"]
    end

    subgraph Data["Salesforce Data and Security Layer"]
        DB["Custom Objects (Property__c, Buyer_Profile__c, Property_Visit__c, Property_Feedback__c, Property_Interest__c)"]
        STD["Standard Objects (Lead, Contact, Account, Task)"]
        SEC["Sharing Rules, CRUD/FLS, Permission Sets, Scoring Weight Metadata"]
    end

    U1 --> MAIN
    U2 --> APEX
    SA1 --> APEX
    SA1 --> FLOW
    SA2 --> APEX
    SA3 --> APEX
    SA3 --> FLOW
    SA4 --> APEX
    SA4 --> FLOW
    SA5 --> APEX
    SA5 --> FLOW
    FLOW --> APEX
    APEX --> DB
    APEX --> STD
    FLOW --> DB
    FLOW --> STD
    DB --- SEC
    STD --- SEC
```

---

## 2. Approved Technology Stack

| Layer | Technology | Approved Usage |
|---|---|---|
| **AI Orchestration** | Salesforce Agentforce | Intent classification, context management, subagent routing, action invocation, grounded response generation |
| **Business Intelligence** | Apex | Property search, weighted scoring, matching, comparison, buyer lookup, visit slot validation, LWC controllers |
| **Data Retrieval** | SOQL | Bulk-safe, bind-variable queries with `WITH USER_MODE` |
| **Process Automation** | Salesforce Flow | Autolaunched record-changing flows (`Qaillo_*`) for buyer profiles, interests, visits, feedback, and follow-up tasks |
| **User Interface** | Lightning Web Components (LWC) | Sales workspace (`qailloDashboard` and child components) using Lightning Design System (SLDS) |
| **Project & Deployment** | Salesforce DX & Salesforce CLI (`sf`) | Source-driven metadata management, validation, testing, and org deployment |
| **IDE & AI Engineering** | Google Antigravity | Specification-driven, phased development and verification |

---

## 3. Component Responsibilities

### 3.1 Agentforce Orchestration Layer
- **Qaillo Main Agent**: Understands user intent, maintains conversation variables, enforces global guardrails (no hallucination, confirmation before DML), and routes requests to the 5 focused subagents:
  1. **Buyer Intelligence**: Extracts buyer criteria, identifies missing details, triggers buyer lookup, and confirms profile creation/updates.
  2. **Property Intelligence**: Orchestrates property search, deterministic matching/scoring, detail retrieval, and side-by-side comparison.
  3. **Lead Management**: Disambiguates `Lead`/`Contact`/`Buyer_Profile__c` records and manages `Property_Interest__c` registration and status updates.
  4. **Visit Management**: Checks `Property_Visit__c` availability and orchestrates confirmed scheduling, rescheduling, and cancellation.
  5. **Engagement Intelligence**: Records `Property_Feedback__c`, creates follow-up `Task` records, and generates buyer journey summaries and daily briefings.

### 3.2 Apex Services
Planned service classes under `force-app/main/default/classes/`:

| Class | Primary Responsibility |
|---|---|
| `PropertySearchService` | Bulk-safe SOQL retrieval of available `Property__c` records with strict budget/availability filtering |
| `PropertyScoringService` | Deterministic weighted scoring engine reading configurable metadata weights |
| `PropertyMatchingService` | Combines search results and scoring to produce ranked recommendations with human-readable reasons |
| `PropertyComparisonService` | Side-by-side comparison of 2+ `Property__c` records using actual Salesforce fields |
| `BuyerProfileService` | Lookup and validation of `Buyer_Profile__c`, `Lead`, and `Contact` records |
| `PropertyVisitService` | Visit availability calculation, conflict detection, and slot revalidation |
| `PropertyRecommendationController` | `@AuraEnabled` controller serving LWC workspace components (recommendations, dashboard metrics, visits, timeline) |
| Supporting Classes | Typed Input/Output DTOs (`@InvocableVariable` / `@AuraEnabled`), custom exceptions, and reusable query selectors |

#### Property Scoring & Matching Algorithm (`PropertyScoringService`)
- **Weights** (configurable via Custom Metadata Type, e.g., `Qaillo_Scoring_Weight__mdt`, defaulting to):
  - Budget compatibility: **30%**
  - Location compatibility: **25%**
  - Property type: **20%**
  - Bedroom requirements: **15%**
  - Amenities: **10%**
  - **Total: 100%**
- **Deterministic Rules**:
  1. **Strict Availability Gate**: Properties where `Availability_Status__c != 'Available'` are excluded prior to scoring.
  2. **Strict Max Budget Gate**: When `Budget_Max__c` is specified, properties with `Price__c > Budget_Max__c` are excluded from strict-budget results.
  3. **Missing-Data Rule**: A null/blank property attribute contributes **0** points for that criterion (never treated as a positive match) and is noted in the explanation.
  4. **Boundary Cases**:
     - `Price__c == Budget_Max__c` is treated as within budget (100% of budget weight if within min/max range, or scaled by proximity to target).
     - Zero matching properties returns an empty ranked list with an explicit reason—never fallback-invented properties.
  5. **Explainability**: Every scored property returns structured matching reasons (e.g., `"Within ₹60L budget (₹56L)"`, `"2BHK matches requirement"`, `"Near Schools amenity matched"`).

### 3.3 Salesforce Flow Automation
Autolaunched Flows (`Qaillo_*`) execute record-changing operations:
- `Qaillo_CreateBuyerProfile`
- `Qaillo_UpdateBuyerProfile`
- `Qaillo_RegisterPropertyInterest`
- `Qaillo_SchedulePropertyVisit` (calls `PropertyVisitService` to revalidate slot before DML)
- `Qaillo_ReschedulePropertyVisit` (calls `PropertyVisitService` to revalidate new slot before DML)
- `Qaillo_CancelPropertyVisit`
- `Qaillo_RecordPropertyFeedback`
- `Qaillo_CreateFollowUpTask`

Each Flow enforces:
- Defined input/output variables (including an explicit `isConfirmed` Boolean gate).
- Input validation before DML.
- Fault paths returning structured error messages without exposing raw internal stack traces.

### 3.4 LWC Sales Workspace
Components under `force-app/main/default/lwc/`:
- `qailloDashboard`: Main sales workspace container (KPIs: available properties, registered buyers, upcoming visits, pending follow-ups, high-priority buyers).
- `propertyInventory`: Filterable property inventory view.
- `propertyRecommendations`: Ranked property recommendations with Apex match scores and reasons.
- `buyerOverview`: Buyer profile and preference management.
- `propertyComparison`: Side-by-side property comparison table.
- `propertyVisitManager`: Upcoming and completed visit management.
- `buyerActivityTimeline`: Chronological view of interests, visits, feedback, and tasks.

All LWC components use SLDS, loading/empty/error states, accessible labels, and share the exact same Salesforce records used by Agentforce.

---

## 4. Security Architecture

| Security Control | Implementation Approach | Requirement ID |
|---|---|---|
| **Record-Level Sharing** | All Apex service/controller classes declared `with sharing`; OWD and Sharing Rules respected. | `SEC-001` |
| **CRUD & FLS Enforcement** | SOQL uses `WITH USER_MODE`; DML/reads use `Security.stripInaccessible` or explicit `Schema.DescribeSObjectResult` / `DescribeFieldResult` checks. | `SEC-002` |
| **Least-Privilege Permission Sets** | Separate Permission Sets for **Sales Representatives / Admins** and the **Agentforce Agent User** granting explicit access to the 5 custom objects, standard objects, Apex classes, and Flows. | `SEC-003` |
| **Confirmation Gate in Logic** | Record-changing Flows/Apex require `isConfirmed == true` and reject unconfirmed calls even if an LLM attempts to invoke them prematurely. | `SEC-004` |
| **Buyer Identity Protection** | `Find Buyer Profile` requires explicit identifier (email, phone, or ID) and never exposes unverified buyer PII. | `SEC-005` |
| **SOQL Injection Prevention** | Strict use of static SOQL or bound variables; no unescaped string concatenation. | `SEC-006` |
| **No Hardcoded IDs** | Zero hardcoded Salesforce record IDs in Apex, Flow, or LWC. | `SEC-007` |

---

## 5. Error-Handling Strategy

1. **Apex**: Custom exception hierarchy (e.g., `QailloException` / `QailloValidationException`) caught at `@InvocableMethod` and `@AuraEnabled` boundaries. Invocable actions return structured `isSuccess` + `errorMessage` DTO fields rather than throwing unhandled faults where graceful agent recovery is needed; LWC controllers throw `AuraHandledException` with user-safe messages.
2. **Flow**: Every DML element includes a **Fault Path** that sets `isSuccess = false` and populates `errorMessage`.
3. **Agentforce**: Instructions require Qaillo to explain action failures transparently and never claim an operation succeeded unless `isSuccess == true` is returned.

---

## 6. Testing & Deployment Strategy

- **Apex Unit Tests**: `@IsTest` classes for every service and controller covering positive, negative, bulk (200+ records), boundary, no-result, and `System.runAs()` security/FLS scenarios.
- **Flow Testing**: Independent execution tests for all 8 `Qaillo_*` Flows (valid, invalid, unconfirmed, and fault paths).
- **LWC Jest Tests**: `sfdx-lwc-jest` unit tests for all workspace components.
- **Agentforce Testing**: Intent routing, action selection, missing-info prompting, context retention, confirmation enforcement, and no-hallucination verification in sandbox before activation.
- **Deployment**: Source-driven Salesforce DX deployment (`sf project deploy start`) validated against a clean test org with documented setup and permission assignment steps.

---

## 7. Architectural Decisions & Restrictions

- **No External Dependencies**: No Data Cloud, external real estate portals, payment gateways, or third-party APIs in `v1.0.0`.
- **No Duplicate Standard Objects**: Uses standard `Lead`, `Contact`, `Account`, and `Task`.
- **No Dynamic Schema Mapping Engine**: Uses the single fixed 5-custom-object + 4-standard-object data model.
- **No Logic-in-Prompt Anti-Pattern**: Scoring, filtering, and slot conflict detection live in Apex, not in natural-language agent instructions.
