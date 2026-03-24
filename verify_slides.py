import sys, io
sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding='utf-8')
from pptx import Presentation

prs = Presentation(r'C:\Users\cross\OneDrive\Desktop\product-common\산출물 발표자료.pptx')
print(f"Total slides: {len(prs.slides)}\n")

for i in range(3):  # Only check first 3 slides
    slide = prs.slides[i]
    print(f"{'='*60}")
    print(f"SLIDE {i+1}: {slide.slide_layout.name}")
    print(f"{'='*60}")
    shapes = list(slide.shapes)
    print(f"  Total shapes: {len(shapes)}")
    for shape in shapes:
        if shape.has_text_frame:
            text = shape.text_frame.text.strip()
            if text:
                # Truncate long text
                display = text.replace('\n', ' | ')[:80]
                print(f"  [{shape.name}] {display}")
    print()
