# Qaillo — Phase 3: Data Foundation

**Release:** `v1.0.0`  
**Phase:** Phase 3 — Data Model and Sample Inventory  
**Target Org:** `qaillo-dev` (`00Dg5000001DayGEAS`)  

---

## 1. Custom Objects Implemented (5)

| Object API Name | Label | Name Field | Sharing Model | Activities Enabled | Purpose |
|---|---|---|---|---|---|
| `Property__c` | Property | `Name` (Text) | `Read` | `true` | Real estate property inventory |
| `Buyer_Profile__c` | Buyer Profile | `BP-{0000}` (AutoNumber) | `Private` | `true` | Buyer budget, location, and property requirements |
| `Property_Visit__c` | Property Visit | `PV-{0000}` (AutoNumber) | `Private` | `true` | Scheduled, rescheduled, completed, and cancelled visits |
| `Property_Feedback__c` | Property Feedback | `PF-{0000}` (AutoNumber) | `Private` | `false` | Post-visit buyer rating, comments, and next actions |
| `Property_Interest__c` | Property Interest | `PI-{0000}` (AutoNumber) | `Private` | `false` | Tracks buyer interest and Apex match score per property |

No unnecessary custom objects were created; standard `Lead`, `Contact`, `Account`, and `Task` are reused.

---

## 2. Fields and Field Types

### `Property__c`
- `Name` (Text, standard) — Property Name
- `Property_Type__c` (Picklist: `Apartment`, `Villa`, `Independent House`, `Plot`, `Penthouse`)
- `City__c` (Text, 80)
- `Location__c` (Text, 120)
- `Price__c` (Currency, 16,2)
- `Bedrooms__c` (Number, 2,0)
- `Bathrooms__c` (Number, 2,0)
- `Area_SqFt__c` (Number, 10,2)
- `Amenities__c` (MultiselectPicklist: `Near Schools`, `Parking`, `Gym`, `Security`, `Lift`, `Swimming Pool`, `Power Backup`, `Club House`, `Park`, `Metro Access`)
- `Availability_Status__c` (Picklist: `Available` [default], `Reserved`, `Sold`, `Unavailable`)
- `Description__c` (LongTextArea, 5000)

### `Buyer_Profile__c`
- `Buyer_Name__c` (Text, 120)
- `Lead__c` (Lookup → `Lead`, `SetNull`)
- `Contact__c` (Lookup → `Contact`, `SetNull`)
- `Email__c` (Email)
- `Phone__c` (Phone)
- `Budget_Min__c` (Currency, 16,2)
- `Budget_Max__c` (Currency, 16,2)
- `Preferred_City__c` (Text, 80)
- `Preferred_Locations__c` (Text, 255)
- `Property_Type__c` (Picklist: `Apartment`, `Villa`, `Independent House`, `Plot`, `Penthouse`)
- `Bedrooms_Required__c` (Number, 2,0)
- `Preferred_Amenities__c` (MultiselectPicklist — aligned with `Property__c.Amenities__c`)
- `Purchase_Timeline__c` (Picklist: `Immediate`, `1-3 Months` [default], `3-6 Months`, `6+ Months`)
- `Buyer_Status__c` (Picklist: `Active` [default], `Shortlisting`, `Visiting`, `Closed`, `Inactive`)

### `Property_Visit__c`
- `Buyer_Profile__c` (Lookup → `Buyer_Profile__c`, `SetNull`)
- `Property__c` (Lookup → `Property__c`, `SetNull`)
- `Visit_DateTime__c` (DateTime)
- `Visit_Status__c` (Picklist: `Scheduled` [default], `Rescheduled`, `Completed`, `Cancelled`, `No-Show`)
- `Assigned_Rep__c` (Lookup → `User`, `SetNull`)
- `Cancellation_Reason__c` (Text, 255)
- `Notes__c` (LongTextArea, 2000)

### `Property_Feedback__c`
- `Buyer_Profile__c` (Lookup → `Buyer_Profile__c`, `SetNull`)
- `Property__c` (Lookup → `Property__c`, `SetNull`)
- `Property_Visit__c` (Lookup → `Property_Visit__c`, `SetNull`)
- `Rating__c` (Number, 1,0)
- `Comments__c` (LongTextArea, 5000)
- `Interest_Level__c` (Picklist: `High`, `Medium`, `Low`, `Not Interested`)
- `Next_Action__c` (Text, 255)

### `Property_Interest__c`
- `Buyer_Profile__c` (Lookup → `Buyer_Profile__c`, `SetNull`)
- `Property__c` (Lookup → `Property__c`, `SetNull`)
- `Match_Score__c` (Number, 5,2)
- `Interest_Status__c` (Picklist: `Interested` [default], `Shortlisted`, `Visit Requested`, `Offer Stage`, `Withdrawn`)
- `Last_Interaction_Date__c` (DateTime)

