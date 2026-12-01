"""Erzeugt aus docs/KONZEPT.md ein PDF (docs/Konzept_Tracking-App.pdf).

Benötigt: pip install reportlab
Aufruf:   python tools/md_to_pdf.py
Unterstützt nur das, was KONZEPT.md nutzt: Überschriften, Absätze,
Listen, Tabellen, **fett** und `code`.
"""
import os
import re
import sys

from reportlab.lib import colors
from reportlab.lib.enums import TA_LEFT
from reportlab.lib.pagesizes import A4
from reportlab.lib.styles import ParagraphStyle
from reportlab.lib.units import mm
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont
from reportlab.platypus import (ListFlowable, ListItem, Paragraph,
                                SimpleDocTemplate, Spacer, Table, TableStyle)

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "docs", "KONZEPT.md")
DST = os.path.join(ROOT, "docs", "Konzept_Tracking-App.pdf")

ACCENT = colors.HexColor("#2f5d8a")
LIGHT = colors.HexColor("#eef3f8")
GRID = colors.HexColor("#c9d4e0")


def register_fonts():
    """Segoe UI / Consolas unter Windows, sonst eingebaute Schriften."""
    fdir = os.path.join(os.environ.get("WINDIR", "C:/Windows"), "Fonts")
    try:
        pdfmetrics.registerFont(TTFont("Body", os.path.join(fdir, "segoeui.ttf")))
        pdfmetrics.registerFont(TTFont("Body-Bold", os.path.join(fdir, "segoeuib.ttf")))
        pdfmetrics.registerFont(TTFont("Mono", os.path.join(fdir, "consola.ttf")))
        pdfmetrics.registerFontFamily("Body", normal="Body", bold="Body-Bold")
        return "Body", "Body-Bold", "Mono"
    except Exception:
        return "Helvetica", "Helvetica-Bold", "Courier"


BODY, BOLD, MONO = register_fonts()

S = {
    "title": ParagraphStyle("title", fontName=BOLD, fontSize=22, leading=27,
                            textColor=ACCENT, spaceAfter=4),
    "h2": ParagraphStyle("h2", fontName=BOLD, fontSize=14, leading=18,
                         textColor=ACCENT, spaceBefore=12, spaceAfter=5),
    "h3": ParagraphStyle("h3", fontName=BOLD, fontSize=11.5, leading=15,
                         spaceBefore=8, spaceAfter=3),
    "body": ParagraphStyle("body", fontName=BODY, fontSize=10, leading=14,
                           alignment=TA_LEFT, spaceAfter=5),
    "cell": ParagraphStyle("cell", fontName=BODY, fontSize=8.8, leading=11.5),
    "head": ParagraphStyle("head", fontName=BOLD, fontSize=8.8, leading=11.5,
                           textColor=colors.white),
}


def inline(text):
    text = text.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")
    text = re.sub(r"\*\*(.+?)\*\*", rf'<font name="{BOLD}">\1</font>', text)
    text = re.sub(r"`(.+?)`", rf'<font name="{MONO}" size="8.5">\1</font>', text)
    return text


def make_table(rows, width):
    data = [[Paragraph(inline(c), S["head"] if i == 0 else S["cell"]) for c in r]
            for i, r in enumerate(rows)]
    ncol = len(rows[0])
    # Erste Spalte schmal, wenn sie nur Kürzel enthält (z. B. "M0", "1")
    if all(len(r[0]) <= 3 for r in rows):
        first = 12 * mm
        # Restliche Spalten nach durchschnittlicher Textlänge verteilen
        lens = [max(16, sum(len(r[c]) for r in rows) / len(rows)) for c in range(1, ncol)]
        col_w = [first] + [(width - first) * l / sum(lens) for l in lens]
    else:
        col_w = [width / ncol] * ncol
    t = Table(data, colWidths=col_w, repeatRows=1)
    style = [
        ("BACKGROUND", (0, 0), (-1, 0), ACCENT),
        ("GRID", (0, 0), (-1, -1), 0.4, GRID),
        ("VALIGN", (0, 0), (-1, -1), "TOP"),
        ("TOPPADDING", (0, 0), (-1, -1), 3),
        ("BOTTOMPADDING", (0, 0), (-1, -1), 3),
    ]
    for r in range(2, len(data), 2):
        style.append(("BACKGROUND", (0, r), (-1, r), LIGHT))
    t.setStyle(TableStyle(style))
    return t


def parse(md, width):
    story, para, items, ordered, table = [], [], [], False, []

    def flush():
        nonlocal para, items, table
        if para:
            story.append(Paragraph(inline(" ".join(para)), S["body"]))
            para = []
        if items:
            story.append(ListFlowable(
                [ListItem(Paragraph(inline(i), S["body"]), leftIndent=14) for i in items],
                **({"bulletType": "1", "bulletFormat": "%s."} if ordered else {"bulletType": "bullet", "start": "•"}),
                bulletFontName=BODY, bulletFontSize=9, leftIndent=14))
            items = []
        if table:
            story.append(make_table(table, width))
            story.append(Spacer(1, 6))
            table = []

    for line in md.splitlines():
        s = line.strip()
        if s.startswith("|"):
            if para or items:
                flush()
            cells = [c.strip() for c in s.strip("|").split("|")]
            if not all(re.fullmatch(r":?-+:?", c) for c in cells):
                table.append(cells)
            continue
        if table:
            flush()
        if not s:
            flush()
        elif s.startswith("# "):
            flush()
            story.append(Paragraph(inline(s[2:]), S["title"]))
        elif s.startswith("## "):
            flush()
            story.append(Paragraph(inline(s[3:]), S["h2"]))
        elif s.startswith("### "):
            flush()
            story.append(Paragraph(inline(s[4:]), S["h3"]))
        elif s.startswith("- "):
            if para or (items and ordered):
                flush()
            ordered = False
            items.append(s[2:])
        elif re.match(r"\d+\. ", s):
            if para or (items and not ordered):
                flush()
            ordered = True
            items.append(re.sub(r"^\d+\. ", "", s))
        else:
            if items:
                flush()
            para.append(s)
    flush()
    return story


def footer(canvas, doc):
    canvas.saveState()
    canvas.setFont(BODY, 8)
    canvas.setFillColor(colors.grey)
    canvas.drawString(20 * mm, 12 * mm, "Tracking-App – Konzept")
    canvas.drawRightString(A4[0] - 20 * mm, 12 * mm, f"Seite {doc.page}")
    canvas.restoreState()


def main():
    with open(SRC, encoding="utf-8") as f:
        md = f.read()
    doc = SimpleDocTemplate(DST, pagesize=A4, leftMargin=20 * mm, rightMargin=20 * mm,
                            topMargin=18 * mm, bottomMargin=20 * mm,
                            title="Tracking-App – Konzept", author="Max Schieck")
    doc.build(parse(md, doc.width), onFirstPage=footer, onLaterPages=footer)
    print("PDF geschrieben:", DST)


if __name__ == "__main__":
    sys.exit(main())
