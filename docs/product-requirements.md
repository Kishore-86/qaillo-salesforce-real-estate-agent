# Qaillo — Product Requirements Document (PRD)

**Product:** Qaillo — AI Real Estate Intelligence Agent  
**Release:** `v1.0.0` (Single Release)  
**Platform:** Salesforce Agentforce (Salesforce DX, Apex, SOQL, Flow, LWC)  
**Primary Development Environment:** Google Antigravity  

---

## 1. Product Overview

**Qaillo** is a Salesforce-native, AI-powered real estate intelligence assistant built on **Salesforce Agentforce**. It enables real estate businesses and sales teams to manage the complete buyer journey directly inside Salesforce—from capturing natural-language buyer requirements and ranking available property inventory to registering buyer interest, scheduling property visits, recording post-visit feedback, and creating follow-up tasks.

Unlike generic chatbots that only suggest next steps in conversation, Qaillo executes **actual Salesforce operations** through well-defined Agentforce actions backed by **Apex** and **Salesforce Flow**, while surfacing the same live Salesforce records in a **Lightning Web Component (LWC) Sales Workspace**.

---

## 2. Business Problem

Real estate sales teams face recurring operational bottlenecks:
1. **Fragmented Buyer Qualification**: Buyer requirements (budget, preferred localities, configuration, amenities, timeline) are captured inconsistently across calls and chats, leading to duplicate records or missed preferences.
2. **Manual Inventory Matching**: Sales representatives manually scan listings to match buyer constraints, resulting in inconsistent recommendations, missed matches, or accidentally pitching unavailable/over-budget properties.
3. **Scheduling & Follow-Up Friction**: Checking visit availability, avoiding double-bookings, rescheduling, logging post-visit feedback, and creating timely follow-up tasks require repetitive manual CRM updates.
4. **Lack of Grounded AI**: Unconstrained AI assistants risk hallucinating prices, availability, or confirmation of bookings that never occurred in the CRM.

---

## 3. Product Vision and Objective

**Product Objective:**  
Deliver a trustworthy, Salesforce-native AI Real Estate Intelligence Agent (`v1.0.0`) that automates and accelerates the end-to-end buyer journey using Salesforce as the single source of truth.

**Core Principles:**
- **Grounded in Salesforce Data**: Never invent property inventory, prices, amenities, availability, or appointment slots.
- **Deterministic Business Logic**: Complex search, scoring, comparison, and slot validation execute in Apex—not in natural-language prompts.
- **Controlled Record Mutations**: Every record-creating or record-modifying operation requires explicit user confirmation and reports success only after Salesforce confirms the operation.
- **Unified Workspace**: Agentforce and the LWC Sales Workspace operate on the exact same Salesforce objects and records.

---

## 4. Target Users and Responsibilities

| Persona / Role | Description | Primary Responsibilities in Qaillo |
|---|---|---|
| **Buyer (Prospective / Existing)** | Individual looking to purchase a property (represented by `Lead` or `Contact` + `Buyer_Profile__c`) | Expresses requirements in natural language; reviews ranked recommendations and comparisons; confirms interest registration, visit bookings, reschedules/cancellations, and shares visit feedback. |
| **Sales Representative** | Real estate agent or inside sales rep managing buyer pipelines and property visits | Uses Qaillo Agentforce and the LWC Sales Workspace to qualify buyers, review property matches, schedule/manage visits, log feedback, track follow-up `Task` items, and review daily briefings. |
| **Salesforce Administrator** | System administrator configuring and maintaining the Qaillo solution | Deploys metadata, assigns Permission Sets (for human users and the Agent User), loads/maintains `Property__c` inventory, configures scoring weight metadata, and activates/monitors the Qaillo Agentforce agent. |

---

## 5. Five Business Capabilities

Qaillo `v1.0.0` delivers exactly **five** core business capabilities:

### 5.1 Buyer Intelligence
- Understand buyer requirements expressed in natural language (budget, city, preferred locations, property type, bedrooms, amenities, purchase timeline).
- Identify missing required information and ask targeted clarifying questions.
- Retrieve existing buyer profiles (`Lead`, `Contact`, `Buyer_Profile__c`) before creating new records.
- Create or update `Buyer_Profile__c` preferences through authorized, confirmed Salesforce operations.

### 5.2 Property Intelligence
- Search available `Property__c` inventory in Salesforce using SOQL.
- Retrieve detailed property information.
- Filter properties by explicit buyer constraints (including strict maximum budget and availability).
- Calculate deterministic property matching scores in Apex using weighted criteria (Budget 30%, Location 25%, Property Type 20%, Bedrooms 15%, Amenities 10%).
- Rank property recommendations and return understandable matching reasons.
- Compare two or more selected properties side by side using actual Salesforce data.
- Clearly report when no suitable properties are available without inventing alternatives.

### 5.3 Lead Management
- Identify existing buyers across `Lead` and `Contact` records and link them to `Buyer_Profile__c`.
- Prevent unnecessary duplicate buyer profiles through lookup-first verification.
- Register buyer interest in specific properties (`Property_Interest__c`) after explicit confirmation.
- Retrieve and update `Property_Interest__c` status records.

