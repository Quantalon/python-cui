"""Notes: a list and an editor for quick notes.

    python examples/notes.py
    python examples/notes.py --shot dev/out/notes.png

Search, create, edit, pin and delete notes, with keyboard shortcuts and a
command palette.  On a phone the list and the editor take turns.
"""

import argparse
from pathlib import Path

import cui

BACKGROUND = cui.Color.token(cui.Token.BACKGROUND)
SURFACE_MUTED = cui.Color.token(cui.Token.SURFACE_MUTED)
TEXT_MUTED = cui.Color.token(cui.Token.TEXT_MUTED)
PIN_COLOR = cui.Color.token(cui.Token.ACCENT)
TRANSPARENT = cui.Color(0, 0, 0, 0)

WIDTH = 1100
HEIGHT = 720
ACCENT = cui.Accent.AMBER

MAX_NOTES = 64
TAGS = ("Personal", "Work", "Ideas")
FILTERS = ("All",) + TAGS
TAG_TONES = (cui.Tone.NEUTRAL, cui.Tone.INFO, cui.Tone.VIOLET)

COMMANDS = [
    cui.Command("New note", cui.Icon.SQUARE_PEN, "Notes", "Ctrl N"),
    cui.Command("Pin or unpin note", cui.Icon.BOOKMARK, "Notes", None),
    cui.Command("Delete note", cui.Icon.TRASH_2, "Notes", "Del"),
    cui.Command("Toggle dark mode", cui.Icon.MOON, "View", None),
]


class Note:
    __slots__ = ("title", "body", "pinned", "tag")

    def __init__(self, title, body="", pinned=False, tag=0):
        self.title = title
        self.body = body
        self.pinned = pinned
        self.tag = tag

    def matches(self, query):
        return not query or query.lower() in f"{self.title} {self.body}".lower()


class State:
    selected = 0
    query = ""
    split = 0.32
    palette = False
    confirm_delete = False
    filter = 0
    one_pane = False  # a phone: the list or the open note
    editing = False

    def __init__(self):
        self.notes = []


# -- model -----------------------------------------------------------------


def add_note(state, title, body, tag):
    if len(state.notes) >= MAX_NOTES:
        return
    state.notes.append(Note(title, body, False, tag))
    state.selected = len(state.notes) - 1
    state.editing = True


def delete_selected(state):
    if state.selected < 0 or state.selected >= len(state.notes):
        return
    del state.notes[state.selected]
    if state.selected >= len(state.notes):
        state.selected = len(state.notes) - 1


def visible_notes(state):
    """Yield the notes matching the filter and search, pinned ones first."""
    for pinned in (True, False):
        for index, note in enumerate(state.notes):
            if note.pinned != pinned:
                continue
            if state.filter > 0 and note.tag != state.filter - 1:
                continue
            if note.matches(state.query):
                yield index, note


PREVIEW_SOFT_LIMIT = 152
PREVIEW_LIMIT = 159


def preview_text(body):
    """One line of the note: its lines joined with a dot, list markers dropped."""
    if not body:
        return "No content"
    parts = []
    for line in body.split("\n"):
        if len("  \u00b7  ".join(parts)) >= PREVIEW_SOFT_LIMIT:
            break
        line = line.lstrip("-* ")
        if line:
            parts.append(line)
    return "  \u00b7  ".join(parts)[:PREVIEW_LIMIT]


def word_count(body):
    """A word has a letter or digit in it, so list dashes do not count."""
    return sum(any(char.isalnum() for char in word) for word in body.split())


def export_note(ui, note):
    name = f"{note.title or 'note'}.txt"
    path = cui.file_dialog(kind=cui.FileDialogKind.SAVE, title="Export note",
                           filter_name="Text", filter="txt", default_name=name)
    if not path:
        return
    Path(path).write_text(f"{note.title}\n\n{note.body}\n", encoding="utf-8")
    ui.toast("Note exported", description=path, tone=cui.Tone.SUCCESS)


# -- panes -----------------------------------------------------------------


