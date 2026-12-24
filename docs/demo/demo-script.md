# Qaillo — Product Demonstration Script

> **Recording Status:** Not yet recorded. Use this script with the `qaillo-dev` org (or `qaillo-release-test` once deployed) and demonstration data only.

1. **Introduction (0:00–0:30):** Introduce **Qaillo v1.0.0**, a Salesforce-native AI Real Estate Intelligence Agent built on Agentforce, Apex, Flow, and LWC.
2. **Sales Workspace & KPIs (0:30–1:15):** Open `Qaillo_Workspace` in Lightning Experience; show `qailloDashboard` metrics (available properties, registered buyers, upcoming visits, pending tasks, high-priority buyers).
3. **Property Inventory (1:15–1:45):** Navigate to `propertyInventory`; filter Chennai properties by city, type, bedrooms, and strict maximum budget.
4. **Buyer Lookup & Preferences (1:45–2:30):** Open Agentforce Preview for `Qaillo`; ask to look up an existing buyer (`find_buyer_profile`) and show saved preferences in `buyerOverview`.
5. **Ranked Recommendations & Comparison (2:30–3:30):** Trigger `match_properties` (displaying Apex-weighted `30/25/20/15/10` scores and reasons) and `compare_properties` (`propertyComparison`) side by side.
6. **Interest Registration with Confirmation (3:30–4:15):** Request interest registration; highlight the explicit confirmation prompt before `Qaillo_RegisterPropertyInterest` creates `Property_Interest__c`.
7. **Visit Availability & Booking (4:15–5:15):** Run `check_visit_availability` (verified slots only), confirm a slot, execute `Qaillo_SchedulePropertyVisit`, and verify the new visit in `propertyVisitManager`.
8. **Feedback, Timeline & Daily Briefing (5:15–6:15):** Record post-visit feedback (`Qaillo_RecordPropertyFeedback`), view `buyerActivityTimeline`, and run `get_sales_rep_briefing`.
9. **Rejected Unauthorized / Invalid Operation (6:15–6:45):** Demonstrate rejection of an unavailable property or past visit date, confirming Salesforce does not report fake success.
10. **Architecture Wrap-Up (6:45–7:15):** Briefly summarize the shared Salesforce data model, Apex services, Flows, and `Qaillo_Agent_User` security boundary.
