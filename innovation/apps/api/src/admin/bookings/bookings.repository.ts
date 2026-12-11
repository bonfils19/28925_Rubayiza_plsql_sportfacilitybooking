import { Injectable } from '@nestjs/common';
import type { UpcomingBooking } from '@ssfms/shared';
import oracledb from 'oracledb';
import { OracleService } from '../../database/oracle.service';

@Injectable()
export class AdminBookingsRepository {
  constructor(private readonly db: OracleService) {}

  upcoming(): Promise<UpcomingBooking[]> {
    return this.db.withConnection('ssfms-admin', (conn) =>
      this.db.query<UpcomingBooking>(
        conn,
        `SELECT booking_id AS "bookingId", TO_CHAR(booking_date, 'YYYY-MM-DD') AS "bookingDate",
                start_hour AS "startHour", hours_booked AS "hoursBooked", court_name AS "courtName",
                sport AS "sport", customer_id AS "customerId", customer_name AS "customerName",
                price_charged AS "priceCharged"
           FROM vw_upcoming_bookings
          ORDER BY booking_date, start_hour
          FETCH FIRST 200 ROWS ONLY`,
      ),
    );
  }

  // prc_cancel_booking checks the status, works out the refund and logs through the triggers.
  cancel(bookingId: string, reason: string): Promise<number> {
    return this.db.withConnection('ssfms-admin', async (conn) => {
      const result = await this.db.execute<unknown>(
        conn,
        `BEGIN prc_cancel_booking(p_booking_id => :bookingId, p_cancel_reason => :reason, p_refund_amount => :refund); END;`,
        { bookingId, reason, refund: { dir: oracledb.BIND_OUT, type: oracledb.NUMBER } },
      );
      await this.db.commit(conn);
      return (result.outBinds as { refund: number }).refund;
    });
  }
}
