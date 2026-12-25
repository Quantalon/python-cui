"""CUI 1.6 components through the generated wrappers and the facade."""

from __future__ import annotations

import pytest

import cui
from cui import _api as api


def make(width: float = 1000.0, height: float = 2400.0):
    renderer = cui.SoftwareRenderer()
    context = cui.Context.create(renderer=renderer)
    context.set_viewport(width, height, 1.0)
    return context, cui.UI(context)


def test_model_defaults_are_typed_not_none():
    """Omitted numeric fields of the generated NamedTuples default to 0/0.0/False."""
    user = cui.LiveUser("Ada", x=40.0, y=50.0)
    assert user.avatar == 0
    assert user.speaking is False
    assert user.away is False


def test_cui_16_components_draw():
    context, ui = make()
    view = api.NodeView()
    fmt = api.TextFormat()
    context.begin_frame()
    with ui.column(pad=8, gap=6):
        with ui.toolbar("tb", style=cui.ToolbarStyle.GROUPED):
            api.toolbar_group_begin(context)
            api.toolbar_button(context, cui.Icon.UNDO_2, tooltip="Undo")
            api.toolbar_group_end(context)
            _, mode = api.toolbar_radio(context, "mode", [cui.Icon.GRID_3X3, cui.Icon.LIST], 0)
            assert mode == 0
            _, cycle = api.toolbar_cycle(context, "cycle", ["a", "b"], 0)
            assert cycle == 0
            api.toolbar_primary(context, cui.Icon.SPARKLES, tooltip="Generate")

        api.status_tag(context, "In progress", cui.TagStatus.IN_PROGRESS)
        assert api.ratio_slider(context, "Read", "Write", 0.4)[1] == pytest.approx(0.4)
        assert api.gradient_slider(context, "Hue", 0.0, 360.0, 120.0)[1] == 120.0
        assert api.step_slider(context, "Variations", 1, 4, 2)[1] == 2
        assert api.aspect_picker(context, "Aspect", 1)[1] == 1
        assert api.option_action(context, "Format", ["PNG", "JPG"], cui.Icon.DOWNLOAD, 0)[1] == 0
        flags, seed, locked = api.seed_field(context, "Seed", 12345, False)
        assert (seed, locked) == (12345, False)
        parts = [cui.MeterPart("Apps", 40.0), cui.MeterPart("Docs", 20.0)]
        api.pattern_meter(context, "disk", parts)
        api.voice_wave(context, "wave", [0.1, 0.4, 0.2, 0.8, 0.3], clip=True)
        api.voice_session(context, "voice", cui.VoiceState.LISTENING, [0.1, 0.2, 0.3])
        api.live_cursors(context, "people", [cui.LiveUser("Ada", x=40.0, y=50.0)])
        api.selection_ring(context, cui.Color(255, 0, 0), name="Ada")
        api.selection_bar(context, "sel", 0, [cui.SelectionAction(cui.Icon.TRASH_2, "Delete", 0)])
        assert api.canvas_controls(context, "zoom", view) == 0
        assert api.format_bar(context, "fmt", fmt) == 0
        api.result_card(context, "card", 0, "Title", caption="caption")

        assert api.board_begin(context, "board", view, height=300.0) is True
        ok, rect = api.board_item_begin(context, 1, cui.Rect(10, 10, 180, 0))
        assert ok is True
        api.text(context, "Inside a board item")
        api.board_item_end(context)
        api.board_end(context)

        visible, revealed = api.veil_begin(context, "veil", False, label="Spoilers")
        assert revealed is False
        api.veil_end(context)

        # 1.6 option fields the generator can marshal:
        api.tabs(context, "tabs", ["One", "Two"], index=1, badges=["3", "12"], size=cui.ControlSize.SM)
        api.metric(context, "Storage", "42 GB", color=cui.Color.token(cui.Token.DANGER))
        api.spinner(context, 20.0, style=cui.SpinnerStyle.DOT_MATRIX, color=cui.Color.token(cui.Token.ACCENT))
        # Flat float arrays with their lengths computed from other arguments:
        api.heatmap(context, "heatmap", [0.1, 0.2, 0.3, 0.4], 2, 2)
        api.calendar_heatmap(context, "calendar-heatmap", cui.Date(2026, 12, 1), [0.0, 1.0, 2.0])
        api.level_meter(context, "level-meter", [0.2, 0.5])
    context.end_frame()
    draw_data = context.draw_data()
    assert draw_data.vertex_count > 1000
    assert draw_data.command_count > 5
    context.destroy()


def test_heatmap_checks_its_matrix_size():
    context, _ui = make()
    context.begin_frame()
    with pytest.raises(ValueError, match="rows \\* cols"):
        api.heatmap(context, "heatmap", [0.1, 0.2, 0.3], 2, 2)
    context.end_frame()
    context.destroy()
