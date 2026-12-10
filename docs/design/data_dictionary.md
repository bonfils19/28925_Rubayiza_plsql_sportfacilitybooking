# Data Dictionary: Smart Sports Facility Booking & Management System

## 1. Dataset overview

The dataset of three months of bookings (1 September 2026 to 30 November 2026) at a smart sports facility with a mobile booking app. All people and transactions are synthetic. Each row in the original flat file represents one booking.

- **Original file:** `ssfms_simple.csv`
- **Rows:** 4,820
- **Columns:** 26
- **Customers:** 330
- **Courts:** 10
- **Sports:** 5
- **Booking outcomes:** 4,017 completed, 548 cancelled and 255 no-show
- **Missing values:** None in the original flat file
- **Currency:** Generic currency units, not a specific currency

## 2. Data dictionary for the original flat file

Each row in the flat file represents one booking.

| # | Column | Type | Allowed values / format | Description | Example |
|---:|---|---|---|---|---|
| 1 | Booking ID | Text | `BK00001` format; unique | Unique booking number and primary key. | `BK00001` |
| 2 | Date | Date | `YYYY-MM-DD`; 2026-09-01 to 2026-11-30 | Day the player plays. | `2026-09-01` |
| 3 | Day | Text | Monday to Sunday | Day of the week for the Date. | `Tuesday` |
| 4 | Start Time | Time | `HH:MM:SS`; 06:00:00 to 21:00:00 | When the session starts. | `17:00:00` |
| 5 | Hours Booked | Integer | 1 or 2 | Length of the booking in hours. | `1` |
| 6 | Court | Text | 10 court names | Name of the court or field booked. | `Tennis Court 2` |
| 7 | Sport | Text | Football, Basketball, Tennis, Badminton, Volleyball | Sport played on the court. | `Tennis` |
| 8 | Customer ID | Text | `CU0001` format | Unique customer number. | `CU0016` |
| 9 | Customer Name | Text | Made-up full name | Name of the customer (synthetic). | `Tom Otieno` |
| 10 | Age Group | Text | 16-20, 21-25, 26-35, 36-45, 46+ | Age band of the customer. | `21-25` |
| 11 | Customer Type | Text | Individual, Student, Team/Corporate | Kind of customer. | `Individual` |
| 12 | Booked Via | Text | Mobile App, Web | Channel used to make the booking. | `Mobile App` |
| 13 | Players | Integer | 2 to 12 | Number of players in the booking. | `4` |
| 14 | Status | Text | Completed, Cancelled, No-Show | Outcome: played, cancelled by the customer, or booked but did not come. | `Completed` |
| 15 | Cancel Reason | Text | Schedule conflict, Weather, Injury/illness, Found a different slot, Team unavailable, Other, or `-` (not cancelled) | Reason given for a cancellation. | `-` |
| 16 | Price Time | Text | Peak (busy), Normal, Off-peak (quiet) | Price period of the start time; determines the price multiplier. | `Peak (busy)` |
| 17 | Original Price | Decimal | 0.00 and above; generic currency units | Price before discount = court rate × hours × multiplier. | `26.00` |
| 18 | Discount Type | Text | No discount, Membership, Package Credit, Promo WELCOME10, Promo OFFPEAK5, Promo TEAMNIGHT10 | Kind of discount used. | `Promo WELCOME10` |
| 19 | Discount Amount | Decimal | 0.00 and above | Money taken off the Original Price. | `2.60` |
| 20 | Price Charged | Decimal | 0.00 and above | Amount charged = Original Price - Discount Amount; zero for package credit. | `23.40` |
| 21 | Refund | Decimal | 0.00 and above | Money returned after a cancellation (full 24 h+, half 2-24 h, none under 2 h). | `0.00` |
| 22 | Income Kept | Decimal | 0.00 and above | Money the venue keeps = Price Charged - Refund. | `23.40` |
| 23 | Payment Method | Text | Card, Mobile Money, Digital Wallet, Package Credit | How the customer paid. | `Card` |
| 24 | Payment Status | Text | Paid, Partially Refunded, Refunded, Package Credit | State of the payment. | `Paid` |
| 25 | Membership / Package | Text | Monthly Basic, Monthly Premium, Student Monthly, 10-Hour Pack, No plan | Plan used for the discount, if any. | `No plan` |
| 26 | Reminder Opened | Text | Yes, No | Yes if the customer opened a reminder before the session. | `Yes` |

## 3. Data dictionary for the normalized tables

**Key:** PK = primary key; FK = foreign key. Optional fields may contain `NULL`.

### 3.1 `courts`

Stores the sports courts or fields available for booking.

| Column | Key | Type | Description | Example |
|---|---|---|---|---|
| `court_id` | PK | Text | Unique court number (C01-C10). | `C06` |
| `court_name` |  | Text | Name of the court or field; unique. | `Tennis Court 2` |
| `sport` |  | Text | Sport played on the court. | `Tennis` |
| `hourly_rate` |  | Decimal | Standard price per hour before multiplier. | `20.00` |

### 3.2 `customers`

Stores customer details.

| Column | Key | Type | Description | Example |
|---|---|---|---|---|
| `customer_id` | PK | Text | Unique customer number. | `CU0016` |
| `customer_name` |  | Text | Customer name (synthetic). | `Tom Otieno` |
| `age_group` |  | Text | Customer age band. | `21-25` |
| `customer_type` |  | Text | Individual, Student or Team/Corporate. | `Individual` |

