"""Window backdrops, ported from CUI's ``examples/backdrop.c``.

    python examples/backdrop.py
    python examples/backdrop.py --shot dev/out/backdrop.png

Press 1-7 or click a button to switch between the platform's window, sidebar
and popover materials, a blur that follows focus or stays, a translucent
background and the plain opaque window.  ``CUI_BACKDROP=...`` picks one at
startup and ``CUI_CUSTOM_TITLE_BAR=1`` starts with the app-drawn title bar.

``--shot`` renders the UI offscreen, without a window or platform material.
"""

import argparse
import os
from pathlib import Path

import cui

WIDTH = 540
HEIGHT = 420
OPACITY = 191

# The materials in button order.
MATERIALS = (
    (cui.WindowBackdrop.WINDOW, "Window"),
    (cui.WindowBackdrop.SIDEBAR, "Sidebar"),
    (cui.WindowBackdrop.POPOVER, "Popover"),
    (cui.WindowBackdrop.BLUR, "Blur"),
    (cui.WindowBackdrop.BLUR_ALWAYS, "Blur (always)"),
    (cui.WindowBackdrop.TRANSLUCENT, "Translucent"),
    (cui.WindowBackdrop.NONE, "Opaque"),
)
NAMES = dict(MATERIALS)

MATERIAL_ROWS = (
    (cui.WindowBackdrop.WINDOW, cui.WindowBackdrop.SIDEBAR, cui.WindowBackdrop.POPOVER),
    (cui.WindowBackdrop.BLUR, cui.WindowBackdrop.BLUR_ALWAYS, cui.WindowBackdrop.TRANSLUCENT),
)

# CUI_BACKDROP names, including the Windows platform names.
ENV_MATERIALS = {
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

HOTKEYS = {
    cui.Key.KEY_1: cui.WindowBackdrop.WINDOW,
    cui.Key.KEY_2: cui.WindowBackdrop.SIDEBAR,
    cui.Key.KEY_3: cui.WindowBackdrop.POPOVER,
    cui.Key.KEY_4: cui.WindowBackdrop.TRANSLUCENT,
    cui.Key.KEY_5: cui.WindowBackdrop.NONE,
    cui.Key.KEY_6: cui.WindowBackdrop.BLUR_ALWAYS,
    cui.Key.KEY_7: cui.WindowBackdrop.BLUR,
}


class State:
    def __init__(self):
        self.requested = ENV_MATERIALS.get(os.environ.get("CUI_BACKDROP", "window"),
                                           cui.WindowBackdrop.WINDOW)
        self.app = None
        self.opacity = OPACITY
        self.caption_unavailable = False

    @property
    def current(self):
        return self.app.backdrop if self.app is not None else self.requested

    @property
    def custom(self):
        return self.app is not None and self.app.custom_title_bar

    @property
    def win32(self):
        return self.app is not None and self.app.backend == "win32"


def mode_variant(state, mode):
    return cui.ButtonVariant.PRIMARY if state.current == mode else cui.ButtonVariant.DEFAULT


def frame(ui, state):
    app = state.app
    current = state.current
    custom = state.custom
    dark = ui.get_theme_mode() == cui.ThemeMode.DARK
    toggle_theme = ui.key_pressed(cui.Key.KEY_D)
    toggle_caption = state.win32 and ui.key_pressed(cui.Key.KEY_T)
    next_mode = -1
    for key, mode in HOTKEYS.items():
        if ui.key_pressed(key):
            next_mode = mode

    # The app's own bar takes the place of the system title bar at the top.
    if custom:
        with ui.title_bar("title", title="CUI backdrop"):
            pass

    with ui.column(pad=24, gap=12, width=cui.Size.FILL):
        ui.heading("Window backdrop", level=2)
        ui.secondary("The platform material shows through the window's background.")
        for modes in MATERIAL_ROWS:
            with ui.row(gap=8):
                for mode in modes:
                    if ui.button(NAMES[mode], variant=mode_variant(state, mode)):
                        next_mode = mode
        with ui.row(gap=8):
            if ui.button(NAMES[cui.WindowBackdrop.NONE],
                         variant=mode_variant(state, cui.WindowBackdrop.NONE)):
                next_mode = cui.WindowBackdrop.NONE
            if ui.button("Dark theme", selected=dark, tooltip="Toggle light or dark theme", shortcut="D"):
                toggle_theme = True
            if state.win32 and ui.button(
                "Custom title bar", selected=custom, tooltip="Toggle native or custom title bar", shortcut="T"
            ):
                toggle_caption = True
        ui.text(f"Current: {NAMES[current]} (press 1-7)")
        if state.caption_unavailable:
            ui.secondary("The native title bar is unavailable in this mode.")
        if state.requested != current:
            ui.text(f"Requested: {NAMES[state.requested]} (not active)")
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


def parse_args(argv=None):
    parser = argparse.ArgumentParser(description="Run the window backdrop example.")
    parser.add_argument("--shot", metavar="PNG",
                        help="render offscreen to this PNG instead of opening a window")
    parser.add_argument("--frames", type=int, default=3,
                        help="frames rendered before the screenshot (default: 3)")
    parser.add_argument("--dark", action="store_true", help="force the dark theme")
    parser.add_argument("--light", action="store_true", help="force the light theme")
    return parser.parse_args(argv)


def render_shot(state, args, theme):
    path = Path(args.shot)
    path.parent.mkdir(parents=True, exist_ok=True)
    context = cui.Context.create(renderer=cui.SoftwareRenderer(), theme=theme,
                                 accent=cui.Accent.NEUTRAL)
    context.set_viewport(WIDTH, HEIGHT, 1.0)
    ui = cui.UI(context)
    for _ in range(args.frames):
        context.begin_frame()
        frame(ui, state)
        context.end_frame()
    context.screenshot(str(path))
    print(f"{context.draw_data()} -> {path}")
    return 0


def run_window(state, args, theme):
    app = cui.App().create(
        title="CUI backdrop",
        width=WIDTH,
        height=HEIGHT,
        theme=theme,
        follow_system_theme=not (args.dark or args.light),
        custom_title_bar=os.environ.get("CUI_CUSTOM_TITLE_BAR") == "1",
        backdrop=state.requested,
        backdrop_opacity=state.opacity,
    )
    state.app = app
    ui = cui.UI(app.context)
    while app.frame():
        frame(ui, state)
    app.close()
    return 0


def main(argv=None):
    args = parse_args(argv)
    theme = cui.ThemeMode.DARK if args.dark else cui.ThemeMode.LIGHT
    state = State()
    if args.shot:
        return render_shot(state, args, theme)
    return run_window(state, args, theme)


if __name__ == "__main__":
    main()
