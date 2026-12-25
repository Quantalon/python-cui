"""Tempo: a music player with cover art, a track list and a transport bar.

    python examples/music.py
    python examples/music.py --shot dev/out/music.png
    python examples/music.py --light --frames 1 --shot dev/out/music-light.png

The album covers, equalizer and row highlights are custom-painted with
``ui.canvas``; the rest mixes stock components with generated cover art.
"""

import argparse
from collections import namedtuple
import math
from pathlib import Path

import cui

BACKGROUND = cui.Color.token(cui.Token.BACKGROUND)
SURFACE = cui.Color.token(cui.Token.SURFACE)
SURFACE_MUTED = cui.Color.token(cui.Token.SURFACE_MUTED)
FOREGROUND = cui.Color.token(cui.Token.FOREGROUND)
TEXT_SECONDARY = cui.Color.token(cui.Token.TEXT_SECONDARY)
TEXT_MUTED = cui.Color.token(cui.Token.TEXT_MUTED)
ACCENT = cui.Color.token(cui.Token.ACCENT)
ACCENT_FOREGROUND = cui.Color.token(cui.Token.ACCENT_FOREGROUND)
ACTIVE = cui.Color.token(cui.Token.ACTIVE)
HOVER = cui.Color.token(cui.Token.HOVER)
TRANSPARENT = cui.Color(0, 0, 0, 0)

TAU = 6.2831853

Track = namedtuple("Track", "title artist album seconds art")

TRACKS = (
    Track("Low Tide", "Marlow Avenue", "Night Shift", 222, 0),
    Track("Static Bloom", "Velvet Circuit", "Soft Machines", 247, 1),
    Track("Low Orbit", "Kaito Mori", "Satellites", 198, 2),
    Track("Paper Lanterns", "The Quiet Hours", "Ember", 263, 3),
    Track("Glass Harbor", "Ilse Varga", "Tidal", 231, 4),
    Track("After Hours", "Hollis & Grey", "Night Shift", 214, 0),
    Track("Signal / Noise", "Pale Static", "Frequencies", 276, 5),
)

Playlist = namedtuple("Playlist", "name songs art")

PLAYLISTS = (
    Playlist("Late Night Coding", "48 songs", 0),
    Playlist("Deep Focus", "112 songs", 1),
    Playlist("Long Drive", "64 songs", 2),
    Playlist("Morning Coffee", "37 songs", 3),
    Playlist("Rainy Afternoons", "29 songs", 5),
)

NAV_ITEMS = (
    ("Home", cui.Icon.HOUSE),
    ("Browse", cui.Icon.COMPASS),
    ("Radio", cui.Icon.RADIO),
)

MIXES = (
    ("Daily Mix 1", "Hollis & Grey, Kaito Mori and more"),
    ("Focus Flow", "Instrumental, no lyrics"),
    ("Discover Weekly", "New music picked for you"),
    ("Release Radar", "Fresh from artists you follow"),
)

# Cover art: flat shapes in a few printed colors, like a screen printed sleeve.
# Each index picks a palette and a composition: terracotta, ink, sage, ochre,
# navy and cream.
PALETTES = (
    (0xC8553D, 0xF2E8CF, 0x2D3047),
    (0x2D3047, 0xE0A458, 0xF2E8CF),
    (0x5B8E7D, 0xF2E8CF, 0x2D3047),
    (0xE0A458, 0x2D3047, 0xC8553D),
    (0x1F3A5F, 0x8FB8DE, 0xF2E8CF),
    (0xF2E8CF, 0xC8553D, 0x2D3047),
)


class State:
    def __init__(self):
        self.nav = 0
        self.playing = 0
        self.playlist = 0
        self.paused = False
        self.shuffle = False
        self.liked = [True, False, True, False, False, False, False]
        self.position = 74.0
        self.volume = 70.0
        self.time = 0.0
        self.search = ""
        self.drawer = False
        self.playlist_hover = [False] * len(PLAYLISTS)
        self.track_hover = [False] * len(TRACKS)


def compact(ui):
    return ui.context.size[0] < 820


def fmt_time(seconds):
    return f"{seconds // 60}:{seconds % 60:02d}"


# -- playback state --------------------------------------------------------


def toggle_paused(state):
    state.paused = not state.paused


