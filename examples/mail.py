"""A three-pane mail inbox built with CUI.

    python examples/mail.py
    python examples/mail.py --shot dev/out/mail.png

Folders, search, a reading pane and a compose dialog.  Narrower windows drop
to two panes with the folders in a drawer, and a phone shows one pane at a
time.  Each list row paints its own selection/hover fill and hairline on a
canvas with the immediate drawing helpers.
"""

import argparse
from pathlib import Path

import cui

BACKGROUND = cui.Color.token(cui.Token.BACKGROUND)
SURFACE_MUTED = cui.Color.token(cui.Token.SURFACE_MUTED)
TEXT_SECONDARY = cui.Color.token(cui.Token.TEXT_SECONDARY)
TEXT_MUTED = cui.Color.token(cui.Token.TEXT_MUTED)
BORDER_SUBTLE = cui.Color.token(cui.Token.BORDER_SUBTLE)
HOVER = cui.Color.token(cui.Token.HOVER)
ACCENT = cui.Color.token(cui.Token.ACCENT)
WARNING = cui.Color.token(cui.Token.WARNING)
ACTIVE = cui.Color.token(cui.Token.ACTIVE)
TRANSPARENT = cui.Color(0, 0, 0, 0)

TITLE = "Mail"
WIDTH = 1280
HEIGHT = 800
DRAWER_WIDTH = 280
ONE_PANE_BELOW = 720
TWO_PANES_BELOW = 1100

FOLDERS = (
    ("Inbox", cui.Icon.INBOX),
    ("Starred", cui.Icon.STAR),
    ("Sent", cui.Icon.SEND),
    ("Archive", cui.Icon.ARCHIVE),
)
INBOX, STARRED, SENT, ARCHIVE = range(len(FOLDERS))

LABELS = {
    cui.Tone.INFO: "Work",
    cui.Tone.VIOLET: "Personal",
    cui.Tone.WARNING: "Urgent",
}


class Message:
    def __init__(self, sender, email, subject, preview, time, body,
                 folder=INBOX, unread=False, starred=False, label=-1):
        self.sender = sender
        self.email = email
        self.subject = subject
        self.preview = preview
        self.time = time
        self.body = body
        self.folder = folder
        self.unread = unread
        self.starred = starred
        self.label = label

    def matches(self, query):
        if not query:
            return True
        text = f"{self.sender} {self.subject} {self.preview}".lower()
        return query.lower() in text


def initial_messages():
    return [
        Message(
            sender="Jonas Berg",
            email="jonas@northlight.io",
            subject="Review of the onboarding flow",
            preview="I went through all six screens on a 13 inch laptop. Step three scrolls before the button is visible.",
            time="9:41",
            body="Hi Maya,\n\nI went through all six screens on a 13 inch laptop. Step three scrolls before the button is visible, and the skip link reads like an error.\n\nCould we look at it together on Thursday at 10?\n\nJonas",
            unread=False,
            starred=True,
            label=cui.Tone.INFO,
        ),
        Message(
            sender="Priya Nair",
            email="priya@harbor.dev",
            subject="Invoice 2024-118",
            preview="The October invoice is attached. Payment terms are 30 days as usual.",
            time="8:15",
            body="Hi,\n\nThe October invoice is attached. Payment terms are 30 days as usual. Let me know if the purchase order number needs to change.\n\nPriya",
            unread=True,
        ),
        Message(
            sender="Tomas Rivera",
            email="tomas@kiln.app",
            subject="Export is slow for large projects",
            preview="A 900 file project takes about four minutes to export on my machine.",
            time="Yesterday",
            body="A 900 file project takes about four minutes to export on my machine, most of it in the thumbnail step. I attached a trace.\n\nTomas",
            starred=True,
            label=cui.Tone.WARNING,
        ),
        Message(
            sender="Lena Fischer",
            email="lena@fischer.dev",
            subject="Re: Release notes draft",
            preview="Looks good. I tightened the second paragraph and fixed two links.",
            time="Yesterday",
            body="Looks good. I tightened the second paragraph and fixed two links that pointed at the old docs.\n\nLena",
            label=cui.Tone.SUCCESS,
        ),
        Message(
            sender="Aiko Tanaka",
            email="aiko@tanaka.design",
            subject="Icons for the settings page",
            preview="Here are the twelve icons at 16 and 20 px, outline only.",
            time="Mon",
            body="Here are the twelve icons at 16 and 20 px, outline only, on the same 1.5 px stroke as the rest of the set.\n\nAiko",
            label=cui.Tone.VIOLET,
        ),
        Message(
            sender="Sam Whitfield",
            email="sam@whitfield.co",
            subject="Office closed on Friday",
            preview="The building is closed for maintenance. Work from home if you can.",
            time="Mon",
            body="The building is closed for maintenance on Friday. Work from home if you can; the server room stays reachable over the VPN.\n\nSam",
            folder=ARCHIVE,
            starred=True,
        ),
    ]


