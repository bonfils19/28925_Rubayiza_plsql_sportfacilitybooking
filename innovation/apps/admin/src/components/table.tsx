import type { ReactNode } from "react";
import { cn } from "../lib/cn";

export interface Column<T> {
  header: string;
  cell: (row: T) => ReactNode;
  numeric?: boolean;
}

interface Props<T> {
  columns: Column<T>[];
  rows: T[];
  rowKey: (row: T) => string;
  empty?: string;
}

export function Table<T>({ columns, rows, rowKey, empty = "No rows." }: Props<T>) {
  if (rows.length === 0) {
    return <p className="border border-border bg-card px-4 py-6 text-sm text-muted-foreground">{empty}</p>;
  }
  return (
    <div className="overflow-x-auto border border-border">
      <table className="w-full text-sm">
        <thead className="bg-muted text-muted-foreground">
          <tr>
            {columns.map((c) => (
              <th key={c.header} className={cn("px-3 py-2 text-left font-medium whitespace-nowrap", c.numeric ? "text-right" : "")}>
                {c.header}
              </th>
            ))}
          </tr>
        </thead>
        <tbody>
          {rows.map((row) => (
            <tr key={rowKey(row)} className="border-t border-border bg-card hover:bg-muted/40">
              {columns.map((c) => (
                <td key={c.header} className={cn("px-3 py-2 align-top", c.numeric ? "text-right tabular-nums" : "")}>
                  {c.cell(row)}
                </td>
              ))}
            </tr>
          ))}
        </tbody>
      </table>
    </div>
  );
}