def list_pane(ui, state):
    with ui.column(width=cui.Size.FILL, height=cui.Size.FILL, bg=SURFACE_MUTED,
                   pad=12, gap=10):
        with ui.row(gap=8, pad_x=4, pad_top=4):
            ui.text("Notes", font=cui.MEDIUM, size=16, width=cui.Size.FILL, nowrap=True)
            if ui.icon_button(cui.Icon.SQUARE_PEN, tooltip="New note", shortcut="Ctrl N"):
                tag = state.filter - 1 if state.filter > 0 else 0
                add_note(state, "Untitled", "", tag)
        typed = ui.search("q", value=state.query, placeholder="Search notes",
                          size=cui.ControlSize.SM)
        state.query = typed.text
        state.filter = ui.segmented("filter", FILTERS, index=state.filter,
                                    size=cui.ControlSize.SM, full_width=True)
        with ui.scroll(id="list", gap=2, fade_edges=True):
            shown = 0
            for index, note in visible_notes(state):
                with ui.id(index):
                    row_icon = cui.Icon.BOOKMARK if note.pinned else cui.Icon.FILE_TEXT
                    if ui.list_item(note.title or "Untitled",
                                    subtitle=preview_text(note.body),
                                    selected=state.selected == index,
                                    icon=row_icon):
                        state.selected = index
                        state.editing = True

                    def note_menu(ui, note=note, index=index):
                        if ui.menu_item("Unpin" if note.pinned else "Pin to top",
                                        icon=cui.Icon.BOOKMARK):
                            note.pinned = not note.pinned
                        if ui.menu_item("Duplicate", icon=cui.Icon.COPY):
                            add_note(state, note.title, note.body, note.tag)
                        ui.menu_separator()
                        if ui.menu_item("Delete", icon=cui.Icon.TRASH_2, danger=True):
                            state.selected = index
                            state.confirm_delete = True

                    ui.context_menu("note-menu", body=note_menu)
                shown += 1
            if shown == 0:
                ui.empty_state("No notes found", icon=cui.Icon.SEARCH,
                               description="Try another search or create a note.")


def editor_pane(ui, state):
    with ui.column(width=cui.Size.FILL, height=cui.Size.FILL,
                   pad_x=16 if state.one_pane else 40,
                   pad_y=16 if state.one_pane else 28, gap=16):
        if state.selected < 0 or state.selected >= len(state.notes):
            ui.spacer()
            if ui.empty_state("Nothing selected", icon=cui.Icon.NOTEBOOK_PEN,
                              description="Pick a note on the left or start a new one.",
                              action="New note"):
                add_note(state, "Untitled", "", 0)
            ui.spacer()
            return
        note = state.notes[state.selected]
        with ui.row(gap=8):
            if state.one_pane and ui.icon_button(cui.Icon.CHEVRON_LEFT, tooltip="All notes"):
                state.editing = False
            ui.badge(TAGS[note.tag], tone=TAG_TONES[note.tag])
            ui.text("Pinned" if note.pinned else "", size=12, color=TEXT_MUTED,
                    nowrap=True, width=cui.Size.FILL)
            if ui.icon_button(cui.Icon.BOOKMARK,
                              tooltip="Unpin" if note.pinned else "Pin",
                              selected=note.pinned,
                              color=PIN_COLOR if note.pinned else TRANSPARENT):
                note.pinned = not note.pinned

            def note_actions(ui, note=note):
                for tag in range(3):
                    if ui.menu_item(TAGS[tag], icon=cui.Icon.TAG, checked=note.tag == tag):
                        note.tag = tag
                ui.menu_separator()
                if ui.menu_item("Export as text", icon=cui.Icon.DOWNLOAD):
                    export_note(ui, note)
                ui.menu_separator()
                if ui.menu_item("Delete note", icon=cui.Icon.TRASH_2, danger=True,
                                shortcut="Del"):
                    state.confirm_delete = True

            ui.menu("Note actions", body=note_actions, icon_only=True,
                    icon=cui.Icon.ELLIPSIS, placement=cui.Placement.BOTTOM_END)

        with ui.id(state.selected):
            typed = ui.text_input("title", value=note.title, placeholder="Title",
                                  size=cui.ControlSize.LG)
            note.title = typed.text
            typed = ui.textarea("body", value=note.body, placeholder="Start writing",
                                height=-1)
            note.body = typed.text
            ui.text(f"{word_count(note.body)} words  \u00b7  {len(note.body)} characters")


# -- commands --------------------------------------------------------------


def command_new(state, ui):
    add_note(state, "Untitled", "", 0)


def command_pin_selected(state, ui):
    if 0 <= state.selected < len(state.notes):
        note = state.notes[state.selected]
        note.pinned = not note.pinned


