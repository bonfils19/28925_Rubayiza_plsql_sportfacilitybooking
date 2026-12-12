import { Injectable } from '@nestjs/common';
import type { BookingDetails } from '@ssfms/shared';
import { CheckInRepository } from './check-in.repository';

@Injectable()
export class CheckInService {
  constructor(private readonly repo: CheckInRepository) {}

  // The DTO already checked the shape "RBG-TICKET:<booking ID>:<customer ID>".
  scan(code: string): Promise<BookingDetails> {
    const [, bookingId, customerId] = code.trim().toUpperCase().split(':');
    return this.repo.checkIn(bookingId, customerId);
  }
}
