"""Orbit: an issue tracker with a grouped issue list and a detail pane.

    python examples/tracker.py
    python examples/tracker.py --shot dev/out/tracker.png
    python examples/tracker.py --light --frames 1 --shot dev/out/tracker-light.png

Dark by default. Narrower windows open the detail in a sheet, and a phone
keeps the sidebar in a drawer.
"""

import argparse
from collections import namedtuple
import math
from pathlib import Path

import cui

BACKGROUND = cui.Color.token(cui.Token.BACKGROUND)
SURFACE = cui.Color.token(cui.Token.SURFACE)
SURFACE_MUTED = cui.Color.token(cui.Token.SURFACE_MUTED)
TEXT_MUTED = cui.Color.token(cui.Token.TEXT_MUTED)
TEXT_SECONDARY = cui.Color.token(cui.Token.TEXT_SECONDARY)
TRANSPARENT = cui.Color(0, 0, 0, 0)

ST_BACKLOG, ST_TODO, ST_PROGRESS, ST_REVIEW, ST_DONE = range(5)
PRI_NONE, PRI_LOW, PRI_MEDIUM, PRI_HIGH, PRI_URGENT = range(5)
TAU = 6.2831853

# Labels carry their own badge tone: (text, tone).
Issue = namedtuple("Issue", "key title assignee date status priority labels")

ISSUES = (
    Issue("ENG-214", "Text input drops the last character on fast typing", "Maya Okafor", "Nov 6",
          ST_PROGRESS, PRI_URGENT,
          (("Bug", cui.Tone.DANGER), ("Input", cui.Tone.NEUTRAL))),
    Issue("ENG-209", "Spring animations for popover placement flips", "Jonas Berg", "Nov 8",
          ST_PROGRESS, PRI_HIGH, (("Motion", cui.Tone.VIOLET),)),
    Issue("ENG-205", "Software renderer: SIMD path for text quads", "Lena Fischer", "Nov 12",
          ST_PROGRESS, PRI_MEDIUM, (("Perf", cui.Tone.TEAL),)),
    Issue("ENG-198", "Keyboard navigation for the color picker", "Priya Nair", "Nov 7",
          ST_REVIEW, PRI_HIGH,
          (("A11y", cui.Tone.INFO), ("Input", cui.Tone.NEUTRAL))),
    Issue("ENG-196", "Wayland backend through libdecor", "Tomas Rivera", "Nov 9",
          ST_REVIEW, PRI_MEDIUM, (("Platform", cui.Tone.ROSE),)),
    Issue("ENG-221", "Inline IME composition on macOS", "Aiko Tanaka", "Nov 14",
          ST_TODO, PRI_HIGH,
          (("Platform", cui.Tone.ROSE), ("Input", cui.Tone.NEUTRAL))),
    Issue("ENG-219", "Virtual table with sticky header", "Sam Whitfield", "Nov 18",
          ST_TODO, PRI_MEDIUM, (("Data", cui.Tone.TEAL),)),
    Issue("ENG-217", "Docs: theming cookbook", "Maya Okafor", "Nov 20",
          ST_TODO, PRI_LOW, (("Docs", cui.Tone.NEUTRAL),)),
    Issue("ENG-188", "Ship 1.0 release notes", "Jonas Berg", "Nov 1",
          ST_DONE, PRI_MEDIUM, (("Docs", cui.Tone.NEUTRAL),)),
    Issue("ENG-185", "Gliding highlight in segmented controls", "Priya Nair", "Oct 30",
          ST_DONE, PRI_LOW, (("Motion", cui.Tone.VIOLET),)),
)

STATUS_NAMES = ("Backlog", "Todo", "In progress", "In review", "Done")
PRIORITY_NAMES = ("No priority", "Low", "Medium", "High", "Urgent")

# The list groups issues in this order; GROUPS holds the matching indices.
GROUPS = tuple(
    (status, [index for index, issue in enumerate(ISSUES) if issue.status == status])
    for status in (ST_PROGRESS, ST_REVIEW, ST_TODO, ST_DONE)
)

