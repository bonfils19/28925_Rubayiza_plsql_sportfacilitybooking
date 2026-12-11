import { Controller, Get, Query } from '@nestjs/common';
import type { CustomerSearchResult } from '@ssfms/shared';
import { CustomerSearchQueryDto } from './customers.dto';
import { AdminCustomersService } from './customers.service';

@Controller('admin/customers')
export class AdminCustomersController {
  constructor(private readonly customers: AdminCustomersService) {}

  @Get()
  search(@Query() query: CustomerSearchQueryDto): Promise<CustomerSearchResult[]> {
    return this.customers.search(query.q ?? '');
  }
}
