"""Muse, an assistant chat built with CUI.

    python examples/assistant.py
    python examples/assistant.py --shot dev/out/assistant.png

Reasoning, a tool call, an agent plan, sources, citations and a composer.  The
workspace panel closes below 1180 points and the chat list becomes a drawer
below 760.

Binding gaps: the composer cannot take models or return the removed attachment
index, so the header model picker is the only model control and attachment
chips cannot be removed from Python state.  ``context_meter`` has no parts for
its hover breakdown, and ``response_actions`` cannot read or write a vote, so
only regenerate and share are handled.
"""

import argparse
from collections import namedtuple
from pathlib import Path

import cui

BACKGROUND = cui.Color.token(cui.Token.BACKGROUND)
SURFACE = cui.Color.token(cui.Token.SURFACE)
SURFACE_MUTED = cui.Color.token(cui.Token.SURFACE_MUTED)
TEXT_SECONDARY = cui.Color.token(cui.Token.TEXT_SECONDARY)
TEXT_MUTED = cui.Color.token(cui.Token.TEXT_MUTED)
ACCENT = cui.Color.token(cui.Token.ACCENT)
ACCENT_FOREGROUND = cui.Color.token(cui.Token.ACCENT_FOREGROUND)
TRANSPARENT = cui.Color(0, 0, 0, 0)

TITLE = "Muse"
WIDTH = 1440
HEIGHT = 900
SIDEBAR_WIDTH = 264
WORKSPACE_WIDTH = 330
DRAWER_WIDTH = 300
NARROW_WIDTH = 760
WORKSPACE_MIN_WIDTH = 1180

# The live answer's timeline, in seconds since it started.  The default state
# has no start time and lands on the finished timeline at 99 seconds.
REASONING_END = 2.6
SEARCH_START = 1.2
SEARCH_END = 3.6
READING_START = 2.6
READING_END = 4.2
ANSWER_START = 3.6
CITATIONS_START = 6.5
ANSWER_END = 7.5
IDLE_ELAPSED = 99.0
SEARCH_DURATION = 1.4

MODELS = (
    cui.Model("Atlas", "Longer answers, reads files and code", "New", cui.ICON_LAYERS),
    cui.Model("Atlas Fast", "Short answers in about a second", None, cui.ICON_ZAP),
    cui.Model("Atlas Mini", "Runs on your own machine", None, cui.ICON_BOX),
)

SOURCES = (
    cui.Source(
        "Immediate mode GUIs and why they keep coming back",
        "https://fieldnotes.dev/immediate-mode",
        "Retained and immediate mode toolkits and the trade offs between them.",
    ),
    cui.Source(
        "Notes on subpixel text positioning",
        "https://glyphlab.io/notes/subpixel",
        "Shaping, hinting and subpixel positioning explained with examples.",
    ),
    cui.Source(
        "Spring physics for interface motion",
        "https://motionbook.dev/springs",
        "Why spring physics feel more natural than cubic beziers for interface motion.",
    ),
)

ANSWER = (
    "Mostly because they do very little per frame. The interface is rebuilt from your data each frame, laid out "
    "in one pass and drawn in a handful of batches, so there is no tree of widget objects to keep in sync.\n\n"
    "Text is the expensive part, which is why glyphs are rasterized once into an atlas and reused. And motion "
    "feels quick when it is driven by springs that respond to input at once, instead of fixed length curves."
)

CHAT_GROUPS = (
    (
        "Today",
        (
            "Why immediate mode feels fast",
            "Quarterly report summary",
            "Spring presets for menus",
        ),
    ),
    (
        "Previous 7 days",
        (
            "Gantt chart layout ideas",
            "Kanban drag and drop",
            "Color palette for charts",
            "Release notes draft",
        ),
    ),
)

SUGGESTIONS = (
    cui.PromptSuggestion(cui.ICON_CHART_BAR, "Compare with last quarter", "Revenue, churn and costs"),
    cui.PromptSuggestion(cui.ICON_LIST_CHECKS, "Turn this into a checklist", None),
)


WorkspaceFile = namedtuple("WorkspaceFile", "name size attached", defaults=(False,))


