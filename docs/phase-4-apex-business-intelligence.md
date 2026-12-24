# Qaillo — Phase 4: Apex Business Intelligence Engine

**Release:** `v1.0.0`  
**Phase:** Phase 4 — Core Apex Services, Scoring Metadata & Unit Tests  
**Target Org:** `qaillo-dev` (`00Dg5000001DayGEAS`)  

---

## 1. Apex Architecture

All Phase 4 classes live under `force-app/main/default/classes/` and follow `with sharing`, `WITH USER_MODE`, bulk-safe SOQL/DML, and explicit validation/exception boundaries.

### Service Classes (7)
| Class | Responsibility |
|---|---|
| `PropertySearchService` | Searches `Property__c` inventory with selective bind-variable SOQL, strict availability/max-price gates, and deterministic ordering. |
| `PropertyScoringService` | Loads & validates `Qaillo_Scoring_Weight__mdt` and computes deterministic per-criterion & weighted scores (0–100). |
| `PropertyMatchingService` | Orchestrates `BuyerProfileService` + `PropertySearchService` + `PropertyScoringService` and ranks results deterministically. |
| `PropertyComparisonService` | Compares 2 to 5 `Property__c` records side by side using actual Salesforce fields without inventing missing values. |
| `BuyerProfileService` | Retrieves, looks up (by ID, email, or phone), and validates `Buyer_Profile__c` records and requirements. |
| `PropertyVisitService` | Checks `Property_Visit__c` availability and executes schedule, reschedule, and cancel operations with conflict & concurrency checks. |
| `PropertyRecommendationController` | `@AuraEnabled(cacheable=true)` read-only controller exposing recommendations, comparison, and search to LWC. |

### DTOs & Custom Exceptions
- **DTOs**: `PropertySummary`, `PropertySearchRequest`, `PropertySearchResult`, `BuyerRequirementsDTO`, `PropertyScoreBreakdown`, `PropertyMatchResult`, `PropertyComparisonResult`, `PropertyVisitRequest`, `PropertyVisitResult`.
- **Exceptions**: `QailloValidationException`, `QailloPropertyException`, `QailloVisitException`.

---

## 2. Configurable Scoring Metadata (`Qaillo_Scoring_Weight__mdt`)

