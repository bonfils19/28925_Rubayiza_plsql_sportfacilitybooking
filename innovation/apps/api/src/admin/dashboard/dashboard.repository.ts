import { Injectable } from '@nestjs/common';
import type { DashboardSummary, HourlyDemand, MonthlyIncome, SportIncome } from '@ssfms/shared';
import { OracleService } from '../../database/oracle.service';

@Injectable()
export class AdminDashboardRepository {
  constructor(private readonly db: OracleService) {}

  summary(): Promise<DashboardSummary | undefined> {
    return this.db.withConnection('ssfms-admin', (conn) =>
      this.db.queryOne<DashboardSummary>(
        conn,
        `SELECT total_bookings AS "totalBookings", customers AS "customers", income_kept AS "incomeKept",
                cancel_rate_pct AS "cancelRatePct", no_show_rate_pct AS "noShowRatePct",
                upcoming_booked AS "upcomingBooked"
           FROM vw_dashboard_kpis`,
      ),
    );
  }

  monthly(): Promise<MonthlyIncome[]> {
    return this.db.withConnection('ssfms-admin', (conn) =>
      this.db.query<MonthlyIncome>(
        conn,
        `SELECT booking_month AS "month", total_bookings AS "totalBookings", completed AS "completed",
                cancelled AS "cancelled", no_shows AS "noShows", income_kept AS "incomeKept"
           FROM vw_monthly_income
          ORDER BY booking_month`,
      ),
    );
  }

  bySport(): Promise<SportIncome[]> {
    return this.db.withConnection('ssfms-admin', (conn) =>
      this.db.query<SportIncome>(
        conn,
        `SELECT sport AS "sport", SUM(total_bookings) AS "bookings", SUM(booked_hours) AS "bookedHours",
                SUM(income_kept) AS "incomeKept"
           FROM vw_court_summary
          GROUP BY sport
          ORDER BY SUM(income_kept) DESC`,
      ),
    );
  }

  hourly(): Promise<HourlyDemand[]> {
    return this.db.withConnection('ssfms-admin', (conn) =>
      this.db.query<HourlyDemand>(
        conn,
        `SELECT day_type AS "dayType", start_hour AS "startHour", sessions AS "sessions"
           FROM vw_hourly_demand
          ORDER BY day_type, start_hour`,
      ),
    );
  }
}
