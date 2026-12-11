import type { ReactNode } from "react";
import { cn } from "../lib/cn";
import { Typography } from "./typography";

interface Props {
  title?: string;
  description?: string;
  action?: ReactNode;
  className?: string;
  children: ReactNode;
}

export const Card = ({ title, description, action, className, children }: Props) => {
  return (
    <section className={cn("flex flex-col gap-4 border border-border bg-card p-4", className)}>
      {title ? (
        <div className="flex items-start justify-between gap-3">
          <div className="flex flex-col gap-0.5">
            <Typography weight="medium" color="gray_900">
              {title}
            </Typography>
            {description ? <Typography className="text-xs">{description}</Typography> : null}
          </div>
          {action}
        </div>
      ) : null}
      {children}
    </section>
  );
};