def play_track(state, index):
    """Start a track from the beginning."""
    state.playing = index
    state.position = 0
    state.paused = False


def skip_track(state, step):
    state.playing = (state.playing + step) % len(TRACKS)
    state.position = 0


def play_pause(state):
    """Label and icon for the play/pause control."""
    return ("Play", cui.Icon.PLAY) if state.paused else ("Pause", cui.Icon.PAUSE)


def tick(ui, state):
    """Advance the current track and keep the clock and equalizer moving."""
    now = ui.context.time
    elapsed = now - state.time if state.time > 0 else 0.0
    state.time = now
    if state.paused:
        return
    state.position += min(elapsed, 0.25)
    if state.position >= TRACKS[state.playing].seconds:
        skip_track(state, 1)
    ui.context.request_redraw()


def like_button(ui, state, index):
    liked = state.liked[index]
    if ui.icon_button(
        cui.Icon.HEART,
        size=cui.ControlSize.SM,
        color=ACCENT if liked else TEXT_MUTED,
        tooltip="Remove from liked" if liked else "Like",
    ):
        state.liked[index] = not liked


def play_pause_icon_button(ui, state):
    label, icon = play_pause(state)
    if ui.icon_button(
        icon,
        variant=cui.ButtonVariant.PRIMARY,
        size=cui.ControlSize.LG,
        tooltip=label,
    ):
        toggle_paused(state)


# -- custom painting -------------------------------------------------------


def paint_low_sun(ui, r, palette):
    """A low sun and a small moon."""
    _, ca, cb = palette
    s = r.w
    ui.draw_circle((r.x + s * 0.62, r.y + s * 0.70), s * 0.36, ca)
    ui.draw_circle((r.x + s * 0.24, r.y + s * 0.26), s * 0.09, cb)


def paint_bands(ui, r, palette):
    """Three bands."""
    _, ca, cb = palette
    s = r.w
    for k in range(3):
        ui.draw_rect(
            cui.Rect(r.x, r.y + s * (0.22 + k * 0.2), s, s * 0.09),
            cb if k == 1 else ca,
        )


def paint_quarter_disc(ui, r, palette):
    """A quarter disc in the corner and a bar across."""
    _, ca, cb = palette
    s = r.w
    ui.draw_circle((r.x, r.y + s), s * 0.62, ca)
    ui.draw_rect(cui.Rect(r.x + s * 0.5, r.y + s * 0.18, s * 0.34, s * 0.08), cb)


def paint_rings(ui, r, palette):
    """Concentric rings."""
    _, ca, cb = palette
    s = r.w
    for k in (3, 2, 1):
        ui.draw_arc(
            (r.x + s * 0.5, r.y + s * 0.5),
            s * 0.12 * k,
            0,
            TAU,
            s * 0.035,
            cb if k == 2 else ca,
        )


def paint_dots(ui, r, palette):
    """A grid of dots, one out of place."""
    _, ca, cb = palette
    s = r.w
    for y in range(4):
        for x in range(4):
            ui.draw_circle(
                (r.x + s * (0.2 + x * 0.2), r.y + s * (0.2 + y * 0.2)),
                s * 0.045,
                cb if (x == 2 and y == 1) else ca,
            )


def paint_half_disc(ui, r, palette):
    """Half a disc on a line."""
    bg, ca, cb = palette
    s = r.w
    ui.draw_circle((r.x + s * 0.5, r.y + s * 0.58), s * 0.3, ca)
    ui.draw_rect(cui.Rect(r.x, r.y + s * 0.58, s, s * 0.42), bg)
    ui.draw_rect(cui.Rect(r.x + s * 0.1, r.y + s * 0.58, s * 0.8, s * 0.025), cb)


COMPOSITIONS = (
    paint_low_sun,
    paint_bands,
    paint_quarter_disc,
    paint_rings,
    paint_dots,
    paint_half_disc,
)


def paint_art(ui, art, radius):
    """The flat screen-printed sleeve for one palette/composition."""
    kind = art % len(PALETTES)
    palette = tuple(cui.Color.rgb(color) for color in PALETTES[kind])

    def paint(r):
        ui.draw_rect(r, palette[0], radius=radius)
        with ui.clip(r):
            COMPOSITIONS[kind](ui, r, palette)

    return paint


