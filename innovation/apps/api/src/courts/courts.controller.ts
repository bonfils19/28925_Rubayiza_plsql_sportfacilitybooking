import { Controller, Get } from '@nestjs/common';
import type { Court, CustomerOptions } from '@ssfms/shared';
import { CourtsService } from './courts.service';

@Controller()
export class CourtsController {
  constructor(private readonly courts: CourtsService) {}

  @Get('courts')
  findAll(): Promise<Court[]> {
    return this.courts.findAll();
  }

  @Get('options')
  options(): Promise<CustomerOptions> {
    return this.courts.options();
  }
}
