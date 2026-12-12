import { Body, Controller, HttpCode, Post } from '@nestjs/common';
import type { BookingDetails } from '@ssfms/shared';
import { CheckInDto } from './check-in.dto';
import { CheckInService } from './check-in.service';

@Controller('admin/check-in')
export class CheckInController {
  constructor(private readonly checkIn: CheckInService) {}

  @Post()
  @HttpCode(200)
  scan(@Body() dto: CheckInDto): Promise<BookingDetails> {
    return this.checkIn.scan(dto.code);
  }
}