def cover(ui, id, art, size, radius):
    ui.canvas(
        id,
        cui.Size.px(size),
        cui.Size.px(size),
        paint_art(ui, art, radius),
    )


def paint_eq(ui, t):
    """Equalizer bars for the playing row."""

    def paint(r):
        for i in range(3):
            h = 4 + 8 * (0.5 + 0.5 * math.sin(t * 6 + i * 1.9))
            ui.draw_rect(
                cui.Rect(r.x + 2 + i * 4.5, r.y + r.h - 2 - h, 3, h),
                ACCENT,
                radius=1,
            )

    return paint


def row_background(ui, hovered, selected):
    """The full-row highlight behind a list row; returns clicked and hovered."""

    def paint(r):
        if selected:
            ui.draw_rect(r, ACTIVE, radius=10)
        elif hovered:
            ui.draw_rect(r, HOVER, radius=10)

    result = ui.canvas("bg", cui.Size.FILL, cui.Size.FILL, paint)
    return result.clicked, result.hovered


# -- sidebar ---------------------------------------------------------------


def library(ui, state):
    """Navigation and playlists: in the sidebar, or in a drawer when narrow."""
    for i, (label, icon) in enumerate(NAV_ITEMS):
        if ui.nav_item(label, icon=icon, selected=state.nav == i, group="nav"):
            state.nav = i
            state.drawer = False

    with ui.box(height=cui.Size.px(14)):
        pass

    with ui.row(pad_right=4, align=cui.Align.CENTER):
        with ui.box(width=cui.Size.FILL):
            ui.nav_section("Your library")
        ui.icon_button(cui.Icon.PLUS, size=cui.ControlSize.SM, tooltip="New playlist")

    with ui.id("library"):
        for i, playlist in enumerate(PLAYLISTS):
            with ui.id(i):
                with ui.box(dir=cui.Dir.STACK, width=cui.Size.FILL, height=cui.Size.px(52)):
                    clicked, state.playlist_hover[i] = row_background(
                        ui, state.playlist_hover[i], state.playlist == i
                    )
                    if clicked:
                        state.playlist = i
                        state.drawer = False
                    with ui.row(
                        width=cui.Size.FILL,
                        height=cui.Size.FILL,
                        pad_x=8,
                        gap=12,
                        align=cui.Align.CENTER,
                    ):
                        cover(ui, "art", playlist.art, 38, 8)
                        with ui.column(gap=0, width=cui.Size.FILL):
                            ui.text(playlist.name, font=cui.MEDIUM, size=13, nowrap=True)
                            ui.text(playlist.songs, size=12, color=TEXT_MUTED, nowrap=True)


def sidebar(ui, state):
    with ui.column(
        width=cui.Size.px(248),
        height=cui.Size.FILL,
        bg=SURFACE_MUTED,
        pad=12,
        gap=2,
    ):
        with ui.row(
            gap=10,
            pad_x=6,
            pad_top=4,
            pad_bottom=14,
            align=cui.Align.CENTER,
        ):
            with ui.box(
                width=cui.Size.px(26),
                height=cui.Size.px(26),
                radius=13,
                bg=ACCENT,
                dir=cui.Dir.STACK,
                align=cui.Align.CENTER,
                justify=cui.Justify.CENTER,
            ):
                ui.icon(cui.Icon.AUDIO_LINES, 14, ACCENT_FOREGROUND)
            ui.text("Tempo", font=cui.MEDIUM, size=15)
        library(ui, state)


# -- main content ----------------------------------------------------------


def more_menu(ui):
    ui.menu_item("Add to queue", icon=cui.Icon.LIST)
    ui.menu_item("Share", icon=cui.Icon.SHARE_2)