WORKSPACE_FILES = (
    WorkspaceFile("quarterly-report.pdf", "2.4 MB", attached=True),
    WorkspaceFile("metrics.csv", "86 KB", attached=True),
    WorkspaceFile("notes.md", "4 KB"),
)


class State:
    def __init__(self):
        self.chat = 0
        self.draft = "Now compare these numbers with last quarter."
        self.asked = ""
        self.model = 0
        self.started = -1.0  # when the live answer began; < 0 looks finished
        self.asked_once = False
        self.attachments = [file.name for file in WORKSPACE_FILES if file.attached]
        self.narrow = False
        self.drawer = False


def sidebar(ui, state, drawer):
    with ui.column(
        width=cui.Size.FILL if drawer else cui.Size.px(SIDEBAR_WIDTH),
        height=cui.Size.FILL,
        bg=TRANSPARENT if drawer else SURFACE_MUTED,
        pad=0 if drawer else 12,
        gap=2,
    ):
        with ui.row(gap=10, pad_x=6, pad_top=4, pad_bottom=10, align=cui.Align.CENTER):
            with ui.box(
                dir=cui.Dir.STACK,
                width=cui.Size.px(28),
                height=cui.Size.px(28),
                radius=9,
                bg=ACCENT,
                align=cui.Align.CENTER,
                justify=cui.Justify.CENTER,
            ):
                ui.text("M", font=cui.DISPLAY, size=16, color=ACCENT_FOREGROUND, line_height=1.0)
            ui.text("Muse", font=cui.MEDIUM, size=15, width=cui.Size.FILL, nowrap=True)
            if ui.icon_button(cui.ICON_SQUARE_PEN, size=cui.ControlSize.SM, tooltip="New chat"):
                state.asked_once = False
                state.started = -1.0
                state.draft = ""

        first = 0
        for group, (section, titles) in enumerate(CHAT_GROUPS):
            if group:
                with ui.box(height=cui.Size.px(10)):
                    pass
            ui.nav_section(section)
            for offset, title in enumerate(titles):
                index = first + offset
                if ui.nav_item(title, icon=cui.ICON_MESSAGE_SQUARE, selected=state.chat == index,
                               group="chats"):
                    state.chat = index
                    state.drawer = False
            first += len(titles)

        ui.spacer()

        with ui.card(pad=14, gap=8):
            with ui.row(gap=8, align=cui.Align.CENTER):
                ui.icon(cui.ICON_ZAP, 14, ACCENT)
                ui.text("Usage this month", font=cui.MEDIUM, size=13, width=cui.Size.FILL)
            ui.progress(0.42, height=6)
            ui.text("4,210 of 10,000 messages", size=12, color=TEXT_SECONDARY)

        with ui.box(height=cui.Size.px(6)):
            pass

        def menu_body(ui):
            ui.menu_item("Settings", icon=cui.ICON_SETTINGS)
            ui.menu_item("Keyboard shortcuts", icon=cui.ICON_KEYBOARD)
            ui.menu_separator()
            ui.menu_item("Log out", icon=cui.ICON_LOG_OUT)

        ui.user_menu("Mara Quinn", body=menu_body, detail="mara@muse.dev", status="online")


def answer_progress(ui, t, live):
    """Reasoning, search and reading activity while an answer is being written."""
    thinking = live and t < REASONING_END

    def reasoning_body(ui):
        ui.text(
            "This is about perceived speed. Two parts: how little work a frame does, and how fast input "
            "reaches the screen.",
            size=13.5,
            color=TEXT_SECONDARY,
        )
        ui.text(
            "Find sources on retained against immediate mode, text rendering cost and interface motion.",
            size=13.5,
            color=TEXT_SECONDARY,
        )

    ui.reasoning(
        "think",
        thinking=thinking,
        seconds=min(t, REASONING_END) if live else 6,
        body=reasoning_body,
    )

    if not live or t > SEARCH_START:
        status = cui.TaskStatus.RUNNING if live and t < SEARCH_END else cui.TaskStatus.DONE
        ui.tool_call(
            "search",
            "web_search",
            icon=cui.ICON_GLOBE,
            detail="immediate mode gui performance",
            status=status,
            seconds=SEARCH_DURATION if status == cui.TaskStatus.DONE else t - SEARCH_START,
            input='{"query": "immediate mode gui performance", "limit": 5}',
            output='{"results": 3, "took_ms": 1380}',
        )

    if live and READING_START < t < READING_END:
        ui.agent_status(
            "Reading 3 sources",
            status=cui.TaskStatus.RUNNING,
            seconds=t - READING_START,
        )


