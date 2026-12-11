import { Module } from '@nestjs/common';
import { AdminCustomersController } from './customers.controller';
import { AdminCustomersRepository } from './customers.repository';
import { AdminCustomersService } from './customers.service';

@Module({
  controllers: [AdminCustomersController],
  providers: [AdminCustomersService, AdminCustomersRepository],
})
export class AdminCustomersModule {}