class State:
    def __init__(self):
        self.folder = INBOX
        self.selected = 0
        self.query = ""
        self.split1 = 0.2
        self.split2 = 0.38
        self.compose = False
        self.to = ""
        self.subject = ""
        self.body = ""
        self.panes = 3  # 3, 2 or 1, from the window width
        self.reading = False  # one pane: the message is open
        self.drawer = False  # folders in a drawer below three panes
        self.hover = {}
        self.messages = initial_messages()


def in_folder(message, folder):
    if folder == STARRED:
        return message.starred
    return message.folder == folder


def folders(ui, state, drawer):
    with ui.column(width=cui.Size.FILL, height=cui.Size.FILL,
                   bg=TRANSPARENT if drawer else SURFACE_MUTED,
                   pad=0 if drawer else 12, gap=2):
        with ui.row(pad_x=6, pad_bottom=12, gap=10):
            ui.avatar("Maya Okafor", size=28)
            with ui.column(gap=0, width=cui.Size.FILL):
                ui.text("Maya Okafor", font=cui.MEDIUM, nowrap=True)
                ui.text("maya@fieldwork.studio", size=12, color=TEXT_SECONDARY, nowrap=True)
        if ui.button("Compose", variant=cui.ButtonVariant.PRIMARY,
                     icon=cui.Icon.SQUARE_PEN, full_width=True):
            state.compose = True
            state.drawer = False
        ui.gap(10)
        for folder, (name, icon) in enumerate(FOLDERS):
            unread = sum(1 for message in state.messages
                         if in_folder(message, folder) and message.unread)
            badge = str(unread) if unread else None
            if ui.nav_item(name, icon=icon, selected=state.folder == folder, badge=badge):
                state.folder = folder
                state.selected = -1
                state.drawer = False
                state.reading = False
        ui.spacer()
        ui.nav_section("Labels")
        for tone, label in LABELS.items():
            with ui.row(gap=10, pad_x=10, pad_y=6):
                ui.badge(label, tone=tone)


def paint_row(ui, rect, hovered, selected, last):
    """A quiet fill when selected or hovered, a hairline between other rows."""
    fill = ACTIVE if selected else HOVER if hovered else None
    if fill is not None:
        ui.draw_rect(rect, fill, radius=10)
    elif not last:
        ui.draw_rect(cui.Rect(rect.x + 26, rect.y + rect.h - 1, rect.w - 38, 1), BORDER_SUBTLE)


def visible_indices(state):
    return [
        index for index, message in enumerate(state.messages)
        if in_folder(message, state.folder) and message.matches(state.query)
    ]


