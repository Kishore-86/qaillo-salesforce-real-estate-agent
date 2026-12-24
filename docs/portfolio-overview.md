# Qaillo v1.0.0 — Professional Salesforce Portfolio & Interview Overview

> **Scope Note:** All descriptions below reflect the verified `qaillo-dev` Developer Edition implementation and demonstration environment — not a publicly released commercial production deployment.

---

## 1. Resume-Ready Project Description
**Qaillo — Salesforce-Native AI Real Estate Intelligence Assistant (`v1.0.0`)**  
Architected and built an end-to-end Salesforce Agentforce application (`API v68.0`) combining a multi-subagent AI orchestrator (`Qaillo.agent` with `5` subagents and `19` wired actions), `47` `with sharing` Apex classes (weighted scoring engine backed by `Qaillo_Scoring_Weight__mdt`, property matching, comparison, visit conflict detection, and LWC controllers), `9` autolaunched `Qaillo_*` Flows with Fault paths, and a `7`-component SLDS Lightning Web Component workspace (`Qaillo_Workspace`). Enforced least-privilege security (`3` Permission Sets, `WITH USER_MODE`, `Security.stripInaccessible()`, `Qaillo_Agent_Readers` Public Group + `4` read-only `SharingCriteriaRule`s) and verified with `30/30` Apex tests (`11` suites), `7/7` LWC Jest suites (`10/10` tests), and live Agentforce Preview testing.

---

## 2. Detailed GitHub Project Description
**Qaillo** is a Salesforce-native AI real estate intelligence assistant designed around a strict separation of responsibilities: **Agentforce** handles natural-language intent classification, context preservation, and confirmation gates; **Apex** executes deterministic property search, metadata-driven weighted scoring (`30%` Budget, `25%` Location, `20%` Property Type, `15%` Bedrooms, `10%` Amenities), comparison, and visit conflict checks; **Salesforce Flow** executes validated record-changing DML with Fault paths; and **Lightning Web Components (LWC)** surface the exact same live Salesforce records in a unified sales workspace (`Qaillo_Workspace`).

---

## 3. Professional Interview Explanation (2-Minute Walkthrough)
*"Qaillo solves three real-world CRM problems in real estate sales: fragmented buyer qualification, manual property matching, and ungrounded AI responses. Instead of letting an LLM invent prices or availability, Qaillo routes natural-language requests through an Agentforce router to five specialized subagents—Buyer Intelligence, Property Intelligence, Lead & Interest Management, Visit Management, and Engagement Management. Read-only discovery, weighted scoring, and conflict checks run in `with sharing`, `WITH USER_MODE` Apex backed by Custom Metadata weights (`Qaillo_Scoring_Weight__mdt`), while all record mutations run through `9` autolaunched Flows after explicit user confirmation. Both Agentforce and the 7-component LWC Sales Workspace read and write the exact same 5 custom objects (`Property__c`, `Buyer_Profile__c`, `Property_Visit__c`, `Property_Feedback__c`, `Property_Interest__c`) and standard CRM objects (`Lead`, `Contact`, `Account`, `Task`)."*

---

## 4. Technical Challenges & Solutions (Actual Project Experience)
1. **Private OWD Blocking Agentforce Execution User:** `Buyer_Profile__c`, `Property_Visit__c`, `Property_Interest__c`, and `Property_Feedback__c` used `Private` OWD, causing `with sharing` + `WITH USER_MODE` queries to return 0 rows for `Einstein Agent User`. **Solution:** Verified `Einstein Agent User` supports `GroupMember`, created `Qaillo_Agent_Readers` Public Group, and added 4 read-only `SharingCriteriaRule`s without weakening Apex security or granting `ViewAllRecords`.
2. **Buyer Name Resolution & Cross-Subagent Routing:** LLM passed buyer names directly into `buyerProfileId` when `find_buyer_profile` lacked name lookup and downstream subagents lacked `go_to_buyer_intelligence` transitions. **Solution:** Added exact case-insensitive + candidate-only name search on `Buyer_Name__c` and added `go_to_buyer_intelligence` transitions with strict ID-only guardrails.
3. **Org-Wide Task Noise & Timezone Drift in Sales Briefing:** `QailloSalesRepBriefingAction` initially picked up 202 unrelated org Tasks and classified null-date Tasks as future tasks using the running user's timezone (`America/Los_Angeles` vs. `Asia/Kolkata`). **Solution:** Scoped Tasks to Qaillo `WhoId`/`WhatId` records, separated `undatedTasks`, and standardized `referenceDate` on `Asia/Kolkata`.

---

## 5. Technical Interview Q&A
- **Q: Why keep scoring in Apex + Custom Metadata instead of Agentforce instructions?**  
  **A:** Deterministic math (`30/25/20/15/10` weights) and strict maximum-budget exclusion (`Price__c <= budgetMax`) must never depend on LLM arithmetic; `Qaillo_Scoring_Weight__mdt` lets admins tune weights without code changes while Apex validates they total `100%`.
- **Q: How do you prevent the AI agent from bypassing Salesforce security?**  
  **A:** Every Apex service/controller uses `with sharing`, `WITH USER_MODE`, and `Security.stripInaccessible()`, and `Qaillo_Agent_User` grants least-privilege object/FLS access without `ViewAllData`/`ModifyAllData`.
- **Q: Why is SFDX source deployment used for `v1.0.0` instead of a single Unlocked Package?**  
  **A:** `AiAuthoringBundle: Qaillo` embeds an org-specific `default_agent_user` and `Qaillo_Agent_Readers` requires org-specific `GroupMember` assignment. Source deployment (or a future Hybrid Unlocked Package for core metadata + separate Agentforce config) handles this cleanly.

---

## 6. Project Demonstration Sequence
See [demo-script.md](demo/demo-script.md) and [demo-storyboard.md](demo/demo-storyboard.md) for the 10-scene walkthrough (`qailloDashboard` → `propertyInventory` → `find_buyer_profile` → `match_properties` → `compare_properties` → `register_property_interest` with confirmation → `check_visit_availability` & `schedule_property_visit` → `record_property_feedback` → `buyerActivityTimeline` & `get_sales_rep_briefing` → rejected invalid operation).
