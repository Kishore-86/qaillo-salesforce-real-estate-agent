# Qaillo — Business Workflows

This document defines the **11 end-to-end business workflows** (`WF-001`–`WF-011`) for Qaillo `v1.0.0`, mapping each workflow to Agentforce, Apex, Flow, Salesforce records, confirmation gates, and acceptance criteria.

---

## Reference End-to-End Scenario

Throughout these workflows, the canonical buyer scenario is:
> **Buyer:** *"I'm looking for a 2BHK apartment in Chennai under ₹60 lakhs, preferably near schools."*

---

## Master Workflow Index

| Workflow ID | Name | Primary Subagent(s) | Confirmation Required? | Functional Requirements |
|---|---|---|---|---|
| `WF-001` | New buyer discovery | Buyer Intelligence, Lead Management, Property Intelligence | Yes (before creating `Buyer_Profile__c`) | `FR-001`–`FR-004`, `FR-011`, `FR-023`, `FR-024` |
| `WF-002` | Existing buyer property discovery | Buyer Intelligence, Property Intelligence | Yes (only if updating `Buyer_Profile__c`) | `FR-003`, `FR-004`, `FR-005`, `FR-007` |
| `WF-003` | Property search and recommendations | Property Intelligence | No (read-only) | `FR-005`–`FR-008`, `FR-010`, `FR-024` |
| `WF-004` | Property comparison | Property Intelligence | No (read-only) | `FR-006`, `FR-009`, `FR-010` |
| `WF-005` | Property interest registration | Lead Management | Yes | `FR-012`, `FR-013`, `FR-023`, `FR-024` |
| `WF-006` | Property visit scheduling | Visit Management, Engagement Intelligence | Yes (for booking & task) | `FR-014`, `FR-015`, `FR-019`, `FR-023`, `FR-024` |
| `WF-007` | Visit rescheduling and cancellation | Visit Management | Yes | `FR-014`, `FR-016`, `FR-017`, `FR-023`, `FR-024` |
| `WF-008` | Post-visit feedback | Engagement Intelligence, Lead Management | Yes | `FR-013`, `FR-018`, `FR-019`, `FR-023`, `FR-024` |
| `WF-009` | Follow-up task creation | Engagement Intelligence | Yes | `FR-019`, `FR-023`, `FR-024` |
| `WF-010` | Buyer journey summary | Engagement Intelligence | No (read-only) | `FR-013`, `FR-020` |
| `WF-011` | Sales representative daily briefing | Engagement Intelligence | No (read-only) | `FR-021` |

---

## Core End-to-End Buyer Journey Flowchart

```mermaid
flowchart TD
    A["Buyer Request: 2BHK in Chennai under 60L near schools"] --> B["Extract Requirements and Check Missing Info"]
    B --> C{"Existing Buyer Identified?"}
    C -- "No" --> D["Ask Confirmation to Create Buyer_Profile__c"]
    C -- "Yes" --> E["Retrieve Existing Preferences"]
    D -- "Confirmed" --> F["Flow: Qaillo_CreateBuyerProfile"]
    E --> G{"Use or Update Preferences?"}
    G -- "Update Confirmed" --> H["Flow: Qaillo_UpdateBuyerProfile"]
    G -- "Use Existing" --> I["Apex: Search Available Properties"]
    F --> I
    H --> I
    I --> J["Apex: Match and Score Properties"]
    J --> K{"Matches Found?"}
    K -- "No" --> L["Report No Matching Inventory Clearly"]
    K -- "Yes" --> M["Present Ranked Properties and Reasons"]
    M --> N{"Compare or Register Interest?"}
    N -- "Compare" --> O["Apex: Compare Properties"]
    N -- "Register Interest Confirmed" --> P["Flow: Qaillo_RegisterPropertyInterest"]
    P --> Q["Check Visit Availability"]
    Q --> R{"Confirm Visit Slot?"}
    R -- "Confirmed" --> S["Flow: Qaillo_SchedulePropertyVisit"]
    S --> T["Summarize Completed Salesforce Operations"]
```

