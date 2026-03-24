"""
기획/설계 섹션 3슬라이드 생성 스크립트
- 슬라이드 1: 기획·설계 개요 (리뉴얼)
- 슬라이드 2: 기획·설계 워크플로우 (리뉴얼)
- 슬라이드 3: 기획·설계 결과 (신규 삽입)
"""
import sys
import io
import copy
sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding='utf-8')

from pptx import Presentation
from pptx.util import Inches, Pt, Emu
from pptx.dml.color import RGBColor
from pptx.enum.text import PP_ALIGN, MSO_ANCHOR
from pptx.enum.shapes import MSO_SHAPE
from lxml import etree

SRC = r'C:\Users\cross\OneDrive\Desktop\product-common\산출물 발표자료 - 복사본.pptx'
DST = r'C:\Users\cross\OneDrive\Desktop\product-common\산출물 발표자료.pptx'

prs = Presentation(SRC)

# ── Design tokens ──
BLUE_DARK  = RGBColor(0x00, 0x3E, 0xA2)
BLUE       = RGBColor(0x00, 0x49, 0xF0)
BLUE_LIGHT = RGBColor(0x00, 0xB0, 0xF0)
ORANGE     = RGBColor(0xF3, 0x79, 0x53)
GRAY_DARK  = RGBColor(0x44, 0x44, 0x44)
GRAY_MED   = RGBColor(0x55, 0x55, 0x55)
GRAY_LIGHT = RGBColor(0x99, 0x99, 0x99)
WHITE      = RGBColor(0xFF, 0xFF, 0xFF)
TEXT_DARK  = RGBColor(0x22, 0x22, 0x22)
GREEN_DARK = RGBColor(0x00, 0x7A, 0x33)
GREEN      = RGBColor(0x16, 0xA3, 0x4A)

FONT_BOLD = "Pretendard ExtraBold"
FONT_REG  = "Pretendard"

SLIDE_W = prs.slide_width   # 12192000
SLIDE_H = prs.slide_height  # 6858000

LAYOUT = prs.slide_layouts[5]  # 3_내부용_빈컨텐츠형


def set_text(shape, text, font_name=FONT_BOLD, size=Pt(12), bold=True, color=GRAY_DARK, align=PP_ALIGN.LEFT):
    """Set text on a shape with formatting."""
    tf = shape.text_frame
    tf.clear()
    tf.word_wrap = True
    p = tf.paragraphs[0]
    p.alignment = align
    run = p.add_run()
    run.text = text
    run.font.name = font_name
    run.font.size = size
    run.font.bold = bold
    run.font.color.rgb = color
    return p


def add_para(text_frame, text, font_name=FONT_BOLD, size=Pt(12), bold=True, color=GRAY_DARK, align=PP_ALIGN.LEFT, space_before=None):
    """Add a paragraph to existing text frame."""
    p = text_frame.add_paragraph()
    p.alignment = align
    if space_before is not None:
        p.space_before = space_before
    run = p.add_run()
    run.text = text
    run.font.name = font_name
    run.font.size = size
    run.font.bold = bold
    run.font.color.rgb = color
    return p


def add_rounded_rect(slide, left, top, width, height, fill_color=None, line_color=None, line_width=None, name="Shape"):
    """Add rounded rectangle shape."""
    shape = slide.shapes.add_shape(
        MSO_SHAPE.ROUNDED_RECTANGLE, left, top, width, height
    )
    shape.name = name
    if fill_color:
        shape.fill.solid()
        shape.fill.fore_color.rgb = fill_color
    else:
        shape.fill.background()
    if line_color:
        shape.line.color.rgb = line_color
        if line_width:
            shape.line.width = line_width
    else:
        shape.line.fill.background()
    return shape


def add_rect(slide, left, top, width, height, fill_color=None, line_color=None, name="Shape"):
    """Add rectangle shape."""
    shape = slide.shapes.add_shape(
        MSO_SHAPE.RECTANGLE, left, top, width, height
    )
    shape.name = name
    if fill_color:
        shape.fill.solid()
        shape.fill.fore_color.rgb = fill_color
    else:
        shape.fill.background()
    if line_color:
        shape.line.color.rgb = line_color
    else:
        shape.line.fill.background()
    return shape