### 5.4 Visit Management
- Check `Property_Visit__c` availability for a property and requested date/time without creating records.
- Present available visit slots.
- Schedule property visits (`Property_Visit__c`) after explicit confirmation and slot revalidation.
- Reschedule or cancel existing visits while preventing conflicting bookings and preserving historical records.

### 5.5 Engagement Intelligence
- Record buyer-provided property feedback (`Property_Feedback__c`) against the correct buyer, property, and visit.
- Create follow-up `Task` records with subject, due date, and owner after confirmation.
- Retrieve buyer activities and summarize the buyer journey (`Get Buyer Journey Summary`).
- Provide sales representatives with daily briefings (upcoming visits, overdue follow-ups, high-priority buyers).

---

## 6. Functional Requirements

| ID | Capability | Requirement Description | Related Workflows |
|---|---|---|---|
| `FR-001` | Buyer Intelligence | Extract structured buyer requirements (budget min/max, preferred city, preferred locations, property type, bedrooms, preferred amenities, purchase timeline) from natural-language input. | `WF-001`, `WF-003` |
| `FR-002` | Buyer Intelligence | Identify missing critical criteria (e.g., city or maximum budget) and prompt only for the missing details needed for the requested action. | `WF-001`, `WF-003` |
| `FR-003` | Buyer Intelligence | Search for an existing buyer (`Lead`, `Contact`, `Buyer_Profile__c`) by email, phone, or Salesforce ID before creating a new profile. | `WF-001`, `WF-002` |
| `FR-004` | Buyer Intelligence | Create a new `Buyer_Profile__c` or update an existing `Buyer_Profile__c` via Salesforce Flow only after explicit user confirmation. | `WF-001`, `WF-002` |
| `FR-005` | Property Intelligence | Search `Property__c` inventory via SOQL (`PropertySearchService`) filtering out unavailable properties and enforcing explicit maximum budget as a strict filter. | `WF-003` |
| `FR-006` | Property Intelligence | Retrieve full details of a specific `Property__c` record (`Get Property Details`) from Salesforce. | `WF-003`, `WF-004` |
| `FR-007` | Property Intelligence | Calculate deterministic property match scores (`PropertyScoringService` / `PropertyMatchingService`) using metadata-configurable weights (30% Budget, 25% Location, 20% Property Type, 15% Bedrooms, 10% Amenities) and rank results. | `WF-003` |
| `FR-008` | Property Intelligence | Provide clear, human-readable matching reasons for each recommended property; never treat missing property field values as positive matches. | `WF-003` |
| `FR-009` | Property Intelligence | Compare two or more `Property__c` records (`PropertyComparisonService`) on price, area, location, bedrooms, bathrooms, amenities, and availability using actual Salesforce data. | `WF-004` |
| `FR-010` | Property Intelligence | Return a clear, transparent no-result message when no properties satisfy strict criteria, without inventing properties, prices, or availability. | `WF-003` |
| `FR-011` | Lead Management | Associate `Buyer_Profile__c` with the appropriate `Lead` or `Contact` record and prevent duplicate profile creation when a unique match already exists. | `WF-001`, `WF-002` |
| `FR-012` | Lead Management | Register buyer interest in a `Property__c` (`Property_Interest__c`) via Flow only after confirming buyer identity, property eligibility, and explicit user approval. | `WF-005` |
| `FR-013` | Lead Management | Retrieve buyer property interests (`Get Buyer Activity`) and update `Property_Interest__c` status after explicit confirmation. | `WF-005`, `WF-008`, `WF-010` |
| `FR-014` | Visit Management | Check `Property_Visit__c` availability (`Check Visit Availability`) for a given property and requested date/time without creating any visit record. | `WF-006`, `WF-007` |
| `FR-015` | Visit Management | Schedule a `Property_Visit__c` via Flow after explicit confirmation, revalidating slot availability during booking to prevent double-booking/conflicts. | `WF-006` |
| `FR-016` | Visit Management | Reschedule an existing `Property_Visit__c` after verifying the target visit, revalidating the new slot, and obtaining explicit user confirmation. | `WF-007` |
| `FR-017` | Visit Management | Cancel an existing `Property_Visit__c` after explicit confirmation by updating status and recording cancellation reason while preserving the historical record. | `WF-007` |
| `FR-018` | Engagement Intelligence | Record buyer-provided feedback (`Property_Feedback__c`) linked to the correct buyer, property, and visit only after explicit confirmation; never fabricate feedback. | `WF-008` |
| `FR-019` | Engagement Intelligence | Create a standard Salesforce `Task` for follow-up with subject, due date, and owner after explicit confirmation. | `WF-006`, `WF-008`, `WF-009` |
| `FR-020` | Engagement Intelligence | Retrieve and summarize the buyer's complete Salesforce journey (`Property_Interest__c`, `Property_Visit__c`, `Property_Feedback__c`, `Task`) without modifying records. | `WF-010` |
| `FR-021` | Engagement Intelligence | Generate a Sales Representative daily briefing summarizing assigned buyers, upcoming visits, overdue follow-ups, and high-priority buyers. | `WF-011` |
| `FR-022` | Workspace UI | Provide an LWC Sales Workspace (`qailloDashboard` and child components) displaying inventory, buyer profiles, ranked recommendations, comparisons, visits, and activity timelines from live Salesforce data. | `WF-003`–`WF-011` |
| `FR-023` | Governance & Safety | Enforce confirmation checks in underlying Flows/Apex operations for all record-changing actions (profile create/update, interest register/update, visit schedule/reschedule/cancel, feedback, follow-up task). | `WF-001`–`WF-009` |
| `FR-024` | Governance & Safety | Report an operation as successful only after the Salesforce action returns a confirmed success status and record ID. | `WF-001`–`WF-011` |

