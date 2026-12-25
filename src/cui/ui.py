"""The friendly, Pythonic facade over CUI's immediate-mode API.

    with ui.column(pad=24, gap=12):
        ui.heading("Settings", level=2)
        notify = ui.switch("Notifications", value=notify)
        name = ui.text_input("name", value=name, label="Name").text

Every method maps onto one CUI component.  Containers are context managers, so
the C ``begin``/``end`` pair cannot get out of balance, even when the body
raises.  Components whose C form returns the new state of a value return that
value directly: a switch returns a bool, a slider a float, a select an index.

The lower-level surface — one function per CUI function, option structs as
keyword arguments — is still reachable as ``ui.api`` or by importing
``cui._api``.
"""

from __future__ import annotations

import functools
from typing import Any, Callable, Iterable, Sequence

from . import _api
from ._cui import Context
from ._gen.constants import Token
from ._types import Color, Date, Rect, Size, TextResult

_FOREGROUND = Color.token(Token.FOREGROUND)


class _Block:
    """A container opened by a ``with`` statement."""

    def __init__(self, ui: "UI", begin: Callable[[], Any], end: Callable[[], Any]):
        self._ui = ui
        self._begin = begin
        self._end = end
        self.result: Any = None

    def __enter__(self) -> "_Block":
        self.result = self._begin()
        return self

    def __exit__(self, exc_type, exc, tb) -> bool:
        self._end()
        return False

    def __getattr__(self, name: str) -> Any:
        return getattr(self._ui, name)


class _Card(_Block):
    """A card; ``clicked`` is available once the block has closed."""

    @property
    def clicked(self) -> bool:
        return bool(self.result)

    def __enter__(self) -> "_Card":
        self.result = self._begin()
        return self


class _Scope:
    """An identity or disabled scope: ``with ui.id('row3'):``."""

    def __init__(self, push: Callable[[], Any], pop: Callable[[], Any]):
        self._push = push
        self._pop = pop

    def __enter__(self) -> "_Scope":
        self._push()
        return self

    def __exit__(self, exc_type, exc, tb) -> bool:
        self._pop()
        return False


class _Split(_Block):
    """A resizable split view; call :meth:`next` before the second pane."""

    @property
    def ratio(self) -> float:
        """The split ratio after the user dragged the divider."""
        return float(self.result) if self.result is not None else 0.0

    def next(self) -> None:
        self._ui.context.split_next()

    def __exit__(self, exc_type, exc, tb) -> bool:
        self.result = self._ui.context.split_end()
        return False


class _Table(_Block):
    """A table; ``row()`` starts a row, then use ``cell()`` / ``cell_text()``."""

    def row(self, selected: bool = False) -> bool:
        return _api.table_row(self._ui.context, selected)

    def cell(self) -> None:
        _api.table_cell(self._ui.context)

    def cell_text(self, text: str) -> None:
        _api.table_cell_text(self._ui.context, text)


class _Clip:
    """A clip rectangle for custom painting: ``with ui.clip(rect):``."""

    def __init__(self, context: Context, rect: Rect):
        self._context = context
        self._rect = rect

    def __enter__(self) -> "_Clip":
        _api.push_clip(self._context, self._rect)
        return self

    def __exit__(self, exc_type, exc, tb) -> bool:
        _api.pop_clip(self._context)
        return False


