import { NavLink, useLocation } from "react-router-dom";
import { CalendarDays, LayoutDashboard, ScanLine, ShieldCheck, Users } from "lucide-react";
import { cn } from "../../lib/cn";
import type { NavItem } from "../../@types/nav";

export const navData: NavItem[] = [
  { title: "Dashboard", url: "/", icon: LayoutDashboard },
  { title: "Bookings", url: "/bookings", icon: CalendarDays },
  { title: "Check-in", url: "/check-in", icon: ScanLine },
  { title: "Customers", url: "/customers", icon: Users },
  { title: "Security", url: "/security", icon: ShieldCheck },
];

export const NavElements = () => {
  const location = useLocation();
  const pathname: string = location.pathname;
  const isActive = (path: string) => {
    return pathname === path;
  };
  return (
    <div className="relative flex w-full min-w-0 flex-col p-2">
      <div className="flex h-8 shrink-0 items-center px-2 text-xs font-medium text-muted-foreground">
        Navigation
      </div>
      <ul className="flex w-full min-w-0 flex-col gap-0.5 text-sm">
        {navData.map((item) => {
          const Icon = item.icon;
          return (
            <li key={item.title} className="relative">
              <NavLink
                to={item.url}
                data-active={isActive(item.url)}
                className={cn(
                  "flex w-full items-center gap-2 overflow-hidden p-2 text-left text-sm outline-none hover:bg-muted hover:text-foreground [&_svg]:size-4 [&_svg]:shrink-0",
                  "relative h-10 hover:bg-muted/60 data-[active=true]:bg-primary/15 data-[active=true]:font-medium data-[active=true]:text-primary data-[active=true]:before:absolute data-[active=true]:before:inset-y-0 data-[active=true]:before:left-0 data-[active=true]:before:w-0.5 data-[active=true]:before:bg-primary",
                )}
              >
                <Icon strokeWidth={1.8} />
                <span>{item.title}</span>
              </NavLink>
            </li>
          );
        })}
      </ul>
    </div>
  );
};
