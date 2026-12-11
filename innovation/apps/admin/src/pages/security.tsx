import { useQuery } from "@tanstack/react-query";
import type { AuditRow, SecurityResponse } from "@ssfms/shared";
import { CircleAlert, CircleCheck } from "lucide-react";
import { Card } from "../components/card";
import { ErrorBox } from "../components/error-box";
import { Kpi } from "../components/kpi";
import { PageIntro } from "../components/page-intro";
import { StatusLabel } from "../components/status-label";
import { Table } from "../components/table";
import { api } from "../lib/api";
import { formatNumber } from "../lib/format";

// Plain names for the database accounts and the apps that use them.
const PEOPLE: Record<string, string> = {
  SSFMS_API: "Website",
  SSFMS_STAFF: "Staff",
  GAEL_ADMIN: "Database owner",
};
const APPS: Record<string, string> = { "ssfms-web": "customer site", "ssfms-admin": "admin app" };
const ACTIONS: Record<string, string> = { INSERT: "Add to", UPDATE: "Change", DELETE: "Remove from" };

const who = (dbUser: string, module?: string | null) => {
  const name = PEOPLE[dbUser] ?? dbUser;
  const app = module ? APPS[module] : undefined;
  return app ? `${name} (${app})` : name;
};
const what = (r: AuditRow) => `${ACTIONS[r.operation] ?? r.operation} ${r.tableName.toLowerCase().replace(/_/g, " ")}`;

export default function SecurityPage() {
  const { data, error, isPending } = useQuery({
    queryKey: ["security"],
    queryFn: () => api<SecurityResponse>("/admin/security"),
    refetchInterval: 30_000,
  });
  const total = (r: "ALLOWED" | "DENIED") => data?.totals.find((t) => t.result === r)?.attempts ?? 0;

  return (
    <div className="flex flex-col gap-6">
      <PageIntro>
        Every time someone tries to change data, the database writes it down. Changes are allowed only on Saturdays
        and Sundays that are not public holidays; on other days they are refused.
      </PageIntro>
      {error ? <ErrorBox error={error} title="The log could not be loaded" /> : null}

      <div className="grid gap-3 sm:grid-cols-2">
        <Kpi label="Changes allowed" value={data ? formatNumber(total("ALLOWED")) : "-"} icon={CircleCheck} note="Since the start" />
        <Kpi label="Changes refused" value={data ? formatNumber(total("DENIED")) : "-"} icon={CircleAlert} note="Tried on a weekday or a holiday" />
      </div>

      <Card title="Refused changes per day" description="Last 14 days">
        <Table
          rows={[...(data?.deniedPerDay ?? [])].sort((a, b) => b.day.localeCompare(a.day))}
          rowKey={(r) => `${r.day}-${r.dbUser}`}
          empty={isPending ? "Loading..." : "Nothing was refused in the last 14 days."}
          columns={[
            { header: "Day", cell: (r) => r.day },
            { header: "Who", cell: (r) => who(r.dbUser) },
            { header: "Refused", cell: (r) => formatNumber(r.denied), numeric: true },
          ]}
        />
      </Card>

      <Card title="Latest changes" description="The 15 most recent, newest first">
        <Table
          rows={(data?.recent ?? []).slice(0, 15)}
          rowKey={(r) => String(r.auditId)}
          empty={isPending ? "Loading..." : "No changes in the last 14 days."}
          columns={[
            { header: "When", cell: (r) => <span className="whitespace-nowrap">{r.actionTime}</span> },
            { header: "Who", cell: (r) => who(r.dbUser, r.module) },
            { header: "What", cell: (r) => what(r) },
            { header: "Result", cell: (r) => <StatusLabel value={r.result} /> },
          ]}
        />
      </Card>
    </div>
  );
}
