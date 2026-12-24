# Qaillo — Data Model Specification

**Release:** `v1.0.0`  
**Note:** Field-level API names, exact data types, and picklist values below are **proposed specifications** to be verified and finalized during **Phase 3 (Data Model and Sample Inventory)** in the target Salesforce org.

---

## 1. Approved Object Inventory

### Custom Objects (5)
| API Name | Purpose | Activities Enabled |
|---|---|---|
| `Property__c` | Real estate property inventory (listings, pricing, location, specs, availability) | Recommended (`true`) |
| `Buyer_Profile__c` | Buyer requirements, budget, preferred locations, and qualification status | Recommended (`true`) |
| `Property_Visit__c` | Scheduled, rescheduled, completed, and cancelled property visit appointments | Recommended (`true`) |
| `Property_Feedback__c` | Buyer-provided post-visit ratings, comments, and next actions | Optional |
| `Property_Interest__c` | Tracks a buyer's interest and Apex match score for a specific property | Optional |

### Standard Objects (4)
| Object | Purpose in Qaillo |
|---|---|
| `Lead` | Prospective buyers not yet converted |
| `Contact` | Existing/converted buyers |
| `Account` | Business or household/customer relationships where appropriate |
| `Task` | Follow-up activities assigned to sales representatives (`WhoId` → `Lead`/`Contact`; `WhatId` → `Buyer_Profile__c` / `Property__c` / `Property_Visit__c`) |

*Decision Note (Phase 3 Verification)*: Scoring weights (30/25/20/15/10) will be stored in a Custom Metadata Type (e.g., `Qaillo_Scoring_Weight__mdt`) rather than hardcoded in Apex.

---

## 2. Entity Relationship Diagram

```mermaid
erDiagram
    Lead ||--o{ Buyer_Profile__c : "Lead__c (optional lookup)"
    Contact ||--o{ Buyer_Profile__c : "Contact__c (optional lookup)"
    Account ||--o{ Contact : "standard AccountId"

    Buyer_Profile__c ||--o{ Property_Interest__c : "Buyer_Profile__c"
    Property__c ||--o{ Property_Interest__c : "Property__c"

    Buyer_Profile__c ||--o{ Property_Visit__c : "Buyer_Profile__c"
    Property__c ||--o{ Property_Visit__c : "Property__c"

    Buyer_Profile__c ||--o{ Property_Feedback__c : "Buyer_Profile__c"
    Property__c ||--o{ Property_Feedback__c : "Property__c"
    Property_Visit__c ||--o{ Property_Feedback__c : "Property_Visit__c"

    Lead ||--o{ Task : "WhoId"
    Contact ||--o{ Task : "WhoId"
    Buyer_Profile__c ||--o{ Task : "WhatId"
```

---

## 3. Proposed Object & Field Specifications

### 3.1 `Property__c`
| Proposed Field | Proposed Type | Purpose / Notes |
|---|---|---|
| `Name` | Text (Standard) | Property title / listing name |
| `Property_Type__c` | Picklist | e.g., `Apartment`, `Villa`, `Independent House`, `Plot`, `Penthouse` |
| `City__c` | Text / Picklist | City name (e.g., `Chennai`) |
| `Location__c` | Text | Locality / neighborhood (e.g., `Adyar`, `Velachery`) |
| `Price__c` | Currency | Listing price |
| `Bedrooms__c` | Number (2, 0) | Number of bedrooms (e.g., `2` for 2BHK) |
| `Bathrooms__c` | Number (2, 0) | Number of bathrooms |
| `Area_SqFt__c` | Number (10, 2) | Built-up / carpet area in sq. ft. |
| `Amenities__c` | Multi-Select Picklist / Long Text | e.g., `Near Schools`, `Parking`, `Gym`, `Security`, `Lift` *(verify storage format in Phase 3)* |
| `Availability_Status__c` | Picklist | `Available`, `Reserved`, `Sold`, `Unavailable` |
| `Description__c` | Long Text Area | Listing summary |

### 3.2 `Buyer_Profile__c`
| Proposed Field | Proposed Type | Purpose / Notes |
|---|---|---|
| `Name` | Auto-Number / Text | Profile identifier or buyer display name |
| `Buyer_Name__c` | Text | Buyer full name |
| `Lead__c` | Lookup (`Lead`) | Optional link to prospective buyer `Lead` |
| `Contact__c` | Lookup (`Contact`) | Optional link to existing buyer `Contact` |
| `Email__c` | Email | Lookup/matching key for buyer resolution |
| `Phone__c` | Phone | Lookup/matching key for buyer resolution |
| `Budget_Min__c` | Currency | Minimum budget |
| `Budget_Max__c` | Currency | Maximum strict budget |
| `Preferred_City__c` | Text / Picklist | Target city |
| `Preferred_Locations__c` | Text / Long Text | Comma-separated or multi-value preferred localities |
| `Property_Type__c` | Picklist | Preferred property type |
| `Bedrooms_Required__c` | Number (2, 0) | Required bedrooms |
| `Preferred_Amenities__c` | Multi-Select Picklist / Text | Desired amenities (e.g., `Near Schools`) |
| `Purchase_Timeline__c` | Picklist | e.g., `Immediate`, `1-3 Months`, `3-6 Months`, `6+ Months` |
| `Buyer_Status__c` | Picklist | e.g., `Active`, `Shortlisting`, `Visiting`, `Closed`, `Inactive` |

