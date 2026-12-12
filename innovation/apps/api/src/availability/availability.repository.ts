import { Injectable } from '@nestjs/common';
import { OracleService } from '../database/oracle.service';

@Injectable()
export class AvailabilityRepository {
  constructor(private readonly db: OracleService) {}

  // One row per start hour 06:00 to 21:00; fn_is_slot_available decides each one.
  // An hour that has already started today is shown as taken; prc_create_booking refuses it too.
  findHours(courtId: string, date: string): Promise<{ startHour: number; free: string }[]> {
    return this.db.withConnection('ssfms-web', (conn) =>
      this.db.query<{ startHour: number; free: string }>(
        conn,
        `SELECT h AS "startHour",
                CASE WHEN TO_DATE(:bookingDate, 'YYYY-MM-DD') + h / 24 <= SYSDATE THEN 'N'
                     ELSE fn_is_slot_available(:courtId, TO_DATE(:bookingDate, 'YYYY-MM-DD'), h, 1) END AS "free"
           FROM (SELECT 5 + LEVEL AS h FROM dual CONNECT BY LEVEL <= 16)
          ORDER BY h`,
        { courtId, bookingDate: date },
      ),
    );
  }
}
