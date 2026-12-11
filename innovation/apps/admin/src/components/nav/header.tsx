import { useLocation } from "react-router-dom";
import { navData } from "./items";

export const Header = () => {
  const { pathname } = useLocation();
  const title = navData.find((item) => item.url === pathname)?.title ?? "Dashboard";
  return (
    <header className="sticky top-0 z-30 flex h-16 shrink-0 items-center justify-between gap-3 border-b border-border bg-card px-4 lg:px-6">
      <div className="flex min-w-0 items-center gap-3">
        <h1 className="text-lg font-medium tracking-tight">{title}</h1>
      </div>
      <div className="flex items-center gap-2">
        <span className="flex size-8 items-center justify-center rounded-full border border-border bg-muted text-xs font-medium">
          FO
        </span>
        <span className="hidden text-sm font-medium sm:inline">Facility owner</span>
      </div>
    </header>
  );
};