COMMANDS = (
    cui.Command("Create issue", cui.Icon.PLUS, "Issues", "C"),
    cui.Command("Assign to me", cui.Icon.USER, "Issues", "I"),
    cui.Command("Change status", cui.Icon.CIRCLE_DOT, "Issues", "S"),
    cui.Command("Go to inbox", cui.Icon.INBOX, "Navigation", "G I"),
    cui.Command("Go to cycles", cui.Icon.REFRESH_CW, "Navigation", "G C"),
)

# Sidebar sections: (heading, ((label, icon, badge), ...)).  A heading of None
# is the first section and has no title.
NAV_GROUPS = (
    (None, (
        ("Inbox", cui.Icon.INBOX, "4"),
        ("My issues", cui.Icon.CIRCLE_USER, None),
        ("Views", cui.Icon.LAYERS, None),
    )),
    ("Workspace", (
        ("Projects", cui.Icon.BOX, None),
        ("Cycles", cui.Icon.REFRESH_CW, None),
        ("Roadmap", cui.Icon.MAP_PIN, None),
    )),
    ("Teams", (
        ("Engine", cui.Icon.CPU, None),
        ("Design", cui.Icon.PALETTE, None),
        ("Platform", cui.Icon.SERVER, None),
    )),
)


class State:
    def __init__(self):
        self.nav = 6
        self.tab = 0
        self.selected = 0
        self.palette = False
        self.comment = ""
        self.subscribed = False
        self.panes = 3
        self.drawer = False
        self.sheet = False
        self.row_hover = [False] * len(ISSUES)


# --- custom glyphs -------------------------------------------------------

def _paint_status(ui, status, r):
    c = (r.x + r.w / 2, r.y + r.h / 2)
    rad = 6.5
    with ui.clip(r):
        if status == ST_BACKLOG:  # dashed ring
            muted = ui.token_color(cui.Token.TEXT_MUTED)
            for i in range(8):
                ui.draw_arc(c, rad, TAU * i / 8 + 0.12, TAU * (i + 1) / 8 - 0.12, 1.5, muted)
        elif status == ST_TODO:
            ui.draw_arc(c, rad, 0, TAU, 1.5, ui.token_color(cui.Token.TEXT_SECONDARY))
        elif status in (ST_PROGRESS, ST_REVIEW):  # ring with a pie
            in_progress = status == ST_PROGRESS
            col = ui.token_color(
                cui.Token.WARNING if in_progress else cui.Token.ACCENT
            )
            ui.draw_arc(c, rad, 0, TAU, 1.5, col)
            _paint_pie(ui, c, rad, 0.5 if in_progress else 0.75, col)
        elif status == ST_DONE:
            ui.draw_circle(c, rad + 0.75, ui.token_color(cui.Token.ACCENT))
            ui.draw_icon(cui.Icon.CHECK, r, 10, ui.token_color(cui.Token.ACCENT_FOREGROUND))


def _paint_pie(ui, c, rad, fraction, color):
    points = [c]
    for i in range(33):
        a = -TAU / 4 + TAU * fraction * i / 32
        points.append((c[0] + math.cos(a) * (rad - 3), c[1] + math.sin(a) * (rad - 3)))
    # the pie is not convex for fraction > 0.5: draw it as two halves
    if fraction <= 0.5:
        ui.draw_polygon(points, color)
    else:
        ui.draw_polygon(points[:18], color)
        ui.draw_polygon([c] + points[17:34], color)


def status_icon(ui, id, status):
    ui.canvas(id, cui.Size.px(16), cui.Size.px(16),
              lambda r: _paint_status(ui, status, r))


