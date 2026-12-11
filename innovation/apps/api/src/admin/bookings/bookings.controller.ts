import { Body, Controller, Get, HttpCode, Param, Post } from '@nestjs/common';
import type { CancelBookingResponse, UpcomingBooking } from '@ssfms/shared';
import { AdminCancelBookingDto, BookingIdParamDto } from './bookings.dto';
import { AdminBookingsService } from './bookings.service';

@Controller('admin/bookings')
export class AdminBookingsController {
  constructor(private readonly bookings: AdminBookingsService) {}

  @Get('upcoming')
  upcoming(): Promise<UpcomingBooking[]> {
    return this.bookings.upcoming();
  }

  @Post(':id/cancel')
  @HttpCode(200)
  cancel(@Param() params: BookingIdParamDto, @Body() dto: AdminCancelBookingDto): Promise<CancelBookingResponse> {
    return this.bookings.cancel(params.id, dto.reason);
  }
}