def command_delete(state, ui):
    state.confirm_delete = True


def command_toggle_theme(state, ui):
    dark = ui.get_theme_mode() == cui.ThemeMode.DARK
    ui.set_theme(cui.ThemeMode.LIGHT if dark else cui.ThemeMode.DARK)


COMMAND_ACTIONS = (command_new, command_pin_selected, command_delete, command_toggle_theme)


# -- frame -----------------------------------------------------------------


def frame(ui, state):
    if ui.shortcut(cui.Mod.PRIMARY, cui.Key.KEY_N):
        add_note(state, "Untitled", "", 0)
    if ui.shortcut(cui.Mod.PRIMARY, cui.Key.KEY_K):
        state.palette = True
    if not ui.wants_keyboard() and ui.key_pressed(cui.Key.KEY_DELETE) and state.notes:
        state.confirm_delete = True
    state.one_pane = ui.context.size[0] < 640

    with ui.box(width=cui.Size.FILL, height=cui.Size.FILL, bg=BACKGROUND):
        if not state.one_pane:
            split = ui.split("split", state.split, min_first=240, min_second=360)
            with split:
                list_pane(ui, state)
                split.next()
                editor_pane(ui, state)
            state.split = split.ratio
        elif state.editing and state.selected >= 0:
            editor_pane(ui, state)
        else:
            list_pane(ui, state)

    was_open = state.confirm_delete

    def dialog_body(ui):
        def footer(ui):
            if ui.button("Cancel"):
                state.confirm_delete = False
            if ui.button("Delete note", variant=cui.ButtonVariant.DANGER):
                delete_selected(state)
                state.confirm_delete = False
                ui.toast("Note deleted")

        ui.dialog_footer(footer)

    still_open = ui.dialog("Delete this note?", open=was_open,
                           description="The note will be removed permanently.",
                           width=380, body=dialog_body)
    state.confirm_delete = state.confirm_delete and still_open

    chosen, state.palette = ui.command_palette(COMMANDS, open=state.palette)
    if chosen >= 0:
        COMMAND_ACTIONS[chosen](state, ui)


SEED_NOTES = (
    ("Launch checklist",
     "Ship the 1.0 release.\n\n- Final pass on docs\n- Record the demo video\n"
     "- Write the announcement post\n- Celebrate", True, 1),
    ("Reading list",
     "The Design of Everyday Things\nA Pattern Language\n"
     "The Art of Computer Programming", False, 0),
    ("App ideas",
     "A calm habit tracker with springy check marks. A tiny music player that "
     "lives in the menu bar.", False, 2),
    ("Meeting notes",
     "Discussed the roadmap for Q1. Focus on accessibility, keyboard support "
     "and docs.", False, 1),
)


def seed(state):
    state.notes = [Note(title, body, pinned, tag) for title, body, pinned, tag in SEED_NOTES]
    state.selected = 0
    state.editing = False  # a phone opens on the list


def parse_args():
    parser = argparse.ArgumentParser(description="Run a PYCUI example.")
    parser.add_argument("--shot", metavar="PNG", help="render offscreen to this PNG instead of opening a window")
    parser.add_argument("--frames", type=int, default=3, help="frames rendered before the screenshot (default: 3)")
    parser.add_argument("--dark", action="store_true", help="force the dark theme")
    parser.add_argument("--light", action="store_true", help="force the light theme")
    return parser.parse_args()


def main():
    args = parse_args()
    state = State()
    seed(state)
    theme = cui.ThemeMode.DARK if args.dark else cui.ThemeMode.LIGHT
    if args.shot:
        path = Path(args.shot)
        path.parent.mkdir(parents=True, exist_ok=True)
        context = cui.Context.create(renderer=cui.SoftwareRenderer(), theme=theme, accent=ACCENT)
        context.set_viewport(WIDTH, HEIGHT, 1.0)
        ui = cui.UI(context)
        for _ in range(args.frames):
            context.begin_frame()
            frame(ui, state)
            context.end_frame()
        context.screenshot(str(path))
        print(f"{context.draw_data()} -> {path}")
        return
    cui.App().run(lambda ui: frame(ui, state), title="Notes", width=WIDTH, height=HEIGHT,
                  theme=theme, accent=ACCENT)


if __name__ == "__main__":
    main()
