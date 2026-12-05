export interface WebPdfReportRow {
  code: string;
  partyOrDoor: string;
  description: string;
  date: string;
  amountText: string;
}

export interface WebPdfSummaryItem {
  label: string;
  value: string;
}

export const MAX_REPORT_DESC_LENGTH = 45;

export function limitReportDescription(
  rawText: string,
  maxLength: number = MAX_REPORT_DESC_LENGTH
): string {
  const singleLine = (rawText || '').replace(/\s+/g, ' ').trim();
  if (!singleLine) return 'Service request';
  if (singleLine.length <= maxLength) return singleLine;
  return `${singleLine.slice(0, maxLength)}...`;
}

function pdfSafeText(input: string, maxLen: number = 45): string {
  const normalized = (input || '')
    .replace(/₹/g, 'Rs.')
    .replace(/·/g, '-')
    .replace(/\s+/g, ' ')
    .trim();

  let clean = '';
  for (let i = 0; i < normalized.length; i++) {
    const code = normalized.charCodeAt(i);
    if (code >= 32 && code <= 126) {
      clean += normalized[i];
    }
  }
  clean = clean.trim() || 'Native voice/script request';
  if (clean.length > maxLen) {
    clean = `${clean.slice(0, maxLen)}...`;
  }
  return clean.replace(/\\/g, '\\\\').replace(/\(/g, '\\(').replace(/\)/g, '\\)');
}