def message_row(ui, state, index, last):
    message = state.messages[index]
    with ui.id(index):
        hovered = state.hover.get(index, False)
        selected = state.selected == index

        with ui.box(dir=cui.Dir.STACK, width=cui.Size.FILL):

            def paint(rect, hovered=hovered, selected=selected, is_last=last):
                paint_row(ui, rect, hovered, selected, is_last)

            result = ui.canvas("bg", cui.Size.FILL, cui.Size.FILL, paint)
            state.hover[index] = result.hovered
            if result.clicked:
                state.selected = index
                message.unread = False
                state.reading = True

            # Keep the dot's gutter on every row so names line up read or unread.
            with ui.row(width=cui.Size.FILL, pad_y=12, pad_right=12, align=cui.Align.START):
                with ui.box(width=cui.Size.px(26), pad_top=6, align=cui.Align.CENTER):
                    if message.unread:
                        with ui.box(width=cui.Size.px(7), height=cui.Size.px(7), radius=4, bg=ACCENT):
                            pass
                with ui.column(gap=3, width=cui.Size.FILL):
                    with ui.row(gap=8, width=cui.Size.FILL):
                        ui.text(
                            message.sender,
                            font=cui.MEDIUM if message.unread else cui.BODY,
                            nowrap=True,
                            width=cui.Size.FILL,
                        )
                        ui.text(message.time, size=12, color=TEXT_MUTED, nowrap=True)
                    ui.text(message.subject, font=cui.MEDIUM, size=12.5, nowrap=True)
                    ui.text(message.preview, size=12, color=TEXT_SECONDARY, nowrap=True)

            def row_menu(ui):
                if ui.menu_item("Mark as read" if message.unread else "Mark as unread",
                                icon=cui.Icon.MAIL):
                    message.unread = not message.unread
                if ui.menu_item("Unstar" if message.starred else "Star", icon=cui.Icon.STAR):
                    message.starred = not message.starred
                if ui.menu_item("Archive", icon=cui.Icon.ARCHIVE):
                    message.folder = ARCHIVE

            ui.context_menu("row-menu", body=row_menu)


def message_list(ui, state):
    with ui.column(width=cui.Size.FILL, height=cui.Size.FILL, gap=10, pad=12):
        with ui.row(pad_x=4, pad_top=4, gap=6, width=cui.Size.FILL):
            if state.panes < 3 and ui.icon_button(cui.Icon.MENU, tooltip="Folders"):
                state.drawer = True
            with ui.box(width=cui.Size.FILL):
                ui.heading(FOLDERS[state.folder][0], 4)
            if state.panes < 3 and ui.icon_button(cui.Icon.SQUARE_PEN, tooltip="Compose"):
                state.compose = True
        found = ui.search("search", value=state.query, placeholder="Search mail",
                          size=cui.ControlSize.SM)
        state.query = found.text
        with ui.scroll(id="list", gap=0, fade_edges=True):
            visible = visible_indices(state)
            for position, index in enumerate(visible):
                following = visible[position + 1] if position + 1 < len(visible) else None
                last = following is None or state.selected == following
                message_row(ui, state, index, last)
            if not visible:
                ui.empty_state("No messages", icon=cui.Icon.INBOX,
                               description="You are all caught up.")


def message_toolbar(ui, state, message):
    with ui.row(gap=4, pad_x=12 if state.panes == 1 else 20, pad_y=10):
        if state.panes == 1 and ui.icon_button(cui.Icon.CHEVRON_LEFT,
                                               tooltip="Back to the list"):
            state.reading = False
        if ui.icon_button(cui.Icon.ARCHIVE, tooltip="Archive", shortcut="E"):
            message.folder = ARCHIVE
            state.selected = -1
            ui.toast("Archived", action="Undo")
        ui.icon_button(cui.Icon.TRASH_2, tooltip="Delete")
        if ui.icon_button(cui.Icon.STAR,
                          tooltip="Unstar" if message.starred else "Star",
                          selected=message.starred,
                          color=WARNING if message.starred else TRANSPARENT):
            message.starred = not message.starred
        ui.spacer()
        if ui.button("Reply", icon=cui.Icon.UNDO_2, size=cui.ControlSize.SM):
            state.compose = True
            state.to = message.email
            state.subject = f"Re: {message.subject}"


