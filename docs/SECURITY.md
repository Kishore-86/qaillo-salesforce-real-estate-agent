# Qaillo Security Design (`v1.1.2`)

Qaillo enforces Salesforce defense-in-depth across Apex, Flow, Permission Sets, Sharing Rules, and Agentforce instructions.

---

## 1. Apex & SOQL Security
- **Sharing:** Every service, controller, and invocable action class is declared `with sharing`. No `without sharing` classes exist.
- **User-Mode Queries & DML:** Queries use `WITH USER_MODE`, reads/writes strip inaccessible fields via `Security.stripInaccessible(AccessType.READABLE / CREATABLE / UPDATABLE, ...)`, and DML uses `AccessLevel.USER_MODE`.
- **CRUD & FLS Pre-Checks:** Every action checks `Schema.sObjectType.<Object>.isAccessible()`, `isCreateable()`, or `isUpdateable()` before executing queries or DML.
- **Record-Level Edit Checks:** Write actions (`QailloUpdateTaskFlowAction`, `QailloCompleteVisitAction`, `QailloUpdateBuyerStatusAction`) query `UserRecordAccess.HasEditAccess` and fail closed with `INSUFFICIENT_ACCESS` if the running user lacks edit rights.

## 2. Confirmation Gates (`isConfirmed`)
- Write Flows (`Qaillo_CreateLead`, `Qaillo_UpdateTask`, `Qaillo_CompletePropertyVisit`, `Qaillo_UpdateBuyerStatus`) implement a `Check_Confirmation` Decision element before any Apex/DML call.
- Their backing Apex adapters also enforce `req.isConfirmed == true`, returning `outSuccess = false` and `outErrorCode = 'CONFIRMATION_REQUIRED'` otherwise.

## 3. Qaillo Task Isolation
- `QailloGetTasksAction.collectQailloScope(...)`, `QailloUpdateTaskFlowAction`, and `QailloSalesRepBriefingAction` restrict Task queries and updates to `WhoId`/`WhatId` linked to accessible Qaillo `Buyer_Profile__c`, `Lead__c`, `Contact__c`, `Property__c`, or `Property_Visit__c` records.
- Attempts to update unrelated organization Tasks fail closed with `UNRELATED_TASK`.

## 4. Permission Sets & Sharing Rules
- **`Qaillo_Administrator`:** Full administrative access to Qaillo objects and configuration.
- **`Qaillo_Sales_Representative`:** Operational read/create/edit access for sales users.
- **`Qaillo_Agent_User`:** Least-privilege Permission Set for the Agentforce execution user (object/field permissions, `Qaillo_Scoring_Weight__mdt` read access, `RunFlow`, and `<classAccesses>` for Qaillo Apex actions; no `ViewAllRecords` or `ModifyAllRecords`).
- **`Qaillo_Agent_Readers` Public Group:** Grants `Read`-only criteria-based sharing on `Buyer_Profile__c`, `Property_Visit__c`, `Property_Interest__c`, and `Property_Feedback__c`. Cross-user updates require explicit record-level Edit access (ownership or edit sharing).
