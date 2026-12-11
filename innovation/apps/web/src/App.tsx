import { CalendarCheck, Search, Volleyball } from 'lucide-react';
import { NavLink, Navigate, Route, Routes } from 'react-router';
import { RuleBanner } from '@/components/rule-banner';
import { cn } from '@/lib/utils';
import { BookPage } from '@/pages/book-page';
import { MyBookingPage } from '@/pages/my-booking-page';

const navClass = ({ isActive }: { isActive: boolean }) =>
  cn(
    'inline-flex items-center gap-2 rounded-md px-3 py-2 text-sm font-medium',
    isActive ? 'bg-primary/15 text-primary' : 'text-muted-foreground hover:bg-muted hover:text-foreground',
  );

export function App() {
  return (
    <div className="min-h-svh bg-muted/50">
      <header className="sticky top-0 z-30 border-b bg-card">
        <div className="mx-auto flex min-h-16 max-w-4xl flex-wrap items-center justify-between gap-3 px-4 py-2">
          <div className="flex items-center gap-3">
            <span className="flex size-8 items-center justify-center bg-primary text-primary-foreground">
              <Volleyball className="size-5" strokeWidth={2} />
            </span>
            <div>
              <div className="text-lg font-bold leading-tight tracking-tight">SSFMS COURT BOOKING</div>
              <div className="text-xs text-muted-foreground">Smart Sports Facility Booking and Management System</div>
            </div>
          </div>
          <nav className="flex gap-1">
            <NavLink to="/book" className={navClass}>
              <CalendarCheck className="size-4" /> Book a court
            </NavLink>
            <NavLink to="/my-booking" className={navClass}>
              <Search className="size-4" /> My booking
            </NavLink>
          </nav>
        </div>
      </header>
      <main className="mx-auto flex max-w-4xl flex-col gap-6 px-4 py-6">
        <RuleBanner />
        <Routes>
          <Route path="/" element={<Navigate to="/book" replace />} />
          <Route path="/book" element={<BookPage />} />
          <Route path="/my-booking" element={<MyBookingPage />} />
          <Route path="*" element={<Navigate to="/book" replace />} />
        </Routes>
      </main>
    </div>
  );
}
