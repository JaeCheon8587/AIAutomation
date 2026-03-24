import sys, io
sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding='utf-8')
from pptx import Presentation

prs = Presentation(r'C:\Users\cross\OneDrive\Desktop\product-common\산출물 발표자료.pptx')
slide = prs.slides[2]  # Slide 3
print(f"Layout: {slide.slide_layout.name}")
print(f"Total shapes: {len(list(slide.shapes))}")
for shape in slide.shapes:
    text = ""
    if shape.has_text_frame:
        text = shape.text_frame.text.strip()[:60]
    print(f"  {shape.name} | placeholder={shape.is_placeholder} | text='{text}'")
