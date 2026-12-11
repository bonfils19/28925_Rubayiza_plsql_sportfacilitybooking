import { CircleAlert, CircleCheck } from "lucide-react";
import { cn } from "../lib/cn";

// Plain-word result with an icon, so meaning never depends on colour alone.
export const StatusLabel = ({ value }: { value: "ALLOWED" | "DENIED" }) => {
  const allowed = value === "ALLOWED";
  const Icon = allowed ? CircleCheck : CircleAlert;
  return (
    <span className={cn("inline-flex items-center gap-1 text-xs font-medium", allowed ? "text-primary" : "text-destructive")}>
      <Icon className="size-3.5" strokeWidth={2} />
      {allowed ? "Allowed" : "Refused"}
    </span>
  );
};