---

## Detailed Workflow Specifications

### WF-001: New Buyer Discovery
- **Trigger**: A new buyer or sales rep initiates a property inquiry with requirements (e.g., *"I'm looking for a 2BHK apartment in Chennai under ₹60 lakhs, preferably near schools"*).
- **Actor**: Buyer or Sales Representative.
- **Preconditions**: User has access to Qaillo Agentforce; no confirmed existing `Buyer_Profile__c` is in context.
- **Input Information**: Natural-language requirements + buyer identifier (name, email, or phone when registering).
- **Step-by-Step Process**:
  1. Qaillo extracts budget (`max = 60,00,000`), city (`Chennai`), property type (`Apartment`), bedrooms (`2`), and amenity preference (`Near Schools`).
  2. Qaillo identifies any missing critical details (e.g., buyer contact info for profile creation).
  3. Qaillo invokes `Find Buyer Profile` using supplied email/phone to verify no duplicate exists.
  4. If no match exists, Qaillo summarizes the proposed profile details and asks for explicit confirmation to create `Buyer_Profile__c`.
  5. Upon confirmation, Qaillo invokes `Create Buyer Profile` Flow (`Qaillo_CreateBuyerProfile`).
  6. Qaillo stores the returned `Buyer_Profile__c` ID in conversation context and proceeds to `WF-003`.
- **Agentforce Involvement**: Buyer Intelligence subagent orchestrates extraction, lookup, confirmation prompt, and creation.
- **Apex Involvement**: `BuyerProfileService` (via `Find Buyer Profile` action) searches `Lead`, `Contact`, and `Buyer_Profile__c`.
- **Flow Involvement**: `Qaillo_CreateBuyerProfile` validates inputs, checks confirmation flag, creates `Buyer_Profile__c` (and `Lead` if needed), and returns the record ID.
- **Salesforce Records Involved**: `Lead` (optional/linked), `Buyer_Profile__c`.
- **Expected Output**: Created `Buyer_Profile__c` ID and confirmation summary, followed by property search.
- **Error Scenarios**: Duplicate email/phone found (stop creation, present match ambiguity/existing profile); missing required identity fields; Flow fault/FLS error.
- **Confirmation Requirements**: **Required** before `Qaillo_CreateBuyerProfile`.
- **Acceptance Criteria**: `AC-001`, `AC-002`, `AC-003`, `AC-004`.

---

### WF-002: Existing Buyer Property Discovery
- **Trigger**: An existing buyer (or sales rep on their behalf) returns to search for properties.
- **Actor**: Buyer or Sales Representative.
- **Preconditions**: Buyer provides email, phone, or buyer ID.
- **Input Information**: Buyer identifier; optional updated requirements.
- **Step-by-Step Process**:
  1. Qaillo invokes `Find Buyer Profile` with the buyer identifier.
  2. Qaillo retrieves existing `Buyer_Profile__c` preferences (budget, city, locations, property type, bedrooms, amenities).
  3. Qaillo asks whether the buyer wants to use the saved preferences or update them.
  4. If updates are requested, Qaillo summarizes changes, obtains explicit confirmation, and invokes `Qaillo_UpdateBuyerProfile`.
  5. Qaillo proceeds to `WF-003` using the active preferences.
- **Agentforce Involvement**: Buyer Intelligence subagent.
- **Apex Involvement**: `BuyerProfileService` retrieves and validates buyer profile.
- **Flow Involvement**: `Qaillo_UpdateBuyerProfile` (only if preferences change).
- **Salesforce Records Involved**: `Lead` or `Contact`, `Buyer_Profile__c`.
- **Expected Output**: Confirmed active preferences and ranked property recommendations.
- **Error Scenarios**: No matching buyer found; multiple ambiguous matches (ask for disambiguating detail); unauthorized record access.
- **Confirmation Requirements**: **Not required** for authorized lookup; **Required** before `Qaillo_UpdateBuyerProfile`.
- **Acceptance Criteria**: `AC-003`, `AC-004`, `AC-015`.

