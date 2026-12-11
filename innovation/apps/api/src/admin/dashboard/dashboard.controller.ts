import { Controller, Get } from '@nestjs/common';
import type { DashboardSummary, HourlyDemand, MonthlyIncome, SportIncome } from '@ssfms/shared';
import { AdminDashboardService } from './dashboard.service';

@Controller('admin/dashboard')
export class AdminDashboardController {
  constructor(private readonly dashboard: AdminDashboardService) {}

  @Get('summary')
  summary(): Promise<DashboardSummary> {
    return this.dashboard.summary();
  }

  @Get('monthly')
  monthly(): Promise<MonthlyIncome[]> {
    return this.dashboard.monthly();
  }

  @Get('by-sport')
  bySport(): Promise<SportIncome[]> {
    return this.dashboard.bySport();
  }

  @Get('hourly')
  hourly(): Promise<HourlyDemand[]> {
    return this.dashboard.hourly();
  }
}
