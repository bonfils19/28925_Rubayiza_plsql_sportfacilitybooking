import { Module } from '@nestjs/common';
import { AdminDashboardController } from './dashboard.controller';
import { AdminDashboardRepository } from './dashboard.repository';
import { AdminDashboardService } from './dashboard.service';

@Module({
  controllers: [AdminDashboardController],
  providers: [AdminDashboardService, AdminDashboardRepository],
})
export class AdminDashboardModule {}
