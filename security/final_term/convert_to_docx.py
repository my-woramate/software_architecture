import re
import docx
from docx.shared import Inches, Pt, RGBColor
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.enum.table import WD_TABLE_ALIGNMENT, WD_ALIGN_VERTICAL
from docx.oxml import OxmlElement, parse_xml
from docx.oxml.ns import nsdecls, qn

def set_cell_background(cell, hex_color):
    shading_elm = parse_xml(f'<w:shd {nsdecls("w")} w:fill="{hex_color}"/>')
    cell._tc.get_or_add_tcPr().append(shading_elm)

def set_cell_margins(cell, top=100, bottom=100, left=150, right=150):
    tcPr = cell._tc.get_or_add_tcPr()
    tcMar = OxmlElement('w:tcMar')
    for m, val in [('w:top', top), ('w:bottom', bottom), ('w:left', left), ('w:right', right)]:
        node = OxmlElement(m)
        node.set(qn('w:w'), str(val))
        node.set(qn('w:type'), 'dxa')
        tcMar.append(node)
    tcPr.append(tcMar)

def add_inline_runs(paragraph, text, base_font_name=None, base_size=Pt(11), base_color=None, is_quote=False):
    # Regex to tokenize bold, inline code, italics
    # tokens: `code`, **bold**, *italic*
    pattern = re.compile(r'(`[^`]+`|\*\*[^*]+\*\*|\*[^*]+\*)')
    tokens = pattern.split(text)
    for token in tokens:
        if not token:
            continue
        run = paragraph.add_run()
        if base_font_name:
            run.font.name = base_font_name
        if base_size:
            run.font.size = base_size
        if base_color:
            run.font.color.rgb = base_color
        if is_quote:
            run.font.italic = True

        if token.startswith('`') and token.endswith('`'):
            run.text = token[1:-1]
            run.font.name = 'Consolas'
            run.font.size = Pt(10)
            run.font.color.rgb = RGBColor(199, 37, 78) # berry / red code
        elif token.startswith('**') and token.endswith('**'):
            run.text = token[2:-2]
            run.bold = True
        elif token.startswith('*') and token.endswith('*'):
            run.text = token[1:-1]
            run.italic = True
        else:
            run.text = token

