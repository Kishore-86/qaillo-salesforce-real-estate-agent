# Qaillo v1.0.0 — Release Notes

**Release Version:** `v1.0.0`  
**Salesforce API Version:** `68.0`  
**Release Distribution Model:** Salesforce DX Source Deployment (with Hybrid Unlocked Package path documented for future releases)

---

## 1. Implemented Capabilities
- **Buyer Intelligence:** Lookup `Buyer_Profile__c` by ID, email, phone, or full name (`Buyer_Name__c`), candidate disambiguation, and active buyer listing (`listActiveBuyers`).
- **Property Intelligence:** Strict-budget, availability-filtered `Property__c` search (`PropertySearchService`), metadata-driven weighted scoring (`PropertyScoringService` + `Qaillo_Scoring_Weight__mdt`: `30/25/20/15/10`), ranked matching (`PropertyMatchingService`), and side-by-side comparison (`PropertyComparisonService`).
- **Lead & Interest Management:** `Qaillo_CreateBuyerProfile`, `Qaillo_UpdateBuyerProfile`, `Qaillo_RegisterPropertyInterest`, `Qaillo_UpdatePropertyInterest`, and read-only `get_buyer_activity`.
- **Visit Management:** `PropertyVisitService` slot conflict validation (`check_visit_availability`), read-only `get_property_visits` (upcoming, buyer-filtered, completed), and `Qaillo_SchedulePropertyVisit`, `Qaillo_ReschedulePropertyVisit`, `Qaillo_CancelPropertyVisit`.
- **Engagement Intelligence:** `Qaillo_RecordPropertyFeedback`, `Qaillo_CreateFollowUpTask`, `get_buyer_journey_summary`, and `get_sales_rep_briefing` (Qaillo-scoped Tasks in `Asia/Kolkata` with overdue/due-today/future/undated buckets, all upcoming visits, and active interests).
- **LWC Sales Workspace (`Qaillo_Workspace`):** `7` SLDS components (`qailloDashboard`, `propertyInventory`, `propertyRecommendations`, `buyerOverview`, `propertyComparison`, `propertyVisitManager`, `buyerActivityTimeline`).
- **Security:** `3` least-privilege Permission Sets (`Qaillo_Administrator`, `Qaillo_Sales_Representative`, `Qaillo_Agent_User`), `Qaillo_Agent_Readers` Public Group, and 4 read-only `SharingCriteriaRule`s.

---

## 2. Verified Functionality (`qaillo-dev`)
- **Latest Validation & Deployment:** `0Afg500000I1DP3CAN` → `0Afg500000I1DTtCAN` (`Succeeded`), `QailloWorkflowsE2ETest` (`4/4` passed), Live Agentforce Preview (`3/3` passed).
- **Historical Full Apex Baseline:** `30/30` passed (`0Afg500000Hzq9aCAB`), LWC Jest (`7/7` suites, `10/10` tests).

---

## 3. Known Limitations
1. **Clean Target Org Deployment (`qaillo-release-test`):** Not yet executed (`BLOCKED` — no clean target org authorized).
2. **`manifest/package.xml` vs. Full Source Directory:** `manifest/package.xml` was generated in Phase 11 (`44` Apex classes) and does not yet include the 3 post-Phase 11 Apex classes (`QailloGetPropertyVisitsAction`, `QailloGetPropertyVisitsActionTest`, `QailloBuyerLookupTest`), `Qaillo_Agent_Readers`, or the 4 `SharingRules`. Use `sf project deploy start --source-dir force-app/main/default` for full deployment, or update `manifest/package.xml` before manifest-only deployment.
3. **Org-Specific Agentforce Configuration:** `default_agent_user` in `Qaillo.agent` and `GroupMember` in `Qaillo_Agent_Readers` must be configured per target org.
4. **Demonstration Video & License:** Demo video recording and `LICENSE` file creation are pending user action/approval.
5. **Sample Visit Timestamps:** `PV-0001` (`18:00 UTC`) and `PV-0004` (`23:00 UTC`) reflect `America/Los_Angeles` creation timezone vs. `Notes__c` morning/afternoon labels.

---

## 4. Future Improvements (`v1.1.0`+)
- Update `manifest/package.xml` to include `QailloGetPropertyVisitsAction*`, `QailloBuyerLookupTest`, `Qaillo_Agent_Readers`, and the 4 `SharingRules`.
- Add localized visit display timestamps (`Asia/Kolkata` / running-user timezone) in `QailloGetPropertyVisitsAction` and `QailloSalesRepBriefingAction`.
- Add structured `matchTier` (`Exact Match` vs. `Alternative`) on `PropertyMatchResult` DTO.
- Evaluate Hybrid Unlocked Package (core metadata) + separate Agentforce/org-config deployment.
