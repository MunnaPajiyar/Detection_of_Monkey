"""Generates PDF / CSV / Excel detection reports."""
import io
import csv
from openpyxl import Workbook
from openpyxl.styles import Font
from reportlab.lib import colors
from reportlab.lib.pagesizes import A4
from reportlab.lib.units import cm
from reportlab.platypus import SimpleDocTemplate, Table, TableStyle, Paragraph, Spacer
from reportlab.lib.styles import getSampleStyleSheet

REPORT_COLUMNS = ["Detection ID", "Farmer", "Farm", "Device", "Date", "Time", "Confidence", "Alarm Status"]


def _rows_for(detections):
    rows = []
    for d in detections:
        rows.append([
            d.public_id,
            d.farmer.user.full_name if d.farmer and d.farmer.user else "-",
            d.farmer.farm_name if d.farmer else "-",
            d.device.name if d.device else "-",
            d.detection_date.isoformat(),
            d.detection_time.strftime("%H:%M:%S"),
            f"{round(d.confidence * 100, 1)}%",
            d.alarm_status,
        ])
    return rows


def generate_csv(detections) -> io.BytesIO:
    buf = io.StringIO()
    writer = csv.writer(buf)
    writer.writerow(REPORT_COLUMNS)
    writer.writerows(_rows_for(detections))
    out = io.BytesIO(buf.getvalue().encode("utf-8"))
    out.seek(0)
    return out


def generate_excel(detections) -> io.BytesIO:
    wb = Workbook()
    ws = wb.active
    ws.title = "Detections"
    ws.append(REPORT_COLUMNS)
    for cell in ws[1]:
        cell.font = Font(bold=True)
    for row in _rows_for(detections):
        ws.append(row)
    for col in ws.columns:
        width = max(len(str(c.value)) for c in col if c.value is not None) + 2
        ws.column_dimensions[col[0].column_letter].width = min(width, 40)
    out = io.BytesIO()
    wb.save(out)
    out.seek(0)
    return out


def generate_pdf(detections, title="Monkey Detection Report") -> io.BytesIO:
    out = io.BytesIO()
    doc = SimpleDocTemplate(out, pagesize=A4, topMargin=1.5 * cm, bottomMargin=1.5 * cm)
    styles = getSampleStyleSheet()
    elements = [Paragraph(title, styles["Title"]), Spacer(1, 12)]

    data = [REPORT_COLUMNS] + _rows_for(detections)
    table = Table(data, repeatRows=1)
    table.setStyle(TableStyle([
        ("BACKGROUND", (0, 0), (-1, 0), colors.HexColor("#2E7D32")),
        ("TEXTCOLOR", (0, 0), (-1, 0), colors.white),
        ("FONTNAME", (0, 0), (-1, 0), "Helvetica-Bold"),
        ("FONTSIZE", (0, 0), (-1, -1), 8),
        ("GRID", (0, 0), (-1, -1), 0.5, colors.grey),
        ("ROWBACKGROUNDS", (0, 1), (-1, -1), [colors.white, colors.HexColor("#F1F8E9")]),
        ("ALIGN", (0, 0), (-1, -1), "CENTER"),
    ]))
    elements.append(table)
    doc.build(elements)
    out.seek(0)
    return out
