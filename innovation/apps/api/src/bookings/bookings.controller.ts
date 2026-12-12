import { Body, Controller, Get, HttpCode, Param, Post, Query } from '@nestjs/common';
import type { BookingDetails, CancelBookingResponse, CreateBookingResponse } from '@ssfms/shared';
import { CancelBookingDto, CreateBookingDto, FindCustomerBookingsQueryDto } from './bookings.dto';
import { BookingsService } from './bookings.service';

@Controller('bookings')
export class BookingsController {
  constructor(private readonly bookings: BookingsService) {}

  @Post()
  create(@Body() dto: CreateBookingDto): Promise<CreateBookingResponse> {
    return this.bookings.create(dto);
  }

  @Get()
  findForCustomer(@Query() query: FindCustomerBookingsQueryDto): Promise<BookingDetails[]> {
    return this.bookings.findForCustomer(query.customerId, query.name);
  }

  @Post(':id/cancel')
  @HttpCode(200)
  cancel(@Param('id') id: string, @Body() dto: CancelBookingDto): Promise<CancelBookingResponse> {
    return this.bookings.cancel(id, dto);
  }
}
