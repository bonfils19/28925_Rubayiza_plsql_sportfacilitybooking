import { Controller, Get } from '@nestjs/common';
import type { HealthResponse, RuleStatusResponse } from '@ssfms/shared';
import { SystemService } from './system.service';

@Controller()
export class SystemController {
  constructor(private readonly system: SystemService) {}

  @Get('health')
  health(): Promise<HealthResponse> {
    return this.system.health();
  }

  @Get('rule-status')
  ruleStatus(): Promise<RuleStatusResponse> {
    return this.system.ruleStatus();
  }
}
