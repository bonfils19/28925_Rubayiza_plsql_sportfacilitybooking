import { Injectable } from '@nestjs/common';
import type { BookingDetails, CreateBookingResponse } from '@ssfms/shared';
import oracledb from 'oracledb';
import { OracleService } from '../database/oracle.service';
import { CreateBookingDto } from './bookings.dto';

// The name matches when it is the full name or any one whole word of it (first or last name).
// INSTR, not LIKE, so % and _ typed by a customer are not wildcards.
const SELECT_BOOKING = `
  SELECT booking_id AS "bookingId", customer_id AS "customerId", customer_name AS "customerName",
         TO_CHAR(booking_date, 'YYYY-MM-DD') AS "bookingDate", start_hour AS "startHour",
         hours_booked AS "hoursBooked", court_id AS "courtId", court_name AS "courtName", sport AS "sport",
         players AS "players", status AS "status", booked_via AS "bookedVia", cancel_reason AS "cancelReason",
         price_charged AS "priceCharged", refund_amount AS "refundAmount", payment_method AS "paymentMethod"
    FROM vw_booking_lookup`;

const FIND_BY_ID_AND_NAME = `${SELECT_BOOKING}
   WHERE booking_id = UPPER(TRIM(:bookingId))
     AND INSTR(' ' || UPPER(customer_name) || ' ', ' ' || UPPER(TRIM(:customerName)) || ' ') > 0`;

// Newest first, so upcoming sessions are at the top; capped so a regular customer's history stays short.
const FIND_BY_CUSTOMER = `${SELECT_BOOKING}
   WHERE customer_id = UPPER(TRIM(:customerId))
     AND INSTR(' ' || UPPER(customer_name) || ' ', ' ' || UPPER(TRIM(:customerName)) || ' ') > 0
   ORDER BY booking_date DESC, start_hour DESC
   FETCH FIRST 50 ROWS ONLY`;

@Injectable()
export class BookingsRepository {
  constructor(private readonly db: OracleService) {}

  // prc_book_online registers the customer if needed and books, all or nothing.
  // The API commits only after the procedure succeeded.
  create(dto: CreateBookingDto): Promise<CreateBookingResponse> {
    return this.db.withConnection('ssfms-web', async (conn) => {
      const result = await this.db.execute<unknown>(
        conn,
        `BEGIN
           prc_book_online(p_customer_id => :customerId, p_customer_name => :customerName,
                           p_age_group => :ageGroup, p_customer_type => :customerType,
                           p_court_id => :courtId, p_booking_date => TO_DATE(:bookingDate, 'YYYY-MM-DD'),
                           p_start_hour => :startHour, p_hours_booked => :hours, p_players => :players,
                           p_payment_method => :paymentMethod, p_promo_code => :promoCode,
                           p_out_customer_id => :outCustomerId, p_booking_id => :outBookingId,
                           p_price_charged => :outPrice);
         END;`,
        {
          customerId: dto.customerId ?? null,
          customerName: dto.customerName ?? null,
          ageGroup: dto.ageGroup ?? null,
          customerType: dto.customerType ?? null,
          courtId: dto.courtId,
          bookingDate: dto.date,
          startHour: dto.startHour,
          hours: dto.hours,
          players: dto.players,
          paymentMethod: dto.paymentMethod,
          promoCode: dto.promoCode ?? null,
          outCustomerId: { dir: oracledb.BIND_OUT, type: oracledb.STRING, maxSize: 10 },
          outBookingId: { dir: oracledb.BIND_OUT, type: oracledb.STRING, maxSize: 10 },
          outPrice: { dir: oracledb.BIND_OUT, type: oracledb.NUMBER },
        },
      );
      await this.db.commit(conn);
      const out = result.outBinds as { outCustomerId: string; outBookingId: string; outPrice: number };
      return { customerId: out.outCustomerId, bookingId: out.outBookingId, priceCharged: out.outPrice };
    });
  }

  findByCustomer(customerId: string, customerName: string): Promise<BookingDetails[]> {
    return this.db.withConnection('ssfms-web', (conn) =>
      this.db.query<BookingDetails>(conn, FIND_BY_CUSTOMER, { customerId, customerName }),
    );
  }

  // Cancels only when the booking ID and the customer name match. Returns undefined when
  // they do not, so nobody can cancel someone else's booking by guessing an ID.
  cancelIfNameMatches(bookingId: string, customerName: string, reason: string): Promise<number | undefined> {
    return this.db.withConnection('ssfms-web', async (conn) => {
      const booking = await this.db.queryOne<BookingDetails>(conn, FIND_BY_ID_AND_NAME, { bookingId, customerName });
      if (!booking) return undefined;
      const result = await this.db.execute<unknown>(
        conn,
        `BEGIN prc_cancel_booking(p_booking_id => :bookingId, p_cancel_reason => :reason, p_refund_amount => :refund); END;`,
        { bookingId: booking.bookingId, reason, refund: { dir: oracledb.BIND_OUT, type: oracledb.NUMBER } },
      );
      await this.db.commit(conn);
      return (result.outBinds as { refund: number }).refund;
    });
  }
}
