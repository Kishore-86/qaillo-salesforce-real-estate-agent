# Qaillo — Setup Guide

## 1. Prerequisites
- **Salesforce CLI:** `@salesforce/cli` (`v2.161.16+`, verified with `sf --version`).
- **IDE:** Visual Studio Code with Salesforce Extension Pack and Google Antigravity.
- **Node.js:** Required only for running local `sfdx-lwc-jest` unit tests (`npm install` already configured in `package.json`).
- **Salesforce Org:** Enterprise, Unlimited, or Developer Edition org with Lightning Experience, API `v68.0`, and Agentforce enabled (see [salesforce-requirements.md](salesforce-requirements.md)).

## 2. Authenticate Target Org
```bash
sf org login web --alias qaillo-dev --instance-url https://login.salesforce.com --set-default
sf org display --target-org qaillo-dev
```

## 3. Update Org-Specific Agent User
Before publishing `Qaillo.agent` to a new org, update `default_agent_user` in `force-app/main/default/aiAuthoringBundles/Qaillo/Qaillo.agent` to match the target org's active `Einstein Agent User` username.

## 4. Deploy Metadata
```bash
sf project deploy start --manifest manifest/package.xml --target-org qaillo-dev --wait 15
```

## 5. Assign Permission Sets
```bash
sf org assign permset --name Qaillo_Administrator --target-org qaillo-dev
sf org assign permset --name Qaillo_Sales_Representative --target-org qaillo-dev --on-behalf-of <sales_rep_username>
sf org assign permset --name Qaillo_Agent_User --target-org qaillo-dev --on-behalf-of <einstein_agent_username>
```

## 6. Load Sample Data (Optional)
Follow the ordered `sf data import tree` sequence in [installation-guide.md](installation-guide.md) (`Property__c` → `Lead` → `Buyer_Profile__c` → `Property_Interest__c` → `Property_Visit__c` → `Property_Feedback__c`).

## 7. Open LWC Workspace & Agentforce Studio
- Open Lightning App Launcher → **Qaillo Workspace** (`Qaillo_Workspace` tab/page).
- Open Setup → **Agentforce Agents** → **Qaillo** (`0Xxg5000001uw3xCAA` in `qaillo-dev`) to preview or activate after acceptance checks pass.
