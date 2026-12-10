# Normalization: Smart Sports Facility Booking & Management System

## 1. Dataset overview

This dataset of three months of bookings (1 September 2026 to 30 November 2026) at a smart sports facility with a mobile booking app. All people and transactions are synthetic. Each row in the original flat file represents one booking.

- **File:** `ssfms_simple.csv`
- **Size:** 4,820 rows and 26 columns
- **Customers:** 330
- **Courts:** 10
- **Sports:** 5
- **Booking outcomes:** 4,017 completed, 548 cancelled and 255 no-show
- **Missing values:** None in the original flat file
- **Currency:** Generic currency units, not a specific currency
- **Source:** Dataset card supplied with the dataset

## 2. Problems in the original flat file

The original flat file is easy to analyse, but it repeats information and combines different facts in one table.

| Problem | Where it appears | Why it matters |
|---|---|---|
| Repeated customer data | Customer Name, Age Group and Customer Type repeat for each booking made by the same customer. There are 330 customers across 4,820 bookings. | A customer detail change must be made in many rows, creating a risk of inconsistent values. |
| Repeated court data | Sport repeats for every booking of the same court; the court's hourly rate is embedded in Original Price. | Court information is not stored in one place. |
| Multiple facts in one field | Discount Type can contain both the discount category and promo code, such as `Promo WELCOME10`. Membership / Package combines monthly plans and packages. | It is harder to filter and join the data, and the field does not contain one atomic value. |
| Placeholder text for missing values | `-`, `No discount` and `No plan` | These values look like real data. Missing optional values should be represented as `NULL` in the normalized design. |
| Stored calculated values | Day, Price Charged and Income Kept | These can be calculated from other fields and may become inconsistent if stored separately. |
| Yes/No stored as text | Reminder Opened | A Boolean or 0/1 value is more suitable for a yes/no flag. |

## 3. Functional dependencies found

The dependencies below were tested against all 4,820 rows. A violation means that one determinant value produced more than one dependent value. The dataset report recorded zero violations for the dependencies listed.

| If we know... | We know... | Groups tested | Violations | Meaning |
|---|---|---:|---:|---|
| Booking ID | All other columns | 4,820 | 0 | Booking ID is the primary key of the flat file. |
| Court | Sport | 10 | 0 | Court determines sport; this is a transitive dependency from Booking through Court to Sport. |
| Court | Hourly rate | 10 | 0 | The hourly rate belongs to the court. The rate is derived in the source analysis from Original Price divided by Hours Booked and the price multiplier. |
| Customer ID | Customer Name, Age Group and Customer Type | 330 | 0 | Customer ID determines customer details; these details belong in the Customers table. |
| Date | Day | 91 | 0 | Day of the week is derived from Date. |
| Day type and start hour | Price Time | 32 | 0 | The price tier is derived from the pricing rules. |
| Court and Price Time | Price per hour | 30 | 0 | The price per hour is determined by the court and pricing tier. |
| Promo code | Discount percentage | 3 | 0 | Each promo code has a fixed discount percentage. |
| Membership plan | Discount percentage | 3 | 0 | Each monthly membership plan has a fixed discount percentage. |
| Original Price and Discount Amount | Price Charged | 4,820 | 0 | Price Charged is calculated as Original Price minus Discount Amount, with the package-credit rule applied. |
| Price Charged and Refund | Income Kept | 4,820 | 0 | Income Kept is calculated as Price Charged minus Refund. |
| Status | Whether Cancel Reason is filled | 4,820 | 0 | A cancellation reason exists only when the booking status is Cancelled. |
| Payment Method, Refund and Price Charged | Payment Status | 4,820 | 0 | Payment Status follows the payment-status rules in the dataset. |

## 4. Normalization process

### 4.1 First Normal Form (1NF)

**Rule:** Each field must contain one atomic value, there must be no repeating groups, and each row must be uniquely identifiable.

**Changes made:**

1. Booking ID identifies each booking row.
2. Discount Type is separated into `discount_category` and `promo_code`. For example, `Promo WELCOME10` becomes `Promo` in `discount_category` and `WELCOME10` in `promo_code`.
3. Placeholder values such as `-`, `No discount` and `No plan` are represented as `NULL` where the value is optional.
4. Reminder Opened is represented as a Boolean/0-or-1 value instead of Yes/No text.