---

### WF-003: Property Search and Recommendations
- **Trigger**: Buyer or sales rep asks to find/recommend properties based on criteria.
- **Actor**: Buyer or Sales Representative.
- **Preconditions**: At least core search criteria (e.g., city and/or budget) are provided or retrieved from `Buyer_Profile__c`.
- **Input Information**: City, max/min budget, preferred locations, property type, bedrooms, amenities.
- **Step-by-Step Process**:
  1. Property Intelligence subagent validates that required search inputs are present; asks for missing criteria if needed.
  2. Invokes `Search Available Properties` (`PropertySearchService`) to query `Property__c` where availability is `Available` and price ≤ strict max budget.
  3. Invokes `Match Properties` (`PropertyMatchingService` + `PropertyScoringService`) to compute weighted scores (30% Budget, 25% Location, 20% Type, 15% Bedrooms, 10% Amenities).
  4. Receives ranked properties with deterministic scores and matching reasons.
  5. Presents ranked recommendations with actual Salesforce prices, locations, features, scores, and explanations.
- **Agentforce Involvement**: Property Intelligence subagent.
- **Apex Involvement**: `PropertySearchService`, `PropertyMatchingService`, `PropertyScoringService`.
- **Flow Involvement**: None (read-only).
- **Salesforce Records Involved**: `Property__c`, `Buyer_Profile__c` (read), Scoring Weight Custom Metadata.
- **Expected Output**: Ranked list of matching `Property__c` records with scores and reasons, or a clear no-result explanation.
- **Error Scenarios**: Zero matching properties (report clearly without inventing alternatives); invalid negative budget; missing `Property__c` read permission.
- **Confirmation Requirements**: **None** (read-only).
- **Acceptance Criteria**: `AC-005`, `AC-006`, `AC-007`, `AC-008`, `AC-010`.

---

### WF-004: Property Comparison
- **Trigger**: Buyer or sales rep asks to compare two or more shortlisted properties.
- **Actor**: Buyer or Sales Representative.
- **Preconditions**: At least two valid `Property__c` IDs (from search results or explicit selection).
- **Input Information**: Two or more `Property__c` IDs.
- **Step-by-Step Process**:
  1. Property Intelligence subagent identifies the selected `Property__c` IDs from context or user input.
  2. Invokes `Compare Properties` (`PropertyComparisonService`).
  3. Presents a structured comparison (price, city, location, area, bedrooms, bathrooms, amenities, availability) highlighting key differences.
  4. Offers next steps (e.g., register interest or check visit availability).
- **Agentforce Involvement**: Property Intelligence subagent.
- **Apex Involvement**: `PropertyComparisonService`.
- **Flow Involvement**: None (read-only).
- **Salesforce Records Involved**: `Property__c`.
- **Expected Output**: Side-by-side comparison grounded in Salesforce data (missing fields explicitly noted, never inferred).
- **Error Scenarios**: Fewer than 2 valid properties supplied; invalid/inaccessible property ID.
- **Confirmation Requirements**: **None** (read-only).
- **Acceptance Criteria**: `AC-009`, `AC-010`.

---

### WF-005: Property Interest Registration
- **Trigger**: Buyer expresses interest in a specific property or accepts Qaillo's offer to register interest.
- **Actor**: Buyer or Sales Representative.
- **Preconditions**: Identified buyer (`Buyer_Profile__c`) and valid `Property__c` ID.
- **Input Information**: `Buyer_Profile__c` ID, `Property__c` ID, optional match score and initial status.
- **Step-by-Step Process**:
  1. Lead Management subagent verifies both buyer and property exist in context.
  2. Qaillo summarizes the property and buyer details and asks for explicit confirmation to register interest.
  3. Upon confirmation, Qaillo invokes `Register Property Interest` Flow (`Qaillo_RegisterPropertyInterest`).
  4. Flow validates property eligibility, checks for existing duplicate interest, creates `Property_Interest__c`, and returns the record ID.
  5. Qaillo reports the confirmed `Property_Interest__c` ID and offers visit scheduling.
