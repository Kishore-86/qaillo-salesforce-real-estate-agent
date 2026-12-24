# Qaillo — Project Development Rules

## 1. Project Identity
- **Product:** Qaillo — Salesforce-native AI Real Estate Intelligence Agent
- **Release:** `v1.0.0`
- **Source of Truth:** Approved specification in `docs/` (`product-requirements.md`, `business-workflows.md`, `technical-architecture.md`, `data-model.md`, `agent-design.md`, `acceptance-criteria.md`).

---

## 2. Approved Architecture
- **Agentforce** for conversational orchestration, subagent routing, and action execution.
- **Apex** for reusable business logic (property search, scoring, matching, comparison, buyer lookup, visit validation, LWC controllers).
- **SOQL** for Salesforce data retrieval.
- **Salesforce Flow** (`Qaillo_*` autolaunched Flows) for record-changing business processes and follow-up tasks.
- **Lightning Web Components (LWC)** for the sales workspace.
- **Salesforce DX** (`force-app/main/default/`) for source-driven metadata and CLI deployment.

---

## 3. Coding & Design Standards

### Apex Standards
- Declare service and controller classes `with sharing`.
- Enforce **CRUD, FLS, and record-level security** (`WITH USER_MODE` in SOQL; `Security.stripInaccessible` or explicit describe checks).
- Write **bulk-safe** Apex; **never** place SOQL or DML inside loops.
- Use meaningful names, reusable service classes, typed DTOs (`@InvocableVariable` / `@AuraEnabled`), and custom exceptions.
- Add ApexDoc comments on public classes and methods.
- Write comprehensive `@IsTest` test classes (positive, negative, bulk 200+, boundary, no-result, and `System.runAs()` security tests).
- Never silently ignore failed operations; handle errors explicitly.

### LWC Standards
- Follow Lightning Web Components best practices and **SLDS**.
- Build responsive UIs with explicit **loading**, **empty**, and **error** states and accessible labels.
- Enforce server-side security in `@AuraEnabled` controllers.
- Keep component responsibilities clean and modular; share the exact same Salesforce records used by Agentforce.
- Cover components with `sfdx-lwc-jest` unit tests.

### Flow Standards
- Use `Qaillo_` prefixes for Flow API names.
- Define clear input and output variables (including explicit `isConfirmed` confirmation gates for record-changing operations).
- Include validation and **Fault paths** on all DML elements.
- Delegate complex multi-record/algorithmic validation (e.g., visit slot conflict checks) to Apex rather than duplicating logic in Flow.

### Security Standards
- Enforce least-privilege access via dedicated Permission Sets (`Qaillo_*`) for Sales Users and the Agentforce Agent User.
- Enforce Salesforce authorization in Apex and Flow (never rely solely on LLM prompts for security or confirmation).
- Never hardcode Salesforce record IDs, credentials, tokens, or secrets.
- Never concatenate unescaped user input into SOQL.

---

## 4. Naming Conventions
Use the approved Qaillo object names:
- `Property__c`
- `Buyer_Profile__c`
- `Property_Visit__c`
- `Property_Feedback__c`
- `Property_Interest__c`

Use `Qaillo_` prefixes for applicable Flow and Permission Set names.

---

## 5. Architecture Restrictions
- Do **not** introduce unnecessary custom objects (use standard `Lead`, `Contact`, `Account`, and `Task`).
- Do **not** introduce a dynamic customer-schema mapping engine.
- Do **not** add unrelated external dependencies, Data Cloud dependencies, or out-of-scope integrations.
- Do **not** change the approved architecture or duplicate business logic across layers.
- Do **not** implement unapproved features.
- Do **not** perform any Git or GitHub operations (`git init`, `git commit`, `.gitignore` edits, etc.) during development phases.

---

## 6. Development Workflow
For every development task:
1. Inspect existing files.
2. Explain the proposed changes and obtain approval before major changes.
3. Follow the approved architecture.
4. Implement incrementally.
5. Run appropriate tests (Apex tests and/or LWC Jest tests).
6. Verify deployment in `qaillo-dev`.
7. Update documentation.
8. Report actual verified results.
