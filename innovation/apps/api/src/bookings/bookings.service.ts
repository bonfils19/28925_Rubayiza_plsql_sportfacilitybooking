import { Injectable, NotFoundException } from '@nestjs/common';
import type { BookingDetails, CancelBookingResponse, CreateBookingResponse } from '@ssfms/shared';
import { CancelBookingDto, CreateBookingDto } from './bookings.dto';
import { BookingsRepository } from './bookings.repository';

const NOT_FOUND = 'No booking matches that booking ID and name.';
const NO_CUSTOMER_BOOKINGS = 'No bookings match that customer ID and name.';

@Injectable()
export class BookingsService {
  constructor(private readonly repo: BookingsRepository) {}

  create(dto: CreateBookingDto): Promise<CreateBookingResponse> {
    return this.repo.create(dto);
  }

  async findForCustomer(customerId: string, name: string): Promise<BookingDetails[]> {
    const bookings = await this.repo.findByCustomer(customerId, name);
    if (bookings.length === 0) throw new NotFoundException(NO_CUSTOMER_BOOKINGS);
    return bookings;
  }

  async cancel(bookingId: string, dto: CancelBookingDto): Promise<CancelBookingResponse> {
    const refund = await this.repo.cancelIfNameMatches(bookingId, dto.name, dto.reason);
    if (refund === undefined) throw new NotFoundException(NOT_FOUND);
    return { bookingId: bookingId.trim().toUpperCase(), refund };
  }
}