def hero(ui, state):
    narrow = compact(ui)
    with ui.row(
        width=cui.Size.FILL,
        gap=20 if narrow else 28,
        align=cui.Align.END,
        wrap=True,
    ):
        art = 148 if narrow else 196
        ui.canvas(
            "hero-art",
            cui.Size.px(art),
            cui.Size.px(art),
            paint_art(ui, 0, 16),
        )
        with ui.column(gap=10, width=cui.Size.FILL, min_width=260):
            ui.text(
                "Late Night Coding",
                font=cui.DISPLAY,
                size=32 if narrow else 44,
                line_height=1.1,
            )
            ui.text(
                "Warm synths and steady beats for the hours after everyone has logged off.",
                color=TEXT_SECONDARY,
            )
            with ui.row(gap=8, align=cui.Align.CENTER):
                ui.avatar("Mara Quinn", size=22)
                ui.text("Mara Quinn", font=cui.MEDIUM, size=13)
                ui.text("·  48 songs  ·  3 h 12 min", size=13, color=TEXT_MUTED)
            with ui.box(height=cui.Size.px(4)):
                pass
            with ui.row(gap=8, align=cui.Align.CENTER, wrap=True):
                label, icon = play_pause(state)
                if ui.button(
                    label,
                    icon=icon,
                    variant=cui.ButtonVariant.PRIMARY,
                    size=cui.ControlSize.LG,
                ):
                    toggle_paused(state)
                if ui.button(
                    "Shuffle",
                    icon=cui.Icon.SHUFFLE,
                    size=cui.ControlSize.LG,
                    variant=(
                        cui.ButtonVariant.SECONDARY
                        if state.shuffle
                        else cui.ButtonVariant.OUTLINE
                    ),
                ):
                    state.shuffle = not state.shuffle
                ui.icon_button(cui.Icon.HEART, size=cui.ControlSize.LG, tooltip="Save to library")
                ui.icon_button(cui.Icon.DOWNLOAD, size=cui.ControlSize.LG, tooltip="Download")
                ui.menu(
                    "More",
                    icon=cui.Icon.ELLIPSIS,
                    icon_only=True,
                    variant=cui.ButtonVariant.GHOST,
                    body=more_menu,
                )


def track_row(ui, state, index, show_album):
    track = TRACKS[index]
    playing = state.playing == index
    with ui.id(index):
        with ui.box(
            dir=cui.Dir.STACK,
            width=cui.Size.FILL,
            height=cui.Size.px(56),
        ):
            clicked, state.track_hover[index] = row_background(
                ui, state.track_hover[index], playing
            )
            if clicked:
                play_track(state, index)
            with ui.row(
                width=cui.Size.FILL,
                height=cui.Size.FILL,
                pad_x=14,
                gap=14,
                align=cui.Align.CENTER,
            ):
                if playing and not state.paused:
                    ui.canvas(
                        "eq",
                        cui.Size.px(18),
                        cui.Size.px(16),
                        paint_eq(ui, state.time),
                    )
                else:
                    ui.text(
                        str(index + 1),
                        size=13,
                        color=ACCENT if playing else TEXT_MUTED,
                        width=cui.Size.px(18),
                        align=cui.TextAlign.CENTER,
                        tabular=True,
                    )
                with ui.row(gap=12, width=cui.Size.FILL, align=cui.Align.CENTER):
                    cover(ui, "art", track.art, 40, 8)
                    with ui.column(gap=1, width=cui.Size.FILL):
                        ui.text(
                            track.title,
                            font=cui.MEDIUM,
                            nowrap=True,
                            color=ACCENT if playing else FOREGROUND,
                        )
                        ui.text(
                            track.artist,
                            size=13,
                            color=TEXT_SECONDARY,
                            nowrap=True,
                        )
                if show_album:
                    ui.text(
                        track.album,
                        size=13,
                        color=TEXT_SECONDARY,
                        width=cui.Size.px(180),
                        nowrap=True,
                    )
                like_button(ui, state, index)
                ui.text(
                    fmt_time(track.seconds),
                    size=13,
                    color=TEXT_SECONDARY,
                    width=cui.Size.px(44),
                    align=cui.TextAlign.RIGHT,
                    tabular=True,
                )