def _paint_priority(ui, priority, r):
    on = ui.token_color(cui.Token.TEXT_SECONDARY)
    off = on.with_alpha(int(on.a * 0.3 + 0.5))
    with ui.clip(r):
        if priority == PRI_URGENT:
            b = cui.Rect(r.x + 1, r.y + 1, r.w - 2, r.h - 2)
            ui.draw_rect(b, ui.token_color(cui.Token.WARNING), 3.5)
            ui.draw_rect(cui.Rect(b.x + b.w / 2 - 0.9, b.y + 3, 1.8, 5.5),
                         cui.Color.rgb(0x1A1A1A), 0.9)
            ui.draw_rect(cui.Rect(b.x + b.w / 2 - 0.9, b.y + b.h - 4.6, 1.8, 1.8),
                         cui.Color.rgb(0x1A1A1A), 0.9)
            return
        if priority == PRI_NONE:
            for i in range(3):
                ui.draw_rect(cui.Rect(r.x + 2 + i * 4.5, r.y + r.h / 2 - 0.75, 3, 1.5),
                             off, 0.75)
            return
        for i in range(3):
            h = 4 + i * 3.5
            ui.draw_rect(cui.Rect(r.x + 2 + i * 4.5, r.y + r.h - 2 - h, 3, h),
                         on if i < priority else off, 1)


def priority_icon(ui, id, priority):
    ui.canvas(id, cui.Size.px(16), cui.Size.px(16),
              lambda r: _paint_priority(ui, priority, r))


# A full-width hover/selection background behind a row of components.
def _paint_row(ui, hovered, selected, radius, r):
    if selected:
        col = ui.token_color(cui.Token.ACTIVE)
    elif hovered:
        col = ui.token_color(cui.Token.HOVER)
    else:
        return
    with ui.clip(r):
        ui.draw_rect(r, col, radius)


def row_background(ui, state, index, selected, radius):
    hovered = state.row_hover[index]

    def paint(r):
        _paint_row(ui, hovered, selected, radius, r)

    res = ui.canvas("bg", cui.Size.FILL, cui.Size.FILL, paint)
    state.row_hover[index] = res.hovered
    return res.clicked


# --- panes ---------------------------------------------------------------

def sidebar(ui, state, drawer):
    with ui.column(width=cui.Size.FILL if drawer else cui.Size.px(240),
                   height=cui.Size.FILL,
                   bg=TRANSPARENT if drawer else SURFACE_MUTED,
                   pad=0 if drawer else 12, gap=2):
        with ui.row(gap=10, pad_x=6, pad_top=4, pad_bottom=12,
                    align=cui.Align.CENTER):
            with ui.box(dir=cui.Dir.STACK, width=cui.Size.px(26), height=cui.Size.px(26),
                        radius=8, bg=ui.token_color(cui.Token.ACCENT),
                        align=cui.Align.CENTER, justify=cui.Justify.CENTER):
                ui.icon(cui.Icon.TARGET, 16, cui.Color.token(cui.Token.ACCENT_FOREGROUND))
            ui.text("Orbit", font=cui.MEDIUM, size=15, width=cui.Size.FILL, nowrap=True)
            ui.icon_button(cui.Icon.SQUARE_PEN, size=cui.ControlSize.SM, tooltip="New issue")

        index = 0
        for heading, items in NAV_GROUPS:
            if heading:
                with ui.box(height=cui.Size.px(12)):
                    pass
                ui.nav_section(heading)
            for label, icon, badge in items:
                if ui.nav_item(label, icon=icon, badge=badge,
                               selected=state.nav == index, group="nav"):
                    state.nav = index
                    state.drawer = False
                index += 1

        ui.spacer()
        with ui.card(pad=14, gap=10, muted=False):
            with ui.row(gap=8, align=cui.Align.CENTER):
                ui.icon(cui.Icon.ZAP, 14, cui.Color.token(cui.Token.ACCENT))
                ui.text("Cycle 24", font=cui.MEDIUM, size=13, width=cui.Size.FILL)
                ui.text("6 days left", size=12, color=TEXT_MUTED)
            ui.progress(0.64, height=6)
            ui.text("32 of 50 issues done", size=12, color=TEXT_SECONDARY)
        with ui.box(height=cui.Size.px(8)):
            pass
        with ui.row(gap=10, pad_x=6, pad_y=4, align=cui.Align.CENTER):
            ui.avatar("Maya Okafor", size=28, status="online")
            with ui.column(gap=0, width=cui.Size.FILL):
                ui.text("Maya Okafor", font=cui.MEDIUM, size=13, nowrap=True)
                ui.text("maya@orbit.dev", size=12, color=TEXT_MUTED, nowrap=True)
            ui.icon_button(cui.Icon.SETTINGS, size=cui.ControlSize.SM, tooltip="Settings")