def add_oval(slide, left, top, width, height, fill_color=None, name="Shape"):
    """Add oval/circle shape."""
    shape = slide.shapes.add_shape(
        MSO_SHAPE.OVAL, left, top, width, height
    )
    shape.name = name
    if fill_color:
        shape.fill.solid()
        shape.fill.fore_color.rgb = fill_color
    else:
        shape.fill.background()
    shape.line.fill.background()
    return shape


def set_anchor_middle(shape):
    """Set vertical alignment to middle."""
    shape.text_frame.paragraphs[0].alignment = PP_ALIGN.CENTER
    txBody = shape._element.txBody
    bodyPr = txBody.find('{http://schemas.openxmlformats.org/drawingml/2006/main}bodyPr')
    if bodyPr is not None:
        bodyPr.set('anchor', 'ctr')


# ============================================================
# SLIDE 1: 기획·설계 개요 (리뉴얼)
# "아이디어에서 PRD까지, AI와 함께 구체화"
# 3단계 파이프라인: ① 아이디어 도출 → ② 요구사항 구체화 → ③ PRD 생성
# ============================================================
def build_slide1(slide):
    """Rebuild Slide 1 - Planning Overview."""
    # Remove all existing shapes except placeholders
    sp_tree = slide.shapes._spTree
    shapes_to_remove = []
    for shape in slide.shapes:
        if not shape.is_placeholder:
            shapes_to_remove.append(shape._element)
    for elem in shapes_to_remove:
        sp_tree.remove(elem)

    # Update placeholders
    for shape in slide.shapes:
        if shape.is_placeholder:
            if shape.placeholder_format.idx == 14:
                set_text(shape, "기획 · 설계 개요", size=Pt(32), color=TEXT_DARK, align=PP_ALIGN.LEFT)
            elif shape.placeholder_format.idx == 15:
                set_text(shape, "아이디어에서 PRD까지, AI와 함께 구체화", size=Pt(18), color=GRAY_MED, align=PP_ALIGN.LEFT)

    # Purpose bar
    bar = add_rect(slide, Emu(508000), Emu(990600), Emu(11176000), Emu(381000),
                   fill_color=RGBColor(0xF0, 0xF4, 0xFF), name="PurposeBar")
    set_text(bar, "목적 : 초기 아이디어(1~2줄) → AI 대화 기반 구체화 → 요구사항서 + PRD + 프롬프트 설계서",
             font_name=FONT_BOLD, size=Pt(12), bold=True, color=BLUE_DARK, align=PP_ALIGN.CENTER)
    set_anchor_middle(bar)

    # ── Input/Output Diagram (top section) ──
    # Input box (left)
    inp = add_rounded_rect(slide, Emu(508000), Emu(1498600), Emu(2286000), Emu(508000),
                           fill_color=RGBColor(0xE8, 0xF0, 0xFE), line_color=BLUE, name="InputBox")
    tf = inp.text_frame
    tf.word_wrap = True
    set_text(inp, "💡 Input: 초기 아이디어 (1~2줄)", font_name=FONT_BOLD, size=Pt(11), bold=True,
             color=BLUE_DARK, align=PP_ALIGN.CENTER)
    set_anchor_middle(inp)

    # Arrow input → pipeline
    arr1 = add_rect(slide, Emu(2870200), Emu(1676400), Emu(228600), Emu(152400), name="Arr1")
    set_text(arr1, "▶", size=Pt(12), bold=True, color=BLUE_DARK, align=PP_ALIGN.CENTER)
    set_anchor_middle(arr1)

    # Output box (right)
    outp = add_rounded_rect(slide, Emu(9398000), Emu(1498600), Emu(2286000), Emu(508000),
                            fill_color=RGBColor(0xE8, 0xF0, 0xFE), line_color=BLUE, name="OutputBox")
    set_text(outp, "📄 Output: 요구사항서 · PRD · 프롬프트 설계서", font_name=FONT_BOLD, size=Pt(10), bold=True,
             color=BLUE_DARK, align=PP_ALIGN.CENTER)
    set_anchor_middle(outp)

    # Arrow pipeline → output
    arr2 = add_rect(slide, Emu(9093200), Emu(1676400), Emu(228600), Emu(152400), name="Arr2")
    set_text(arr2, "▶", size=Pt(12), bold=True, color=BLUE_DARK, align=PP_ALIGN.CENTER)
    set_anchor_middle(arr2)

    # ── 3 Cards ──
    card_data = [
        {
            "num": "1", "title": "아이디어 도출",
            "kw": "Discovery & Ideation", "kw_color": BLUE,
            "title_color": BLUE,
            "line_color": BLUE,
            "desc": [
                "1. 현재 Pain Point · 문제 상황 공유",
                "2. AI가 유사 사례 탐색 · 발산",
                "3. 아이디어 맵 생성 · 수렴",
                "4. 핵심 방향 합의",
            ],
        },
        {
            "num": "2", "title": "요구사항 구체화",
            "kw": "Requirement Refinement", "kw_color": BLUE_DARK,
            "title_color": BLUE_DARK,
            "line_color": BLUE_DARK,
            "desc": [
                "1. AI 질문 → 사람 답변 루프",
                "2. 요구사항 추출 · 구조화",
                "3. 우선순위 · 범위 확정",
                "4. 요구사항서 초안 생성",
            ],
        },
        {
            "num": "3", "title": "PRD 생성",
            "kw": "PRD Generation", "kw_color": BLUE_LIGHT,
            "title_color": BLUE_LIGHT,
            "line_color": BLUE_LIGHT,
            "desc": [
                "1. 요구사항 기반 PRD 초안 자동생성",
                "2. 사람 리뷰 · 피드백",
                "3. 프롬프트 설계서 도출",
                "4. 최종 확정 → 개발 핸드오프",
            ],
        },
    ]

    card_w = Emu(3556000)
    card_h = Emu(3403600)
    card_left_start = Emu(533400)
    card_top = Emu(2133600)
    card_gap = Emu(3784600 - 533400)  # gap between card starts

    for idx, cd in enumerate(card_data):
        left = Emu(card_left_start + card_gap * idx)

        # Card background
        card = add_rounded_rect(slide, left, card_top, card_w, card_h,
                                fill_color=RGBColor(0xFA, 0xFA, 0xFA),
                                line_color=RGBColor(0xE0, 0xE0, 0xE0),
                                name=f"Card{idx}")

        # Left accent line
        line = add_rect(slide, left, Emu(card_top + Emu(25400)), Emu(63500), Emu(card_h - Emu(50800)),
                        fill_color=cd["line_color"], name=f"Line{idx}")

        # Badge (number circle)
        badge = add_oval(slide, Emu(left + Emu(177800)), Emu(card_top + Emu(152400)),
                         Emu(355600), Emu(355600), fill_color=cd["line_color"], name=f"Badge{idx}")
        set_text(badge, cd["num"], font_name=FONT_BOLD, size=Pt(12), bold=True,
                 color=WHITE, align=PP_ALIGN.CENTER)
        set_anchor_middle(badge)

        # Title
        title = add_rect(slide, Emu(left + Emu(152400)), Emu(card_top + Emu(584200)),
                         Emu(3251200), Emu(279400), name=f"Title{idx}")
        set_text(title, cd["title"], font_name=FONT_BOLD, size=Pt(14), bold=True,
                 color=cd["title_color"], align=PP_ALIGN.LEFT)

        # Divider
        add_rect(slide, Emu(left + Emu(152400)), Emu(card_top + Emu(914400)),
                 Emu(3251200), Emu(12700), fill_color=RGBColor(0xE0, 0xE0, 0xE0), name=f"Div{idx}")

        # Keyword
        kw = add_rect(slide, Emu(left + Emu(152400)), Emu(card_top + Emu(1016000)),
                       Emu(3251200), Emu(279400), name=f"KW{idx}")
        set_text(kw, cd["kw"], font_name=FONT_BOLD, size=Pt(11), bold=True,
                 color=cd["kw_color"], align=PP_ALIGN.LEFT)

        # Description items
        desc_shape = add_rect(slide, Emu(left + Emu(152400)), Emu(card_top + Emu(1371600)),
                              Emu(3251200), Emu(1879600), name=f"Desc{idx}")
        tf = desc_shape.text_frame
        tf.word_wrap = True
        for di, dtxt in enumerate(cd["desc"]):
            if di == 0:
                set_text(desc_shape, dtxt, font_name=FONT_BOLD, size=Pt(11), bold=True,
                         color=GRAY_DARK, align=PP_ALIGN.LEFT)
            else:
                add_para(tf, dtxt, font_name=FONT_BOLD, size=Pt(11), bold=True,
                         color=GRAY_DARK, align=PP_ALIGN.LEFT, space_before=Pt(6))

        # Arrow between cards
        if idx < 2:
            arrow_left = Emu(left + card_w - Emu(25400))
            arr = add_rect(slide, arrow_left, Emu(card_top + Emu(1498600)),
                           Emu(177800), Emu(177800), name=f"Arrow{idx}")
            set_text(arr, "▶", size=Pt(12), bold=True, color=BLUE_DARK, align=PP_ALIGN.CENTER)
            set_anchor_middle(arr)

    # ── Result bar (bottom) ──
    result_bar = add_rounded_rect(slide, Emu(508000), Emu(5638800), Emu(11176000), Emu(457200),
                                  fill_color=BLUE_DARK, name="ResultBar")
    set_text(result_bar, "산출물:  아이디어 맵  ·  요구사항서  ·  PRD  ·  프롬프트 설계서",
             font_name=FONT_BOLD, size=Pt(14), bold=True, color=WHITE, align=PP_ALIGN.CENTER)
    set_anchor_middle(result_bar)


