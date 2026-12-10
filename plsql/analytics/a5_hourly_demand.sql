-- ============================================================
-- Script     : a5_hourly_demand.sql
-- Name       : Rubayiza Bonfils Gael
-- Student ID : 28925
-- Group      : C
-- Project    : SSFMS - Smart Sports Facility Booking and Management System
-- PDB        : c_28925_gael_ssfms_db
-- ============================================================
-- BUSINESS QUESTION: On weekdays and on weekends, which start hours are the busiest and
-- the quietest, and where does demand jump or drop compared with the next hour?
-- (Where should staff be scheduled, and which quiet hours need a promotion?)
-- Window functions: RANK() OVER (PARTITION BY day_type ORDER BY bookings DESC)
--                   LEAD() OVER (PARTITION BY day_type ORDER BY start_hour)
-- Only sessions that held the court (Completed / No-Show) are counted.

COLUMN day_type FORMAT A8
WITH hourly AS (
  SELECT CASE WHEN TO_CHAR(booking_date, 'DY', 'NLS_DATE_LANGUAGE=ENGLISH') IN ('SAT', 'SUN')
              THEN 'Weekend' ELSE 'Weekday' END AS day_type,
         start_hour,
         COUNT(*)                               AS bookings
    FROM bookings
   WHERE status IN ('Completed', 'No-Show')
   GROUP BY CASE WHEN TO_CHAR(booking_date, 'DY', 'NLS_DATE_LANGUAGE=ENGLISH') IN ('SAT', 'SUN')
                 THEN 'Weekend' ELSE 'Weekday' END,
            start_hour
)
SELECT day_type,
       LPAD(start_hour, 2, '0') || ':00'                                         AS start_time,
       bookings,
       RANK() OVER (PARTITION BY day_type ORDER BY bookings DESC)                AS busy_rank,
       LEAD(bookings) OVER (PARTITION BY day_type ORDER BY start_hour)           AS next_hour_bookings,
       LEAD(bookings) OVER (PARTITION BY day_type ORDER BY start_hour) - bookings AS change_to_next_hour
  FROM hourly
 ORDER BY day_type, start_hour;