export function downloadMonthlyReportPdf(params: {
  fileNamePrefix: string;
  reportTitle: string;
  subtitle: string;
  filterSummary: string;
  summaryItems: WebPdfSummaryItem[];
  rows: WebPdfReportRow[];
}): void {
  const nowStr = new Date().toLocaleString();
  const lines: string[] = [];

  // Header Banner
  lines.push('0.06 0.09 0.16 rg');
  lines.push('36 742 540 58 re f');

  lines.push('BT');
  lines.push('/F2 15 Tf');
  lines.push('1 1 1 rg');
  lines.push('48 776 Td');
  lines.push(`(${pdfSafeText(params.reportTitle, 60)}) Tj`);
  lines.push('ET');

  lines.push('BT');
  lines.push('/F1 10 Tf');
  lines.push('0.85 0.90 0.96 rg');
  lines.push('48 756 Td');
  lines.push(
    `(${pdfSafeText(
      `${params.subtitle} | ${params.filterSummary} | Generated: ${nowStr}`,
      85
    )}) Tj`
  );
  lines.push('ET');

  // Summary Box
  lines.push('0.96 0.98 0.99 rg');
  lines.push('36 680 540 50 re f');
  lines.push('0.82 0.86 0.90 RG');
  lines.push('1 w');
  lines.push('36 680 540 50 re S');

  const summaryLine = params.summaryItems
    .map((s) => `${s.label}: ${s.value}`)
    .join('   |   ');

  lines.push('BT');
  lines.push('/F2 11 Tf');
  lines.push('0.06 0.09 0.16 rg');
  lines.push('48 708 Td');
  lines.push('(MONTHLY SUMMARY TOTALS) Tj');
  lines.push('ET');

  lines.push('BT');
  lines.push('/F2 10.5 Tf');
  lines.push('0.09 0.40 0.20 rg');
  lines.push('48 691 Td');
  lines.push(`(${pdfSafeText(summaryLine, 90)}) Tj`);
  lines.push('ET');

  // Table Header
  lines.push('0.15 0.20 0.30 rg');
  lines.push('36 646 540 22 re f');

  lines.push('BT');
  lines.push('/F2 9.5 Tf');
  lines.push('1 1 1 rg');
  lines.push('42 653 Td');
  lines.push('(ID / CODE) Tj');
  lines.push('75 0 Td');
  lines.push('(PARTY / DOOR) Tj');
  lines.push('115 0 Td');
  lines.push('(WORK DESCRIPTION [MAX 45 CHARS]) Tj');
  lines.push('195 0 Td');
  lines.push('(DATE) Tj');
  lines.push('65 0 Td');
  lines.push('(AMOUNT) Tj');
  lines.push('ET');

  let y = 628;
  const maxRows = Math.min(params.rows.length, 26);

  if (maxRows === 0) {
    lines.push('BT');
    lines.push('/F1 10 Tf');
    lines.push('0.35 0.40 0.48 rg');
    lines.push('48 620 Td');
    lines.push('(No completed records found for the selected filter.) Tj');
    lines.push('ET');
  } else {
    for (let i = 0; i < maxRows; i++) {
      const r = params.rows[i];
      if (i % 2 === 0) {
        lines.push('0.98 0.99 1.0 rg');
        lines.push(`36 ${y - 5} 540 18 re f`);
      }

      const safeCode = pdfSafeText(r.code, 12);
      const safeParty = pdfSafeText(r.partyOrDoor, 20);
      const safeDesc = pdfSafeText(limitReportDescription(r.description, 42), 42);
      const safeDate = pdfSafeText(r.date, 12);
      const safeAmt = pdfSafeText(r.amountText, 12);

      lines.push('BT');
      lines.push('/F1 8.8 Tf');
      lines.push('0.10 0.14 0.20 rg');
      lines.push(`42 ${y} Td`);
      lines.push(`(${safeCode}) Tj`);
      lines.push('75 0 Td');
      lines.push(`(${safeParty}) Tj`);
      lines.push('115 0 Td');
      lines.push(`(${safeDesc}) Tj`);
      lines.push('195 0 Td');
      lines.push(`(${safeDate}) Tj`);
      lines.push('65 0 Td');
      lines.push(`(${safeAmt}) Tj`);
      lines.push('ET');

      y -= 20;
    }
  }

  lines.push('BT');
  lines.push('/F1 8.5 Tf');
  lines.push('0.45 0.50 0.58 rg');
  lines.push('36 32 Td');
  lines.push(
    '(BAIYA AI Apartment Helper Platform - Official Firestore Financial Settlement & Billing Statement) Tj'
  );
  lines.push('ET');

  const contentStr = lines.join('\n') + '\n';
  const objects = [
    '1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n',
    '2 0 obj\n<< /Type /Pages /Kids [3 0 R] /Count 1 >>\nendobj\n',
    '3 0 obj\n<< /Type /Page /Parent 2 0 R /MediaBox [0 0 612 842] /Resources << /Font << /F1 4 0 R /F2 5 0 R >> >> /Contents 6 0 R >>\nendobj\n',
    '4 0 obj\n<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>\nendobj\n',
    '5 0 obj\n<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica-Bold >>\nendobj\n',
    `6 0 obj\n<< /Length ${contentStr.length} >>\nstream\n${contentStr}\nendstream\nendobj\n`,
  ];

  let pdfStr = '%PDF-1.4\n';
  const offsets: number[] = [];

  for (const obj of objects) {
    offsets.push(pdfStr.length);
    pdfStr += obj;
  }

  const xrefOffset = pdfStr.length;
  pdfStr += 'xref\n';
  pdfStr += `0 ${objects.length + 1}\n`;
  pdfStr += '0000000000 65535 f \n';
  for (const offset of offsets) {
    pdfStr += `${String(offset).padStart(10, '0')} 00000 n \n`;
  }
  pdfStr += 'trailer\n';
  pdfStr += `<< /Size ${objects.length + 1} /Root 1 0 R >>\n`;
  pdfStr += 'startxref\n';
  pdfStr += `${xrefOffset}\n`;
  pdfStr += '%%EOF';

  const blob = new Blob([pdfStr], { type: 'application/pdf' });
  const url = URL.createObjectURL(blob);
  const link = document.createElement('a');
  const safeName = params.fileNamePrefix.replace(/[^a-zA-Z0-9_-]/g, '_');
  link.href = url;
  link.download = `${safeName}_${new Date().toISOString().slice(0, 10)}.pdf`;
  document.body.appendChild(link);
  link.click();
  document.body.removeChild(link);
  URL.revokeObjectURL(url);
}
