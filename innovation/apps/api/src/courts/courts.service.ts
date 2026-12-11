import { Injectable } from '@nestjs/common';
import type { Court, CustomerOptions } from '@ssfms/shared';
import { CourtsRepository } from './courts.repository';

@Injectable()
export class CourtsService {
  constructor(private readonly repo: CourtsRepository) {}

  findAll(): Promise<Court[]> {
    return this.repo.findAll();
  }

  async options(): Promise<CustomerOptions> {
    const rows = await this.repo.findOptions();
    const pick = (type: string): string[] => rows.filter((r) => r.optionType === type).map((r) => r.optionValue);
    return {
      ageGroups: pick('AGE_GROUP'),
      customerTypes: pick('CUSTOMER_TYPE'),
      paymentMethods: pick('PAYMENT_METHOD'),
    };
  }
}
