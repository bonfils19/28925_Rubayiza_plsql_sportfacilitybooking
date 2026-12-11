import { CircleAlert } from "lucide-react";
import { ApiError } from "../lib/api";

export const ErrorBox = ({ error, title }: { error: unknown; title: string }) => {
  const message = error instanceof Error ? error.message : "Something went wrong.";
  const code = error instanceof ApiError ? error.code : undefined;
  return (
    <div role="alert" className="flex gap-3 border border-destructive/40 bg-destructive/10 p-3 text-sm">
      <CircleAlert className="mt-0.5 size-4 shrink-0 text-destructive" strokeWidth={2} />
      <div className="flex flex-col gap-1">
        <span className="font-medium text-destructive">{title}</span>
        <span>{message}</span>
        {code ? <span className="text-xs text-muted-foreground">Database code {code}. Nothing was saved.</span> : null}
      </div>
    </div>
  );
};
