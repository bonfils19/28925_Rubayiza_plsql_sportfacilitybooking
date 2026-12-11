import { useQuery } from "@tanstack/react-query";
import type { DashboardSummary, HourlyDemand, MonthlyIncome, SportIncome } from "@ssfms/shared";
import { Ban, CalendarCheck, CalendarClock, UserX, Users, Wallet } from "lucide-react";
import { BarChart } from "../components/bar-chart";
import { Card } from "../components/card";
import { ErrorBox } from "../components/error-box";
import { Kpi } from "../components/kpi";
import { PageIntro } from "../components/page-intro";
import { api } from "../lib/api";
import { formatHour, formatNumber } from "../lib/format";

const CHART_1 = "var(--chart-1)";
const CHART_2 = "var(--chart-2)";

export default function DashboardPage() {
  const summary = useQuery({ queryKey: ["summary"], queryFn: () => api<DashboardSummary>("/admin/dashboard/summary") });
  const monthly = useQuery({ queryKey: ["monthly"], queryFn: () => api<MonthlyIncome[]>("/admin/dashboard/monthly") });
  const bySport = useQuery({ queryKey: ["by-sport"], queryFn: () => api<SportIncome[]>("/admin/dashboard/by-sport") });
  const hourly = useQuery({ queryKey: ["hourly"], queryFn: () => api<HourlyDemand[]>("/admin/dashboard/hourly") });

  const hours = [...new Set((hourly.data ?? []).map((h) => h.startHour))].sort((a, b) => a - b);
  const sessions = (type: HourlyDemand["dayType"], hour: number) =>
    hourly.data?.find((h) => h.dayType === type && h.startHour === hour)?.sessions ?? 0;
  const hourlyRows = hours.map((hour) => ({
    hour,
    weekday: sessions("Weekday", hour),
    weekend: sessions("Weekend", hour),
  }));

  const s = summary.data;
  const error = summary.error ?? monthly.error ?? bySport.error ?? hourly.error;

  return (
    <div className="flex flex-col gap-6">
      <PageIntro>How the facility is doing, worked out from every booking in the database.</PageIntro>
      {error ? <ErrorBox error={error} title="The figures could not be loaded" /> : null}

      <div className="grid gap-3 sm:grid-cols-2 xl:grid-cols-3">
        <Kpi label="Bookings" value={s ? formatNumber(s.totalBookings) : "-"} icon={CalendarCheck} note="Since the start" />
        <Kpi label="Customers" value={s ? formatNumber(s.customers) : "-"} icon={Users} note="People registered" />
        <Kpi label="Money earned" value={s ? formatNumber(Math.round(s.incomeKept)) : "-"} icon={Wallet} note="After refunds" />
        <Kpi label="Cancelled" value={s ? `${s.cancelRatePct}%` : "-"} icon={Ban} note="Of all bookings" />
        <Kpi label="Did not show up" value={s ? `${s.noShowRatePct}%` : "-"} icon={UserX} note="Of all bookings" />
        <Kpi label="Coming up" value={s ? formatNumber(s.upcomingBooked) : "-"} icon={CalendarClock} note="Sessions booked from today" />
      </div>

      <div className="grid gap-6 xl:grid-cols-2">
        <Card title="Money earned each month">
          <BarChart data={monthly.data ?? []} xKey="month" series={[{ key: "incomeKept", name: "Money earned", color: CHART_1 }]} />
        </Card>
        <Card title="Money earned by sport">
          <BarChart data={bySport.data ?? []} xKey="sport" series={[{ key: "incomeKept", name: "Money earned", color: CHART_1 }]} />
        </Card>
      </div>

      <Card title="Busiest hours" description="How many sessions were played at each start time, on weekdays and at weekends">
        <BarChart
          data={hourlyRows}
          xKey="hour"
          xFormat={(h) => formatHour(Number(h))}
          height={300}
          series={[
            { key: "weekday", name: "Weekday", color: CHART_1 },
            { key: "weekend", name: "Weekend", color: CHART_2 },
          ]}
        />
      </Card>
    </div>
  );
}