def message_content(ui, state, message):
    with ui.scroll(id="reader", pad=16 if state.panes == 1 else 28, gap=18,
                   fade_edges=True):
        ui.heading(message.subject, 3)
        with ui.row(gap=12):
            ui.avatar(message.sender, size=36)
            with ui.column(gap=1, width=cui.Size.FILL):
                ui.text(message.sender, font=cui.MEDIUM, nowrap=True)
                ui.text(message.email, size=12, color=TEXT_SECONDARY, nowrap=True)
            if message.label >= 0:
                ui.badge(LABELS.get(message.label, "Merged"), tone=message.label)
            ui.text(message.time, size=12, color=TEXT_MUTED, nowrap=True)
        ui.text(message.body, line_height=1.6)


def reading_pane(ui, state):
    with ui.column(width=cui.Size.FILL, height=cui.Size.FILL):
        if state.selected < 0:
            with ui.column(width=cui.Size.FILL, height=cui.Size.FILL,
                           justify=cui.Justify.CENTER):
                ui.empty_state("No message selected", icon=cui.Icon.MAIL,
                               description="Choose a message to read it here.")
            return
        message = state.messages[state.selected]
        message_toolbar(ui, state, message)
        ui.separator()
        # Archive in the toolbar clears the selection.
        if state.selected >= 0:
            message_content(ui, state, message)


def pane_count(width):
    if width < ONE_PANE_BELOW:
        return 1
    if width < TWO_PANES_BELOW:
        return 2
    return 3


def clear_draft(state):
    state.to = state.subject = state.body = ""


def frame(ui, state):
    if not ui.wants_keyboard() and ui.key_pressed(cui.Key.KEY_C):
        state.compose = True
    state.panes = pane_count(ui.context.size[0])
    if state.panes == 3:
        state.drawer = False

    with ui.box(width=cui.Size.FILL, height=cui.Size.FILL, bg=BACKGROUND):
        if state.panes == 3:
            with ui.split("outer", state.split1, min_first=200, min_second=600) as outer:
                folders(ui, state, False)
                outer.next()
                with ui.split("inner", state.split2, min_first=280, min_second=320) as inner:
                    message_list(ui, state)
                    inner.next()
                    reading_pane(ui, state)
                state.split2 = inner.ratio
            state.split1 = outer.ratio
        elif state.panes == 2:
            with ui.split("inner", state.split2, min_first=260, min_second=320) as inner:
                message_list(ui, state)
                inner.next()
                reading_pane(ui, state)
            state.split2 = inner.ratio
        elif state.reading and state.selected >= 0:
            reading_pane(ui, state)
        else:
            message_list(ui, state)

    def drawer_body(ui):
        folders(ui, state, True)

    still_open = ui.sheet("Mail", open=state.drawer, side=cui.Side.LEFT, size=DRAWER_WIDTH,
                          body=drawer_body)
    state.drawer = state.drawer and still_open

    def compose_body(ui):
        state.to = ui.text_input("to", value=state.to, label="To",
                                 icon=cui.Icon.AT_SIGN, autofocus=True).text
        state.subject = ui.text_input("subject", value=state.subject, label="Subject").text
        state.body = ui.textarea("body", value=state.body, height=180,
                                 placeholder="Write your message").text

        def footer(ui):
            if ui.button("Discard", variant=cui.ButtonVariant.GHOST):
                state.compose = False
                clear_draft(state)
            if ui.button("Send", variant=cui.ButtonVariant.PRIMARY,
                         icon=cui.Icon.SEND, disabled=not state.to):
                state.compose = False
                ui.toast("Message sent",
                         description=state.subject if state.subject else "No subject",
                         tone=cui.Tone.SUCCESS)
                clear_draft(state)

        ui.dialog_footer(footer)

    still_open = ui.dialog("New message", open=state.compose, width=560, body=compose_body)
    state.compose = state.compose and still_open


def parse_args():
    parser = argparse.ArgumentParser(description="A three-pane mail inbox built with CUI.")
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
        theme = cui.ThemeMode.LIGHT

    state = State()
    if args.shot:
        path = Path(args.shot)
        path.parent.mkdir(parents=True, exist_ok=True)
        renderer = cui.SoftwareRenderer()
        context = cui.Context.create(renderer=renderer, theme=theme, accent=cui.Accent.BLUE)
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
        accent=cui.Accent.BLUE,
    )


if __name__ == "__main__":
    main()
