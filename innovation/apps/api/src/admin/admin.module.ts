import { Module } from '@nestjs/common';
import { AdminBookingsModule } from './bookings/bookings.module';
import { AdminCustomersModule } from './customers/customers.module';
import { AdminDashboardModule } from './dashboard/dashboard.module';
import { AdminSecurityModule } from './security/security.module';

// Everything under /api/admin. Every call is tagged with module ssfms-admin.
@Module({
  imports: [AdminDashboardModule, AdminCustomersModule, AdminBookingsModule, AdminSecurityModule],
})
export class AdminModule {}
