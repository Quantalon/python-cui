"""Value classes for the plain data structs that CUI takes as arrays.

GENERATED FILE: produced by tools/gen_cui.py; do not edit by hand.
"""

from __future__ import annotations

from typing import NamedTuple


class Candle(NamedTuple):
    """Candlestick chart: open, high, low and close per period with volume under it, for prices. The wheel zooms around the pointer, dragging (or Shift+wheel) pans, a crosshair shows each candle's values, and the price axis fits the candles in view. Zoomed out past a few points per candle, candles merge per pixel column, so a long history stays fast. When the view shows the newest candle it follows new ones as they are appended. With the chart focused, Left and Right move the crosshair (Shift: ten at a time), Home and End jump to the ends, + and - zoom and 0 fits everything. cui_candlestick(ui, "btc", candles, count, .labels = dates, .overlays = &sma, .overlay_count = 1);"""

    open: float = 0.0
    high: float = 0.0
    low: float = 0.0
    close: float = 0.0
    volume: float = 0.0


class Choice(NamedTuple):
    """Radio cards: larger selectable cards for choices that need a description (plans, templates)."""

    title: str | None = None
    description: str | None = None
    icon: str | None = None
    badge: str | None = None


class Command(NamedTuple):
    """------------------------------------------------------------------------ */ /* Command palette (block)                                                  */ /* ------------------------------------------------------------------------"""

    title: str | None = None
    icon: str | None = None
    group: str | None = None
    shortcut: str | None = None


class CurveKey(NamedTuple):

    x: float = 0.0
    y: float = 0.0
    in_dx: float = 0.0
    in_dy: float = 0.0
    out_dx: float = 0.0
    out_dy: float = 0.0
    mode: int = 0


class FlameSpan(NamedTuple):
    """Flame graph / profiler timeline: time runs left to right, call depth top to bottom (row d holds the spans at depth d). You own the spans, the view and the selection; the component pans and zooms *view and writes *selected. static cui_flame_view view;              (zeroed: fits every span) static int selected = -1; cui_flame_sort(spans, count);            (once, after recording) cui_flame_result r = cui_flame_graph(ui, "profile", spans, count, &view, &selected); if (r.selection_changed && selected >= 0) show_details(&spans[selected]); Times are seconds (any origin; the ruler counts from the earliest span). Spans must be sorted by depth, then start (cui_flame_sort does it), and spans of one depth must not overlap: a child lies within its parent. Only the spans in view are visited (binary searches per row), so captures of 100k spans stay fast; spans thinner than a pixel merge into a neutral run. The spans need to be valid only during the call. color_key picks the color (0: hashed from the name), so the same function keeps its color. Mouse: wheel scrolls overflowing rows; on the ruler or when all rows fit it zooms at the pointer. Ctrl/Cmd+vertical wheel zooms; Shift+wheel or a sideways scroll pans time. Drag pans sideways and up/down. Click selects a span (empty space clears), double-click zooms to fit it (on empty space: fits everything). Hover shows a tooltip: name, duration and its share of the parent (or of the view, at depth 0). Keys when focused: Left/Right move to the previous/next span in the row, Up to the parent, Down to the first child (the view follows); Shift+Left/ Right pan; + and - zoom; Enter or Space zooms to the selection; Home or F fits everything; Esc fits everything, or when already fitted clears the selection. Zooming to a span or fitting animates (snaps with reduced motion). Not included: an aggregated (merged call tree) flame graph mode."""

    name: str | None = None
    start: float = 0.0
    end: float = 0.0
    depth: int = 0
    color_key: int = 0


class GradientStop(NamedTuple):
    """Gradient editor: a color ramp over a checkerboard (so alpha shows) with the stops underneath. You own the stops; the editor edits them in place and keeps them sorted by position. Drag a stop to move it (it may pass its neighbours), drag it off the ramp or press Delete to remove it (never fewer than two), click the ramp or the empty track to add a stop with the color found there. Double click a stop (or Enter on a focused one) to open the color picker; the row under the ramp shows the selected stop's color, location and opacity. Stops are focusable: Tab moves through them, Left and Right nudge (Shift for fine steps)."""

    pos: float = 0.0
    color: Color | None = None


class GridColumn(NamedTuple):
    """A virtualized table for large data: sticky header, resizable and sortable columns, checkbox selection (click, Ctrl+click, Shift+click, Ctrl+A), keyboard navigation and editable cells. Build only the rows in [first, last): int first, last; if (cui_data_grid_begin(ui, "people", cols, 4, count, &first, &last, .selected = sel)) { for (int r = first; r < last; r++) { cui_data_grid_row(ui, r); cui_data_grid_cell_text(ui, people[r].name); ... } cui_data_grid_end(ui); }"""

    title: str | None = None
    width: float = 0.0
    align: int = 0
    sortable: bool = False
    fixed: bool = False
    priority: int = 0
    descending_first: bool = False


class LiveUser(NamedTuple):
    """Live cursors: other people's pointers over the previous component (a canvas, a document, a node editor), each an arrow in their color with a name flag and an optional chat bubble. You pass where each pointer is whenever it changes; the cursors glide there, at the same speed at any frame rate. Positions are points from the component's top-left corner, or canvas points under `view` (the node editor's pan and zoom). Cursors only draw: they take no input and no focus. cui_node_editor_end(ui); cui_live_cursors(ui, "cursors", people, 3, .view = &view);"""

    name: str | None = None
    color: Color | None = None
    tone: int = 0
    x: float = 0.0
    y: float = 0.0
    says: str | None = None
    speaking: bool = False
    away: bool = False
    avatar: int = 0


