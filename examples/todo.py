"""A to-do list, ported from CUI's ``examples/todo.c``.

    python examples/todo.py
    python examples/todo.py --shot todo.png
    python examples/todo.py --shot todo.png --dark --frames 5

It shows the things most apps need: your own data as the state, a list that
grows, a filter, a confirmation dialog and saving to a file. The list is
loaded from and saved to ``todo.txt`` in the current directory.
"""

import argparse
from pathlib import Path

import cui


TASKS_FILE = Path("todo.txt")
FILTERS = ["All", "Open", "Done"]


class Task:
    def __init__(self, title, done=False):
        self.title = title
        self.done = done


class State:
    def __init__(self, path=TASKS_FILE):
        self.tasks = []
        self.draft = ""
        self.filter = 0  # 0 all, 1 open, 2 done
        self.confirm_clear = False
        self.path = path

    # -- persistence: one task a line, "x Buy milk" or "- Buy milk" --------

    def load(self):
        if not self.path.exists():
            return False
        self.tasks = [
            Task(line[2:], line.startswith("x"))
            for line in self.path.read_text(encoding="utf-8").splitlines()
            if len(line) >= 3
        ]
        return True

    def save(self):
        lines = (("x " if task.done else "- ") + task.title + "\n" for task in self.tasks)
        self.path.write_text("".join(lines), encoding="utf-8")

    def seed(self):
        self.tasks = [
            Task("Read the CUI tutorial"),
            Task("Port an example to Python"),
            Task("Ship it", done=True),
        ]

    # -- actions -----------------------------------------------------------

    def add_task(self):
        if not self.draft:
            return False
        self.tasks.append(Task(self.draft))
        self.draft = ""
        return True


def frame(ui, state):
    done = sum(task.done for task in state.tasks)
    changed = False

    with ui.column(width=cui.Size.FILL, height=cui.Size.FILL,
                   align=cui.Align.CENTER, bg=cui.Color.token(cui.Token.BACKGROUND)):
        with ui.column(width=cui.Size.FILL, max_width=560, height=cui.Size.FILL,
                       pad=24, gap=16):
            with ui.row(gap=12, align=cui.Align.END):
                ui.heading("To do", level=2)
                ui.spacer()
                ui.text(f"{len(state.tasks) - done} open, {done} done")

            # Add: Enter in the field or the button.
            with ui.row(gap=8):
                typed = ui.text_input("new-task", value=state.draft,
                                      placeholder="Add a task", width=cui.Size.FILL)
                state.draft = typed.text
                add = ui.button("Add", variant=cui.ButtonVariant.PRIMARY,
                                icon=cui.Icon.PLUS, disabled=not state.draft)
                if (typed.submitted or add) and state.add_task():
                    changed = True

            with ui.row(gap=8, align=cui.Align.CENTER):
                state.filter = ui.segmented("filter", FILTERS, index=state.filter)
                ui.spacer()
                if ui.button("Clear done", variant=cui.ButtonVariant.GHOST, disabled=done == 0):
                    state.confirm_clear = True

            # The list: each row gets an id scope, so two tasks may share a title.
            remove = None
            shown = 0
            with ui.scroll(id="tasks", width=cui.Size.FILL, height=cui.Size.FILL, gap=2):
                for index, task in enumerate(state.tasks):
                    if (state.filter == 1 and task.done) or (state.filter == 2 and not task.done):
                        continue
                    shown += 1
                    with ui.id(index):
                        with ui.row(gap=8, align=cui.Align.CENTER, width=cui.Size.FILL):
                            checked = ui.checkbox(task.title, value=task.done)
                            if checked != task.done:
                                task.done = checked
                                changed = True
                            ui.spacer()
                            if ui.icon_button(cui.Icon.X, tooltip="Delete",
                                              variant=cui.ButtonVariant.GHOST,
                                              size=cui.ControlSize.SM):
                                remove = index
                if not shown:
                    ui.empty_state(
                        "Nothing here" if state.tasks else "No tasks yet",
                        icon=cui.Icon.LIST_CHECKS,
                        description=("No task matches this filter." if state.tasks
                                     else "Type one above and press Enter."),
                    )
            if remove is not None:  # after the loop, so the rows stay in step with the list
                del state.tasks[remove]
                changed = True

    # A dialog is drawn while its bool is true; closing it sets the bool to false.
    def dialog_body(ui):
        def footer(ui):
            nonlocal changed
            if ui.button("Cancel"):
                state.confirm_clear = False
            if ui.button("Clear", variant=cui.ButtonVariant.DANGER):
                state.tasks = [task for task in state.tasks if not task.done]
                state.confirm_clear = False
                changed = True
                ui.toast("Finished tasks cleared")

        ui.dialog_footer(footer)

    state.confirm_clear = ui.dialog(
        "Clear finished tasks?",
        open=state.confirm_clear,
        description="They are removed from the list and from the file.",
        width=380,
        body=dialog_body,
    ) and state.confirm_clear

    if changed:
        state.save()


def parse_args():
    parser = argparse.ArgumentParser(description="Run a PYCUI to-do list saved to todo.txt.")
    parser.add_argument("--shot", metavar="PNG", help="render offscreen to this PNG instead of opening a window")
    parser.add_argument("--frames", type=int, default=3, help="frames rendered before the screenshot (default: 3)")
    theme = parser.add_mutually_exclusive_group()
    theme.add_argument("--dark", action="store_true", help="force the dark theme")
    theme.add_argument("--light", action="store_true", help="force the light theme")
    return parser.parse_args()


def main():
    args = parse_args()
    theme = cui.ThemeMode.DARK if args.dark else cui.ThemeMode.LIGHT
    state = State()
    if not state.load():
        state.seed()

    if not args.shot:
        cui.App().run(lambda ui: frame(ui, state), title="To do", width=520, height=640, theme=theme)
        return

    path = Path(args.shot)
    path.parent.mkdir(parents=True, exist_ok=True)
    context = cui.Context.create(renderer=cui.SoftwareRenderer(), theme=theme)
    context.set_viewport(520, 640, 1.0)
    ui = cui.UI(context)
    for _ in range(args.frames):
        context.begin_frame()
        frame(ui, state)
        context.end_frame()
    context.screenshot(str(path))
    print(f"{context.draw_data()} -> {path}")


if __name__ == "__main__":
    main()