- **Agentforce Involvement**: Lead Management subagent.
- **Apex Involvement**: Optional validation helper if needed for duplicate/eligibility check.
- **Flow Involvement**: `Qaillo_RegisterPropertyInterest`.
- **Salesforce Records Involved**: `Buyer_Profile__c`, `Property__c`, `Property_Interest__c`.
- **Expected Output**: Created `Property_Interest__c` record ID and status.
- **Error Scenarios**: Unconfirmed request (blocked); unavailable property; duplicate interest already exists; missing buyer/property ID.
- **Confirmation Requirements**: **Required**.
- **Acceptance Criteria**: `AC-011`, `AC-012`, `AC-023`, `AC-024`.

---

### WF-006: Property Visit Scheduling
- **Trigger**: Buyer or sales rep requests to visit a property.
- **Actor**: Buyer or Sales Representative.
- **Preconditions**: Identified buyer (`Buyer_Profile__c`), valid `Property__c`, and requested date/time.
- **Input Information**: `Buyer_Profile__c` ID, `Property__c` ID, requested visit date/time, optional notes.
- **Step-by-Step Process**:
  1. Visit Management subagent verifies buyer and property IDs.
  2. Invokes `Check Visit Availability` (`PropertyVisitService`) for the requested date/time.
  3. Presents available slot(s) or explains why the requested slot is unavailable.
  4. Asks the user for explicit confirmation of the property, date, and time slot.
  5. Upon confirmation, invokes `Schedule Property Visit` Flow (`Qaillo_SchedulePropertyVisit`), which revalidates slot availability via Apex before inserting `Property_Visit__c`.
  6. Optionally offers to create a follow-up `Task` (`WF-009`).
  7. Summarizes the confirmed `Property_Visit__c` ID, date/time, and status.
- **Agentforce Involvement**: Visit Management subagent.
- **Apex Involvement**: `PropertyVisitService` (availability & conflict check).
- **Flow Involvement**: `Qaillo_SchedulePropertyVisit`.
- **Salesforce Records Involved**: `Property_Visit__c`, `Property__c`, `Buyer_Profile__c`.
- **Expected Output**: Confirmed `Property_Visit__c` ID, scheduled date/time, and assigned representative.
- **Error Scenarios**: Slot conflict / past date / unavailable property; user declines confirmation; Flow fault.
- **Confirmation Requirements**: **None** for `Check Visit Availability`; **Required** for `Schedule Property Visit`.
- **Acceptance Criteria**: `AC-013`, `AC-014`, `AC-015`, `AC-023`, `AC-024`.

```mermaid
sequenceDiagram
    actor User
    participant Agent as "Qaillo (Visit Subagent)"
    participant Apex as "PropertyVisitService (Apex)"
    participant Flow as "Qaillo_SchedulePropertyVisit (Flow)"
    participant SF as "Salesforce DB"

    User->>Agent: "Book a visit for Property X tomorrow at 11 AM"
    Agent->>Apex: Check Visit Availability (PropertyId, DateTime)
    Apex->>SF: Query existing Property_Visit__c conflicts
    SF-->>Apex: No conflict
    Apex-->>Agent: Slot Available (11:00 AM)
    Agent-->>User: "11:00 AM is available. Confirm booking?"
    User->>Agent: "Yes, confirm"
    Agent->>Flow: Schedule Property Visit (isConfirmed=true)
    Flow->>Apex: Revalidate slot availability
    Apex-->>Flow: Valid
    Flow->>SF: Insert Property_Visit__c
    SF-->>Flow: Visit Id + Status = Scheduled
    Flow-->>Agent: Success (Visit Id)
    Agent-->>User: "Visit confirmed (ID: ...)"
```

