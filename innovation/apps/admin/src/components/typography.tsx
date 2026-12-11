import type { ElementType, ReactNode } from "react";
import { cn } from "../lib/cn";

type TypographyWeight = "normal" | "medium";
type TypographyColor = "gray" | "gray_900";
type TypographyVariant = "p" | "sectionTitle";

interface Props {
  children: ReactNode;
  className?: string;
  weight?: TypographyWeight;
  color?: TypographyColor;
  variant?: TypographyVariant;
}

const weightClassName: Record<TypographyWeight, string> = {
  normal: "font-normal",
  medium: "font-medium",
};

const colorClassName: Record<TypographyColor, string> = {
  gray: "text-muted-foreground",
  gray_900: "text-foreground",
};

const variantClassName: Record<TypographyVariant, string> = {
  p: "",
  sectionTitle: "font-normal tracking-tight text-foreground text-2xl",
};

export const Typography = ({
  children,
  className,
  weight = "normal",
  color = "gray",
  variant = "p",
}: Props) => {
  const Component: ElementType = variant === "sectionTitle" ? "h2" : "p";
  return (
    <Component
      className={cn(
        "text-[14px]",
        weightClassName[weight],
        colorClassName[color],
        variantClassName[variant],
        className,
      )}
    >
      {children}
    </Component>
  );
};
