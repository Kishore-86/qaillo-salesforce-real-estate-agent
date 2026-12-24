# Qaillo Testing & Verification (`v1.1.2`)

All test results below are from actual Salesforce DX validations and published Agentforce verification runs.

---

## 1. Apex Regression Suite (`15` Test Classes, `36 / 36` Passed)

Validated via `sf project deploy validate --test-level RunSpecifiedTests` (`checkOnly=true`, `0` failures, `0` skipped, `0` code coverage warnings):

| Test Class | Scope | Methods Passed |
|---|---|---:|
| `PropertyComparisonAndBuyerTest` | Property comparison & buyer controller security | 4 |
| `PropertySearchAndScoringTest` | Property search, budget exclusion, weighted scoring | 5 |
| `PropertyVisitServiceTest` | Slot conflict detection, schedule, reschedule, cancel | 2 |
| `QailloAgentActionsTest` | Invocable action wrappers & stored active interests | 4 |
| `QailloBuyerLifecycleTest` | Buyer `Active`/`Inactive` lifecycle & confirmation gates | 1 |
| `QailloBuyerLookupTest` | Exact/candidate buyer name & ID resolution | 1 |
| `QailloFlowAutomationTest` | Autolaunched Flow execution & fault/validation paths | 3 |
| `QailloGetPropertyVisitsActionTest` | Visit retrieval, feedback attachment, `Asia/Kolkata` formatting | 2 |
| `QailloLeadManagementTest` | Lead search, duplicate detection, creation & confirmation gates | 1 |
| `QailloSecurityAndReliabilityTest` | CRUD/FLS, sharing, `System.runAs()` negative tests | 3 |
| `QailloSetupVerifierTest` | Setup verification helper | 1 |
| `QailloTaskLifecycleTest` | Qaillo-scoped Task read/update/complete & unrelated Task rejection | 1 |
| `QailloVisitCompletionTest` | Eligible visit completion & cancelled-visit rejection | 1 |
| `QailloWorkflowsE2ETest` | End-to-end workflows, Task buckets, `11:30 PM IST` briefing | 5 |
| `QailloWorkspaceControllerTest` | Controller data access & restricted user checks | 2 |
| **Total** | **15 Test Classes** | **36 / 36** |

### Key Class Code Coverage
- `QailloSalesRepBriefingAction`: **97.56%** (`120 / 123`)
- `QailloSearchLeadAction`: **97.40%** (`75 / 77`)
- `QailloGetPropertyVisitsAction`: **90.97%** (`131 / 144`)
- `QailloCreateLeadFlowAction`: **85.51%** (`59 / 69`)
- `QailloGetBuyerActivityAction`: **82.19%** (`60 / 73`)
- `QailloUpdateTaskFlowAction`: **81.98%** (`91 / 111`)
- `QailloGetTasksAction`: **79.70%** (`106 / 133`)
- `QailloUpdateBuyerStatusAction`: **79.17%** (`57 / 72`)
- `QailloCompleteVisitAction`: **78.95%** (`60 / 76`)

---

## 2. Published Agentforce Verification (`v1.1.2`)
Verified against the active published `Qaillo` agent (`sf agent preview --api-name Qaillo`) and cross-checked against live SOQL:
- **Property Intelligence & Recommendations:** Exact 5 available 2BHK Chennai properties under ₹60L, Naveen Kumar scoring (`100.00 / 100.00 / 69.17`), and `₹4,130` vs `₹4,545` per sq.ft. comparison.
- **Stored Buyer Interests:** Returned stored `Property_Interest__c` records (`96, 95, 94, 92, 91`) without substituting dynamic scores.
- **Completed Visit Feedback:** Karthik Raj's completed visit returned `Rating: 4`, `Interest Level: High`, and `"Good location and reasonable pricing. The apartment layout is practical."`.
- **Daily Briefing & Visit `Asia/Kolkata` Formatting:** Both `get_sales_rep_briefing` and `get_property_visits` rendered `2027-01-05, 11:30 PM IST`, `2027-01-08, 01:00 AM IST`, and `2027-01-11, 04:30 AM IST` accurately.
- **Security & Confirmation:** Nonexistent buyer lookups, invalid Visit IDs, unrelated organization Task IDs, and write-confirmation prompts all failed closed without modifying any Salesforce records.
