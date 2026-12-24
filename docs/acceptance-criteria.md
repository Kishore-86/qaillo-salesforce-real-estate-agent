# Qaillo — Acceptance Criteria & Traceability

**Release:** `v1.0.0`  
This document defines the verifiable acceptance criteria (`AC-*`) and security criteria (`SEC-*`) for Qaillo, mapped to Functional Requirements (`FR-*`) and Business Workflows (`WF-*`).

---

## 1. Security & Governance Criteria

| ID | Category | Criterion | Verification Method |
|---|---|---|---|
| `SEC-001` | Sharing | All Apex services and LWC controllers use `with sharing` and respect Salesforce OWD/sharing rules. | Code review + `System.runAs()` Apex tests |
| `SEC-002` | CRUD / FLS | SOQL uses `WITH USER_MODE`; writes/reads enforce CRUD & FLS via `Security.stripInaccessible` or describe checks. | Apex negative FLS tests |
| `SEC-003` | Permission Sets | Dedicated Permission Sets exist for Sales Users and the Agentforce Agent User with least-privilege access. | Clean-org deployment & permission audit |
| `SEC-004` | Confirmation Gate | All 8 record-changing Flows/actions reject execution when `isConfirmed != true`. | Flow/Apex negative unit tests |
| `SEC-005` | Buyer PII | `Find Buyer Profile` requires an explicit identifier and does not expose unauthorized records. | Agentforce & Apex security tests |
| `SEC-006` | SOQL Injection | All SOQL queries use bind variables; no unescaped dynamic string concatenation. | Static code review |
| `SEC-007` | No Hardcoded IDs | Zero hardcoded Salesforce 15/18-char record IDs exist in Apex, Flow, or LWC. | Static code review & clean-org deploy |
| `SEC-008` | Error Handling | Failed Apex/Flow operations return explicit, user-safe error messages without silent failures. | Negative unit & integration tests |

---

## 2. Functional & Workflow Acceptance Criteria

### Buyer Intelligence & Lead Management
- **`AC-001`** (`FR-001`, `FR-002`, `WF-001`): Given *"I'm looking for a 2BHK apartment in Chennai under ₹60 lakhs, preferably near schools"*, Qaillo extracts all five criteria and prompts only for missing information needed for the next step.
- **`AC-002`** (`FR-003`, `FR-011`, `WF-001`, `WF-002`): Before creating a `Buyer_Profile__c`, Qaillo invokes `Find Buyer Profile`; if a unique match exists, no duplicate `Buyer_Profile__c` is created.
- **`AC-003`** (`FR-004`, `FR-023`, `SEC-004`, `WF-001`): `Qaillo_CreateBuyerProfile` creates a `Buyer_Profile__c` only when `isConfirmed = true` and returns the created Salesforce ID.
- **`AC-004`** (`FR-004`, `FR-023`, `WF-002`): `Qaillo_UpdateBuyerProfile` updates only confirmed preference fields on an existing `Buyer_Profile__c`.
- **`AC-011`** (`FR-012`, `FR-023`, `WF-005`): `Qaillo_RegisterPropertyInterest` creates `Property_Interest__c` only for a valid buyer, eligible property, and confirmed request, preventing duplicate active interest for the same pair.
- **`AC-012`** (`FR-013`, `WF-005`, `WF-008`): `Update Property Interest` updates `Property_Interest__c.Interest_Status__c` only after explicit confirmation.

### Property Intelligence
- **`AC-005`** (`FR-005`, `WF-003`): `PropertySearchService` excludes any `Property__c` where `Availability_Status__c != 'Available'` and excludes properties exceeding explicit `Budget_Max__c`.
- **`AC-006`** (`FR-006`, `WF-003`, `WF-004`): `Get Property Details` returns actual Salesforce fields for a valid `Property__c` ID and returns an explicit error for an invalid ID.
- **`AC-007`** (`FR-007`, `WF-003`): `PropertyScoringService` calculates deterministic scores using metadata weights (30% Budget, 25% Location, 20% Type, 15% Bedrooms, 10% Amenities); identical inputs always produce identical ranked output.
- **`AC-008`** (`FR-008`, `WF-003`): Missing property fields score `0` for that criterion (never positive) and recommendations include human-readable matching reasons.
- **`AC-009`** (`FR-009`, `WF-004`): `PropertyComparisonService` compares 2+ `Property__c` records side by side using Salesforce data without inferring missing values.
- **`AC-010`** (`FR-010`, `WF-003`): When zero properties match strict criteria, Qaillo reports no matching inventory clearly and never invents properties, prices, or availability.

