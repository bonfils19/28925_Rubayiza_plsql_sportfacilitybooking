import type { ButtonHTMLAttributes } from "react";
import { cn } from "../lib/cn";

type Variant = "primary" | "outline" | "destructive";

interface Props extends ButtonHTMLAttributes<HTMLButtonElement> {
  variant?: Variant;
}

const variantClassName: Record<Variant, string> = {
  primary: "bg-primary text-primary-foreground hover:bg-primary/80",
  outline: "border-border bg-card text-foreground hover:bg-muted",
  destructive: "bg-destructive text-white hover:bg-destructive/80",
};

export const Button = ({
  className,
  type = "button",
  variant = "primary",
  ...props
}: Props) => {
  return (
    <button
      type={type}
      className={cn(
        "inline-flex h-10 shrink-0 cursor-pointer items-center justify-center gap-1.5 border border-transparent px-2.5 text-sm font-medium whitespace-nowrap transition-colors disabled:pointer-events-none disabled:opacity-50 [&_svg]:size-4",
        variantClassName[variant],
        className,
      )}
      {...props}
    />
  );
};
