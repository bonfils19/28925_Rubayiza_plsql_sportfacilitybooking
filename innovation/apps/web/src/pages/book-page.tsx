import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import type {
  AvailabilityResponse,
  Court,
  CreateBookingRequest,
  CreateBookingResponse,
  CustomerOptions,
} from '@ssfms/shared';
import { CircleCheck, Loader } from 'lucide-react';
import { useState, type FormEvent } from 'react';
import { ErrorAlert } from '@/components/error-alert';
import { TicketCard, type TicketData } from '@/components/ticket';
import { Alert, AlertDescription, AlertTitle } from '@/components/ui/alert';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { NativeSelect } from '@/components/ui/native-select';
import { api } from '@/lib/api';
import { cn, formatHour, formatNumber, nextSaturday, toIsoDate } from '@/lib/utils';

type CustomerMode = 'existing' | 'new';

export function BookPage() {
  const queryClient = useQueryClient();
  const [courtId, setCourtId] = useState('C01');
  const [date, setDate] = useState(nextSaturday());
  const [startHour, setStartHour] = useState<number | null>(null);
  const [hours, setHours] = useState(1);
  const [players, setPlayers] = useState(4);
  const [paymentMethod, setPaymentMethod] = useState('Card');
  const [promoCode, setPromoCode] = useState('');
  const [mode, setMode] = useState<CustomerMode>('existing');
  const [customerId, setCustomerId] = useState('');
  const [customerName, setCustomerName] = useState('');
  const [ageGroup, setAgeGroup] = useState('26-35');
  const [customerType, setCustomerType] = useState('Individual');

  const courts = useQuery({ queryKey: ['courts'], queryFn: () => api<Court[]>('/courts') });
  const options = useQuery({ queryKey: ['options'], queryFn: () => api<CustomerOptions>('/options') });
  const availability = useQuery({
    queryKey: ['availability', courtId, date],
    queryFn: () =>
      api<AvailabilityResponse>(`/availability?courtId=${encodeURIComponent(courtId)}&date=${encodeURIComponent(date)}`),
    enabled: Boolean(courtId && date),
  });

  const booking = useMutation({
    mutationFn: (body: CreateBookingRequest) => api<CreateBookingResponse>('/bookings', body),
    onSuccess: () => {
      setStartHour(null);
      void queryClient.invalidateQueries({ queryKey: ['availability'] });
    },
  });

  function submit(event: FormEvent) {
    event.preventDefault();
    if (startHour === null) return;
    const customer =
      mode === 'existing' ? { customerId: customerId.trim() } : { customerName: customerName.trim(), ageGroup, customerType };
    booking.mutate({
      ...customer,
      courtId,
      date,
      startHour,
      hours,
      players,
      paymentMethod,
      promoCode: promoCode.trim() || undefined,
    });
  }

  const court = courts.data?.find((c) => c.courtId === courtId);

  // Built from what was sent, since the form resets its start time after a booking.
  const sent = booking.variables;
  const bookedCourt = courts.data?.find((c) => c.courtId === sent?.courtId);
  const ticket: TicketData | null =
    booking.data && sent && bookedCourt
      ? {
          bookingId: booking.data.bookingId,
          customerId: booking.data.customerId,
          customerName: sent.customerName,
          courtName: bookedCourt.courtName,
          sport: bookedCourt.sport,
          date: sent.date,
          startHour: sent.startHour,
          hours: sent.hours,
          priceCharged: booking.data.priceCharged,
        }
      : null;

  return (
    <div className="flex flex-col gap-6">
      <Card>
        <CardHeader>
          <CardTitle>Book a court</CardTitle>
          <CardDescription>
            Choose a court, a date and a free start time. The price, any discount and the final checks are done by the
            database when you book.
          </CardDescription>
        </CardHeader>
        <CardContent>
          <form onSubmit={submit} className="grid gap-5">
            <div className="grid gap-4 sm:grid-cols-2">
              <div className="grid gap-2">
                <Label htmlFor="court">Court</Label>
                <NativeSelect
                  id="court"
                  value={courtId}
                  onChange={(e) => {
                    setCourtId(e.target.value);
                    setStartHour(null);
                  }}
                >
                  {courts.data?.map((c) => (
                    <option key={c.courtId} value={c.courtId}>
                      {c.courtId} - {c.courtName} ({c.sport})
                    </option>
                  ))}
                </NativeSelect>
                {court && (
                  <p className="text-xs text-muted-foreground">Base rate {formatNumber(court.hourlyRate)} per hour</p>
                )}
              </div>
              <div className="grid gap-2">
                <Label htmlFor="date">Date</Label>
                <Input
                  id="date"
                  type="date"
                  min={toIsoDate(new Date())}
                  value={date}
                  onChange={(e) => {
                    setDate(e.target.value);
                    setStartHour(null);
                  }}
                  required
                />
              </div>
            </div>

            <fieldset className="grid gap-2">
              <legend className="mb-2 text-sm font-medium">Start time</legend>
              {availability.isPending && (
                <p className="flex items-center gap-2 text-sm text-muted-foreground">
                  <Loader className="size-4 animate-spin" /> Loading free hours
                </p>
              )}
              {availability.isError && <ErrorAlert error={availability.error} title="Free hours could not be loaded" />}
              {availability.data && (
                <div className="grid grid-cols-4 gap-2 sm:grid-cols-8">
                  {availability.data.hours.map((slot) => {
                    const selected = startHour === slot.startHour;
                    return (
                      <Button
                        key={slot.startHour}
                        type="button"
                        variant={selected ? 'default' : 'outline'}
                        disabled={!slot.free}
                        aria-pressed={selected}
                        onClick={() => setStartHour(slot.startHour)}
                        className={cn('flex h-auto flex-col gap-0 py-1.5', !slot.free && 'line-through')}
                      >
                        <span>{formatHour(slot.startHour)}</span>
                        <span className="text-[10px] font-normal opacity-80">{slot.free ? 'Free' : 'Taken'}</span>
                      </Button>
                    );
                  })}
                </div>
              )}
            </fieldset>

            <div className="grid gap-4 sm:grid-cols-3">
              <div className="grid gap-2">
                <Label htmlFor="hours">Hours</Label>
                <NativeSelect id="hours" value={hours} onChange={(e) => setHours(Number(e.target.value))}>
                  <option value={1}>1 hour</option>
                  <option value={2}>2 hours</option>
                  <option value={3}>3 hours</option>
                  <option value={4}>4 hours</option>
                </NativeSelect>
              </div>
              <div className="grid gap-2">
                <Label htmlFor="players">Players</Label>
                <Input
                  id="players"
                  type="number"
                  min={1}
                  max={30}
                  value={players}
                  onChange={(e) => setPlayers(Number(e.target.value))}
                  required
                />
              </div>
              <div className="grid gap-2">
                <Label htmlFor="payment">Payment</Label>
                <NativeSelect id="payment" value={paymentMethod} onChange={(e) => setPaymentMethod(e.target.value)}>
                  {options.data?.paymentMethods.map((p) => (
                    <option key={p}>{p}</option>
                  ))}
                </NativeSelect>
              </div>
            </div>

            <div className="grid gap-2 sm:max-w-xs">
              <Label htmlFor="promo">Promo code (optional)</Label>
              <Input id="promo" value={promoCode} maxLength={20} onChange={(e) => setPromoCode(e.target.value)} />
            </div>

            <fieldset className="grid gap-3 rounded-lg border p-4">
              <legend className="px-1 text-sm font-medium">Customer</legend>
              <div className="flex flex-wrap gap-4 text-sm">
                <Label className="font-normal">
                  <input type="radio" name="mode" checked={mode === 'existing'} onChange={() => setMode('existing')} />
                  I have a customer ID
                </Label>
                <Label className="font-normal">
                  <input type="radio" name="mode" checked={mode === 'new'} onChange={() => setMode('new')} />
                  I am a new customer
                </Label>
              </div>
              {mode === 'existing' ? (
                <div className="grid gap-2 sm:max-w-xs">
                  <Label htmlFor="customer-id">Customer ID</Label>
                  <Input
                    id="customer-id"
                    placeholder="CU0016"
                    maxLength={10}
                    value={customerId}
                    onChange={(e) => setCustomerId(e.target.value)}
                    required
                  />
                  <p className="text-xs text-muted-foreground">Forgot your ID? Ask at the front desk. Staff can find it by your name.</p>
                </div>
              ) : (
                <div className="grid gap-4 sm:grid-cols-3">
                  <div className="grid gap-2">
                    <Label htmlFor="customer-name">Full name</Label>
                    <Input
                      id="customer-name"
                      maxLength={100}
                      value={customerName}
                      onChange={(e) => setCustomerName(e.target.value)}
                      required
                    />
                  </div>
                  <div className="grid gap-2">
                    <Label htmlFor="age-group">Age group</Label>
                    <NativeSelect id="age-group" value={ageGroup} onChange={(e) => setAgeGroup(e.target.value)}>
                      {options.data?.ageGroups.map((a) => (
                        <option key={a}>{a}</option>
                      ))}
                    </NativeSelect>
                  </div>
                  <div className="grid gap-2">
                    <Label htmlFor="customer-type">Customer type</Label>
                    <NativeSelect
                      id="customer-type"
                      value={customerType}
                      onChange={(e) => setCustomerType(e.target.value)}
                    >
                      {options.data?.customerTypes.map((t) => (
                        <option key={t}>{t}</option>
                      ))}
                    </NativeSelect>
                  </div>
                </div>
              )}
            </fieldset>

            <div className="flex items-center gap-3">
              <Button type="submit" disabled={startHour === null || booking.isPending}>
                {booking.isPending && <Loader className="animate-spin" />}
                Book {startHour !== null ? `at ${formatHour(startHour)}` : ''}
              </Button>
              {startHour === null && <span className="text-sm text-muted-foreground">Choose a free start time first.</span>}
            </div>
          </form>
        </CardContent>
      </Card>

      {booking.isError && <ErrorAlert error={booking.error} title="The booking was not accepted" />}
      {booking.isSuccess && (
        <Alert variant="success">
          <CircleCheck />
          <AlertTitle>Booking confirmed</AlertTitle>
          <AlertDescription>
            <p>
              Booking ID <strong className="font-mono">{booking.data.bookingId}</strong>. Price charged{' '}
              {formatNumber(booking.data.priceCharged)}.
            </p>
            <p>
              Your customer ID is <strong className="font-mono">{booking.data.customerId}</strong>. Use it the next time
              you book, and to see or cancel your bookings under My bookings.
            </p>
            {ticket && (
              <div className="mt-2 w-full">
                <TicketCard ticket={ticket} />
              </div>
            )}
          </AlertDescription>
        </Alert>
      )}
    </div>
  );
}