### Visit Management
- **`AC-013`** (`FR-014`, `WF-006`): `Check Visit Availability` returns available slots or conflict explanation without inserting any `Property_Visit__c` record.
- **`AC-014`** (`FR-015`, `FR-023`, `WF-006`): `Qaillo_SchedulePropertyVisit` revalidates slot availability in Apex and creates `Property_Visit__c` only when `isConfirmed = true` and no conflict exists.
- **`AC-015`** (`FR-015`, `WF-006`): Attempting to book an already-occupied slot returns a clear conflict error and does not create a duplicate `Property_Visit__c`.
- **`AC-016`** (`FR-016`, `FR-023`, `WF-007`): `Qaillo_ReschedulePropertyVisit` verifies the existing visit, revalidates the new slot, and updates the visit only after confirmation.
- **`AC-017`** (`FR-017`, `FR-023`, `WF-007`): `Qaillo_CancelPropertyVisit` updates `Visit_Status__c` to `Cancelled`, records `Cancellation_Reason__c`, and preserves the historical `Property_Visit__c` record.

### Engagement Intelligence & LWC Workspace
- **`AC-018`** (`FR-018`, `FR-023`, `WF-008`): `Qaillo_RecordPropertyFeedback` saves `Property_Feedback__c` linked to the verified buyer, property, and visit only after confirmation; never fabricates feedback.
- **`AC-019`** (`FR-019`, `FR-023`, `WF-009`): `Qaillo_CreateFollowUpTask` creates a standard `Task` with subject, due date, and owner only after confirmation.
- **`AC-020`** (`FR-020`, `WF-010`): `Get Buyer Journey Summary` retrieves interests, visits, feedback, and tasks for a buyer without modifying any records.
- **`AC-021`** (`FR-021`, `WF-011`): Sales representative daily briefing returns assigned upcoming visits, overdue tasks, and high-priority buyers from live Salesforce data.
- **`AC-022`** (`FR-022`, `WF-011`): `qailloDashboard` and child LWCs render live Salesforce data with loading, empty, and error states, and pass `sfdx-lwc-jest` tests.

### Agentforce Behavior, Reliability & Verification
- **`AC-023`** (`FR-023`, `SEC-004`): When a user declines confirmation or has not yet confirmed, no record-changing Flow or DML executes.
- **`AC-024`** (`FR-024`, `SEC-008`): Qaillo reports a Salesforce operation as successful **only** when the action returns `isSuccess = true` and a record ID; failed actions are explained accurately.
- **`AC-025`** (Bulk & Boundary): Apex services process 200+ `Property__c` / `Buyer_Profile__c` records within governor limits and handle boundary budgets (`Price__c == Budget_Max__c`) accurately.
- **`AC-026`** (Clean-Org Deploy): Full metadata deploys cleanly to a fresh test org via `sf project deploy start`, all Apex tests and LWC Jest tests pass, and all 11 workflows pass end-to-end verification.

---

## 3. Requirement-to-Acceptance Traceability Matrix

| Requirement / Workflow | Mapped Acceptance Criteria |
|---|---|
| `FR-001`, `FR-002` | `AC-001` |
| `FR-003`, `FR-011` | `AC-002`, `SEC-005` |
| `FR-004` | `AC-003`, `AC-004`, `AC-023` |
| `FR-005` | `AC-005`, `AC-025` |
| `FR-006` | `AC-006` |
| `FR-007`, `FR-008` | `AC-007`, `AC-008`, `AC-025` |
| `FR-009` | `AC-009` |
| `FR-010` | `AC-010` |
| `FR-012`, `FR-013` | `AC-011`, `AC-012`, `AC-023` |
| `FR-014` | `AC-013` |
| `FR-015` | `AC-014`, `AC-015`, `AC-023` |
| `FR-016`, `FR-017` | `AC-016`, `AC-017`, `AC-023` |
| `FR-018` | `AC-018`, `AC-023` |
| `FR-019` | `AC-019`, `AC-023` |
| `FR-020` | `AC-020` |
| `FR-021` | `AC-021` |
| `FR-022` | `AC-022` |
| `FR-023` | `AC-023`, `SEC-004` |
| `FR-024` | `AC-024`, `SEC-008` |
| `WF-001`–`WF-011` | `AC-001`–`AC-026` |

---

## 4. Final `v1.0.0` Release Criteria

Qaillo `v1.0.0` is ready for release only when:
1. All `AC-001` through `AC-026` and `SEC-001` through `SEC-008` pass verification.
2. All 6 documents in `docs/` are up to date with implemented metadata.
3. Clean-org deployment (`AC-026`) succeeds with zero test failures.
