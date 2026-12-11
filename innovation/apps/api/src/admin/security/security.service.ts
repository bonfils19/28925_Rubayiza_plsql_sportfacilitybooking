import { Injectable } from '@nestjs/common';
import type { SecurityResponse } from '@ssfms/shared';
import { AdminSecurityRepository } from './security.repository';

@Injectable()
export class AdminSecurityService {
  constructor(private readonly repo: AdminSecurityRepository) {}

  read(): Promise<SecurityResponse> {
    return this.repo.read();
  }
}
