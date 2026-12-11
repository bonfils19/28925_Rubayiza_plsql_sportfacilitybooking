import { Module } from '@nestjs/common';
import { AdminBookingsController } from './bookings.controller';
import { AdminBookingsRepository } from './bookings.repository';
import { AdminBookingsService } from './bookings.service';

@Module({
  controllers: [AdminBookingsController],
  providers: [AdminBookingsService, AdminBookingsRepository],
})
export class AdminBookingsModule {}