def answer_content(ui, state, t, live):
    """The answer text, then its citations, sources and response actions."""
    if not live or t > ANSWER_START:
        if live:
            ui.typewriter("answer", ANSWER, size=15, speed=140, caret=True)
        else:
            ui.text(ANSWER, size=15)

    if live and t <= CITATIONS_START:
        return

    with ui.row(gap=6, align=cui.Align.CENTER):
        for index, source in enumerate(SOURCES, start=1):
            ui.citation(index, [source])

    ui.source_list("sources", SOURCES)

    action = ui.response_actions("actions", copy_text=ANSWER)
    if action & cui.REGENERATE:
        state.started = ui.context.time
    if action & cui.SHARE:
        ui.toast("Link copied", tone=cui.Tone.SUCCESS)


def answer_block(ui, state, key, t, live):
    with ui.id(key):
        answer_progress(ui, t, live)
        answer_content(ui, state, t, live)


def conversation(ui, state):
    now = ui.context.time
    t = now - state.started if state.started >= 0 else IDLE_ELAPSED

    with ui.column(width=cui.Size.FILL, height=cui.Size.FILL):
        with ui.row(
            width=cui.Size.FILL,
            pad_x=12 if state.narrow else 20,
            pad_y=12,
            gap=6 if state.narrow else 10,
            align=cui.Align.CENTER,
        ):
            if state.narrow and ui.icon_button(cui.ICON_MENU, tooltip="Chats"):
                state.drawer = True
            _, state.model = ui.model_picker(
                "model", MODELS, state.model, ghost=True, placement=cui.Placement.BOTTOM_START
            )
            ui.spacer()
            ui.context_meter("ctx", 113400, 200000)
            if state.narrow:
                ui.icon_button(cui.ICON_SHARE_2, tooltip="Share")
            else:
                ui.button("Share", icon=cui.ICON_SHARE_2, variant=cui.ButtonVariant.OUTLINE,
                          size=cui.ControlSize.SM)

        ui.separator()

        with ui.scroll(id="chat", width=cui.Size.FILL, height=cui.Size.FILL, fade_edges=True):
            with ui.row(
                width=cui.Size.FILL,
                justify=cui.Justify.CENTER,
                pad_x=12 if state.narrow else 24,
                pad_y=16 if state.narrow else 24,
            ):
                with ui.column(width=cui.Size.FILL, max_width=760, gap=14):
                    ui.chat_message(
                        "Why do immediate mode toolkits feel so fast? Cite a few sources.", mine=True
                    )
                    answer_block(ui, state, "first", t, False)
                    if state.asked_once:
                        ui.gap(12)
                        ui.chat_message(state.asked, mine=True)
                        answer_block(ui, state, "second", t, True)

        busy = state.asked_once and t < ANSWER_END
        with ui.row(
            width=cui.Size.FILL,
            justify=cui.Justify.CENTER,
            pad_x=12 if state.narrow else 24,
            pad_bottom=12 if state.narrow else 20,
        ):
            with ui.column(width=cui.Size.FILL, max_width=760, gap=8):
                typed = ui.chat_composer(
                    "composer",
                    state.draft,
                    placeholder="Ask a follow up",
                    busy=busy,
                    attachments=state.attachments,
                    attachment_count=len(state.attachments),
                )
                state.draft = typed.text
                if typed.flags & cui.SEND:
                    state.asked = state.draft
                    state.draft = ""
                    state.asked_once = True
                    state.started = ui.context.time
                if typed.flags & cui.STOP:
                    state.started = ui.context.time - IDLE_ELAPSED
                if typed.flags & cui.ATTACH:
                    ui.toast("Drop files on the window to attach them")
                ui.text(
                    "Answers can be wrong. Each one links the sources it used.",
                    size=12,
                    color=TEXT_MUTED,
                    align=cui.TextAlign.CENTER,
                    width=cui.Size.FILL,
                )

        if busy:
            ui.context.request_redraw()


