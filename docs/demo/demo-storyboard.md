# Qaillo — Demonstration Storyboard

| Scene | Duration | Screen / Surface | Action Shown | Narration Focus |
|---|---|---|---|---|
| 1 | 0:00–0:30 | Title / `Qaillo_Workspace` | Overview of Qaillo | Salesforce-native AI real estate assistant |
| 2 | 0:30–1:15 | `qailloDashboard` | KPI cards & high-priority buyers | Single source of truth in Salesforce |
| 3 | 1:15–1:45 | `propertyInventory` | Filter Chennai 2BHKs under ₹60L | Live `Property__c` inventory, excludes unavailable |
| 4 | 1:45–2:30 | Agentforce Preview + `buyerOverview` | `find_buyer_profile` | Lookup-first prevents duplicate profiles |
| 5 | 2:30–3:30 | Agentforce + `propertyRecommendations` + `propertyComparison` | `match_properties` & `compare_properties` | Deterministic Apex scoring (`30/25/20/15/10`) |
| 6 | 3:30–4:15 | Agentforce Preview | `register_property_interest` | Explicit confirmation gate before Flow DML |
| 7 | 4:15–5:15 | Agentforce + `propertyVisitManager` | `check_visit_availability` & `schedule_property_visit` | Conflict-free scheduling & live UI sync |
| 8 | 5:15–6:15 | Agentforce + `buyerActivityTimeline` | `record_property_feedback` & `get_sales_rep_briefing` | End-to-end engagement & rep briefing |
| 9 | 6:15–6:45 | Agentforce / `propertyVisitManager` | Past date / unavailable property attempt | Server-side validation & honest error handling |
| 10 | 6:45–7:15 | `qaillo-architecture.mmd` | Architecture summary | Agentforce + Apex + Flow + LWC + Security |