class UI:
    """The component API, bound to one :class:`cui.Context`."""

    __slots__ = ("_ctx", "_cache")

    def __init__(self, context: Context):
        self._ctx = context
        self._cache: dict[str, Any] = {}

    def __repr__(self):
        return f"<cui.UI {self._ctx!r}>"

    # -- escape hatches ----------------------------------------------------

    @property
    def context(self) -> Context:
        """The underlying :class:`cui.Context` (frame control, ids, rendering)."""
        return self._ctx

    @property
    def api(self):
        """The generated low-level module, for components without a facade yet."""
        return _api

    def __getattr__(self, name: str):
        # Fall back to the generated wrapper layer so every CUI function is
        # reachable as ui.<name>(...) without needing a facade method.
        cached = self._cache.get(name)
        if cached is not None:
            return cached
        function = getattr(_api, name, None)
        if function is None or name.startswith("_"):
            raise AttributeError(name)
        bound = functools.partial(function, self._ctx)
        self._cache[name] = bound
        return bound

    # -- containers --------------------------------------------------------

    def column(self, **opts) -> _Block:
        """A vertical box (CUI's default direction)."""
        return _Block(self, lambda: _api.column_begin(self._ctx, **opts), lambda: _api.box_end(self._ctx))

    def row(self, **opts) -> _Block:
        """A horizontal box; ``gap`` and ``align`` do most of the work."""
        return _Block(self, lambda: _api.row_begin(self._ctx, **opts), lambda: _api.box_end(self._ctx))

    def box(self, dir: int | None = None, **opts) -> _Block:
        """Any box: pick the direction with ``dir=Dir.ROW`` or ``Dir.GRID``."""
        if dir is None:
            return _Block(self, lambda: _api.box_begin(self._ctx, **opts), lambda: _api.box_end(self._ctx))
        return _Block(
            self,
            lambda: _api.box_begin(self._ctx, dir=dir, **opts),
            lambda: _api.box_end(self._ctx),
        )

    def grid(self, columns: int = 2, **opts) -> _Block:
        """A grid with a fixed column count."""
        from ._gen.constants import Dir

        return _Block(
            self,
            lambda: _api.box_begin(self._ctx, dir=Dir.GRID, columns=columns, **opts),
            lambda: _api.box_end(self._ctx),
        )

    def card(self, **opts) -> _Card:
        """A bordered surface. ``with ui.card() as card:`` then ``card.clicked``."""
        return _Card(self, lambda: _api.card_begin(self._ctx, **opts), lambda: _api.card_end(self._ctx))

    def scroll(self, **opts) -> _Block:
        """A scroll area with smooth scrolling and overlay scrollbars."""
        return _Block(self, lambda: _api.scroll_begin(self._ctx, **opts), lambda: _api.scroll_end(self._ctx))

    def split(self, id: str, ratio: float = 0.0, **opts) -> _Split:
        """A resizable split view; call ``split.next()`` between the two panes."""
        return _Split(
            self,
            lambda: self._ctx.split_begin(id, ratio, **opts),
            lambda: self._ctx.split_end(),
        )

    def table(self, id: str, columns, **opts) -> _Table:
        """A table; ``with ui.table(...) as table:`` then ``table.row()``."""
        return _Table(
            self,
            lambda: _api.table_begin(self._ctx, id, columns, **opts),
            lambda: _api.table_end(self._ctx),
        )

    def context_menu(self, id: str, *, body: Callable[["UI"], None]) -> bool:
        """A right-click menu anchored to the previous component."""
        visible = _api.context_menu_begin(self._ctx, id)
        if visible:
            body(self)
        _api.context_menu_end(self._ctx)
        return bool(visible)

    def toolbar(self, id: str, **opts) -> _Block:
        return _Block(self, lambda: _api.toolbar_begin(self._ctx, id, **opts), lambda: _api.toolbar_end(self._ctx))

    def title_bar(self, id: str = "title", **opts) -> _Block:
        """The window's title bar, drawn by the app (use with ``custom_title_bar=True``)."""
        return _Block(
            self,
            lambda: _api.title_bar_begin(self._ctx, id, **opts),
            lambda: _api.title_bar_end(self._ctx),
        )

    def skeleton_group(self, **opts) -> _Block:
        """Placeholders inside share one shine (a dither sweep with ``dither=True``)."""
        return _Block(
            self,
            lambda: _api.skeleton_group_begin(self._ctx, **opts),
            lambda: _api.skeleton_group_end(self._ctx),
        )

    def id(self, value: str | int) -> _Scope:
        """Scope the identity of the widgets inside, like CUI's ``push_id``."""
        return _Scope(lambda: self._ctx.push_id(value), self._ctx.pop_id)

    def disabled(self, disabled: bool = True) -> _Scope:
        """Draw the components inside in their disabled state."""
        return _Scope(lambda: self._ctx.push_disabled(disabled), self._ctx.pop_disabled)

    def click_on_press(self, enabled: bool = True) -> _Scope:
        """Trigger clicks on mouse press (or back on release) inside the block."""
        return _Scope(
            lambda: _api.push_click_on_press(self._ctx, enabled),
            lambda: _api.pop_click_on_press(self._ctx),
        )

    # -- text --------------------------------------------------------------

    def text(self, text: str, **opts) -> None:
        _api.text(self._ctx, text, **opts)

    def heading(self, text: str, level: int = 1) -> None:
        _api.heading(self._ctx, text, level)

    def label(self, text: str, **opts) -> None:
        # `label` has no options of its own in CUI; text_opts still apply.
        _api.text(self._ctx, text, **opts)

    def secondary(self, text: str) -> None:
        _api.secondary(self._ctx, text)

    def muted(self, text: str) -> None:
        _api.muted(self._ctx, text)

    def code(self, text: str) -> None:
        _api.code(self._ctx, text)

    def kbd(self, keys: str) -> None:
        _api.kbd(self._ctx, keys)

    def link(self, text: str) -> bool:
        return _api.link(self._ctx, text)

    def icon(self, icon: str, size: float = 16.0, color: Color | None = None) -> None:
        _api.icon(self._ctx, icon, size, color)

    def separator(self) -> None:
        _api.separator(self._ctx)

    def spacer(self) -> None:
        _api.spacer(self._ctx)

    def gap(self, size: float) -> None:
        _api.gap(self._ctx, size)

    # -- buttons -----------------------------------------------------------

    def button(
        self,
        label: str,
        *,
        variant: int | None = None,
        icon: str | None = None,
        disabled: bool = False,
        **opts,
    ) -> bool:
        """A button; true on the frame it is clicked."""
        return _api.button(
            self._ctx, label, variant=variant, icon=icon, disabled=disabled, **opts
        )

    def icon_button(
        self,
        icon: str,
        *,
        variant: int | None = None,
        disabled: bool = False,
        **opts,
    ) -> bool:
        """A square button with only an icon (give it a tooltip in ``opts``)."""
        return _api.icon_button(self._ctx, icon, variant=variant, disabled=disabled, **opts)

    def link_button(self, label: str, **opts) -> bool:
        return _api.button(self._ctx, label, variant=6, **opts)

    # -- selection ---------------------------------------------------------

    def checkbox(self, label: str, value: bool = False, **opts) -> bool:
        """A checkbox; returns the new value."""
        return _api.checkbox(self._ctx, label, value=value, **opts)[1]

    def switch(self, label: str, value: bool = False, **opts) -> bool:
        """A switch; returns the new value."""
        return _api.switch(self._ctx, label, value=value, **opts)[1]

    def radio(self, label: str, value: int, option: int, **opts) -> int:
        """One radio button; returns the selected index."""
        return _api.radio(self._ctx, label, option, value=value, **opts)[1]

    def radio_group(self, id: str, items: Sequence[str], index: int = 0) -> int:
        return _api.radio_group(self._ctx, id, items, index=index)[1]

    def slider(
        self,
        label: str,
        value: float = 0.0,
        minimum: float = 0.0,
        maximum: float = 100.0,
        **opts,
    ) -> float:
        """A slider; returns the new value."""
        return _api.slider(self._ctx, label, minimum, maximum, value=value, **opts)[1]

    def range_slider(
        self,
        label: str,
        lo: float,
        hi: float,
        minimum: float = 0.0,
        maximum: float = 100.0,
    ) -> tuple[float, float]:
        changed, low, high = _api.range_slider(self._ctx, label, lo, hi, minimum, maximum)
        return (low, high)

    def rating(self, id: str, max: int = 5, value: int = 0) -> int:
        return _api.rating(self._ctx, id, max, value=value)[1]

    def segmented(self, id: str, items: Sequence[str], index: int = 0, **opts) -> int:
        return _api.segmented(self._ctx, id, items, index=index, **opts)[1]

    def chip(self, label: str, selected: bool = False, **opts) -> bool:
        return _api.chip(self._ctx, label, selected=selected, **opts)[1]

    def toggle_group(self, id: str, labels: Sequence[str], values=False, **opts):
        """A row of toggles; returns the new values (a bool or a list)."""
        return _api.toggle_group(self._ctx, id, labels, values=values, **opts)[1]

    # -- text input --------------------------------------------------------

    def text_input(self, id: str, value: str = "", **opts) -> TextResult:
        """Single-line text field; the result carries the edited text and flags."""
        return _api.input(self._ctx, id, text=value, **opts)

    # `input` is CUI's name for the same component.
    input_text = text_input

    def textarea(self, id: str, value: str = "", **opts) -> TextResult:
        return _api.textarea(self._ctx, id, text=value, **opts)

    def search(self, id: str, value: str = "", **opts) -> TextResult:
        return _api.search(self._ctx, id, text=value, **opts)

    def tag_input(self, id: str, value: str = "", **opts) -> TextResult:
        return _api.tag_input(self._ctx, id, text=value, **opts)

    def number(
        self,
        id: str,
        value: float = 0.0,
        minimum: float = 0.0,
        maximum: float = 100.0,
        **opts,
    ) -> float:
        return _api.number(self._ctx, id, minimum, maximum, value=value, **opts)[1]

    def money_input(self, id: str, value: float = 0.0, **opts) -> float:
        return _api.money_input(self._ctx, id, value=value, **opts)[1]

    def inline_edit(self, id: str, value: str = "", **opts) -> TextResult:
        return _api.inline_edit(self._ctx, id, text=value, **opts)

    # -- pickers -----------------------------------------------------------

    def select(self, id: str, items: Sequence[str], index: int = 0, **opts) -> int:
        """A select/dropdown; returns the selected index."""
        return _api.select(self._ctx, id, items, index=index, **opts)[1]

    def multi_select(self, id: str, items: Sequence[str], selected=False, **opts):
        return _api.multi_select(self._ctx, id, items, selected=selected, **opts)[1]

    def tabs(self, id: str, items: Sequence[str], index: int = 0, **opts) -> int:
        """Tab strip; returns the selected index."""
        return _api.tabs(self._ctx, id, items, index=index, **opts)[1]

    def date_picker(self, id: str, value: Date | None = None, **opts) -> Date:
        return _api.date_picker(self._ctx, id, value=value, **opts)[1]

    def calendar(self, id: str, value: Date | None = None) -> Date:
        return _api.calendar(self._ctx, id, value=value)[1]

    def color_picker(self, id: str, value: Color | None = None) -> Color:
        return _api.color_picker(self._ctx, id, value=value)[1]

    def time_picker(self, id: str, hour: int = 0, minute: int = 0, **opts):
        return _api.time_picker(self._ctx, id, hour, minute, **opts)

    # -- navigation --------------------------------------------------------

    def nav_item(self, label: str, **opts) -> bool:
        return _api.nav_item(self._ctx, label, **opts)

    def nav_section(self, title: str) -> None:
        _api.nav_section(self._ctx, title)

    def breadcrumb(self, items: Sequence[str]) -> int:
        """Returns the clicked index, or -1."""
        return _api.breadcrumb(self._ctx, items)

    def pagination(self, id: str, page_count: int, page: int = 0) -> int:
        return _api.pagination(self._ctx, id, page_count, page=page)[1]

    def stepper(self, steps: Sequence[str], current: int) -> None:
        _api.stepper(self._ctx, steps, current)

    # -- data display ------------------------------------------------------

    def badge(self, text: str, **opts) -> None:
        _api.badge(self._ctx, text, **opts)

    def avatar(self, name: str, **opts) -> None:
        _api.avatar(self._ctx, name, **opts)

    def progress(self, value: float, **opts) -> None:
        """A progress bar; ``value`` is 0..1."""
        _api.progress(self._ctx, value, **opts)

    def spinner(self, size: float = 16.0, **opts) -> None:
        _api.spinner(self._ctx, size, **opts)

    def skeleton(self, width: float = 200.0, height: float = 12.0) -> None:
        _api.skeleton(self._ctx, width, height)

    def alert(self, title: str, **opts) -> None:
        _api.alert(self._ctx, title, **opts)

    def toast(self, title: str, **opts) -> None:
        _api.toast(self._ctx, title, **opts)

    def metric(self, label: str, value: str, **opts) -> None:
        _api.metric(self._ctx, label, value, **opts)

    def empty_state(self, title: str, **opts) -> bool:
        """An empty view; returns true when its action button was clicked."""
        return _api.empty_state(self._ctx, title, **opts)

    def tooltip(self, text: str) -> None:
        """Attach a tooltip to the previous component."""
        _api.tooltip(self._ctx, text)

    def image(self, texture: int, rect: Rect, **opts) -> None:
        _api.image(self._ctx, texture, rect, **opts)

    # -- charts and custom paint ------------------------------------------

    def canvas(self, id: str, width, height, paint: Callable[[Rect], None], **opts) -> Any:
        """A box painted by ``paint(rect)`` while the frame is drawn.

        Draw with this same ``ui`` inside the callback; the callback runs after
        layout, so the rectangle is final.  ``focusable=True`` lets the canvas
        take keyboard focus and ``component_input=True`` routes keys and text
        to it (``ui.input_repeated()``, ``ui.key_action_down(...)``).
        """
        return self._ctx.canvas(id, width, height, paint, **opts)

    def line_chart(self, id: str, series, **opts) -> None:
        """A line chart from :class:`cui.Series` values."""
        self._ctx.line_chart(id, series, **opts)

    def bar_chart(self, id: str, series, **opts) -> None:
        """A bar chart from :class:`cui.Series` values."""
        self._ctx.bar_chart(id, series, **opts)

    def donut_chart(self, id: str, values, labels=None, **opts) -> None:
        """A donut chart from values and their labels."""
        self._ctx.donut_chart(id, values, labels, **opts)

    def dot_chart(self, id: str, series, count: int = 0, **opts):
        """A dot-matrix chart from :class:`cui.DotSeries` values."""
        return self._ctx.dot_chart(id, series, count, **opts)

    def event_track(self, id: str, times, capacity: int, minimum: float, maximum: float,
                    selected: int = -1, **opts):
        """A draggable event track; returns an :class:`cui.EventTrackResult`."""
        return self._ctx.event_track(id, times, capacity, minimum, maximum, selected, **opts)

    # -- immediate drawing, for canvas paint callbacks ---------------------

    def draw_rect(self, rect: Rect, fill: Color, radius=0.0) -> None:
        _api.draw_rect(self._ctx, rect, radius, fill)

    def draw_rect_border(self, rect: Rect, fill: Color, border: Color,
                         radius=0.0, border_width: float = 1.0) -> None:
        _api.draw_rect_border(self._ctx, rect, radius, fill, border, border_width)

    def draw_rect_gradient(self, rect: Rect, top: Color, bottom: Color, radius=0.0) -> None:
        _api.draw_rect_gradient(self._ctx, rect, radius, top, bottom)

    def draw_shadow(self, rect: Rect, blur: float, spread: float, offset,
                    color: Color, radius=0.0) -> None:
        _api.draw_shadow(self._ctx, rect, radius, blur, spread, offset, color)

    def draw_line(self, a, b, thickness: float, color: Color) -> None:
        _api.draw_line(self._ctx, a, b, thickness, color)

    def draw_polyline(self, points, thickness: float, color: Color, closed: bool = False) -> None:
        self._ctx.draw_polyline(points, thickness, color, closed)

    def draw_polygon(self, points, color: Color) -> None:
        self._ctx.draw_polygon(points, color)

    def draw_circle(self, center, radius: float, color: Color) -> None:
        _api.draw_circle(self._ctx, center, radius, color)

    def draw_arc(self, center, radius: float, a0: float, a1: float,
                 thickness: float, color: Color) -> None:
        _api.draw_arc(self._ctx, center, radius, a0, a1, thickness, color)

    def draw_text(self, text: str, pos, color: Color | None = None,
                  font: int = 0, size: float = 13.0) -> None:
        encoded = text.encode("utf-8")
        _api.draw_text(self._ctx, font, size, pos, color if color is not None else _FOREGROUND,
                       text, len(encoded))

    def draw_icon(self, icon: str, rect: Rect, size: float, color: Color) -> None:
        _api.draw_icon(self._ctx, icon, rect, size, color)

    def clip(self, rect: Rect) -> _Clip:
        """Clip custom painting to ``rect`` for the duration of the block."""
        return _Clip(self._ctx, rect)

    # -- overlays (callback style) ----------------------------------------

    def dialog(self, title: str, *, open: bool, body: Callable[["UI"], None] | None = None, **opts) -> bool:
        """A modal dialog. Returns the new ``open`` state."""
        visible, new_open = _api.dialog_begin(self._ctx, title, open=open, **opts)
        if visible and body is not None:
            body(self)
        _api.dialog_end(self._ctx)
        return bool(new_open)

    def sheet(self, title: str, *, open: bool, body: Callable[["UI"], None] | None = None, **opts) -> bool:
        visible, new_open = _api.sheet_begin(self._ctx, title, open=open, **opts)
        if visible and body is not None:
            body(self)
        _api.sheet_end(self._ctx)
        return bool(new_open)

    def menu(self, label: str, *, body: Callable[["UI"], None], **opts) -> bool:
        """A dropdown menu anchored to the previous component."""
        visible = _api.menu_begin(self._ctx, label, **opts)
        if visible:
            body(self)
        _api.menu_end(self._ctx)
        return bool(visible)

    def user_menu(self, name: str, *, body: Callable[["UI"], None], **opts) -> bool:
        """A user menu with an avatar, name and status."""
        visible = _api.user_menu_begin(self._ctx, name, **opts)
        if visible:
            body(self)
        _api.user_menu_end(self._ctx)
        return bool(visible)

    def reasoning(self, id: str, *, body: Callable[["UI"], None] | None = None, **opts) -> bool:
        """A collapsible reasoning block."""
        visible = _api.reasoning_begin(self._ctx, id, **opts)
        if visible and body is not None:
            body(self)
        _api.reasoning_end(self._ctx)
        return bool(visible)

    def popover(self, id: str, *, body: Callable[["UI"], None], **opts) -> None:
        visible = _api.popover_begin(self._ctx, id, **opts)
        if visible:
            body(self)
        _api.popover_end(self._ctx)

    def accordion(self, title: str, *, open: bool = False, body: Callable[["UI"], None] | None = None, **opts) -> bool:
        visible, new_open = _api.accordion_begin(self._ctx, title, open=open, **opts)
        if visible and body is not None:
            body(self)
        _api.accordion_end(self._ctx)
        return bool(new_open)

    def menu_item(self, label: str, **opts) -> bool:
        """A row inside a menu."""
        return _api.menu_item(self._ctx, label, **opts)

    def menu_separator(self) -> None:
        _api.menu_separator(self._ctx)

    def dialog_footer(self, body: Callable[["UI"], None]) -> None:
        _api.dialog_footer_begin(self._ctx)
        body(self)
        _api.dialog_footer_end(self._ctx)
