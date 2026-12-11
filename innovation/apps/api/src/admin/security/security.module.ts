import { Module } from '@nestjs/common';
import { AdminSecurityController } from './security.controller';
import { AdminSecurityRepository } from './security.repository';
import { AdminSecurityService } from './security.service';

@Module({
  controllers: [AdminSecurityController],
  providers: [AdminSecurityService, AdminSecurityRepository],
})
export class AdminSecurityModule {}
