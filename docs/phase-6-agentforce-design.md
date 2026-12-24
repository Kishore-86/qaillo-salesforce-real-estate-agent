# Qaillo — Phase 6: Agentforce Design and Configuration

**Release:** `v1.0.0`  
**Phase:** Phase 6 — Main Agent, Subagents, Routing & Conversation Variables  
**Target Org:** `qaillo-dev` (`00Dg5000001DayGEAS`)  

---

## 1. Main Agent Configuration

- **Agent Name / Developer Name**: `Qaillo`
- **Metadata Format**: Agentforce Agent Script (`AiAuthoringBundle` at [Qaillo.agent](file:///c:/Users/smran/qaillo/force-app/main/default/aiAuthoringBundles/Qaillo/Qaillo.agent) and [Qaillo.bundle-meta.xml](file:///c:/Users/smran/qaillo/force-app/main/default/aiAuthoringBundles/Qaillo/Qaillo.bundle-meta.xml))
- **BotDefinition ID**: `0Xxg5000001uw3xCAA`
- **Activation Status**: Published in **Inactive/Draft** state (intentionally not activated for end users until Phase 7 action catalogue and Phase 8 end-to-end tests are completed).
- **Default Agent User**: `case_support_agent@00dg5000001dayg1611846316.ext` (active `Einstein Agent User` in `qaillo-dev`; a dedicated Qaillo Agent User & Permission Set will be finalized in Phase 7/10).
- **Role**: An intelligent real estate assistant that helps buyers discover suitable properties and helps real estate sales teams manage buyer relationships, property visits, and follow-up activities using Salesforce data.
- **Core Instructions (15 Rules)**: Intent-first routing, minimal questioning, Salesforce as source of truth, zero hallucinated inventory/prices/slots/scores, Apex-powered matching explanations, explicit confirmation before DML, verified-only success reporting, CRUD/FLS/sharing respect, no internal error leakage, duplicate-operation avoidance, and conversational clarity.

---

## 2. Five Custom Subagents

| # | Label | Internal Name | Purpose & Scope | Transitions |
|---|---|---|---|---|
| 1 | **Buyer Intelligence** | `buyer_intelligence` | Buyer identity, lookup, requirements, budget, location/property preferences, timeline | `property_intelligence`, `lead_interest_management` |
| 2 | **Property Intelligence** | `property_intelligence` | Read-only property search, Apex matching/scoring, ranking explanations, comparison | `lead_interest_management`, `visit_management` |
| 3 | **Lead & Interest Management** | `lead_interest_management` | Buyer registration, preference updates, `Property_Interest__c` registration without duplicates | `buyer_intelligence`, `visit_management` |
| 4 | **Visit Management** | `visit_management` | Visit availability checks, scheduling, rescheduling, cancellation | `engagement_management` |
| 5 | **Engagement Management** | `engagement_management` | Post-visit feedback (`Property_Feedback__c`), follow-up `Task` creation, engagement summaries | `visit_management` |

Entry routing is handled by `start_agent agent_router` (*Qaillo Agent Router*), which routes based on requested business outcome and handles ambiguous or off-topic requests without invoking DML.

---

## 3. Routing Map

| User Intent | Target Subagent |
|---|---|
| Buyer requirements or profile lookup | `buyer_intelligence` |
| Property discovery, search, recommendations, or comparison | `property_intelligence` |
| Buyer registration, preference update, or register property interest | `lead_interest_management` |
| Check visit availability, schedule, reschedule, or cancel visits | `visit_management` |
| Record post-visit feedback or create follow-up task | `engagement_management` |

---

## 4. Conversation Variables (19)

Declared in `Qaillo.agent` using Agent Script `mutable` types (`string`, `number`):
- **Buyer Context**: `currentBuyerId` (`string`), `buyerProfileId` (`string`), `budgetMinimum` (`number`), `budgetMaximum` (`number`), `preferredCity` (`string`), `preferredLocations` (`string`), `preferredPropertyType` (`string`), `requiredBedrooms` (`number`), `preferredAmenities` (`string`), `purchaseTimeline` (`string`).
- **Property Context**: `selectedPropertyId` (`string`), `selectedPropertyName` (`string`), `propertyMatchScore` (`number`), `propertyRecommendationSummary` (`string`).
- **Visit Context**: `selectedVisitId` (`string`), `requestedVisitDateTime` (`string`).
- **Confirmation & Result Context**: `operationConfirmationState` (`string`), `lastOperationStatus` (`string`), `lastOperationRecordId` (`string`).

*Security Note*: `operationConfirmationState` guides conversation flow only; backend Flows and Apex remain authoritative for validation and authorization.

---

## 5. Action Readiness Mapping (for Phase 7)

| Subagent | Planned Action Capabilities | Phase 4/5 Implementation Dependency |
|---|---|---|
| **Buyer Intelligence** | Retrieve buyer, validate buyer requirements | `BuyerProfileService` |
| **Property Intelligence** | Search properties, match properties, compare properties | `PropertySearchService`, `PropertyMatchingService`, `PropertyScoringService`, `PropertyComparisonService` |
| **Lead & Interest Management** | Create buyer profile, update buyer profile, register property interest | `Qaillo_CreateBuyerProfile`, `Qaillo_UpdateBuyerProfile`, `Qaillo_RegisterPropertyInterest` |
| **Visit Management** | Check visit availability, schedule, reschedule, cancel visits | `PropertyVisitService`, `Qaillo_SchedulePropertyVisit`, `Qaillo_ReschedulePropertyVisit`, `Qaillo_CancelPropertyVisit` |
| **Engagement Management** | Record feedback, create follow-up task | `Qaillo_RecordPropertyFeedback`, `Qaillo_CreateFollowUpTask` |

---

## 6. Confirmation & Safety Policy

- **Read-Only (No Confirmation Required)**: Buyer lookup, property search, property comparison, availability retrieval, visit retrieval.
- **Record-Changing (Explicit Confirmation Required)**: `Qaillo_CreateBuyerProfile`, `Qaillo_UpdateBuyerProfile`, `Qaillo_RegisterPropertyInterest`, `Qaillo_SchedulePropertyVisit`, `Qaillo_ReschedulePropertyVisit`, `Qaillo_CancelPropertyVisit`, `Qaillo_RecordPropertyFeedback`, `Qaillo_CreateFollowUpTask`.

---

## 7. Verification & Preview Test Results

1. **Authoring Bundle Validation**: `sf agent validate authoring-bundle --api-name Qaillo --target-org qaillo-dev` → **COMPLETED, 0 Errors**.
2. **Publish Verification**: `sf agent publish authoring-bundle --api-name Qaillo --target-org qaillo-dev` → **Published successfully** (`BotDefinition Id: 0Xxg5000001uw3xCAA`).
3. **Simulated Preview Routing & Guardrail Tests** (`sf agent preview` session `01a29dc2-20a9-7720-b01a-7a657a308112`):
   - **Property Discovery** (*"I am looking for a 2BHK apartment in Chennai under 60 lakhs, preferably near schools."*): Recognized all constraints, asked only for optional narrowing preferences, invented zero listings/scores.
   - **New Buyer** (*"I want to register as a buyer."*): Prompted for name, email, and phone without creating any premature record.
   - **Visit Scheduling** (*"Can I schedule a visit for tomorrow?"*): Prompted for target property and buyer details to check availability without inventing slots.
   - **Post-Visit Feedback** (*"I liked the apartment, but the parking was insufficient."*): Asked confirmation to record feedback and prompted for property, 1–5 rating, and interest level without fabricating values.

---

## 8. Org Licensing & Phase 7 Dependencies

- **Org Capabilities**: `qaillo-dev` supports `AiAuthoringBundle` (Agent Script), `GenAiPlannerBundle`, `GenAiPlugin`, `GenAiFunction`, `Bot`, and `sf agent preview` / `publish`.
- **Phase 7 Dependencies**: Wire the Phase 4 Apex `@InvocableMethod` actions and Phase 5 `Qaillo_*` Flows into `Qaillo.agent`, bind action inputs/outputs to conversation variables, configure a dedicated Qaillo Agent User Permission Set, and run live-action tests (`--use-live-actions`).