def convert_md_to_docx(md_path, docx_path):
    with open(md_path, 'r', encoding='utf-8') as f:
        lines = f.readlines()

    doc = docx.Document()
    
    # Page setup - 1 inch margins
    sections = doc.sections
    for section in sections:
        section.top_margin = Inches(1)
        section.bottom_margin = Inches(1)
        section.left_margin = Inches(1)
        section.right_margin = Inches(1)

    # Style defaults
    style = doc.styles['Normal']
    style.font.name = 'Calibri'
    style.font.size = Pt(11)
    style.font.color.rgb = RGBColor(51, 51, 51)
    style.paragraph_format.space_after = Pt(4)
    style.paragraph_format.line_spacing = 1.15

    i = 0
    n = len(lines)

    while i < n:
        raw_line = lines[i]
        line = raw_line.rstrip('\r\n')

        # Skip empty lines
        if not line.strip():
            i += 1
            continue

        # Code block
        if line.strip().startswith('```'):
            lang = line.strip()[3:].strip()
            i += 1
            code_lines = []
            while i < n and not lines[i].strip().startswith('```'):
                code_lines.append(lines[i].rstrip('\r\n'))
                i += 1
            if i < n:
                i += 1 # skip closing ```

            code_text = "\n".join(code_lines)
            
            # Put code inside a single cell table with shaded background
            tbl = doc.add_table(rows=1, cols=1)
            tbl.alignment = WD_TABLE_ALIGNMENT.CENTER
            tbl.autofit = False
            cell = tbl.cell(0, 0)
            cell.width = Inches(6.5)
            set_cell_background(cell, "F4F5F7")
            set_cell_margins(cell, top=140, bottom=140, left=200, right=200)

            # Add borders to cell
            tcPr = cell._tc.get_or_add_tcPr()
            tcBorders = parse_xml(
                f'<w:tcBorders {nsdecls("w")}>'
                f'<w:top w:val="single" w:sz="4" w:space="0" w:color="D1D5DB"/>'
                f'<w:left w:val="single" w:sz="18" w:space="0" w:color="3B82F6"/>'
                f'<w:bottom w:val="single" w:sz="4" w:space="0" w:color="D1D5DB"/>'
                f'<w:right w:val="single" w:sz="4" w:space="0" w:color="D1D5DB"/>'
                f'</w:tcBorders>'
            )
            tcPr.append(tcBorders)

            cp = cell.paragraphs[0]
            cp.paragraph_format.space_before = Pt(2)
            cp.paragraph_format.space_after = Pt(2)
            cp.paragraph_format.line_spacing = 1.05

            for c_idx, cl in enumerate(code_lines):
                if c_idx > 0:
                    cp = cell.add_paragraph()
                    cp.paragraph_format.space_before = Pt(0)
                    cp.paragraph_format.space_after = Pt(0)
                    cp.paragraph_format.line_spacing = 1.05
                run = cp.add_run(cl if cl else " ")
                run.font.name = 'Consolas'
                run.font.size = Pt(9.5)
                run.font.color.rgb = RGBColor(30, 41, 59)

            # spacing after table
            sp = doc.add_paragraph()
            sp.paragraph_format.space_after = Pt(4)
            sp.paragraph_format.space_before = Pt(0)
            continue

        # Markdown Table
        if line.strip().startswith('|') and line.strip().endswith('|'):
            table_lines = []
            while i < n and lines[i].strip().startswith('|') and lines[i].strip().endswith('|'):
                table_lines.append(lines[i].strip())
                i += 1

            # Parse markdown table
            headers = [c.strip() for c in table_lines[0].strip('|').split('|')]
            num_cols = len(headers)
            
            # Check for separator row (e.g. |:---|:---:|)
            rows_data = []
            start_row = 1
            if len(table_lines) > 1 and re.match(r'^\|?[\s\-:]+(\|[\s\-:]+)+\|?$', table_lines[1]):
                start_row = 2

            for r in table_lines[start_row:]:
                cols = [c.strip() for c in r.strip('|').split('|')]
                # normalize col count
                if len(cols) < num_cols:
                    cols += [''] * (num_cols - len(cols))
                elif len(cols) > num_cols:
                    cols = cols[:num_cols]
                rows_data.append(cols)

            tbl = doc.add_table(rows=1 + len(rows_data), cols=num_cols)
            tbl.alignment = WD_TABLE_ALIGNMENT.CENTER
            tbl.autofit = True

            # Format Header
            for c_idx, h_text in enumerate(headers):
                c = tbl.cell(0, c_idx)
                set_cell_background(c, "1E3A8A") # Navy Blue
                set_cell_margins(c, top=120, bottom=120, left=150, right=150)
                p = c.paragraphs[0]
                p.alignment = WD_ALIGN_PARAGRAPH.CENTER
                p.paragraph_format.space_after = Pt(0)
                p.paragraph_format.space_before = Pt(0)
                run = p.add_run(re.sub(r'[*`]', '', h_text))
                run.bold = True
                run.font.color.rgb = RGBColor(255, 255, 255)
                run.font.size = Pt(10)

            # Format Data rows
            for r_idx, row in enumerate(rows_data):
                bg_color = "F8FAFC" if r_idx % 2 == 1 else "FFFFFF"
                for c_idx, val in enumerate(row):
                    c = tbl.cell(r_idx + 1, c_idx)
                    set_cell_background(c, bg_color)
                    set_cell_margins(c, top=100, bottom=100, left=150, right=150)
                    p = c.paragraphs[0]
                    p.paragraph_format.space_after = Pt(0)
                    p.paragraph_format.space_before = Pt(0)
                    # Align center for short numbers/codes
                    if len(val) <= 4 or c_idx == 0:
                        p.alignment = WD_ALIGN_PARAGRAPH.CENTER
                    add_inline_runs(p, val, base_size=Pt(9.5))

            # Table borders (clean subtle borders)
            tblPr = tbl._tbl.tblPr
            borders = parse_xml(
                f'<w:tblBorders {nsdecls("w")}>'
                f'<w:top w:val="single" w:sz="4" w:space="0" w:color="CBD5E1"/>'
                f'<w:left w:val="none"/>'
                f'<w:bottom w:val="single" w:sz="8" w:space="0" w:color="94A3B8"/>'
                f'<w:right w:val="none"/>'
                f'<w:insideH w:val="single" w:sz="4" w:space="0" w:color="E2E8F0"/>'
                f'<w:insideV w:val="none"/>'
                f'</w:tblBorders>'
            )
            tblPr.append(borders)

            sp = doc.add_paragraph()
            sp.paragraph_format.space_after = Pt(6)
            continue

        # Horizontal Rule
        if re.match(r'^\s*[-*_]{3,}\s*$', line):
            # Add thin gray line / border paragraph
            p = doc.add_paragraph()
            p.paragraph_format.space_before = Pt(8)
            p.paragraph_format.space_after = Pt(8)
            pBdr = parse_xml(
                f'<w:pBdr {nsdecls("w")}><w:bottom w:val="single" w:sz="6" w:space="1" w:color="D1D5DB"/></w:pBdr>'
            )
            p._p.get_or_add_pPr().append(pBdr)
            i += 1
            continue

        # Headings
        if line.startswith('# '):
            h_text = line[2:].strip()
            p = doc.add_paragraph()
            p.paragraph_format.space_before = Pt(16)
            p.paragraph_format.space_after = Pt(6)
            p.paragraph_format.keep_with_next = True
            run = p.add_run(h_text)
            run.font.name = 'Calibri'
            run.font.size = Pt(20)
            run.bold = True
            run.font.color.rgb = RGBColor(30, 58, 138) # Deep Blue
            i += 1
            continue

        if line.startswith('## '):
            h_text = line[3:].strip()
            p = doc.add_paragraph()
            p.paragraph_format.space_before = Pt(14)
            p.paragraph_format.space_after = Pt(4)
            p.paragraph_format.keep_with_next = True
            run = p.add_run(h_text)
            run.font.name = 'Calibri'
            run.font.size = Pt(15)
            run.bold = True
            run.font.color.rgb = RGBColor(15, 23, 42) # Slate 900
            i += 1
            continue

        if line.startswith('### '):
            h_text = line[4:].strip()
            p = doc.add_paragraph()
            p.paragraph_format.space_before = Pt(10)
            p.paragraph_format.space_after = Pt(3)
            p.paragraph_format.keep_with_next = True
            run = p.add_run(h_text)
            run.font.name = 'Calibri'
            run.font.size = Pt(12.5)
            run.bold = True
            run.font.color.rgb = RGBColor(37, 99, 235) # Blue 600
            i += 1
            continue

        if line.startswith('#### '):
            h_text = line[5:].strip()
            p = doc.add_paragraph()
            p.paragraph_format.space_before = Pt(8)
            p.paragraph_format.space_after = Pt(2)
            p.paragraph_format.keep_with_next = True
            run = p.add_run(h_text)
            run.font.name = 'Calibri'
            run.font.size = Pt(11)
            run.bold = True
            run.font.color.rgb = RGBColor(71, 85, 105) # Slate 600
            i += 1
            continue

        # Blockquote
        if line.startswith('> '):
            quote_text = line[2:].strip()
            p = doc.add_paragraph()
            p.paragraph_format.left_indent = Inches(0.4)
            p.paragraph_format.space_before = Pt(2)
            p.paragraph_format.space_after = Pt(4)
            add_inline_runs(p, quote_text, is_quote=True, base_color=RGBColor(75, 85, 99))
            i += 1
            continue

        # Bullet List
        if line.lstrip().startswith(('-', '*', '+')):
            indent_level = len(line) - len(line.lstrip())
            item_text = line.lstrip()[1:].strip()
            p = doc.add_paragraph(style='List Bullet')
            p.paragraph_format.left_indent = Inches(0.25 * (1 + indent_level // 2))
            p.paragraph_format.space_before = Pt(1)
            p.paragraph_format.space_after = Pt(2)
            add_inline_runs(p, item_text)
            i += 1
            continue

        # Numbered List
        m_num = re.match(r'^\s*(\d+)\.\s+(.*)$', line)
        if m_num:
            item_text = m_num.group(2)
            p = doc.add_paragraph(style='List Number')
            p.paragraph_format.space_before = Pt(1)
            p.paragraph_format.space_after = Pt(2)
            add_inline_runs(p, item_text)
            i += 1
            continue

        # Math block $$...$$
        if line.startswith('$$') and line.endswith('$$'):
            math_text = line.strip('$').strip()
            p = doc.add_paragraph()
            p.alignment = WD_ALIGN_PARAGRAPH.CENTER
            p.paragraph_format.space_before = Pt(6)
            p.paragraph_format.space_after = Pt(6)
            run = p.add_run(math_text)
            run.font.name = 'Cambria Math'
            run.font.size = Pt(11.5)
            run.italic = True
            run.bold = True
            run.font.color.rgb = RGBColor(30, 58, 138)
            i += 1
            continue

        # Normal Paragraph
        p = doc.add_paragraph()
        p.paragraph_format.space_before = Pt(2)
        p.paragraph_format.space_after = Pt(4)
        add_inline_runs(p, line)
        i += 1

    doc.save(docx_path)
    print(f"Successfully generated {docx_path}")

if __name__ == '__main__':
    convert_md_to_docx(
        '/workspaces/software_architecture/security/final_term/part_a_report.md',
        '/workspaces/software_architecture/security/final_term/part_a_report.docx'
    )