def track_list(ui, state):
    show_album = ui.context.size[0] >= 600  # a phone shows the title, the artist and the length
    with ui.column(width=cui.Size.FILL, gap=2):
        with ui.row(
            width=cui.Size.FILL,
            pad_x=14,
            pad_bottom=8,
            gap=14,
            align=cui.Align.CENTER,
        ):
            ui.text(
                "#",
                size=12,
                color=TEXT_MUTED,
                width=cui.Size.px(18),
                align=cui.TextAlign.CENTER,
            )
            ui.text("Title", size=12, color=TEXT_MUTED, width=cui.Size.FILL)
            if show_album:
                ui.text("Album", size=12, color=TEXT_MUTED, width=cui.Size.px(180))
            with ui.box(width=cui.Size.px(28)):
                pass
            with ui.box(width=cui.Size.px(44), align=cui.Align.END):
                ui.icon(cui.Icon.CLOCK, 14, TEXT_MUTED)
        ui.separator()
        with ui.box(height=cui.Size.px(6)):
            pass
        with ui.id("tracks"):
            for i in range(len(TRACKS)):
                track_row(ui, state, i, show_album)


def made_for_you(ui):
    with ui.row(width=cui.Size.FILL, align=cui.Align.CENTER):
        ui.text("Made for you", font=cui.DISPLAY, size=20, width=cui.Size.FILL)
        ui.button(
            "Show all",
            variant=cui.ButtonVariant.GHOST,
            size=cui.ControlSize.SM,
            icon_right=cui.Icon.ARROW_RIGHT,
        )
    with ui.box(
        dir=cui.Dir.GRID,
        columns=4,
        min_column_width=160,
        gap=16,
        width=cui.Size.FILL,
    ):
        for i, (name, description) in enumerate(MIXES):
            with ui.id(i):
                with ui.card(pad=12, gap=10, hoverable=True):
                    ui.canvas(
                        "art",
                        cui.Size.FILL,
                        cui.Size.px(150),
                        paint_art(ui, (i + 2) % len(PALETTES), 10),
                    )
                    with ui.column(gap=2, width=cui.Size.FILL):
                        ui.text(name, font=cui.MEDIUM, nowrap=True)
                        ui.text(description, size=12, color=TEXT_SECONDARY, nowrap=True)


# -- transport -------------------------------------------------------------


def transport(ui, state, track):
    with ui.column(width=cui.Size.FILL, gap=6, align=cui.Align.CENTER):
        with ui.row(gap=10, align=cui.Align.CENTER):
            if ui.icon_button(
                cui.Icon.SHUFFLE,
                size=cui.ControlSize.SM,
                selected=state.shuffle,
                color=ACCENT if state.shuffle else TRANSPARENT,
                tooltip="Shuffle",
            ):
                state.shuffle = not state.shuffle
            if ui.icon_button(cui.Icon.SKIP_BACK, tooltip="Previous"):
                skip_track(state, -1)
            play_pause_icon_button(ui, state)
            if ui.icon_button(cui.Icon.SKIP_FORWARD, tooltip="Next"):
                skip_track(state, 1)
            ui.icon_button(cui.Icon.REPEAT, size=cui.ControlSize.SM, tooltip="Repeat")
        with ui.row(width=cui.Size.FILL, gap=12, align=cui.Align.CENTER):
            ui.text(
                fmt_time(int(state.position)),
                size=12,
                color=TEXT_MUTED,
                tabular=True,
                width=cui.Size.px(36),
                align=cui.TextAlign.RIGHT,
            )
            state.position = ui.slider(
                "##position",
                value=state.position,
                minimum=0,
                maximum=track.seconds,
                width=cui.Size.FILL,
            )
            ui.text(
                fmt_time(track.seconds),
                size=12,
                color=TEXT_MUTED,
                tabular=True,
                width=cui.Size.px(36),
            )


def volume_controls(ui, state):
    with ui.row(
        width=cui.Size.px(300),
        gap=8,
        align=cui.Align.CENTER,
        justify=cui.Justify.END,
    ):
        ui.icon_button(cui.Icon.MIC, size=cui.ControlSize.SM, tooltip="Lyrics")
        ui.icon_button(cui.Icon.LIST, size=cui.ControlSize.SM, tooltip="Queue")
        ui.icon(
            cui.Icon.VOLUME_2 if state.volume > 0 else cui.Icon.VOLUME_X,
            16,
            TEXT_SECONDARY,
        )
        state.volume = ui.slider(
            "##volume",
            value=state.volume,
            minimum=0,
            maximum=100,
            width=cui.Size.px(110),
        )