# ============================================================
# SLIDE 2: 기획·설계 워크플로우 (리뉴얼)
# Phase 1-3 상세 + "요구사항 정제 루프" 시각화
# ============================================================
def build_slide2(slide):
    """Rebuild Slide 2 - Planning Workflow."""
    sp_tree = slide.shapes._spTree
    shapes_to_remove = []
    for shape in slide.shapes:
        if not shape.is_placeholder:
            shapes_to_remove.append(shape._element)
    for elem in shapes_to_remove:
        sp_tree.remove(elem)

    # Update placeholders
    for shape in slide.shapes:
        if shape.is_placeholder:
            if shape.placeholder_format.idx == 14:
                set_text(shape, "기획 · 설계 워크플로우", size=Pt(32), color=TEXT_DARK, align=PP_ALIGN.LEFT)
            elif shape.placeholder_format.idx == 15:
                set_text(shape, "3단계 정제 루프 · 사람이 방향, AI가 속도", size=Pt(18), color=GRAY_MED, align=PP_ALIGN.LEFT)

    # ── Phase 1: 아이디어 도출 ──
    p1_top = Emu(1066800)
    p1_h = Emu(1371600)

    p1_bar = add_rect(slide, Emu(762000), p1_top, Emu(10668000), Emu(381000),
                      fill_color=BLUE, name="P1Bar")
    set_text(p1_bar, "Phase 1  아이디어 도출 — Human이 문제 정의 → AI가 발산 · 수렴 → 아이디어 맵",
             font_name=FONT_BOLD, size=Pt(14), bold=True, color=WHITE, align=PP_ALIGN.LEFT)
    set_anchor_middle(p1_bar)

    # Phase 1 detail cards (3 steps)
    p1_steps = [
        ("🧑 사람", "문제 인식\nPain Point 공유\n방향 키워드 제시", BLUE),
        ("🤖 AI", "유사 사례 탐색\n아이디어 발산\n그룹핑·수렴", BLUE),
        ("📋 산출물", "아이디어 맵\n핵심 방향 합의\n탐색 범위 확정", BLUE_DARK),
    ]
    p1_card_w = Emu(3429000)
    p1_card_top = Emu(1498600)
    p1_card_h = Emu(939800)
    for i, (label, desc, color) in enumerate(p1_steps):
        left = Emu(762000 + i * (3429000 + 190500))
        c = add_rounded_rect(slide, left, p1_card_top, p1_card_w, p1_card_h,
                             fill_color=RGBColor(0xF8, 0xFA, 0xFF),
                             line_color=RGBColor(0xD0, 0xD8, 0xE8), name=f"P1C{i}")
        tf = c.text_frame
        tf.word_wrap = True
        set_text(c, label, font_name=FONT_BOLD, size=Pt(12), bold=True, color=color, align=PP_ALIGN.LEFT)
        for line in desc.split("\n"):
            add_para(tf, line, font_name=FONT_REG, size=Pt(10), bold=False, color=GRAY_DARK,
                     align=PP_ALIGN.LEFT, space_before=Pt(3))

        if i < 2:
            arr = add_rect(slide, Emu(left + p1_card_w), Emu(p1_card_top + Emu(355600)),
                           Emu(190500), Emu(228600), name=f"P1A{i}")
            set_text(arr, "→", size=Pt(14), bold=True, color=BLUE_DARK, align=PP_ALIGN.CENTER)
            set_anchor_middle(arr)

    # ── Phase 2: 요구사항 정제 루프 ──
    p2_top = Emu(2565400)
    p2_bar = add_rect(slide, Emu(762000), p2_top, Emu(10668000), Emu(381000),
                      fill_color=BLUE_DARK, name="P2Bar")
    set_text(p2_bar, "Phase 2  요구사항 정제 루프 (반복 사이클)",
             font_name=FONT_BOLD, size=Pt(14), bold=True, color=WHITE, align=PP_ALIGN.LEFT)
    set_anchor_middle(p2_bar)

    # Loop visualization: 4 steps in cycle
    loop_steps = [
        ("Step A", "AI 질문", "맥락 파악 질문\n모호점 확인", BLUE, "Claude Code CLI"),
        ("Step B", "사람 답변", "도메인 지식 전달\n제약조건 설명", BLUE_DARK, "Human Input"),
        ("Step C", "추출 · 구조화", "요구사항 추출\n우선순위 배정\n문서 구조화", ORANGE, "AI Processing"),
        ("Step D", "검증 · 확정", "사람 검토\n누락 체크\nApprove/재질문", BLUE_LIGHT, "Human Review"),
    ]
    loop_card_w = Emu(2438400)
    loop_card_h = Emu(1651000)
    loop_top = Emu(3048000)
    for i, (step_label, title, desc, color, kw) in enumerate(loop_steps):
        left = Emu(762000 + i * (2438400 + 304800))
        # Card bg
        c = add_rounded_rect(slide, left, loop_top, loop_card_w, loop_card_h,
                             fill_color=RGBColor(0xFB, 0xFB, 0xFB),
                             line_color=RGBColor(0xE0, 0xE0, 0xE0), name=f"LC{i}")
        # Step label
        sl = add_rect(slide, left, Emu(loop_top + Emu(76200)), loop_card_w, Emu(203200), name=f"LSL{i}")
        set_text(sl, step_label, font_name=FONT_REG, size=Pt(10), bold=True, color=color, align=PP_ALIGN.CENTER)

        # Title
        tn = add_rect(slide, left, Emu(loop_top + Emu(279400)), loop_card_w, Emu(304800), name=f"LN{i}")
        set_text(tn, title, font_name=FONT_BOLD, size=Pt(16), bold=True, color=color, align=PP_ALIGN.CENTER)

        # Keyword
        kwsh = add_rect(slide, left, Emu(loop_top + Emu(584200)), loop_card_w, Emu(203200), name=f"LK{i}")
        set_text(kwsh, kw, font_name=FONT_REG, size=Pt(9), bold=False, color=GRAY_LIGHT, align=PP_ALIGN.CENTER)

        # Desc
        dsh = add_rect(slide, Emu(left + Emu(127000)), Emu(loop_top + Emu(838200)),
                       Emu(loop_card_w - Emu(254000)), Emu(711200), name=f"LD{i}")
        tf = dsh.text_frame
        tf.word_wrap = True
        lines = desc.split("\n")
        set_text(dsh, lines[0], font_name=FONT_REG, size=Pt(10), bold=False, color=GRAY_MED, align=PP_ALIGN.CENTER)
        for line in lines[1:]:
            add_para(tf, line, font_name=FONT_REG, size=Pt(10), bold=False, color=GRAY_MED,
                     align=PP_ALIGN.CENTER, space_before=Pt(2))

        # Arrow
        if i < 3:
            arr = add_rect(slide, Emu(left + loop_card_w), Emu(loop_top + Emu(660400)),
                           Emu(304800), Emu(228600), name=f"LA{i}")
            set_text(arr, "→", size=Pt(14), bold=True, color=BLUE_DARK, align=PP_ALIGN.CENTER)
            set_anchor_middle(arr)

    # Retry loop label
    retry = add_rect(slide, Emu(762000), Emu(4800600), Emu(10668000), Emu(355600), name="RetryLabel")
    set_text(retry, "🔁 검증 실패 시 → Step A로 재진입 (개발 섹션의 Generate→Test→Self-correct 루프와 동일 패턴)",
             font_name=FONT_BOLD, size=Pt(12), bold=True, color=BLUE_DARK, align=PP_ALIGN.CENTER)

    # ── Phase 3: PRD 생성 ──
    p3_top = Emu(5232400)
    p3_bar = add_rect(slide, Emu(762000), p3_top, Emu(10668000), Emu(381000),
                      fill_color=BLUE_LIGHT, name="P3Bar")
    set_text(p3_bar, "Phase 3  PRD 생성 — 요구사항서 기반 PRD 초안 자동생성 → Human 리뷰 → 확정",
             font_name=FONT_BOLD, size=Pt(14), bold=True, color=WHITE, align=PP_ALIGN.LEFT)
    set_anchor_middle(p3_bar)

    # Bottom bar
    bottom = add_rounded_rect(slide, Emu(762000), Emu(5740400), Emu(10668000), Emu(457200),
                              fill_color=BLUE_DARK, name="BottomBar")
    set_text(bottom, "핵심 원칙 : 사람이 방향을 잡고, AI가 속도를 낸다 → 반복 대화로 품질 수렴",
             font_name=FONT_BOLD, size=Pt(14), bold=True, color=WHITE, align=PP_ALIGN.CENTER)
    set_anchor_middle(bottom)


