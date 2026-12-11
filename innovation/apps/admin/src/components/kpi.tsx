import type { LucideIcon } from "lucide-react";

interface Props {
  label: string;
  value: string;
  icon: LucideIcon;
  note?: string;
}

export const Kpi = ({ label, value, icon: Icon, note }: Props) => {
  return (
    <div className="flex flex-col gap-2 border border-border bg-card p-4">
      <div className="flex items-center justify-between text-muted-foreground">
        <span className="text-sm">{label}</span>
        <Icon className="size-4" strokeWidth={1.8} />
      </div>
      <span className="text-2xl font-medium tracking-tight tabular-nums">{value}</span>
      {note ? <span className="text-xs text-muted-foreground">{note}</span> : null}
    </div>
  );
};