---

## 3. Relationship Design

All relationships use **Lookup** (`SetNull` on delete) rather than Master-Detail to preserve historical visit/feedback records and allow independent `Private` sharing rules:
- `Buyer_Profile__c.Lead__c` → `Lead`
- `Buyer_Profile__c.Contact__c` → `Contact`
- `Property_Visit__c.Buyer_Profile__c` → `Buyer_Profile__c`
- `Property_Visit__c.Property__c` → `Property__c`
- `Property_Visit__c.Assigned_Rep__c` → `User`
- `Property_Feedback__c.Buyer_Profile__c` → `Buyer_Profile__c`
- `Property_Feedback__c.Property__c` → `Property__c`
- `Property_Feedback__c.Property_Visit__c` → `Property_Visit__c`
- `Property_Interest__c.Buyer_Profile__c` → `Buyer_Profile__c`
- `Property_Interest__c.Property__c` → `Property__c`

---

## 4. Validation Rules Implemented (16)

| Object | Validation Rule | Enforces |
|---|---|---|
| `Property__c` | `Price_Must_Be_Positive` | `Price__c > 0` and not blank |
| `Property__c` | `Bedrooms_Non_Negative` | `Bedrooms__c >= 0` |
| `Property__c` | `Bathrooms_Non_Negative` | `Bathrooms__c >= 0` |
| `Property__c` | `Area_Must_Be_Positive` | `Area_SqFt__c > 0` |
| `Buyer_Profile__c` | `Require_Lead_Or_Contact_Exclusive` | Exactly one of `Lead__c` or `Contact__c` is populated |
| `Buyer_Profile__c` | `Budget_Min_Not_Exceed_Max` | `Budget_Min__c <= Budget_Max__c` |
| `Buyer_Profile__c` | `Budget_Values_Valid` | `Budget_Min__c >= 0` and `Budget_Max__c > 0` |
| `Buyer_Profile__c` | `Bedrooms_Required_Non_Negative` | `Bedrooms_Required__c >= 0` |
| `Property_Visit__c` | `Visit_Required_Fields` | `Buyer_Profile__c`, `Property__c`, `Visit_DateTime__c` required |
| `Property_Visit__c` | `Visit_DateTime_Valid_On_Create` | New visits must have `Visit_DateTime__c >= NOW()` |
| `Property_Visit__c` | `Cancellation_Reason_Required` | `Cancellation_Reason__c` required when `Visit_Status__c = 'Cancelled'` |
| `Property_Feedback__c` | `Feedback_Required_Lookups` | `Buyer_Profile__c`, `Property__c`, `Property_Visit__c` required |
| `Property_Feedback__c` | `Feedback_Visit_Integrity` | Visit must belong to the same `Buyer_Profile__c` and `Property__c` |
| `Property_Feedback__c` | `Rating_Between_1_And_5` | `Rating__c` between `1` and `5` |
| `Property_Interest__c` | `Interest_Required_Lookups` | `Buyer_Profile__c` and `Property__c` required |
| `Property_Interest__c` | `Match_Score_Range` | `Match_Score__c` between `0` and `100` |

---

## 5. Permission Set Design