def player_bar(ui, state):
    track = TRACKS[state.playing]
    narrow = compact(ui)
    with ui.row(
        width=cui.Size.FILL,
        height=cui.Size.px(72 if narrow else 84),
        pad_x=12 if narrow else 20,
        gap=8 if narrow else 24,
        align=cui.Align.CENTER,
        bg=SURFACE,
    ):
        with ui.row(
            width=cui.Size.FILL if narrow else cui.Size.px(300),
            gap=12,
            align=cui.Align.CENTER,
        ):
            cover(ui, "now-art", track.art, 52, 10)
            with ui.column(gap=2, width=cui.Size.FILL):
                ui.text(track.title, font=cui.MEDIUM, nowrap=True)
                ui.text(track.artist, size=12, color=TEXT_SECONDARY, nowrap=True)
            like_button(ui, state, state.playing)

        if narrow:  # a mini player: play and skip; the full controls need the width
            play_pause_icon_button(ui, state)
            if ui.icon_button(cui.Icon.SKIP_FORWARD, tooltip="Next"):
                skip_track(state, 1)
            return

        transport(ui, state, track)
        volume_controls(ui, state)


# -- frame -----------------------------------------------------------------


def frame(ui, state):
    tick(ui, state)

    if not ui.wants_keyboard() and ui.key_pressed(cui.Key.KEY_SPACE):
        toggle_paused(state)

    with ui.column(width=cui.Size.FILL, height=cui.Size.FILL, bg=BACKGROUND):
        narrow = compact(ui)
        if not narrow:
            state.drawer = False
        with ui.row(width=cui.Size.FILL, height=cui.Size.FILL, align=cui.Align.STRETCH):
            if not narrow:
                sidebar(ui, state)
                ui.separator()
            with ui.column(width=cui.Size.FILL):
                with ui.row(
                    width=cui.Size.FILL,
                    pad_x=12 if narrow else 32,
                    pad_y=14,
                    gap=8,
                    align=cui.Align.CENTER,
                ):
                    if narrow:
                        if ui.icon_button(cui.Icon.MENU, tooltip="Library"):
                            state.drawer = True
                    else:
                        ui.icon_button(cui.Icon.CHEVRON_LEFT, tooltip="Back")
                        ui.icon_button(cui.Icon.CHEVRON_RIGHT, tooltip="Forward")
                    with ui.box(width=cui.Size.grow(4), max_width=320):
                        typed = ui.search(
                            "search",
                            value=state.search,
                            placeholder="Songs, artists, podcasts",
                        )
                        state.search = typed.text
                    ui.spacer()
                    ui.icon_button(cui.Icon.BELL, tooltip="What's new")
                    ui.avatar("Mara Quinn", size=30)
                with ui.scroll(
                    id="main",
                    pad=16 if narrow else 32,
                    gap=20 if narrow else 28,
                    fade_edges=True,
                ):
                    hero(ui, state)
                    track_list(ui, state)
                    made_for_you(ui)
        ui.separator()
        player_bar(ui, state)

    state.drawer = ui.sheet(
        "Tempo",
        open=state.drawer,
        side=cui.Side.LEFT,
        size=300,
        body=lambda drawer_ui: library(drawer_ui, state),
    )


def main():
    parser = argparse.ArgumentParser(description="Run a PYCUI example.")
    parser.add_argument(
        "--shot", metavar="PNG",
        help="render offscreen to this PNG instead of opening a window",
    )
    parser.add_argument(
        "--frames", type=int, default=3,
        help="frames rendered before the screenshot (default: 3)",
    )
    parser.add_argument("--dark", action="store_true", help="force the dark theme")
    parser.add_argument("--light", action="store_true", help="force the light theme")
    args = parser.parse_args()

    # Tempo is dark unless --light is given; --dark wins if both are passed.
    theme = (
        cui.ThemeMode.LIGHT
        if args.light and not args.dark
        else cui.ThemeMode.DARK
    )
    state = State()

    if args.shot:
        path = Path(args.shot)
        path.parent.mkdir(parents=True, exist_ok=True)
        context = cui.Context.create(
            renderer=cui.SoftwareRenderer(),
            theme=theme,
            accent=cui.Accent.CORAL,
        )
        context.set_viewport(1440, 1180, 1.0)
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
        title="Tempo",
        width=1440,
        height=1180,
        theme=theme,
        accent=cui.Accent.CORAL,
    )


if __name__ == "__main__":
    main()