def issue_row(ui, state, index):
    issue = ISSUES[index]
    with ui.id(index):
        with ui.box(dir=cui.Dir.STACK, width=cui.Size.FILL, height=cui.Size.px(44)):
            if row_background(ui, state, index, state.selected == index, 8):
                state.selected = index
                state.sheet = state.panes < 3
            with ui.row(width=cui.Size.FILL, height=cui.Size.FILL, pad_x=12, gap=12,
                        align=cui.Align.CENTER):
                priority_icon(ui, "prio", issue.priority)
                ui.text(issue.key, font=cui.MONO, size=12, color=TEXT_MUTED,
                        width=cui.Size.px(62), nowrap=True)
                status_icon(ui, "status", issue.status)
                ui.text(issue.title, width=cui.Size.FILL, nowrap=True)
                if state.panes > 1:  # a phone keeps the title, the status and who has it
                    for label, tone in issue.labels:
                        ui.badge(label, tone=tone)
                    ui.text(issue.date, size=12, color=TEXT_MUTED, width=cui.Size.px(46),
                            align=cui.TextAlign.RIGHT, nowrap=True)
                ui.avatar(issue.assignee, size=22)


def issue_list(ui, state):
    with ui.column(width=cui.Size.FILL, height=cui.Size.FILL):
        phone = state.panes == 1
        with ui.row(width=cui.Size.FILL, pad_x=12 if phone else 24, pad_y=14,
                    gap=6 if phone else 12, align=cui.Align.CENTER):
            if phone and ui.icon_button(cui.Icon.MENU, tooltip="Menu"):
                state.drawer = True
            ui.breadcrumb(("Engine", "Issues"))
            ui.spacer()
            if phone:
                ui.icon_button(cui.Icon.FILTER, tooltip="Filter")
                ui.icon_button(cui.Icon.PLUS, variant=cui.ButtonVariant.PRIMARY,
                               size=cui.ControlSize.SM, tooltip="New issue")
            else:
                ui.button("Filter", icon=cui.Icon.FILTER, size=cui.ControlSize.SM,
                          variant=cui.ButtonVariant.GHOST)
                ui.button("Display", icon=cui.Icon.SLIDERS_HORIZONTAL,
                          size=cui.ControlSize.SM, variant=cui.ButtonVariant.GHOST)
                ui.button("New issue", icon=cui.Icon.PLUS, size=cui.ControlSize.SM,
                          variant=cui.ButtonVariant.PRIMARY)
        with ui.row(width=cui.Size.FILL, pad_x=12 if phone else 24, pad_bottom=12,
                    align=cui.Align.CENTER):
            state.tab = ui.tabs("views", ("All issues", "Active", "Backlog"),
                                index=state.tab, variant=cui.TabsVariant.PILL)
            ui.spacer()
            people = ("Maya Okafor", "Jonas Berg", "Priya Nair", "Lena Fischer", "Aiko Tanaka")
            ui.avatar_group(people, 4, 24)
        ui.separator()
        with ui.scroll(id="issues", pad=4 if phone else 12, gap=2, fade_edges=True):
            for g, (status, indexes) in enumerate(GROUPS):
                with ui.id(100 + status):
                    with ui.row(width=cui.Size.FILL, pad_x=12, pad_top=14 if g else 4,
                                pad_bottom=6, gap=10, align=cui.Align.CENTER):
                        status_icon(ui, "group", status)
                        ui.text(STATUS_NAMES[status], font=cui.MEDIUM, size=13, nowrap=True)
                        ui.text(str(len(indexes)), size=13, color=TEXT_MUTED)
                        ui.spacer()
                        ui.icon_button(cui.Icon.PLUS, size=cui.ControlSize.SM,
                                       tooltip="Add issue")
                for index in indexes:
                    issue_row(ui, state, index)


