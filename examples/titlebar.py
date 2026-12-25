"""A window with its own title bar, ported from CUI's ``examples/titlebar.c``.

    python examples/titlebar.py
    python examples/titlebar.py --shot dev/out/titlebar.png
    python examples/titlebar.py --system-frame --fixed-size --software

``cui_title_bar`` lets the app draw the window's title bar: a sidebar reaches up
into it with a segment of its own, and the main segment holds navigation, a
search field, actions and the window buttons.  ``--system-frame`` keeps the
system title bar (the same bars show without window buttons).
"""

import argparse
import sys
from pathlib import Path

import cui

PAGES = (
    ("Home", cui.Icon.HOUSE),
    ("Inbox", cui.Icon.INBOX),
    ("Starred", cui.Icon.STAR),
)


class State:
    def __init__(self):
        self.query = ""
        self.page = 0
        self.sidebar = True
        self.own_frame = False


def sidebar_button(ui, state):
    if ui.icon_button(
        cui.Icon.PANEL_LEFT,
        size=cui.ControlSize.SM,
        tooltip="Hide sidebar" if state.sidebar else "Show sidebar",
    ):
        state.sidebar = not state.sidebar


def sidebar(ui, state):
    with ui.column(width=cui.Size.px(220), height=cui.Size.FILL,
                   bg=cui.Color.token(cui.Token.SURFACE_MUTED)):
        with ui.title_bar(
            "side",
            icon=cui.Icon.SQUARE_TERMINAL,
            title="Workspace",
            no_window_buttons=True,
            no_border=True,
        ):
            ui.spacer()
            sidebar_button(ui, state)
        with ui.column(pad=8, gap=2):
            for index, (page, icon) in enumerate(PAGES):
                if ui.nav_item(page, icon=icon, selected=state.page == index):
                    state.page = index
    ui.separator()


def frame(ui, state):
    with ui.row(width=cui.Size.FILL, height=cui.Size.FILL):
        if state.sidebar:
            sidebar(ui, state)
        with ui.column(width=cui.Size.FILL, height=cui.Size.FILL):
            # The icon and title move into the sidebar's segment while it is open.
            with ui.title_bar(
                "title",
                icon=None if state.sidebar else cui.Icon.SQUARE_TERMINAL,
                title=None if state.sidebar else "Workspace",
            ):
                if not state.sidebar:
                    sidebar_button(ui, state)
                if ui.icon_button(
                    cui.Icon.ARROW_LEFT, size=cui.ControlSize.SM, tooltip="Back", disabled=state.page == 0
                ):
                    state.page -= 1
                if ui.icon_button(
                    cui.Icon.ARROW_RIGHT, size=cui.ControlSize.SM, tooltip="Forward",
                    disabled=state.page == len(PAGES) - 1
                ):
                    state.page += 1
                ui.spacer()
                state.query = ui.search(
                    "find",
                    value=state.query,
                    placeholder="Search",
                    size=cui.ControlSize.SM,
                    width=cui.Size.px(280),
                ).text
                ui.spacer()
                dark = ui.get_theme_mode() == cui.ThemeMode.DARK
                if ui.icon_button(
                    cui.Icon.SUN if dark else cui.Icon.MOON,
                    size=cui.ControlSize.SM,
                    tooltip="Switch theme",
                ):
                    ui.set_theme(cui.ThemeMode.LIGHT if dark else cui.ThemeMode.DARK)
            with ui.column(pad=24, gap=8):
                ui.text(PAGES[state.page][0], size=22.0, font=cui.MEDIUM)
                hint = (
                    "Drag the empty part of either title bar segment to move the window."
                    if state.own_frame
                    else "The system draws the title bar here, and these bars show without window buttons."
                )
                ui.text(state.query or hint, color=cui.Color.token(cui.Token.TEXT_MUTED))


def parse_args():
    parser = argparse.ArgumentParser(description="Run a PYCUI window with its own title bar.")
    parser.add_argument("--shot", metavar="PNG", help="render offscreen to this PNG instead of opening a window")
    parser.add_argument("--frames", type=int, default=3, help="frames rendered before the screenshot (default: 3)")
    theme = parser.add_mutually_exclusive_group()
    theme.add_argument("--dark", action="store_true", help="force the dark theme")
    theme.add_argument("--light", action="store_true", help="force the light theme")
    parser.add_argument("--system-frame", action="store_true", help="keep the system title bar")
    parser.add_argument("--fixed-size", action="store_true", help="disable resizing")
    parser.add_argument("--software", action="store_true", help="use the software renderer")
    return parser.parse_args()


def main():
    args = parse_args()
    theme = cui.ThemeMode.DARK if args.dark else cui.ThemeMode.LIGHT
    state = State()
    state.own_frame = sys.platform == "win32" and not args.system_frame

    if not args.shot:
        cui.App().run(
            lambda ui: frame(ui, state),
            title="Title bar",
            width=960,
            height=520,
            min_width=640,
            theme=theme,
            custom_title_bar=not args.system_frame,
            fixed_size=args.fixed_size,
            renderer=cui.RendererKind.SOFTWARE if args.software else cui.RendererKind.AUTO,
        )
        return

    path = Path(args.shot)
    path.parent.mkdir(parents=True, exist_ok=True)
    context = cui.Context.create(renderer=cui.SoftwareRenderer(), theme=theme)
    context.set_viewport(960, 520, 1.0)
    ui = cui.UI(context)
    for _ in range(args.frames):
        context.begin_frame()
        frame(ui, state)
        context.end_frame()
    context.screenshot(str(path))
    print(f"{context.draw_data()} -> {path}")


if __name__ == "__main__":
    main()
