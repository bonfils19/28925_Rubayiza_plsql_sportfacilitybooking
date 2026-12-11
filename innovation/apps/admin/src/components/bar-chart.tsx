import { Bar, BarChart as RBarChart, CartesianGrid, Legend, ResponsiveContainer, Tooltip, XAxis, YAxis } from "recharts";
import { formatCompact, formatNumber } from "../lib/format";

export interface Series {
  key: string;
  name: string;
  color: string;
}

interface Props {
  data: object[];
  xKey: string;
  series: Series[];
  height?: number;
  xFormat?: (value: string | number) => string;
}

const axisTick = { fill: "hsl(0 0% 38%)", fontSize: 12 };

// Thin bars with rounded tops, recessive grid, one y-axis, hover tooltip,
// a legend only for two or more series, and the same numbers as a table.
export const BarChart = ({ data, xKey, series, height = 260, xFormat }: Props) => {
  const rows = data as Record<string, string | number>[];
  return (
    <div className="flex flex-col gap-3">
      <div style={{ height }}>
        <ResponsiveContainer width="100%" height="100%">
          <RBarChart data={rows} barGap={2} barCategoryGap="20%" margin={{ top: 4, right: 4, bottom: 0, left: 0 }}>
            <CartesianGrid vertical={false} stroke="hsl(0 0% 90%)" />
            <XAxis
              dataKey={xKey}
              tick={axisTick}
              tickLine={false}
              axisLine={{ stroke: "hsl(0 0% 80%)" }}
              tickFormatter={xFormat}
              interval="preserveStartEnd"
            />
            <YAxis tick={axisTick} tickLine={false} axisLine={false} width={48} tickFormatter={formatCompact} />
            <Tooltip
              cursor={{ fill: "hsl(0 0% 0% / 0.04)" }}
              contentStyle={{ background: "hsl(0 0% 100%)", border: "1px solid hsl(0 0% 85%)", borderRadius: 0, fontSize: 12 }}
              labelStyle={{ color: "hsl(0 0% 9%)" }}
              itemStyle={{ color: "hsl(0 0% 25%)" }}
              labelFormatter={(label) => (xFormat ? xFormat(label as string | number) : String(label))}
              formatter={(value) => formatNumber(Number(value))}
            />
            {series.length > 1 ? (
              <Legend iconType="square" wrapperStyle={{ fontSize: 12, color: "hsl(0 0% 38%)" }} />
            ) : null}
            {series.map((s) => (
              <Bar key={s.key} dataKey={s.key} name={s.name} fill={s.color} radius={[4, 4, 0, 0]} maxBarSize={36} />
            ))}
          </RBarChart>
        </ResponsiveContainer>
      </div>
      <details className="text-xs text-muted-foreground">
        <summary className="cursor-pointer select-none">Show as table</summary>
        <table className="mt-2 w-full">
          <thead>
            <tr>
              <th className="py-1 text-left font-medium">{xKey}</th>
              {series.map((s) => (
                <th key={s.key} className="py-1 text-right font-medium">
                  {s.name}
                </th>
              ))}
            </tr>
          </thead>
          <tbody>
            {rows.map((r) => (
              <tr key={String(r[xKey])} className="border-t border-border text-foreground">
                <td className="py-1">{xFormat ? xFormat(r[xKey]) : String(r[xKey])}</td>
                {series.map((s) => (
                  <td key={s.key} className="py-1 text-right tabular-nums">
                    {formatNumber(Number(r[s.key] ?? 0))}
                  </td>
                ))}
              </tr>
            ))}
          </tbody>
        </table>
      </details>
    </div>
  );
};