def property_label(ui, name):
    ui.text(name, size=13, color=TEXT_SECONDARY, width=cui.Size.px(96), nowrap=True)


def icon_property(ui, name, icon, value):
    with ui.row(gap=8, align=cui.Align.CENTER):
        property_label(ui, name)
        ui.icon(icon, 14, TEXT_SECONDARY)
        ui.text(value, size=13)


def detail_properties(ui, issue):
    with ui.column(gap=12, width=cui.Size.FILL):
        with ui.row(gap=8, align=cui.Align.CENTER):
            property_label(ui, "Status")
            status_icon(ui, "d-status", issue.status)
            ui.text(STATUS_NAMES[issue.status], size=13)
        with ui.row(gap=8, align=cui.Align.CENTER):
            property_label(ui, "Priority")
            priority_icon(ui, "d-prio", issue.priority)
            ui.text(PRIORITY_NAMES[issue.priority], size=13)
        with ui.row(gap=8, align=cui.Align.CENTER):
            property_label(ui, "Assignee")
            ui.avatar(issue.assignee, size=20)
            ui.text(issue.assignee, size=13)
        with ui.row(gap=6, align=cui.Align.CENTER):
            property_label(ui, "Labels")
            for label, tone in issue.labels:
                ui.badge(label, tone=tone)
        icon_property(ui, "Cycle", cui.Icon.REFRESH_CW, "Cycle 24")
        icon_property(ui, "Due date", cui.Icon.CALENDAR, issue.date)


def detail_activity(ui):
    ui.separator()
    ui.text("Activity", font=cui.MEDIUM)
    with ui.column(gap=0, width=cui.Size.FILL):
        ui.timeline_item("Maya moved this to In progress", time="2h ago",
                         icon=cui.Icon.ARROW_RIGHT, tone=cui.Tone.WARNING)
        ui.timeline_item("Jonas linked a pull request", time="5h ago",
                         icon=cui.Icon.GIT_BRANCH, tone=cui.Tone.ACCENT,
                         description="Keep pending text across focus changes")
        ui.timeline_item("Priya set the priority to Urgent", time="Yesterday",
                         icon=cui.Icon.CIRCLE_ALERT, tone=cui.Tone.WARNING)
        ui.timeline_item("Issue created", time="Nov 2", icon=cui.Icon.PLUS, last=True)


def issue_menu(ui):
    ui.menu_item("Copy link", icon=cui.Icon.LINK, shortcut="Ctrl L")
    ui.menu_item("Duplicate", icon=cui.Icon.COPY)
    ui.menu_separator()
    ui.menu_item("Delete issue", icon=cui.Icon.TRASH_2, danger=True)


def detail_header(ui, state, issue):
    with ui.row(width=cui.Size.FILL, pad_x=20, pad_y=14, gap=6,
                align=cui.Align.CENTER):
        ui.text(issue.key, font=cui.MONO, size=12, color=TEXT_SECONDARY)
        ui.copy_button("copy", issue.key)
        ui.spacer()
        if ui.icon_button(cui.Icon.BELL, size=cui.ControlSize.SM,
                          tooltip="Unsubscribe" if state.subscribed else "Subscribe"):
            state.subscribed = not state.subscribed
        ui.menu("More", icon=cui.Icon.ELLIPSIS, icon_only=True,
                variant=cui.ButtonVariant.GHOST,
                placement=cui.Placement.BOTTOM_END, body=issue_menu)


def comment_box(ui, state, in_sheet):
    ui.separator()
    with ui.row(width=cui.Size.FILL, pad=0 if in_sheet else 16, pad_top=16, gap=8,
                align=cui.Align.CENTER):
        result = ui.text_input("comment", value=state.comment,
                               placeholder="Leave a comment", width=cui.Size.FILL)
        state.comment = result.text
        ui.icon_button(cui.Icon.SEND, variant=cui.ButtonVariant.PRIMARY, tooltip="Send")


