import { RuleStatusCard } from "../rule-status";
import { Logo } from "./logo";
import { NavElements } from "./items";

export function Sidebar() {
  return (
    <aside
      data-slot="sidebar"
      className="sticky top-0 flex h-svh w-64 shrink-0 flex-col border-r border-border bg-card text-foreground"
    >
      <div className="flex h-16 items-center px-4 border-b border-border">
        <Logo />
      </div>
      <div className="no-scrollbar flex min-h-0 flex-1 flex-col overflow-auto">
        <NavElements />
      </div>
      <div className="p-2">
        <div className="h-px bg-border" />
        <div className="mt-2">
          <RuleStatusCard />
        </div>
      </div>
    </aside>
  );
}
