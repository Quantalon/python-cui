"""A window with its own title bar, ported from CUI's ``examples/titlebar.c``.

    python examples/titlebar.py
    python examples/titlebar.py --shot dev/out/titlebar.png
    python examples/titlebar.py --system-frame --fixed-size --software

``cui_title_bar`` lets the app draw the window's title bar: a sidebar reaches up
into it with a segment of its own, and the main segment holds navigation, a
search field, actions and the window buttons.  ``--system-frame`` keeps the
system title bar (the same bars show without window buttons).
"""

from __future__ import annotations

import sys

import cui

from _common import TEXT_MUTED, parse_args, run


PAGES = ("Home", "Inbox", "Starred")
PAGE_ICONS = (cui.Icon.HOUSE, cui.Icon.INBOX, cui.Icon.STAR)


class State:
    def __init__(self) -> None:
        self.query = ""
        self.page = 0
        self.sidebar = True
        self.own_frame = False


def sidebar_button(ui: cui.UI, state: State) -> None:
    if ui.icon_button(
        cui.Icon.PANEL_LEFT,
        size=cui.ControlSize.SM,
        tooltip="Hide sidebar" if state.sidebar else "Show sidebar",
    ):
        state.sidebar = not state.sidebar


def sidebar(ui: cui.UI, state: State) -> None:
    with ui.column(width=cui.Size.px(220), height=cui.Size.FILL, bg=cui.Color.token(cui.Token.SURFACE_MUTED)):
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
            for index, (page, icon) in enumerate(zip(PAGES, PAGE_ICONS)):
                if ui.nav_item(page, icon=icon, selected=state.page == index):
                    state.page = index
    ui.separator()


def frame(ui: cui.UI, state: State) -> None:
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
                    cui.Icon.ARROW_RIGHT, size=cui.ControlSize.SM, tooltip="Forward", disabled=state.page == 2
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
                ui.text(PAGES[state.page], size=22.0, font=cui.MEDIUM)
                hint = (
                    "Drag the empty part of either title bar segment to move the window."
                    if state.own_frame
                    else "The system draws the title bar here, and these bars show without window buttons."
                )
                ui.text(state.query or hint, color=TEXT_MUTED)


def main() -> int:
    argv = sys.argv[1:]
    system_frame = "--system-frame" in argv
    fixed_size = "--fixed-size" in argv
    software = "--software" in argv
    rest = [arg for arg in argv if arg not in ("--system-frame", "--fixed-size", "--software")]
    parse_args(rest)  # validate the shared --shot/--dark/--light/--frames options
    state = State()
    state.own_frame = sys.platform == "win32" and not system_frame
    return run(
        frame,
        state,
        title="Title bar",
        width=960,
        height=520,
        min_width=640,
        custom_title_bar=not system_frame,
        fixed_size=fixed_size,
        renderer=cui.RendererKind.SOFTWARE if software else cui.RendererKind.AUTO,
        argv=rest,
    )


if __name__ == "__main__":
    raise SystemExit(main())
