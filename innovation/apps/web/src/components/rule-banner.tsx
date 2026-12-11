import { useQuery } from '@tanstack/react-query';
import type { RuleStatusResponse } from '@ssfms/shared';
import { CircleAlert, CircleCheck, Loader } from 'lucide-react';
import { Alert, AlertDescription, AlertTitle } from '@/components/ui/alert';
import { api } from '@/lib/api';

// fn_dml_block_reason returns WEEKDAY, HOLIDAY:<name>, or null when changes are allowed.
function describe(reason: string): string {
  if (reason.startsWith('HOLIDAY')) {
    const name = reason.split(':')[1]?.trim();
    return name ? `today is a public holiday (${name})` : 'today is a public holiday';
  }
  return 'today is a weekday';
}

export function RuleBanner() {
  const { data, isPending, isError } = useQuery({
    queryKey: ['rule-status'],
    queryFn: () => api<RuleStatusResponse>('/rule-status'),
    refetchInterval: 60_000,
  });

  if (isPending) {
    return (
      <Alert>
        <Loader className="animate-spin" />
        <AlertTitle>Checking whether changes are allowed today</AlertTitle>
      </Alert>
    );
  }
  if (isError) {
    return (
      <Alert variant="destructive">
        <CircleAlert />
        <AlertTitle>The booking service cannot be reached</AlertTitle>
        <AlertDescription>Check that the API is running on port 3000.</AlertDescription>
      </Alert>
    );
  }
  if (data.allowed) {
    return (
      <Alert variant="success">
        <CircleCheck />
        <AlertTitle>Changes are allowed today</AlertTitle>
        <AlertDescription>You can book and cancel sessions.</AlertDescription>
      </Alert>
    );
  }
  return (
    <Alert variant="destructive">
      <CircleAlert />
      <AlertTitle>Changes are not allowed today: {describe(data.reason ?? '')}</AlertTitle>
      <AlertDescription>
        Bookings and cancellations are only accepted on Saturdays and Sundays that are not public holidays. You can
        still check free hours and look up a booking.
      </AlertDescription>
    </Alert>
  );
}
