import { Download, Loader } from 'lucide-react';
import QRCode from 'qrcode';
import { useEffect, useState } from 'react';
import { Button } from '@/components/ui/button';
import { formatHour, formatNumber } from '@/lib/utils';

export interface TicketData {
  bookingId: string;
  customerId: string;
  customerName?: string;
  courtName: string;
  sport: string;
  date: string;
  startHour: number;
  hours: number;
  priceCharged: number;
}

// The admin app scans this text and sends it to prc_check_in_booking.
export function ticketCode(t: TicketData): string {
  return `RBG-TICKET:${t.bookingId}:${t.customerId}`;
}

function qrDataUrl(code: string): Promise<string> {
  return QRCode.toDataURL(code, { width: 512, margin: 1, errorCorrectionLevel: 'M' });
}

function timeText(t: TicketData): string {
  return `${formatHour(t.startHour)} to ${formatHour(t.startHour + t.hours)} (${t.hours} hour${t.hours > 1 ? 's' : ''})`;
}

async function imageDataUrl(url: string): Promise<string> {
  const blob = await (await fetch(url)).blob();
  return new Promise((resolve, reject) => {
    const reader = new FileReader();
    reader.onload = () => resolve(reader.result as string);
    reader.onerror = () => reject(reader.error);
    reader.readAsDataURL(blob);
  });
}

export async function downloadTicketPdf(t: TicketData): Promise<void> {
  const [{ jsPDF }, qr, logo] = await Promise.all([import('jspdf'), qrDataUrl(ticketCode(t)), imageDataUrl('/logo.png')]);
  const doc = new jsPDF({ unit: 'mm', format: [100, 165], compress: true });
  const left = 10;

  doc.addImage(logo, 'PNG', left, 9, 14, 14);
  doc.setFont('helvetica', 'bold').setFontSize(14).text('RBG SPORTS BOOKING', left + 18, 15);
  doc.setFont('helvetica', 'normal').setFontSize(10).setTextColor(90).text('Booking ticket', left + 18, 20.5);

  doc.addImage(qr, 'PNG', 25, 28, 50, 50);
  doc.setFont('courier', 'bold').setFontSize(11).setTextColor(0).text(t.bookingId, 50, 83, { align: 'center' });

  const rows: [string, string][] = [
    ['Court', `${t.courtName} (${t.sport})`],
    ['Date', t.date],
    ['Time', timeText(t)],
    ['Customer', t.customerName ? `${t.customerName} (${t.customerId})` : t.customerId],
    ['Price paid', formatNumber(t.priceCharged)],
  ];
  let y = 94;
  for (const [label, value] of rows) {
    doc.setFont('helvetica', 'normal').setFontSize(9).setTextColor(110).text(label, left, y);
    doc.setFont('helvetica', 'bold').setFontSize(10).setTextColor(0).text(value, left + 24, y, { maxWidth: 66 });
    y += 9;
  }

  doc.setDrawColor(200).line(left, 141, 90, 141);
  doc.setFont('helvetica', 'normal').setFontSize(8.5).setTextColor(90);
  doc.text(
    'Show this QR code at the court. Staff scan it to let you in. It can be used once, just before or during your session.',
    left,
    147,
    { maxWidth: 80 },
  );
  doc.save(`RBG_ticket_${t.bookingId}.pdf`);
}

export function DownloadTicketButton({ ticket, size = 'default' }: { ticket: TicketData; size?: 'default' | 'sm' }) {
  const [busy, setBusy] = useState(false);
  return (
    <Button
      type="button"
      variant="outline"
      size={size}
      disabled={busy}
      onClick={() => {
        setBusy(true);
        void downloadTicketPdf(ticket).finally(() => setBusy(false));
      }}
    >
      {busy ? <Loader className="animate-spin" /> : <Download />}
      {size === 'sm' ? 'Ticket' : 'Download ticket (PDF)'}
    </Button>
  );
}

export function TicketCard({ ticket }: { ticket: TicketData }) {
  const code = ticketCode(ticket);
  const [qr, setQr] = useState<string | null>(null);

  useEffect(() => {
    let active = true;
    void qrDataUrl(code).then((url) => active && setQr(url));
    return () => {
      active = false;
    };
  }, [code]);

  return (
    <div className="flex flex-wrap items-center gap-5 border bg-card p-4 text-foreground">
      <div className="flex size-40 items-center justify-center border bg-white">
        {qr ? (
          <img src={qr} alt={`QR code for ticket ${ticket.bookingId}`} className="size-38" />
        ) : (
          <Loader className="size-5 animate-spin text-muted-foreground" />
        )}
      </div>
      <div className="grid min-w-52 flex-1 gap-1 text-sm">
        <div className="font-semibold">Your ticket</div>
        <div>
          {ticket.courtName} ({ticket.sport})
        </div>
        <div>
          {ticket.date}, {timeText(ticket)}
        </div>
        <div className="text-muted-foreground">
          Show this QR code at the court. It can be used once, just before or during your session.
        </div>
        <div className="pt-2">
          <DownloadTicketButton ticket={ticket} />
        </div>
      </div>
    </div>
  );
}
