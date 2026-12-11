import { Injectable } from '@nestjs/common';
import { OracleService } from '../database/oracle.service';

@Injectable()
export class SystemRepository {
  constructor(private readonly db: OracleService) {}

  findConnectionInfo(): Promise<{ pdb: string; dbUser: string }> {
    return this.db.withConnection('ssfms-api', async (conn) => {
      const row = await this.db.queryOne<{ pdb: string; dbUser: string }>(
        conn,
        `SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS "pdb", USER AS "dbUser" FROM dual`,
      );
      return row ?? { pdb: '', dbUser: '' };
    });
  }

  findBlockReason(): Promise<string | null> {
    return this.db.withConnection('ssfms-api', async (conn) => {
      const row = await this.db.queryOne<{ reason: string | null }>(
        conn,
        `SELECT fn_dml_block_reason AS "reason" FROM dual`,
      );
      return row?.reason ?? null;
    });
  }
}
