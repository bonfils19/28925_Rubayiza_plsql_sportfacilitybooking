import { Controller, Get } from '@nestjs/common';
import type { SecurityResponse } from '@ssfms/shared';
import { AdminSecurityService } from './security.service';

@Controller('admin/security')
export class AdminSecurityController {
  constructor(private readonly security: AdminSecurityService) {}

  @Get()
  read(): Promise<SecurityResponse> {
    return this.security.read();
  }
}
