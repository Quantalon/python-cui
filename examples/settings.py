"""Account settings: profile, notifications, appearance and account.

    python examples/settings.py
    python examples/settings.py --shot dev/out/settings.png

The sections are a sidebar on a wide window and tabs below 760 points.  On a
narrow window each setting's label sits above its control.
"""

import argparse
from pathlib import Path

import cui

TEXT_SECONDARY = cui.Color.token(cui.Token.TEXT_SECONDARY)
DANGER = cui.Color.token(cui.Token.DANGER)

WIDTH = 1180
HEIGHT = 860
ACCENT = cui.Accent.NEUTRAL

TIME_ZONES = (
    "Pacific Time (UTC-8)",
    "Eastern Time (UTC-5)",
    "London (UTC+0)",
    "Berlin (UTC+1)",
    "Tehran (UTC+3:30)",
    "Tokyo (UTC+9)",
)
LANGUAGES = ("English", "Deutsch", "Español", "Français", "Italiano", "Português")
THEME_LABELS = ("Light", "Dark")
THEME_MODES = (cui.ThemeMode.LIGHT, cui.ThemeMode.DARK)
THEME_ICONS = (cui.Icon.SUN, cui.Icon.MOON)
ACCENT_LABELS = ("Neutral", "Violet", "Blue", "Green", "Amber", "Orange", "Coral", "Rose")
SESSIONS = (
    ("MacBook Pro, Berlin", "This device", "Now"),
    ("Windows desktop, Tehran", "Chrome", "2h ago"),
    ("Linux laptop, Tokyo", "Firefox", "Yesterday"),
)


class State:
    section = 0
    first = "Maya"
    last = "Okafor"
    email = "maya@fieldwork.studio"
    username = "maya.okafor"
    bio = "Product designer in Berlin. Currently on onboarding and the settings pages."
    website = "https://fieldwork.studio"
    timezone = 3
    language = 0
    email_comments = True
    email_mentions = True
    email_digest = False
    push_all = False
    push_mentions = True
    desktop = False
    theme = 0
    density = 0
    accent = 0
    font_scale = 1.0
    reduced_motion = False
    confirm_delete = False
    confirm_text = ""
    dirty = False

    def update_text(self, name, result):
        self.dirty |= result.changed
        setattr(self, name, result.text)

    def update_choice(self, name, value):
        self.dirty |= value != getattr(self, name)
        setattr(self, name, value)


def field_row(ui, title, desc):
    with ui.column(width=cui.Size.FILL, min_width=200, max_width=240, gap=3):
        ui.label(title)
        if desc:
            ui.text(desc, size=12, color=TEXT_SECONDARY)


def profile(ui, state):
    with ui.card(gap=24):
        with ui.row(gap=16):
            ui.avatar("Maya Okafor", size=64)
            with ui.column(gap=8, width=cui.Size.FILL):
                ui.label("Profile photo")
                with ui.row(gap=8):
                    ui.button("Upload", icon=cui.Icon.UPLOAD, size=cui.ControlSize.SM)
                    ui.button("Remove", variant=cui.ButtonVariant.GHOST, size=cui.ControlSize.SM)
        ui.separator()
        with ui.grid(columns=2, min_column_width=220, gap=16):
            state.update_text("first", ui.text_input("first", value=state.first, label="First name"))
            state.update_text("last", ui.text_input("last", value=state.last, label="Last name"))
            state.update_text(
                "email",
                ui.text_input("email", value=state.email, label="Email", icon=cui.Icon.MAIL,
                              hint="Used for sign in and notifications."),
            )
            state.update_text(
                "username",
                ui.text_input(
                    "user", value=state.username, label="Username", icon=cui.Icon.AT_SIGN,
                    error="Usernames cannot contain spaces." if " " in state.username else None,
                ),
            )
        state.update_text(
            "website",
            ui.text_input("web", value=state.website, label="Website", icon=cui.Icon.GLOBE,
                          placeholder="https://"),
        )
        state.update_text(
            "bio",
            ui.textarea("bio", value=state.bio, label="Bio", height=100,
                        hint="A few words about you. Shown on your public profile."),
        )
        with ui.grid(columns=2, min_column_width=220, gap=16):
            state.update_choice(
                "timezone",
                ui.select("tz", TIME_ZONES, index=state.timezone, label="Time zone", searchable=True),
            )
            state.update_choice(
                "language",
                ui.select("lang", LANGUAGES, index=state.language, label="Language"),
            )


def notifications(ui, state):
    with ui.card(gap=20):
        with ui.row(align=cui.Align.START, gap=24, wrap=True, width=cui.Size.FILL):
            field_row(ui, "Email", "What we send to your inbox.")
            with ui.column(gap=14, width=cui.Size.FILL):
                state.email_comments = ui.checkbox(
                    "Comments", value=state.email_comments,
                    description="When someone replies to your comment.")
                state.email_mentions = ui.checkbox(
                    "Mentions", value=state.email_mentions,
                    description="When someone mentions you.")
                state.email_digest = ui.checkbox(
                    "Weekly digest", value=state.email_digest,
                    description="A summary of activity every Monday.")
        ui.separator()
        with ui.row(align=cui.Align.START, gap=24, wrap=True, width=cui.Size.FILL):
            field_row(ui, "Push", "Notifications on your devices.")
            with ui.column(gap=14, width=cui.Size.FILL):
                state.push_all = ui.switch("Everything", value=state.push_all)
                state.push_mentions = ui.switch("Mentions only", value=state.push_mentions)
                state.desktop = ui.switch(
                    "Desktop notifications", value=state.desktop,
                    description="Show a banner even when the app is in the background.")