---

### WF-007: Visit Rescheduling and Cancellation
- **Trigger**: Buyer or sales rep requests to change the time of or cancel an existing visit.
- **Actor**: Buyer or Sales Representative.
- **Preconditions**: Existing `Property_Visit__c` record identified.
- **Input Information**: `Property_Visit__c` ID, new requested date/time (for reschedule) OR cancellation reason (for cancel).
- **Step-by-Step Process**:
  1. Visit Management subagent locates and verifies the target `Property_Visit__c` record.
  2. **If Rescheduling**:
     - Invokes `Check Visit Availability` for the new slot.
     - Asks explicit confirmation for the new date/time.
     - Invokes `Qaillo_ReschedulePropertyVisit` (revalidates slot, updates visit date/time and status).
  3. **If Cancelling**:
     - Asks explicit confirmation to cancel the identified visit and captures cancellation reason.
     - Invokes `Qaillo_CancelPropertyVisit` (updates status to `Cancelled`, records reason, preserves historical record).
  4. Reports the updated `Property_Visit__c` details from Salesforce.
- **Agentforce Involvement**: Visit Management subagent.
- **Apex Involvement**: `PropertyVisitService` (slot revalidation for reschedule).
- **Flow Involvement**: `Qaillo_ReschedulePropertyVisit`, `Qaillo_CancelPropertyVisit`.
- **Salesforce Records Involved**: `Property_Visit__c`.
- **Expected Output**: Updated `Property_Visit__c` ID, new slot or `Cancelled` status.
- **Error Scenarios**: Visit not found or already completed/cancelled; new slot conflicts; missing confirmation.
- **Confirmation Requirements**: **Required**.
- **Acceptance Criteria**: `AC-016`, `AC-017`, `AC-023`, `AC-024`.

---

### WF-008: Post-Visit Feedback
- **Trigger**: Buyer or sales rep provides feedback after a property visit.
- **Actor**: Buyer or Sales Representative.
- **Preconditions**: Identified `Property_Visit__c` (and associated `Buyer_Profile__c` and `Property__c`).
- **Input Information**: `Property_Visit__c` ID, rating, buyer comments, interest level, next action.
- **Step-by-Step Process**:
  1. Engagement Intelligence subagent verifies the visit, buyer, and property.
  2. Summarizes the buyer-provided rating, comments, and interest level and asks for explicit confirmation to save.
  3. Upon confirmation, invokes `Qaillo_RecordPropertyFeedback` to create `Property_Feedback__c`.
  4. If the buyer's interest status should be updated, confirms and invokes `Update Property Interest`.
  5. Offers to create a follow-up `Task` (`WF-009`).
- **Agentforce Involvement**: Engagement Intelligence subagent (and Lead Management if interest status updates).
- **Apex Involvement**: Validation/retrieval helpers as needed.
- **Flow Involvement**: `Qaillo_RecordPropertyFeedback`, optional `Update Property Interest`.
- **Salesforce Records Involved**: `Property_Visit__c`, `Property_Feedback__c`, `Property_Interest__c`.
- **Expected Output**: Saved `Property_Feedback__c` ID and summarized next steps.
- **Error Scenarios**: Visit not eligible/not found; missing rating; unconfirmed save attempt.
- **Confirmation Requirements**: **Required**.
- **Acceptance Criteria**: `AC-018`, `AC-023`, `AC-024`.

---