def plan_status(t, start, end):
    if t > end:
        return cui.TaskStatus.DONE
    if t > start:
        return cui.TaskStatus.RUNNING
    return cui.TaskStatus.PENDING


def plan_steps(t):
    return (
        cui.PlanStep(
            "Search for sources",
            "3 results",
            cui.TaskStatus.DONE if t > SEARCH_END else cui.TaskStatus.RUNNING,
        ),
        cui.PlanStep(
            "Read the sources",
            "3 of 3" if t > READING_END else "Reading",
            plan_status(t, READING_START, READING_END),
        ),
        cui.PlanStep(
            "Write the answer",
            None,
            plan_status(t, ANSWER_START, ANSWER_END),
        ),
        cui.PlanStep(
            "Check the citations",
            None,
            cui.TaskStatus.DONE if t > ANSWER_END else cui.TaskStatus.PENDING,
        ),
    )


def side_panel(ui, state):
    now = ui.context.time
    t = now - state.started if state.asked_once and state.started >= 0 else IDLE_ELAPSED

    with ui.column(width=cui.Size.px(WORKSPACE_WIDTH), height=cui.Size.FILL, bg=SURFACE, pad=20, gap=16):
        ui.text("Workspace", font=cui.MEDIUM, size=15)
        ui.agent_plan("plan", plan_steps(t), title="Plan")

        ui.label("Files")
        with ui.column(gap=6, width=cui.Size.FILL):
            for index, file in enumerate(WORKSPACE_FILES):
                with ui.id(index):
                    with ui.row(gap=10, align=cui.Align.CENTER, width=cui.Size.FILL, pad=8,
                                radius=12, bg=SURFACE_MUTED):
                        ui.icon(cui.ICON_FILE_TEXT, 16, TEXT_SECONDARY)
                        ui.text(file.name, size=13, width=cui.Size.FILL, nowrap=True)
                        ui.text(file.size, size=12, color=TEXT_MUTED)

        ui.label("Try asking")
        pick = ui.prompt_suggestions("sugg", SUGGESTIONS, columns=1)
        if pick >= 0:
            state.draft = SUGGESTIONS[pick].title


def frame(ui, state):
    width = ui.context.size[0]
    state.narrow = width < NARROW_WIDTH
    if not state.narrow:
        state.drawer = False

    with ui.row(width=cui.Size.FILL, height=cui.Size.FILL, align=cui.Align.STRETCH, bg=BACKGROUND):
        if not state.narrow:
            sidebar(ui, state, False)
            ui.separator()
        conversation(ui, state)
        if width >= WORKSPACE_MIN_WIDTH:
            ui.separator()
            side_panel(ui, state)

    def drawer_body(ui):
        sidebar(ui, state, True)

    still_open = ui.sheet("Muse", open=state.drawer, side=cui.Side.LEFT, size=DRAWER_WIDTH,
                          body=drawer_body)
    state.drawer = state.drawer and still_open


def parse_args():
    parser = argparse.ArgumentParser(description="Muse, a chat assistant built with CUI.")
    parser.add_argument("--shot", metavar="PNG", help="render offscreen to this PNG instead of opening a window")
    parser.add_argument("--frames", type=int, default=3, help="frames rendered before the screenshot (default: 3)")
    parser.add_argument("--dark", action="store_true", help="force the dark theme")
    parser.add_argument("--light", action="store_true", help="force the light theme")
    return parser.parse_args()


def main():
    args = parse_args()
    if args.dark:
        theme = cui.ThemeMode.DARK
    elif args.light:
        theme = cui.ThemeMode.LIGHT
    else:
        theme = cui.ThemeMode.DARK

    state = State()
    if args.shot:
        path = Path(args.shot)
        path.parent.mkdir(parents=True, exist_ok=True)
        renderer = cui.SoftwareRenderer()
        context = cui.Context.create(renderer=renderer, theme=theme, accent=cui.Accent.NEUTRAL)
        context.set_viewport(WIDTH, HEIGHT, 1.0)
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
        title=TITLE,
        width=WIDTH,
        height=HEIGHT,
        theme=theme,
        accent=cui.Accent.NEUTRAL,
    )


if __name__ == "__main__":
    main()
