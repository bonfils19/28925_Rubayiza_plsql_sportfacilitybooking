import type { ReactNode } from "react";

// One plain sentence at the top of a page saying what it is for.
export const PageIntro = ({ children }: { children: ReactNode }) => (
  <p className="max-w-3xl text-sm text-muted-foreground">{children}</p>
);
