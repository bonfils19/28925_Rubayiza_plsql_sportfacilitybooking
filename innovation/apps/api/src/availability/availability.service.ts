import { Injectable } from '@nestjs/common';
import type { AvailabilityResponse } from '@ssfms/shared';
import { AvailabilityRepository } from './availability.repository';

@Injectable()
export class AvailabilityService {
  constructor(private readonly repo: AvailabilityRepository) {}

  async find(courtId: string, date: string): Promise<AvailabilityResponse> {
    const rows = await this.repo.findHours(courtId, date);
    return { courtId, date, hours: rows.map((r) => ({ startHour: r.startHour, free: r.free === 'Y' })) };
  }
}
