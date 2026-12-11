import { useMutation, useQuery, useQueryClient } from "@tanstack/react-query";
import type { CancelBookingResponse, UpcomingBooking } from "@ssfms/shared";
import { CircleCheck, X } from "lucide-react";
import { useRef, useState, type FormEvent } from "react";
import { Button } from "../components/button";
import { Card } from "../components/card";
import { ErrorBox } from "../components/error-box";
import { Input } from "../components/input";
import { RuleBanner } from "../components/rule-status";
import { Table } from "../components/table";
import { api } from "../lib/api";
import { formatHour, formatNumber } from "../lib/format";

export default function BookingsPage() {
  const queryClient = useQueryClient();
  const dialogRef = useRef<HTMLDialogElement>(null);
  const [selected, setSelected] = useState<UpcomingBooking | null>(null);
  const [reason, setReason] = useState("Facility maintenance");
  const [done, setDone] = useState<CancelBookingResponse | null>(null);

  const upcoming = useQuery({
    queryKey: ["upcoming"],
    queryFn: () => api<UpcomingBooking[]>("/admin/bookings/upcoming"),
  });

  const cancel = useMutation({
    mutationFn: (b: UpcomingBooking) =>
      api<CancelBookingResponse>(`/admin/bookings/${encodeURIComponent(b.bookingId)}/cancel`, { reason: reason.trim() }),
    onSuccess: (result) => {
      setDone(result);
      dialogRef.current?.close();
      void queryClient.invalidateQueries({ queryKey: ["upcoming"] });
    },
  });

  const openCancel = (b: UpcomingBooking) => {
    setSelected(b);
    cancel.reset();
    dialogRef.current?.showModal();
  };

  const submitCancel = (event: FormEvent) => {
    event.preventDefault();
    if (selected) cancel.mutate(selected);
  };

  return (
    <div className="flex flex-col gap-6">
      <RuleBanner />

      {done ? (
        <div className="flex items-center gap-2 border border-primary/40 bg-primary/10 p-3 text-sm">
          <CircleCheck className="size-4 text-primary" />
          Booking {done.bookingId} cancelled. Refund {formatNumber(done.refund)}.
        </div>
      ) : null}

      <Card title="Upcoming bookings" description="Sessions booked from today on. When you cancel, the database works out any refund.">
        {upcoming.isError ? <ErrorBox error={upcoming.error} title="Bookings could not be loaded" /> : null}
        <Table
          rows={upcoming.data ?? []}
          rowKey={(b) => b.bookingId}
          empty={upcoming.isPending ? "Loading..." : "No upcoming bookings yet. They appear here when customers book on a weekend."}
          columns={[
            { header: "Booking", cell: (b) => b.bookingId },
            { header: "Date", cell: (b) => b.bookingDate },
            { header: "Time", cell: (b) => `${formatHour(b.startHour)} (${b.hoursBooked} h)` },
            { header: "Court", cell: (b) => `${b.courtName} (${b.sport})` },
            { header: "Customer", cell: (b) => `${b.customerName} (${b.customerId})` },
            { header: "Price", cell: (b) => formatNumber(b.priceCharged), numeric: true },
            {
              header: "Action",
              cell: (b) => (
                <Button variant="outline" className="h-8" onClick={() => openCancel(b)}>
                  Cancel
                </Button>
              ),
            },
          ]}
        />
      </Card>

      <dialog
        ref={dialogRef}
        className="m-auto w-full max-w-md border border-border bg-card p-0 text-foreground backdrop:bg-black/40"
      >
        <form onSubmit={submitCancel} className="flex flex-col gap-4 p-5">
          <div className="flex items-start justify-between">
            <div>
              <h2 className="text-lg font-medium">Cancel booking {selected?.bookingId}</h2>
              <p className="text-sm text-muted-foreground">
                {selected ? `${selected.customerName}, ${selected.bookingDate} at ${formatHour(selected.startHour)}` : ""}
              </p>
            </div>
            <button type="button" aria-label="Close" className="cursor-pointer p-1 text-muted-foreground" onClick={() => dialogRef.current?.close()}>
              <X className="size-4" />
            </button>
          </div>
          <Input
            id="cancel-reason"
            label="Reason"
            maxLength={40}
            required
            value={reason}
            onChange={(e) => setReason(e.target.value)}
          />
          {cancel.isError ? <ErrorBox error={cancel.error} title="The booking was not cancelled" /> : null}
          <div className="flex justify-end gap-2">
            <Button variant="outline" onClick={() => dialogRef.current?.close()}>
              Keep booking
            </Button>
            <Button type="submit" variant="destructive" disabled={cancel.isPending}>
              {cancel.isPending ? "Cancelling..." : "Cancel booking"}
            </Button>
          </div>
        </form>
      </dialog>
    </div>
  );
}
