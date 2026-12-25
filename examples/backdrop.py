"""Window backdrops, ported from CUI's ``examples/backdrop.c``.

    python examples/backdrop.py
    python examples/backdrop.py --shot dev/out/backdrop.png

Press 1-7 or click a button to switch between the platform's window, sidebar
and popover materials, a blur that follows focus or stays, a translucent
background and the plain opaque window.  ``CUI_BACKDROP=...`` picks one at
startup and ``CUI_CUSTOM_TITLE_BAR=1`` starts with the app-drawn title bar.
"""

from __future__ import annotations

import os

import cui

from _common import parse_args, run


_NAMES = {
    cui.WindowBackdrop.WINDOW: "Window",
    cui.WindowBackdrop.SIDEBAR: "Sidebar",
    cui.WindowBackdrop.POPOVER: "Popover",
    cui.WindowBackdrop.BLUR: "Blur",
    cui.WindowBackdrop.BLUR_ALWAYS: "Blur (always)",
    cui.WindowBackdrop.TRANSLUCENT: "Translucent",
    cui.WindowBackdrop.NONE: "Opaque",
}

_ENV = {
    "window": cui.WindowBackdrop.WINDOW,
    "mica": cui.WindowBackdrop.WINDOW,
    "sidebar": cui.WindowBackdrop.SIDEBAR,
    "mica-alt": cui.WindowBackdrop.SIDEBAR,
    "popover": cui.WindowBackdrop.POPOVER,
    "acrylic": cui.WindowBackdrop.POPOVER,
    "blur": cui.WindowBackdrop.BLUR,
    "blur-always": cui.WindowBackdrop.BLUR_ALWAYS,
    "acrylic-legacy": cui.WindowBackdrop.BLUR_ALWAYS,
    "translucent": cui.WindowBackdrop.TRANSLUCENT,
    "transparent": cui.WindowBackdrop.TRANSLUCENT,
    "none": cui.WindowBackdrop.NONE,
}


class State:
    def __init__(self) -> None:
        self.requested = _ENV.get(os.environ.get("CUI_BACKDROP", "window"), cui.WindowBackdrop.WINDOW)
        self.app: cui.App | None = None
        self.opacity = 191
        self.caption_unavailable = False

    @property
    def current(self) -> int:
        return self.app.backdrop if self.app is not None else self.requested

    @property
    def custom(self) -> bool:
        return bool(self.app is not None and self.app.custom_title_bar)

    @property
    def win32(self) -> bool:
        return self.app is not None and self.app.backend == "win32"


def _mode(state: State, mode: int) -> int:
    return cui.ButtonVariant.PRIMARY if state.current == mode else cui.ButtonVariant.DEFAULT


def frame(ui: cui.UI, state: State) -> None:
    app = state.app
    current = state.current
    custom = state.custom
    dark = ui.get_theme_mode() == cui.ThemeMode.DARK
    toggle_theme = ui.key_pressed(cui.Key.KEY_D)
    toggle_caption = state.win32 and ui.key_pressed(cui.Key.KEY_T)
    next_mode = -1
    keys = {
        cui.Key.KEY_1: cui.WindowBackdrop.WINDOW,
        cui.Key.KEY_2: cui.WindowBackdrop.SIDEBAR,
        cui.Key.KEY_3: cui.WindowBackdrop.POPOVER,
        cui.Key.KEY_4: cui.WindowBackdrop.TRANSLUCENT,
        cui.Key.KEY_5: cui.WindowBackdrop.NONE,
        cui.Key.KEY_6: cui.WindowBackdrop.BLUR_ALWAYS,
        cui.Key.KEY_7: cui.WindowBackdrop.BLUR,
    }
    for key, mode in keys.items():
        if ui.key_pressed(key):
            next_mode = mode

    # The app's own bar takes the place of the system title bar at the top.
    if custom:
        with ui.title_bar("title", title="CUI backdrop"):
            pass

    with ui.column(pad=24, gap=12, width=cui.Size.FILL):
        ui.heading("Window backdrop", level=2)
        ui.secondary("The platform material shows through the window's background.")
        with ui.row(gap=8):
            for label, mode in (
                ("Window", cui.WindowBackdrop.WINDOW),
                ("Sidebar", cui.WindowBackdrop.SIDEBAR),
                ("Popover", cui.WindowBackdrop.POPOVER),
            ):
                if ui.button(label, variant=_mode(state, mode)):
                    next_mode = mode
        with ui.row(gap=8):
            for label, mode in (
                ("Blur", cui.WindowBackdrop.BLUR),
                ("Blur (always)", cui.WindowBackdrop.BLUR_ALWAYS),
                ("Translucent", cui.WindowBackdrop.TRANSLUCENT),
            ):
                if ui.button(label, variant=_mode(state, mode)):
                    next_mode = mode
        with ui.row(gap=8):
            if ui.button("Opaque", variant=_mode(state, cui.WindowBackdrop.NONE)):
                next_mode = cui.WindowBackdrop.NONE
            if ui.button("Dark theme", selected=dark, tooltip="Toggle light or dark theme", shortcut="D"):
                toggle_theme = True
            if state.win32 and ui.button(
                "Custom title bar", selected=custom, tooltip="Toggle native or custom title bar", shortcut="T"
            ):
                toggle_caption = True
        ui.text(f"Current: {_NAMES.get(current, 'Opaque')} (press 1-7)")
        if state.caption_unavailable:
            ui.secondary("The native title bar is unavailable in this mode.")
        if state.requested != current:
            ui.text(f"Requested: {_NAMES.get(state.requested, 'Opaque')} (not active)")
        if current == cui.WindowBackdrop.TRANSLUCENT:
            state.opacity = ui.slider("Opacity", value=float(state.opacity), minimum=0.0, maximum=255.0, format="%.0f")
            if app is not None:
                app.backdrop_opacity = int(state.opacity)
        if not custom and current in (cui.WindowBackdrop.TRANSLUCENT, cui.WindowBackdrop.BLUR_ALWAYS):
            ui.secondary("Alt+F4 closes the window, including when a fallback has no system title bar.")

    if toggle_theme:
        if app is not None:
            app.follow_system_theme(False)
        ui.set_theme(cui.ThemeMode.LIGHT if dark else cui.ThemeMode.DARK)
    if next_mode >= 0:
        state.requested = next_mode
        if app is not None:
            app.set_backdrop(next_mode)
        state.caption_unavailable = False
    if toggle_caption and app is not None:
        state.caption_unavailable = not app.set_custom_title_bar(not custom)
        if state.caption_unavailable:
            ui.context.request_redraw()


def main(argv: list[str] | None = None) -> int:
    args = parse_args(argv)
    state = State()
    title = "CUI backdrop"
    if args.shot:
        return run(frame, state, title=title, width=540, height=420, argv=argv)

    custom = os.environ.get("CUI_CUSTOM_TITLE_BAR") == "1"
    theme = cui.ThemeMode.DARK if args.dark else cui.ThemeMode.LIGHT
    app = cui.App().create(
        title=title,
        width=540,
        height=420,
        theme=theme,
        follow_system_theme=not (args.dark or args.light),
        custom_title_bar=custom,
        backdrop=state.requested,
        backdrop_opacity=191,
    )
    state.app = app
    try:
        ui = cui.UI(app.context)
        while app.frame():
            frame(ui, state)
    finally:
        app.close()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
