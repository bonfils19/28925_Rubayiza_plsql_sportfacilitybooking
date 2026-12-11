import { Injectable } from '@nestjs/common';
import type { Court } from '@ssfms/shared';
import { OracleService } from '../database/oracle.service';

@Injectable()
export class CourtsRepository {
  constructor(private readonly db: OracleService) {}

  findAll(): Promise<Court[]> {
    return this.db.withConnection('ssfms-web', (conn) =>
      this.db.query<Court>(
        conn,
        `SELECT court_id AS "courtId", court_name AS "courtName", sport AS "sport", hourly_rate AS "hourlyRate"
           FROM vw_court_list
          ORDER BY court_id`,
      ),
    );
  }

  findOptions(): Promise<{ optionType: string; optionValue: string }[]> {
    return this.db.withConnection('ssfms-web', (conn) =>
      this.db.query<{ optionType: string; optionValue: string }>(
        conn,
        `SELECT option_type AS "optionType", option_value AS "optionValue"
           FROM vw_customer_options
          ORDER BY option_type, sort_order`,
      ),
    );
  }
}
