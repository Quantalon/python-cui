"""A complete CUI screen in Python: render it offscreen to a PNG.

    python examples/components.py
    python examples/components.py out.png --dark
    python examples/components.py out.png --light --frames 5

It shows the shape of a PYCUI app: state in a plain class, one ``frame(ui)``
function built from the ``with``-style containers, and the CUI widgets doing
the drawing.
"""

import argparse
from pathlib import Path

import cui


class State:
    def __init__(self):
        self.notify = True
        self.name = "Maya Okafor"
        self.fruit = 1
        self.tab = 0


def frame(ui, state):
    with ui.column(pad=24, gap=14, width=cui.Size.FILL, height=cui.Size.FILL):
        ui.heading("Account settings", level=2)
        ui.secondary("Manage your profile, notifications and billing.")

        with ui.row(gap=8):
            if ui.button("Save changes", variant=cui.ButtonVariant.PRIMARY, icon=cui.Icon.CHECK):
                ui.toast("Saved", tone=cui.Tone.SUCCESS)
            ui.button("Cancel")
            ui.button("Delete", variant=cui.ButtonVariant.DANGER, icon=cui.Icon.TRASH_2)

        with ui.row(gap=8):
            ui.badge("Active", tone=cui.Tone.SUCCESS, dot=True)
            ui.badge("Pending", tone=cui.Tone.WARNING)
            ui.badge("Failed", tone=cui.Tone.DANGER)

        with ui.card(gap=12):
            ui.label("Profile")
            state.name = ui.text_input("name", value=state.name, label="Name",
                                       placeholder="Your name").text
            state.fruit = ui.select("fruit", ["Apple", "Banana", "Cherry"],
                                    index=state.fruit, label="Favourite fruit")
            state.notify = ui.switch("Notifications", value=state.notify)

        state.tab = ui.tabs("tabs", ["Overview", "Activity", "Settings"], index=state.tab)


def main():
    parser = argparse.ArgumentParser(description="Render a PYCUI account-settings screen to a PNG.")
    parser.add_argument("output", nargs="?", default="components.png", metavar="PNG",
                        help="output PNG file (default: components.png)")
    parser.add_argument("--frames", type=int, default=3, help="frames rendered before the screenshot (default: 3)")
    theme = parser.add_mutually_exclusive_group()
    theme.add_argument("--dark", action="store_true", help="use the dark theme")
    theme.add_argument("--light", action="store_true", help="use the light theme (default)")
    args = parser.parse_args()

    path = Path(args.output)
    path.parent.mkdir(parents=True, exist_ok=True)
    context = cui.Context.create(
        renderer=cui.SoftwareRenderer(),
        theme=cui.ThemeMode.DARK if args.dark else cui.ThemeMode.LIGHT,
    )
    context.set_viewport(560, 520, 1.0)
    ui = cui.UI(context)
    state = State()
    for _ in range(args.frames):
        context.begin_frame()
        frame(ui, state)
        context.end_frame()
    context.screenshot(str(path))
    print(f"{context.draw_data()} -> {path}")


if __name__ == "__main__":
    main()
