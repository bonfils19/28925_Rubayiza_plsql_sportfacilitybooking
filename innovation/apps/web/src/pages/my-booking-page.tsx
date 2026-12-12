import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import type { BookingDetails, CancelBookingRequest, CancelBookingResponse } from '@ssfms/shared';
import { CircleCheck, Loader, Search } from 'lucide-react';
import { useState, type FormEvent, type ReactNode } from 'react';
import { ErrorAlert } from '@/components/error-alert';
import { DownloadTicketButton } from '@/components/ticket';
import { Alert, AlertDescription, AlertTitle } from '@/components/ui/alert';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { api } from '@/lib/api';
import { formatHour, formatNumber } from '@/lib/utils';

interface Lookup {
  customerId: string;
  name: string;
}

function today(): string {
  const d = new Date();
  return `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}`;
}

export function MyBookingPage() {
  const queryClient = useQueryClient();
  const [customerId, setCustomerId] = useState('');
  const [name, setName] = useState('');
  const [lookup, setLookup] = useState<Lookup | null>(null);

  const bookings = useQuery({
    queryKey: ['my-bookings', lookup?.customerId, lookup?.name],
    queryFn: () =>
      api<BookingDetails[]>(
        `/bookings?customerId=${encodeURIComponent(lookup!.customerId)}&name=${encodeURIComponent(lookup!.name)}`,
      ),
    enabled: lookup !== null,
  });

  const cancel = useMutation({
    mutationFn: ({ bookingId, body }: { bookingId: string; body: CancelBookingRequest }) =>
      api<CancelBookingResponse>(`/bookings/${encodeURIComponent(bookingId)}/cancel`, body),
    onSuccess: () => void queryClient.invalidateQueries({ queryKey: ['my-bookings'] }),
  });

  function find(event: FormEvent) {
    event.preventDefault();
    cancel.reset();
    setLookup({ customerId: customerId.trim(), name: name.trim() });
  }

  const now = today();
  const hour = new Date().getHours();
  const isUpcoming = (b: BookingDetails) =>
    b.status === 'Booked' && (b.bookingDate > now || (b.bookingDate === now && b.startHour > hour));
  const list = bookings.data ?? [];
  const upcoming = list.filter(isUpcoming).reverse();
  const past = list.filter((b) => !isUpcoming(b));

  return (
    <div className="flex flex-col gap-6">
      <Card>
        <CardHeader>
          <CardTitle>My bookings</CardTitle>
          <CardDescription>
            Enter your customer ID and your first name, last name or full name. Forgot your ID? Ask at the front desk.
          </CardDescription>
        </CardHeader>
        <CardContent>
          <form onSubmit={find} className="grid gap-4 sm:grid-cols-[1fr_2fr_auto] sm:items-end">
            <div className="grid gap-2">
              <Label htmlFor="customer-id">Customer ID</Label>
              <Input
                id="customer-id"
                placeholder="CU0016"
                maxLength={10}
                value={customerId}
                onChange={(e) => setCustomerId(e.target.value)}
                required
              />
            </div>
            <div className="grid gap-2">
              <Label htmlFor="name">Name</Label>
              <Input id="name" maxLength={100} value={name} onChange={(e) => setName(e.target.value)} required />
            </div>
            <Button type="submit" disabled={bookings.isFetching}>
              {bookings.isFetching ? <Loader className="animate-spin" /> : <Search />}
              Find
            </Button>
          </form>
        </CardContent>
      </Card>

      {bookings.isError && <ErrorAlert error={bookings.error} title="No bookings found" />}
      {cancel.isError && <ErrorAlert error={cancel.error} title="The cancellation was not accepted" />}
      {cancel.isSuccess && (
        <Alert variant="success">
          <CircleCheck />
          <AlertTitle>Booking {cancel.data.bookingId} cancelled</AlertTitle>
          <AlertDescription>Refund: {formatNumber(cancel.data.refund)}.</AlertDescription>
        </Alert>
      )}

      {bookings.isSuccess && (
        <>
          <Card>
            <CardHeader>
              <CardTitle>Coming up</CardTitle>
              <CardDescription>
                {list[0].customerName} ({list[0].customerId}). Cancel any session you will not use; the refund
                depends on how early you cancel.
              </CardDescription>
            </CardHeader>
            <CardContent className="grid gap-3">
              {upcoming.length === 0 && <p className="text-sm text-muted-foreground">No upcoming bookings.</p>}
              {upcoming.map((b) => (
                <BookingRow key={b.bookingId} b={b}>
                  <div className="flex gap-2">
                    <DownloadTicketButton
                      size="sm"
                      ticket={{
                        bookingId: b.bookingId,
                        customerId: b.customerId,
                        customerName: b.customerName,
                        courtName: b.courtName,
                        sport: b.sport,
                        date: b.bookingDate,
                        startHour: b.startHour,
                        hours: b.hoursBooked,
                        priceCharged: b.priceCharged,
                      }}
                    />
                    <Button
                      variant="destructive"
                      size="sm"
                      disabled={cancel.isPending}
                      onClick={() => {
                        if (!window.confirm(`Cancel booking ${b.bookingId} on ${b.bookingDate}?`)) return;
                        cancel.mutate({ bookingId: b.bookingId, body: { name: lookup!.name, reason: 'Customer request' } });
                      }}
                    >
                      {cancel.isPending && cancel.variables?.bookingId === b.bookingId && (
                        <Loader className="animate-spin" />
                      )}
                      Cancel
                    </Button>
                  </div>
                </BookingRow>
              ))}
            </CardContent>
          </Card>

          {past.length > 0 && (
            <Card>
              <CardHeader>
                <CardTitle>Past and cancelled</CardTitle>
                <CardDescription>Sessions that are over or were cancelled.</CardDescription>
              </CardHeader>
              <CardContent className="grid gap-3">
                {past.map((b) => (
                  <BookingRow key={b.bookingId} b={b} />
                ))}
              </CardContent>
            </Card>
          )}
        </>
      )}
    </div>
  );
}

function BookingRow({ b, children }: { b: BookingDetails; children?: ReactNode }) {
  return (
    <div className="flex flex-wrap items-center justify-between gap-3 border p-3 text-sm">
      <div className="grid gap-1">
        <div className="flex items-center gap-2 font-medium">
          {b.courtName} ({b.sport})
          <Badge variant={b.status === 'Booked' ? 'default' : 'secondary'}>{b.status}</Badge>
        </div>
        <div className="text-muted-foreground">
          {b.bookingDate}, {formatHour(b.startHour)} for {b.hoursBooked} hour{b.hoursBooked > 1 ? 's' : ''} ·{' '}
          {formatNumber(b.priceCharged)}
          {b.refundAmount > 0 && <> · refund {formatNumber(b.refundAmount)}</>} · {b.bookingId}
        </div>
      </div>
      {children}
    </div>
  );
}
