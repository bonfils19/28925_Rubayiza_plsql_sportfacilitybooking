import { Injectable } from '@nestjs/common';
import type { CustomerSearchResult } from '@ssfms/shared';
import { AdminCustomersRepository } from './customers.repository';

@Injectable()
export class AdminCustomersService {
  constructor(private readonly repo: AdminCustomersRepository) {}

  async search(text: string): Promise<CustomerSearchResult[]> {
    const rows = await this.repo.search(text.trim());
    return rows.map((r) => ({
      customerId: r.CUSTOMER_ID,
      customerName: r.CUSTOMER_NAME,
      ageGroup: r.AGE_GROUP,
      customerType: r.CUSTOMER_TYPE,
    }));
  }
}