### 3.3 `Property_Visit__c`
| Proposed Field | Proposed Type | Purpose / Notes |
|---|---|---|
| `Name` | Auto-Number | Visit reference number |
| `Buyer_Profile__c` | Lookup / Master-Detail (`Buyer_Profile__c`) | Buyer attending the visit |
| `Property__c` | Lookup (`Property__c`) | Property being visited |
| `Visit_DateTime__c` | Date/Time | Scheduled start date and time |
| `Visit_Status__c` | Picklist | `Scheduled`, `Rescheduled`, `Completed`, `Cancelled`, `No-Show` |
| `Assigned_Rep__c` | Lookup (`User`) | Sales representative conducting the visit |
| `Cancellation_Reason__c` | Text | Populated when `Visit_Status__c = 'Cancelled'` |
| `Notes__c` | Long Text Area | Visit instructions or notes |

### 3.4 `Property_Feedback__c`
| Proposed Field | Proposed Type | Purpose / Notes |
|---|---|---|
| `Name` | Auto-Number | Feedback reference |
| `Buyer_Profile__c` | Lookup (`Buyer_Profile__c`) | Buyer providing feedback |
| `Property__c` | Lookup (`Property__c`) | Property evaluated |
| `Property_Visit__c` | Lookup (`Property_Visit__c`) | Associated visit record |
| `Rating__c` | Number (1, 0) / Picklist | Rating (e.g., `1`–`5`) |
| `Comments__c` | Long Text Area | Buyer-provided comments |
| `Interest_Level__c` | Picklist | `High`, `Medium`, `Low`, `Not Interested` |
| `Next_Action__c` | Text | Agreed follow-up action |

### 3.5 `Property_Interest__c`
| Proposed Field | Proposed Type | Purpose / Notes |
|---|---|---|
| `Name` | Auto-Number | Interest reference |
| `Buyer_Profile__c` | Lookup / Master-Detail (`Buyer_Profile__c`) | Interested buyer |
| `Property__c` | Lookup (`Property__c`) | Target property |
| `Match_Score__c` | Number (5, 2) | Apex-calculated match score (0–100) |
| `Interest_Status__c` | Picklist | `Interested`, `Shortlisted`, `Visit Requested`, `Offer Stage`, `Withdrawn` |
| `Last_Interaction_Date__c` | Date/Time | Timestamp of latest buyer-property interaction |

---

## 4. Relationship Design & Verification Points

1. **Buyer-to-Lead / Contact Relationship**:
   - Salesforce does not support a single custom polymorphic lookup pointing to both `Lead` and `Contact`.
   - `Buyer_Profile__c` therefore uses two optional lookups: `Lead__c` and `Contact__c`.
   - *Phase 3 Verification*: Confirm whether a validation rule should enforce `NOT(ISBLANK(Lead__c)) || NOT(ISBLANK(Contact__c))` or allow standalone `Buyer_Profile__c` during early anonymous discovery until Lead/Contact is linked.
2. **Lookup vs. Master-Detail**:
   - Using **Lookup** relationships between `Buyer_Profile__c` / `Property__c` and child objects (`Property_Visit__c`, `Property_Interest__c`, `Property_Feedback__c`) provides independent sharing flexibility and prevents accidental cascade-delete of historical visit/feedback records.
   - *Phase 3 Verification*: Confirm whether roll-up summaries are needed on `Buyer_Profile__c` (which would favor Master-Detail) or if Apex/SOQL aggregation suffices (favoring Lookup).
3. **Standard `Task` Linkage**:
   - `Task.WhoId` links to `Lead` or `Contact`.
   - `Task.WhatId` links to `Buyer_Profile__c`, `Property__c`, or `Property_Visit__c` (requires `enableActivities = true` on those custom objects).

---

## 5. Data Integrity, Validation & Security

- **Validation Rules (Planned for Phase 3)**:
  - `Property__c`: `Price__c > 0`, `Bedrooms__c >= 0`, `Area_SqFt__c > 0`.
  - `Buyer_Profile__c`: `Budget_Max__c >= Budget_Min__c` (when both populated).
  - `Property_Visit__c`: Prevent scheduling on past dates on creation; require `Cancellation_Reason__c` when `Visit_Status__c == 'Cancelled'`.
  - `Property_Feedback__c`: `Rating__c` between `1` and `5`.
- **Duplicate Prevention**:
  - Apex `BuyerProfileService` checks `Email__c` / `Phone__c` / `Lead__c` / `Contact__c` before `Buyer_Profile__c` creation.
  - `Qaillo_RegisterPropertyInterest` checks for existing active `Property_Interest__c` for the same `(Buyer_Profile__c, Property__c)` pair.
- **Security Considerations**:
  - Object-level CRUD, field-level FLS, and record-level sharing are enforced via `with sharing`, `WITH USER_MODE`, and dedicated Permission Sets (`Qaillo_Sales_User`, `Qaillo_Agent_User`).
