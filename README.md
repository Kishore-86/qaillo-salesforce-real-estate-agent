# Qaillo — Salesforce Agentforce Real Estate Intelligence Assistant

**Release:** `v1.1.2` | **Salesforce API:** `v68.0` | **License:** [MIT](LICENSE)

Qaillo is a Salesforce-native AI Real Estate Intelligence Assistant built on **Agentforce**, **Apex**, **SOQL**, **Autolaunched Flows**, and **Custom Metadata**. It enables real estate teams to manage the end-to-end buyer journey directly inside Salesforce—from Lead search/creation and Buyer Profile management to deterministic property scoring, side-by-side comparison, visit scheduling/completion, feedback capture, and Qaillo-scoped follow-up Task lifecycle management.

---

## Key Capabilities

1. **Buyer Intelligence (`buyer_intelligence`):** Natural-language buyer lookup (ID, email, phone, full name), active buyer listing, preference management, and `Active` ↔ `Inactive` lifecycle transitions (`update_buyer_status`).
2. **Property Intelligence (`property_intelligence`):** Available inventory search, strict maximum-budget enforcement, deterministic weighted scoring (`Qaillo_Scoring_Weight__mdt`), Exact Match vs. Alternative Option grouping, and multi-property comparison (`₹/sq.ft.`).
3. **Lead & Interest Management (`lead_interest_management`):** Lead search (`search_lead`), duplicate-checked Lead creation (`create_lead`), Buyer Profile creation/updates, stored `Property_Interest__c` retrieval (`get_buyer_activity`), and interest registration/updates.
4. **Visit Management (`visit_management`):** Conflict-checked slot availability, scheduling, rescheduling, cancellation, visit retrieval with `Asia/Kolkata` (`IST`) timestamps and associated `Property_Feedback__c` (`get_property_visits`), and visit completion (`complete_property_visit`).
5. **Engagement Management (`engagement_management`):** Post-visit feedback recording, Qaillo-scoped Task retrieval (`get_tasks`) and updates/completion (`update_task`), follow-up Task creation, buyer journey summaries, and Daily Sales Briefings (`get_sales_rep_briefing`).

---

## Architecture Overview

```mermaid
flowchart TD
    U["Buyer / Sales Representative"] --> AG["Agentforce Main Router (Qaillo.agent)"]
    AG --> BI["buyer_intelligence"]
    AG --> PI["property_intelligence"]
    AG --> LI["lead_interest_management"]
    AG --> VM["visit_management"]
    AG --> EM["engagement_management"]

    BI --> APX["Apex Invocable Services & Adapters (with sharing / WITH USER_MODE)"]
    PI --> APX
    LI --> APX
    VM --> APX
    EM --> APX

    LI --> FLW["Autolaunched Flows (13 Qaillo_* Flows with isConfirmed Gates & Fault Paths)"]
    BI --> FLW
    VM --> FLW
    EM --> FLW

    FLW --> APX
    APX --> DATA["Salesforce Data Model (5 Custom Objects + Standard Lead, Contact, Task + CMT)"]
```

See [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) for component-level details.

---

## Prerequisites

- **Salesforce Org:** Enterprise, Unlimited, or Developer Edition with **Agentforce** / Einstein Generative AI enabled and API `v68.0` support.
- **Salesforce CLI:** `@salesforce/cli` (`sf` v2.161.16+).
- **Agentforce Execution User:** An active `Einstein Agent User` in the target org.

---

## Setup & Deployment

1. **Clone the Repository:**
   ```bash
   git clone https://github.com/Kishore-86/qaillo-salesforce-real-estate-agent.git
   cd qaillo-salesforce-real-estate-agent
   ```

2. **Authenticate Your Target Org:**
   ```bash
   sf org login web --alias qaillo-target --instance-url https://login.salesforce.com
   ```

3. **Configure Target Agent User:**
   Update `default_agent_user` in `force-app/main/default/aiAuthoringBundles/Qaillo/Qaillo.agent` (and `<botUser>` if deploying `AiAgentDefinition`) to your target org's `Einstein Agent User` username.

4. **Validate & Deploy Metadata:**
   ```bash
   sf project deploy validate --source-dir force-app/main/default --target-org qaillo-target --test-level RunLocalTests --wait 15
   sf project deploy start --source-dir force-app/main/default --target-org qaillo-target --wait 15
   ```

5. **Assign Security & Sharing:**
   - Assign `Qaillo_Administrator`, `Qaillo_Sales_Representative`, and `Qaillo_Agent_User` Permission Sets as appropriate.
   - Add the Agentforce execution user to the `Qaillo_Agent_Readers` Public Group.

6. **Load Sample Data (Optional):**
   Import the sample inventory and buyer records from `data/` using `sf data import tree`.

7. **Preview & Activate Agent:**
   ```bash
   sf agent preview --target-org qaillo-target --authoring-bundle Qaillo --use-live-actions
   ```
   Publish and activate the `Qaillo` agent in Agentforce Studio when ready.

---

## Documentation

- [Architecture Guide](docs/ARCHITECTURE.md)
- [Features & Workflows](docs/FEATURES.md)
- [Security & Access Control](docs/SECURITY.md)
- [Testing & Verification](docs/TESTING.md)
- [Changelog](CHANGELOG.md)
- [Contributing](CONTRIBUTING.md)
