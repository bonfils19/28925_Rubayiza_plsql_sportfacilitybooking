import { Injectable, ServiceUnavailableException } from '@nestjs/common';
import type { HealthResponse, RuleStatusResponse } from '@ssfms/shared';
import { OracleService } from '../database/oracle.service';
import { SystemRepository } from './system.repository';

@Injectable()
export class SystemService {
  constructor(
    private readonly db: OracleService,
    private readonly repo: SystemRepository,
  ) {}

  async health(): Promise<HealthResponse> {
    if (!this.db.isPoolOpen()) throw new ServiceUnavailableException('Database pool is not open');
    const info = await this.repo.findConnectionInfo();
    return { status: 'ok', pool: 'open', pdb: info.pdb, dbUser: info.dbUser };
  }

  // fn_dml_block_reason returns WEEKDAY, HOLIDAY or NULL (changes allowed today).
  async ruleStatus(): Promise<RuleStatusResponse> {
    const reason = await this.repo.findBlockReason();
    return { allowed: reason === null, reason };
  }
}
