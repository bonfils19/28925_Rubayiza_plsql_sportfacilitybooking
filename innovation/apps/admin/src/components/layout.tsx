import { Outlet } from "react-router-dom";
import { Header } from "./nav/header";
import { Sidebar } from "./nav/sidebar";

export default function Layout() {
  return (
    <div data-portal="" className="flex min-h-svh w-full bg-background">
      <Sidebar />
      <div className="flex min-w-0 flex-1 flex-col bg-background">
        <Header />
        <div className="mx-auto w-full bg-muted/50 max-w-[1344px] flex-1 px-2 py-6 sm:px-6 lg:px-8 lg:py-8">
          <Outlet />
        </div>
      </div>
    </div>
  );
}