1. **`Qaillo_Administrator`** ([Qaillo_Administrator.permissionset-meta.xml](file:///c:/Users/smran/qaillo/force-app/main/default/permissionsets/Qaillo_Administrator.permissionset-meta.xml))
   - Full CRUD + `View All` + `Modify All` on all 5 Qaillo custom objects and full FLS on all custom fields.
   - Read/Create/Edit on `Lead`, `Contact`, `Account`.
2. **`Qaillo_Sales_Representative`** ([Qaillo_Sales_Representative.permissionset-meta.xml](file:///c:/Users/smran/qaillo/force-app/main/default/permissionsets/Qaillo_Sales_Representative.permissionset-meta.xml))
   - **Read-only** on `Property__c` (cannot create/edit/delete inventory).
   - Create/Read/Edit (no Delete, no View All / Modify All) on `Buyer_Profile__c`, `Property_Visit__c`, `Property_Feedback__c`, `Property_Interest__c`.
   - `Property_Interest__c.Match_Score__c` is **read-only** for Sales Reps so Apex-calculated scores cannot be manually altered.
   - Create/Read/Edit on `Lead` and `Contact`; Read-only on `Account`.

---

## 6. Record Access & Sharing Strategy

- **Existing Org-Wide Defaults (Preserved)**:
  - `Account`: `Edit` | `Contact`: `ControlledByParent` | `Lead`: `ReadEditTransfer`
- **Qaillo Custom Objects**:
  - `Property__c`: OWD `Read` (all sales reps can view/search inventory; only Admins/owners edit).
  - `Buyer_Profile__c`, `Property_Visit__c`, `Property_Feedback__c`, `Property_Interest__c`: OWD `Private` (least-privilege).
- **Sharing Between Representatives**:
  - Record access flows through standard Role Hierarchy (managers see subordinates' records) and optional Owner-Based or Criteria-Based Sharing Rules (e.g., sharing `Buyer_Profile__c` / `Property_Visit__c` with a Sales Team Public Group when collaborative coverage is required), plus manual/Apex sharing if an assigned rep changes on `Property_Visit__c`.

---

## 7. Sample Data Structure & Loading Sequence

Sample data files are stored in `data/`:
- [Property__c.json](file:///c:/Users/smran/qaillo/data/Property__c.json): **16** Chennai properties across 16 localities (`Apartment`, `Villa`, `Independent House`, `Plot`, `Penthouse`; 1BHK–4BHK; ₹38L–₹2.4Cr; `Available`, `Reserved`, `Sold`, `Unavailable`).
- [Lead.json](file:///c:/Users/smran/qaillo/data/Lead.json): **5** prerequisite `Lead` records (with `Email` and `Phone` populated).
- [Buyer_Profile__c.json](file:///c:/Users/smran/qaillo/data/Buyer_Profile__c.json): **5** `Buyer_Profile__c` records referencing `@LeadRef1`–`@LeadRef5`.
- [Property_Interest__c.json](file:///c:/Users/smran/qaillo/data/Property_Interest__c.json): **5** `Property_Interest__c` records.
- [Property_Visit__c.json](file:///c:/Users/smran/qaillo/data/Property_Visit__c.json): **3** `Property_Visit__c` records with future dates.
- [Property_Feedback__c.json](file:///c:/Users/smran/qaillo/data/Property_Feedback__c.json): **3** `Property_Feedback__c` records matching each visit's buyer and property.
- [qaillo-sample-data-plan.json](file:///c:/Users/smran/qaillo/data/qaillo-sample-data-plan.json): Tree import plan (`Property__c` → `Lead` → `Buyer_Profile__c` → `Property_Interest__c` → `Property_Visit__c` → `Property_Feedback__c`).

**Command to load (after explicit approval):**
```powershell
sf data import tree --target-org qaillo-dev --plan data/qaillo-sample-data-plan.json
```

*Note: Sample data has **not** been loaded into `qaillo-dev` yet, awaiting explicit approval.*

---

## 8. Deployment & Verification Results

- **Deploy Command**:
  `sf project deploy start --target-org qaillo-dev --source-dir force-app/main/default/objects --source-dir force-app/main/default/permissionsets --wait 10`
- **Deploy Result**: **Succeeded** (`Deploy ID: 0Afg500000HygqbCAB`, `66/66` components deployed in `15.99s`).
- **Permission Set Assignment**: `Qaillo_Administrator` assigned to `kishore341@agentforce.com`; `ObjectPermissions` query returned all `16` expected permission rows across `Qaillo_Administrator` and `Qaillo_Sales_Representative`.
- **CRUD, Relationships & Validation Verification**: Executed [verify_phase3.apex](file:///c:/Users/smran/qaillo/scripts/apex/verify_phase3.apex) inside a `Savepoint` + `Database.rollback(sp)` transaction:
  - `POSITIVE_CRUD_OK`: Created and updated `Property__c`, `Lead`, `Buyer_Profile__c`, `Property_Interest__c`, `Property_Visit__c`, and `Property_Feedback__c` with valid relationships.
  - `VR_PASSED_COUNT=8/8`: Confirmed all 8 tested validation rules rejected invalid data (zero price, missing Lead/Contact, min > max budget, past visit date, cancelled visit without reason, rating > 5, match score > 100, and cross-record feedback/visit mismatch).

---

## 9. Known Limitations / Org-Specific Observations

1. **Pre-existing `Property__c` & `Lead` Rules in `qaillo-dev`**:
   - `qaillo-dev` contained pre-existing `Property__c` fields (`Address__c`, `State__c` [required], `Postal_Code__c` [required], `Rent__c`) and active validation rules (`VR_Property_Address_Required`, `VR_Property_Rent_Positive`), plus a `Lead` validation rule requiring Email or Phone.
   - These were preserved without weakening org security. Before loading `data/Property__c.json` into `qaillo-dev` specifically, `Address__c`, `State__c`, `Postal_Code__c`, and `Rent__c` should either be added to a `qaillo-dev`-specific import copy or handled per org policy (clean orgs without those pre-existing fields can import `data/Property__c.json` directly as-is).
2. **Sample Data Not Loaded**: Per Phase 3 instructions, `data/qaillo-sample-data-plan.json` has not been imported into `qaillo-dev` pending explicit approval.
