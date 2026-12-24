# Qaillo — Security Guide

## 1. Security Layers

1. **Object & Field-Level Security (CRUD / FLS):**
   - Apex services and LWC controllers run `with sharing`, use `WITH USER_MODE` on SOQL queries, and sanitize outputs via `Security.stripInaccessible()`.
   - Record IDs and filter inputs are validated and bound via Apex bind variables (preventing SOQL injection).
2. **Record-Level Sharing:**
   - `with sharing` ensures users and the Agent User only access records shared with them under org-wide defaults and sharing rules.
   - `QailloSalesRepBriefingAction` and `QailloWorkspaceController` restrict briefing and dashboard queries to the authenticated user's accessible records.
3. **Flow Execution Context:**
   - All 9 `Qaillo_*` Flows validate mandatory inputs and references before DML and capture errors on Fault paths without exposing stack traces.
4. **LWC Security:**
   - `@AuraEnabled(cacheable=true)` is used strictly on read-only methods. Write operations execute through validated Apex/Flow boundaries.

## 2. Human User vs. Agent Execution User

| Aspect | Human Sales Representative | Agentforce Execution User |
|---|---|---|
| **Permission Set** | `Qaillo_Sales_Representative` | `Qaillo_Agent_User` |
| **Administrative Privileges** | None (`ViewAllData` / `ModifyAllData` excluded) | None (`ViewAllData` / `ModifyAllData` excluded) |
| **Record Access** | Own + shared records under org sharing rules | Only records explicitly shared with the `Einstein Agent User` |
| **Apex & Flow Access** | Workspace controllers + business Flows | All 13 invocable Apex classes + 9 `Qaillo_*` Flows |

## 3. Confirmation Enforcement
- Read-only actions (`find_buyer_profile`, `search_available_properties`, `match_properties`, `compare_properties`, `get_property_details`, `get_buyer_activity`, `check_visit_availability`, `get_buyer_journey_summary`, `get_sales_rep_briefing`) execute without confirmation.
- Record-changing actions (`create_buyer_profile`, `update_buyer_preferences`, `register_property_interest`, `update_property_interest`, `schedule_property_visit`, `reschedule_property_visit`, `cancel_property_visit`, `record_property_feedback`, `create_follow_up_task`) require explicit user confirmation of the exact target record and values before execution, and report success only after Salesforce returns `outSuccess = true` and `outRecordId`.