### WF-009: Follow-Up Task Creation
- **Trigger**: User requests a follow-up reminder, or a visit/feedback workflow concludes with an agreed next action.
- **Actor**: Sales Representative or Buyer (via Sales Rep / Agent).
- **Preconditions**: Identified buyer (`Lead`/`Contact` + `Buyer_Profile__c`) and required task details (subject, due date, owner).
- **Input Information**: Buyer ID, subject, due date, owner ID (or current user), optional related `Property__c` or `Property_Visit__c` ID.
- **Step-by-Step Process**:
  1. Engagement Intelligence subagent checks for required task fields (subject, due date, owner) and prompts for any missing values.
  2. Summarizes the task details and asks for explicit confirmation.
  3. Upon confirmation, invokes `Qaillo_CreateFollowUpTask`.
  4. Returns the created `Task` ID and status.
- **Agentforce Involvement**: Engagement Intelligence subagent.
- **Apex Involvement**: None required (or lightweight validation).
- **Flow Involvement**: `Qaillo_CreateFollowUpTask`.
- **Salesforce Records Involved**: `Task`, `Lead`/`Contact`, `Buyer_Profile__c`.
- **Expected Output**: Created `Task` ID, subject, due date, and owner.
- **Error Scenarios**: Past/invalid due date; missing owner or subject; insufficient `Task` create permission.
- **Confirmation Requirements**: **Required**.
- **Acceptance Criteria**: `AC-019`, `AC-023`, `AC-024`.

---

### WF-010: Buyer Journey Summary
- **Trigger**: Sales representative or authorized user asks for a buyer's current status and history.
- **Actor**: Sales Representative.
- **Preconditions**: Identified `Buyer_Profile__c` (or `Lead`/`Contact`).
- **Input Information**: Buyer ID / `Buyer_Profile__c` ID.
- **Step-by-Step Process**:
  1. Engagement Intelligence subagent invokes `Get Buyer Journey Summary` (Apex).
  2. Apex queries `Buyer_Profile__c`, `Property_Interest__c`, `Property_Visit__c`, `Property_Feedback__c`, and `Task` records using `WITH USER_MODE`.
  3. Qaillo presents a structured summary grounded strictly in returned records and highlights pending next steps.
- **Agentforce Involvement**: Engagement Intelligence subagent.
- **Apex Involvement**: Journey summary service / `Get Buyer Activity`.
- **Flow Involvement**: None (read-only).
- **Salesforce Records Involved**: `Buyer_Profile__c`, `Property_Interest__c`, `Property_Visit__c`, `Property_Feedback__c`, `Task`.
- **Expected Output**: Grounded chronological summary of buyer activity and open tasks.
- **Error Scenarios**: Buyer not found; user lacks access to buyer records.
- **Confirmation Requirements**: **None** (read-only).
- **Acceptance Criteria**: `AC-020`.

---

### WF-011: Sales Representative Daily Briefing
- **Trigger**: Sales representative asks for their daily briefing or opens the LWC workspace.
- **Actor**: Sales Representative.
- **Preconditions**: Authenticated Sales Representative user.
- **Input Information**: Current user ID (resolved from Salesforce session context, never hardcoded).
- **Step-by-Step Process**:
  1. Engagement Intelligence subagent (or LWC controller) queries the representative's assigned buyers, upcoming `Property_Visit__c` records, overdue/due-today `Task` items, and high-priority buyers (e.g., high match score + active interest + near-term purchase timeline).
  2. Presents a prioritized action summary without modifying any records.
- **Agentforce Involvement**: Engagement Intelligence subagent.
- **Apex Involvement**: Briefing / Dashboard controller service.
- **Flow Involvement**: None (read-only).
- **Salesforce Records Involved**: `Buyer_Profile__c`, `Property_Interest__c`, `Property_Visit__c`, `Task`.
- **Expected Output**: Prioritized list of upcoming visits, overdue follow-ups, and high-priority buyers.
- **Error Scenarios**: No assigned records (return clean empty-state briefing).
- **Confirmation Requirements**: **None** (read-only).
- **Acceptance Criteria**: `AC-021`, `AC-022`.
