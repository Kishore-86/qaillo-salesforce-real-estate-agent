# Qaillo — Phase 9: LWC Sales Workspace

**Release:** `v1.0.0`  
**Phase:** Phase 9 — Lightning Web Components & Sales Workspace  
**Target Org:** `qaillo-dev` (`00Dg5000001DayGEAS`)  

---

## 1. Component Hierarchy & Responsibilities (7 LWCs)

```text
Qaillo_Workspace (FlexiPage / CustomTab)
└── qailloDashboard (Main Workspace & KPIs)
    ├── buyerOverview (Profile, Budget, Lead/Contact Link, Interests)
    ├── propertyRecommendations (Apex-Ranked Matches, Scores & Reasons)
    ├── propertyInventory (Filterable/Paginated Property__c Search)
    ├── propertyComparison (Side-by-Side 2–5 Property Comparison)
    ├── propertyVisitManager (Schedule / Reschedule / Cancel Visits)
    └── buyerActivityTimeline (Chronological Interests, Visits, Feedback, Tasks)
```

| Component | Purpose | Reused Apex / Controller |
|---|---|---|
| `qailloDashboard` | Live KPI cards, buyer selector, high-priority buyers, recent activity, tabbed navigation | `QailloWorkspaceController.getDashboardSummary`, `getBuyerOverview` |
| `propertyInventory` | Search/filter `Property__c` (city, type, max budget, bedrooms, availability), pagination, compare selection | `PropertyRecommendationController.searchProperties` (`PropertySearchService`) |
| `propertyRecommendations` | Ranked recommendations, Apex match score & reasons, compare & record navigation | `PropertyRecommendationController.getRecommendationsForBuyer` (`PropertyMatchingService`) |
| `buyerOverview` | Buyer profile, budget range, Lead/Contact navigation, registered interests | `QailloWorkspaceController.getBuyerOverview` (`BuyerProfileService`) |
| `propertyComparison` | Side-by-side table of 2–5 properties, factual differences, explicit `Not specified` for missing values | `PropertyRecommendationController.compareProperties` (`PropertyComparisonService`) |
| `propertyVisitManager` | Filter visits by status; Schedule (with `checkVisitSlot`), Reschedule, Cancel with confirmation modal & `refreshApex` | `QailloWorkspaceController.getVisits`, `checkVisitSlot`, `scheduleVisit`, `rescheduleVisit`, `cancelVisit` (`PropertyVisitService`) |
| `buyerActivityTimeline` | Chronological timeline of `Property_Interest__c`, `Property_Visit__c`, `Property_Feedback__c`, `Task` | `QailloWorkspaceController.getBuyerOverview` (`QailloGetBuyerActivityAction`) |

---

## 2. Apex UI Controller (`QailloWorkspaceController`)

- [QailloWorkspaceController.cls](file:///c:/Users/smran/qaillo/force-app/main/default/classes/QailloWorkspaceController.cls): `with sharing`, `WITH USER_MODE`, aggregate `COUNT()` queries, typed DTOs (`DashboardSummaryDTO`, `BuyerOverviewDTO`, `VisitRowDTO`, `ActivityItemDTO`), `@AuraEnabled(cacheable=true)` only on read-only methods (`getDashboardSummary`, `getBuyerOverview`, `getVisits`), non-cacheable `@AuraEnabled` for visit slot checks and mutations delegating to `PropertyVisitService`.
- **Dashboard Metric Definitions**:
  1. **Available Properties**: `COUNT()` of `Property__c` where `Availability_Status__c = 'Available'`.
  2. **Registered Buyers**: `COUNT()` of accessible `Buyer_Profile__c` records.
  3. **Upcoming Visits**: `COUNT()` of `Property_Visit__c` where `Visit_Status__c IN ('Scheduled','Rescheduled')` and `Visit_DateTime__c >= System.now()`.
  4. **Pending Follow-Ups**: `COUNT()` of open `Task` records owned by `UserInfo.getUserId()`.
  5. **High-Priority Buyers**: Active `Property_Interest__c` (`Interest_Status__c != 'Withdrawn'`) where `Interest_Status__c = 'Offer Stage' OR Match_Score__c >= 85 OR Buyer_Profile__r.Purchase_Timeline__c = 'Immediate'`.

---

## 3. LWC & Agentforce Integration

Both Agentforce and the LWC workspace read and write the **exact same Salesforce records** through shared Phase 4 Apex services (`PropertySearchService`, `PropertyMatchingService`, `PropertyComparisonService`, `BuyerProfileService`, `PropertyVisitService`). After visit mutations, `propertyVisitManager` calls `refreshApex()` and dispatches `visitupdated` to `qailloDashboard` so KPI metrics and timelines refresh immediately.

---

## 4. Security Implementation

- All Apex controllers (`QailloWorkspaceController`, `PropertyRecommendationController`) use `with sharing`, `WITH USER_MODE`, and explicit `isAccessible()` checks.
- `Qaillo_Administrator` and `Qaillo_Sales_Representative` Permission Sets grant `<classAccesses>` to both controllers.
- Verified via `System.runAs()` in [QailloWorkspaceControllerTest.cls](file:///c:/Users/smran/qaillo/force-app/main/default/classes/QailloWorkspaceControllerTest.cls) across Admin, Sales Representative, and restricted Standard User personas.

---

## 5. Testing & Deployment Verification

- **LWC Jest Tests (`npm test`)**: **7/7 Test Suites Passed, 10/10 Tests Passed** (`15.874 s`) covering rendering, KPIs, filters, empty/error states, comparison table, confirmation modal, and accessibility (`role="alert"`, `role="dialog"`, `aria-label`).
- **Apex & Security Tests (`Deploy ID: 0Afg500000HykkXCAR`)**: **24/24 Passed, 0 Failed** (`23,537 ms`) across all 8 test suites.
- **Org Deployment**: All 7 LWCs, `Qaillo_Workspace` FlexiPage & Tab, `QailloWorkspaceController`, and updated Permission Sets deployed and verified in `qaillo-dev`.

---

## 6. Known Limitations

- Sample data in `data/` has not yet been imported into `qaillo-dev`, so live workspace KPIs reflect empty inventory until sample data or production records are loaded.
- Visual browser walkthrough of `Qaillo_Workspace` in Lightning Experience should be performed during final org acceptance (Phase 10/11).