---

## 7. User Stories

1. **US-001 (Buyer Discovery & Matching)**: *As a buyer*, I want to say `"I'm looking for a 2BHK apartment in Chennai under ₹60 lakhs, preferably near schools"`, so that Qaillo understands my constraints, finds available properties in Chennai under ₹60 lakhs, scores and ranks them, and explains why each fits.
2. **US-002 (Duplicate Prevention)**: *As a sales representative*, I want Qaillo to check for existing `Lead`, `Contact`, and `Buyer_Profile__c` records before creating a new profile, so that our CRM stays clean and free of duplicate buyers.
3. **US-003 (Property Comparison)**: *As a buyer*, I want to compare two shortlisted apartments side by side on price, area, location, bedrooms, and amenities, so that I can decide which one to visit.
4. **US-004 (Interest Registration)**: *As a buyer*, I want Qaillo to ask my confirmation before registering my interest in a property, so that my preferences are recorded accurately in Salesforce.
5. **US-005 (Visit Scheduling & Conflict Prevention)**: *As a buyer*, I want to check available visit slots and book a visit only after I confirm the date and time, so that I never get double-booked.
6. **US-006 (Visit Reschedule / Cancel)**: *As a sales representative*, I want to reschedule or cancel a confirmed visit with a recorded reason while keeping the historical visit record, so that audit history is preserved.
7. **US-007 (Feedback & Follow-Up)**: *As a sales representative*, I want Qaillo to record buyer-provided visit feedback and create a follow-up `Task` after confirmation, so that no post-visit action item is missed.
8. **US-008 (Sales Workspace & Daily Briefing)**: *As a sales representative*, I want an LWC dashboard and a daily briefing summarizing upcoming visits, overdue tasks, and high-priority buyers, so that I can prioritize my day efficiently.

---

## 8. Business Outcomes

- **Faster Lead-to-Visit Conversion**: Reduces manual search and scheduling overhead from minutes/hours to seconds within a single conversation.
- **Higher Recommendation Consistency**: Deterministic Apex scoring guarantees identical inputs produce identical, explainable rankings.
- **Clean CRM Data**: Lookup-first buyer resolution and confirmation-gated DML prevent duplicate profiles and accidental record creation.
- **Full Auditability**: Every interest, visit, feedback, and follow-up task is stored in standard and custom Salesforce objects.

---

## 9. Scope and Exclusions

### In Scope (`v1.0.0`)
- 5 Business Capabilities (Buyer Intelligence, Property Intelligence, Lead Management, Visit Management, Engagement Intelligence)
- 5 Custom Objects (`Property__c`, `Buyer_Profile__c`, `Property_Visit__c`, `Property_Feedback__c`, `Property_Interest__c`) + 4 Standard Objects (`Lead`, `Contact`, `Account`, `Task`)
- Agentforce Agent (`Qaillo`) with 5 focused subagents and typed Apex/Flow actions
- Apex Search, Scoring, Matching, Comparison, Buyer, and Visit Services + Test Classes
- Autolaunched Flows (`Qaillo_*`) for record-changing business processes
- LWC Sales Workspace (`qailloDashboard` and supporting components)

### Out of Scope (`v1.0.0`)
- Payment gateway integration
- Loan and mortgage processing
- External real estate portal integration
- Property valuation predictions
- Property ownership legal verification
- WhatsApp or external messaging integration
- Dynamic schema mapping engine
- Additional independent products or versions
- Unnecessary Data Cloud dependency
- Unnecessary external APIs

---

## 10. Product Success Criteria

Qaillo `v1.0.0` is successful when:
1. All 5 capabilities and 11 business workflows (`WF-001`–`WF-011`) execute end-to-end against real Salesforce records.
2. All Apex services achieve high test coverage with positive, negative, bulk, boundary, and security tests passing.
3. All record-changing Flows validate inputs, enforce confirmation, and handle faults cleanly.
4. Agentforce accurately routes intents across all 5 subagents, never invents inventory or scores, and enforces confirmation before DML.
5. The LWC Sales Workspace renders live Salesforce data with proper CRUD/FLS security.
6. The complete solution deploys cleanly to a test org via Salesforce CLI with documented setup and security guides.
