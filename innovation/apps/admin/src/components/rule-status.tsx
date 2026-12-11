import { useQuery } from "@tanstack/react-query";
import type { RuleStatusResponse } from "@ssfms/shared";
import { CircleAlert, CircleCheck } from "lucide-react";
import { api } from "../lib/api";

function describe(reason: string): string {
  if (reason.startsWith("HOLIDAY")) {
    const name = reason.split(":")[1]?.trim();
    return name ? `Public holiday: ${name}` : "Public holiday";
  }
  return "Weekday";
}

// Sidebar card (where the starter showed storage use): today's Phase VI rule status.
export const RuleStatusCard = () => {
  const { data, isError } = useQuery({
    queryKey: ["rule-status"],
    queryFn: () => api<RuleStatusResponse>("/rule-status"),
    refetchInterval: 60_000,
  });
  const allowed = data?.allowed ?? false;
  return (
    <div className="flex flex-col gap-y-2 border border-border rounded-md px-2 py-2">
      <div className="flex items-center justify-between">
        <p className="text-sm font-medium text-foreground">Changes today</p>
        {data ? (
          <span className={allowed ? "flex items-center gap-1 text-xs text-primary" : "flex items-center gap-1 text-xs text-destructive"}>
            {allowed ? <CircleCheck className="size-3.5" /> : <CircleAlert className="size-3.5" />}
            {allowed ? "Allowed" : "Blocked"}
          </span>
        ) : null}
      </div>
      <p className="text-xs text-muted-foreground">
        {isError
          ? "The API cannot be reached."
          : !data
            ? "Checking..."
            : allowed
              ? "Weekend, not a holiday. Bookings and cancellations are accepted."
              : `${describe(data.reason ?? "")}. The database refuses every change and logs it.`}
      </p>
    </div>
  );
};

// Banner shown above pages that write.
export const RuleBanner = () => {
  const { data } = useQuery({
    queryKey: ["rule-status"],
    queryFn: () => api<RuleStatusResponse>("/rule-status"),
    refetchInterval: 60_000,
  });
  if (!data) return null;
  return data.allowed ? (
    <div className="flex items-center gap-2 border border-primary/40 bg-primary/10 p-3 text-sm">
      <CircleCheck className="size-4 text-primary" /> Changes are allowed today.
    </div>
  ) : (
    <div className="flex items-center gap-2 border border-destructive/40 bg-destructive/10 p-3 text-sm">
      <CircleAlert className="size-4 shrink-0 text-destructive" />
      Changes are not allowed today ({describe(data.reason ?? "").toLowerCase()}). Cancelling will be refused by the
      database and recorded on the Security page.
    </div>
  );
};