class MeterPart(NamedTuple):
    """Pattern meter: a stacked usage bar (storage, budgets, quotas) whose parts differ in color and in the density of their dots, so it still reads in grayscale, in print and without telling hues apart. One dot of space parts the parts, and the rest of `total` is free space in the track color. Hovering a part, or its legend entry, steps the others back and shows its name, value and share above the bar; the keyboard does the same with Left and Right. Returns the part shown, or -1."""

    name: str | None = None
    value: float = 0.0
    color: Color | None = None
    density: float = 0.0


class Model(NamedTuple):
    """Model picker: the current model on a button; a list with details opens."""

    name: str | None = None
    detail: str | None = None
    badge: str | None = None
    icon: str | None = None


class PlanStep(NamedTuple):
    """Agent plan: steps with their status on a connected rail, and progress. Reduced motion holds the running glyph still, including in tool calls."""

    title: str | None = None
    detail: str | None = None
    status: int = 0


class PresenceUser(NamedTuple):
    """Presence: who is here now. Overlapping avatars with a colored ring each, that spread out on hover and name themselves."""

    name: str | None = None
    color: Color | None = None
    avatar: int = 0
    idle: bool = False


class PromptSuggestion(NamedTuple):
    """Prompt suggestions: cards to start a conversation with."""

    icon: str | None = None
    title: str | None = None
    detail: str | None = None


class SankeyLink(NamedTuple):
    """Sankey: flows between nodes; columns follow the links from the sources. Slim nodes in the colors you give them, flows shaded from source to target color, and hovering a node or a flow lights its whole path upstream and downstream."""

    from_: int = 0
    to: int = 0
    value: float = 0.0


class SelectionAction(NamedTuple):
    """Selection bar: a floating bar that slides up under the previous component (a list, a table, a grid) while something in it is selected: "3 selected" with a clear button, then labeled actions. Esc clears the selection too. Give it the count, or your array of flags in `selected` and it counts and clears them itself. static const cui_selection_action acts[] = { { CUI_ICON_MOVE, "Move" }, { CUI_ICON_TRASH_2, "Delete", CUI_TONE_DANGER } }; int a = cui_selection_bar(ui, "bulk", 0, acts, 2, .selected = picked, .item_count = n); if (a == 1) delete_picked();"""

    icon: str | None = None
    label: str | None = None
    tone: int = 0


class Source(NamedTuple):
    """Sources: cards for the documents an answer used, and inline citations that show a card on hover. Both return true / the index when clicked."""

    title: str | None = None
    url: str | None = None
    snippet: str | None = None


class SpeedAction(NamedTuple):
    """Speed dial: a round floating action button that fans out related actions. Returns the chosen action index, or -1."""

    icon: str | None = None
    label: str | None = None


class SwipeAction(NamedTuple):
    """Swipe actions: drag a row sideways (or swipe on a trackpad) to reveal actions behind it. A long swipe triggers the first action. The row content goes between begin and end; end returns the chosen action: 0..left_count-1 for left actions, 100 + i for right actions, or -1."""

    icon: str | None = None
    label: str | None = None
    tone: int = 0


class TabBarItem(NamedTuple):
    """Bottom tab bar for compact layouts, with a pill that glides to the selection."""

    icon: str | None = None
    label: str | None = None
    badge: int = 0


class TableColumn(NamedTuple):
    """Table: sortable headers and selectable rows show keyboard focus."""

    title: str | None = None
    width: Size | None = None
    align: int = 0
    sortable: bool = False
    descending_first: bool = False


class TickerItem(NamedTuple):
    """Ticker: items that scroll by continuously, pausing on hover."""

    label: str | None = None
    value: str | None = None
    delta: float = 0.0
    lower_is_better: bool = False


class TocItem(NamedTuple):
    """Table of contents for a scroll area: highlights the section in view on a progress rail, and scrolls to a section when clicked. Put cui_toc_anchor(ui, "anchor") at each heading inside the scroll area, and call cui_toc in the same scope as the scroll area. Returns the active index."""

    title: str | None = None
    anchor: str | None = None
    level: int = 0


class TourStep(NamedTuple):
    """Guided tour: a spotlight on one control at a time, with a card beside it that says what the control does, for onboarding and "what's new". The rest of the window dims; the spotlight glides from one control to the next. Call it after the controls it points at, every frame while *step is 0 or more; it sets *step to -1 when the tour ends. Right or Enter go to the next step, Left goes back and Esc ends the tour. static int step = 0; cui_button(ui, "Export");  steps[1].target = cui_last_id(ui); ... if (step >= 0) cui_tour(ui, "intro", steps, 4, &step);"""

    target: int = 0
    title: str | None = None
    body: str | None = None
    placement: int = 0


class TraceSpan(NamedTuple):

    name: str | None = None
    start: float = 0.0
    end: float = 0.0
    track: int = 0
    depth: int = 0
    color_key: int = 0


class VizItem(NamedTuple):
    """Treemap: rectangles with areas proportional to their values, on neutral tiles graded by size, each with its label, value and share. The accent marks only the hovered or selected tile; an item's own `color` fills its tile instead."""

    label: str | None = None
    value: float = 0.0
    color: Color | None = None

