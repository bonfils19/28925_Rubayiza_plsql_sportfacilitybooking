import { Injectable } from '@nestjs/common';
import type { CancelBookingResponse, UpcomingBooking } from '@ssfms/shared';
import { AdminBookingsRepository } from './bookings.repository';

@Injectable()
export class AdminBookingsService {
  constructor(private readonly repo: AdminBookingsRepository) {}

  upcoming(): Promise<UpcomingBooking[]> {
    return this.repo.upcoming();
  }

  async cancel(id: string, reason: string): Promise<CancelBookingResponse> {
    const bookingId = id.toUpperCase();
    const refund = await this.repo.cancel(bookingId, reason);
    return { bookingId, refund };
  }
}
