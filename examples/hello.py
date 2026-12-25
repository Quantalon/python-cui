"""The smallest PYCUI app, ported from CUI's ``examples/hello.c``.

    python examples/hello.py
    python examples/hello.py --shot hello.png
    python examples/hello.py --shot hello.png --dark --frames 5

A column, a heading, a switch and a button: the state is a plain dict and the
frame function reads and writes it.
"""

import argparse
from pathlib import Path

import cui


def parse_args():
    parser = argparse.ArgumentParser(description="Run the smallest PYCUI app.")
    parser.add_argument("--shot", metavar="PNG", help="render offscreen to this PNG instead of opening a window")
    parser.add_argument("--frames", type=int, default=3, help="frames rendered before the screenshot (default: 3)")
    theme = parser.add_mutually_exclusive_group()
    theme.add_argument("--dark", action="store_true", help="force the dark theme")
    theme.add_argument("--light", action="store_true", help="force the light theme")
    return parser.parse_args()


def frame(ui, state):
    with ui.column(pad=32, gap=16, width=cui.Size.FILL):
        ui.heading("Hello, CUI", level=2)
        ui.secondary("A native window, a few components and no dependencies.")
        state["notifications"] = ui.switch("Notifications", value=state["notifications"])
        with ui.row(gap=8):
            if ui.button("Click me", variant=cui.ButtonVariant.PRIMARY):
                state["clicks"] += 1
            ui.text(f"Clicked {state['clicks']} times")


def main():
    args = parse_args()
    theme = cui.ThemeMode.DARK if args.dark else cui.ThemeMode.LIGHT
    state = {"notifications": True, "clicks": 0}

    if not args.shot:
        cui.App().run(lambda ui: frame(ui, state), title="Hello", width=420, height=300, theme=theme)
        return

    path = Path(args.shot)
    path.parent.mkdir(parents=True, exist_ok=True)
    context = cui.Context.create(renderer=cui.SoftwareRenderer(), theme=theme)
    context.set_viewport(420, 300, 1.0)
    ui = cui.UI(context)
    for _ in range(args.frames):
        context.begin_frame()
        frame(ui, state)
        context.end_frame()
    context.screenshot(str(path))
    print(f"{context.draw_data()} -> {path}")


if __name__ == "__main__":
    main()
