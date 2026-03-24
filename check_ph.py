import sys, io
sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding='utf-8')
from pptx import Presentation

# Use the backup to check original placeholder structure
prs = Presentation(r'C:\Users\cross\OneDrive\Desktop\product-common\산출물 발표자료 - 복사본.pptx')
print("=== Original Slide 1 placeholders ===")
for s in prs.slides[0].shapes:
    if s.is_placeholder:
        print(f'  name="{s.name}", idx={s.placeholder_format.idx}, text="{s.text[:40]}"')

# Check the layout too
print("\n=== Layout 5 placeholders ===")
layout = prs.slide_layouts[5]
for s in layout.placeholders:
    print(f'  name="{s.name}", idx={s.placeholder_format.idx}')