- **Metadata Type**: [Qaillo_Scoring_Weight__mdt](file:///c:/Users/smran/qaillo/force-app/main/default/objects/Qaillo_Scoring_Weight__mdt/Qaillo_Scoring_Weight__mdt.object-meta.xml) with fields `Criterion__c` (Text, Unique, Required), `Weight__c` (Number 5,2, Required), and `Is_Active__c` (Checkbox).
- **Default Records** (`force-app/main/default/customMetadata/`):
  - `Budget`: `30.00%`
  - `Location`: `25.00%`
  - `PropertyType`: `20.00%`
  - `Bedrooms`: `15.00%`
  - `Amenities`: `10.00%`
- **Validation**: `PropertyScoringService.getValidatedWeights()` verifies all 5 criteria are active, non-negative, non-duplicated, and sum to `100.00%` (within `0.01`). Any invalid configuration throws `QailloValidationException` (no silent fallback to hardcoded weights).
- **Security**: `Qaillo_Administrator` and `Qaillo_Sales_Representative` Permission Sets grant `<customMetadataTypeAccesses>` to `Qaillo_Scoring_Weight__mdt`.
- **Admin Updates**: Administrators can adjust `Weight__c` values in Setup → Custom Metadata Types → *Qaillo Scoring Weight* as long as the 5 active weights continue to total `100%`.

---

## 3. Scoring Formulas & Edge Cases

Each criterion is scored on a `0.00`–`100.00` raw scale, multiplied by `Weight__c / 100`, rounded (`RoundingMode.HALF_UP` to 2 decimals), and summed into `totalScore` (`0.00`–`100.00`):

1. **Budget (`30%`)**:
   - Missing `Property__c.Price__c` or both `budgetMin`/`budgetMax` null → `0`.
   - `Price__c > budgetMax` → `0` (also strictly excluded in `PropertyMatchingService`).
   - `Price__c` within `[budgetMin, budgetMax]` (or `<= budgetMax` when only max is specified) → `100`.
   - `Price__c < budgetMin` (still `<= budgetMax`) → proportional `(Price__c / budgetMin) * 100`.
2. **Location (`25%`)**:
   - Missing `preferredCity` or `Property__c.City__c`, or city mismatch → `0`.
   - City matches & `preferredLocations` blank → `100`.
   - City matches & `Property__c.Location__c` matches a comma-separated preferred location → `100`; city matches only → `50`.
3. **Property Type (`20%`)**: Exact case-insensitive match → `100`; missing or mismatch → `0`.
4. **Bedrooms (`15%`)**: Missing either → `0`; `Bedrooms__c == bedroomsRequired` → `100`; `Bedrooms__c > bedroomsRequired` → `80`; `Bedrooms__c < bedroomsRequired` → `0`.
5. **Amenities (`10%`)**: Missing `preferredAmenities` or `Property__c.Amenities__c` → `0` (missing requirements/attributes never earn positive points); otherwise `(matchedCount / requestedCount) * 100`.

### Matching & Tie-Breaking
- Unavailable properties (`Availability_Status__c != 'Available'`) and properties exceeding `budgetMax` are excluded before scoring.
- Ranking sort order: `overallScore DESC`, then `price ASC`, then `name ASC`.

---

## 4. Visit Scheduling Policy & Concurrency

- **Conflict Window**: A `Property__c` (or `Assigned_Rep__c`) cannot have two active (`Scheduled` or `Rescheduled`) visits within `±59 minutes` of `Visit_DateTime__c`.
- **Status Transitions**: Only `Scheduled` or `Rescheduled` visits can be rescheduled or cancelled; past dates are rejected on schedule/reschedule; `Cancellation_Reason__c` is mandatory on cancel.
- **Concurrency Safeguard**: `scheduleVisit` and `rescheduleVisit` lock the parent `Property__c` record with `SOQL ... FOR UPDATE` before re-checking conflicts and executing DML. (Cross-property rep conflicts across simultaneous different-property bookings remain bounded by standard Salesforce row-lock scope.)

---

## 5. Security Decisions

- All 7 service/controller classes are declared `with sharing`.
- All SOQL queries use `WITH USER_MODE` and bind variables only.
- DML operations in `PropertyVisitService` use `Security.stripInaccessible(AccessType.CREATABLE / UPDATABLE, ...)` and explicit `isCreateable()` / `isUpdateable()` checks.
- `PropertyRecommendationController` exposes only `@AuraEnabled(cacheable=true)` read-only methods and wraps errors in `AuraHandledException`.

---

## 6. Deployment & Test Verification Results

- **Deployments**:
  - Full Phase 4 deploy (`Deploy ID: 0Afg500000HyhjRCAR`): `36/36` components succeeded.
  - Final test fix deploy (`Deploy ID: 0Afg500000HyhoHCAR`): `PropertyComparisonAndBuyerTest` (`MIXED_DML_OPERATION` resolved by creating `User` prior to `Property__c` DML).
- **Test Execution** (`sf apex run test`, Run ID `707g500001FAY2Z`, `3747 ms`):
  - **12 / 12 Passed (100% Pass Rate, 0 Failures)** across `PropertySearchAndScoringTest`, `PropertyComparisonAndBuyerTest`, `PropertyVisitServiceTest`, and `QailloSetupVerifierTest`.
- **Verified Code Coverage**:
  - `PropertyRecommendationController`: `100%`
  - `PropertyComparisonService`: `98%`
  - `PropertyMatchingService`: `88%`
  - `PropertyVisitService`: `87%`
  - `PropertySearchService`: `83%`
  - `BuyerProfileService`: `80%`
  - `PropertyScoringService`: `79%`
- **CMT Query Verification**: All 5 `Qaillo_Scoring_Weight__mdt` records (`Budget: 30`, `Location: 25`, `PropertyType: 20`, `Bedrooms: 15`, `Amenities: 10`) verified active in `qaillo-dev`.

---

## 7. Known Limitations

- In `qaillo-dev`, pre-existing `Property__c` fields (`State__c`, `Postal_Code__c`, `Address__c`, `Rent__c`) are populated dynamically in `QailloTestDataFactory` so tests remain portable across both `qaillo-dev` and clean orgs.
- LWC components, Flows, and Agentforce actions are intentionally deferred to Phases 5–9.
