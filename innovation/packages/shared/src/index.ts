// Request and response types shared by the API, the web app and the admin app.

export interface HealthResponse {
  status: 'ok';
  pool: 'open';
  pdb: string;
  dbUser: string;
}

export interface RuleStatusResponse {
  allowed: boolean;
  reason: string | null;
}

export interface ApiErrorResponse {
  code?: string;
  message: string | string[];
}

// Customer web: courts, form options and free hours.

export interface Court {
  courtId: string;
  courtName: string;
  sport: string;
  hourlyRate: number;
}

export interface CustomerOptions {
  ageGroups: string[];
  customerTypes: string[];
  paymentMethods: string[];
}

export interface HourSlot {
  startHour: number;
  free: boolean;
}

export interface AvailabilityResponse {
  courtId: string;
  date: string;
  hours: HourSlot[];
}

// Customer web: book, find and cancel.

export interface CreateBookingRequest {
  customerId?: string;
  customerName?: string;
  ageGroup?: string;
  customerType?: string;
  courtId: string;
  date: string;
  startHour: number;
  hours: number;
  players: number;
  paymentMethod: string;
  promoCode?: string;
}

export interface CreateBookingResponse {
  customerId: string;
  bookingId: string;
  priceCharged: number;
}

export interface BookingDetails {
  bookingId: string;
  customerId: string;
  customerName: string;
  bookingDate: string;
  startHour: number;
  hoursBooked: number;
  courtId: string;
  courtName: string;
  sport: string;
  players: number;
  status: string;
  bookedVia: string;
  cancelReason: string | null;
  priceCharged: number;
  refundAmount: number;
  paymentMethod: string | null;
}

export interface CancelBookingRequest {
  name: string;
  reason: string;
}

export interface CancelBookingResponse {
  bookingId: string;
  refund: number;
}

// Admin: owner dashboard.

export interface DashboardSummary {
  totalBookings: number;
  customers: number;
  incomeKept: number;
  cancelRatePct: number;
  noShowRatePct: number;
  upcomingBooked: number;
}

export interface MonthlyIncome {
  month: string;
  totalBookings: number;
  completed: number;
  cancelled: number;
  noShows: number;
  incomeKept: number;
}

export interface SportIncome {
  sport: string;
  bookings: number;
  bookedHours: number;
  incomeKept: number;
}

export interface HourlyDemand {
  dayType: 'Weekday' | 'Weekend';
  startHour: number;
  sessions: number;
}

// Admin: customers and bookings.

export interface CustomerSearchResult {
  customerId: string;
  customerName: string;
  ageGroup: string;
  customerType: string;
}

export interface UpcomingBooking {
  bookingId: string;
  bookingDate: string;
  startHour: number;
  hoursBooked: number;
  courtName: string;
  sport: string;
  customerId: string;
  customerName: string;
  priceCharged: number;
}

export interface AdminCancelBookingRequest {
  reason: string;
}

// Admin: security monitor.

export interface AuditTotal {
  result: 'ALLOWED' | 'DENIED';
  attempts: number;
}

export interface DeniedPerDay {
  day: string;
  dbUser: string;
  denied: number;
}

export interface AuditRow {
  auditId: number;
  actionTime: string;
  dbUser: string;
  module: string | null;
  tableName: string;
  operation: string;
  result: 'ALLOWED' | 'DENIED';
  dateSimulated: 'Y' | 'N';
  message: string | null;
}

export interface SecurityResponse {
  totals: AuditTotal[];
  deniedPerDay: DeniedPerDay[];
  recent: AuditRow[];
}

// Ticket check-in. The QR code on a ticket holds "RBG-TICKET:<booking ID>:<customer ID>".
export interface CheckInRequest {
  code: string;
}
