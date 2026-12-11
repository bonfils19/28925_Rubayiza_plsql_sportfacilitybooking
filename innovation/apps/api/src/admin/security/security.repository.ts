import { Injectable } from '@nestjs/common';
import type { AuditRow, AuditTotal, DeniedPerDay } from '@ssfms/shared';
import { OracleService } from '../../database/oracle.service';

@Injectable()
export class AdminSecurityRepository {
  constructor(private readonly db: OracleService) {}

  read(): Promise<{ totals: AuditTotal[]; deniedPerDay: DeniedPerDay[]; recent: AuditRow[] }> {
    return this.db.withConnection('ssfms-admin', async (conn) => ({
      totals: await this.db.query<AuditTotal>(
        conn,
        `SELECT result AS "result", SUM(attempts) AS "attempts"
           FROM vw_audit_daily
          GROUP BY result
          ORDER BY result`,
      ),
      deniedPerDay: await this.db.query<DeniedPerDay>(
        conn,
        `SELECT TO_CHAR(day, 'YYYY-MM-DD') AS "day", db_user AS "dbUser", SUM(attempts) AS "denied"
           FROM vw_audit_daily
          WHERE result = 'DENIED' AND day >= TRUNC(SYSDATE) - 13
          GROUP BY day, db_user
          ORDER BY day, db_user`,
      ),
      recent: await this.db.query<AuditRow>(
        conn,
        `SELECT audit_id AS "auditId", TO_CHAR(action_time, 'YYYY-MM-DD HH24:MI:SS') AS "actionTime",
                db_user AS "dbUser", module AS "module", table_name AS "tableName", operation AS "operation",
                result AS "result", date_simulated AS "dateSimulated", message AS "message"
           FROM vw_audit_recent
          ORDER BY audit_id DESC
          FETCH FIRST 50 ROWS ONLY`,
      ),
    }));
  }
}