# ============================================================
# SLIDE 3: 기획·설계 결과 (신규)
# Before/After + 핸드오프
# ============================================================
def build_slide3(slide):
    """Build new Slide 3 - Planning Results."""
    # Remove non-placeholder shapes (from copied slide)
    sp_tree = slide.shapes._spTree
    shapes_to_remove = []
    for shape in slide.shapes:
        if not shape.is_placeholder:
            shapes_to_remove.append(shape._element)
    for elem in shapes_to_remove:
        sp_tree.remove(elem)

    # Update placeholders
    for shape in slide.shapes:
        if shape.is_placeholder:
            if shape.placeholder_format.idx == 14:
                set_text(shape, "기획 · 설계 결과", size=Pt(32), color=TEXT_DARK, align=PP_ALIGN.LEFT)
            elif shape.placeholder_format.idx == 15:
                set_text(shape, "실제 산출물 · Before/After · 개발 핸드오프", size=Pt(18), color=GRAY_MED, align=PP_ALIGN.LEFT)

    # ── Left section: 실제 산출물 (placeholder for screenshots) ──
    left_title = add_rect(slide, Emu(508000), Emu(990600), Emu(5334000), Emu(381000),
                          fill_color=BLUE, name="LeftTitle")
    set_text(left_title, "📸  실제 산출물 미리보기",
             font_name=FONT_BOLD, size=Pt(13), bold=True, color=WHITE, align=PP_ALIGN.CENTER)
    set_anchor_middle(left_title)

    # Screenshot placeholder boxes
    screenshots = [
        ("Claude 대화 화면", "AI와의 요구사항 정제\n대화 과정 캡처", BLUE),
        ("생성된 PRD 문서", "자동 생성된 PRD\n문서 구조 캡처", BLUE_DARK),
        ("프롬프트 설계서", "에이전트별 프롬프트\n설계 문서 캡처", BLUE_LIGHT),
    ]
    ss_w = Emu(1651000)
    ss_h = Emu(2032000)
    ss_top = Emu(1498600)
    for i, (title, desc, color) in enumerate(screenshots):
        left = Emu(508000 + i * (1651000 + 190500))
        # Screenshot placeholder (dashed border)
        box = add_rounded_rect(slide, left, ss_top, ss_w, ss_h,
                               fill_color=RGBColor(0xF5, 0xF5, 0xF5),
                               line_color=RGBColor(0xCC, 0xCC, 0xCC),
                               name=f"SS{i}")
        box.line.width = Pt(1.5)
        # Dashed line style
        ln = box._element.find('.//{http://schemas.openxmlformats.org/drawingml/2006/main}ln')
        if ln is not None:
            ln.set('dash', 'dash')
            prstDash = etree.SubElement(ln, '{http://schemas.openxmlformats.org/drawingml/2006/main}prstDash')
            prstDash.set('val', 'dash')

        # Title in box
        tbox = add_rect(slide, left, Emu(ss_top + Emu(762000)), ss_w, Emu(304800), name=f"SST{i}")
        set_text(tbox, title, font_name=FONT_BOLD, size=Pt(10), bold=True, color=color, align=PP_ALIGN.CENTER)

        # Desc in box
        dbox = add_rect(slide, left, Emu(ss_top + Emu(1066800)), ss_w, Emu(508000), name=f"SSD{i}")
        tf = dbox.text_frame
        tf.word_wrap = True
        lines = desc.split("\n")
        set_text(dbox, lines[0], font_name=FONT_REG, size=Pt(9), bold=False, color=GRAY_LIGHT, align=PP_ALIGN.CENTER)
        for line in lines[1:]:
            add_para(tf, line, font_name=FONT_REG, size=Pt(9), bold=False, color=GRAY_LIGHT,
                     align=PP_ALIGN.CENTER, space_before=Pt(2))

        # Camera icon placeholder
        cam = add_rect(slide, Emu(left + Emu(571500)), Emu(ss_top + Emu(254000)),
                       Emu(508000), Emu(406400), name=f"SSCam{i}")
        set_text(cam, "📷", size=Pt(24), bold=False, color=GRAY_LIGHT, align=PP_ALIGN.CENTER)
        set_anchor_middle(cam)

    # ── Right section: Before/After ──
    right_title = add_rect(slide, Emu(6350000), Emu(990600), Emu(5334000), Emu(381000),
                           fill_color=ORANGE, name="RightTitle")
    set_text(right_title, "📊  Before / After 비교",
             font_name=FONT_BOLD, size=Pt(13), bold=True, color=WHITE, align=PP_ALIGN.CENTER)
    set_anchor_middle(right_title)

    # Before box
    before_box = add_rounded_rect(slide, Emu(6350000), Emu(1498600), Emu(2540000), Emu(2032000),
                                  fill_color=RGBColor(0xFF, 0xF5, 0xF5),
                                  line_color=RGBColor(0xE0, 0xC0, 0xC0), name="BeforeBox")
    tf = before_box.text_frame
    tf.word_wrap = True
    set_text(before_box, "Before (수작업)", font_name=FONT_BOLD, size=Pt(12), bold=True,
             color=RGBColor(0xCC, 0x33, 0x33), align=PP_ALIGN.LEFT)
    items_before = [
        "• 요구사항 정리: 2~3일",
        "• PRD 작성: 3~5일",
        "• 설계 문서: 2~3일",
        "• 반복 수정: 수차례",
        "",
        "합계: 약 1~2주",
    ]
    for item in items_before:
        add_para(tf, item, font_name=FONT_REG, size=Pt(10), bold=False,
                 color=GRAY_DARK if item != "합계: 약 1~2주" else RGBColor(0xCC, 0x33, 0x33),
                 align=PP_ALIGN.LEFT, space_before=Pt(3))

    # Arrow
    ba_arr = add_rect(slide, Emu(8966200), Emu(2362200), Emu(228600), Emu(304800), name="BAArrow")
    set_text(ba_arr, "→", size=Pt(18), bold=True, color=ORANGE, align=PP_ALIGN.CENTER)
    set_anchor_middle(ba_arr)

    # After box
    after_box = add_rounded_rect(slide, Emu(9271000), Emu(1498600), Emu(2413000), Emu(2032000),
                                 fill_color=RGBColor(0xF0, 0xFF, 0xF0),
                                 line_color=RGBColor(0xC0, 0xE0, 0xC0), name="AfterBox")
    tf = after_box.text_frame
    tf.word_wrap = True
    set_text(after_box, "After (AI 협업)", font_name=FONT_BOLD, size=Pt(12), bold=True,
             color=GREEN_DARK, align=PP_ALIGN.LEFT)
    items_after = [
        "• 요구사항 정리: 2~3시간",
        "• PRD 작성: 1~2시간",
        "• 설계 문서: 1~2시간",
        "• AI가 초안, 사람이 검증",
        "",
        "합계: 약 1~2일",
    ]
    for item in items_after:
        add_para(tf, item, font_name=FONT_REG, size=Pt(10), bold=False,
                 color=GRAY_DARK if item != "합계: 약 1~2일" else GREEN_DARK,
                 align=PP_ALIGN.LEFT, space_before=Pt(3))

    # ── Handoff bar (bottom) ──
    handoff = add_rounded_rect(slide, Emu(508000), Emu(3810000), Emu(11176000), Emu(508000),
                               fill_color=RGBColor(0xF0, 0xF4, 0xFF),
                               line_color=BLUE_DARK, name="HandoffBar")
    tf = handoff.text_frame
    tf.word_wrap = True
    set_text(handoff, "PRD 확정  →  개발 Phase 1 (요구사항 전달)  →  AI Pair Programming 시작",
             font_name=FONT_BOLD, size=Pt(14), bold=True, color=BLUE_DARK, align=PP_ALIGN.CENTER)
    set_anchor_middle(handoff)

    # Key message tags at bottom
    tags_data = ["아이디어 맵", "요구사항서", "PRD", "프롬프트 설계서"]
    tag_colors = [BLUE, BLUE_DARK, BLUE_LIGHT, ORANGE]
    tag_w = Emu(2540000)
    tag_h = Emu(355600)
    tag_top = Emu(4445000)
    for i, (tag, tc) in enumerate(zip(tags_data, tag_colors)):
        left = Emu(508000 + i * (2540000 + 228600))
        t = add_rounded_rect(slide, left, tag_top, tag_w, tag_h,
                             fill_color=tc, name=f"Tag{i}")
        set_text(t, tag, font_name=FONT_BOLD, size=Pt(12), bold=True, color=WHITE, align=PP_ALIGN.CENTER)
        set_anchor_middle(t)

    # Bottom insight bar
    insight = add_rounded_rect(slide, Emu(508000), Emu(4953000), Emu(11176000), Emu(457200),
                               fill_color=BLUE_DARK, name="InsightBar")
    set_text(insight, "\"AI가 초안, 사람이 방향\" — 기획 단계부터 일관된 협업 패턴 적용",
             font_name=FONT_BOLD, size=Pt(14), bold=True, color=WHITE, align=PP_ALIGN.CENTER)
    set_anchor_middle(insight)


# ============================================================
# Main: Apply changes
# ============================================================
def insert_slide_at(prs, index, layout):
    """Insert a new slide at a specific index."""
    slide = prs.slides.add_slide(layout)
    # Move the newly added slide (last) to the desired index
    slide_list = prs.slides._sldIdLst
    slide_id = slide_list[-1]  # last added
    slide_list.remove(slide_id)
    slide_list.insert(index, slide_id)
    return slide


print("Building Slide 1 (기획·설계 개요)...")
build_slide1(prs.slides[0])

print("Building Slide 2 (기획·설계 워크플로우)...")
build_slide2(prs.slides[1])

print("Inserting Slide 3 (기획·설계 결과)...")
new_slide = insert_slide_at(prs, 2, LAYOUT)
build_slide3(new_slide)

print(f"Saving to {DST}...")
prs.save(DST)
print(f"Done! Total slides: {len(prs.slides)}")
print("Slide order:")
for i, slide in enumerate(prs.slides):
    title_text = ""
    for shape in slide.shapes:
        if shape.is_placeholder and hasattr(shape, 'text') and shape.text.strip():
            title_text = shape.text.strip()[:40]
            break
    print(f"  {i+1}. {title_text}")
