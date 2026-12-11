import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import type { BookingDetails, CancelBookingRequest, CancelBookingResponse } from '@ssfms/shared';
import { CircleCheck, Loader, Search } from 'lucide-react';
import { useState, type FormEvent } from 'react';
import { ErrorAlert } from '@/components/error-alert';
import { Alert, AlertDescription, AlertTitle } from '@/components/ui/alert';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { api } from '@/lib/api';
import { formatHour, formatNumber } from '@/lib/utils';

interface Lookup {
  bookingId: string;
  name: string;
}

export function MyBookingPage() {
  const queryClient = useQueryClient();
  const [bookingId, setBookingId] = useState('');
  const [name, setName] = useState('');
  const [lookup, setLookup] = useState<Lookup | null>(null);
  const [reason, setReason] = useState('Customer request');

  const booking = useQuery({
    queryKey: ['booking', lookup?.bookingId, lookup?.name],
    queryFn: () =>
      api<BookingDetails>(`/bookings/${encodeURIComponent(lookup!.bookingId)}?name=${encodeURIComponent(lookup!.name)}`),
    enabled: lookup !== null,
  });

  const cancel = useMutation({
    mutationFn: (body: CancelBookingRequest) =>
      api<CancelBookingResponse>(`/bookings/${encodeURIComponent(lookup!.bookingId)}/cancel`, body),
    onSuccess: () => void queryClient.invalidateQueries({ queryKey: ['booking'] }),
  });

  function find(event: FormEvent) {
    event.preventDefault();
    cancel.reset();
    setLookup({ bookingId: bookingId.trim(), name: name.trim() });
  }

  const b = booking.data;

  return (
    <div className="flex flex-col gap-6">
      <Card>
        <CardHeader>
          <CardTitle>Find my booking</CardTitle>
          <CardDescription>Enter your booking ID and the name the booking was made under.</CardDescription>
        </CardHeader>
        <CardContent>
          <form onSubmit={find} className="grid gap-4 sm:grid-cols-[1fr_2fr_auto] sm:items-end">
            <div className="grid gap-2">
              <Label htmlFor="booking-id">Booking ID</Label>
              <Input
                id="booking-id"
                placeholder="BK00505"
                maxLength={10}
                value={bookingId}
                onChange={(e) => setBookingId(e.target.value)}
                required
              />
            </div>
            <div className="grid gap-2">
              <Label htmlFor="name">Name</Label>
              <Input id="name" maxLength={100} value={name} onChange={(e) => setName(e.target.value)} required />
            </div>
            <Button type="submit" disabled={booking.isFetching}>
              {booking.isFetching ? <Loader className="animate-spin" /> : <Search />}
              Find
            </Button>
          </form>
        </CardContent>
      </Card>

      {booking.isError && <ErrorAlert error={booking.error} title="Booking not found" />}

      {b && (
        <Card>
          <CardHeader>
            <CardTitle className="flex items-center gap-3">
              Booking {b.bookingId}
              <Badge variant={b.status === 'Booked' ? 'default' : 'secondary'}>{b.status}</Badge>
            </CardTitle>
            <CardDescription>
              {b.customerName} ({b.customerId})
            </CardDescription>
          </CardHeader>
          <CardContent className="grid gap-6">
            <dl className="grid grid-cols-2 gap-x-6 gap-y-3 text-sm sm:grid-cols-3">
              <Item label="Court" value={`${b.courtName} (${b.sport})`} />
              <Item label="Date" value={b.bookingDate} />
              <Item label="Time" value={`${formatHour(b.startHour)} for ${b.hoursBooked} hour${b.hoursBooked > 1 ? 's' : ''}`} />
              <Item label="Players" value={String(b.players)} />
              <Item label="Price charged" value={formatNumber(b.priceCharged)} />
              <Item label="Refund" value={formatNumber(b.refundAmount)} />
              <Item label="Payment" value={b.paymentMethod ?? 'None'} />
              <Item label="Booked through" value={b.bookedVia} />
              {b.cancelReason && <Item label="Cancel reason" value={b.cancelReason} />}
            </dl>

            {b.status === 'Booked' && (
              <form
                className="grid gap-3 border-t pt-4 sm:grid-cols-[2fr_auto] sm:items-end"
                onSubmit={(e) => {
                  e.preventDefault();
                  cancel.mutate({ name: lookup!.name, reason: reason.trim() });
                }}
              >
                <div className="grid gap-2">
                  <Label htmlFor="reason">Reason for cancelling</Label>
                  <Input id="reason" maxLength={40} value={reason} onChange={(e) => setReason(e.target.value)} required />
                </div>
                <Button type="submit" variant="destructive" disabled={cancel.isPending}>
                  {cancel.isPending && <Loader className="animate-spin" />}
                  Cancel booking
                </Button>
              </form>
            )}
          </CardContent>
        </Card>
      )}

      {cancel.isError && <ErrorAlert error={cancel.error} title="The cancellation was not accepted" />}
      {cancel.isSuccess && (
        <Alert variant="success">
          <CircleCheck />
          <AlertTitle>Booking {cancel.data.bookingId} cancelled</AlertTitle>
          <AlertDescription>Refund: {formatNumber(cancel.data.refund)}.</AlertDescription>
        </Alert>
      )}
    </div>
  );
}

function Item({ label, value }: { label: string; value: string }) {
  return (
    <div>
      <dt className="text-muted-foreground">{label}</dt>
      <dd className="font-medium">{value}</dd>
    </div>
  );
}
