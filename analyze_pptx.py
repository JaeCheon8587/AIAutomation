import sys
import io
sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding='utf-8')

from pptx import Presentation
from pptx.util import Inches, Pt, Emu

prs = Presentation(r'C:\Users\cross\OneDrive\Desktop\product-common\산출물 발표자료.pptx')

print(f'Slide width: {prs.slide_width}, height: {prs.slide_height}')
print(f'Slide width in inches: {prs.slide_width / 914400}, height: {prs.slide_height / 914400}')
print(f'Total slides: {len(prs.slides)}')
print(f'Slide layouts available: {len(prs.slide_layouts)}')
for i, layout in enumerate(prs.slide_layouts):
    print(f'  Layout {i}: {layout.name}')
print()

for i, slide in enumerate(prs.slides):
    print(f'=== Slide {i+1} ===')
    print(f'  Layout: {slide.slide_layout.name}')
    for shape in slide.shapes:
        print(f'  Shape: type={shape.shape_type}, name="{shape.name}", pos=({shape.left},{shape.top}), size=({shape.width},{shape.height})')
        if shape.has_text_frame:
            for para in shape.text_frame.paragraphs:
                text = para.text.strip()
                if text:
                    font_info = ''
                    if para.runs:
                        r = para.runs[0]
                        try:
                            color = r.font.color.rgb if r.font.color and r.font.color.rgb else "inherit"
                        except:
                            color = "theme"
                        font_info = f' [font={r.font.name}, size={r.font.size}, bold={r.font.bold}, color={color}]'
                    print(f'    Text: "{text[:100]}"{font_info}')
        if shape.has_table:
            table = shape.table
            print(f'    Table: {len(table.rows)} rows x {len(table.columns)} cols')
            for ri, row in enumerate(table.rows):
                cells = [cell.text.strip()[:30] for cell in row.cells]
                print(f'      Row {ri}: {cells}')
    print()
