from reportlab.lib.pagesizes import A4
from reportlab.lib import colors
from reportlab.lib.styles import getSampleStyleSheet
from reportlab.platypus import SimpleDocTemplate, Table, TableStyle, Paragraph, Spacer
from reportlab.lib.units import inch
from datetime import datetime
import os

def generate_invoice_pdf(invoice_data: dict) -> str:
    os.makedirs("invoices", exist_ok=True)
    
    booking_id = invoice_data.get("booking_id", "unknown")
    filename = f"invoices/invoice_{booking_id}.pdf"
    
    doc = SimpleDocTemplate(filename, pagesize=A4)
    elements = []
    styles = getSampleStyleSheet()

    elements.append(Paragraph("🚚 Porter Logistics", styles["Title"]))
    elements.append(Paragraph("Tax Invoice", styles["Heading2"]))
    elements.append(Spacer(1, 0.2 * inch))

    info_data = [
        ["Invoice Date", datetime.utcnow().strftime("%d-%m-%Y %H:%M UTC")],
        ["Booking ID", invoice_data.get("booking_id", "N/A")],
        ["Payment ID", invoice_data.get("payment_id", "N/A")],
        ["User ID", invoice_data.get("user_id", "N/A")],
        ["Driver ID", invoice_data.get("driver_id", "N/A")],
    ]

    info_table = Table(info_data, colWidths=[2.5 * inch, 4 * inch])
    info_table.setStyle(TableStyle([
        ("BACKGROUND", (0, 0), (0, -1), colors.lightgrey),
        ("FONTNAME", (0, 0), (-1, -1), "Helvetica"),
        ("FONTSIZE", (0, 0), (-1, -1), 11),
        ("ROWBACKGROUNDS", (0, 0), (-1, -1), [colors.whitesmoke, colors.white]),
        ("GRID", (0, 0), (-1, -1), 0.5, colors.grey),
        ("PADDING", (0, 0), (-1, -1), 8),
    ]))
    elements.append(info_table)
    elements.append(Spacer(1, 0.3 * inch))

    elements.append(Paragraph("Payment Breakdown", styles["Heading3"]))
    elements.append(Spacer(1, 0.1 * inch))

    total = invoice_data.get("amount", 0)
    platform_fee = round(total * 0.15, 2)
    driver_earning = round(total - platform_fee, 2)

    breakdown_data = [
        ["Description", "Amount (₹)"],
        ["Delivery Charge", f"₹ {total}"],
        ["Platform Fee (15%)", f"₹ {platform_fee}"],
        ["Driver Earning", f"₹ {driver_earning}"],
        ["Total Paid", f"₹ {total}"],
    ]

    breakdown_table = Table(breakdown_data, colWidths=[4 * inch, 2.5 * inch])
    breakdown_table.setStyle(TableStyle([
        ("BACKGROUND", (0, 0), (-1, 0), colors.HexColor("#2C3E50")),
        ("TEXTCOLOR", (0, 0), (-1, 0), colors.white),
        ("FONTNAME", (0, 0), (-1, 0), "Helvetica-Bold"),
        ("FONTNAME", (0, 1), (-1, -1), "Helvetica"),
        ("FONTSIZE", (0, 0), (-1, -1), 11),
        ("ROWBACKGROUNDS", (0, 1), (-1, -1), [colors.whitesmoke, colors.white]),
        ("GRID", (0, 0), (-1, -1), 0.5, colors.grey),
        ("PADDING", (0, 0), (-1, -1), 8),
        ("BACKGROUND", (0, -1), (-1, -1), colors.HexColor("#27AE60")),
        ("TEXTCOLOR", (0, -1), (-1, -1), colors.white),
        ("FONTNAME", (0, -1), (-1, -1), "Helvetica-Bold"),
    ]))
    elements.append(breakdown_table)
    elements.append(Spacer(1, 0.3 * inch))

    elements.append(Paragraph("Thank you for using Porter Logistics! 🚚", styles["Normal"]))
    elements.append(Paragraph("This is a system generated invoice.", styles["Normal"]))

    doc.build(elements)
    return filename