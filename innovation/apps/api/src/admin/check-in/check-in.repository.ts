import { Injectable } from '@nestjs/common';
import type { BookingDetails } from '@ssfms/shared';
import { OracleService } from '../../database/oracle.service';

@Injectable()
export class CheckInRepository {
  constructor(private readonly db: OracleService) {}

  // prc_check_in_booking checks the ticket, the time window and the status, then marks it used.
  // The booking is read back in the same transaction, so the reply shows the new status.
  checkIn(bookingId: string, customerId: string): Promise<BookingDetails> {
    return this.db.withConnection('ssfms-admin', async (conn) => {
      await this.db.execute(
        conn,
        `BEGIN prc_check_in_booking(p_booking_id => :bookingId, p_customer_id => :customerId); END;`,
        { bookingId, customerId },
      );
      const booking = await this.db.queryOne<BookingDetails>(
        conn,
        `SELECT booking_id AS "bookingId", customer_id AS "customerId", customer_name AS "customerName",
                TO_CHAR(booking_date, 'YYYY-MM-DD') AS "bookingDate", start_hour AS "startHour",
                hours_booked AS "hoursBooked", court_id AS "courtId", court_name AS "courtName", sport AS "sport",
                players AS "players", status AS "status", booked_via AS "bookedVia", cancel_reason AS "cancelReason",
                price_charged AS "priceCharged", refund_amount AS "refundAmount", payment_method AS "paymentMethod"
           FROM vw_booking_lookup
          WHERE booking_id = :bookingId`,
        { bookingId },
      );
      await this.db.commit(conn);
      return booking as BookingDetails;
    });
  }
}