def detail(ui, state, in_sheet):
    issue = ISSUES[state.selected]
    with ui.column(width=cui.Size.FILL if in_sheet else cui.Size.px(380),
                   height=cui.Size.FILL,
                   bg=TRANSPARENT if in_sheet else SURFACE):
        if not in_sheet:
            detail_header(ui, state, issue)
            ui.separator()
        with ui.scroll(id="detail", pad=0 if in_sheet else 20, gap=18, fade_edges=True):
            ui.text(issue.title, font=cui.DISPLAY, size=20, line_height=1.3)
            ui.text("Typing quickly into a focused field sometimes loses the final keystroke "
                    "when the frame that receives it also changes focus. Repro: type and press "
                    "Tab in the same frame.", color=TEXT_SECONDARY)
            detail_properties(ui, issue)
            detail_activity(ui)
        comment_box(ui, state, in_sheet)


def frame(ui, state):
    if ui.shortcut(cui.Mod.PRIMARY, cui.Key.KEY_K):
        state.palette = True
    vw = ui.context.size[0]
    state.panes = 1 if vw < 760 else 2 if vw < 1200 else 3
    if state.panes > 1:
        state.drawer = False
    if state.panes == 3:
        state.sheet = False

    with ui.row(width=cui.Size.FILL, height=cui.Size.FILL, align=cui.Align.STRETCH,
                bg=BACKGROUND):
        if state.panes > 1:
            sidebar(ui, state, False)
            ui.separator()
        issue_list(ui, state)
        if state.panes == 3:
            ui.separator()
            detail(ui, state, False)

    drawer_open = ui.sheet("Orbit", open=state.drawer, side=cui.Side.LEFT, size=280,
                           body=lambda sheet: sidebar(sheet, state, True))
    state.drawer = state.drawer and drawer_open
    sheet_open = ui.sheet(ISSUES[state.selected].key, open=state.sheet,
                          size=vw if state.panes == 1 else 420,
                          body=lambda sheet: detail(sheet, state, True))
    state.sheet = state.sheet and sheet_open

    chosen, state.palette = ui.command_palette(COMMANDS, open=state.palette)
    if chosen >= 0:
        ui.toast(COMMANDS[chosen].title, tone=cui.Tone.SUCCESS)


def main():
    parser = argparse.ArgumentParser(description="Run a PYCUI example.")
    parser.add_argument(
        "--shot", metavar="PNG",
        help="render offscreen to this PNG instead of opening a window",
    )
    parser.add_argument(
        "--frames", type=int, default=3,
        help="frames rendered before the screenshot (default: 3)",
    )
    parser.add_argument("--dark", action="store_true", help="force the dark theme")
    parser.add_argument("--light", action="store_true", help="force the light theme")
    args = parser.parse_args()

    # Orbit is dark unless --light is given; --dark wins if both are passed.
    theme = (
        cui.ThemeMode.LIGHT
        if args.light and not args.dark
        else cui.ThemeMode.DARK
    )
    state = State()

    if args.shot:
        path = Path(args.shot)
        path.parent.mkdir(parents=True, exist_ok=True)
        context = cui.Context.create(
            renderer=cui.SoftwareRenderer(),
            theme=theme,
            accent=cui.Accent.NEUTRAL,
        )
        context.set_viewport(1440, 900, 1.0)
        ui = cui.UI(context)
        for _ in range(args.frames):
            context.begin_frame()
            frame(ui, state)
            context.end_frame()
        context.screenshot(str(path))
        print(f"{context.draw_data()} -> {path}")
        return

    cui.App().run(
        lambda ui: frame(ui, state),
        title="Orbit",
        width=1440,
        height=900,
        theme=theme,
        accent=cui.Accent.NEUTRAL,
    )


if __name__ == "__main__":
    main()