**Result:** The fields contain atomic values and each booking row is uniquely identified.

### 4.2 Second Normal Form (2NF)

**Rule:** The table must be in 1NF, and every non-key field must depend on the whole primary key. There must be no partial dependency on part of a composite key.

**Changes made:** The original flat file uses a single-column primary key, `Booking ID`. Since the key is not composite, a partial dependency on part of the key cannot occur.

**Result:** The 2NF requirement is met automatically once the table is in 1NF.

### 4.3 Third Normal Form (3NF)

**Rule:** The table must be in 2NF, and non-key fields must not depend on other non-key fields.

**Changes made:**

- Customer details were moved into `customers`.
- Court details and hourly rates were moved into `courts`.
- Pricing multipliers and pricing rules were moved into `price_tiers`.
- Membership and package rules were moved into `plans`.
- Promotional discount rules were moved into `promo_codes`.
- Payment method, payment status and refund information were moved into `payments`.
- Booking-specific information remains in `bookings`.
- Calculated columns Day, Price Charged and Income Kept are not stored in the normalized tables; a view calculates them when the flat file is reconstructed.

**Result:** The design contains seven related tables and avoids repeating descriptive customer, court, pricing, plan, promo-code and payment information.

### 4.4 Values deliberately retained

Some values could be recalculated but are kept as a record of the booking at the time it was made:

- `tier_id`
- `original_price`
- `discount_amount`
- `payment_status`

Keeping these values preserves the historical booking and payment record if rates or rules change later.

## 5. Normalized tables and relationships

The normalization process produces seven tables:

| Table | Rows in dataset | What it stores | Primary key |
|---|---:|---|---|
| `courts` | 10 | Court name, sport and hourly rate | `court_id` |
| `customers` | 330 | Customer name, age group and customer type | `customer_id` |
| `price_tiers` | 3 | Peak, normal and off-peak pricing multipliers and rules | `tier_id` |
| `plans` | 4 | Monthly memberships and the 10-hour package | `plan_id` |
| `promo_codes` | 3 | Promotional codes, discount percentages and rules | `promo_code` |
| `bookings` | 4,820 | One row per booking, including date, time, court, customer, status and discount details | `booking_id` |
| `payments` | 4,820 | One payment per booking, including method, status and refund | `payment_id` |

### Relationships

| Parent table | Child table | Foreign-key relationship | Cardinality |
|---|---|---|---|
| `courts` | `bookings` | `bookings.court_id` references `courts.court_id` | One-to-many |
| `customers` | `bookings` | `bookings.customer_id` references `customers.customer_id` | One-to-many |
| `price_tiers` | `bookings` | `bookings.tier_id` references `price_tiers.tier_id` | One-to-many |
| `plans` | `bookings` | `bookings.plan_id` references `plans.plan_id` (optional) | One-to-many |
| `promo_codes` | `bookings` | `bookings.promo_code` references `promo_codes.promo_code` (optional) | One-to-many |
| `bookings` | `payments` | `payments.booking_id` references `bookings.booking_id`; each booking has one payment | One-to-one |

## 6. Database rules

The normalized database enforces these rules using constraints such as `CHECK`, `NOT NULL`, `UNIQUE` and `FOREIGN KEY`:

- `cancel_reason` is filled only when `status` is `Cancelled`.
- `promo_code` is filled only when `discount_category` is `Promo`.
- `plan_id` is filled only when `discount_category` is `Membership` or `Package Credit`.
- Each booking has exactly one payment; `payments.booking_id` is unique.
- Allowed values are restricted for sport, age group, customer type, booking status, payment method and payment status.

## 7. Calculated columns

The following values are calculated rather than stored as separate normalized fields. The `v_ssfms_flat` view rebuilds them.

| Column | Formula or rule | Meaning |
|---|---|---|
| Day | Day of the week derived from `booking_date` | Monday to Sunday |
| Price Charged | `original_price - discount_amount`; zero when package credit is used | Amount charged |
| Income Kept | `Price Charged - refund_amount` | Amount retained by the venue |
| Original Price (validation) | `hourly_rate × hours_booked × price_multiplier` | Checks the stored original price |

## 8. Validation

The normalized tables were loaded into a test database with the keys and rules enabled. The dataset report records that there were no relationship errors and that the `v_ssfms_flat` view reconstructed the original flat file exactly: 4,820 rows and 26 columns.
