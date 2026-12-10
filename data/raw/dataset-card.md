# Smart Sports Facility Booking & Management System

**Subtitle:** 4,820 synthetic bookings: pricing, payments, refunds, memberships, reminders

---

## About this dataset

This dataset **3 months of operations (1 Sep 2026 - 30 Nov 2026)** at a smart sports facility that runs on a mobile booking app. Players see which courts and fields are free, book and pay from their phone, receive reminders, and can cancel or reschedule. The venue offers memberships, packages and discounts, and the owner uses the data to track payments, income, and busy versus quiet times.

Each row is **one booking**. It combines customer, court, price, discount, payment and reminder information in a single easy-to-read table, so you can start analysing right away without joining files.

> **Important: this is synthetic data.** All customers, names and transactions are made up. No real people or businesses are represented. Do not use it to draw conclusions about real sports facilities.

## What you can do with it

- Find the **busiest and quietest** days, hours and courts
- Measure **cancellation and no-show rates**
- Check whether **reminders reduce no-shows**
- Compare **income by sport, court, price time and month**
- Study how **memberships, packages and promo codes** change spending
- Practise data cleaning, visualisation, dashboards (Power BI, Tableau, Excel) and simple prediction models, such as predicting no-shows

## Files

| File | Rows | Columns | Description |
|---|---|---|---|
| `ssfms_simple.csv` | 4,820 | 26 | Main file: one row per booking |
| `ssfms_simple.xlsx` | 4,820 | 26 | Same data in Excel, with a "What columns mean" sheet |

## Column guide

| Column | Type | Meaning |
|---|---|---|
| Booking ID | text | Unique booking number (BK00001...) |
| Date | date | Day the player plays (YYYY-MM-DD) |
| Day | text | Day of the week |
| Start Time | time | When the session starts (06:00-21:00) |
| Hours Booked | integer | 1 or 2 hours |
| Court | text | Court or field name (10 in total) |
| Sport | text | Football, Basketball, Tennis, Badminton or Volleyball |
| Customer ID | text | Unique customer number (CU0001...) |
| Customer Name | text | Made-up name |
| Age Group | text | 16-20, 21-25, 26-35, 36-45 or 46+ |
| Customer Type | text | Individual, Student or Team/Corporate |
| Booked Via | text | Mobile App or Web |
| Players | integer | Number of players in the booking |
| Status | text | Completed, Cancelled or No-Show |
| Cancel Reason | text | Reason given for a cancellation ("-" when not cancelled) |
| Price Time | text | Peak (busy), Normal or Off-peak (quiet) |
| Original Price | number | Price before any discount |
| Discount Type | text | No discount, Membership, Package Credit or a promo code (WELCOME10, OFFPEAK5, TEAMNIGHT10) |
| Discount Amount | number | Money taken off the original price |
| Price Charged | number | Amount charged (0 when a package credit is used) |
| Refund | number | Money returned after a cancellation |
| Income Kept | number | Price Charged minus Refund |
| Payment Method | text | Card, Mobile Money, Digital Wallet or Package Credit |
| Payment Status | text | Paid, Partially Refunded, Refunded or Package Credit |
| Membership / Package | text | Monthly Basic, Monthly Premium, Student Monthly, 10-Hour Pack or No plan |
| Reminder Opened | text | Yes if the customer opened a reminder before the session |

Money values use **generic currency units** (not a specific currency).

## Quick facts

- **Period:** 1 Sep 2026 - 30 Nov 2026 (91 days)
- **Bookings:** 4,820 (4,017 completed, 548 cancelled, 255 no-shows)
- **Customers:** 330 | **Courts:** 10 | **Sports:** 5
- **Price times:** 3,034 peak, 1,161 normal, 625 off-peak
- **Total income kept:** about 152,279 currency units
- **Missing values:** none (empty fields are filled with "-", "No discount" or "No plan")

## How the data was created

The data was generated with a script using simple business rules, so it behaves like a real venue:

- Open **06:00-22:00** every day; sessions last 1 or 2 hours
- No two active bookings share the same court and hour (**zero double-bookings**)
- Demand is higher on **weekday evenings (17:00-21:59)** and weekend daytime, and grows slightly over the 3 months
- Price = court rate x hours x time multiplier (**Peak x1.30, Normal x1.00, Off-peak x0.80**)
- Discounts are applied in this order: package credit, monthly membership (10%, 20% or 15% for students), then a promo code
- **Refund policy:** cancelled 24 hours or more before the start = full refund; 2-24 hours = half; under 2 hours = none
- No-shows are less likely when a reminder was opened (about 3.5% versus about 13% when not)
- Rescheduled bookings were removed to avoid counting the same game twice

## Limitations

- Synthetic data: patterns reflect the rules above, not real behaviour, so results will not match a real facility
- Only 3 months of data, so no yearly seasonality
- Prices, refund rules and opening hours are assumptions
- No weather, holiday or competitor information

```
