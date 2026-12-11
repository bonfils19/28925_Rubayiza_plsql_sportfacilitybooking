import { Injectable } from '@nestjs/common';
import type { DashboardSummary, HourlyDemand, MonthlyIncome, SportIncome } from '@ssfms/shared';
import { AdminDashboardRepository } from './dashboard.repository';

@Injectable()
export class AdminDashboardService {
  constructor(private readonly repo: AdminDashboardRepository) {}

  async summary(): Promise<DashboardSummary> {
    const row = await this.repo.summary();
    return row ?? { totalBookings: 0, customers: 0, incomeKept: 0, cancelRatePct: 0, noShowRatePct: 0, upcomingBooked: 0 };
  }

  monthly(): Promise<MonthlyIncome[]> {
    return this.repo.monthly();
  }

  bySport(): Promise<SportIncome[]> {
    return this.repo.bySport();
  }

  hourly(): Promise<HourlyDemand[]> {
    return this.repo.hourly();
  }
}
