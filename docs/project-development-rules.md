# Qaillo — Project Development Rules

This document records the permanent engineering and architectural rules for Qaillo (mirrored in `GEMINI.md` at the repository root, which serves as Google Antigravity's project-level instruction file).

---

## 1. Project Identity
- **Product:** Qaillo — Salesforce-native AI-powered real estate intelligence agent built using Agentforce.
- **Release:** `v1.0.0`

## 2. Approved Architecture
- Salesforce DX project (`force-app/main/default/`, API `v68.0`).
- **Apex** for reusable business logic (search, scoring, matching, comparison, buyer validation, visit conflict checks, LWC controllers).
- **SOQL** for Salesforce data retrieval.
- **Salesforce Flow** (`Qaillo_*` autolaunched Flows) for record-changing business automation.
- **Agentforce** (`Qaillo.agent`) for conversational orchestration, subagent routing, and action execution.
- **Lightning Web Components (LWC)** for the sales workspace.

## 3. Development Standards
- Follow Salesforce Apex best practices (`with sharing`, bulk-safe, no SOQL/DML inside loops).
- Enforce CRUD, FLS, and record sharing (`WITH USER_MODE`, `Security.stripInaccessible()`).
- Use meaningful names, ApexDoc comments, and typed DTOs (`@InvocableVariable` / `@AuraEnabled`).
- Avoid hardcoded record IDs and hardcoded scoring rules (use `Qaillo_Scoring_Weight__mdt`).
- Add comprehensive `@IsTest` test classes (positive, negative, bulk, boundary, no-result, `System.runAs()`).
- Handle errors explicitly; never silently ignore failed operations.

## 4. Agentforce Standards
- Use focused subagents (`buyer_intelligence`, `property_intelligence`, `lead_interest_management`, `visit_management`, `engagement_management`).
- Give every action a distinct name, explicit description, instructions, and strongly typed inputs/outputs.
- Never invent Salesforce data (properties, prices, availability, or appointment slots).
- Require explicit user confirmation for all record-changing operations.
- Return structured action results and test action selection and multi-action workflows.

## 5. Development Workflow
For every future feature:
1. Inspect the existing implementation and identify dependencies.
2. Propose the implementation plan and wait for review and approval.
3. Generate or modify the required code and metadata.
4. Review changes and security implications.
5. Run Salesforce CLI validation, Apex tests, and LWC Jest tests.
6. Test the feature in Salesforce, fix errors, and rerun tests.
7. Update documentation.
8. Commit only stable, tested changes after approval.

## 6. Restrictions
- Do not introduce unrelated architecture or unnecessary custom objects.
- Do not add external dependencies without approval.
- Do not change existing project conventions without approval.
- Do not commit untested changes or claim completion without verification.
