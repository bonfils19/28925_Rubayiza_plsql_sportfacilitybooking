import { useMutation } from "@tanstack/react-query";
import type { BookingDetails, CheckInRequest } from "@ssfms/shared";
import { Camera, CameraOff, CircleCheck, Loader, ScanLine } from "lucide-react";
import QrScanner from "qr-scanner";
import { useEffect, useRef, useState, type FormEvent } from "react";
import { Button } from "../components/button";
import { Card } from "../components/card";
import { ErrorBox } from "../components/error-box";
import { Input } from "../components/input";
import { PageIntro } from "../components/page-intro";
import { RuleBanner } from "../components/rule-status";
import { api } from "../lib/api";

function hour(h: number): string {
  return `${String(h).padStart(2, "0")}:00`;
}

export default function CheckInPage() {
  const videoRef = useRef<HTMLVideoElement>(null);
  const scannerRef = useRef<QrScanner | null>(null);
  const [cameraOn, setCameraOn] = useState(false);
  const [cameraError, setCameraError] = useState<string | null>(null);
  const [bookingId, setBookingId] = useState("");
  const [customerId, setCustomerId] = useState("");

  const checkIn = useMutation({
    mutationFn: (body: CheckInRequest) => api<BookingDetails>("/admin/check-in", body),
  });

  // One scan at a time: the camera pauses on a code until staff press "Scan next".
  const send = (code: string) => {
    scannerRef.current?.pause();
    checkIn.mutate({ code });
  };
  const sendRef = useRef(send);
  sendRef.current = send;

  useEffect(() => {
    if (!cameraOn || !videoRef.current) return;
    const scanner = new QrScanner(videoRef.current, (result) => sendRef.current(result.data), {
      returnDetailedScanResult: true,
      highlightScanRegion: true,
      maxScansPerSecond: 5,
    });
    scannerRef.current = scanner;
    scanner.start().catch(() => {
      setCameraError("The camera could not be opened. Allow camera access, or type the ticket details below.");
      setCameraOn(false);
    });
    return () => {
      scanner.destroy();
      scannerRef.current = null;
    };
  }, [cameraOn]);

  function next() {
    checkIn.reset();
    void scannerRef.current?.start();
  }

  function typed(event: FormEvent) {
    event.preventDefault();
    send(`RBG-TICKET:${bookingId.trim()}:${customerId.trim()}`);
  }

  const b = checkIn.data;

  return (
    <div className="flex flex-col gap-6">
      <PageIntro>
        Scan the QR code on a customer's ticket when they arrive. The database checks the ticket and marks it as used,
        so the same ticket cannot be used twice.
      </PageIntro>
      <RuleBanner />

      <div className="grid gap-6 lg:grid-cols-2">
        <Card
          title="Scan a ticket"
          description="Point the camera at the QR code."
          action={
            <Button
              variant={cameraOn ? "outline" : "primary"}
              onClick={() => {
                setCameraError(null);
                setCameraOn(!cameraOn);
              }}
            >
              {cameraOn ? <CameraOff /> : <Camera />}
              {cameraOn ? "Stop camera" : "Start camera"}
            </Button>
          }
        >
          <div className="flex aspect-video items-center justify-center overflow-hidden border border-border bg-muted">
            {cameraOn ? (
              <video ref={videoRef} className="h-full w-full object-cover" muted playsInline />
            ) : (
              <span className="flex items-center gap-2 text-sm text-muted-foreground">
                <ScanLine className="size-4" /> Camera is off
              </span>
            )}
          </div>
          {cameraError ? <p className="text-sm text-destructive">{cameraError}</p> : null}

          <form onSubmit={typed} className="flex flex-col gap-3 border-t border-border pt-4">
            <span className="text-sm text-muted-foreground">No camera? Type the details printed on the ticket.</span>
            <div className="grid gap-3 sm:grid-cols-[1fr_1fr_auto] sm:items-end">
              <Input
                id="ticket-booking"
                label="Booking ID"
                placeholder="BK05209"
                maxLength={10}
                value={bookingId}
                onChange={(e) => setBookingId(e.target.value)}
                required
              />
              <Input
                id="ticket-customer"
                label="Customer ID"
                placeholder="CU0030"
                maxLength={10}
                value={customerId}
                onChange={(e) => setCustomerId(e.target.value)}
                required
              />
              <Button type="submit" className="h-11" disabled={checkIn.isPending}>
                Check in
              </Button>
            </div>
          </form>
        </Card>

        <Card title="Result" description="What the database said about the last ticket.">
          {checkIn.isIdle ? <p className="text-sm text-muted-foreground">No ticket scanned yet.</p> : null}
          {checkIn.isPending ? (
            <p className="flex items-center gap-2 text-sm text-muted-foreground">
              <Loader className="size-4 animate-spin" /> Checking the ticket
            </p>
          ) : null}
          {checkIn.isError ? <ErrorBox error={checkIn.error} title="Ticket not accepted" /> : null}
          {b ? (
            <div role="status" className="flex gap-3 border border-primary/40 bg-primary/10 p-3 text-sm">
              <CircleCheck className="mt-0.5 size-4 shrink-0 text-primary" strokeWidth={2} />
              <div className="flex flex-col gap-1">
                <span className="font-medium text-primary">Ticket {b.bookingId} accepted and marked as used</span>
                <span>
                  {b.customerName} ({b.customerId})
                </span>
                <span>
                  {b.courtName} ({b.sport}), {b.bookingDate}, {hour(b.startHour)} to {hour(b.startHour + b.hoursBooked)}
                </span>
                <span>
                  {b.players} player{b.players > 1 ? "s" : ""}. Status: {b.status}
                </span>
              </div>
            </div>
          ) : null}
          {!checkIn.isIdle && !checkIn.isPending && cameraOn ? (
            <div>
              <Button variant="outline" onClick={next}>
                <ScanLine /> Scan next
              </Button>
            </div>
          ) : null}
        </Card>
      </div>
    </div>
  );
}
