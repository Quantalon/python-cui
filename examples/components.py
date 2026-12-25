"""A complete CUI screen in Python: render it offscreen to a PNG.

    python examples/components.py out.png [--dark]

It shows the shape of a PYCUI app: state in a plain class, one ``frame(ui)``
function built from the ``with``-style containers, and the CUI widgets doing
the drawing.
"""

import sys

import cui

from _common import run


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


if __name__ == "__main__":
    path = sys.argv[1] if len(sys.argv) > 1 else "components.png"
    raise SystemExit(run(frame, State(), title="Components", width=560, height=520,
                         argv=["--shot", path, *sys.argv[2:]]))
