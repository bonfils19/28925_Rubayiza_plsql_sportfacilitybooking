import { CircleAlert } from 'lucide-react';
import { Alert, AlertDescription, AlertTitle } from '@/components/ui/alert';
import { ApiError } from '@/lib/api';

// Shows the database's own message for rule errors (HTTP 409), or a short general message.
export function ErrorAlert({ error, title }: { error: unknown; title: string }) {
  const message = error instanceof ApiError || error instanceof Error ? error.message : 'Something went wrong.';
  const code = error instanceof ApiError ? error.code : undefined;
  return (
    <Alert variant="destructive">
      <CircleAlert />
      <AlertTitle>{title}</AlertTitle>
      <AlertDescription>
        <p>{message}</p>
        {code && <p className="text-xs">Database code {code}. Nothing was saved.</p>}
      </AlertDescription>
    </Alert>
  );
}