def appearance(ui, state):
    with ui.card(gap=20):
        with ui.row(gap=24, wrap=True, width=cui.Size.FILL):
            field_row(ui, "Theme", "Choose how the app looks.")
            state.theme = ui.segmented("theme", THEME_LABELS, index=state.theme,
                                       icons=THEME_ICONS)
            ui.set_theme(THEME_MODES[state.theme])
        ui.separator()
        with ui.row(gap=24, wrap=True, width=cui.Size.FILL):
            field_row(ui, "Accent", "Used for selection and focus.")
            state.accent = ui.select("accent", ACCENT_LABELS, index=state.accent,
                                     width=cui.Size.px(200))
            ui.set_accent(state.accent)
        ui.separator()
        with ui.row(gap=24, wrap=True, width=cui.Size.FILL):
            field_row(ui, "Density", None)
            state.density = ui.segmented("density", ("Comfortable", "Compact"),
                                         index=state.density, size=cui.ControlSize.SM)
        ui.separator()
        with ui.row(gap=24, wrap=True, width=cui.Size.FILL):
            field_row(ui, "Text size", "Scales all text in the app.")
            state.font_scale = ui.slider("##fontscale", value=state.font_scale,
                                         minimum=0.85, maximum=1.3, step=0.05,
                                         show_value=True, format="%.2fx")
            ui.context.font_scale = state.font_scale
        ui.separator()
        with ui.row(gap=24, wrap=True, width=cui.Size.FILL):
            field_row(ui, "Reduce motion", "Keep state changes, drop travel and bounce.")
            state.reduced_motion = ui.switch("##motion", value=state.reduced_motion)
            ui.set_reduced_motion(state.reduced_motion)


def account(ui, state):
    with ui.card(gap=16):
        ui.label("Sessions")
        for title, subtitle, trailing in SESSIONS:
            ui.list_item(title, icon=cui.Icon.MONITOR, subtitle=subtitle, trailing=trailing)
    with ui.card(gap=14):
        with ui.row(gap=16, wrap=True, width=cui.Size.FILL):
            with ui.column(gap=4, width=cui.Size.FILL, min_width=220):
                ui.text("Delete account", font=cui.MEDIUM, color=DANGER)
                ui.secondary("Permanently remove your account and all of its data. "
                             "This cannot be undone.")
            if ui.button("Delete account", variant=cui.ButtonVariant.DANGER):
                state.confirm_delete = True
                state.confirm_text = ""

    was_open = state.confirm_delete

    def dialog_body(ui):
        result = ui.text_input("confirm", value=state.confirm_text, placeholder="DELETE",
                               autofocus=True)
        state.confirm_text = result.text

        def footer(ui):
            if ui.button("Cancel"):
                state.confirm_delete = False
            if ui.button("Delete account", variant=cui.ButtonVariant.DANGER,
                         disabled=state.confirm_text != "DELETE"):
                state.confirm_delete = False
                ui.toast("Account scheduled for deletion",
                         description="You have 14 days to change your mind.",
                         tone=cui.Tone.DANGER)

        ui.dialog_footer(footer)

    still_open = ui.dialog(
        "Delete account",
        open=was_open,
        description="Type DELETE to confirm. Your projects, comments and files will be removed.",
        body=dialog_body,
    )
    state.confirm_delete = state.confirm_delete and still_open


SECTIONS = (
    ("Profile", cui.Icon.USER, "How others see you.", profile),
    ("Notifications", cui.Icon.BELL, "Choose what you hear about.", notifications),
    ("Appearance", cui.Icon.PALETTE, "Make it yours.", appearance),
    ("Account", cui.Icon.SHIELD, "Security and data.", account),
)
SECTION_NAMES = tuple(section[0] for section in SECTIONS)
SECTION_ICONS = tuple(section[1] for section in SECTIONS)


def frame(ui, state):
    narrow = ui.context.size[0] < 760
    with ui.scroll(id="page", width=cui.Size.FILL, fade_edges=True):
        with ui.row(justify=cui.Justify.CENTER, align=cui.Align.START):
            with ui.column(width=cui.Size.FILL, max_width=1040,
                           pad_x=16 if narrow else 40, pad_top=20 if narrow else 40,
                           pad_bottom=80, gap=20 if narrow else 28):
                with ui.column(gap=6):
                    ui.breadcrumb(["Workspace", "Settings", SECTIONS[state.section][0]])
                    ui.heading("Settings", level=1)
                if narrow:
                    state.section = ui.tabs("sections", SECTION_NAMES, index=state.section,
                                            variant=cui.TabsVariant.PILL, icons=SECTION_ICONS)
                with ui.row(gap=40, align=cui.Align.START):
                    if not narrow:
                        with ui.column(width=cui.Size.px(220), gap=2):
                            for index, (name, icon, _, _) in enumerate(SECTIONS):
                                if ui.nav_item(name, icon=icon, selected=state.section == index,
                                               group="sections"):
                                    state.section = index
                    title, _, description, body = SECTIONS[state.section]
                    with ui.column(width=cui.Size.FILL, gap=20):
                        with ui.column(gap=4):
                            ui.heading(title, level=3)
                            ui.secondary(description)
                        body(ui, state)
                        with ui.row(gap=8, justify=cui.Justify.END):
                            if ui.button("Discard", variant=cui.ButtonVariant.GHOST,
                                         disabled=not state.dirty):
                                state.dirty = False
                            if ui.button("Save changes", variant=cui.ButtonVariant.PRIMARY,
                                         disabled=not state.dirty, icon=cui.Icon.CHECK):
                                state.dirty = False
                                ui.toast("Settings saved", tone=cui.Tone.SUCCESS)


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
    cui.App().run(lambda ui: frame(ui, state), title="Settings", width=WIDTH, height=HEIGHT,
                  theme=theme, accent=ACCENT)


if __name__ == "__main__":
    main()
