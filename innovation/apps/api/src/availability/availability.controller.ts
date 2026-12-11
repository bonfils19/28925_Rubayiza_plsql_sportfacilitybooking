import { Controller, Get, Query } from '@nestjs/common';
import type { AvailabilityResponse } from '@ssfms/shared';
import { AvailabilityQueryDto } from './availability.dto';
import { AvailabilityService } from './availability.service';

@Controller('availability')
export class AvailabilityController {
  constructor(private readonly availability: AvailabilityService) {}

  @Get()
  find(@Query() query: AvailabilityQueryDto): Promise<AvailabilityResponse> {
    return this.availability.find(query.courtId, query.date);
  }
}