### 3.3 `price_tiers`

Stores pricing periods and their multipliers.

| Column | Key | Type | Description | Example |
|---|---|---|---|---|
| `tier_id` | PK | Text | Identifier for PEAK, NORMAL or OFFPEAK. | `PEAK` |
| `tier_name` |  | Text | Label shown in the dataset. | `Peak (busy)` |
| `price_multiplier` |  | Decimal | Factor applied to the hourly rate (1.30, 1.00 or 0.80). | `1.30` |
| `rule` |  | Text | Rule describing when the tier applies. | `Weekdays 17:00-21:59 and weekends 09:00-17:59` |

### 3.4 `plans`

Stores memberships and packages.

| Column | Key | Type | Description | Example |
|---|---|---|---|---|
| `plan_id` | PK | Text | Unique plan number. | `P02` |
| `plan_name` |  | Text | Membership or package name. | `Monthly Basic` |
| `plan_type` |  | Text | Monthly or Package. | `Monthly` |
| `discount_pct` |  | Decimal | Discount on every booking for monthly plans. | `0.10` |
| `hours_included` |  | Integer | Court-hours included in a package. | `10` |

### 3.5 `promo_codes`

Stores promotional discount codes and their rules.

| Column | Key | Type | Description | Example |
|---|---|---|---|---|
| `promo_code` | PK | Text | Code typed by the customer. | `WELCOME10` |
| `discount_pct` |  | Decimal | Discount given by the code. | `0.10` |
| `rule` |  | Text | Rule describing when the code can be used. | `First booking of a new customer` |

### 3.6 `bookings`

Stores one row for each booking.

| Column | Key | Type | Description | Example |
|---|---|---|---|---|
| `booking_id` | PK | Text | Unique booking number. | `BK00001` |
| `booking_date` |  | Date | Day of play; weekday is calculated from this date. | `2026-09-01` |
| `start_time` |  | Time | Start time of the session. | `17:00:00` |
| `hours_booked` |  | Integer | Length of the booking; 1 or 2 hours. | `1` |
| `court_id` | FK | Text | Court booked; references `courts.court_id`. | `C06` |
| `customer_id` | FK | Text | Customer who booked; references `customers.customer_id`. | `CU0016` |
| `booked_via` |  | Text | Booking channel: Mobile App or Web. | `Mobile App` |
| `players` |  | Integer | Number of players. | `4` |
| `status` |  | Text | Completed, Cancelled or No-Show. | `Completed` |
| `cancel_reason` |  | Text | Cancellation reason; filled only when status is Cancelled, otherwise NULL. | `NULL` |
| `tier_id` | FK | Text | Pricing period; references `price_tiers.tier_id`. | `PEAK` |
| `original_price` |  | Decimal | Price before discount, saved at booking time. | `26.00` |
| `discount_category` |  | Text | None, Membership, Package Credit or Promo. | `Promo` |
| `promo_code` | FK | Text | Promo code used; references `promo_codes.promo_code`. NULL when not a promo. | `WELCOME10` |
| `plan_id` | FK | Text | Plan used; references `plans.plan_id`. Used for Membership or Package Credit; otherwise NULL. | `NULL` |
| `discount_amount` |  | Decimal | Discount amount saved at booking time. | `2.60` |
| `reminder_opened` |  | Boolean | 1 if a reminder was opened, 0 if not. | `1` |

### 3.7 `payments`

Stores payment information for each booking. The dataset has one payment per booking.

| Column | Key | Type | Description | Example |
|---|---|---|---|---|
| `payment_id` | PK | Text | Unique payment number. | `PAY00001` |
| `booking_id` | FK | Text | Booking paid for; references `bookings.booking_id`. Unique, because there is one payment per booking. | `BK00001` |
| `payment_method` |  | Text | Card, Mobile Money, Digital Wallet or Package Credit. | `Card` |
| `payment_status` |  | Text | Paid, Partially Refunded, Refunded or Package Credit. | `Paid` |
| `refund_amount` |  | Decimal | Money returned to the customer. | `0.00` |

## 4. Important database rules

The normalized design enforces these rules:

- `cancel_reason` is filled only when `status` is `Cancelled`.
- `promo_code` is filled only when `discount_category` is `Promo`.
- `plan_id` is filled only when `discount_category` is `Membership` or `Package Credit`.
- Each booking has exactly one payment; `payments.booking_id` is unique.
- Allowed values are restricted for sport, age group, customer type, status, payment method and payment status.

## 5. Calculated values

These values are calculated by the `v_ssfms_flat` view rather than stored as separate normalized columns.

| Flat-file column | Formula or rule | Note |
|---|---|---|
| Day | Day of the week derived from `booking_date` | Monday to Sunday |
| Price Charged | `original_price - discount_amount` | Zero when package credit is used |
| Income Kept | `Price Charged - refund_amount` | Money retained by the venue |
| Original Price (validation) | `hourly_rate × hours_booked × price_multiplier` | Checks the stored original price |

## 6. Related project files

The normalized dataset package contains:

- `courts.csv`
- `customers.csv`
- `price_tiers.csv`
- `plans.csv`
- `promo_codes.csv`
- `bookings.csv`
- `payments.csv`
- `schema.sql`
- `data_dictionary_flat_file.csv`
- `data_dictionary_normalized.csv`
- `erd.png`
