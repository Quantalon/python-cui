# cython: language_level=3
# cython: boundscheck=False
# cython: wraparound=False
# cython: cdivision=True
# cython: embedsignature=True
"""cui._api — one generated wrapper per callable CUI function.

Every wrapper takes the :class:`cui._cui.Context` first.  Option structs become
keyword-only arguments, out-parameters become extra return values, text buffers
come back as :class:`cui.TextResult`.

GENERATED FILE: produced by tools/gen_cui.py; do not edit by hand.
"""

from libc.stddef cimport size_t
from libc.string cimport memset

from cpython.bytes cimport PyBytes_AsString, PyBytes_FromStringAndSize
from cpython.mem cimport PyMem_Free, PyMem_Malloc

from ._cui cimport (
    Context,
    _color,
    _size,
    from_color,
    from_corners,
    from_date,
    from_key_combo,
    from_rect,
    from_size,
    from_vec2,
    to_color,
    to_corners,
    to_date,
    to_key_combo,
    to_rect,
    to_size,
    to_vec2,
)
from ._types import Color, Corners, Date, KeyCombo, Rect, Size, TextResult, Vec2
from .cui_decl cimport *

cdef inline bytes _utf8(object value):
    cdef bytes encoded
    if value is None:
        return b""
    if isinstance(value, bytes):
        if b"\x00" in value:
            raise ValueError("CUI strings cannot contain NUL bytes")
        return value
    encoded = value.encode("utf-8")
    if b"\x00" in encoded:
        raise ValueError("CUI strings cannot contain NUL bytes")
    return encoded


cdef inline object _decode(const char *value):
    if value == NULL:
        return None
    return value.decode("utf-8", "replace")


# Some CUI helpers take no context, so they have no frame to keep strings alive
# in; those keep-alives land here instead.
_KEEP: list = []

cdef inline void _keep_alive(Context ctx, object value):
    if ctx is not None:
        ctx._keep.append(value)
    else:
        _KEEP.append(value)


cdef inline const float *_f_array_any(Context ctx, object values, int *count) except NULL:
    """A frame-lived C float array, even outside a context (utility functions)."""
    cdef list seq
    cdef Py_ssize_t i, n
    cdef float *buf
    cdef bytes block
    if values is None:
        count[0] = 0
        return NULL
    if ctx is not None:
        return ctx._c_float_array(values, count)
    seq = list(values)
    n = len(seq)
    block = PyBytes_FromStringAndSize(NULL, <Py_ssize_t>sizeof(float) * (n if n else 1))
    buf = <float *>PyBytes_AsString(block)
    for i in range(n):
        buf[i] = <float>seq[i]
    count[0] = <int>n
    _KEEP.append(block)
    return buf


cdef inline const double *_d_array_any(Context ctx, object values, int *count) except NULL:
    """A frame-lived C double array, even outside a context (utility functions)."""
    cdef list seq
    cdef Py_ssize_t i, n
    cdef double *buf
    cdef bytes block
    if values is None:
        count[0] = 0
        return NULL
    if ctx is not None:
        return ctx._c_double_array(values, count)
    seq = list(values)
    n = len(seq)
    block = PyBytes_FromStringAndSize(NULL, <Py_ssize_t>sizeof(double) * (n if n else 1))
    buf = <double *>PyBytes_AsString(block)
    for i in range(n):
        buf[i] = <double>seq[i]
    count[0] = <int>n
    _KEEP.append(block)
    return buf


cdef inline const int *_i_array_any(Context ctx, object values, int *count) except NULL:
    """A frame-lived C int array, even outside a context (utility functions)."""
    cdef list seq
    cdef Py_ssize_t i, n
    cdef int *buf
    cdef bytes block
    if values is None:
        count[0] = 0
        return NULL
    if ctx is not None:
        return ctx._c_int_array(values, count)
    seq = list(values)
    n = len(seq)
    block = PyBytes_FromStringAndSize(NULL, <Py_ssize_t>sizeof(int) * (n if n else 1))
    buf = <int *>PyBytes_AsString(block)
    for i in range(n):
        buf[i] = <int>seq[i]
    count[0] = <int>n
    _KEEP.append(block)
    return buf


cdef inline const char *const *_s_array_any(Context ctx, object values, int *count) except NULL:
    """A UTF-8 string array, kept alive by the frame or by _KEEP."""
    cdef list items, encoded
    cdef Py_ssize_t i, n
    cdef const char **arr
    cdef bytes block
    if values is None:
        count[0] = 0
        return NULL
    if ctx is not None:
        return ctx._s_array(values, count)
    items = [v if isinstance(v, str) else str(v) for v in values]
    encoded = [_utf8(v) for v in items]
    n = len(encoded)
    block = PyBytes_FromStringAndSize(NULL, <Py_ssize_t>sizeof(char *) * (n if n else 1))
    arr = <const char **>PyBytes_AsString(block)
    for i in range(n):
        arr[i] = <const char *>encoded[i]
    count[0] = <int>n
    _KEEP.append(encoded)
    _KEEP.append(block)
    return <const char *const *>arr


# Caller-owned arrays for the few functions that read and write T[count]:
# the initial values come from Python, the C side edits the block in place and
# the wrapper returns the whole array again.  The block lives in the frame's
# keep-alive list (or _KEEP when the function has no context).
cdef inline bytes _io_block(int count, size_t item_size):
    if count < 0:
        raise ValueError("count must not be negative")
    return PyBytes_FromStringAndSize(NULL, <Py_ssize_t>item_size * (count if count > 0 else 1))


cdef inline float *_float_array_io(Context ctx, object values, int count) except NULL:
    cdef float *buf
    cdef bytes block = _io_block(count, sizeof(float))
    cdef list seq
    cdef Py_ssize_t i
    buf = <float *>PyBytes_AsString(block)
    memset(buf, 0, sizeof(float) * (count if count > 0 else 1))
    if values is not None:
        seq = list(values)
        if len(seq) != count:
            raise ValueError("expected %d values, got %d" % (count, len(seq)))
        for i in range(count):
            buf[i] = <float>seq[i]
    _keep_alive(ctx, block)
    return buf


cdef inline object _float_array_out(const float *buf, int count):
    return [float(buf[i]) for i in range(count)]


cdef inline int *_int_array_io(Context ctx, object values, int count) except NULL:
    cdef int *buf
    cdef bytes block = _io_block(count, sizeof(int))
    cdef list seq
    cdef Py_ssize_t i
    buf = <int *>PyBytes_AsString(block)
    memset(buf, 0, sizeof(int) * (count if count > 0 else 1))
    if values is not None:
        seq = list(values)
        if len(seq) != count:
            raise ValueError("expected %d values, got %d" % (count, len(seq)))
        for i in range(count):
            buf[i] = <int>seq[i]
    _keep_alive(ctx, block)
    return buf


cdef inline object _int_array_out(const int *buf, int count):
    return [int(buf[i]) for i in range(count)]


cdef inline c_bool *_bool_array_io(Context ctx, object values, int count) except NULL:
    cdef c_bool *buf
    cdef bytes block = _io_block(count, sizeof(c_bool))
    cdef list seq
    cdef Py_ssize_t i
    buf = <c_bool *>PyBytes_AsString(block)
    memset(buf, 0, sizeof(c_bool) * (count if count > 0 else 1))
    if values is not None:
        seq = list(values)
        if len(seq) != count:
            raise ValueError("expected %d values, got %d" % (count, len(seq)))
        for i in range(count):
            buf[i] = <c_bool>bool(seq[i])
    _keep_alive(ctx, block)
    return buf


cdef inline object _bool_array_out(const c_bool *buf, int count):
    return [bool(buf[i]) for i in range(count)]


cdef inline cui_color *_color_array_io(Context ctx, object values, int count) except NULL:
    cdef cui_color *buf
    cdef bytes block = _io_block(count, sizeof(cui_color))
    cdef list seq
    cdef Py_ssize_t i
    buf = <cui_color *>PyBytes_AsString(block)
    memset(buf, 0, sizeof(cui_color) * (count if count > 0 else 1))
    if values is not None:
        seq = list(values)
        if len(seq) != count:
            raise ValueError("expected %d values, got %d" % (count, len(seq)))
        for i in range(count):
            to_color(seq[i], &buf[i])
    _keep_alive(ctx, block)
    return buf


cdef inline object _color_array_out(const cui_color *buf, int count):
    return [from_color(&buf[i]) for i in range(count)]


cdef extern from "_gen/sizes.h":
    size_t pycui_sizeof_cui_board_target() noexcept nogil
    size_t pycui_sizeof_cui_date_range() noexcept nogil
    size_t pycui_sizeof_cui_image_view() noexcept nogil
    size_t pycui_sizeof_cui_kanban_move() noexcept nogil
    size_t pycui_sizeof_cui_log_buffer() noexcept nogil
    size_t pycui_sizeof_cui_node_view() noexcept nogil
    size_t pycui_sizeof_cui_now_playing() noexcept nogil
    size_t pycui_sizeof_cui_regex_match() noexcept nogil
    size_t pycui_sizeof_cui_terminal_buffer() noexcept nogil
    size_t pycui_sizeof_cui_text_format() noexcept nogil
    size_t pycui_sizeof_cui_voice_note() noexcept nogil
    void pycui_set_cui_box__(cui_box *target, int) noexcept nogil
    void pycui_set_cui_card_opts__(cui_card_opts *target, int) noexcept nogil
    void pycui_set_cui_scroll_opts__(cui_scroll_opts *target, int) noexcept nogil
    void pycui_set_cui_split_opts__(cui_split_opts *target, int) noexcept nogil
    void pycui_set_cui_text_opts__(cui_text_opts *target, int) noexcept nogil
    void pycui_set_cui_button_opts__(cui_button_opts *target, int) noexcept nogil
    void pycui_set_cui_segmented_opts__(cui_segmented_opts *target, int) noexcept nogil
    void pycui_set_cui_check_opts__(cui_check_opts *target, int) noexcept nogil
    void pycui_set_cui_slider_opts__(cui_slider_opts *target, int) noexcept nogil
    void pycui_set_cui_chip_opts__(cui_chip_opts *target, int) noexcept nogil
    void pycui_set_cui_input_opts__(cui_input_opts *target, int) noexcept nogil
    void pycui_set_cui_number_opts__(cui_number_opts *target, int) noexcept nogil
    void pycui_set_cui_select_opts__(cui_select_opts *target, int) noexcept nogil
    void pycui_set_cui_date_opts__(cui_date_opts *target, int) noexcept nogil
    void pycui_set_cui_tabs_opts__(cui_tabs_opts *target, int) noexcept nogil
    void pycui_set_cui_nav_opts__(cui_nav_opts *target, int) noexcept nogil
    void pycui_set_cui_popover_opts__(cui_popover_opts *target, int) noexcept nogil
    void pycui_set_cui_tour_opts__(cui_tour_opts *target, int) noexcept nogil
    void pycui_set_cui_menu_opts__(cui_menu_opts *target, int) noexcept nogil
    void pycui_set_cui_menu_item_opts__(cui_menu_item_opts *target, int) noexcept nogil
    void pycui_set_cui_dialog_opts__(cui_dialog_opts *target, int) noexcept nogil
    void pycui_set_cui_sheet_opts__(cui_sheet_opts *target, int) noexcept nogil
    void pycui_set_cui_toast_opts__(cui_toast_opts *target, int) noexcept nogil
    void pycui_set_cui_alert_opts__(cui_alert_opts *target, int) noexcept nogil
    void pycui_set_cui_progress_opts__(cui_progress_opts *target, int) noexcept nogil
    void pycui_set_cui_spinner_opts__(cui_spinner_opts *target, int) noexcept nogil
    void pycui_set_cui_skeleton_group_opts__(cui_skeleton_group_opts *target, int) noexcept nogil
    void pycui_set_cui_badge_opts__(cui_badge_opts *target, int) noexcept nogil
    void pycui_set_cui_avatar_opts__(cui_avatar_opts *target, int) noexcept nogil
    void pycui_set_cui_empty_opts__(cui_empty_opts *target, int) noexcept nogil
    void pycui_set_cui_metric_opts__(cui_metric_opts *target, int) noexcept nogil
    void pycui_set_cui_tree_opts__(cui_tree_opts *target, int) noexcept nogil
    void pycui_set_cui_list_item_opts__(cui_list_item_opts *target, int) noexcept nogil
    void pycui_set_cui_table_opts__(cui_table_opts *target, int) noexcept nogil
    void pycui_set_cui_table_group_row_opts__(cui_table_group_row_opts *target, int) noexcept nogil
    void pycui_set_cui_chart_opts__(cui_chart_opts *target, int) noexcept nogil
    void pycui_set_cui_pattern_meter_opts__(cui_pattern_meter_opts *target, int) noexcept nogil
    void pycui_set_cui_image_opts__(cui_image_opts *target, int) noexcept nogil
    void pycui_set_cui_image_viewer_opts__(cui_image_viewer_opts *target, int) noexcept nogil
    void pycui_set_cui_cropper_opts__(cui_cropper_opts *target, int) noexcept nogil
    void pycui_set_cui_radio_cards_opts__(cui_radio_cards_opts *target, int) noexcept nogil
    void pycui_set_cui_tag_opts__(cui_tag_opts *target, int) noexcept nogil
    void pycui_set_cui_hold_opts__(cui_hold_opts *target, int) noexcept nogil
    void pycui_set_cui_timeline_opts__(cui_timeline_opts *target, int) noexcept nogil
    void pycui_set_cui_split_button_opts__(cui_split_button_opts *target, int) noexcept nogil
    void pycui_set_cui_toggle_group_opts__(cui_toggle_group_opts *target, int) noexcept nogil
    void pycui_set_cui_confirm_opts__(cui_confirm_opts *target, int) noexcept nogil
    void pycui_set_cui_status_button_opts__(cui_status_button_opts *target, int) noexcept nogil
    void pycui_set_cui_status_spinner_opts__(cui_status_spinner_opts *target, int) noexcept nogil
    void pycui_set_cui_speed_dial_opts__(cui_speed_dial_opts *target, int) noexcept nogil
    void pycui_set_cui_user_menu_opts__(cui_user_menu_opts *target, int) noexcept nogil
    void pycui_set_cui_grid_opts__(cui_grid_opts *target, int) noexcept nogil
    void pycui_set_cui_tree_table_opts__(cui_tree_table_opts *target, int) noexcept nogil
    void pycui_set_cui_path_bar_opts__(cui_path_bar_opts *target, int) noexcept nogil
    void pycui_set_cui_file_browser_opts__(cui_file_browser_opts *target, int) noexcept nogil
    void pycui_set_cui_file_picker_opts__(cui_file_picker_opts *target, int) noexcept nogil
    void pycui_set_cui_code_opts__(cui_code_opts *target, int) noexcept nogil
    void pycui_set_cui_json_opts__(cui_json_opts *target, int) noexcept nogil
    void pycui_set_cui_markdown_opts__(cui_markdown_opts *target, int) noexcept nogil
    void pycui_set_cui_code_editor_opts__(cui_code_editor_opts *target, int) noexcept nogil
    void pycui_set_cui_diff_opts__(cui_diff_opts *target, int) noexcept nogil
    void pycui_set_cui_chat_opts__(cui_chat_opts *target, int) noexcept nogil
    void pycui_set_cui_comment_opts__(cui_comment_opts *target, int) noexcept nogil
    void pycui_set_cui_carousel_opts__(cui_carousel_opts *target, int) noexcept nogil
    void pycui_set_cui_compare_opts__(cui_compare_opts *target, int) noexcept nogil
    void pycui_set_cui_card_stack_opts__(cui_card_stack_opts *target, int) noexcept nogil
    void pycui_set_cui_counter_opts__(cui_counter_opts *target, int) noexcept nogil
    void pycui_set_cui_ticker_opts__(cui_ticker_opts *target, int) noexcept nogil
    void pycui_set_cui_heatmap_opts__(cui_heatmap_opts *target, int) noexcept nogil
    void pycui_set_cui_calendar_heatmap_opts__(cui_calendar_heatmap_opts *target, int) noexcept nogil
    void pycui_set_cui_treemap_opts__(cui_treemap_opts *target, int) noexcept nogil
    void pycui_set_cui_radar_opts__(cui_radar_opts *target, int) noexcept nogil
    void pycui_set_cui_funnel_opts__(cui_funnel_opts *target, int) noexcept nogil
    void pycui_set_cui_sankey_link_from(cui_sankey_link *target, int) noexcept nogil
    void pycui_set_cui_sankey_opts__(cui_sankey_opts *target, int) noexcept nogil
    void pycui_set_cui_waffle_opts__(cui_waffle_opts *target, int) noexcept nogil
    void pycui_set_cui_split_bar_opts__(cui_split_bar_opts *target, int) noexcept nogil
    void pycui_set_cui_bar_list_opts__(cui_bar_list_opts *target, int) noexcept nogil
    void pycui_set_cui_rings_opts__(cui_rings_opts *target, int) noexcept nogil
    void pycui_set_cui_scatter_opts__(cui_scatter_opts *target, int) noexcept nogil
    void pycui_set_cui_radial_gauge_opts__(cui_radial_gauge_opts *target, int) noexcept nogil
    void pycui_set_cui_candlestick_opts__(cui_candlestick_opts *target, int) noexcept nogil
    void pycui_set_cui_text_fx_opts__(cui_text_fx_opts *target, int) noexcept nogil
    void pycui_set_cui_gradient_text_opts__(cui_gradient_text_opts *target, int) noexcept nogil
    void pycui_set_cui_gradient_text_opts_from(cui_gradient_text_opts *target, cui_color) noexcept nogil
    void pycui_set_cui_spotlight_opts__(cui_spotlight_opts *target, int) noexcept nogil
    void pycui_set_cui_loader_opts__(cui_loader_opts *target, int) noexcept nogil
    void pycui_set_cui_dock_opts__(cui_dock_opts *target, int) noexcept nogil
    void pycui_set_cui_dock_item_opts__(cui_dock_item_opts *target, int) noexcept nogil
    void pycui_set_cui_tab_bar_opts__(cui_tab_bar_opts *target, int) noexcept nogil
    void pycui_set_cui_tile_opts__(cui_tile_opts *target, int) noexcept nogil
    void pycui_set_cui_waveform_opts__(cui_waveform_opts *target, int) noexcept nogil
    void pycui_set_cui_now_playing_opts__(cui_now_playing_opts *target, int) noexcept nogil
    void pycui_set_cui_reasoning_opts__(cui_reasoning_opts *target, int) noexcept nogil
    void pycui_set_cui_tool_call_opts__(cui_tool_call_opts *target, int) noexcept nogil
    void pycui_set_cui_agent_plan_opts__(cui_agent_plan_opts *target, int) noexcept nogil
    void pycui_set_cui_agent_status_opts__(cui_agent_status_opts *target, int) noexcept nogil
    void pycui_set_cui_context_opts__(cui_context_opts *target, int) noexcept nogil
    void pycui_set_cui_response_actions_opts__(cui_response_actions_opts *target, int) noexcept nogil
    void pycui_set_cui_prompt_suggestions_opts__(cui_prompt_suggestions_opts *target, int) noexcept nogil
    void pycui_set_cui_model_picker_opts__(cui_model_picker_opts *target, int) noexcept nogil
    void pycui_set_cui_composer_opts__(cui_composer_opts *target, int) noexcept nogil
    void pycui_set_cui_voice_orb_opts__(cui_voice_orb_opts *target, int) noexcept nogil
    void pycui_set_cui_voice_wave_opts__(cui_voice_wave_opts *target, int) noexcept nogil
    void pycui_set_cui_voice_note_opts__(cui_voice_note_opts *target, int) noexcept nogil
    void pycui_set_cui_voice_session_opts__(cui_voice_session_opts *target, int) noexcept nogil
    void pycui_set_cui_kanban_column_opts__(cui_kanban_column_opts *target, int) noexcept nogil
    void pycui_set_cui_week_opts__(cui_week_opts *target, int) noexcept nogil
    void pycui_set_cui_month_opts__(cui_month_opts *target, int) noexcept nogil
    void pycui_set_cui_gantt_opts__(cui_gantt_opts *target, int) noexcept nogil
    void pycui_set_cui_hover_card_opts__(cui_hover_card_opts *target, int) noexcept nogil
    void pycui_set_cui_confirm_popover_opts__(cui_confirm_popover_opts *target, int) noexcept nogil
    void pycui_set_cui_expandable_text_opts__(cui_expandable_text_opts *target, int) noexcept nogil
    void pycui_set_cui_expandable_card_opts__(cui_expandable_card_opts *target, int) noexcept nogil
    void pycui_set_cui_banner_opts__(cui_banner_opts *target, int) noexcept nogil
    void pycui_set_cui_countdown_opts__(cui_countdown_opts *target, int) noexcept nogil
    void pycui_set_cui_checklist_opts__(cui_checklist_opts *target, int) noexcept nogil
    void pycui_set_cui_veil_opts__(cui_veil_opts *target, int) noexcept nogil
    void pycui_set_cui_multi_select_opts__(cui_multi_select_opts *target, int) noexcept nogil
    void pycui_set_cui_date_range_opts__(cui_date_range_opts *target, int) noexcept nogil
    void pycui_set_cui_time_opts__(cui_time_opts *target, int) noexcept nogil
    void pycui_set_cui_wheel_opts__(cui_wheel_opts *target, int) noexcept nogil
    void pycui_set_cui_ruler_opts__(cui_ruler_opts *target, int) noexcept nogil
    void pycui_set_cui_histogram_opts__(cui_histogram_opts *target, int) noexcept nogil
    void pycui_set_cui_knob_opts__(cui_knob_opts *target, int) noexcept nogil
    void pycui_set_cui_fader_opts__(cui_fader_opts *target, int) noexcept nogil
    void pycui_set_cui_level_meter_opts__(cui_level_meter_opts *target, int) noexcept nogil
    void pycui_set_cui_signature_opts__(cui_signature_opts *target, int) noexcept nogil
    void pycui_set_cui_dropzone_opts__(cui_dropzone_opts *target, int) noexcept nogil
    void pycui_set_cui_inline_edit_opts__(cui_inline_edit_opts *target, int) noexcept nogil
    void pycui_set_cui_scrub_opts__(cui_scrub_opts *target, int) noexcept nogil
    void pycui_set_cui_money_opts__(cui_money_opts *target, int) noexcept nogil
    void pycui_set_cui_shortcut_recorder_opts__(cui_shortcut_recorder_opts *target, int) noexcept nogil
    void pycui_set_cui_node_editor_opts__(cui_node_editor_opts *target, int) noexcept nogil
    void pycui_set_cui_node_opts__(cui_node_opts *target, int) noexcept nogil
    void pycui_set_cui_pin_opts__(cui_pin_opts *target, int) noexcept nogil
    void pycui_set_cui_board_opts__(cui_board_opts *target, int) noexcept nogil
    void pycui_set_cui_board_item_opts__(cui_board_item_opts *target, int) noexcept nogil
    void pycui_set_cui_board_link_opts__(cui_board_link_opts *target, int) noexcept nogil
    void pycui_set_cui_menu_bar_opts__(cui_menu_bar_opts *target, int) noexcept nogil
    void pycui_set_cui_menu_bar_menu_opts__(cui_menu_bar_menu_opts *target, int) noexcept nogil
    void pycui_set_cui_toolbar_opts__(cui_toolbar_opts *target, int) noexcept nogil
    void pycui_set_cui_tool_opts__(cui_tool_opts *target, int) noexcept nogil
    void pycui_set_cui_toolbar_radio_opts__(cui_toolbar_radio_opts *target, int) noexcept nogil
    void pycui_set_cui_status_bar_opts__(cui_status_bar_opts *target, int) noexcept nogil
    void pycui_set_cui_status_item_opts__(cui_status_item_opts *target, int) noexcept nogil
    void pycui_set_cui_status_progress_opts__(cui_status_progress_opts *target, int) noexcept nogil
    void pycui_set_cui_title_bar_opts__(cui_title_bar_opts *target, int) noexcept nogil
    void pycui_set_cui_doc_tabs_opts__(cui_doc_tabs_opts *target, int) noexcept nogil
    void pycui_set_cui_dockspace_opts__(cui_dockspace_opts *target, int) noexcept nogil
    void pycui_set_cui_dock_panel_opts__(cui_dock_panel_opts *target, int) noexcept nogil
    void pycui_set_cui_inspector_opts__(cui_inspector_opts *target, int) noexcept nogil
    void pycui_set_cui_prop_opts__(cui_prop_opts *target, int) noexcept nogil
    void pycui_set_cui_log_view_opts__(cui_log_view_opts *target, int) noexcept nogil
    void pycui_set_cui_terminal_opts__(cui_terminal_opts *target, int) noexcept nogil
    void pycui_set_cui_emoji_picker_opts__(cui_emoji_picker_opts *target, int) noexcept nogil
    void pycui_set_cui_hex_view_opts__(cui_hex_view_opts *target, int) noexcept nogil
    void pycui_set_cui_flame_opts__(cui_flame_opts *target, int) noexcept nogil
    void pycui_set_cui_curve_opts__(cui_curve_opts *target, int) noexcept nogil
    void pycui_set_cui_gradient_opts__(cui_gradient_opts *target, int) noexcept nogil
    void pycui_set_cui_status_tag_opts__(cui_status_tag_opts *target, int) noexcept nogil
    void pycui_set_cui_ratio_slider_opts__(cui_ratio_slider_opts *target, int) noexcept nogil
    void pycui_set_cui_gradient_slider_opts__(cui_gradient_slider_opts *target, int) noexcept nogil
    void pycui_set_cui_step_slider_opts__(cui_step_slider_opts *target, int) noexcept nogil
    void pycui_set_cui_palette_strip_opts__(cui_palette_strip_opts *target, int) noexcept nogil
    void pycui_set_cui_aspect_picker_opts__(cui_aspect_picker_opts *target, int) noexcept nogil
    void pycui_set_cui_option_action_opts__(cui_option_action_opts *target, int) noexcept nogil
    void pycui_set_cui_seed_field_opts__(cui_seed_field_opts *target, int) noexcept nogil
    void pycui_set_cui_timeline_editor_opts__(cui_timeline_editor_opts *target, int) noexcept nogil
    void pycui_set_cui_kv_editor_opts__(cui_kv_editor_opts *target, int) noexcept nogil
    void pycui_set_cui_problems_opts__(cui_problems_opts *target, int) noexcept nogil
    void pycui_set_cui_pipeline_opts__(cui_pipeline_opts *target, int) noexcept nogil
    void pycui_set_cui_query_opts__(cui_query_opts *target, int) noexcept nogil
    void pycui_set_cui_schedule_opts__(cui_schedule_opts *target, int) noexcept nogil
    void pycui_set_cui_keymap_opts__(cui_keymap_opts *target, int) noexcept nogil
    void pycui_set_cui_commit_graph_opts__(cui_commit_graph_opts *target, int) noexcept nogil
    void pycui_set_cui_graph_edge_from(cui_graph_edge *target, int) noexcept nogil
    void pycui_set_cui_graph_opts__(cui_graph_opts *target, int) noexcept nogil
    void pycui_set_cui_waterfall_opts__(cui_waterfall_opts *target, int) noexcept nogil
    void pycui_set_cui_trace_link_from(cui_trace_link *target, int) noexcept nogil
    void pycui_set_cui_trace_opts__(cui_trace_opts *target, int) noexcept nogil
    void pycui_set_cui_regex_tester_opts__(cui_regex_tester_opts *target, int) noexcept nogil
    void pycui_set_cui_test_explorer_opts__(cui_test_explorer_opts *target, int) noexcept nogil
    void pycui_set_cui_stack_trace_opts__(cui_stack_trace_opts *target, int) noexcept nogil
    void pycui_set_cui_request_bar_opts__(cui_request_bar_opts *target, int) noexcept nogil
    void pycui_set_cui_uptime_opts__(cui_uptime_opts *target, int) noexcept nogil
    void pycui_set_cui_time_histogram_opts__(cui_time_histogram_opts *target, int) noexcept nogil
    void pycui_set_cui_coverage_opts__(cui_coverage_opts *target, int) noexcept nogil
    void pycui_set_cui_blame_opts__(cui_blame_opts *target, int) noexcept nogil
    void pycui_set_cui_feature_flags_opts__(cui_feature_flags_opts *target, int) noexcept nogil
    void pycui_set_cui_api_param_in(cui_api_param *target, const char *) noexcept nogil
    void pycui_set_cui_api_explorer_opts__(cui_api_explorer_opts *target, int) noexcept nogil
    void pycui_set_cui_dot_chart_opts__(cui_dot_chart_opts *target, int) noexcept nogil
    void pycui_set_cui_event_track_opts__(cui_event_track_opts *target, int) noexcept nogil
    void pycui_set_cui_readout_opts__(cui_readout_opts *target, int) noexcept nogil
    void pycui_set_cui_dot_display_opts__(cui_dot_display_opts *target, int) noexcept nogil
    void pycui_set_cui_format_bar_opts__(cui_format_bar_opts *target, int) noexcept nogil
    void pycui_set_cui_live_cursors_opts__(cui_live_cursors_opts *target, int) noexcept nogil
    void pycui_set_cui_presence_pill_opts__(cui_presence_pill_opts *target, int) noexcept nogil
    void pycui_set_cui_selection_ring_opts__(cui_selection_ring_opts *target, int) noexcept nogil
    void pycui_set_cui_canvas_controls_opts__(cui_canvas_controls_opts *target, int) noexcept nogil
    void pycui_set_cui_result_card_opts__(cui_result_card_opts *target, int) noexcept nogil
    void pycui_set_cui_selection_bar_opts__(cui_selection_bar_opts *target, int) noexcept nogil

cdef class BoardTarget:
    """Opaque `cui_board_target` storage owned by Python and zero initialized."""

    cdef void *_mem

    def __cinit__(self):
        self._mem = PyMem_Malloc(pycui_sizeof_cui_board_target())
        if self._mem == NULL:
            raise MemoryError("out of memory")
        memset(self._mem, 0, pycui_sizeof_cui_board_target())

    def __dealloc__(self):
        if self._mem != NULL:
            PyMem_Free(self._mem)
            self._mem = NULL

    def __repr__(self):
        return "<cui.BoardTarget>"


cdef class DateRange:
    """Opaque `cui_date_range` storage owned by Python and zero initialized."""

    cdef void *_mem

    def __cinit__(self):
        self._mem = PyMem_Malloc(pycui_sizeof_cui_date_range())
        if self._mem == NULL:
            raise MemoryError("out of memory")
        memset(self._mem, 0, pycui_sizeof_cui_date_range())

    def __dealloc__(self):
        if self._mem != NULL:
            PyMem_Free(self._mem)
            self._mem = NULL

    def __repr__(self):
        return "<cui.DateRange>"


cdef class ImageView:
    """Opaque `cui_image_view` storage owned by Python and zero initialized."""

    cdef void *_mem

    def __cinit__(self):
        self._mem = PyMem_Malloc(pycui_sizeof_cui_image_view())
        if self._mem == NULL:
            raise MemoryError("out of memory")
        memset(self._mem, 0, pycui_sizeof_cui_image_view())

    def __dealloc__(self):
        if self._mem != NULL:
            PyMem_Free(self._mem)
            self._mem = NULL

    def __repr__(self):
        return "<cui.ImageView>"


cdef class KanbanMove:
    """Opaque `cui_kanban_move` storage owned by Python and zero initialized."""

    cdef void *_mem

    def __cinit__(self):
        self._mem = PyMem_Malloc(pycui_sizeof_cui_kanban_move())
        if self._mem == NULL:
            raise MemoryError("out of memory")
        memset(self._mem, 0, pycui_sizeof_cui_kanban_move())

    def __dealloc__(self):
        if self._mem != NULL:
            PyMem_Free(self._mem)
            self._mem = NULL

    def __repr__(self):
        return "<cui.KanbanMove>"


cdef class LogBuffer:
    """Opaque `cui_log_buffer` storage owned by Python and zero initialized."""

    cdef void *_mem

    def __cinit__(self):
        self._mem = PyMem_Malloc(pycui_sizeof_cui_log_buffer())
        if self._mem == NULL:
            raise MemoryError("out of memory")
        memset(self._mem, 0, pycui_sizeof_cui_log_buffer())

    def __dealloc__(self):
        if self._mem != NULL:
            PyMem_Free(self._mem)
            self._mem = NULL

    def __repr__(self):
        return "<cui.LogBuffer>"


cdef class NodeView:
    """Opaque `cui_node_view` storage owned by Python and zero initialized."""

    cdef void *_mem

    def __cinit__(self):
        self._mem = PyMem_Malloc(pycui_sizeof_cui_node_view())
        if self._mem == NULL:
            raise MemoryError("out of memory")
        memset(self._mem, 0, pycui_sizeof_cui_node_view())

    def __dealloc__(self):
        if self._mem != NULL:
            PyMem_Free(self._mem)
            self._mem = NULL

    def __repr__(self):
        return "<cui.NodeView>"


cdef class NowPlaying:
    """Opaque `cui_now_playing` storage owned by Python and zero initialized."""

    cdef void *_mem

    def __cinit__(self):
        self._mem = PyMem_Malloc(pycui_sizeof_cui_now_playing())
        if self._mem == NULL:
            raise MemoryError("out of memory")
        memset(self._mem, 0, pycui_sizeof_cui_now_playing())

    def __dealloc__(self):
        if self._mem != NULL:
            PyMem_Free(self._mem)
            self._mem = NULL

    def __repr__(self):
        return "<cui.NowPlaying>"


cdef class RegexMatch:
    """Opaque `cui_regex_match` storage owned by Python and zero initialized."""

    cdef void *_mem

    def __cinit__(self):
        self._mem = PyMem_Malloc(pycui_sizeof_cui_regex_match())
        if self._mem == NULL:
            raise MemoryError("out of memory")
        memset(self._mem, 0, pycui_sizeof_cui_regex_match())

    def __dealloc__(self):
        if self._mem != NULL:
            PyMem_Free(self._mem)
            self._mem = NULL

    def __repr__(self):
        return "<cui.RegexMatch>"


cdef class TerminalBuffer:
    """Opaque `cui_terminal_buffer` storage owned by Python and zero initialized."""

    cdef void *_mem

    def __cinit__(self):
        self._mem = PyMem_Malloc(pycui_sizeof_cui_terminal_buffer())
        if self._mem == NULL:
            raise MemoryError("out of memory")
        memset(self._mem, 0, pycui_sizeof_cui_terminal_buffer())

    def __dealloc__(self):
        if self._mem != NULL:
            PyMem_Free(self._mem)
            self._mem = NULL

    def __repr__(self):
        return "<cui.TerminalBuffer>"


cdef class TextFormat:
    """Opaque `cui_text_format` storage owned by Python and zero initialized."""

    cdef void *_mem

    def __cinit__(self):
        self._mem = PyMem_Malloc(pycui_sizeof_cui_text_format())
        if self._mem == NULL:
            raise MemoryError("out of memory")
        memset(self._mem, 0, pycui_sizeof_cui_text_format())

    def __dealloc__(self):
        if self._mem != NULL:
            PyMem_Free(self._mem)
            self._mem = NULL

    def __repr__(self):
        return "<cui.TextFormat>"


cdef class VoiceNote:
    """Opaque `cui_voice_note` storage owned by Python and zero initialized."""

    cdef void *_mem

    def __cinit__(self):
        self._mem = PyMem_Malloc(pycui_sizeof_cui_voice_note())
        if self._mem == NULL:
            raise MemoryError("out of memory")
        memset(self._mem, 0, pycui_sizeof_cui_voice_note())

    def __dealloc__(self):
        if self._mem != NULL:
            PyMem_Free(self._mem)
            self._mem = NULL

    def __repr__(self):
        return "<cui.VoiceNote>"


cdef inline void *_pack_cui_candle(Context ctx, object items, int *count) except NULL:
    """Copy Python values into an array of `cui_candle`."""
    cdef Py_ssize_t i, n
    cdef cui_candle *buf
    cdef object item
    cdef bytes block
    cdef list pycui_strings = []
    if items is None:
        count[0] = 0
        return NULL
    n = len(items)
    block = PyBytes_FromStringAndSize(NULL, <Py_ssize_t>sizeof(cui_candle) * (n if n else 1))
    buf = <cui_candle *>PyBytes_AsString(block)
    memset(buf, 0, sizeof(cui_candle) * (n if n else 1))
    for i in range(n):
        item = items[i]
        buf[i].open = <float>item.open
        buf[i].high = <float>item.high
        buf[i].low = <float>item.low
        buf[i].close = <float>item.close
        buf[i].volume = <float>item.volume
    count[0] = <int>n
    _keep_alive(ctx, block)
    _keep_alive(ctx, pycui_strings)
    return <void *>buf


cdef inline void *_pack_cui_choice(Context ctx, object items, int *count) except NULL:
    """Copy Python values into an array of `cui_choice`."""
    cdef Py_ssize_t i, n
    cdef cui_choice *buf
    cdef object item
    cdef bytes block
    cdef list pycui_strings = []
    if items is None:
        count[0] = 0
        return NULL
    n = len(items)
    block = PyBytes_FromStringAndSize(NULL, <Py_ssize_t>sizeof(cui_choice) * (n if n else 1))
    buf = <cui_choice *>PyBytes_AsString(block)
    memset(buf, 0, sizeof(cui_choice) * (n if n else 1))
    for i in range(n):
        item = items[i]
        if item.title is not None:
            pycui_strings.append(_utf8(item.title))
            buf[i].title = <const char *>pycui_strings[len(pycui_strings) - 1]
        if item.description is not None:
            pycui_strings.append(_utf8(item.description))
            buf[i].description = <const char *>pycui_strings[len(pycui_strings) - 1]
        if item.icon is not None:
            pycui_strings.append(_utf8(item.icon))
            buf[i].icon = <const char *>pycui_strings[len(pycui_strings) - 1]
        if item.badge is not None:
            pycui_strings.append(_utf8(item.badge))
            buf[i].badge = <const char *>pycui_strings[len(pycui_strings) - 1]
    count[0] = <int>n
    _keep_alive(ctx, block)
    _keep_alive(ctx, pycui_strings)
    return <void *>buf


cdef inline void *_pack_cui_command(Context ctx, object items, int *count) except NULL:
    """Copy Python values into an array of `cui_command`."""
    cdef Py_ssize_t i, n
    cdef cui_command *buf
    cdef object item
    cdef bytes block
    cdef list pycui_strings = []
    if items is None:
        count[0] = 0
        return NULL
    n = len(items)
    block = PyBytes_FromStringAndSize(NULL, <Py_ssize_t>sizeof(cui_command) * (n if n else 1))
    buf = <cui_command *>PyBytes_AsString(block)
    memset(buf, 0, sizeof(cui_command) * (n if n else 1))
    for i in range(n):
        item = items[i]
        if item.title is not None:
            pycui_strings.append(_utf8(item.title))
            buf[i].title = <const char *>pycui_strings[len(pycui_strings) - 1]
        if item.icon is not None:
            pycui_strings.append(_utf8(item.icon))
            buf[i].icon = <const char *>pycui_strings[len(pycui_strings) - 1]
        if item.group is not None:
            pycui_strings.append(_utf8(item.group))
            buf[i].group = <const char *>pycui_strings[len(pycui_strings) - 1]
        if item.shortcut is not None:
            pycui_strings.append(_utf8(item.shortcut))
            buf[i].shortcut = <const char *>pycui_strings[len(pycui_strings) - 1]
    count[0] = <int>n
    _keep_alive(ctx, block)
    _keep_alive(ctx, pycui_strings)
    return <void *>buf


cdef inline void *_pack_cui_curve_key(Context ctx, object items, int *count) except NULL:
    """Copy Python values into an array of `cui_curve_key`."""
    cdef Py_ssize_t i, n
    cdef cui_curve_key *buf
    cdef object item
    cdef bytes block
    cdef list pycui_strings = []
    if items is None:
        count[0] = 0
        return NULL
    n = len(items)
    block = PyBytes_FromStringAndSize(NULL, <Py_ssize_t>sizeof(cui_curve_key) * (n if n else 1))
    buf = <cui_curve_key *>PyBytes_AsString(block)
    memset(buf, 0, sizeof(cui_curve_key) * (n if n else 1))
    for i in range(n):
        item = items[i]
        buf[i].x = <float>item.x
        buf[i].y = <float>item.y
        buf[i].in_dx = <float>item.in_dx
        buf[i].in_dy = <float>item.in_dy
        buf[i].out_dx = <float>item.out_dx
        buf[i].out_dy = <float>item.out_dy
        buf[i].mode = <uint8_t>item.mode
    count[0] = <int>n
    _keep_alive(ctx, block)
    _keep_alive(ctx, pycui_strings)
    return <void *>buf


cdef inline void *_pack_cui_flame_span(Context ctx, object items, int *count) except NULL:
    """Copy Python values into an array of `cui_flame_span`."""
    cdef Py_ssize_t i, n
    cdef cui_flame_span *buf
    cdef object item
    cdef bytes block
    cdef list pycui_strings = []
    if items is None:
        count[0] = 0
        return NULL
    n = len(items)
    block = PyBytes_FromStringAndSize(NULL, <Py_ssize_t>sizeof(cui_flame_span) * (n if n else 1))
    buf = <cui_flame_span *>PyBytes_AsString(block)
    memset(buf, 0, sizeof(cui_flame_span) * (n if n else 1))
    for i in range(n):
        item = items[i]
        if item.name is not None:
            pycui_strings.append(_utf8(item.name))
            buf[i].name = <const char *>pycui_strings[len(pycui_strings) - 1]
        buf[i].start = <double>item.start
        buf[i].end = <double>item.end
        buf[i].depth = <int>item.depth
        buf[i].color_key = <uint32_t>item.color_key
    count[0] = <int>n
    _keep_alive(ctx, block)
    _keep_alive(ctx, pycui_strings)
    return <void *>buf


cdef inline void *_pack_cui_gradient_stop(Context ctx, object items, int *count) except NULL:
    """Copy Python values into an array of `cui_gradient_stop`."""
    cdef Py_ssize_t i, n
    cdef cui_gradient_stop *buf
    cdef object item
    cdef bytes block
    cdef list pycui_strings = []
    if items is None:
        count[0] = 0
        return NULL
    n = len(items)
    block = PyBytes_FromStringAndSize(NULL, <Py_ssize_t>sizeof(cui_gradient_stop) * (n if n else 1))
    buf = <cui_gradient_stop *>PyBytes_AsString(block)
    memset(buf, 0, sizeof(cui_gradient_stop) * (n if n else 1))
    for i in range(n):
        item = items[i]
        buf[i].pos = <float>item.pos
        to_color(item.color, &buf[i].color)
    count[0] = <int>n
    _keep_alive(ctx, block)
    _keep_alive(ctx, pycui_strings)
    return <void *>buf


cdef inline void *_pack_cui_grid_column(Context ctx, object items, int *count) except NULL:
    """Copy Python values into an array of `cui_grid_column`."""
    cdef Py_ssize_t i, n
    cdef cui_grid_column *buf
    cdef object item
    cdef bytes block
    cdef list pycui_strings = []
    if items is None:
        count[0] = 0
        return NULL
    n = len(items)
    block = PyBytes_FromStringAndSize(NULL, <Py_ssize_t>sizeof(cui_grid_column) * (n if n else 1))
    buf = <cui_grid_column *>PyBytes_AsString(block)
    memset(buf, 0, sizeof(cui_grid_column) * (n if n else 1))
    for i in range(n):
        item = items[i]
        if item.title is not None:
            pycui_strings.append(_utf8(item.title))
            buf[i].title = <const char *>pycui_strings[len(pycui_strings) - 1]
        buf[i].width = <float>item.width
        buf[i].align = <int>item.align
        buf[i].sortable = <uint8_t>bool(item.sortable)
        buf[i].fixed = <uint8_t>bool(item.fixed)
        buf[i].priority = <int>item.priority
        buf[i].descending_first = <uint8_t>bool(item.descending_first)
    count[0] = <int>n
    _keep_alive(ctx, block)
    _keep_alive(ctx, pycui_strings)
    return <void *>buf


cdef inline void *_pack_cui_live_user(Context ctx, object items, int *count) except NULL:
    """Copy Python values into an array of `cui_live_user`."""
    cdef Py_ssize_t i, n
    cdef cui_live_user *buf
    cdef object item
    cdef bytes block
    cdef list pycui_strings = []
    if items is None:
        count[0] = 0
        return NULL
    n = len(items)
    block = PyBytes_FromStringAndSize(NULL, <Py_ssize_t>sizeof(cui_live_user) * (n if n else 1))
    buf = <cui_live_user *>PyBytes_AsString(block)
    memset(buf, 0, sizeof(cui_live_user) * (n if n else 1))
    for i in range(n):
        item = items[i]
        if item.name is not None:
            pycui_strings.append(_utf8(item.name))
            buf[i].name = <const char *>pycui_strings[len(pycui_strings) - 1]
        to_color(item.color, &buf[i].color)
        buf[i].tone = <int>item.tone
        buf[i].x = <float>item.x
        buf[i].y = <float>item.y
        if item.says is not None:
            pycui_strings.append(_utf8(item.says))
            buf[i].says = <const char *>pycui_strings[len(pycui_strings) - 1]
        buf[i].speaking = <uint8_t>bool(item.speaking)
        buf[i].away = <uint8_t>bool(item.away)
        buf[i].avatar = <uintptr_t>item.avatar
    count[0] = <int>n
    _keep_alive(ctx, block)
    _keep_alive(ctx, pycui_strings)
    return <void *>buf


cdef inline void *_pack_cui_meter_part(Context ctx, object items, int *count) except NULL:
    """Copy Python values into an array of `cui_meter_part`."""
    cdef Py_ssize_t i, n
    cdef cui_meter_part *buf
    cdef object item
    cdef bytes block
    cdef list pycui_strings = []
    if items is None:
        count[0] = 0
        return NULL
    n = len(items)
    block = PyBytes_FromStringAndSize(NULL, <Py_ssize_t>sizeof(cui_meter_part) * (n if n else 1))
    buf = <cui_meter_part *>PyBytes_AsString(block)
    memset(buf, 0, sizeof(cui_meter_part) * (n if n else 1))
    for i in range(n):
        item = items[i]
        if item.name is not None:
            pycui_strings.append(_utf8(item.name))
            buf[i].name = <const char *>pycui_strings[len(pycui_strings) - 1]
        buf[i].value = <float>item.value
        to_color(item.color, &buf[i].color)
        buf[i].density = <float>item.density
    count[0] = <int>n
    _keep_alive(ctx, block)
    _keep_alive(ctx, pycui_strings)
    return <void *>buf


cdef inline void *_pack_cui_model(Context ctx, object items, int *count) except NULL:
    """Copy Python values into an array of `cui_model`."""
    cdef Py_ssize_t i, n
    cdef cui_model *buf
    cdef object item
    cdef bytes block
    cdef list pycui_strings = []
    if items is None:
        count[0] = 0
        return NULL
    n = len(items)
    block = PyBytes_FromStringAndSize(NULL, <Py_ssize_t>sizeof(cui_model) * (n if n else 1))
    buf = <cui_model *>PyBytes_AsString(block)
    memset(buf, 0, sizeof(cui_model) * (n if n else 1))
    for i in range(n):
        item = items[i]
        if item.name is not None:
            pycui_strings.append(_utf8(item.name))
            buf[i].name = <const char *>pycui_strings[len(pycui_strings) - 1]
        if item.detail is not None:
            pycui_strings.append(_utf8(item.detail))
            buf[i].detail = <const char *>pycui_strings[len(pycui_strings) - 1]
        if item.badge is not None:
            pycui_strings.append(_utf8(item.badge))
            buf[i].badge = <const char *>pycui_strings[len(pycui_strings) - 1]
        if item.icon is not None:
            pycui_strings.append(_utf8(item.icon))
            buf[i].icon = <const char *>pycui_strings[len(pycui_strings) - 1]
    count[0] = <int>n
    _keep_alive(ctx, block)
    _keep_alive(ctx, pycui_strings)
    return <void *>buf


cdef inline void *_pack_cui_plan_step(Context ctx, object items, int *count) except NULL:
    """Copy Python values into an array of `cui_plan_step`."""
    cdef Py_ssize_t i, n
    cdef cui_plan_step *buf
    cdef object item
    cdef bytes block
    cdef list pycui_strings = []
    if items is None:
        count[0] = 0
        return NULL
    n = len(items)
    block = PyBytes_FromStringAndSize(NULL, <Py_ssize_t>sizeof(cui_plan_step) * (n if n else 1))
    buf = <cui_plan_step *>PyBytes_AsString(block)
    memset(buf, 0, sizeof(cui_plan_step) * (n if n else 1))
    for i in range(n):
        item = items[i]
        if item.title is not None:
            pycui_strings.append(_utf8(item.title))
            buf[i].title = <const char *>pycui_strings[len(pycui_strings) - 1]
        if item.detail is not None:
            pycui_strings.append(_utf8(item.detail))
            buf[i].detail = <const char *>pycui_strings[len(pycui_strings) - 1]
        buf[i].status = <int>item.status
    count[0] = <int>n
    _keep_alive(ctx, block)
    _keep_alive(ctx, pycui_strings)
    return <void *>buf


cdef inline void *_pack_cui_presence_user(Context ctx, object items, int *count) except NULL:
    """Copy Python values into an array of `cui_presence_user`."""
    cdef Py_ssize_t i, n
    cdef cui_presence_user *buf
    cdef object item
    cdef bytes block
    cdef list pycui_strings = []
    if items is None:
        count[0] = 0
        return NULL
    n = len(items)
    block = PyBytes_FromStringAndSize(NULL, <Py_ssize_t>sizeof(cui_presence_user) * (n if n else 1))
    buf = <cui_presence_user *>PyBytes_AsString(block)
    memset(buf, 0, sizeof(cui_presence_user) * (n if n else 1))
    for i in range(n):
        item = items[i]
        if item.name is not None:
            pycui_strings.append(_utf8(item.name))
            buf[i].name = <const char *>pycui_strings[len(pycui_strings) - 1]
        to_color(item.color, &buf[i].color)
        buf[i].avatar = <uintptr_t>item.avatar
        buf[i].idle = <uint8_t>bool(item.idle)
    count[0] = <int>n
    _keep_alive(ctx, block)
    _keep_alive(ctx, pycui_strings)
    return <void *>buf


cdef inline void *_pack_cui_prompt_suggestion(Context ctx, object items, int *count) except NULL:
    """Copy Python values into an array of `cui_prompt_suggestion`."""
    cdef Py_ssize_t i, n
    cdef cui_prompt_suggestion *buf
    cdef object item
    cdef bytes block
    cdef list pycui_strings = []
    if items is None:
        count[0] = 0
        return NULL
    n = len(items)
    block = PyBytes_FromStringAndSize(NULL, <Py_ssize_t>sizeof(cui_prompt_suggestion) * (n if n else 1))
    buf = <cui_prompt_suggestion *>PyBytes_AsString(block)
    memset(buf, 0, sizeof(cui_prompt_suggestion) * (n if n else 1))
    for i in range(n):
        item = items[i]
        if item.icon is not None:
            pycui_strings.append(_utf8(item.icon))
            buf[i].icon = <const char *>pycui_strings[len(pycui_strings) - 1]
        if item.title is not None:
            pycui_strings.append(_utf8(item.title))
            buf[i].title = <const char *>pycui_strings[len(pycui_strings) - 1]
        if item.detail is not None:
            pycui_strings.append(_utf8(item.detail))
            buf[i].detail = <const char *>pycui_strings[len(pycui_strings) - 1]
    count[0] = <int>n
    _keep_alive(ctx, block)
    _keep_alive(ctx, pycui_strings)
    return <void *>buf


cdef inline void *_pack_cui_sankey_link(Context ctx, object items, int *count) except NULL:
    """Copy Python values into an array of `cui_sankey_link`."""
    cdef Py_ssize_t i, n
    cdef cui_sankey_link *buf
    cdef object item
    cdef bytes block
    cdef list pycui_strings = []
    if items is None:
        count[0] = 0
        return NULL
    n = len(items)
    block = PyBytes_FromStringAndSize(NULL, <Py_ssize_t>sizeof(cui_sankey_link) * (n if n else 1))
    buf = <cui_sankey_link *>PyBytes_AsString(block)
    memset(buf, 0, sizeof(cui_sankey_link) * (n if n else 1))
    for i in range(n):
        item = items[i]
        pycui_set_cui_sankey_link_from(&buf[i], item.from_)
        buf[i].to = <int>item.to
        buf[i].value = <float>item.value
    count[0] = <int>n
    _keep_alive(ctx, block)
    _keep_alive(ctx, pycui_strings)
    return <void *>buf


cdef inline void *_pack_cui_selection_action(Context ctx, object items, int *count) except NULL:
    """Copy Python values into an array of `cui_selection_action`."""
    cdef Py_ssize_t i, n
    cdef cui_selection_action *buf
    cdef object item
    cdef bytes block
    cdef list pycui_strings = []
    if items is None:
        count[0] = 0
        return NULL
    n = len(items)
    block = PyBytes_FromStringAndSize(NULL, <Py_ssize_t>sizeof(cui_selection_action) * (n if n else 1))
    buf = <cui_selection_action *>PyBytes_AsString(block)
    memset(buf, 0, sizeof(cui_selection_action) * (n if n else 1))
    for i in range(n):
        item = items[i]
        if item.icon is not None:
            pycui_strings.append(_utf8(item.icon))
            buf[i].icon = <const char *>pycui_strings[len(pycui_strings) - 1]
        if item.label is not None:
            pycui_strings.append(_utf8(item.label))
            buf[i].label = <const char *>pycui_strings[len(pycui_strings) - 1]
        buf[i].tone = <int>item.tone
    count[0] = <int>n
    _keep_alive(ctx, block)
    _keep_alive(ctx, pycui_strings)
    return <void *>buf


cdef inline void *_pack_cui_source(Context ctx, object items, int *count) except NULL:
    """Copy Python values into an array of `cui_source`."""
    cdef Py_ssize_t i, n
    cdef cui_source *buf
    cdef object item
    cdef bytes block
    cdef list pycui_strings = []
    if items is None:
        count[0] = 0
        return NULL
    n = len(items)
    block = PyBytes_FromStringAndSize(NULL, <Py_ssize_t>sizeof(cui_source) * (n if n else 1))
    buf = <cui_source *>PyBytes_AsString(block)
    memset(buf, 0, sizeof(cui_source) * (n if n else 1))
    for i in range(n):
        item = items[i]
        if item.title is not None:
            pycui_strings.append(_utf8(item.title))
            buf[i].title = <const char *>pycui_strings[len(pycui_strings) - 1]
        if item.url is not None:
            pycui_strings.append(_utf8(item.url))
            buf[i].url = <const char *>pycui_strings[len(pycui_strings) - 1]
        if item.snippet is not None:
            pycui_strings.append(_utf8(item.snippet))
            buf[i].snippet = <const char *>pycui_strings[len(pycui_strings) - 1]
    count[0] = <int>n
    _keep_alive(ctx, block)
    _keep_alive(ctx, pycui_strings)
    return <void *>buf


cdef inline void *_pack_cui_speed_action(Context ctx, object items, int *count) except NULL:
    """Copy Python values into an array of `cui_speed_action`."""
    cdef Py_ssize_t i, n
    cdef cui_speed_action *buf
    cdef object item
    cdef bytes block
    cdef list pycui_strings = []
    if items is None:
        count[0] = 0
        return NULL
    n = len(items)
    block = PyBytes_FromStringAndSize(NULL, <Py_ssize_t>sizeof(cui_speed_action) * (n if n else 1))
    buf = <cui_speed_action *>PyBytes_AsString(block)
    memset(buf, 0, sizeof(cui_speed_action) * (n if n else 1))
    for i in range(n):
        item = items[i]
        if item.icon is not None:
            pycui_strings.append(_utf8(item.icon))
            buf[i].icon = <const char *>pycui_strings[len(pycui_strings) - 1]
        if item.label is not None:
            pycui_strings.append(_utf8(item.label))
            buf[i].label = <const char *>pycui_strings[len(pycui_strings) - 1]
    count[0] = <int>n
    _keep_alive(ctx, block)
    _keep_alive(ctx, pycui_strings)
    return <void *>buf


cdef inline void *_pack_cui_swipe_action(Context ctx, object items, int *count) except NULL:
    """Copy Python values into an array of `cui_swipe_action`."""
    cdef Py_ssize_t i, n
    cdef cui_swipe_action *buf
    cdef object item
    cdef bytes block
    cdef list pycui_strings = []
    if items is None:
        count[0] = 0
        return NULL
    n = len(items)
    block = PyBytes_FromStringAndSize(NULL, <Py_ssize_t>sizeof(cui_swipe_action) * (n if n else 1))
    buf = <cui_swipe_action *>PyBytes_AsString(block)
    memset(buf, 0, sizeof(cui_swipe_action) * (n if n else 1))
    for i in range(n):
        item = items[i]
        if item.icon is not None:
            pycui_strings.append(_utf8(item.icon))
            buf[i].icon = <const char *>pycui_strings[len(pycui_strings) - 1]
        if item.label is not None:
            pycui_strings.append(_utf8(item.label))
            buf[i].label = <const char *>pycui_strings[len(pycui_strings) - 1]
        buf[i].tone = <int>item.tone
    count[0] = <int>n
    _keep_alive(ctx, block)
    _keep_alive(ctx, pycui_strings)
    return <void *>buf


cdef inline void *_pack_cui_tab_bar_item(Context ctx, object items, int *count) except NULL:
    """Copy Python values into an array of `cui_tab_bar_item`."""
    cdef Py_ssize_t i, n
    cdef cui_tab_bar_item *buf
    cdef object item
    cdef bytes block
    cdef list pycui_strings = []
    if items is None:
        count[0] = 0
        return NULL
    n = len(items)
    block = PyBytes_FromStringAndSize(NULL, <Py_ssize_t>sizeof(cui_tab_bar_item) * (n if n else 1))
    buf = <cui_tab_bar_item *>PyBytes_AsString(block)
    memset(buf, 0, sizeof(cui_tab_bar_item) * (n if n else 1))
    for i in range(n):
        item = items[i]
        if item.icon is not None:
            pycui_strings.append(_utf8(item.icon))
            buf[i].icon = <const char *>pycui_strings[len(pycui_strings) - 1]
        if item.label is not None:
            pycui_strings.append(_utf8(item.label))
            buf[i].label = <const char *>pycui_strings[len(pycui_strings) - 1]
        buf[i].badge = <int>item.badge
    count[0] = <int>n
    _keep_alive(ctx, block)
    _keep_alive(ctx, pycui_strings)
    return <void *>buf


cdef inline void *_pack_cui_table_column(Context ctx, object items, int *count) except NULL:
    """Copy Python values into an array of `cui_table_column`."""
    cdef Py_ssize_t i, n
    cdef cui_table_column *buf
    cdef object item
    cdef bytes block
    cdef list pycui_strings = []
    if items is None:
        count[0] = 0
        return NULL
    n = len(items)
    block = PyBytes_FromStringAndSize(NULL, <Py_ssize_t>sizeof(cui_table_column) * (n if n else 1))
    buf = <cui_table_column *>PyBytes_AsString(block)
    memset(buf, 0, sizeof(cui_table_column) * (n if n else 1))
    for i in range(n):
        item = items[i]
        if item.title is not None:
            pycui_strings.append(_utf8(item.title))
            buf[i].title = <const char *>pycui_strings[len(pycui_strings) - 1]
        to_size(item.width, &buf[i].width)
        buf[i].align = <int>item.align
        buf[i].sortable = <uint8_t>bool(item.sortable)
        buf[i].descending_first = <uint8_t>bool(item.descending_first)
    count[0] = <int>n
    _keep_alive(ctx, block)
    _keep_alive(ctx, pycui_strings)
    return <void *>buf


cdef inline void *_pack_cui_ticker_item(Context ctx, object items, int *count) except NULL:
    """Copy Python values into an array of `cui_ticker_item`."""
    cdef Py_ssize_t i, n
    cdef cui_ticker_item *buf
    cdef object item
    cdef bytes block
    cdef list pycui_strings = []
    if items is None:
        count[0] = 0
        return NULL
    n = len(items)
    block = PyBytes_FromStringAndSize(NULL, <Py_ssize_t>sizeof(cui_ticker_item) * (n if n else 1))
    buf = <cui_ticker_item *>PyBytes_AsString(block)
    memset(buf, 0, sizeof(cui_ticker_item) * (n if n else 1))
    for i in range(n):
        item = items[i]
        if item.label is not None:
            pycui_strings.append(_utf8(item.label))
            buf[i].label = <const char *>pycui_strings[len(pycui_strings) - 1]
        if item.value is not None:
            pycui_strings.append(_utf8(item.value))
            buf[i].value = <const char *>pycui_strings[len(pycui_strings) - 1]
        buf[i].delta = <float>item.delta
        buf[i].lower_is_better = <uint8_t>bool(item.lower_is_better)
    count[0] = <int>n
    _keep_alive(ctx, block)
    _keep_alive(ctx, pycui_strings)
    return <void *>buf


cdef inline void *_pack_cui_toc_item(Context ctx, object items, int *count) except NULL:
    """Copy Python values into an array of `cui_toc_item`."""
    cdef Py_ssize_t i, n
    cdef cui_toc_item *buf
    cdef object item
    cdef bytes block
    cdef list pycui_strings = []
    if items is None:
        count[0] = 0
        return NULL
    n = len(items)
    block = PyBytes_FromStringAndSize(NULL, <Py_ssize_t>sizeof(cui_toc_item) * (n if n else 1))
    buf = <cui_toc_item *>PyBytes_AsString(block)
    memset(buf, 0, sizeof(cui_toc_item) * (n if n else 1))
    for i in range(n):
        item = items[i]
        if item.title is not None:
            pycui_strings.append(_utf8(item.title))
            buf[i].title = <const char *>pycui_strings[len(pycui_strings) - 1]
        if item.anchor is not None:
            pycui_strings.append(_utf8(item.anchor))
            buf[i].anchor = <const char *>pycui_strings[len(pycui_strings) - 1]
        buf[i].level = <int>item.level
    count[0] = <int>n
    _keep_alive(ctx, block)
    _keep_alive(ctx, pycui_strings)
    return <void *>buf


cdef inline void *_pack_cui_tour_step(Context ctx, object items, int *count) except NULL:
    """Copy Python values into an array of `cui_tour_step`."""
    cdef Py_ssize_t i, n
    cdef cui_tour_step *buf
    cdef object item
    cdef bytes block
    cdef list pycui_strings = []
    if items is None:
        count[0] = 0
        return NULL
    n = len(items)
    block = PyBytes_FromStringAndSize(NULL, <Py_ssize_t>sizeof(cui_tour_step) * (n if n else 1))
    buf = <cui_tour_step *>PyBytes_AsString(block)
    memset(buf, 0, sizeof(cui_tour_step) * (n if n else 1))
    for i in range(n):
        item = items[i]
        buf[i].target = <uint32_t>item.target
        if item.title is not None:
            pycui_strings.append(_utf8(item.title))
            buf[i].title = <const char *>pycui_strings[len(pycui_strings) - 1]
        if item.body is not None:
            pycui_strings.append(_utf8(item.body))
            buf[i].body = <const char *>pycui_strings[len(pycui_strings) - 1]
        buf[i].placement = <int>item.placement
    count[0] = <int>n
    _keep_alive(ctx, block)
    _keep_alive(ctx, pycui_strings)
    return <void *>buf


cdef inline void *_pack_cui_trace_span(Context ctx, object items, int *count) except NULL:
    """Copy Python values into an array of `cui_trace_span`."""
    cdef Py_ssize_t i, n
    cdef cui_trace_span *buf
    cdef object item
    cdef bytes block
    cdef list pycui_strings = []
    if items is None:
        count[0] = 0
        return NULL
    n = len(items)
    block = PyBytes_FromStringAndSize(NULL, <Py_ssize_t>sizeof(cui_trace_span) * (n if n else 1))
    buf = <cui_trace_span *>PyBytes_AsString(block)
    memset(buf, 0, sizeof(cui_trace_span) * (n if n else 1))
    for i in range(n):
        item = items[i]
        if item.name is not None:
            pycui_strings.append(_utf8(item.name))
            buf[i].name = <const char *>pycui_strings[len(pycui_strings) - 1]
        buf[i].start = <double>item.start
        buf[i].end = <double>item.end
        buf[i].track = <int>item.track
        buf[i].depth = <int>item.depth
        buf[i].color_key = <uint32_t>item.color_key
    count[0] = <int>n
    _keep_alive(ctx, block)
    _keep_alive(ctx, pycui_strings)
    return <void *>buf


cdef inline void *_pack_cui_viz_item(Context ctx, object items, int *count) except NULL:
    """Copy Python values into an array of `cui_viz_item`."""
    cdef Py_ssize_t i, n
    cdef cui_viz_item *buf
    cdef object item
    cdef bytes block
    cdef list pycui_strings = []
    if items is None:
        count[0] = 0
        return NULL
    n = len(items)
    block = PyBytes_FromStringAndSize(NULL, <Py_ssize_t>sizeof(cui_viz_item) * (n if n else 1))
    buf = <cui_viz_item *>PyBytes_AsString(block)
    memset(buf, 0, sizeof(cui_viz_item) * (n if n else 1))
    for i in range(n):
        item = items[i]
        if item.label is not None:
            pycui_strings.append(_utf8(item.label))
            buf[i].label = <const char *>pycui_strings[len(pycui_strings) - 1]
        buf[i].value = <float>item.value
        to_color(item.color, &buf[i].color)
    count[0] = <int>n
    _keep_alive(ctx, block)
    _keep_alive(ctx, pycui_strings)
    return <void *>buf


def viewport_size(Context ctx):
    """Wrap ``cui_viewport_size``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_vec2 pycui_result = cui_viewport_size(pycui_ctx)
    return from_vec2(&pycui_result)

def dpi_scale(Context ctx):
    """Wrap ``cui_dpi_scale``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef double pycui_result = cui_dpi_scale(pycui_ctx)
    return float(pycui_result)

def input_repeated(Context ctx):
    """Valid inside route: whether this key-down repeats a physical held key."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef bint pycui_result = cui_input_repeated(pycui_ctx)
    return bool(pycui_result)

def key_action_down(Context ctx, key):
    """Held state eligible for default actions. cui_key_down remains physical state."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef bint pycui_result = cui_key_action_down(pycui_ctx, <int>key)
    return bool(pycui_result)

def input_mouse_move(Context ctx, x, y):
    """Wrap ``cui_input_mouse_move``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_input_mouse_move(pycui_ctx, <float>x, <float>y)
    return None

def input_mouse_button(Context ctx, button, down):
    """Wrap ``cui_input_mouse_button``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_input_mouse_button(pycui_ctx, <int>button, <uint8_t>bool(down))
    return None

def input_mouse_leave(Context ctx):
    """Wrap ``cui_input_mouse_leave``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_input_mouse_leave(pycui_ctx)
    return None

def input_scroll(Context ctx, dx, dy):
    """Wrap ``cui_input_scroll``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_input_scroll(pycui_ctx, <float>dx, <float>dy)
    return None

def input_key(Context ctx, key, down, mods):
    """Wrap ``cui_input_key``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_input_key(pycui_ctx, <int>key, <uint8_t>bool(down), <int>mods)
    return None

def input_text(Context ctx, utf8):
    """Wrap ``cui_input_text``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_input_text(pycui_ctx, ctx._s(utf8))
    return None

def input_focus(Context ctx, window_focused):
    """Wrap ``cui_input_focus``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_input_focus(pycui_ctx, <uint8_t>bool(window_focused))
    return None

def input_touch(Context ctx, finger, down, x, y):
    """Wrap ``cui_input_touch``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_input_touch(pycui_ctx, <int>finger, <uint8_t>bool(down), <float>x, <float>y)
    return None

def input_touch_move(Context ctx, finger, x, y):
    """Wrap ``cui_input_touch_move``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_input_touch_move(pycui_ctx, <int>finger, <float>x, <float>y)
    return None

def input_touch_cancel(Context ctx, finger):
    """Wrap ``cui_input_touch_cancel``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_input_touch_cancel(pycui_ctx, <int>finger)
    return None

def touch_count(Context ctx):
    """Touches this frame: count, per-finger state and position; finger -1 reads the first active touch (the one that landed earliest), and on the frame the last finger lifts, that finger. A finger that lifted this frame keeps its last position in cui_touch_pos for that frame, so a tap can be placed."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef long long pycui_result = cui_touch_count(pycui_ctx)
    return int(pycui_result)

def touch_down(Context ctx, finger):
    """Wrap ``cui_touch_down``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef bint pycui_result = cui_touch_down(pycui_ctx, <int>finger)
    return bool(pycui_result)

def touch_pressed(Context ctx, finger):
    """Wrap ``cui_touch_pressed``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef bint pycui_result = cui_touch_pressed(pycui_ctx, <int>finger)
    return bool(pycui_result)

def touch_released(Context ctx, finger):
    """Wrap ``cui_touch_released``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef bint pycui_result = cui_touch_released(pycui_ctx, <int>finger)
    return bool(pycui_result)

def touch_pos(Context ctx, finger):
    """Wrap ``cui_touch_pos``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_vec2 pycui_result = cui_touch_pos(pycui_ctx, <int>finger)
    return from_vec2(&pycui_result)

def input_file_hover(Context ctx, hovering, x, y):
    """Files dragged from the OS: hover while a drag is over the window (where the platform reports it), then the drop itself. Paths are UTF-8 and copied."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_input_file_hover(pycui_ctx, <uint8_t>bool(hovering), <float>x, <float>y)
    return None

def input_file_drop(Context ctx, paths, x, y):
    """Wrap ``cui_input_file_drop``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef const char *const *pycui_ptr_paths
    cdef int pycui_n_paths
    pycui_ptr_paths = _s_array_any(ctx, paths, &pycui_n_paths)
    cui_input_file_drop(pycui_ctx, pycui_ptr_paths, pycui_n_paths, <float>x, <float>y)
    return None

def dropped_file_count(Context ctx):
    """Files dropped this frame (dropzones claim theirs first)."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef long long pycui_result = cui_dropped_file_count(pycui_ctx)
    return int(pycui_result)

def dropped_file(Context ctx, index):
    """Wrap ``cui_dropped_file``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef const char *pycui_result = cui_dropped_file(pycui_ctx, <int>index)
    return _decode(pycui_result)

def file_drag_active(Context ctx):
    """Wrap ``cui_file_drag_active``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef bint pycui_result = cui_file_drag_active(pycui_ctx)
    return bool(pycui_result)

def title_bar_hit_test(Context ctx, x, y):
    """Wrap ``cui_title_bar_hit_test``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef long long pycui_result = cui_title_bar_hit_test(pycui_ctx, <float>x, <float>y)
    return int(pycui_result)

def set_cursor(Context ctx, cursor):
    """Request a cursor during component submission or painting. The last request wins. At end of frame the platform hook receives it; the next frame starts with CUI_CURSOR_ARROW."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_set_cursor(pycui_ctx, <int>cursor)
    return None

def get_cursor(Context ctx):
    """Wrap ``cui_get_cursor``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef long long pycui_result = cui_get_cursor(pycui_ctx)
    return int(pycui_result)

def set_clipboard_text(Context ctx, text):
    """The system clipboard, for a menu or status bar item that copies or pastes ("Copy path"). They go through the platform's clipboard hooks, as the copy button and text fields do: without a hook, setting does nothing and getting returns "". The returned text stays valid until the next call."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_set_clipboard_text(pycui_ctx, ctx._s(text))
    return None

def get_clipboard_text(Context ctx):
    """Wrap ``cui_get_clipboard_text``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef const char *pycui_result = cui_get_clipboard_text(pycui_ctx)
    return _decode(pycui_result)

def key_pressed(Context ctx, key):
    """Queries, useful for app level shortcuts."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef bint pycui_result = cui_key_pressed(pycui_ctx, <int>key)
    return bool(pycui_result)

def key_down(Context ctx, key):
    """Wrap ``cui_key_down``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef bint pycui_result = cui_key_down(pycui_ctx, <int>key)
    return bool(pycui_result)

def shortcut(Context ctx, mods, key):
    """Wrap ``cui_shortcut``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef bint pycui_result = cui_shortcut(pycui_ctx, <int>mods, <int>key)
    return bool(pycui_result)

def key_mods(Context ctx):
    """Wrap ``cui_key_mods``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef long long pycui_result = cui_key_mods(pycui_ctx)
    return int(pycui_result)

def mouse_pos(Context ctx):
    """Wrap ``cui_mouse_pos``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_vec2 pycui_result = cui_mouse_pos(pycui_ctx)
    return from_vec2(&pycui_result)

def mouse_down(Context ctx, b):
    """Wrap ``cui_mouse_down``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef bint pycui_result = cui_mouse_down(pycui_ctx, <int>b)
    return bool(pycui_result)

def mouse_clicked(Context ctx, b):
    """Wrap ``cui_mouse_clicked``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef bint pycui_result = cui_mouse_clicked(pycui_ctx, <int>b)
    return bool(pycui_result)

def wants_keyboard(Context ctx):
    """True when a text field has keyboard focus (so the app should not treat typing as shortcuts). Safe to call at any point in a frame, including before the focused text field is built."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef bint pycui_result = cui_wants_keyboard(pycui_ctx)
    return bool(pycui_result)

def wants_mouse(Context ctx):
    """Wrap ``cui_wants_mouse``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef bint pycui_result = cui_wants_mouse(pycui_ctx)
    return bool(pycui_result)

def set_theme(Context ctx, mode):
    """Wrap ``cui_set_theme``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_set_theme(pycui_ctx, <int>mode)
    return None

def get_theme_mode(Context ctx):
    """Wrap ``cui_get_theme_mode``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef long long pycui_result = cui_get_theme_mode(pycui_ctx)
    return int(pycui_result)

def set_accent(Context ctx, accent):
    """Wrap ``cui_set_accent``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_set_accent(pycui_ctx, <int>accent)
    return None

def get_accent(Context ctx):
    """Wrap ``cui_get_accent``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef long long pycui_result = cui_get_accent(pycui_ctx)
    return int(pycui_result)

def set_reduced_motion(Context ctx, reduced):
    """Wrap ``cui_set_reduced_motion``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_set_reduced_motion(pycui_ctx, <uint8_t>bool(reduced))
    return None

def color_of(Context ctx, c):
    """Wrap ``cui_color_of``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_color pycui_value_c
    to_color(c, &pycui_value_c)
    cdef cui_color pycui_result = cui_color_of(pycui_ctx, pycui_value_c)
    return from_color(&pycui_result)

def token_color(Context ctx, token):
    """Wrap ``cui_token_color``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_color pycui_result = cui_token_color(pycui_ctx, <int>token)
    return from_color(&pycui_result)

def accent_name(accent):
    """Wrap ``cui_accent_name``."""
    cdef const char *pycui_result = cui_accent_name(<int>accent)
    return _decode(pycui_result)

def oklch(l, c, h_degrees, alpha):
    """Color helpers. Mixing is done in OKLab, like CSS color-mix(in oklab)."""
    cdef cui_color pycui_result = cui_oklch(<float>l, <float>c, <float>h_degrees, <float>alpha)
    return from_color(&pycui_result)

def mix(a, b, t):
    """Wrap ``cui_mix``."""
    cdef cui_color pycui_value_a
    cdef cui_color pycui_value_b
    to_color(a, &pycui_value_a)
    to_color(b, &pycui_value_b)
    cdef cui_color pycui_result = cui_mix(pycui_value_a, pycui_value_b, <float>t)
    return from_color(&pycui_result)

def alpha(c, alpha_multiplier):
    """Wrap ``cui_alpha``."""
    cdef cui_color pycui_value_c
    to_color(c, &pycui_value_c)
    cdef cui_color pycui_result = cui_alpha(pycui_value_c, <float>alpha_multiplier)
    return from_color(&pycui_result)

def font_load_memory(Context ctx, data, copy):
    """Load a TrueType/OpenType font. The data must stay alive if copy is false. Returns a font id, or -1 on failure."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef const void *pycui_ptr_data
    cdef size_t pycui_size_data
    pycui_ptr_data = ctx._c_bytes(data, &pycui_size_data)
    cdef long long pycui_result = cui_font_load_memory(pycui_ctx, pycui_ptr_data, pycui_size_data, <uint8_t>bool(copy))
    return int(pycui_result)

def font_load_file(Context ctx, path):
    """Wrap ``cui_font_load_file``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef long long pycui_result = cui_font_load_file(pycui_ctx, ctx._s(path))
    return int(pycui_result)

def font_set_role(Context ctx, role, font):
    """Replace one of the built-in roles (e.g. use your brand font as CUI_FONT_BODY)."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_font_set_role(pycui_ctx, <int>role, <int>font)
    return None

def font_add_fallback(Context ctx, font, fallback):
    """Glyphs missing from `font` are looked up in `fallback` (e.g. CJK, emoji). Fallbacks are searched in the order they were added, so one added earlier wins. A font keeps up to four fallbacks; one added past the fourth is ignored."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_font_add_fallback(pycui_ctx, <int>font, <int>fallback)
    return None

def font_add_system_fallback(Context ctx):
    """Load the CJK font the system has and make it a fallback of the body, medium, display and mono roles, so Chinese, Japanese and Korean text draws without the app loading a face of its own. Faces are probed in a fixed order (Microsoft YaHei, SimHei, SimSun under %WINDIR%\Fonts on Windows; PingFang, STHeiti, Arial Unicode on macOS; Noto Sans CJK, WenQuanYi and AR PL UMing on Linux), and the first one found wins. Returns the font, or -1 when the system has none, in which case nothing is loaded. Off by default, because the face takes as much memory as its file (17 to 20 MB) and reading it adds up to about 10 ms to startup, which an app without CJK text should not pay; cui_ctx_desc.load_system_cjk calls this when the context is made. Each call loads the face again: call it once. It falls back from the roles as they are when it runs, so a context made with no_default_fonts (or a CUI_NO_DEFAULT_FONTS build) loads nothing: set your own role with cui_font_set_role first and call this afterwards."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef long long pycui_result = cui_font_add_system_fallback(pycui_ctx)
    return int(pycui_result)

def box_begin(Context ctx, *, id=None, dir=None, width=None, height=None, min_width=None, max_width=None, min_height=None, max_height=None, pad=None, pad_x=None, pad_y=None, pad_top=None, pad_right=None, pad_bottom=None, pad_left=None, gap=None, columns=None, min_column_width=None, wrap=False, align=None, justify=None, bg=None, border_color=None, border=None, radius=None, radius_tl=None, radius_tr=None, radius_br=None, radius_bl=None, elevation=None, scroll_x=False, scroll_y=False, clip=False, opacity=None, direction=None):
    """Wrap ``cui_box_begin``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_box opts
    memset(&opts, 0, sizeof(opts))
    if id is not None:
        opts.id = ctx._s(id)
    if dir is not None:
        opts.dir = <int>(dir)
    if width is not None:
        to_size(width, &opts.width)
    if height is not None:
        to_size(height, &opts.height)
    if min_width is not None:
        opts.min_width = <float>(min_width)
    if max_width is not None:
        opts.max_width = <float>(max_width)
    if min_height is not None:
        opts.min_height = <float>(min_height)
    if max_height is not None:
        opts.max_height = <float>(max_height)
    if pad is not None:
        opts.pad = <float>(pad)
    if pad_x is not None:
        opts.pad_x = <float>(pad_x)
    if pad_y is not None:
        opts.pad_y = <float>(pad_y)
    if pad_top is not None:
        opts.pad_top = <float>(pad_top)
    if pad_right is not None:
        opts.pad_right = <float>(pad_right)
    if pad_bottom is not None:
        opts.pad_bottom = <float>(pad_bottom)
    if pad_left is not None:
        opts.pad_left = <float>(pad_left)
    if gap is not None:
        opts.gap = <float>(gap)
    if columns is not None:
        opts.columns = <int>(columns)
    if min_column_width is not None:
        opts.min_column_width = <float>(min_column_width)
    opts.wrap = <uint8_t>bool(wrap)
    if align is not None:
        opts.align = <int>(align)
    if justify is not None:
        opts.justify = <int>(justify)
    if bg is not None:
        to_color(bg, &opts.bg)
    if border_color is not None:
        to_color(border_color, &opts.border_color)
    if border is not None:
        opts.border = <float>(border)
    if radius is not None:
        opts.radius = <float>(radius)
    if radius_tl is not None:
        opts.radius_tl = <float>(radius_tl)
    if radius_tr is not None:
        opts.radius_tr = <float>(radius_tr)
    if radius_br is not None:
        opts.radius_br = <float>(radius_br)
    if radius_bl is not None:
        opts.radius_bl = <float>(radius_bl)
    if elevation is not None:
        opts.elevation = <int>(elevation)
    opts.scroll_x = <uint8_t>bool(scroll_x)
    opts.scroll_y = <uint8_t>bool(scroll_y)
    opts.clip = <uint8_t>bool(clip)
    if opacity is not None:
        opts.opacity = <float>(opacity)
    if direction is not None:
        opts.direction = <int>(direction)
    cdef long long pycui_result = cui_box_begin(pycui_ctx, &opts)
    return int(pycui_result)

def box_end(Context ctx):
    """Wrap ``cui_box_end``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_box_end(pycui_ctx)
    return None

def row_begin(Context ctx, *, id=None, dir=None, width=None, height=None, min_width=None, max_width=None, min_height=None, max_height=None, pad=None, pad_x=None, pad_y=None, pad_top=None, pad_right=None, pad_bottom=None, pad_left=None, gap=None, columns=None, min_column_width=None, wrap=False, align=None, justify=None, bg=None, border_color=None, border=None, radius=None, radius_tl=None, radius_tr=None, radius_br=None, radius_bl=None, elevation=None, scroll_x=False, scroll_y=False, clip=False, opacity=None, direction=None):
    """Wrap ``cui_row_begin``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_box opts
    memset(&opts, 0, sizeof(opts))
    if id is not None:
        opts.id = ctx._s(id)
    if dir is not None:
        opts.dir = <int>(dir)
    if width is not None:
        to_size(width, &opts.width)
    if height is not None:
        to_size(height, &opts.height)
    if min_width is not None:
        opts.min_width = <float>(min_width)
    if max_width is not None:
        opts.max_width = <float>(max_width)
    if min_height is not None:
        opts.min_height = <float>(min_height)
    if max_height is not None:
        opts.max_height = <float>(max_height)
    if pad is not None:
        opts.pad = <float>(pad)
    if pad_x is not None:
        opts.pad_x = <float>(pad_x)
    if pad_y is not None:
        opts.pad_y = <float>(pad_y)
    if pad_top is not None:
        opts.pad_top = <float>(pad_top)
    if pad_right is not None:
        opts.pad_right = <float>(pad_right)
    if pad_bottom is not None:
        opts.pad_bottom = <float>(pad_bottom)
    if pad_left is not None:
        opts.pad_left = <float>(pad_left)
    if gap is not None:
        opts.gap = <float>(gap)
    if columns is not None:
        opts.columns = <int>(columns)
    if min_column_width is not None:
        opts.min_column_width = <float>(min_column_width)
    opts.wrap = <uint8_t>bool(wrap)
    if align is not None:
        opts.align = <int>(align)
    if justify is not None:
        opts.justify = <int>(justify)
    if bg is not None:
        to_color(bg, &opts.bg)
    if border_color is not None:
        to_color(border_color, &opts.border_color)
    if border is not None:
        opts.border = <float>(border)
    if radius is not None:
        opts.radius = <float>(radius)
    if radius_tl is not None:
        opts.radius_tl = <float>(radius_tl)
    if radius_tr is not None:
        opts.radius_tr = <float>(radius_tr)
    if radius_br is not None:
        opts.radius_br = <float>(radius_br)
    if radius_bl is not None:
        opts.radius_bl = <float>(radius_bl)
    if elevation is not None:
        opts.elevation = <int>(elevation)
    opts.scroll_x = <uint8_t>bool(scroll_x)
    opts.scroll_y = <uint8_t>bool(scroll_y)
    opts.clip = <uint8_t>bool(clip)
    if opacity is not None:
        opts.opacity = <float>(opacity)
    if direction is not None:
        opts.direction = <int>(direction)
    cdef long long pycui_result = cui_row_begin(pycui_ctx, &opts)
    return int(pycui_result)

def column_begin(Context ctx, *, id=None, dir=None, width=None, height=None, min_width=None, max_width=None, min_height=None, max_height=None, pad=None, pad_x=None, pad_y=None, pad_top=None, pad_right=None, pad_bottom=None, pad_left=None, gap=None, columns=None, min_column_width=None, wrap=False, align=None, justify=None, bg=None, border_color=None, border=None, radius=None, radius_tl=None, radius_tr=None, radius_br=None, radius_bl=None, elevation=None, scroll_x=False, scroll_y=False, clip=False, opacity=None, direction=None):
    """Wrap ``cui_column_begin``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_box opts
    memset(&opts, 0, sizeof(opts))
    if id is not None:
        opts.id = ctx._s(id)
    if dir is not None:
        opts.dir = <int>(dir)
    if width is not None:
        to_size(width, &opts.width)
    if height is not None:
        to_size(height, &opts.height)
    if min_width is not None:
        opts.min_width = <float>(min_width)
    if max_width is not None:
        opts.max_width = <float>(max_width)
    if min_height is not None:
        opts.min_height = <float>(min_height)
    if max_height is not None:
        opts.max_height = <float>(max_height)
    if pad is not None:
        opts.pad = <float>(pad)
    if pad_x is not None:
        opts.pad_x = <float>(pad_x)
    if pad_y is not None:
        opts.pad_y = <float>(pad_y)
    if pad_top is not None:
        opts.pad_top = <float>(pad_top)
    if pad_right is not None:
        opts.pad_right = <float>(pad_right)
    if pad_bottom is not None:
        opts.pad_bottom = <float>(pad_bottom)
    if pad_left is not None:
        opts.pad_left = <float>(pad_left)
    if gap is not None:
        opts.gap = <float>(gap)
    if columns is not None:
        opts.columns = <int>(columns)
    if min_column_width is not None:
        opts.min_column_width = <float>(min_column_width)
    opts.wrap = <uint8_t>bool(wrap)
    if align is not None:
        opts.align = <int>(align)
    if justify is not None:
        opts.justify = <int>(justify)
    if bg is not None:
        to_color(bg, &opts.bg)
    if border_color is not None:
        to_color(border_color, &opts.border_color)
    if border is not None:
        opts.border = <float>(border)
    if radius is not None:
        opts.radius = <float>(radius)
    if radius_tl is not None:
        opts.radius_tl = <float>(radius_tl)
    if radius_tr is not None:
        opts.radius_tr = <float>(radius_tr)
    if radius_br is not None:
        opts.radius_br = <float>(radius_br)
    if radius_bl is not None:
        opts.radius_bl = <float>(radius_bl)
    if elevation is not None:
        opts.elevation = <int>(elevation)
    opts.scroll_x = <uint8_t>bool(scroll_x)
    opts.scroll_y = <uint8_t>bool(scroll_y)
    opts.clip = <uint8_t>bool(clip)
    if opacity is not None:
        opts.opacity = <float>(opacity)
    if direction is not None:
        opts.direction = <int>(direction)
    cdef long long pycui_result = cui_column_begin(pycui_ctx, &opts)
    return int(pycui_result)

def spacer(Context ctx):
    """Wrap ``cui_spacer``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_spacer(pycui_ctx)
    return None

def gap(Context ctx, size):
    """Wrap ``cui_gap``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_gap(pycui_ctx, <float>size)
    return None

def separator(Context ctx):
    """Wrap ``cui_separator``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_separator(pycui_ctx)
    return None

def card_begin(Context ctx, *, id=None, width=None, height=None, min_width=None, max_width=None, pad=None, pad_x=None, pad_y=None, gap=None, dir=None, align=None, wrap=False, hoverable=False, muted=False, selected=False):
    """Wrap ``cui_card_begin``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_card_opts opts
    memset(&opts, 0, sizeof(opts))
    if id is not None:
        opts.id = ctx._s(id)
    if width is not None:
        to_size(width, &opts.width)
    if height is not None:
        to_size(height, &opts.height)
    if min_width is not None:
        opts.min_width = <float>(min_width)
    if max_width is not None:
        opts.max_width = <float>(max_width)
    if pad is not None:
        opts.pad = <float>(pad)
    if pad_x is not None:
        opts.pad_x = <float>(pad_x)
    if pad_y is not None:
        opts.pad_y = <float>(pad_y)
    if gap is not None:
        opts.gap = <float>(gap)
    if dir is not None:
        opts.dir = <int>(dir)
    if align is not None:
        opts.align = <int>(align)
    opts.wrap = <uint8_t>bool(wrap)
    opts.hoverable = <uint8_t>bool(hoverable)
    opts.muted = <uint8_t>bool(muted)
    opts.selected = <uint8_t>bool(selected)
    cdef bint pycui_result = cui_card_begin(pycui_ctx, &opts)
    return bool(pycui_result)

def card_end(Context ctx):
    """Wrap ``cui_card_end``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_card_end(pycui_ctx)
    return None

def scroll_begin(Context ctx, *, id=None, width=None, height=None, horizontal=False, pad=None, gap=None, fade_edges=False, fade_color=None):
    """Wrap ``cui_scroll_begin``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_scroll_opts opts
    memset(&opts, 0, sizeof(opts))
    if id is not None:
        opts.id = ctx._s(id)
    if width is not None:
        to_size(width, &opts.width)
    if height is not None:
        to_size(height, &opts.height)
    opts.horizontal = <uint8_t>bool(horizontal)
    if pad is not None:
        opts.pad = <float>(pad)
    if gap is not None:
        opts.gap = <float>(gap)
    opts.fade_edges = <uint8_t>bool(fade_edges)
    if fade_color is not None:
        to_color(fade_color, &opts.fade_color)
    cui_scroll_begin(pycui_ctx, &opts)
    return None

def scroll_end(Context ctx):
    """Wrap ``cui_scroll_end``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_scroll_end(pycui_ctx)
    return None

def scroll_to(Context ctx, scroll_id, y):
    """Wrap ``cui_scroll_to``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_scroll_to(pycui_ctx, ctx._s(scroll_id), <float>y)
    return None

def scroll_reveal(Context ctx, scroll_id, row):
    """Scrolls the area the least that shows `row` (any id from cui_box_begin, cui_last_id or cui_make_id), comparing both rectangles from the latest layout: nothing when the row is wholly in view or either rectangle is not known yet, else just enough to show its clipped edge; a row taller than the view gets its top at the top. For keyboard selection in a list."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_scroll_reveal(pycui_ctx, ctx._s(scroll_id), <uint32_t>row)
    return None

def set_click_on_press(Context ctx, enabled):
    """Trigger click actions on left mouse press instead of release (default: false). Persists across frames. Drag-capable controls (sliders, swipe rows, scrub numbers, canvases) still wait for release so dragging and clicking stay distinct."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_set_click_on_press(pycui_ctx, <uint8_t>bool(enabled))
    return None

def is_click_on_press(Context ctx):
    """Whether click actions currently trigger on left mouse press (top of the click-on-press scope stack, or the global setting if no scope is active)."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef bint pycui_result = cui_is_click_on_press(pycui_ctx)
    return bool(pycui_result)

def push_click_on_press(Context ctx, enabled):
    """Override click-on-press for the following widgets until the matching cui_pop_click_on_press (or use cui_click_on_press_scope). Overrides work in both directions (true inside false, or false inside true). Up to 32 overrides fit; further pushes keep the current mode and still require matching pops."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_push_click_on_press(pycui_ctx, <uint8_t>bool(enabled))
    return None

def pop_click_on_press(Context ctx):
    """End the most recent cui_push_click_on_press override."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_pop_click_on_press(pycui_ctx)
    return None

def push_focus_scope(Context ctx, id, active):
    """Restrict Tab / Shift+Tab navigation to widgets built inside the active scope (for example, the focused pane in a multi-pane workspace). An inactive scope and its descendants remain clickable but outside the Tab order. With no active scope, Tab visits unscoped controls. An open modal takes precedence."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_push_focus_scope(pycui_ctx, <uint32_t>id, <uint8_t>bool(active))
    return None

def pop_focus_scope(Context ctx):
    """Wrap ``cui_pop_focus_scope``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_pop_focus_scope(pycui_ctx)
    return None

def text(Context ctx, text, *, font=None, size=None, color=None, align=None, nowrap=False, tabular=False, selectable=False, width=None, line_height=None, direction=None):
    """Wrap ``cui_text_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_text_opts opts
    memset(&opts, 0, sizeof(opts))
    if font is not None:
        opts.font = <int>(font)
    if size is not None:
        opts.size = <float>(size)
    if color is not None:
        to_color(color, &opts.color)
    if align is not None:
        opts.align = <int>(align)
    opts.nowrap = <uint8_t>bool(nowrap)
    opts.tabular = <uint8_t>bool(tabular)
    opts.selectable = <uint8_t>bool(selectable)
    if width is not None:
        to_size(width, &opts.width)
    if line_height is not None:
        opts.line_height = <float>(line_height)
    if direction is not None:
        opts.direction = <int>(direction)
    cui_text_ex(pycui_ctx, ctx._s(text), &opts)
    return None

def heading(Context ctx, text, level):
    """Wrap ``cui_heading``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_heading(pycui_ctx, ctx._s(text), <int>level)
    return None

def label(Context ctx, text):
    """Wrap ``cui_label``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_label(pycui_ctx, ctx._s(text))
    return None

def secondary(Context ctx, text):
    """Wrap ``cui_secondary``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_secondary(pycui_ctx, ctx._s(text))
    return None

def muted(Context ctx, text):
    """Wrap ``cui_muted``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_muted(pycui_ctx, ctx._s(text))
    return None

def code(Context ctx, text):
    """Wrap ``cui_code``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_code(pycui_ctx, ctx._s(text))
    return None

def kbd(Context ctx, keys):
    """Wrap ``cui_kbd``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_kbd(pycui_ctx, ctx._s(keys))
    return None

def link(Context ctx, text):
    """Wrap ``cui_link``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef bint pycui_result = cui_link(pycui_ctx, ctx._s(text))
    return bool(pycui_result)

def icon(Context ctx, icon, size, color):
    """Wrap ``cui_icon``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_color pycui_value_color
    to_color(color, &pycui_value_color)
    cui_icon(pycui_ctx, ctx._s(icon), <float>size, pycui_value_color)
    return None

def button(Context ctx, label, *, variant=None, size=None, icon=None, icon_right=None, disabled=False, loading=False, full_width=False, selected=False, tooltip=None, shortcut=None, width=None, color=None):
    """Wrap ``cui_button_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_button_opts opts
    memset(&opts, 0, sizeof(opts))
    if variant is not None:
        opts.variant = <int>(variant)
    if size is not None:
        opts.size = <int>(size)
    if icon is not None:
        opts.icon = ctx._s(icon)
    if icon_right is not None:
        opts.icon_right = ctx._s(icon_right)
    opts.disabled = <uint8_t>bool(disabled)
    opts.loading = <uint8_t>bool(loading)
    opts.full_width = <uint8_t>bool(full_width)
    opts.selected = <uint8_t>bool(selected)
    if tooltip is not None:
        opts.tooltip = ctx._s(tooltip)
    if shortcut is not None:
        opts.shortcut = ctx._s(shortcut)
    if width is not None:
        to_size(width, &opts.width)
    if color is not None:
        to_color(color, &opts.color)
    cdef bint pycui_result = cui_button_ex(pycui_ctx, ctx._s(label), &opts)
    return bool(pycui_result)

def icon_button(Context ctx, icon, *, variant=None, size=None, icon_right=None, disabled=False, loading=False, full_width=False, selected=False, tooltip=None, shortcut=None, width=None, color=None):
    """Square/round button with only an icon. Give it a tooltip so it has a name."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_button_opts opts
    memset(&opts, 0, sizeof(opts))
    if variant is not None:
        opts.variant = <int>(variant)
    if size is not None:
        opts.size = <int>(size)
    if icon_right is not None:
        opts.icon_right = ctx._s(icon_right)
    opts.disabled = <uint8_t>bool(disabled)
    opts.loading = <uint8_t>bool(loading)
    opts.full_width = <uint8_t>bool(full_width)
    opts.selected = <uint8_t>bool(selected)
    if tooltip is not None:
        opts.tooltip = ctx._s(tooltip)
    if shortcut is not None:
        opts.shortcut = ctx._s(shortcut)
    if width is not None:
        to_size(width, &opts.width)
    if color is not None:
        to_color(color, &opts.color)
    cdef bint pycui_result = cui_icon_button_ex(pycui_ctx, ctx._s(icon), &opts)
    return bool(pycui_result)

def segmented(Context ctx, id, items, index=0, *, size=None, full_width=False, icons=None):
    """Wrap ``cui_segmented_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef const char *const *pycui_ptr_items
    cdef int pycui_n_items
    cdef int pycui_out_index = <int>index
    cdef cui_segmented_opts opts
    pycui_ptr_items = _s_array_any(ctx, items, &pycui_n_items)
    memset(&opts, 0, sizeof(opts))
    if size is not None:
        opts.size = <int>(size)
    opts.full_width = <uint8_t>bool(full_width)
    if icons is not None:
        opts.icons = ctx._s_array_z(icons)
    cdef bint pycui_result = cui_segmented_ex(pycui_ctx, ctx._s(id), pycui_ptr_items, pycui_n_items, &pycui_out_index, &opts)
    return (bool(pycui_result), int(pycui_out_index))

def checkbox(Context ctx, label, value=False, *, description=None, disabled=False, indeterminate=False):
    """Wrap ``cui_checkbox_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef c_bool pycui_out_value = <c_bool>bool(value)
    cdef cui_check_opts opts
    memset(&opts, 0, sizeof(opts))
    if description is not None:
        opts.description = ctx._s(description)
    opts.disabled = <uint8_t>bool(disabled)
    opts.indeterminate = <uint8_t>bool(indeterminate)
    cdef bint pycui_result = cui_checkbox_ex(pycui_ctx, ctx._s(label), &pycui_out_value, &opts)
    return (bool(pycui_result), bool(pycui_out_value))

def switch(Context ctx, label, value=False, *, description=None, disabled=False, indeterminate=False):
    """Wrap ``cui_switch_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef c_bool pycui_out_value = <c_bool>bool(value)
    cdef cui_check_opts opts
    memset(&opts, 0, sizeof(opts))
    if description is not None:
        opts.description = ctx._s(description)
    opts.disabled = <uint8_t>bool(disabled)
    opts.indeterminate = <uint8_t>bool(indeterminate)
    cdef bint pycui_result = cui_switch_ex(pycui_ctx, ctx._s(label), &pycui_out_value, &opts)
    return (bool(pycui_result), bool(pycui_out_value))

def radio(Context ctx, label, option, value=0, *, description=None, disabled=False, indeterminate=False):
    """Wrap ``cui_radio_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef int pycui_out_value = <int>value
    cdef cui_check_opts opts
    memset(&opts, 0, sizeof(opts))
    if description is not None:
        opts.description = ctx._s(description)
    opts.disabled = <uint8_t>bool(disabled)
    opts.indeterminate = <uint8_t>bool(indeterminate)
    cdef bint pycui_result = cui_radio_ex(pycui_ctx, ctx._s(label), &pycui_out_value, <int>option, &opts)
    return (bool(pycui_result), int(pycui_out_value))

def radio_group(Context ctx, id, items, index=0):
    """Wrap ``cui_radio_group``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef const char *const *pycui_ptr_items
    cdef int pycui_n_items
    cdef int pycui_out_index = <int>index
    pycui_ptr_items = _s_array_any(ctx, items, &pycui_n_items)
    cdef bint pycui_result = cui_radio_group(pycui_ctx, ctx._s(id), pycui_ptr_items, pycui_n_items, &pycui_out_index)
    return (bool(pycui_result), int(pycui_out_index))

def slider(Context ctx, label, min, max, value=0.0, *, step=None, show_value=False, format=None, disabled=False, width=None):
    """Elastic slider: the track stretches like rubber when dragged past its ends."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef float pycui_out_value = <float>value
    cdef cui_slider_opts opts
    memset(&opts, 0, sizeof(opts))
    if step is not None:
        opts.step = <float>(step)
    opts.show_value = <uint8_t>bool(show_value)
    if format is not None:
        opts.format = ctx._s(format)
    opts.disabled = <uint8_t>bool(disabled)
    if width is not None:
        to_size(width, &opts.width)
    cdef bint pycui_result = cui_slider_ex(pycui_ctx, ctx._s(label), &pycui_out_value, <float>min, <float>max, &opts)
    return (bool(pycui_result), float(pycui_out_value))

def range_slider(Context ctx, label, min, max, lo=0.0, hi=0.0):
    """Range slider with two non-crossing thumbs. Tab focuses the range, Space selects the other thumb, and the slider keys adjust the focused thumb."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef float pycui_out_lo = <float>lo
    cdef float pycui_out_hi = <float>hi
    cdef bint pycui_result = cui_range_slider(pycui_ctx, ctx._s(label), &pycui_out_lo, &pycui_out_hi, <float>min, <float>max)
    return (bool(pycui_result), float(pycui_out_lo), float(pycui_out_hi))

def rating(Context ctx, id, max, value=0):
    """Wrap ``cui_rating``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef int pycui_out_value = <int>value
    cdef bint pycui_result = cui_rating(pycui_ctx, ctx._s(id), &pycui_out_value, <int>max)
    return (bool(pycui_result), int(pycui_out_value))

def chip(Context ctx, label, selected=False, *, icon=None, disabled=False):
    """Wrap ``cui_chip_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef c_bool pycui_out_selected = <c_bool>bool(selected)
    cdef cui_chip_opts opts
    memset(&opts, 0, sizeof(opts))
    if icon is not None:
        opts.icon = ctx._s(icon)
    opts.disabled = <uint8_t>bool(disabled)
    cdef bint pycui_result = cui_chip_ex(pycui_ctx, ctx._s(label), &pycui_out_selected, &opts)
    return (bool(pycui_result), bool(pycui_out_selected))

def input(Context ctx, id, text='', *, label=None, placeholder=None, icon=None, hint=None, error=None, password=False, disabled=False, clearable=False, autofocus=False, read_only=False, size=None, width=None, height=None, prefix=None, suffix=None):
    """Single line text field. Returns CUI_CHANGED / CUI_SUBMITTED (Enter) flags."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef char *pycui_buf_buf
    cdef size_t pycui_cap_buf
    cdef cui_input_opts opts
    pycui_buf_buf = ctx._text_buffer(('cui_input_ex', id, 'text'), text, &pycui_cap_buf)
    memset(&opts, 0, sizeof(opts))
    if label is not None:
        opts.label = ctx._s(label)
    if placeholder is not None:
        opts.placeholder = ctx._s(placeholder)
    if icon is not None:
        opts.icon = ctx._s(icon)
    if hint is not None:
        opts.hint = ctx._s(hint)
    if error is not None:
        opts.error = ctx._s(error)
    opts.password = <uint8_t>bool(password)
    opts.disabled = <uint8_t>bool(disabled)
    opts.clearable = <uint8_t>bool(clearable)
    opts.autofocus = <uint8_t>bool(autofocus)
    opts.read_only = <uint8_t>bool(read_only)
    if size is not None:
        opts.size = <int>(size)
    if width is not None:
        to_size(width, &opts.width)
    if height is not None:
        opts.height = <float>(height)
    if prefix is not None:
        opts.prefix = ctx._s(prefix)
    if suffix is not None:
        opts.suffix = ctx._s(suffix)
    cdef int pycui_flags
    pycui_flags = cui_input_ex(pycui_ctx, ctx._s(id), pycui_buf_buf, pycui_cap_buf, &opts)
    return ctx._text_result(('cui_input_ex', id, 'text'), pycui_flags)

def textarea(Context ctx, id, text='', *, label=None, placeholder=None, icon=None, hint=None, error=None, password=False, disabled=False, clearable=False, autofocus=False, read_only=False, size=None, width=None, height=None, prefix=None, suffix=None):
    """Multi-line text area with word wrap. The wheel scrolls the text first and goes to the enclosing scroll view at the text area's edges."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef char *pycui_buf_buf
    cdef size_t pycui_cap_buf
    cdef cui_input_opts opts
    pycui_buf_buf = ctx._text_buffer(('cui_textarea_ex', id, 'text'), text, &pycui_cap_buf)
    memset(&opts, 0, sizeof(opts))
    if label is not None:
        opts.label = ctx._s(label)
    if placeholder is not None:
        opts.placeholder = ctx._s(placeholder)
    if icon is not None:
        opts.icon = ctx._s(icon)
    if hint is not None:
        opts.hint = ctx._s(hint)
    if error is not None:
        opts.error = ctx._s(error)
    opts.password = <uint8_t>bool(password)
    opts.disabled = <uint8_t>bool(disabled)
    opts.clearable = <uint8_t>bool(clearable)
    opts.autofocus = <uint8_t>bool(autofocus)
    opts.read_only = <uint8_t>bool(read_only)
    if size is not None:
        opts.size = <int>(size)
    if width is not None:
        to_size(width, &opts.width)
    if height is not None:
        opts.height = <float>(height)
    if prefix is not None:
        opts.prefix = ctx._s(prefix)
    if suffix is not None:
        opts.suffix = ctx._s(suffix)
    cdef int pycui_flags
    pycui_flags = cui_textarea_ex(pycui_ctx, ctx._s(id), pycui_buf_buf, pycui_cap_buf, &opts)
    return ctx._text_result(('cui_textarea_ex', id, 'text'), pycui_flags)

def search(Context ctx, id, text='', *, label=None, placeholder=None, icon=None, hint=None, error=None, password=False, disabled=False, clearable=False, autofocus=False, read_only=False, size=None, width=None, height=None, prefix=None, suffix=None):
    """Search field with a search icon and a clear button."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef char *pycui_buf_buf
    cdef size_t pycui_cap_buf
    cdef cui_input_opts opts
    pycui_buf_buf = ctx._text_buffer(('cui_search_ex', id, 'text'), text, &pycui_cap_buf)
    memset(&opts, 0, sizeof(opts))
    if label is not None:
        opts.label = ctx._s(label)
    if placeholder is not None:
        opts.placeholder = ctx._s(placeholder)
    if icon is not None:
        opts.icon = ctx._s(icon)
    if hint is not None:
        opts.hint = ctx._s(hint)
    if error is not None:
        opts.error = ctx._s(error)
    opts.password = <uint8_t>bool(password)
    opts.disabled = <uint8_t>bool(disabled)
    opts.clearable = <uint8_t>bool(clearable)
    opts.autofocus = <uint8_t>bool(autofocus)
    opts.read_only = <uint8_t>bool(read_only)
    if size is not None:
        opts.size = <int>(size)
    if width is not None:
        to_size(width, &opts.width)
    if height is not None:
        opts.height = <float>(height)
    if prefix is not None:
        opts.prefix = ctx._s(prefix)
    if suffix is not None:
        opts.suffix = ctx._s(suffix)
    cdef int pycui_flags
    pycui_flags = cui_search_ex(pycui_ctx, ctx._s(id), pycui_buf_buf, pycui_cap_buf, &opts)
    return ctx._text_result(('cui_search_ex', id, 'text'), pycui_flags)

def number(Context ctx, id, min, max, value=0.0, *, label=None, step=None, decimals=None, disabled=False, width=None, suffix=None):
    """A bounded number field. Only complete finite drafts update the value. Enter or loss of focus shows the accepted value using opts.decimals."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef double pycui_out_value = <double>value
    cdef cui_number_opts opts
    memset(&opts, 0, sizeof(opts))
    if label is not None:
        opts.label = ctx._s(label)
    if step is not None:
        opts.step = <double>(step)
    if decimals is not None:
        opts.decimals = <int>(decimals)
    opts.disabled = <uint8_t>bool(disabled)
    if width is not None:
        to_size(width, &opts.width)
    if suffix is not None:
        opts.suffix = ctx._s(suffix)
    cdef bint pycui_result = cui_number_ex(pycui_ctx, ctx._s(id), &pycui_out_value, <double>min, <double>max, &opts)
    return (bool(pycui_result), float(pycui_out_value))

def select(Context ctx, id, items, index=0, *, label=None, placeholder=None, icons=None, searchable=False, disabled=False, width=None):
    """Enter opens the list or picks the highlighted item. A searchable select returns focus to its trigger when its list closes."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef const char *const *pycui_ptr_items
    cdef int pycui_n_items
    cdef int pycui_out_index = <int>index
    cdef cui_select_opts opts
    pycui_ptr_items = _s_array_any(ctx, items, &pycui_n_items)
    memset(&opts, 0, sizeof(opts))
    if label is not None:
        opts.label = ctx._s(label)
    if placeholder is not None:
        opts.placeholder = ctx._s(placeholder)
    if icons is not None:
        opts.icons = ctx._s_array_z(icons)
    opts.searchable = <uint8_t>bool(searchable)
    opts.disabled = <uint8_t>bool(disabled)
    if width is not None:
        to_size(width, &opts.width)
    cdef bint pycui_result = cui_select_ex(pycui_ctx, ctx._s(id), pycui_ptr_items, pycui_n_items, &pycui_out_index, &opts)
    return (bool(pycui_result), int(pycui_out_index))

def date_today():
    """Wrap ``cui_date_today``."""
    cdef cui_date pycui_result = cui_date_today()
    return from_date(&pycui_result)

def calendar(Context ctx, id, value=None):
    """Wrap ``cui_calendar``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_date pycui_out_value
    to_date(value, &pycui_out_value)
    cdef bint pycui_result = cui_calendar(pycui_ctx, ctx._s(id), &pycui_out_value)
    return (bool(pycui_result), from_date(&pycui_out_value))

def date_picker(Context ctx, id, value=None, *, label=None, placeholder=None, width=None):
    """Wrap ``cui_date_picker_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_date pycui_out_value
    cdef cui_date_opts opts
    to_date(value, &pycui_out_value)
    memset(&opts, 0, sizeof(opts))
    if label is not None:
        opts.label = ctx._s(label)
    if placeholder is not None:
        opts.placeholder = ctx._s(placeholder)
    if width is not None:
        to_size(width, &opts.width)
    cdef bint pycui_result = cui_date_picker_ex(pycui_ctx, ctx._s(id), &pycui_out_value, &opts)
    return (bool(pycui_result), from_date(&pycui_out_value))

def color_picker(Context ctx, id, value=None):
    """Wrap ``cui_color_picker``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_color pycui_out_value
    to_color(value, &pycui_out_value)
    cdef bint pycui_result = cui_color_picker(pycui_ctx, ctx._s(id), &pycui_out_value)
    return (bool(pycui_result), from_color(&pycui_out_value))

def tabs(Context ctx, id, items, index=0, *, variant=None, icons=None, full_width=False, badges=None, size=None):
    """Wrap ``cui_tabs_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef const char *const *pycui_ptr_items
    cdef int pycui_n_items
    cdef int pycui_out_index = <int>index
    cdef cui_tabs_opts opts
    pycui_ptr_items = _s_array_any(ctx, items, &pycui_n_items)
    memset(&opts, 0, sizeof(opts))
    if variant is not None:
        opts.variant = <int>(variant)
    if icons is not None:
        opts.icons = ctx._s_array_z(icons)
    opts.full_width = <uint8_t>bool(full_width)
    if badges is not None:
        opts.badges = ctx._s_array_z(badges)
    if size is not None:
        opts.size = <int>(size)
    cdef bint pycui_result = cui_tabs_ex(pycui_ctx, ctx._s(id), pycui_ptr_items, pycui_n_items, &pycui_out_index, &opts)
    return (bool(pycui_result), int(pycui_out_index))

def nav_item(Context ctx, label, *, icon=None, badge=None, selected=False, group=None):
    """Wrap ``cui_nav_item_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_nav_opts opts
    memset(&opts, 0, sizeof(opts))
    if icon is not None:
        opts.icon = ctx._s(icon)
    if badge is not None:
        opts.badge = ctx._s(badge)
    opts.selected = <uint8_t>bool(selected)
    if group is not None:
        opts.group = ctx._s(group)
    cdef bint pycui_result = cui_nav_item_ex(pycui_ctx, ctx._s(label), &opts)
    return bool(pycui_result)

def nav_section(Context ctx, title):
    """Wrap ``cui_nav_section``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_nav_section(pycui_ctx, ctx._s(title))
    return None

def breadcrumb(Context ctx, items):
    """Ancestor links, which show keyboard focus. Returns the clicked index or -1."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef const char *const *pycui_ptr_items
    cdef int pycui_n_items
    pycui_ptr_items = _s_array_any(ctx, items, &pycui_n_items)
    cdef long long pycui_result = cui_breadcrumb(pycui_ctx, pycui_ptr_items, pycui_n_items)
    return int(pycui_result)

def pagination(Context ctx, id, page_count, page=0):
    """Page buttons, which show keyboard focus; page is 0 based. The compact layout is chosen from the parent's inner width."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef int pycui_out_page = <int>page
    cdef bint pycui_result = cui_pagination(pycui_ctx, ctx._s(id), &pycui_out_page, <int>page_count)
    return (bool(pycui_result), int(pycui_out_page))

def stepper(Context ctx, steps, current):
    """Process steps; labels collapse to fit the width of their own row."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef const char *const *pycui_ptr_steps
    cdef int pycui_n_steps
    pycui_ptr_steps = _s_array_any(ctx, steps, &pycui_n_steps)
    cui_stepper(pycui_ctx, pycui_ptr_steps, pycui_n_steps, <int>current)
    return None

def popover_begin(Context ctx, id, *, placement=None, width=None, pad=None, gap=None):
    """Wrap ``cui_popover_begin``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_popover_opts opts
    memset(&opts, 0, sizeof(opts))
    if placement is not None:
        opts.placement = <int>(placement)
    if width is not None:
        opts.width = <float>(width)
    if pad is not None:
        opts.pad = <float>(pad)
    if gap is not None:
        opts.gap = <float>(gap)
    cdef bint pycui_result = cui_popover_begin(pycui_ctx, ctx._s(id), &opts)
    return bool(pycui_result)

def popover_end(Context ctx):
    """Wrap ``cui_popover_end``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_popover_end(pycui_ctx)
    return None

def tour(Context ctx, id, steps, step=0, *, width=None, padding=None, block_target=False, next_label=None, back_label=None, done_label=None, count_format=None):
    """What happened this frame: one of CUI_TOUR_*."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef void *pycui_ptr_steps
    cdef int pycui_n_steps
    cdef int pycui_out_step = <int>step
    cdef cui_tour_opts opts
    pycui_ptr_steps = _pack_cui_tour_step(ctx, steps, &pycui_n_steps)
    memset(&opts, 0, sizeof(opts))
    if width is not None:
        opts.width = <float>(width)
    if padding is not None:
        opts.padding = <float>(padding)
    opts.block_target = <uint8_t>bool(block_target)
    if next_label is not None:
        opts.next_label = ctx._s(next_label)
    if back_label is not None:
        opts.back_label = ctx._s(back_label)
    if done_label is not None:
        opts.done_label = ctx._s(done_label)
    if count_format is not None:
        opts.count_format = ctx._s(count_format)
    cdef long long pycui_result = cui_tour_ex(pycui_ctx, ctx._s(id), <const cui_tour_step *>pycui_ptr_steps, pycui_n_steps, &pycui_out_step, &opts)
    return (int(pycui_result), int(pycui_out_step))

def popover_open(Context ctx, id):
    """Open, close, toggle or read a popover by the id it began with, from its id scope. Close, toggle and read also work from inside its block and from the popovers in it; open there opens a popover of that id declared in the block. Once that one exists, all four use it, also while it is closed."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_popover_open(pycui_ctx, ctx._s(id))
    return None

def popover_close(Context ctx, id):
    """Wrap ``cui_popover_close``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_popover_close(pycui_ctx, ctx._s(id))
    return None

def popover_toggle(Context ctx, id):
    """Wrap ``cui_popover_toggle``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_popover_toggle(pycui_ctx, ctx._s(id))
    return None

def popover_is_open(Context ctx, id):
    """Wrap ``cui_popover_is_open``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef bint pycui_result = cui_popover_is_open(pycui_ctx, ctx._s(id))
    return bool(pycui_result)

def menu_begin(Context ctx, label, *, icon=None, variant=None, placement=None, width=None, icon_only=False):
    """Wrap ``cui_menu_begin``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_menu_opts opts
    memset(&opts, 0, sizeof(opts))
    if icon is not None:
        opts.icon = ctx._s(icon)
    if variant is not None:
        opts.variant = <int>(variant)
    if placement is not None:
        opts.placement = <int>(placement)
    if width is not None:
        opts.width = <float>(width)
    opts.icon_only = <uint8_t>bool(icon_only)
    cdef bint pycui_result = cui_menu_begin(pycui_ctx, ctx._s(label), &opts)
    return bool(pycui_result)

def menu_end(Context ctx):
    """Wrap ``cui_menu_end``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_menu_end(pycui_ctx)
    return None

def context_menu_begin(Context ctx, id):
    """Context menu: opens on right click over the previous component."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef bint pycui_result = cui_context_menu_begin(pycui_ctx, ctx._s(id))
    return bool(pycui_result)

def context_menu_end(Context ctx):
    """Wrap ``cui_context_menu_end``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_context_menu_end(pycui_ctx)
    return None

def menu_item(Context ctx, label, *, icon=None, shortcut=None, danger=False, disabled=False, checked=False, font=None, text_size=None):
    """Wrap ``cui_menu_item_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_menu_item_opts opts
    memset(&opts, 0, sizeof(opts))
    if icon is not None:
        opts.icon = ctx._s(icon)
    if shortcut is not None:
        opts.shortcut = ctx._s(shortcut)
    opts.danger = <uint8_t>bool(danger)
    opts.disabled = <uint8_t>bool(disabled)
    opts.checked = <uint8_t>bool(checked)
    if font is not None:
        opts.font = <int>(font)
    if text_size is not None:
        opts.text_size = <float>(text_size)
    cdef bint pycui_result = cui_menu_item_ex(pycui_ctx, ctx._s(label), &opts)
    return bool(pycui_result)

def menu_separator(Context ctx):
    """Wrap ``cui_menu_separator``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_menu_separator(pycui_ctx)
    return None

def menu_label(Context ctx, text):
    """Wrap ``cui_menu_label``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_menu_label(pycui_ctx, ctx._s(text))
    return None

def tooltip(Context ctx, text):
    """Tooltip for the previous component. The first hover waits for the delay, measured in elapsed time even when the app sleeps between frames. The text is copied, up to 255 bytes, and ends before a UTF-8 character that does not fit whole."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_tooltip(pycui_ctx, ctx._s(text))
    return None

def dialog_begin(Context ctx, title, open=False, *, description=None, width=None, no_close_button=False, persistent=False, draggable=False, resizable=False):
    """Modal dialog. Shown while *open is true; closing sets it to false. Escape leaves a focused text field before it can dismiss the dialog. Closing gives the focus back to the control that had it on opening, unless the focus left the dialog or another modal is open over that control."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef c_bool pycui_out_open = <c_bool>bool(open)
    cdef cui_dialog_opts opts
    memset(&opts, 0, sizeof(opts))
    if description is not None:
        opts.description = ctx._s(description)
    if width is not None:
        opts.width = <float>(width)
    opts.no_close_button = <uint8_t>bool(no_close_button)
    opts.persistent = <uint8_t>bool(persistent)
    opts.draggable = <uint8_t>bool(draggable)
    opts.resizable = <uint8_t>bool(resizable)
    cdef bint pycui_result = cui_dialog_begin(pycui_ctx, ctx._s(title), &pycui_out_open, &opts)
    return (bool(pycui_result), bool(pycui_out_open))

def dialog_end(Context ctx):
    """Wrap ``cui_dialog_end``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_dialog_end(pycui_ctx)
    return None

def dialog_footer_begin(Context ctx):
    """A right-aligned row for dialog actions."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_dialog_footer_begin(pycui_ctx)
    return None

def dialog_footer_end(Context ctx):
    """Wrap ``cui_dialog_footer_end``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_dialog_footer_end(pycui_ctx)
    return None

def sheet_begin(Context ctx, title, open=False, *, side=None, size=None, description=None):
    """Wrap ``cui_sheet_begin``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef c_bool pycui_out_open = <c_bool>bool(open)
    cdef cui_sheet_opts opts
    memset(&opts, 0, sizeof(opts))
    if side is not None:
        opts.side = <int>(side)
    if size is not None:
        opts.size = <float>(size)
    if description is not None:
        opts.description = ctx._s(description)
    cdef bint pycui_result = cui_sheet_begin(pycui_ctx, ctx._s(title), &pycui_out_open, &opts)
    return (bool(pycui_result), bool(pycui_out_open))

def sheet_end(Context ctx):
    """Wrap ``cui_sheet_end``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_sheet_end(pycui_ctx)
    return None

def toast(Context ctx, title, *, description=None, tone=None, duration=None, action=None, show_timer=False):
    """Queue a toast. Returns a handle; cui_toast_action_clicked(handle) tells whether its action button was pressed before the toast started closing."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_toast_opts opts
    memset(&opts, 0, sizeof(opts))
    if description is not None:
        opts.description = ctx._s(description)
    if tone is not None:
        opts.tone = <int>(tone)
    if duration is not None:
        opts.duration = <float>(duration)
    if action is not None:
        opts.action = ctx._s(action)
    opts.show_timer = <uint8_t>bool(show_timer)
    cdef long long pycui_result = cui_toast_ex(pycui_ctx, ctx._s(title), &opts)
    return int(pycui_result)

def toast_action_clicked(Context ctx, handle):
    """Wrap ``cui_toast_action_clicked``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef bint pycui_result = cui_toast_action_clicked(pycui_ctx, <int>handle)
    return bool(pycui_result)

def toast_dismiss(Context ctx, handle):
    """Wrap ``cui_toast_dismiss``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_toast_dismiss(pycui_ctx, <int>handle)
    return None

def alert(Context ctx, title, *, description=None, tone=None, icon=None, dismissible=False):
    """Inline alert. Returns false once dismissed (when dismissible)."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_alert_opts opts
    memset(&opts, 0, sizeof(opts))
    if description is not None:
        opts.description = ctx._s(description)
    if tone is not None:
        opts.tone = <int>(tone)
    if icon is not None:
        opts.icon = ctx._s(icon)
    opts.dismissible = <uint8_t>bool(dismissible)
    cdef bint pycui_result = cui_alert_ex(pycui_ctx, ctx._s(title), &opts)
    return bool(pycui_result)

def progress(Context ctx, value, *, indeterminate=False, tone=None, height=None, label=None, show_value=False, width=None, dither=False):
    """Wrap ``cui_progress_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_progress_opts opts
    memset(&opts, 0, sizeof(opts))
    opts.indeterminate = <uint8_t>bool(indeterminate)
    if tone is not None:
        opts.tone = <int>(tone)
    if height is not None:
        opts.height = <float>(height)
    if label is not None:
        opts.label = ctx._s(label)
    opts.show_value = <uint8_t>bool(show_value)
    if width is not None:
        to_size(width, &opts.width)
    opts.dither = <uint8_t>bool(dither)
    cui_progress_ex(pycui_ctx, <float>value, &opts)
    return None

def spinner(Context ctx, size, *, style=None, color=None, track=None):
    """most styles are square; upload and download are 25/32 as wide as tall, transfer 50/32, bounce 40/28, scan 28/32"""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_spinner_opts opts
    memset(&opts, 0, sizeof(opts))
    if style is not None:
        opts.style = <int>(style)
    if color is not None:
        to_color(color, &opts.color)
    if track is not None:
        to_color(track, &opts.track)
    cui_spinner_ex(pycui_ctx, <float>size, &opts)
    return None

def skeleton(Context ctx, width, height):
    """Wrap ``cui_skeleton``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_size pycui_value_width
    to_size(width, &pycui_value_width)
    cui_skeleton(pycui_ctx, pycui_value_width, <float>height)
    return None

def skeleton_group_begin(Context ctx, *, dither=False, width=None, gap=None):
    """Wrap ``cui_skeleton_group_begin_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_skeleton_group_opts opts
    memset(&opts, 0, sizeof(opts))
    opts.dither = <uint8_t>bool(dither)
    if width is not None:
        to_size(width, &opts.width)
    if gap is not None:
        opts.gap = <float>(gap)
    cui_skeleton_group_begin_ex(pycui_ctx, &opts)
    return None

def skeleton_group_end(Context ctx):
    """Wrap ``cui_skeleton_group_end``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_skeleton_group_end(pycui_ctx)
    return None

def badge(Context ctx, text, *, tone=None, dot=False, solid=False, icon=None, size=None):
    """Wrap ``cui_badge_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_badge_opts opts
    memset(&opts, 0, sizeof(opts))
    if tone is not None:
        opts.tone = <int>(tone)
    opts.dot = <uint8_t>bool(dot)
    opts.solid = <uint8_t>bool(solid)
    if icon is not None:
        opts.icon = ctx._s(icon)
    if size is not None:
        opts.size = <int>(size)
    cui_badge_ex(pycui_ctx, ctx._s(text), &opts)
    return None

def avatar(Context ctx, name, *, size=None, image=None, status=None, square=False):
    """Wrap ``cui_avatar_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_avatar_opts opts
    memset(&opts, 0, sizeof(opts))
    if size is not None:
        opts.size = <float>(size)
    if image is not None:
        opts.image = <uintptr_t>(image)
    if status is not None:
        opts.status = ctx._s(status)
    opts.square = <uint8_t>bool(square)
    cui_avatar_ex(pycui_ctx, ctx._s(name), &opts)
    return None

def avatar_group(Context ctx, names, max_visible, size):
    """Wrap ``cui_avatar_group``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef const char *const *pycui_ptr_names
    cdef int pycui_n_names
    pycui_ptr_names = _s_array_any(ctx, names, &pycui_n_names)
    cui_avatar_group(pycui_ctx, pycui_ptr_names, pycui_n_names, <int>max_visible, <float>size)
    return None

def empty_state(Context ctx, title, *, icon=None, description=None, action=None):
    """Empty state. Returns true when its action button is clicked."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_empty_opts opts
    memset(&opts, 0, sizeof(opts))
    if icon is not None:
        opts.icon = ctx._s(icon)
    if description is not None:
        opts.description = ctx._s(description)
    if action is not None:
        opts.action = ctx._s(action)
    cdef bint pycui_result = cui_empty_state_ex(pycui_ctx, ctx._s(title), &opts)
    return bool(pycui_result)

def metric(Context ctx, label, value, *, delta=None, delta_label=None, spark_count=None, icon=None, width=None, lower_is_better=False, color=None):
    """Wrap ``cui_metric_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_metric_opts opts
    memset(&opts, 0, sizeof(opts))
    if delta is not None:
        opts.delta = <float>(delta)
    if delta_label is not None:
        opts.delta_label = ctx._s(delta_label)
    if spark_count is not None:
        opts.spark_count = <int>(spark_count)
    if icon is not None:
        opts.icon = ctx._s(icon)
    if width is not None:
        to_size(width, &opts.width)
    opts.lower_is_better = <uint8_t>bool(lower_is_better)
    if color is not None:
        to_color(color, &opts.color)
    cui_metric_ex(pycui_ctx, ctx._s(label), ctx._s(value), &opts)
    return None

def meter(Context ctx, label, used, total, unit):
    """Wrap ``cui_meter``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_meter(pycui_ctx, ctx._s(label), <float>used, <float>total, ctx._s(unit))
    return None

def accordion_begin(Context ctx, title, open=False):
    """Accordion / disclosure. Content animates its height."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef c_bool pycui_out_open = <c_bool>bool(open)
    cdef bint pycui_result = cui_accordion_begin(pycui_ctx, ctx._s(title), &pycui_out_open)
    return (bool(pycui_result), bool(pycui_out_open))

def accordion_end(Context ctx):
    """Wrap ``cui_accordion_end``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_accordion_end(pycui_ctx)
    return None

def tree_begin(Context ctx, label, open=False, *, icon=None, leaf=False, selected=False):
    """Wrap ``cui_tree_begin``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef c_bool pycui_out_open = <c_bool>bool(open)
    cdef cui_tree_opts opts
    memset(&opts, 0, sizeof(opts))
    if icon is not None:
        opts.icon = ctx._s(icon)
    opts.leaf = <uint8_t>bool(leaf)
    opts.selected = <uint8_t>bool(selected)
    cdef bint pycui_result = cui_tree_begin(pycui_ctx, ctx._s(label), &pycui_out_open, &opts)
    return (bool(pycui_result), bool(pycui_out_open))

def tree_end(Context ctx):
    """Wrap ``cui_tree_end``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_tree_end(pycui_ctx)
    return None

def tree_clicked(Context ctx):
    """Wrap ``cui_tree_clicked``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef bint pycui_result = cui_tree_clicked(pycui_ctx)
    return bool(pycui_result)

def list_item(Context ctx, title, *, icon=None, subtitle=None, trailing=None, selected=False, avatar=None):
    """Wrap ``cui_list_item_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_list_item_opts opts
    memset(&opts, 0, sizeof(opts))
    if icon is not None:
        opts.icon = ctx._s(icon)
    if subtitle is not None:
        opts.subtitle = ctx._s(subtitle)
    if trailing is not None:
        opts.trailing = ctx._s(trailing)
    opts.selected = <uint8_t>bool(selected)
    if avatar is not None:
        opts.avatar = ctx._s(avatar)
    cdef bint pycui_result = cui_list_item_ex(pycui_ctx, ctx._s(title), &opts)
    return bool(pycui_result)

def virtual_list_begin(Context ctx, id, count, row_height, height, first=0, last=0):
    """Virtual list: only the visible rows are built, so lists with a million rows stay fast. Fills first/last with the visible range for this row count."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_size pycui_value_height
    cdef int pycui_out_first = <int>first
    cdef int pycui_out_last = <int>last
    to_size(height, &pycui_value_height)
    cui_virtual_list_begin(pycui_ctx, ctx._s(id), <int>count, <float>row_height, pycui_value_height, &pycui_out_first, &pycui_out_last)
    return int(pycui_out_first), int(pycui_out_last)

def virtual_list_end(Context ctx):
    """Wrap ``cui_virtual_list_end``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_virtual_list_end(pycui_ctx)
    return None

def table_begin(Context ctx, id, columns, *, height=None, striped=False, compact=False, selectable=False, plain=False):
    """Wrap ``cui_table_begin_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef void *pycui_ptr_columns
    cdef int pycui_n_columns
    cdef cui_table_opts opts
    pycui_ptr_columns = _pack_cui_table_column(ctx, columns, &pycui_n_columns)
    memset(&opts, 0, sizeof(opts))
    if height is not None:
        to_size(height, &opts.height)
    opts.striped = <uint8_t>bool(striped)
    opts.compact = <uint8_t>bool(compact)
    opts.selectable = <uint8_t>bool(selectable)
    opts.plain = <uint8_t>bool(plain)
    cdef bint pycui_result = cui_table_begin_ex(pycui_ctx, ctx._s(id), <const cui_table_column *>pycui_ptr_columns, pycui_n_columns, &opts)
    return bool(pycui_result)

def table_row(Context ctx, selected):
    """Begin a row. Returns true when the row is clicked."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef bint pycui_result = cui_table_row(pycui_ctx, <uint8_t>bool(selected))
    return bool(pycui_result)

def table_reveal_row(Context ctx, row):
    """Inside a cui_table block: keeps row `row` (0 for the first cui_table_row call) in view with the least movement, as cui_scroll_reveal does, from the latest layout. Only a table with `height` scrolls; others, and a row not laid out yet, are left alone."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_table_reveal_row(pycui_ctx, <int>row)
    return None

def table_group_row(Context ctx, open=False, *, disabled=False):
    """Wrap ``cui_table_group_row_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef c_bool pycui_out_open = <c_bool>bool(open)
    cdef cui_table_group_row_opts opts
    memset(&opts, 0, sizeof(opts))
    opts.disabled = <uint8_t>bool(disabled)
    cdef bint pycui_result = cui_table_group_row_ex(pycui_ctx, &pycui_out_open, &opts)
    return (bool(pycui_result), bool(pycui_out_open))

def table_cell(Context ctx):
    """Next cell; put any components inside, or use cui_table_cell_text."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_table_cell(pycui_ctx)
    return None

def table_cell_text(Context ctx, text):
    """Wrap ``cui_table_cell_text``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_table_cell_text(pycui_ctx, ctx._s(text))
    return None

def table_end(Context ctx):
    """Wrap ``cui_table_end``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_table_end(pycui_ctx)
    return None

def sparkline(Context ctx, values, width, height, color):
    """Wrap ``cui_sparkline``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef const float *pycui_ptr_values
    cdef int pycui_n_values
    cdef cui_size pycui_value_width
    cdef cui_color pycui_value_color
    pycui_ptr_values = _f_array_any(ctx, values, &pycui_n_values)
    to_size(width, &pycui_value_width)
    to_color(color, &pycui_value_color)
    cui_sparkline(pycui_ctx, pycui_ptr_values, pycui_n_values, pycui_value_width, <float>height, pycui_value_color)
    return None

def gauge(Context ctx, label, value, size):
    """Wrap ``cui_gauge``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_gauge(pycui_ctx, ctx._s(label), <float>value, <float>size)
    return None

def pattern_meter(Context ctx, id, parts, *, total=None, label=None, unit=None, format=None, free_label=None, grayscale=False, no_legend=False, height=None, width=None):
    """Wrap ``cui_pattern_meter_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef void *pycui_ptr_parts
    cdef int pycui_n_parts
    cdef cui_pattern_meter_opts opts
    pycui_ptr_parts = _pack_cui_meter_part(ctx, parts, &pycui_n_parts)
    memset(&opts, 0, sizeof(opts))
    if total is not None:
        opts.total = <float>(total)
    if label is not None:
        opts.label = ctx._s(label)
    if unit is not None:
        opts.unit = ctx._s(unit)
    if format is not None:
        opts.format = ctx._s(format)
    if free_label is not None:
        opts.free_label = ctx._s(free_label)
    opts.grayscale = <uint8_t>bool(grayscale)
    opts.no_legend = <uint8_t>bool(no_legend)
    if height is not None:
        opts.height = <float>(height)
    if width is not None:
        to_size(width, &opts.width)
    cdef long long pycui_result = cui_pattern_meter_ex(pycui_ctx, ctx._s(id), <const cui_meter_part *>pycui_ptr_parts, pycui_n_parts, &opts)
    return int(pycui_result)

def image_create(Context ctx, w, h, rgba):
    """Images"""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef const void *pycui_ptr_rgba
    cdef size_t pycui_size_rgba
    pycui_ptr_rgba = ctx._c_bytes(rgba, &pycui_size_rgba)
    cdef long long pycui_result = cui_image_create(pycui_ctx, <int>w, <int>h, pycui_ptr_rgba)
    return int(pycui_result)

def image_update(Context ctx, tex, x, y, w, h, rgba, stride):
    """Update a rectangle within an existing RGBA8 texture and request a redraw. stride is the byte distance between source rows: at least w * 4, or 0 for tightly packed."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef const void *pycui_ptr_rgba
    cdef size_t pycui_size_rgba
    pycui_ptr_rgba = ctx._c_bytes(rgba, &pycui_size_rgba)
    cui_image_update(pycui_ctx, <uintptr_t>tex, <int>x, <int>y, <int>w, <int>h, pycui_ptr_rgba, <int>stride)
    return None

def image_load(Context ctx, path, w=0, h=0):
    """Wrap ``cui_image_load``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef int pycui_out_w = <int>w
    cdef int pycui_out_h = <int>h
    cdef long long pycui_result = cui_image_load(pycui_ctx, ctx._s(path), &pycui_out_w, &pycui_out_h)
    return (int(pycui_result), int(pycui_out_w), int(pycui_out_h))

def image_load_memory(Context ctx, data, w=0, h=0):
    """The same from the bytes of an image file in memory, such as one that came over the network. Reads the formats cui_image_load does and keeps nothing of data after it returns."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef const void *pycui_ptr_data
    cdef size_t pycui_size_data
    cdef int pycui_out_w = <int>w
    cdef int pycui_out_h = <int>h
    pycui_ptr_data = ctx._c_bytes(data, &pycui_size_data)
    cdef long long pycui_result = cui_image_load_memory(pycui_ctx, pycui_ptr_data, pycui_size_data, &pycui_out_w, &pycui_out_h)
    return (int(pycui_result), int(pycui_out_w), int(pycui_out_h))

def image_destroy(Context ctx, tex):
    """Wrap ``cui_image_destroy``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_image_destroy(pycui_ctx, <uintptr_t>tex)
    return None

def image(Context ctx, tex, *, width=None, height=None, radius=None, tint=None):
    """Wrap ``cui_image_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_image_opts opts
    memset(&opts, 0, sizeof(opts))
    if width is not None:
        to_size(width, &opts.width)
    if height is not None:
        to_size(height, &opts.height)
    if radius is not None:
        opts.radius = <float>(radius)
    if tint is not None:
        to_color(tint, &opts.tint)
    cui_image_ex(pycui_ctx, <uintptr_t>tex, &opts)
    return None

def image_viewer(Context ctx, id, tex, image_w, image_h, view, *, width=None, height=None, max_zoom=None, no_toolbar=False, checkerboard=False):
    """Returns true when the view changed."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_image_view *pycui_ptr_view
    cdef cui_image_viewer_opts opts
    if view is None:
        raise TypeError("this function needs a cui.ImageView handle")
    pycui_ptr_view = <cui_image_view *>(<ImageView>view)._mem
    memset(&opts, 0, sizeof(opts))
    if width is not None:
        to_size(width, &opts.width)
    if height is not None:
        to_size(height, &opts.height)
    if max_zoom is not None:
        opts.max_zoom = <float>(max_zoom)
    opts.no_toolbar = <uint8_t>bool(no_toolbar)
    opts.checkerboard = <uint8_t>bool(checkerboard)
    cdef bint pycui_result = cui_image_viewer_ex(pycui_ctx, ctx._s(id), <uintptr_t>tex, <int>image_w, <int>image_h, pycui_ptr_view, &opts)
    return bool(pycui_result)

def cropper(Context ctx, id, tex, image_w, image_h, crop=None, *, width=None, height=None, aspect=None, round=False, min_size=None):
    """Returns true when the crop changed."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_rect pycui_out_crop
    cdef cui_cropper_opts opts
    to_rect(crop, &pycui_out_crop)
    memset(&opts, 0, sizeof(opts))
    if width is not None:
        to_size(width, &opts.width)
    if height is not None:
        to_size(height, &opts.height)
    if aspect is not None:
        opts.aspect = <float>(aspect)
    opts.round = <uint8_t>bool(round)
    if min_size is not None:
        opts.min_size = <float>(min_size)
    cdef bint pycui_result = cui_cropper_ex(pycui_ctx, ctx._s(id), <uintptr_t>tex, <int>image_w, <int>image_h, &pycui_out_crop, &opts)
    return (bool(pycui_result), from_rect(&pycui_out_crop))

def command_palette(Context ctx, commands, open=False):
    """Spotlight style command palette. Returns the index of the chosen command, or -1. Open it with a shortcut: if (cui_shortcut(ui, CUI_MOD_PRIMARY, CUI_KEY_K)) open = true;"""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef c_bool pycui_out_open = <c_bool>bool(open)
    cdef void *pycui_ptr_commands
    cdef int pycui_n_commands
    pycui_ptr_commands = _pack_cui_command(ctx, commands, &pycui_n_commands)
    cdef long long pycui_result = cui_command_palette(pycui_ctx, &pycui_out_open, <const cui_command *>pycui_ptr_commands, pycui_n_commands)
    return (int(pycui_result), bool(pycui_out_open))

def command_palette_query(Context ctx):
    """The text typed into the palette's search field, or "" while it is closed. Call it in the same id scope as cui_command_palette; before that call it is the text as of the last frame. The string is the palette's own and changes with its next call."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef const char *pycui_result = cui_command_palette_query(pycui_ctx)
    return _decode(pycui_result)

def radio_cards(Context ctx, id, choices, index=0, *, columns=None):
    """Wrap ``cui_radio_cards_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef void *pycui_ptr_choices
    cdef int pycui_n_choices
    cdef int pycui_out_index = <int>index
    cdef cui_radio_cards_opts opts
    pycui_ptr_choices = _pack_cui_choice(ctx, choices, &pycui_n_choices)
    memset(&opts, 0, sizeof(opts))
    if columns is not None:
        opts.columns = <int>(columns)
    cdef bint pycui_result = cui_radio_cards_ex(pycui_ctx, ctx._s(id), <const cui_choice *>pycui_ptr_choices, pycui_n_choices, &pycui_out_index, &opts)
    return (bool(pycui_result), int(pycui_out_index))

def tag_input(Context ctx, id, text='', *, label=None, placeholder=None, max_tags=None, width=None):
    """max_tags applies to every tag, including a batch separated by commas."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef char *pycui_buf_buf
    cdef size_t pycui_cap_buf
    cdef cui_tag_opts opts
    pycui_buf_buf = ctx._text_buffer(('cui_tag_input_ex', id, 'text'), text, &pycui_cap_buf)
    memset(&opts, 0, sizeof(opts))
    if label is not None:
        opts.label = ctx._s(label)
    if placeholder is not None:
        opts.placeholder = ctx._s(placeholder)
    if max_tags is not None:
        opts.max_tags = <int>(max_tags)
    if width is not None:
        to_size(width, &opts.width)
    cdef int pycui_flags
    pycui_flags = cui_tag_input_ex(pycui_ctx, ctx._s(id), pycui_buf_buf, pycui_cap_buf, &opts)
    return ctx._text_result(('cui_tag_input_ex', id, 'text'), pycui_flags)

def button_group_begin(Context ctx):
    """Connected buttons. Put buttons between begin and end."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_button_group_begin(pycui_ctx)
    return None

def button_group_end(Context ctx):
    """Wrap ``cui_button_group_end``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_button_group_end(pycui_ctx)
    return None

def copy_button(Context ctx, id, text):
    """Icon button that copies text to the clipboard and confirms with a check. Keyboard focus stays on the button when the check appears or disappears."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef bint pycui_result = cui_copy_button(pycui_ctx, ctx._s(id), ctx._s(text))
    return bool(pycui_result)

def hold_button(Context ctx, label, *, duration=None, icon=None, variant=None):
    """Wrap ``cui_hold_button_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_hold_opts opts
    memset(&opts, 0, sizeof(opts))
    if duration is not None:
        opts.duration = <float>(duration)
    if icon is not None:
        opts.icon = ctx._s(icon)
    if variant is not None:
        opts.variant = <int>(variant)
    cdef bint pycui_result = cui_hold_button_ex(pycui_ctx, ctx._s(label), &opts)
    return bool(pycui_result)

def password_strength(Context ctx, password):
    """Password strength meter (0 weak .. 4 strong). Returns the score."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef long long pycui_result = cui_password_strength(pycui_ctx, ctx._s(password))
    return int(pycui_result)

def timeline_item(Context ctx, title, *, time=None, description=None, icon=None, tone=None, last=False):
    """Wrap ``cui_timeline_item_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_timeline_opts opts
    memset(&opts, 0, sizeof(opts))
    if time is not None:
        opts.time = ctx._s(time)
    if description is not None:
        opts.description = ctx._s(description)
    if icon is not None:
        opts.icon = ctx._s(icon)
    if tone is not None:
        opts.tone = <int>(tone)
    opts.last = <uint8_t>bool(last)
    cui_timeline_item_ex(pycui_ctx, ctx._s(title), &opts)
    return None

def reorder_begin(Context ctx, id, order, count):
    """Reorderable list: drag rows to reorder. `order` holds your item indices in display order and is rewritten when a row is dropped. Build the rows in display order: for (i...) cui_reorder_item(ui, i) { draw item order[i] }. Returns true on the frame the order changes."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef int *pycui_arr_order
    cdef int pycui_count_order = count
    pycui_arr_order = _int_array_io(ctx, order, pycui_count_order)
    cui_reorder_begin(pycui_ctx, ctx._s(id), pycui_arr_order, <int>count)
    return _int_array_out(pycui_arr_order, pycui_count_order)

def reorder_end(Context ctx):
    """Wrap ``cui_reorder_end``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef bint pycui_result = cui_reorder_end(pycui_ctx)
    return bool(pycui_result)

def reorder_item_begin(Context ctx, position):
    """Wrap ``cui_reorder_item_begin``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_reorder_item_begin(pycui_ctx, <int>position)
    return None

def reorder_item_end(Context ctx):
    """Wrap ``cui_reorder_item_end``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_reorder_item_end(pycui_ctx)
    return None

def progress_ring(Context ctx, label, value, size):
    """Circular progress with the value in the middle."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_progress_ring(pycui_ctx, ctx._s(label), <float>value, <float>size)
    return None

def split_button(Context ctx, label, items, *, variant=None, size=None, icon=None, item_icons=None, disabled=False):
    """Wrap ``cui_split_button_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef const char *const *pycui_ptr_items
    cdef int pycui_n_items
    cdef cui_split_button_opts opts
    pycui_ptr_items = _s_array_any(ctx, items, &pycui_n_items)
    memset(&opts, 0, sizeof(opts))
    if variant is not None:
        opts.variant = <int>(variant)
    if size is not None:
        opts.size = <int>(size)
    if icon is not None:
        opts.icon = ctx._s(icon)
    if item_icons is not None:
        opts.item_icons = ctx._s_array_z(item_icons)
    opts.disabled = <uint8_t>bool(disabled)
    cdef long long pycui_result = cui_split_button_ex(pycui_ctx, ctx._s(label), pycui_ptr_items, pycui_n_items, &opts)
    return int(pycui_result)

def toggle_group(Context ctx, id, labels, values=False, *, icons=None, exclusive=False, icon_only=False, size=None):
    """Wrap ``cui_toggle_group_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef const char *const *pycui_ptr_labels
    cdef int pycui_n_labels
    cdef c_bool pycui_out_values = <c_bool>bool(values)
    cdef cui_toggle_group_opts opts
    pycui_ptr_labels = _s_array_any(ctx, labels, &pycui_n_labels)
    memset(&opts, 0, sizeof(opts))
    if icons is not None:
        opts.icons = ctx._s_array_z(icons)
    opts.exclusive = <uint8_t>bool(exclusive)
    opts.icon_only = <uint8_t>bool(icon_only)
    if size is not None:
        opts.size = <int>(size)
    cdef bint pycui_result = cui_toggle_group_ex(pycui_ctx, ctx._s(id), pycui_ptr_labels, pycui_n_labels, &pycui_out_values, &opts)
    return (bool(pycui_result), bool(pycui_out_values))

def confirm_button(Context ctx, label, *, confirm_label=None, icon=None, variant=None, size=None, timeout=None):
    """Wrap ``cui_confirm_button_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_confirm_opts opts
    memset(&opts, 0, sizeof(opts))
    if confirm_label is not None:
        opts.confirm_label = ctx._s(confirm_label)
    if icon is not None:
        opts.icon = ctx._s(icon)
    if variant is not None:
        opts.variant = <int>(variant)
    if size is not None:
        opts.size = <int>(size)
    if timeout is not None:
        opts.timeout = <float>(timeout)
    cdef bint pycui_result = cui_confirm_button_ex(pycui_ctx, ctx._s(label), &opts)
    return bool(pycui_result)

def status_button(Context ctx, label, status, *, busy_label=None, success_label=None, error_label=None, icon=None, variant=None, size=None):
    """Wrap ``cui_status_button_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_status_button_opts opts
    memset(&opts, 0, sizeof(opts))
    if busy_label is not None:
        opts.busy_label = ctx._s(busy_label)
    if success_label is not None:
        opts.success_label = ctx._s(success_label)
    if error_label is not None:
        opts.error_label = ctx._s(error_label)
    if icon is not None:
        opts.icon = ctx._s(icon)
    if variant is not None:
        opts.variant = <int>(variant)
    if size is not None:
        opts.size = <int>(size)
    cdef bint pycui_result = cui_status_button_ex(pycui_ctx, ctx._s(label), <int>status, &opts)
    return bool(pycui_result)

def status_spinner(Context ctx, id, status, *, size=None, color=None, keep=False):
    """Wrap ``cui_status_spinner_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_status_spinner_opts opts
    memset(&opts, 0, sizeof(opts))
    if size is not None:
        opts.size = <float>(size)
    if color is not None:
        to_color(color, &opts.color)
    opts.keep = <uint8_t>bool(keep)
    cdef bint pycui_result = cui_status_spinner_ex(pycui_ctx, ctx._s(id), <int>status, &opts)
    return bool(pycui_result)

def speed_dial(Context ctx, id, actions, *, icon=None, placement=None, tooltip=None):
    """Wrap ``cui_speed_dial_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef void *pycui_ptr_actions
    cdef int pycui_n_actions
    cdef cui_speed_dial_opts opts
    pycui_ptr_actions = _pack_cui_speed_action(ctx, actions, &pycui_n_actions)
    memset(&opts, 0, sizeof(opts))
    if icon is not None:
        opts.icon = ctx._s(icon)
    if placement is not None:
        opts.placement = <int>(placement)
    if tooltip is not None:
        opts.tooltip = ctx._s(tooltip)
    cdef long long pycui_result = cui_speed_dial_ex(pycui_ctx, ctx._s(id), <const cui_speed_action *>pycui_ptr_actions, pycui_n_actions, &opts)
    return int(pycui_result)

def theme_switcher(Context ctx, with_system, mode=0):
    """Theme switcher: light, dark and (optionally) system, as a compact icon segmented control. mode is 0 light, 1 dark, 2 system. Light and dark are applied for you; for system call cui_set_theme with the OS setting. Returns true when mode changed."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef int pycui_out_mode = <int>mode
    cdef bint pycui_result = cui_theme_switcher(pycui_ctx, &pycui_out_mode, <uint8_t>bool(with_system))
    return (bool(pycui_result), int(pycui_out_mode))

def theme_toggle(Context ctx):
    """Sun and moon icon button that toggles the theme with a morph."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef bint pycui_result = cui_theme_toggle(pycui_ctx)
    return bool(pycui_result)

def user_menu_begin(Context ctx, name, *, detail=None, status=None, avatar=None, compact=False, placement=None, width=None):
    """Wrap ``cui_user_menu_begin``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_user_menu_opts opts
    memset(&opts, 0, sizeof(opts))
    if detail is not None:
        opts.detail = ctx._s(detail)
    if status is not None:
        opts.status = ctx._s(status)
    if avatar is not None:
        opts.avatar = <uintptr_t>(avatar)
    opts.compact = <uint8_t>bool(compact)
    if placement is not None:
        opts.placement = <int>(placement)
    if width is not None:
        opts.width = <float>(width)
    cdef bint pycui_result = cui_user_menu_begin(pycui_ctx, ctx._s(name), &opts)
    return bool(pycui_result)

def user_menu_end(Context ctx):
    """Wrap ``cui_user_menu_end``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_user_menu_end(pycui_ctx)
    return None

def swipe_item_begin(Context ctx, id, left, right):
    """Wrap ``cui_swipe_item_begin``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef void *pycui_ptr_left
    cdef int pycui_n_left
    cdef void *pycui_ptr_right
    cdef int pycui_n_right
    pycui_ptr_left = _pack_cui_swipe_action(ctx, left, &pycui_n_left)
    pycui_ptr_right = _pack_cui_swipe_action(ctx, right, &pycui_n_right)
    cui_swipe_item_begin(pycui_ctx, ctx._s(id), <const cui_swipe_action *>pycui_ptr_left, pycui_n_left, <const cui_swipe_action *>pycui_ptr_right, pycui_n_right)
    return None

def swipe_item_end(Context ctx):
    """Wrap ``cui_swipe_item_end``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef long long pycui_result = cui_swipe_item_end(pycui_ctx)
    return int(pycui_result)

def data_grid_begin(Context ctx, id, columns, row_count, first=0, last=0, *, width=None, height=None, row_height=None, striped=False, hide_checkboxes=False):
    """Returns a visible range for the current row count, even after the grid shrinks."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef void *pycui_ptr_columns
    cdef int pycui_n_columns
    cdef int pycui_out_first = <int>first
    cdef int pycui_out_last = <int>last
    cdef cui_grid_opts opts
    pycui_ptr_columns = _pack_cui_grid_column(ctx, columns, &pycui_n_columns)
    memset(&opts, 0, sizeof(opts))
    if width is not None:
        to_size(width, &opts.width)
    if height is not None:
        to_size(height, &opts.height)
    if row_height is not None:
        opts.row_height = <float>(row_height)
    opts.striped = <uint8_t>bool(striped)
    opts.hide_checkboxes = <uint8_t>bool(hide_checkboxes)
    cdef bint pycui_result = cui_data_grid_begin_ex(pycui_ctx, ctx._s(id), <const cui_grid_column *>pycui_ptr_columns, pycui_n_columns, <int>row_count, &pycui_out_first, &pycui_out_last, &opts)
    return (bool(pycui_result), int(pycui_out_first), int(pycui_out_last))

def data_grid_row(Context ctx, row):
    """Wrap ``cui_data_grid_row``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef bint pycui_result = cui_data_grid_row(pycui_ctx, <int>row)
    return bool(pycui_result)

def data_grid_cell(Context ctx):
    """Wrap ``cui_data_grid_cell``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_data_grid_cell(pycui_ctx)
    return None

def data_grid_cell_text(Context ctx, text):
    """Wrap ``cui_data_grid_cell_text``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_data_grid_cell_text(pycui_ctx, ctx._s(text))
    return None

def data_grid_cell_edit(Context ctx, text=''):
    """Editable text cell: double click (or Enter on the cursor row) to edit, Enter or clicking away commits, Esc reverts. True when committed."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef char *pycui_buf_buf
    cdef size_t pycui_cap_buf
    pycui_buf_buf = ctx._text_buffer(('cui_data_grid_cell_edit', 'text'), text, &pycui_cap_buf)
    cdef int pycui_flags
    pycui_flags = cui_data_grid_cell_edit(pycui_ctx, pycui_buf_buf, pycui_cap_buf)
    return ctx._text_result(('cui_data_grid_cell_edit', 'text'), pycui_flags)

def data_grid_edit(Context ctx, text=''):
    """The same editable text, inside the current cell (after an avatar, say)."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef char *pycui_buf_buf
    cdef size_t pycui_cap_buf
    pycui_buf_buf = ctx._text_buffer(('cui_data_grid_edit', 'text'), text, &pycui_cap_buf)
    cdef int pycui_flags
    pycui_flags = cui_data_grid_edit(pycui_ctx, pycui_buf_buf, pycui_cap_buf)
    return ctx._text_result(('cui_data_grid_edit', 'text'), pycui_flags)

def data_grid_end(Context ctx):
    """Wrap ``cui_data_grid_end``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_data_grid_end(pycui_ctx)
    return None

def tree_cell(Context ctx, label, depth, has_children, icon, open=False):
    """Tree cell: indentation, a disclosure chevron and a label, for tree tables (use it in a table or grid cell). Returns true when *open toggled."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef c_bool pycui_out_open = <c_bool>bool(open)
    cdef bint pycui_result = cui_tree_cell(pycui_ctx, ctx._s(label), <int>depth, <uint8_t>bool(has_children), &pycui_out_open, ctx._s(icon))
    return (bool(pycui_result), bool(pycui_out_open))

def tree_table_row(Context ctx):
    """The next row in view: returns its node, or -1 when done. Then build its cells: cui_tree_table_name first, then cui_data_grid_cell(_text)."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef long long pycui_result = cui_tree_table_row(pycui_ctx)
    return int(pycui_result)

def tree_table_name(Context ctx, label, icon):
    """The first cell: indentation, guides, the chevron, an icon and the name (cut short with a tooltip of the whole name when it does not fit)."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_tree_table_name(pycui_ctx, ctx._s(label), ctx._s(icon))
    return None

def tree_table_depth(Context ctx):
    """Wrap ``cui_tree_table_depth``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef long long pycui_result = cui_tree_table_depth(pycui_ctx)
    return int(pycui_result)

def tree_table_menu_begin(Context ctx, id, node=0):
    """The context menu of table `id` (after cui_tree_table_end): true while it is open, with the node it was opened for in *node; fill it with cui_menu_item and friends, then call cui_tree_table_menu_end."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef int pycui_out_node = <int>node
    cdef bint pycui_result = cui_tree_table_menu_begin(pycui_ctx, ctx._s(id), &pycui_out_node)
    return (bool(pycui_result), int(pycui_out_node))

def tree_table_menu_end(Context ctx):
    """Wrap ``cui_tree_table_menu_end``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_tree_table_menu_end(pycui_ctx)
    return None

def path_bar_menu_begin(Context ctx, id, segment=0):
    """True while the menu of separator *segment is showing: build menu items for the children of that segment, then call cui_path_bar_menu_end."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef int pycui_out_segment = <int>segment
    cdef bint pycui_result = cui_path_bar_menu_begin(pycui_ctx, ctx._s(id), &pycui_out_segment)
    return (bool(pycui_result), int(pycui_out_segment))

def path_bar_menu_end(Context ctx):
    """Wrap ``cui_path_bar_menu_end``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_path_bar_menu_end(pycui_ctx)
    return None

def file_picker(Context ctx, id, open=False, out='', *, title=None, save=False, folders=False, start=None, name=None, filter=None, filter_label=None):
    """True once, with the chosen path in out, when the dialog is confirmed; *open turns false then, or on Cancel and Esc."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef c_bool pycui_out_open = <c_bool>bool(open)
    cdef char *pycui_buf_out
    cdef size_t pycui_cap_out
    cdef cui_file_picker_opts opts
    pycui_buf_out = ctx._text_buffer(('cui_file_picker_ex', id, 'out'), out, &pycui_cap_out)
    memset(&opts, 0, sizeof(opts))
    if title is not None:
        opts.title = ctx._s(title)
    opts.save = <uint8_t>bool(save)
    opts.folders = <uint8_t>bool(folders)
    if start is not None:
        opts.start = ctx._s(start)
    if name is not None:
        opts.name = ctx._s(name)
    if filter is not None:
        opts.filter = ctx._s(filter)
    if filter_label is not None:
        opts.filter_label = ctx._s(filter_label)
    cdef int pycui_flags
    pycui_flags = cui_file_picker_ex(pycui_ctx, ctx._s(id), &pycui_out_open, pycui_buf_out, pycui_cap_out, &opts)
    return ctx._text_result(('cui_file_picker_ex', id, 'out'), pycui_flags)

def code_block(Context ctx, id, code, *, lang=None, title=None, line_numbers=False, highlight_from=None, highlight_to=None, max_height=None, size=None, no_header=False):
    """Wrap ``cui_code_block_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_code_opts opts
    memset(&opts, 0, sizeof(opts))
    if lang is not None:
        opts.lang = ctx._s(lang)
    if title is not None:
        opts.title = ctx._s(title)
    opts.line_numbers = <uint8_t>bool(line_numbers)
    if highlight_from is not None:
        opts.highlight_from = <int>(highlight_from)
    if highlight_to is not None:
        opts.highlight_to = <int>(highlight_to)
    if max_height is not None:
        opts.max_height = <float>(max_height)
    if size is not None:
        opts.size = <float>(size)
    opts.no_header = <uint8_t>bool(no_header)
    cui_code_block_ex(pycui_ctx, ctx._s(id), ctx._s(code), &opts)
    return None

def json_view(Context ctx, id, json, *, expand_depth=None, max_height=None, max_nodes=None, plain=False):
    """Wrap ``cui_json_view_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_json_opts opts
    memset(&opts, 0, sizeof(opts))
    if expand_depth is not None:
        opts.expand_depth = <int>(expand_depth)
    if max_height is not None:
        opts.max_height = <float>(max_height)
    if max_nodes is not None:
        opts.max_nodes = <int>(max_nodes)
    opts.plain = <uint8_t>bool(plain)
    cdef bint pycui_result = cui_json_view_ex(pycui_ctx, ctx._s(id), ctx._s(json), &opts)
    return bool(pycui_result)

def json_view_selected_path(Context ctx, id):
    """The node a click selected in the JSON viewer, NULL until one is. Its path is dotted keys with [i] for array items, ["..."] for a key that isn't a plain name, and "" for the root: "items[2].name". Its value is a string's text without the quotes and with its escapes decoded, a number, true, false or null as written, or the JSON text of an object or array. Call them in the same id scope as cui_json_view. Before that call in a frame they answer the selection as of the last frame. The strings are the viewer's own and change with its next call."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef const char *pycui_result = cui_json_view_selected_path(pycui_ctx, ctx._s(id))
    return _decode(pycui_result)

def json_view_selected_value(Context ctx, id):
    """Wrap ``cui_json_view_selected_value``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef const char *pycui_result = cui_json_view_selected_value(pycui_ctx, ctx._s(id))
    return _decode(pycui_result)

def code_editor_goto(Context ctx, id, line, column):
    """On the editor's next frame: put the caret at a line and column (1 based), focus the editor and scroll there. Call from the same id scope."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_code_editor_goto(pycui_ctx, ctx._s(id), <int>line, <int>column)
    return None

def code_editor_select(Context ctx, id, anchor, cursor):
    """On the next frame: select bytes anchor..cursor, focus and scroll there."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_code_editor_select(pycui_ctx, ctx._s(id), <int>anchor, <int>cursor)
    return None

def code_editor_find(Context ctx, id, query):
    """Opens the find bar with query and selects the next match (NULL closes)."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_code_editor_find(pycui_ctx, ctx._s(id), ctx._s(query))
    return None

def chat_message(Context ctx, text, *, mine=False, author=None, time=None, status=None, grouped=False, last_in_group=False, avatar=None, markdown=False):
    """Wrap ``cui_chat_message_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_chat_opts opts
    memset(&opts, 0, sizeof(opts))
    opts.mine = <uint8_t>bool(mine)
    if author is not None:
        opts.author = ctx._s(author)
    if time is not None:
        opts.time = ctx._s(time)
    if status is not None:
        opts.status = ctx._s(status)
    opts.grouped = <uint8_t>bool(grouped)
    opts.last_in_group = <uint8_t>bool(last_in_group)
    if avatar is not None:
        opts.avatar = <uintptr_t>(avatar)
    opts.markdown = <uint8_t>bool(markdown)
    cui_chat_message_ex(pycui_ctx, ctx._s(text), &opts)
    return None

def chat_divider(Context ctx, label):
    """Wrap ``cui_chat_divider``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_chat_divider(pycui_ctx, ctx._s(label))
    return None

def typing_indicator(Context ctx, name):
    """Wrap ``cui_typing_indicator``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_typing_indicator(pycui_ctx, ctx._s(name))
    return None

def comment(Context ctx, id, author, text, *, time=None, depth=None, edited=False, badge=None):
    """Wrap ``cui_comment_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_comment_opts opts
    memset(&opts, 0, sizeof(opts))
    if time is not None:
        opts.time = ctx._s(time)
    if depth is not None:
        opts.depth = <int>(depth)
    opts.edited = <uint8_t>bool(edited)
    if badge is not None:
        opts.badge = ctx._s(badge)
    cdef long long pycui_result = cui_comment_ex(pycui_ctx, ctx._s(id), ctx._s(author), ctx._s(text), &opts)
    return int(pycui_result)

def presence(Context ctx, id, users, max_visible, size):
    """Wrap ``cui_presence``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef void *pycui_ptr_users
    cdef int pycui_n_users
    pycui_ptr_users = _pack_cui_presence_user(ctx, users, &pycui_n_users)
    cui_presence(pycui_ctx, ctx._s(id), <const cui_presence_user *>pycui_ptr_users, pycui_n_users, <int>max_visible, <float>size)
    return None

def carousel_begin(Context ctx, id, count, index=0, *, height=None, auto_advance=None, gap=None, no_arrows=False, no_dots=False, loop=False):
    """Wrap ``cui_carousel_begin``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef int pycui_out_index = <int>index
    cdef cui_carousel_opts opts
    memset(&opts, 0, sizeof(opts))
    if height is not None:
        opts.height = <float>(height)
    if auto_advance is not None:
        opts.auto_advance = <float>(auto_advance)
    if gap is not None:
        opts.gap = <float>(gap)
    opts.no_arrows = <uint8_t>bool(no_arrows)
    opts.no_dots = <uint8_t>bool(no_dots)
    opts.loop = <uint8_t>bool(loop)
    cdef bint pycui_result = cui_carousel_begin(pycui_ctx, ctx._s(id), <int>count, &pycui_out_index, &opts)
    return (bool(pycui_result), int(pycui_out_index))

def carousel_slide_begin(Context ctx):
    """Wrap ``cui_carousel_slide_begin``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_carousel_slide_begin(pycui_ctx)
    return None

def carousel_slide_end(Context ctx):
    """Wrap ``cui_carousel_slide_end``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_carousel_slide_end(pycui_ctx)
    return None

def carousel_end(Context ctx):
    """Wrap ``cui_carousel_end``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_carousel_end(pycui_ctx)
    return None

def image_compare(Context ctx, id, before, after, pos=0.0, *, width=None, height=None, before_label=None, after_label=None, aspect=None):
    """Wrap ``cui_image_compare_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef float pycui_out_pos = <float>pos
    cdef cui_compare_opts opts
    memset(&opts, 0, sizeof(opts))
    if width is not None:
        to_size(width, &opts.width)
    if height is not None:
        opts.height = <float>(height)
    if before_label is not None:
        opts.before_label = ctx._s(before_label)
    if after_label is not None:
        opts.after_label = ctx._s(after_label)
    if aspect is not None:
        opts.aspect = <float>(aspect)
    cdef bint pycui_result = cui_image_compare_ex(pycui_ctx, ctx._s(id), <uintptr_t>before, <uintptr_t>after, &pycui_out_pos, &opts)
    return (bool(pycui_result), float(pycui_out_pos))

def card_stack_begin(Context ctx, id, count, *, width=None, height=None, visible=None):
    """Wrap ``cui_card_stack_begin``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_card_stack_opts opts
    memset(&opts, 0, sizeof(opts))
    if width is not None:
        to_size(width, &opts.width)
    if height is not None:
        opts.height = <float>(height)
    if visible is not None:
        opts.visible = <int>(visible)
    cui_card_stack_begin(pycui_ctx, ctx._s(id), <int>count, &opts)
    return None

def card_stack_item_begin(Context ctx, depth):
    """Wrap ``cui_card_stack_item_begin``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_card_stack_item_begin(pycui_ctx, <int>depth)
    return None

def card_stack_item_end(Context ctx):
    """Wrap ``cui_card_stack_item_end``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_card_stack_item_end(pycui_ctx)
    return None

def card_stack_end(Context ctx):
    """Wrap ``cui_card_stack_end``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef long long pycui_result = cui_card_stack_end(pycui_ctx)
    return int(pycui_result)

def counter(Context ctx, id, value, *, format=None, size=None, font=None, color=None, group_thousands=False):
    """Wrap ``cui_counter_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_counter_opts opts
    memset(&opts, 0, sizeof(opts))
    if format is not None:
        opts.format = ctx._s(format)
    if size is not None:
        opts.size = <float>(size)
    if font is not None:
        opts.font = <int>(font)
    if color is not None:
        to_color(color, &opts.color)
    opts.group_thousands = <uint8_t>bool(group_thousands)
    cui_counter_ex(pycui_ctx, ctx._s(id), <double>value, &opts)
    return None

def ticker(Context ctx, id, items, *, speed=None, height=None):
    """Wrap ``cui_ticker_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef void *pycui_ptr_items
    cdef int pycui_n_items
    cdef cui_ticker_opts opts
    pycui_ptr_items = _pack_cui_ticker_item(ctx, items, &pycui_n_items)
    memset(&opts, 0, sizeof(opts))
    if speed is not None:
        opts.speed = <float>(speed)
    if height is not None:
        opts.height = <float>(height)
    cui_ticker_ex(pycui_ctx, ctx._s(id), <const cui_ticker_item *>pycui_ptr_items, pycui_n_items, &opts)
    return None

def heatmap(Context ctx, id, values, rows, cols, *, row_labels=None, col_labels=None, cell=None, min=None, max=None, color=None, format=None, width=None):
    """Wrap ``cui_heatmap_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef const float *pycui_ptr_values
    cdef int pycui_n_values
    cdef cui_heatmap_opts opts
    pycui_ptr_values = _f_array_any(ctx, values, &pycui_n_values)
    if pycui_n_values != rows * cols:
        raise ValueError("values needs rows * cols items, got %d" % pycui_n_values)
    memset(&opts, 0, sizeof(opts))
    if row_labels is not None:
        opts.row_labels = ctx._s_array_z(row_labels)
    if col_labels is not None:
        opts.col_labels = ctx._s_array_z(col_labels)
    if cell is not None:
        opts.cell = <float>(cell)
    if min is not None:
        opts.min = <float>(min)
    if max is not None:
        opts.max = <float>(max)
    if color is not None:
        to_color(color, &opts.color)
    if format is not None:
        opts.format = ctx._s(format)
    if width is not None:
        to_size(width, &opts.width)
    cdef long long pycui_result = cui_heatmap_ex(pycui_ctx, ctx._s(id), pycui_ptr_values, <int>rows, <int>cols, &opts)
    return int(pycui_result)

def calendar_heatmap(Context ctx, id, start, values, *, cell=None, color=None, format=None, unit=None):
    """Wrap ``cui_calendar_heatmap_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_date pycui_value_start
    cdef const float *pycui_ptr_values
    cdef int pycui_n_values
    cdef cui_calendar_heatmap_opts opts
    to_date(start, &pycui_value_start)
    pycui_ptr_values = _f_array_any(ctx, values, &pycui_n_values)
    memset(&opts, 0, sizeof(opts))
    if cell is not None:
        opts.cell = <float>(cell)
    if color is not None:
        to_color(color, &opts.color)
    if format is not None:
        opts.format = ctx._s(format)
    if unit is not None:
        opts.unit = ctx._s(unit)
    cdef bint pycui_result = cui_calendar_heatmap_ex(pycui_ctx, ctx._s(id), pycui_value_start, pycui_ptr_values, pycui_n_values, &opts)
    return bool(pycui_result)

def treemap(Context ctx, id, items, *, width=None, height=None, format=None):
    """Wrap ``cui_treemap_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef void *pycui_ptr_items
    cdef int pycui_n_items
    cdef cui_treemap_opts opts
    pycui_ptr_items = _pack_cui_viz_item(ctx, items, &pycui_n_items)
    memset(&opts, 0, sizeof(opts))
    if width is not None:
        to_size(width, &opts.width)
    if height is not None:
        opts.height = <float>(height)
    if format is not None:
        opts.format = ctx._s(format)
    cdef long long pycui_result = cui_treemap_ex(pycui_ctx, ctx._s(id), <const cui_viz_item *>pycui_ptr_items, pycui_n_items, &opts)
    return int(pycui_result)

def funnel(Context ctx, id, stages, *, width=None, height=None, format=None, color=None):
    """Wrap ``cui_funnel_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef void *pycui_ptr_stages
    cdef int pycui_n_stages
    cdef cui_funnel_opts opts
    pycui_ptr_stages = _pack_cui_viz_item(ctx, stages, &pycui_n_stages)
    memset(&opts, 0, sizeof(opts))
    if width is not None:
        to_size(width, &opts.width)
    if height is not None:
        opts.height = <float>(height)
    if format is not None:
        opts.format = ctx._s(format)
    if color is not None:
        to_color(color, &opts.color)
    cdef long long pycui_result = cui_funnel_ex(pycui_ctx, ctx._s(id), <const cui_viz_item *>pycui_ptr_stages, pycui_n_stages, &opts)
    return int(pycui_result)

def sankey(Context ctx, id, nodes, links, *, width=None, height=None, format=None, node_width=None):
    """Returns the clicked node index, node_count + the clicked input link index, or -1."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef const char *const *pycui_ptr_nodes
    cdef int pycui_n_nodes
    cdef void *pycui_ptr_links
    cdef int pycui_n_links
    cdef cui_sankey_opts opts
    pycui_ptr_nodes = _s_array_any(ctx, nodes, &pycui_n_nodes)
    pycui_ptr_links = _pack_cui_sankey_link(ctx, links, &pycui_n_links)
    memset(&opts, 0, sizeof(opts))
    if width is not None:
        to_size(width, &opts.width)
    if height is not None:
        opts.height = <float>(height)
    if format is not None:
        opts.format = ctx._s(format)
    if node_width is not None:
        opts.node_width = <float>(node_width)
    cdef long long pycui_result = cui_sankey_ex(pycui_ctx, ctx._s(id), pycui_ptr_nodes, pycui_n_nodes, <const cui_sankey_link *>pycui_ptr_links, pycui_n_links, &opts)
    return int(pycui_result)

def waffle(Context ctx, id, items, *, cell=None, columns=None, rows=None, format=None):
    """Wrap ``cui_waffle_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef void *pycui_ptr_items
    cdef int pycui_n_items
    cdef cui_waffle_opts opts
    pycui_ptr_items = _pack_cui_viz_item(ctx, items, &pycui_n_items)
    memset(&opts, 0, sizeof(opts))
    if cell is not None:
        opts.cell = <float>(cell)
    if columns is not None:
        opts.columns = <int>(columns)
    if rows is not None:
        opts.rows = <int>(rows)
    if format is not None:
        opts.format = ctx._s(format)
    cdef long long pycui_result = cui_waffle_ex(pycui_ctx, ctx._s(id), <const cui_viz_item *>pycui_ptr_items, pycui_n_items, &opts)
    return int(pycui_result)

def split_bar(Context ctx, id, items, *, width=None, height=None, format=None, no_legend=False):
    """Wrap ``cui_split_bar_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef void *pycui_ptr_items
    cdef int pycui_n_items
    cdef cui_split_bar_opts opts
    pycui_ptr_items = _pack_cui_viz_item(ctx, items, &pycui_n_items)
    memset(&opts, 0, sizeof(opts))
    if width is not None:
        to_size(width, &opts.width)
    if height is not None:
        opts.height = <float>(height)
    if format is not None:
        opts.format = ctx._s(format)
    opts.no_legend = <uint8_t>bool(no_legend)
    cdef long long pycui_result = cui_split_bar_ex(pycui_ctx, ctx._s(id), <const cui_viz_item *>pycui_ptr_items, pycui_n_items, &opts)
    return int(pycui_result)

def bar_list(Context ctx, id, items, *, width=None, format=None, max_rows=None, keep_order=False, color=None):
    """Wrap ``cui_bar_list_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef void *pycui_ptr_items
    cdef int pycui_n_items
    cdef cui_bar_list_opts opts
    pycui_ptr_items = _pack_cui_viz_item(ctx, items, &pycui_n_items)
    memset(&opts, 0, sizeof(opts))
    if width is not None:
        to_size(width, &opts.width)
    if format is not None:
        opts.format = ctx._s(format)
    if max_rows is not None:
        opts.max_rows = <int>(max_rows)
    opts.keep_order = <uint8_t>bool(keep_order)
    if color is not None:
        to_color(color, &opts.color)
    cdef long long pycui_result = cui_bar_list_ex(pycui_ctx, ctx._s(id), <const cui_viz_item *>pycui_ptr_items, pycui_n_items, &opts)
    return int(pycui_result)

def activity_rings(Context ctx, id, rings, *, size=None, thickness=None, center=None, caption=None, legend=False):
    """Wrap ``cui_activity_rings_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef void *pycui_ptr_rings
    cdef int pycui_n_rings
    cdef cui_rings_opts opts
    pycui_ptr_rings = _pack_cui_viz_item(ctx, rings, &pycui_n_rings)
    memset(&opts, 0, sizeof(opts))
    if size is not None:
        opts.size = <float>(size)
    if thickness is not None:
        opts.thickness = <float>(thickness)
    if center is not None:
        opts.center = ctx._s(center)
    if caption is not None:
        opts.caption = ctx._s(caption)
    opts.legend = <uint8_t>bool(legend)
    cdef long long pycui_result = cui_activity_rings_ex(pycui_ctx, ctx._s(id), <const cui_viz_item *>pycui_ptr_rings, pycui_n_rings, &opts)
    return int(pycui_result)

def radial_gauge(Context ctx, id, value, min, max, *, label=None, format=None, unit=None, size=None, sweep=None, band_count=None, ticks=None, target=None, show_target=False, no_needle=False, style=None, detail=None, color=None):
    """Wrap ``cui_radial_gauge_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_radial_gauge_opts opts
    memset(&opts, 0, sizeof(opts))
    if label is not None:
        opts.label = ctx._s(label)
    if format is not None:
        opts.format = ctx._s(format)
    if unit is not None:
        opts.unit = ctx._s(unit)
    if size is not None:
        opts.size = <float>(size)
    if sweep is not None:
        opts.sweep = <float>(sweep)
    if band_count is not None:
        opts.band_count = <int>(band_count)
    if ticks is not None:
        opts.ticks = <int>(ticks)
    if target is not None:
        opts.target = <float>(target)
    opts.show_target = <uint8_t>bool(show_target)
    opts.no_needle = <uint8_t>bool(no_needle)
    if style is not None:
        opts.style = <int>(style)
    if detail is not None:
        opts.detail = ctx._s(detail)
    if color is not None:
        to_color(color, &opts.color)
    cui_radial_gauge_ex(pycui_ctx, ctx._s(id), <float>value, <float>min, <float>max, &opts)
    return None

def candlestick(Context ctx, id, candles, *, width=None, height=None, labels=None, format=None, overlay_count=None, no_volume=False, ohlc=False, up=None, down=None):
    """Returns the candle under the crosshair (pointer or keys), or -1."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef void *pycui_ptr_candles
    cdef int pycui_n_candles
    cdef cui_candlestick_opts opts
    pycui_ptr_candles = _pack_cui_candle(ctx, candles, &pycui_n_candles)
    memset(&opts, 0, sizeof(opts))
    if width is not None:
        to_size(width, &opts.width)
    if height is not None:
        opts.height = <float>(height)
    if labels is not None:
        opts.labels = ctx._s_array_z(labels)
    if format is not None:
        opts.format = ctx._s(format)
    if overlay_count is not None:
        opts.overlay_count = <int>(overlay_count)
    opts.no_volume = <uint8_t>bool(no_volume)
    opts.ohlc = <uint8_t>bool(ohlc)
    if up is not None:
        to_color(up, &opts.up)
    if down is not None:
        to_color(down, &opts.down)
    cdef long long pycui_result = cui_candlestick_ex(pycui_ctx, ctx._s(id), <const cui_candle *>pycui_ptr_candles, pycui_n_candles, &opts)
    return int(pycui_result)

def shimmer_text(Context ctx, text, *, font=None, size=None, color=None, width=None, nowrap=False, speed=None, delay=None, caret=False):
    """Text with a highlight sweeping across it, for "Thinking..." states."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_text_fx_opts opts
    memset(&opts, 0, sizeof(opts))
    if font is not None:
        opts.font = <int>(font)
    if size is not None:
        opts.size = <float>(size)
    if color is not None:
        to_color(color, &opts.color)
    if width is not None:
        to_size(width, &opts.width)
    opts.nowrap = <uint8_t>bool(nowrap)
    if speed is not None:
        opts.speed = <float>(speed)
    if delay is not None:
        opts.delay = <float>(delay)
    opts.caret = <uint8_t>bool(caret)
    cui_shimmer_text_ex(pycui_ctx, ctx._s(text), &opts)
    return None

def typewriter(Context ctx, id, text, *, font=None, size=None, color=None, width=None, nowrap=False, speed=None, delay=None, caret=False):
    """Types the text out. When the text grows (streamed tokens) it carries on from where it was; other changes start over. Returns true once complete."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_text_fx_opts opts
    memset(&opts, 0, sizeof(opts))
    if font is not None:
        opts.font = <int>(font)
    if size is not None:
        opts.size = <float>(size)
    if color is not None:
        to_color(color, &opts.color)
    if width is not None:
        to_size(width, &opts.width)
    opts.nowrap = <uint8_t>bool(nowrap)
    if speed is not None:
        opts.speed = <float>(speed)
    if delay is not None:
        opts.delay = <float>(delay)
    opts.caret = <uint8_t>bool(caret)
    cdef bint pycui_result = cui_typewriter_ex(pycui_ctx, ctx._s(id), ctx._s(text), &opts)
    return bool(pycui_result)

def text_reveal(Context ctx, id, text, *, font=None, size=None, color=None, width=None, nowrap=False, speed=None, delay=None, caret=False):
    """Words fade and rise into place one after another, when first shown and again whenever the text changes."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_text_fx_opts opts
    memset(&opts, 0, sizeof(opts))
    if font is not None:
        opts.font = <int>(font)
    if size is not None:
        opts.size = <float>(size)
    if color is not None:
        to_color(color, &opts.color)
    if width is not None:
        to_size(width, &opts.width)
    opts.nowrap = <uint8_t>bool(nowrap)
    if speed is not None:
        opts.speed = <float>(speed)
    if delay is not None:
        opts.delay = <float>(delay)
    opts.caret = <uint8_t>bool(caret)
    cui_text_reveal_ex(pycui_ctx, ctx._s(id), ctx._s(text), &opts)
    return None

def word_rotate(Context ctx, id, words, interval, *, font=None, size=None, color=None, width=None, nowrap=False, speed=None, delay=None, caret=False):
    """One word at a time; the next one rolls up into place and the width follows."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef const char *const *pycui_ptr_words
    cdef int pycui_n_words
    cdef cui_text_fx_opts opts
    pycui_ptr_words = _s_array_any(ctx, words, &pycui_n_words)
    memset(&opts, 0, sizeof(opts))
    if font is not None:
        opts.font = <int>(font)
    if size is not None:
        opts.size = <float>(size)
    if color is not None:
        to_color(color, &opts.color)
    if width is not None:
        to_size(width, &opts.width)
    opts.nowrap = <uint8_t>bool(nowrap)
    if speed is not None:
        opts.speed = <float>(speed)
    if delay is not None:
        opts.delay = <float>(delay)
    opts.caret = <uint8_t>bool(caret)
    cui_word_rotate_ex(pycui_ctx, ctx._s(id), pycui_ptr_words, pycui_n_words, <float>interval, &opts)
    return None

def number_roll(Context ctx, id, text, *, font=None, size=None, color=None, width=None, nowrap=False, speed=None, delay=None, caret=False):
    """A figure whose changed digits roll into place: up when the value rises, down when it falls, a beat apart from the left; unchanged characters stay still. Pass the formatted text ("$64,210", "1.2k"); digits are tabular."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_text_fx_opts opts
    memset(&opts, 0, sizeof(opts))
    if font is not None:
        opts.font = <int>(font)
    if size is not None:
        opts.size = <float>(size)
    if color is not None:
        to_color(color, &opts.color)
    if width is not None:
        to_size(width, &opts.width)
    opts.nowrap = <uint8_t>bool(nowrap)
    if speed is not None:
        opts.speed = <float>(speed)
    if delay is not None:
        opts.delay = <float>(delay)
    opts.caret = <uint8_t>bool(caret)
    cui_number_roll_ex(pycui_ctx, ctx._s(id), ctx._s(text), &opts)
    return None

def gradient_text(Context ctx, text, *, font=None, size=None, from_=None, to=None, animate=False, width=None):
    """Wrap ``cui_gradient_text_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_gradient_text_opts opts
    cdef cui_color pycui_kw_from_
    memset(&opts, 0, sizeof(opts))
    if font is not None:
        opts.font = <int>(font)
    if size is not None:
        opts.size = <float>(size)
    if from_ is not None:
        to_color(from_, &pycui_kw_from_)
        pycui_set_cui_gradient_text_opts_from(&opts, pycui_kw_from_)
    if to is not None:
        to_color(to, &opts.to)
    opts.animate = <uint8_t>bool(animate)
    if width is not None:
        to_size(width, &opts.width)
    cui_gradient_text_ex(pycui_ctx, ctx._s(text), &opts)
    return None

def spotlight_begin(Context ctx, id, *, width=None, height=None, pad=None, gap=None, color=None, beam=False):
    """Wrap ``cui_spotlight_begin``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_spotlight_opts opts
    memset(&opts, 0, sizeof(opts))
    if width is not None:
        to_size(width, &opts.width)
    if height is not None:
        to_size(height, &opts.height)
    if pad is not None:
        opts.pad = <float>(pad)
    if gap is not None:
        opts.gap = <float>(gap)
    if color is not None:
        to_color(color, &opts.color)
    opts.beam = <uint8_t>bool(beam)
    cui_spotlight_begin(pycui_ctx, ctx._s(id), &opts)
    return None

def spotlight_end(Context ctx):
    """Wrap ``cui_spotlight_end``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_spotlight_end(pycui_ctx)
    return None

def loader(Context ctx, *, style=None, size=None, color=None):
    """Wrap ``cui_loader_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_loader_opts opts
    memset(&opts, 0, sizeof(opts))
    if style is not None:
        opts.style = <int>(style)
    if size is not None:
        opts.size = <float>(size)
    if color is not None:
        to_color(color, &opts.color)
    cui_loader_ex(pycui_ctx, &opts)
    return None

def dock_begin(Context ctx, id, *, size=None, magnify=None):
    """Wrap ``cui_dock_begin``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_dock_opts opts
    memset(&opts, 0, sizeof(opts))
    if size is not None:
        opts.size = <float>(size)
    if magnify is not None:
        opts.magnify = <float>(magnify)
    cui_dock_begin(pycui_ctx, ctx._s(id), &opts)
    return None

def dock_item(Context ctx, icon, label, *, color=None, running=False, badge=None):
    """Wrap ``cui_dock_item_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_dock_item_opts opts
    memset(&opts, 0, sizeof(opts))
    if color is not None:
        to_color(color, &opts.color)
    opts.running = <uint8_t>bool(running)
    if badge is not None:
        opts.badge = <int>(badge)
    cdef bint pycui_result = cui_dock_item_ex(pycui_ctx, ctx._s(icon), ctx._s(label), &opts)
    return bool(pycui_result)

def dock_separator(Context ctx):
    """Wrap ``cui_dock_separator``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_dock_separator(pycui_ctx)
    return None

def dock_end(Context ctx):
    """Wrap ``cui_dock_end``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_dock_end(pycui_ctx)
    return None

def tab_bar(Context ctx, id, items, selected=0, *, width=None, labels_on_selected_only=False):
    """Wrap ``cui_tab_bar_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef void *pycui_ptr_items
    cdef int pycui_n_items
    cdef int pycui_out_selected = <int>selected
    cdef cui_tab_bar_opts opts
    pycui_ptr_items = _pack_cui_tab_bar_item(ctx, items, &pycui_n_items)
    memset(&opts, 0, sizeof(opts))
    if width is not None:
        to_size(width, &opts.width)
    opts.labels_on_selected_only = <uint8_t>bool(labels_on_selected_only)
    cdef bint pycui_result = cui_tab_bar_ex(pycui_ctx, ctx._s(id), <const cui_tab_bar_item *>pycui_ptr_items, pycui_n_items, &pycui_out_selected, &opts)
    return (bool(pycui_result), int(pycui_out_selected))

def control_tile(Context ctx, label, on=False, *, icon=None, detail=None, color=None, width=None, wide=False):
    """Wrap ``cui_control_tile_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef c_bool pycui_out_on = <c_bool>bool(on)
    cdef cui_tile_opts opts
    memset(&opts, 0, sizeof(opts))
    if icon is not None:
        opts.icon = ctx._s(icon)
    if detail is not None:
        opts.detail = ctx._s(detail)
    if color is not None:
        to_color(color, &opts.color)
    if width is not None:
        to_size(width, &opts.width)
    opts.wide = <uint8_t>bool(wide)
    cdef bint pycui_result = cui_control_tile_ex(pycui_ctx, ctx._s(label), &pycui_out_on, &opts)
    return (bool(pycui_result), bool(pycui_out_on))

def waveform(Context ctx, id, peaks, progress=0.0, *, width=None, height=None, bar=None, gap=None, color=None):
    """Wrap ``cui_waveform_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef const float *pycui_ptr_peaks
    cdef int pycui_n_peaks
    cdef float pycui_out_progress = <float>progress
    cdef cui_waveform_opts opts
    pycui_ptr_peaks = _f_array_any(ctx, peaks, &pycui_n_peaks)
    memset(&opts, 0, sizeof(opts))
    if width is not None:
        to_size(width, &opts.width)
    if height is not None:
        opts.height = <float>(height)
    if bar is not None:
        opts.bar = <float>(bar)
    if gap is not None:
        opts.gap = <float>(gap)
    if color is not None:
        to_color(color, &opts.color)
    cdef bint pycui_result = cui_waveform_ex(pycui_ctx, ctx._s(id), pycui_ptr_peaks, pycui_n_peaks, &pycui_out_progress, &opts)
    return (bool(pycui_result), float(pycui_out_progress))

def now_playing(Context ctx, id, np, *, width=None, compact=False):
    """Wrap ``cui_now_playing_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_now_playing *pycui_ptr_np
    cdef cui_now_playing_opts opts
    if np is None:
        raise TypeError("this function needs a cui.NowPlaying handle")
    pycui_ptr_np = <cui_now_playing *>(<NowPlaying>np)._mem
    memset(&opts, 0, sizeof(opts))
    if width is not None:
        to_size(width, &opts.width)
    opts.compact = <uint8_t>bool(compact)
    cdef long long pycui_result = cui_now_playing_ex(pycui_ctx, ctx._s(id), pycui_ptr_np, &opts)
    return int(pycui_result)

def reasoning_begin(Context ctx, id, *, thinking=False, seconds=None, title=None):
    """Wrap ``cui_reasoning_begin``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_reasoning_opts opts
    memset(&opts, 0, sizeof(opts))
    opts.thinking = <uint8_t>bool(thinking)
    if seconds is not None:
        opts.seconds = <float>(seconds)
    if title is not None:
        opts.title = ctx._s(title)
    cdef bint pycui_result = cui_reasoning_begin(pycui_ctx, ctx._s(id), &opts)
    return bool(pycui_result)

def reasoning_end(Context ctx):
    """Wrap ``cui_reasoning_end``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_reasoning_end(pycui_ctx)
    return None

def tool_call(Context ctx, id, name, *, status=None, icon=None, detail=None, input=None, output=None, seconds=None):
    """Wrap ``cui_tool_call_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_tool_call_opts opts
    memset(&opts, 0, sizeof(opts))
    if status is not None:
        opts.status = <int>(status)
    if icon is not None:
        opts.icon = ctx._s(icon)
    if detail is not None:
        opts.detail = ctx._s(detail)
    if input is not None:
        opts.input = ctx._s(input)
    if output is not None:
        opts.output = ctx._s(output)
    if seconds is not None:
        opts.seconds = <float>(seconds)
    cui_tool_call_ex(pycui_ctx, ctx._s(id), ctx._s(name), &opts)
    return None

def agent_plan(Context ctx, id, steps, *, title=None):
    """Wrap ``cui_agent_plan_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef void *pycui_ptr_steps
    cdef int pycui_n_steps
    cdef cui_agent_plan_opts opts
    pycui_ptr_steps = _pack_cui_plan_step(ctx, steps, &pycui_n_steps)
    memset(&opts, 0, sizeof(opts))
    if title is not None:
        opts.title = ctx._s(title)
    cdef long long pycui_result = cui_agent_plan_ex(pycui_ctx, ctx._s(id), <const cui_plan_step *>pycui_ptr_steps, pycui_n_steps, &opts)
    return int(pycui_result)

def agent_status(Context ctx, text, *, status=None, seconds=None, icon=None):
    """Wrap ``cui_agent_status_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_agent_status_opts opts
    memset(&opts, 0, sizeof(opts))
    if status is not None:
        opts.status = <int>(status)
    if seconds is not None:
        opts.seconds = <float>(seconds)
    if icon is not None:
        opts.icon = ctx._s(icon)
    cui_agent_status_ex(pycui_ctx, ctx._s(text), &opts)
    return None

def source_list(Context ctx, id, sources):
    """Wrap ``cui_source_list``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef void *pycui_ptr_sources
    cdef int pycui_n_sources
    pycui_ptr_sources = _pack_cui_source(ctx, sources, &pycui_n_sources)
    cdef long long pycui_result = cui_source_list(pycui_ctx, ctx._s(id), <const cui_source *>pycui_ptr_sources, pycui_n_sources)
    return int(pycui_result)

def citation(Context ctx, number, source):
    """Wrap ``cui_citation``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef void *pycui_ptr_source
    cdef int pycui_n_source
    pycui_ptr_source = _pack_cui_source(ctx, source, &pycui_n_source)
    cdef bint pycui_result = cui_citation(pycui_ctx, <int>number, <const cui_source *>pycui_ptr_source)
    return bool(pycui_result)

def context_meter(Context ctx, id, used, limit, *, part_count=None, unit=None):
    """Wrap ``cui_context_meter_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_context_opts opts
    memset(&opts, 0, sizeof(opts))
    if part_count is not None:
        opts.part_count = <int>(part_count)
    if unit is not None:
        opts.unit = ctx._s(unit)
    cui_context_meter_ex(pycui_ctx, ctx._s(id), <float>used, <float>limit, &opts)
    return None

def response_actions(Context ctx, id, *, copy_text=None, no_regenerate=False, no_share=False):
    """Wrap ``cui_response_actions_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_response_actions_opts opts
    memset(&opts, 0, sizeof(opts))
    if copy_text is not None:
        opts.copy_text = ctx._s(copy_text)
    opts.no_regenerate = <uint8_t>bool(no_regenerate)
    opts.no_share = <uint8_t>bool(no_share)
    cdef long long pycui_result = cui_response_actions_ex(pycui_ctx, ctx._s(id), &opts)
    return int(pycui_result)

def prompt_suggestions(Context ctx, id, items, *, columns=None):
    """Wrap ``cui_prompt_suggestions_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef void *pycui_ptr_items
    cdef int pycui_n_items
    cdef cui_prompt_suggestions_opts opts
    pycui_ptr_items = _pack_cui_prompt_suggestion(ctx, items, &pycui_n_items)
    memset(&opts, 0, sizeof(opts))
    if columns is not None:
        opts.columns = <int>(columns)
    cdef long long pycui_result = cui_prompt_suggestions_ex(pycui_ctx, ctx._s(id), <const cui_prompt_suggestion *>pycui_ptr_items, pycui_n_items, &opts)
    return int(pycui_result)

def model_picker(Context ctx, id, models, selected=0, *, ghost=False, placement=None):
    """Enter selects the highlighted model only while the menu is open and enabled."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef void *pycui_ptr_models
    cdef int pycui_n_models
    cdef int pycui_out_selected = <int>selected
    cdef cui_model_picker_opts opts
    pycui_ptr_models = _pack_cui_model(ctx, models, &pycui_n_models)
    memset(&opts, 0, sizeof(opts))
    opts.ghost = <uint8_t>bool(ghost)
    if placement is not None:
        opts.placement = <int>(placement)
    cdef bint pycui_result = cui_model_picker_ex(pycui_ctx, ctx._s(id), <const cui_model *>pycui_ptr_models, pycui_n_models, &pycui_out_selected, &opts)
    return (bool(pycui_result), int(pycui_out_selected))

def chat_composer(Context ctx, id, text='', *, placeholder=None, busy=False, attachments=None, attachment_count=None, model_count=None, max_lines=None, width=None, mic=False, recording=False, level_count=None, record_seconds=None):
    """Wrap ``cui_chat_composer_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef char *pycui_buf_buf
    cdef size_t pycui_cap_buf
    cdef cui_composer_opts opts
    pycui_buf_buf = ctx._text_buffer(('cui_chat_composer_ex', id, 'text'), text, &pycui_cap_buf)
    memset(&opts, 0, sizeof(opts))
    if placeholder is not None:
        opts.placeholder = ctx._s(placeholder)
    opts.busy = <uint8_t>bool(busy)
    if attachments is not None:
        opts.attachments = ctx._s_array_z(attachments)
    if attachment_count is not None:
        opts.attachment_count = <int>(attachment_count)
    if model_count is not None:
        opts.model_count = <int>(model_count)
    if max_lines is not None:
        opts.max_lines = <int>(max_lines)
    if width is not None:
        to_size(width, &opts.width)
    opts.mic = <uint8_t>bool(mic)
    opts.recording = <uint8_t>bool(recording)
    if level_count is not None:
        opts.level_count = <int>(level_count)
    if record_seconds is not None:
        opts.record_seconds = <float>(record_seconds)
    cdef int pycui_flags
    pycui_flags = cui_chat_composer_ex(pycui_ctx, ctx._s(id), pycui_buf_buf, pycui_cap_buf, &opts)
    return ctx._text_result(('cui_chat_composer_ex', id, 'text'), pycui_flags)

def voice_orb(Context ctx, id, state, level, *, size=None, color=None):
    """Wrap ``cui_voice_orb_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_voice_orb_opts opts
    memset(&opts, 0, sizeof(opts))
    if size is not None:
        opts.size = <float>(size)
    if color is not None:
        to_color(color, &opts.color)
    cdef bint pycui_result = cui_voice_orb_ex(pycui_ctx, ctx._s(id), <int>state, <float>level, &opts)
    return bool(pycui_result)

def voice_wave(Context ctx, id, levels, *, clip=False, owner=None, color=None, pitch=None, step=None, width=None):
    """Wrap ``cui_voice_wave_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef const float *pycui_ptr_levels
    cdef int pycui_n_levels
    cdef cui_voice_wave_opts opts
    pycui_ptr_levels = _f_array_any(ctx, levels, &pycui_n_levels)
    memset(&opts, 0, sizeof(opts))
    opts.clip = <uint8_t>bool(clip)
    if owner is not None:
        opts.owner = <int>(owner)
    if color is not None:
        to_color(color, &opts.color)
    if pitch is not None:
        opts.pitch = <float>(pitch)
    if step is not None:
        opts.step = <float>(step)
    if width is not None:
        to_size(width, &opts.width)
    cdef bint pycui_result = cui_voice_wave_ex(pycui_ctx, ctx._s(id), pycui_ptr_levels, pycui_n_levels, &opts)
    return bool(pycui_result)

def voice_resample(levels, out, columns):
    """Resamples a clip to `columns` levels the way the clip strip does (the loudest level of each stretch; a stretch with no audio stays CUI_VOICE_SILENT), for keeping a short waveform with a message. Returns the number written."""
    cdef const float *pycui_ptr_levels
    cdef int pycui_n_levels
    cdef float *pycui_arr_out
    cdef int pycui_count_out = columns
    pycui_ptr_levels = _f_array_any(None, levels, &pycui_n_levels)
    pycui_arr_out = _float_array_io(None, out, pycui_count_out)
    cdef long long pycui_result = cui_voice_resample(pycui_ptr_levels, pycui_n_levels, pycui_arr_out, <int>columns)
    return (int(pycui_result), _float_array_out(pycui_arr_out, pycui_count_out))

def voice_note(Context ctx, id, note, *, mine=False, width=None):
    """Wrap ``cui_voice_note_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_voice_note *pycui_ptr_note
    cdef cui_voice_note_opts opts
    if note is None:
        raise TypeError("this function needs a cui.VoiceNote handle")
    pycui_ptr_note = <cui_voice_note *>(<VoiceNote>note)._mem
    memset(&opts, 0, sizeof(opts))
    opts.mine = <uint8_t>bool(mine)
    if width is not None:
        to_size(width, &opts.width)
    cdef long long pycui_result = cui_voice_note_ex(pycui_ctx, ctx._s(id), pycui_ptr_note, &opts)
    return int(pycui_result)

def voice_session(Context ctx, id, state, levels, *, label=None, transcript=None, upcoming=None, speaker=None, you=None, assistant=None, no_end=False, width=None):
    """Wrap ``cui_voice_session_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef const float *pycui_ptr_levels
    cdef int pycui_n_levels
    cdef cui_voice_session_opts opts
    pycui_ptr_levels = _f_array_any(ctx, levels, &pycui_n_levels)
    memset(&opts, 0, sizeof(opts))
    if label is not None:
        opts.label = ctx._s(label)
    if transcript is not None:
        opts.transcript = ctx._s(transcript)
    if upcoming is not None:
        opts.upcoming = ctx._s(upcoming)
    if speaker is not None:
        opts.speaker = <int>(speaker)
    if you is not None:
        opts.you = ctx._s(you)
    if assistant is not None:
        opts.assistant = ctx._s(assistant)
    opts.no_end = <uint8_t>bool(no_end)
    if width is not None:
        to_size(width, &opts.width)
    cdef long long pycui_result = cui_voice_session_ex(pycui_ctx, ctx._s(id), <int>state, pycui_ptr_levels, pycui_n_levels, &opts)
    return int(pycui_result)

def kanban_begin(Context ctx, id):
    """Wrap ``cui_kanban_begin``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_kanban_begin(pycui_ctx, ctx._s(id))
    return None

def kanban_column_begin(Context ctx, title, card_count, *, dot=None, limit=None, width=None):
    """Wrap ``cui_kanban_column_begin_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_kanban_column_opts opts
    memset(&opts, 0, sizeof(opts))
    if dot is not None:
        to_color(dot, &opts.dot)
    if limit is not None:
        opts.limit = <int>(limit)
    if width is not None:
        opts.width = <float>(width)
    cdef bint pycui_result = cui_kanban_column_begin_ex(pycui_ctx, ctx._s(title), <int>card_count, &opts)
    return bool(pycui_result)

def kanban_card_begin(Context ctx, card_id):
    """Wrap ``cui_kanban_card_begin``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef bint pycui_result = cui_kanban_card_begin(pycui_ctx, <int>card_id)
    return bool(pycui_result)

def kanban_card_end(Context ctx):
    """Wrap ``cui_kanban_card_end``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_kanban_card_end(pycui_ctx)
    return None

def kanban_column_end(Context ctx):
    """Wrap ``cui_kanban_column_end``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_kanban_column_end(pycui_ctx)
    return None

def kanban_end(Context ctx, move):
    """Wrap ``cui_kanban_end``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_kanban_move *pycui_ptr_move
    if move is None:
        raise TypeError("this function needs a cui.KanbanMove handle")
    pycui_ptr_move = <cui_kanban_move *>(<KanbanMove>move)._mem
    cdef bint pycui_result = cui_kanban_end(pycui_ctx, pycui_ptr_move)
    return bool(pycui_result)

def hover_card_begin(Context ctx, id, *, placement=None, width=None, delay=None):
    """Wrap ``cui_hover_card_begin``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_hover_card_opts opts
    memset(&opts, 0, sizeof(opts))
    if placement is not None:
        opts.placement = <int>(placement)
    if width is not None:
        opts.width = <float>(width)
    if delay is not None:
        opts.delay = <float>(delay)
    cdef bint pycui_result = cui_hover_card_begin(pycui_ctx, ctx._s(id), &opts)
    return bool(pycui_result)

def hover_card_end(Context ctx):
    """Wrap ``cui_hover_card_end``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_hover_card_end(pycui_ctx)
    return None

def confirm_popover(Context ctx, id, *, title=None, description=None, confirm_label=None, cancel_label=None, danger=False, placement=None):
    """Wrap ``cui_confirm_popover_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_confirm_popover_opts opts
    memset(&opts, 0, sizeof(opts))
    if title is not None:
        opts.title = ctx._s(title)
    if description is not None:
        opts.description = ctx._s(description)
    if confirm_label is not None:
        opts.confirm_label = ctx._s(confirm_label)
    if cancel_label is not None:
        opts.cancel_label = ctx._s(cancel_label)
    opts.danger = <uint8_t>bool(danger)
    if placement is not None:
        opts.placement = <int>(placement)
    cdef bint pycui_result = cui_confirm_popover_ex(pycui_ctx, ctx._s(id), &opts)
    return bool(pycui_result)

def expandable_text(Context ctx, id, text, *, lines=None, size=None, color=None, fade_to=None):
    """Wrap ``cui_expandable_text_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_expandable_text_opts opts
    memset(&opts, 0, sizeof(opts))
    if lines is not None:
        opts.lines = <int>(lines)
    if size is not None:
        opts.size = <float>(size)
    if color is not None:
        to_color(color, &opts.color)
    if fade_to is not None:
        to_color(fade_to, &opts.fade_to)
    cdef bint pycui_result = cui_expandable_text_ex(pycui_ctx, ctx._s(id), ctx._s(text), &opts)
    return bool(pycui_result)

def expandable_card_begin(Context ctx, title, open=False, *, description=None, icon=None, badge=None, badge_tone=None):
    """Wrap ``cui_expandable_card_begin``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef c_bool pycui_out_open = <c_bool>bool(open)
    cdef cui_expandable_card_opts opts
    memset(&opts, 0, sizeof(opts))
    if description is not None:
        opts.description = ctx._s(description)
    if icon is not None:
        opts.icon = ctx._s(icon)
    if badge is not None:
        opts.badge = ctx._s(badge)
    if badge_tone is not None:
        opts.badge_tone = <int>(badge_tone)
    cdef bint pycui_result = cui_expandable_card_begin(pycui_ctx, ctx._s(title), &pycui_out_open, &opts)
    return (bool(pycui_result), bool(pycui_out_open))

def expandable_card_end(Context ctx):
    """Wrap ``cui_expandable_card_end``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_expandable_card_end(pycui_ctx)
    return None

def toc(Context ctx, scroll_id, items):
    """Wrap ``cui_toc``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef void *pycui_ptr_items
    cdef int pycui_n_items
    pycui_ptr_items = _pack_cui_toc_item(ctx, items, &pycui_n_items)
    cdef long long pycui_result = cui_toc(pycui_ctx, ctx._s(scroll_id), <const cui_toc_item *>pycui_ptr_items, pycui_n_items)
    return int(pycui_result)

def toc_anchor(Context ctx, anchor):
    """Wrap ``cui_toc_anchor``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_toc_anchor(pycui_ctx, ctx._s(anchor))
    return None

def banner(Context ctx, text, open=False, *, tone=None, icon=None, action=None, dismissible=False):
    """Wrap ``cui_banner_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef c_bool pycui_out_open = <c_bool>bool(open)
    cdef cui_banner_opts opts
    memset(&opts, 0, sizeof(opts))
    if tone is not None:
        opts.tone = <int>(tone)
    if icon is not None:
        opts.icon = ctx._s(icon)
    if action is not None:
        opts.action = ctx._s(action)
    opts.dismissible = <uint8_t>bool(dismissible)
    cdef bint pycui_result = cui_banner_ex(pycui_ctx, ctx._s(text), &pycui_out_open, &opts)
    return (bool(pycui_result), bool(pycui_out_open))

def countdown(Context ctx, id, seconds_left, *, hide_days=False, compact=False):
    """Wrap ``cui_countdown_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_countdown_opts opts
    memset(&opts, 0, sizeof(opts))
    opts.hide_days = <uint8_t>bool(hide_days)
    opts.compact = <uint8_t>bool(compact)
    cui_countdown_ex(pycui_ctx, ctx._s(id), <double>seconds_left, &opts)
    return None

def veil_begin(Context ctx, id, revealed=False, *, label=None, hint=None, toggle=False, radius=None, color=None, width=None):
    """Wrap ``cui_veil_begin_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef c_bool pycui_out_revealed = <c_bool>bool(revealed)
    cdef cui_veil_opts opts
    memset(&opts, 0, sizeof(opts))
    if label is not None:
        opts.label = ctx._s(label)
    if hint is not None:
        opts.hint = ctx._s(hint)
    opts.toggle = <uint8_t>bool(toggle)
    if radius is not None:
        opts.radius = <float>(radius)
    if color is not None:
        to_color(color, &opts.color)
    if width is not None:
        to_size(width, &opts.width)
    cdef bint pycui_result = cui_veil_begin_ex(pycui_ctx, ctx._s(id), &pycui_out_revealed, &opts)
    return (bool(pycui_result), bool(pycui_out_revealed))

def veil_end(Context ctx):
    """Wrap ``cui_veil_end``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_veil_end(pycui_ctx)
    return None

def multi_select(Context ctx, id, items, selected=False, *, label=None, placeholder=None, icons=None, searchable=False, max_chips=None, width=None):
    """A disabled or closing list ignores Enter and Space."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef const char *const *pycui_ptr_items
    cdef int pycui_n_items
    cdef c_bool pycui_out_selected = <c_bool>bool(selected)
    cdef cui_multi_select_opts opts
    pycui_ptr_items = _s_array_any(ctx, items, &pycui_n_items)
    memset(&opts, 0, sizeof(opts))
    if label is not None:
        opts.label = ctx._s(label)
    if placeholder is not None:
        opts.placeholder = ctx._s(placeholder)
    if icons is not None:
        opts.icons = ctx._s_array_z(icons)
    opts.searchable = <uint8_t>bool(searchable)
    if max_chips is not None:
        opts.max_chips = <int>(max_chips)
    if width is not None:
        to_size(width, &opts.width)
    cdef bint pycui_result = cui_multi_select_ex(pycui_ctx, ctx._s(id), pycui_ptr_items, pycui_n_items, &pycui_out_selected, &opts)
    return (bool(pycui_result), bool(pycui_out_selected))

def range_calendar(Context ctx, id, range, months):
    """One or two months side by side; click a start and an end."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_date_range *pycui_ptr_range
    if range is None:
        raise TypeError("this function needs a cui.DateRange handle")
    pycui_ptr_range = <cui_date_range *>(<DateRange>range)._mem
    cdef bint pycui_result = cui_range_calendar(pycui_ctx, ctx._s(id), pycui_ptr_range, <int>months)
    return bool(pycui_result)

def date_range_picker(Context ctx, id, range, *, label=None, placeholder=None, width=None, no_presets=False):
    """Wrap ``cui_date_range_picker_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_date_range *pycui_ptr_range
    cdef cui_date_range_opts opts
    if range is None:
        raise TypeError("this function needs a cui.DateRange handle")
    pycui_ptr_range = <cui_date_range *>(<DateRange>range)._mem
    memset(&opts, 0, sizeof(opts))
    if label is not None:
        opts.label = ctx._s(label)
    if placeholder is not None:
        opts.placeholder = ctx._s(placeholder)
    if width is not None:
        to_size(width, &opts.width)
    opts.no_presets = <uint8_t>bool(no_presets)
    cdef bint pycui_result = cui_date_range_picker_ex(pycui_ctx, ctx._s(id), pycui_ptr_range, &opts)
    return bool(pycui_result)

def date_to_days(d):
    """Wrap ``cui_date_to_days``."""
    cdef cui_date pycui_value_d
    to_date(d, &pycui_value_d)
    cdef long long pycui_result = cui_date_to_days(pycui_value_d)
    return int(pycui_result)

def date_from_days(days):
    """Wrap ``cui_date_from_days``."""
    cdef cui_date pycui_result = cui_date_from_days(<int>days)
    return from_date(&pycui_result)

def time_picker(Context ctx, id, hour=0, minute=0, *, label=None, twelve_hour=False, minute_step=None, width=None):
    """Wrap ``cui_time_picker_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef int pycui_out_hour = <int>hour
    cdef int pycui_out_minute = <int>minute
    cdef cui_time_opts opts
    memset(&opts, 0, sizeof(opts))
    if label is not None:
        opts.label = ctx._s(label)
    opts.twelve_hour = <uint8_t>bool(twelve_hour)
    if minute_step is not None:
        opts.minute_step = <int>(minute_step)
    if width is not None:
        to_size(width, &opts.width)
    cdef bint pycui_result = cui_time_picker_ex(pycui_ctx, ctx._s(id), &pycui_out_hour, &pycui_out_minute, &opts)
    return (bool(pycui_result), int(pycui_out_hour), int(pycui_out_minute))

def wheel_picker(Context ctx, id, items, index=0, *, rows=None, width=None, loop=False, join_left=False, join_right=False):
    """Wrap ``cui_wheel_picker_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef const char *const *pycui_ptr_items
    cdef int pycui_n_items
    cdef int pycui_out_index = <int>index
    cdef cui_wheel_opts opts
    pycui_ptr_items = _s_array_any(ctx, items, &pycui_n_items)
    memset(&opts, 0, sizeof(opts))
    if rows is not None:
        opts.rows = <int>(rows)
    if width is not None:
        to_size(width, &opts.width)
    opts.loop = <uint8_t>bool(loop)
    opts.join_left = <uint8_t>bool(join_left)
    opts.join_right = <uint8_t>bool(join_right)
    cdef bint pycui_result = cui_wheel_picker_ex(pycui_ctx, ctx._s(id), pycui_ptr_items, pycui_n_items, &pycui_out_index, &opts)
    return (bool(pycui_result), int(pycui_out_index))

def time_dial(Context ctx, id, size, hour=0, minute=0):
    """Time dial: a clock face. Drag the hand to set hours, then minutes."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef int pycui_out_hour = <int>hour
    cdef int pycui_out_minute = <int>minute
    cdef bint pycui_result = cui_time_dial(pycui_ctx, ctx._s(id), &pycui_out_hour, &pycui_out_minute, <float>size)
    return (bool(pycui_result), int(pycui_out_hour), int(pycui_out_minute))

def ruler_slider(Context ctx, label, min, max, value=0.0, *, step=None, major_every=None, spacing=None, format=None, unit=None, width=None):
    """Wrap ``cui_ruler_slider_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef float pycui_out_value = <float>value
    cdef cui_ruler_opts opts
    memset(&opts, 0, sizeof(opts))
    if step is not None:
        opts.step = <float>(step)
    if major_every is not None:
        opts.major_every = <int>(major_every)
    if spacing is not None:
        opts.spacing = <float>(spacing)
    if format is not None:
        opts.format = ctx._s(format)
    if unit is not None:
        opts.unit = ctx._s(unit)
    if width is not None:
        to_size(width, &opts.width)
    cdef bint pycui_result = cui_ruler_slider_ex(pycui_ctx, ctx._s(label), &pycui_out_value, <float>min, <float>max, &opts)
    return (bool(pycui_result), float(pycui_out_value))

def histogram_slider(Context ctx, label, bins, min, max, lo=0.0, hi=0.0, *, height=None, format=None):
    """Wrap ``cui_histogram_slider_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef const float *pycui_ptr_bins
    cdef int pycui_n_bins
    cdef float pycui_out_lo = <float>lo
    cdef float pycui_out_hi = <float>hi
    cdef cui_histogram_opts opts
    pycui_ptr_bins = _f_array_any(ctx, bins, &pycui_n_bins)
    memset(&opts, 0, sizeof(opts))
    if height is not None:
        opts.height = <float>(height)
    if format is not None:
        opts.format = ctx._s(format)
    cdef bint pycui_result = cui_histogram_slider_ex(pycui_ctx, ctx._s(label), pycui_ptr_bins, pycui_n_bins, &pycui_out_lo, &pycui_out_hi, <float>min, <float>max, &opts)
    return (bool(pycui_result), float(pycui_out_lo), float(pycui_out_hi))

def knob(Context ctx, id, min, max, value=0.0, *, label=None, format=None, unit=None, size=None, step=None, reset=None, bipolar=False, log_scale=False, hide_value=False, disabled=False, color=None):
    """Wrap ``cui_knob_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef float pycui_out_value = <float>value
    cdef cui_knob_opts opts
    memset(&opts, 0, sizeof(opts))
    if label is not None:
        opts.label = ctx._s(label)
    if format is not None:
        opts.format = ctx._s(format)
    if unit is not None:
        opts.unit = ctx._s(unit)
    if size is not None:
        opts.size = <float>(size)
    if step is not None:
        opts.step = <float>(step)
    if reset is not None:
        opts.reset = <float>(reset)
    opts.bipolar = <uint8_t>bool(bipolar)
    opts.log_scale = <uint8_t>bool(log_scale)
    opts.hide_value = <uint8_t>bool(hide_value)
    opts.disabled = <uint8_t>bool(disabled)
    if color is not None:
        to_color(color, &opts.color)
    cdef bint pycui_result = cui_knob_ex(pycui_ctx, ctx._s(id), &pycui_out_value, <float>min, <float>max, &opts)
    return (bool(pycui_result), float(pycui_out_value))

def fader(Context ctx, id, min, max, value=0.0, *, label=None, format=None, unit=None, length=None, horizontal=False, step=None, reset=None, tick_count=None, meter_channels=None, hide_value=False, disabled=False):
    """Wrap ``cui_fader_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef float pycui_out_value = <float>value
    cdef cui_fader_opts opts
    memset(&opts, 0, sizeof(opts))
    if label is not None:
        opts.label = ctx._s(label)
    if format is not None:
        opts.format = ctx._s(format)
    if unit is not None:
        opts.unit = ctx._s(unit)
    if length is not None:
        opts.length = <float>(length)
    opts.horizontal = <uint8_t>bool(horizontal)
    if step is not None:
        opts.step = <float>(step)
    if reset is not None:
        opts.reset = <float>(reset)
    if tick_count is not None:
        opts.tick_count = <int>(tick_count)
    if meter_channels is not None:
        opts.meter_channels = <int>(meter_channels)
    opts.hide_value = <uint8_t>bool(hide_value)
    opts.disabled = <uint8_t>bool(disabled)
    cdef bint pycui_result = cui_fader_ex(pycui_ctx, ctx._s(id), &pycui_out_value, <float>min, <float>max, &opts)
    return (bool(pycui_result), float(pycui_out_value))

def level_meter(Context ctx, id, levels, *, min_db=None, max_db=None, length=None, thickness=None, horizontal=False, scale=False, segmented=False, hold=None, decay=None):
    """Returns true when the clip light was clicked to clear it."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef const float *pycui_ptr_levels
    cdef int pycui_n_levels
    cdef cui_level_meter_opts opts
    pycui_ptr_levels = _f_array_any(ctx, levels, &pycui_n_levels)
    memset(&opts, 0, sizeof(opts))
    if min_db is not None:
        opts.min_db = <float>(min_db)
    if max_db is not None:
        opts.max_db = <float>(max_db)
    if length is not None:
        opts.length = <float>(length)
    if thickness is not None:
        opts.thickness = <float>(thickness)
    opts.horizontal = <uint8_t>bool(horizontal)
    opts.scale = <uint8_t>bool(scale)
    opts.segmented = <uint8_t>bool(segmented)
    if hold is not None:
        opts.hold = <float>(hold)
    if decay is not None:
        opts.decay = <float>(decay)
    cdef bint pycui_result = cui_level_meter_ex(pycui_ctx, ctx._s(id), pycui_ptr_levels, pycui_n_levels, &opts)
    return bool(pycui_result)

def signature_pad(Context ctx, id, *, width=None, height=None, placeholder=None, ink=None):
    """Wrap ``cui_signature_pad_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_signature_opts opts
    memset(&opts, 0, sizeof(opts))
    if width is not None:
        to_size(width, &opts.width)
    if height is not None:
        opts.height = <float>(height)
    if placeholder is not None:
        opts.placeholder = ctx._s(placeholder)
    if ink is not None:
        to_color(ink, &opts.ink)
    cdef bint pycui_result = cui_signature_pad_ex(pycui_ctx, ctx._s(id), &opts)
    return bool(pycui_result)

def signature_clear(Context ctx, id):
    """Wrap ``cui_signature_clear``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_signature_clear(pycui_ctx, ctx._s(id))
    return None

def dropzone(Context ctx, id, *, title=None, description=None, icon=None, accept=None, height=None, width=None, compact=False):
    """Wrap ``cui_dropzone_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_dropzone_opts opts
    memset(&opts, 0, sizeof(opts))
    if title is not None:
        opts.title = ctx._s(title)
    if description is not None:
        opts.description = ctx._s(description)
    if icon is not None:
        opts.icon = ctx._s(icon)
    if accept is not None:
        opts.accept = ctx._s(accept)
    if height is not None:
        opts.height = <float>(height)
    if width is not None:
        to_size(width, &opts.width)
    opts.compact = <uint8_t>bool(compact)
    cdef long long pycui_result = cui_dropzone_ex(pycui_ctx, ctx._s(id), &opts)
    return int(pycui_result)

def path_has_extension(path, accept):
    """Wrap ``cui_path_has_extension``."""
    cdef bytes pycui_bytes_path = _utf8(path)
    cdef bytes pycui_bytes_accept = _utf8(accept)
    cdef bint pycui_result = cui_path_has_extension(<const char *>pycui_bytes_path, <const char *>pycui_bytes_accept)
    return bool(pycui_result)

def avatar_upload(Context ctx, id, name, size, image=0):
    """Avatar upload: a round avatar that takes a dropped image, with a camera badge on hover. Returns 1 when *image changed, -1 when clicked (browse), 0 otherwise. A dropped image is loaded with cui_image_load."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef uintptr_t pycui_out_image = <uintptr_t>image
    cdef long long pycui_result = cui_avatar_upload(pycui_ctx, ctx._s(id), ctx._s(name), &pycui_out_image, <float>size)
    return (int(pycui_result), int(pycui_out_image))

def inline_edit(Context ctx, id, text='', *, font=None, size=None, placeholder=None, width=None):
    """Wrap ``cui_inline_edit_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef char *pycui_buf_buf
    cdef size_t pycui_cap_buf
    cdef cui_inline_edit_opts opts
    pycui_buf_buf = ctx._text_buffer(('cui_inline_edit_ex', id, 'text'), text, &pycui_cap_buf)
    memset(&opts, 0, sizeof(opts))
    if font is not None:
        opts.font = <int>(font)
    if size is not None:
        opts.size = <float>(size)
    if placeholder is not None:
        opts.placeholder = ctx._s(placeholder)
    if width is not None:
        to_size(width, &opts.width)
    cdef int pycui_flags
    pycui_flags = cui_inline_edit_ex(pycui_ctx, ctx._s(id), pycui_buf_buf, pycui_cap_buf, &opts)
    return ctx._text_result(('cui_inline_edit_ex', id, 'text'), pycui_flags)

def scrub(Context ctx, label, min, max, value=0.0, *, step=None, format=None, suffix=None, icon=None, width=None):
    """Wrap ``cui_scrub_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef float pycui_out_value = <float>value
    cdef cui_scrub_opts opts
    memset(&opts, 0, sizeof(opts))
    if step is not None:
        opts.step = <float>(step)
    if format is not None:
        opts.format = ctx._s(format)
    if suffix is not None:
        opts.suffix = ctx._s(suffix)
    if icon is not None:
        opts.icon = ctx._s(icon)
    if width is not None:
        to_size(width, &opts.width)
    cdef bint pycui_result = cui_scrub_ex(pycui_ctx, ctx._s(label), &pycui_out_value, <float>min, <float>max, &opts)
    return (bool(pycui_result), float(pycui_out_value))

def money_input(Context ctx, id, value=0.0, *, label=None, symbol=None, code=None, decimals=None, width=None, hint=None):
    """Wrap ``cui_money_input_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef double pycui_out_value = <double>value
    cdef cui_money_opts opts
    memset(&opts, 0, sizeof(opts))
    if label is not None:
        opts.label = ctx._s(label)
    if symbol is not None:
        opts.symbol = ctx._s(symbol)
    if code is not None:
        opts.code = ctx._s(code)
    if decimals is not None:
        opts.decimals = <int>(decimals)
    if width is not None:
        to_size(width, &opts.width)
    if hint is not None:
        opts.hint = ctx._s(hint)
    cdef bint pycui_result = cui_money_input_ex(pycui_ctx, ctx._s(id), &pycui_out_value, &opts)
    return (bool(pycui_result), float(pycui_out_value))

def shortcut_recorder(Context ctx, id, combo=None, *, placeholder=None, width=None):
    """Wrap ``cui_shortcut_recorder_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_key_combo pycui_out_combo
    cdef cui_shortcut_recorder_opts opts
    to_key_combo(combo, &pycui_out_combo)
    memset(&opts, 0, sizeof(opts))
    if placeholder is not None:
        opts.placeholder = ctx._s(placeholder)
    if width is not None:
        to_size(width, &opts.width)
    cdef bint pycui_result = cui_shortcut_recorder_ex(pycui_ctx, ctx._s(id), &pycui_out_combo, &opts)
    return (bool(pycui_result), from_key_combo(&pycui_out_combo))

def shortcut_label(Context ctx, combo):
    """Wrap ``cui_shortcut_label``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_key_combo pycui_value_combo
    to_key_combo(combo, &pycui_value_combo)
    cdef const char *pycui_result = cui_shortcut_label(pycui_ctx, pycui_value_combo)
    return _decode(pycui_result)

def key_name(key):
    """Wrap ``cui_key_name``."""
    cdef const char *pycui_result = cui_key_name(<int>key)
    return _decode(pycui_result)

def node_editor_begin(Context ctx, id, view, *, width=None, height=None, min_zoom=None, max_zoom=None, no_grid=False, minimap=False, plain=False):
    """Wrap ``cui_node_editor_begin_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_node_view *pycui_ptr_view
    cdef cui_node_editor_opts opts
    if view is None:
        raise TypeError("this function needs a cui.NodeView handle")
    pycui_ptr_view = <cui_node_view *>(<NodeView>view)._mem
    memset(&opts, 0, sizeof(opts))
    if width is not None:
        to_size(width, &opts.width)
    if height is not None:
        to_size(height, &opts.height)
    if min_zoom is not None:
        opts.min_zoom = <float>(min_zoom)
    if max_zoom is not None:
        opts.max_zoom = <float>(max_zoom)
    opts.no_grid = <uint8_t>bool(no_grid)
    opts.minimap = <uint8_t>bool(minimap)
    opts.plain = <uint8_t>bool(plain)
    cdef bint pycui_result = cui_node_editor_begin_ex(pycui_ctx, ctx._s(id), pycui_ptr_view, &opts)
    return bool(pycui_result)

def node_editor_end(Context ctx):
    """Wrap ``cui_node_editor_end``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_node_editor_end(pycui_ctx)
    return None

def node_begin(Context ctx, node_id, title, x=0.0, y=0.0, *, width=None, icon=None):
    """Wrap ``cui_node_begin_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef float pycui_out_x = <float>x
    cdef float pycui_out_y = <float>y
    cdef cui_node_opts opts
    memset(&opts, 0, sizeof(opts))
    if width is not None:
        opts.width = <float>(width)
    if icon is not None:
        opts.icon = ctx._s(icon)
    cdef bint pycui_result = cui_node_begin_ex(pycui_ctx, <int>node_id, &pycui_out_x, &pycui_out_y, ctx._s(title), &opts)
    return (bool(pycui_result), float(pycui_out_x), float(pycui_out_y))

def node_end(Context ctx):
    """Wrap ``cui_node_end``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_node_end(pycui_ctx)
    return None

def node_input(Context ctx, pin_id, label, *, type=None):
    """Wrap ``cui_node_input_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_pin_opts opts
    memset(&opts, 0, sizeof(opts))
    if type is not None:
        opts.type = <int>(type)
    cdef bint pycui_result = cui_node_input_ex(pycui_ctx, <int>pin_id, ctx._s(label), &opts)
    return bool(pycui_result)

def node_output(Context ctx, pin_id, label, *, type=None):
    """Wrap ``cui_node_output_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_pin_opts opts
    memset(&opts, 0, sizeof(opts))
    if type is not None:
        opts.type = <int>(type)
    cdef bint pycui_result = cui_node_output_ex(pycui_ctx, <int>pin_id, ctx._s(label), &opts)
    return bool(pycui_result)

def node_content_begin(Context ctx):
    """A row for ordinary components. They are laid out at 100% and scaled with the view, so their text is sharpest at 100% zoom and below."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_node_content_begin(pycui_ctx)
    return None

def node_content_end(Context ctx):
    """Wrap ``cui_node_content_end``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_node_content_end(pycui_ctx)
    return None

def node_link(Context ctx, link_id, from_pin, to_pin):
    """A link from an output pin to an input pin. Returns true while it is selected."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef bint pycui_result = cui_node_link(pycui_ctx, <int>link_id, <int>from_pin, <int>to_pin)
    return bool(pycui_result)

def node_link_created(Context ctx, from_pin=0, to_pin=0):
    """What the user did this frame, one event per call; call them after cui_node_editor_begin (and up to the end of the frame)."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef int pycui_out_from_pin = <int>from_pin
    cdef int pycui_out_to_pin = <int>to_pin
    cdef bint pycui_result = cui_node_link_created(pycui_ctx, &pycui_out_from_pin, &pycui_out_to_pin)
    return (bool(pycui_result), int(pycui_out_from_pin), int(pycui_out_to_pin))

def node_link_removed(Context ctx, link_id=0):
    """Wrap ``cui_node_link_removed``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef int pycui_out_link_id = <int>link_id
    cdef bint pycui_result = cui_node_link_removed(pycui_ctx, &pycui_out_link_id)
    return (bool(pycui_result), int(pycui_out_link_id))

def node_deleted(Context ctx, node_id=0):
    """Wrap ``cui_node_deleted``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef int pycui_out_node_id = <int>node_id
    cdef bint pycui_result = cui_node_deleted(pycui_ctx, &pycui_out_node_id)
    return (bool(pycui_result), int(pycui_out_node_id))

def board_begin(Context ctx, id, view, *, width=None, height=None, min_zoom=None, max_zoom=None, snap=None, no_grid=False, minimap=False, drag_selects=False, read_only=False, no_connect=False):
    """Wrap ``cui_board_begin_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_node_view *pycui_ptr_view
    cdef cui_board_opts opts
    if view is None:
        raise TypeError("this function needs a cui.NodeView handle")
    pycui_ptr_view = <cui_node_view *>(<NodeView>view)._mem
    memset(&opts, 0, sizeof(opts))
    if width is not None:
        to_size(width, &opts.width)
    if height is not None:
        to_size(height, &opts.height)
    if min_zoom is not None:
        opts.min_zoom = <float>(min_zoom)
    if max_zoom is not None:
        opts.max_zoom = <float>(max_zoom)
    if snap is not None:
        opts.snap = <float>(snap)
    opts.no_grid = <uint8_t>bool(no_grid)
    opts.minimap = <uint8_t>bool(minimap)
    opts.drag_selects = <uint8_t>bool(drag_selects)
    opts.read_only = <uint8_t>bool(read_only)
    opts.no_connect = <uint8_t>bool(no_connect)
    cdef bint pycui_result = cui_board_begin_ex(pycui_ctx, ctx._s(id), pycui_ptr_view, &opts)
    return bool(pycui_result)

def board_end(Context ctx):
    """Wrap ``cui_board_end``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_board_end(pycui_ctx)
    return None

def board_item_begin(Context ctx, item_id, rect=None, *, fill=None, tone=None, border=None, border_width=None, radius=None, pad=None, min_width=None, min_height=None, fixed_size=False, locked=False):
    """Wrap ``cui_board_item_begin_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_rect pycui_out_rect
    cdef cui_board_item_opts opts
    to_rect(rect, &pycui_out_rect)
    memset(&opts, 0, sizeof(opts))
    if fill is not None:
        to_color(fill, &opts.fill)
    if tone is not None:
        opts.tone = <int>(tone)
    if border is not None:
        to_color(border, &opts.border)
    if border_width is not None:
        opts.border_width = <float>(border_width)
    if radius is not None:
        opts.radius = <float>(radius)
    if pad is not None:
        opts.pad = <float>(pad)
    if min_width is not None:
        opts.min_width = <float>(min_width)
    if min_height is not None:
        opts.min_height = <float>(min_height)
    opts.fixed_size = <uint8_t>bool(fixed_size)
    opts.locked = <uint8_t>bool(locked)
    cdef bint pycui_result = cui_board_item_begin_ex(pycui_ctx, <int>item_id, &pycui_out_rect, &opts)
    return (bool(pycui_result), from_rect(&pycui_out_rect))

def board_item_end(Context ctx):
    """Wrap ``cui_board_item_end``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_board_item_end(pycui_ctx)
    return None

def board_selected(Context ctx, item_id):
    """Inside a board: the item is selected."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef bint pycui_result = cui_board_selected(pycui_ctx, <int>item_id)
    return bool(pycui_result)

def board_link(Context ctx, link_id, from_item, to_item, *, path=None, dash=None, start_cap=None, end_cap=None, label=None, label_cap=None, width=None, color=None, tone=None):
    """Wrap ``cui_board_link_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_board_link_opts opts
    memset(&opts, 0, sizeof(opts))
    if path is not None:
        opts.path = <int>(path)
    if dash is not None:
        opts.dash = <int>(dash)
    if start_cap is not None:
        opts.start_cap = <int>(start_cap)
    if end_cap is not None:
        opts.end_cap = <int>(end_cap)
    if label is not None:
        opts.label = ctx._s(label)
    if label_cap is not None:
        opts.label_cap = <size_t>(label_cap)
    if width is not None:
        opts.width = <float>(width)
    if color is not None:
        to_color(color, &opts.color)
    if tone is not None:
        opts.tone = <int>(tone)
    cdef bint pycui_result = cui_board_link_ex(pycui_ctx, <int>link_id, <int>from_item, <int>to_item, &opts)
    return bool(pycui_result)

def board_item_deleted(Context ctx, item_id=0):
    """What the user deleted, one id per call; call them right after cui_board_begin. Delete is weighed against the frame it was pressed in (its items, their locks and its lines) and reported in the next one. Deleting an item also removes its lines."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef int pycui_out_item_id = <int>item_id
    cdef bint pycui_result = cui_board_item_deleted(pycui_ctx, &pycui_out_item_id)
    return (bool(pycui_result), int(pycui_out_item_id))

def board_link_removed(Context ctx, link_id=0):
    """Wrap ``cui_board_link_removed``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef int pycui_out_link_id = <int>link_id
    cdef bint pycui_result = cui_board_link_removed(pycui_ctx, &pycui_out_link_id)
    return (bool(pycui_result), int(pycui_out_link_id))

def board_label_changed(Context ctx, link_id=0):
    """A line whose `label_edit` was changed and kept, one per call, reported in the frame after; call it right after cui_board_begin, like the events below."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef int pycui_out_link_id = <int>link_id
    cdef bint pycui_result = cui_board_label_changed(pycui_ctx, &pycui_out_link_id)
    return (bool(pycui_result), int(pycui_out_link_id))

def board_link_created(Context ctx, from_item=0, to_item=0):
    """A line pulled from an item's handle and dropped on another item: add it if you want it. The board does not report a second line between the same two items."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef int pycui_out_from_item = <int>from_item
    cdef int pycui_out_to_item = <int>to_item
    cdef bint pycui_result = cui_board_link_created(pycui_ctx, &pycui_out_from_item, &pycui_out_to_item)
    return (bool(pycui_result), int(pycui_out_from_item), int(pycui_out_to_item))

def board_link_dropped(Context ctx, from_item=0, x=0.0, y=0.0):
    """A line pulled from an item's handle and dropped on the empty canvas at (*x, *y), canvas points: the place for a new item joined to it."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef int pycui_out_from_item = <int>from_item
    cdef float pycui_out_x = <float>x
    cdef float pycui_out_y = <float>y
    cdef bint pycui_result = cui_board_link_dropped(pycui_ctx, &pycui_out_from_item, &pycui_out_x, &pycui_out_y)
    return (bool(pycui_result), int(pycui_out_from_item), float(pycui_out_x), float(pycui_out_y))

def board_activated(Context ctx, item_id=0, x=0.0, y=0.0):
    """An item double-clicked or given Enter, with (*x, *y) the canvas point clicked (its centre for Enter), reported in the frame after; *item_id -1 for a double click on the empty canvas: the place for a new item."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef int pycui_out_item_id = <int>item_id
    cdef float pycui_out_x = <float>x
    cdef float pycui_out_y = <float>y
    cdef bint pycui_result = cui_board_activated(pycui_ctx, &pycui_out_item_id, &pycui_out_x, &pycui_out_y)
    return (bool(pycui_result), int(pycui_out_item_id), float(pycui_out_x), float(pycui_out_y))

def board_menu_begin(Context ctx, id, target):
    """The context menu of board `id` (after cui_board_end): true while it is open, with what it is for in *target; fill it with cui_menu_item and friends, then call cui_board_menu_end. A board whose caller builds no menu opens none."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_board_target *pycui_ptr_target
    if target is None:
        raise TypeError("this function needs a cui.BoardTarget handle")
    pycui_ptr_target = <cui_board_target *>(<BoardTarget>target)._mem
    cdef bint pycui_result = cui_board_menu_begin(pycui_ctx, ctx._s(id), pycui_ptr_target)
    return bool(pycui_result)

def board_menu_end(Context ctx):
    """Wrap ``cui_board_menu_end``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_board_menu_end(pycui_ctx)
    return None

def menu_bar_begin(Context ctx, id, *, no_border=False):
    """Wrap ``cui_menu_bar_begin``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_menu_bar_opts opts
    memset(&opts, 0, sizeof(opts))
    opts.no_border = <uint8_t>bool(no_border)
    cui_menu_bar_begin(pycui_ctx, ctx._s(id), &opts)
    return None

def menu_bar_end(Context ctx):
    """Wrap ``cui_menu_bar_end``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_menu_bar_end(pycui_ctx)
    return None

def menu_bar_menu_begin(Context ctx, label, *, width=None, disabled=False):
    """Wrap ``cui_menu_bar_menu_begin``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_menu_bar_menu_opts opts
    memset(&opts, 0, sizeof(opts))
    if width is not None:
        opts.width = <float>(width)
    opts.disabled = <uint8_t>bool(disabled)
    cdef bint pycui_result = cui_menu_bar_menu_begin(pycui_ctx, ctx._s(label), &opts)
    return bool(pycui_result)

def menu_bar_menu_end(Context ctx):
    """Wrap ``cui_menu_bar_menu_end``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_menu_bar_menu_end(pycui_ctx)
    return None

def toolbar_begin(Context ctx, id, *, no_border=False, style=None):
    """Wrap ``cui_toolbar_begin``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_toolbar_opts opts
    memset(&opts, 0, sizeof(opts))
    opts.no_border = <uint8_t>bool(no_border)
    if style is not None:
        opts.style = <int>(style)
    cui_toolbar_begin(pycui_ctx, ctx._s(id), &opts)
    return None

def toolbar_end(Context ctx):
    """Wrap ``cui_toolbar_end``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_toolbar_end(pycui_ctx)
    return None

def toolbar_button(Context ctx, icon, *, label=None, tooltip=None, shortcut=None, disabled=False, tone=None, flyout=False):
    """Wrap ``cui_toolbar_button_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_tool_opts opts
    memset(&opts, 0, sizeof(opts))
    if label is not None:
        opts.label = ctx._s(label)
    if tooltip is not None:
        opts.tooltip = ctx._s(tooltip)
    if shortcut is not None:
        opts.shortcut = ctx._s(shortcut)
    opts.disabled = <uint8_t>bool(disabled)
    if tone is not None:
        opts.tone = <int>(tone)
    opts.flyout = <uint8_t>bool(flyout)
    cdef bint pycui_result = cui_toolbar_button_ex(pycui_ctx, ctx._s(icon), &opts)
    return bool(pycui_result)

def toolbar_separator(Context ctx):
    """Wrap ``cui_toolbar_separator``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_toolbar_separator(pycui_ctx)
    return None

def toolbar_spacer(Context ctx):
    """Wrap ``cui_toolbar_spacer``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_toolbar_spacer(pycui_ctx)
    return None

def toolbar_group_begin(Context ctx):
    """A group of items: a raised well in the grouped style, set apart by separators in the others."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_toolbar_group_begin(pycui_ctx)
    return None

def toolbar_group_end(Context ctx):
    """Wrap ``cui_toolbar_group_end``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_toolbar_group_end(pycui_ctx)
    return None

def toolbar_radio(Context ctx, id, icons, index=0, *, labels=None):
    """Wrap ``cui_toolbar_radio_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef const char *const *pycui_ptr_icons
    cdef int pycui_n_icons
    cdef int pycui_out_index = <int>index
    cdef cui_toolbar_radio_opts opts
    pycui_ptr_icons = _s_array_any(ctx, icons, &pycui_n_icons)
    memset(&opts, 0, sizeof(opts))
    if labels is not None:
        opts.labels = ctx._s_array_z(labels)
    cdef bint pycui_result = cui_toolbar_radio_ex(pycui_ctx, ctx._s(id), pycui_ptr_icons, pycui_n_icons, &pycui_out_index, &opts)
    return (bool(pycui_result), int(pycui_out_index))

def toolbar_primary(Context ctx, icon, *, label=None, tooltip=None, shortcut=None, disabled=False, tone=None, flyout=False):
    """The main action at the end of a grouped toolbar: a larger button filled with the text color."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_tool_opts opts
    memset(&opts, 0, sizeof(opts))
    if label is not None:
        opts.label = ctx._s(label)
    if tooltip is not None:
        opts.tooltip = ctx._s(tooltip)
    if shortcut is not None:
        opts.shortcut = ctx._s(shortcut)
    opts.disabled = <uint8_t>bool(disabled)
    if tone is not None:
        opts.tone = <int>(tone)
    opts.flyout = <uint8_t>bool(flyout)
    cdef bint pycui_result = cui_toolbar_primary_ex(pycui_ctx, ctx._s(icon), &opts)
    return bool(pycui_result)

def toolbar_cycle(Context ctx, id, items, index=0, *, label=None, tooltip=None, shortcut=None, disabled=False, tone=None, flyout=False):
    """A small picker that steps through its choices on each click ("1x", "2x", "4x"). Returns true when *index changed."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef const char *const *pycui_ptr_items
    cdef int pycui_n_items
    cdef int pycui_out_index = <int>index
    cdef cui_tool_opts opts
    pycui_ptr_items = _s_array_any(ctx, items, &pycui_n_items)
    memset(&opts, 0, sizeof(opts))
    if label is not None:
        opts.label = ctx._s(label)
    if tooltip is not None:
        opts.tooltip = ctx._s(tooltip)
    if shortcut is not None:
        opts.shortcut = ctx._s(shortcut)
    opts.disabled = <uint8_t>bool(disabled)
    if tone is not None:
        opts.tone = <int>(tone)
    opts.flyout = <uint8_t>bool(flyout)
    cdef bint pycui_result = cui_toolbar_cycle_ex(pycui_ctx, ctx._s(id), pycui_ptr_items, pycui_n_items, &pycui_out_index, &opts)
    return (bool(pycui_result), int(pycui_out_index))

def flyout_mark(Context ctx):
    """A small triangle in the corner of the previous component (at the end side) that says it opens a flyout or a menu. Any button can take it."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_flyout_mark(pycui_ctx)
    return None

def status_bar_begin(Context ctx, id, *, no_border=False):
    """Wrap ``cui_status_bar_begin``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_status_bar_opts opts
    memset(&opts, 0, sizeof(opts))
    opts.no_border = <uint8_t>bool(no_border)
    cui_status_bar_begin(pycui_ctx, ctx._s(id), &opts)
    return None

def status_bar_end(Context ctx):
    """Wrap ``cui_status_bar_end``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_status_bar_end(pycui_ctx)
    return None

def status_bar_spacer(Context ctx):
    """Wrap ``cui_status_bar_spacer``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_status_bar_spacer(pycui_ctx)
    return None

def status_bar_text(Context ctx, text, *, icon=None, tone=None, tooltip=None, disabled=False):
    """A message; `tone` colors its icon."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_status_item_opts opts
    memset(&opts, 0, sizeof(opts))
    if icon is not None:
        opts.icon = ctx._s(icon)
    if tone is not None:
        opts.tone = <int>(tone)
    if tooltip is not None:
        opts.tooltip = ctx._s(tooltip)
    opts.disabled = <uint8_t>bool(disabled)
    cui_status_bar_text_ex(pycui_ctx, ctx._s(text), &opts)
    return None

def status_bar_item(Context ctx, label, *, icon=None, tone=None, tooltip=None, disabled=False):
    """A small clickable item ("Ln 12, Col 4", "UTF-8"). Returns true when clicked."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_status_item_opts opts
    memset(&opts, 0, sizeof(opts))
    if icon is not None:
        opts.icon = ctx._s(icon)
    if tone is not None:
        opts.tone = <int>(tone)
    if tooltip is not None:
        opts.tooltip = ctx._s(tooltip)
    opts.disabled = <uint8_t>bool(disabled)
    cdef bint pycui_result = cui_status_bar_item_ex(pycui_ctx, ctx._s(label), &opts)
    return bool(pycui_result)

def status_bar_progress(Context ctx, value, *, label=None, indeterminate=False, width=None):
    """Wrap ``cui_status_bar_progress_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_status_progress_opts opts
    memset(&opts, 0, sizeof(opts))
    if label is not None:
        opts.label = ctx._s(label)
    opts.indeterminate = <uint8_t>bool(indeterminate)
    if width is not None:
        opts.width = <float>(width)
    cui_status_bar_progress_ex(pycui_ctx, <float>value, &opts)
    return None

def title_bar_begin(Context ctx, id, *, icon=None, title=None, no_border=False, no_window_buttons=False):
    """Wrap ``cui_title_bar_begin``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_title_bar_opts opts
    memset(&opts, 0, sizeof(opts))
    if icon is not None:
        opts.icon = ctx._s(icon)
    if title is not None:
        opts.title = ctx._s(title)
    opts.no_border = <uint8_t>bool(no_border)
    opts.no_window_buttons = <uint8_t>bool(no_window_buttons)
    cui_title_bar_begin(pycui_ctx, ctx._s(id), &opts)
    return None

def title_bar_end(Context ctx):
    """Wrap ``cui_title_bar_end``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_title_bar_end(pycui_ctx)
    return None

def dockspace_begin(Context ctx, id, *, layout=None, width=None, height=None, min_panel_width=None, min_panel_height=None, shortcuts=False):
    """Wrap ``cui_dockspace_begin_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_dockspace_opts opts
    memset(&opts, 0, sizeof(opts))
    if layout is not None:
        opts.layout = ctx._s(layout)
    if width is not None:
        to_size(width, &opts.width)
    if height is not None:
        to_size(height, &opts.height)
    if min_panel_width is not None:
        opts.min_panel_width = <float>(min_panel_width)
    if min_panel_height is not None:
        opts.min_panel_height = <float>(min_panel_height)
    opts.shortcuts = <uint8_t>bool(shortcuts)
    cui_dockspace_begin_ex(pycui_ctx, ctx._s(id), &opts)
    return None

def dockspace_end(Context ctx):
    """Wrap ``cui_dockspace_end``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_dockspace_end(pycui_ctx)
    return None

def dock_panel_begin(Context ctx, title, open=False, *, icon=None, dirty=False):
    """Wrap ``cui_dock_panel_begin_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef c_bool pycui_out_open = <c_bool>bool(open)
    cdef cui_dock_panel_opts opts
    memset(&opts, 0, sizeof(opts))
    if icon is not None:
        opts.icon = ctx._s(icon)
    opts.dirty = <uint8_t>bool(dirty)
    cdef bint pycui_result = cui_dock_panel_begin_ex(pycui_ctx, ctx._s(title), &pycui_out_open, &opts)
    return (bool(pycui_result), bool(pycui_out_open))

def dock_panel_end(Context ctx):
    """Wrap ``cui_dock_panel_end``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_dock_panel_end(pycui_ctx)
    return None

def dock_save(Context ctx, id, text=''):
    """Saved layout: one line, e.g. dock1 h0.22([*Scene tree,Assets],v0.7([*Viewport],[*Log,-Console])) h splits side by side and v stacks, the number is the first child's share, [..] is a leaf's tabs in order, * the selected tab, - a closed panel; a backslash escapes , [ ] ( ) and itself in names. cui_dock_save returns the full length (as snprintf does) and writes what fits, or 0 when there is no layout. cui_dock_load replaces the layout (and sets each panel's *open from it on its next frame); names it does not know yet are kept for when they appear. Malformed text returns false and changes nothing."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef char *pycui_buf_buf
    cdef size_t pycui_cap_buf
    pycui_buf_buf = ctx._text_buffer(('cui_dock_save', id, 'text'), text, &pycui_cap_buf)
    cdef int pycui_flags
    pycui_flags = cui_dock_save(pycui_ctx, ctx._s(id), pycui_buf_buf, pycui_cap_buf)
    return ctx._text_result(('cui_dock_save', id, 'text'), pycui_flags)

def dock_load(Context ctx, id, text):
    """Wrap ``cui_dock_load``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef bint pycui_result = cui_dock_load(pycui_ctx, ctx._s(id), ctx._s(text))
    return bool(pycui_result)

def inspector_begin(Context ctx, id, *, width=None, label_width=None):
    """Wrap ``cui_inspector_begin_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_inspector_opts opts
    memset(&opts, 0, sizeof(opts))
    if width is not None:
        to_size(width, &opts.width)
    if label_width is not None:
        opts.label_width = <float>(label_width)
    cdef bint pycui_result = cui_inspector_begin_ex(pycui_ctx, ctx._s(id), &opts)
    return bool(pycui_result)

def inspector_end(Context ctx):
    """Wrap ``cui_inspector_end``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_inspector_end(pycui_ctx)
    return None

def inspector_group(Context ctx, title, open=False):
    """A folding group header. Build its rows only when this returns true (it stays true while the group animates closed). open may be NULL for a plain section that does not fold."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef c_bool pycui_out_open = <c_bool>bool(open)
    cdef bint pycui_result = cui_inspector_group(pycui_ctx, ctx._s(title), &pycui_out_open)
    return (bool(pycui_result), bool(pycui_out_open))

def prop_float(Context ctx, label, value=0.0, *, min=None, max=None, step=None, format=None, suffix=None, placeholder=None, tooltip=None, disabled=False, checkbox=False):
    """Wrap ``cui_prop_float_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef float pycui_out_value = <float>value
    cdef cui_prop_opts opts
    memset(&opts, 0, sizeof(opts))
    if min is not None:
        opts.min = <float>(min)
    if max is not None:
        opts.max = <float>(max)
    if step is not None:
        opts.step = <float>(step)
    if format is not None:
        opts.format = ctx._s(format)
    if suffix is not None:
        opts.suffix = ctx._s(suffix)
    if placeholder is not None:
        opts.placeholder = ctx._s(placeholder)
    if tooltip is not None:
        opts.tooltip = ctx._s(tooltip)
    opts.disabled = <uint8_t>bool(disabled)
    opts.checkbox = <uint8_t>bool(checkbox)
    cdef bint pycui_result = cui_prop_float_ex(pycui_ctx, ctx._s(label), &pycui_out_value, &opts)
    return (bool(pycui_result), float(pycui_out_value))

def prop_int(Context ctx, label, value=0, *, min=None, max=None, step=None, format=None, suffix=None, placeholder=None, tooltip=None, disabled=False, checkbox=False):
    """Wrap ``cui_prop_int_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef int pycui_out_value = <int>value
    cdef cui_prop_opts opts
    memset(&opts, 0, sizeof(opts))
    if min is not None:
        opts.min = <float>(min)
    if max is not None:
        opts.max = <float>(max)
    if step is not None:
        opts.step = <float>(step)
    if format is not None:
        opts.format = ctx._s(format)
    if suffix is not None:
        opts.suffix = ctx._s(suffix)
    if placeholder is not None:
        opts.placeholder = ctx._s(placeholder)
    if tooltip is not None:
        opts.tooltip = ctx._s(tooltip)
    opts.disabled = <uint8_t>bool(disabled)
    opts.checkbox = <uint8_t>bool(checkbox)
    cdef bint pycui_result = cui_prop_int_ex(pycui_ctx, ctx._s(label), &pycui_out_value, &opts)
    return (bool(pycui_result), int(pycui_out_value))

def prop_text(Context ctx, label, text='', *, min=None, max=None, step=None, format=None, suffix=None, placeholder=None, tooltip=None, disabled=False, checkbox=False):
    """Wrap ``cui_prop_text_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef char *pycui_buf_buf
    cdef size_t pycui_cap_buf
    cdef cui_prop_opts opts
    pycui_buf_buf = ctx._text_buffer(('cui_prop_text_ex', 'text'), text, &pycui_cap_buf)
    memset(&opts, 0, sizeof(opts))
    if min is not None:
        opts.min = <float>(min)
    if max is not None:
        opts.max = <float>(max)
    if step is not None:
        opts.step = <float>(step)
    if format is not None:
        opts.format = ctx._s(format)
    if suffix is not None:
        opts.suffix = ctx._s(suffix)
    if placeholder is not None:
        opts.placeholder = ctx._s(placeholder)
    if tooltip is not None:
        opts.tooltip = ctx._s(tooltip)
    opts.disabled = <uint8_t>bool(disabled)
    opts.checkbox = <uint8_t>bool(checkbox)
    cdef int pycui_flags
    pycui_flags = cui_prop_text_ex(pycui_ctx, ctx._s(label), pycui_buf_buf, pycui_cap_buf, &opts)
    return ctx._text_result(('cui_prop_text_ex', 'text'), pycui_flags)

def prop_bool(Context ctx, label, value=False, *, min=None, max=None, step=None, format=None, suffix=None, placeholder=None, tooltip=None, disabled=False, checkbox=False):
    """Wrap ``cui_prop_bool_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef c_bool pycui_out_value = <c_bool>bool(value)
    cdef cui_prop_opts opts
    memset(&opts, 0, sizeof(opts))
    if min is not None:
        opts.min = <float>(min)
    if max is not None:
        opts.max = <float>(max)
    if step is not None:
        opts.step = <float>(step)
    if format is not None:
        opts.format = ctx._s(format)
    if suffix is not None:
        opts.suffix = ctx._s(suffix)
    if placeholder is not None:
        opts.placeholder = ctx._s(placeholder)
    if tooltip is not None:
        opts.tooltip = ctx._s(tooltip)
    opts.disabled = <uint8_t>bool(disabled)
    opts.checkbox = <uint8_t>bool(checkbox)
    cdef bint pycui_result = cui_prop_bool_ex(pycui_ctx, ctx._s(label), &pycui_out_value, &opts)
    return (bool(pycui_result), bool(pycui_out_value))

def prop_enum(Context ctx, label, items, index=0, *, min=None, max=None, step=None, format=None, suffix=None, placeholder=None, tooltip=None, disabled=False, checkbox=False):
    """Wrap ``cui_prop_enum_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef const char *const *pycui_ptr_items
    cdef int pycui_n_items
    cdef int pycui_out_index = <int>index
    cdef cui_prop_opts opts
    pycui_ptr_items = _s_array_any(ctx, items, &pycui_n_items)
    memset(&opts, 0, sizeof(opts))
    if min is not None:
        opts.min = <float>(min)
    if max is not None:
        opts.max = <float>(max)
    if step is not None:
        opts.step = <float>(step)
    if format is not None:
        opts.format = ctx._s(format)
    if suffix is not None:
        opts.suffix = ctx._s(suffix)
    if placeholder is not None:
        opts.placeholder = ctx._s(placeholder)
    if tooltip is not None:
        opts.tooltip = ctx._s(tooltip)
    opts.disabled = <uint8_t>bool(disabled)
    opts.checkbox = <uint8_t>bool(checkbox)
    cdef bint pycui_result = cui_prop_enum_ex(pycui_ctx, ctx._s(label), pycui_ptr_items, pycui_n_items, &pycui_out_index, &opts)
    return (bool(pycui_result), int(pycui_out_index))

def prop_color(Context ctx, label, value=None, *, min=None, max=None, step=None, format=None, suffix=None, placeholder=None, tooltip=None, disabled=False, checkbox=False):
    """A swatch and hex value that opens the color picker."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_color pycui_out_value
    cdef cui_prop_opts opts
    to_color(value, &pycui_out_value)
    memset(&opts, 0, sizeof(opts))
    if min is not None:
        opts.min = <float>(min)
    if max is not None:
        opts.max = <float>(max)
    if step is not None:
        opts.step = <float>(step)
    if format is not None:
        opts.format = ctx._s(format)
    if suffix is not None:
        opts.suffix = ctx._s(suffix)
    if placeholder is not None:
        opts.placeholder = ctx._s(placeholder)
    if tooltip is not None:
        opts.tooltip = ctx._s(tooltip)
    opts.disabled = <uint8_t>bool(disabled)
    opts.checkbox = <uint8_t>bool(checkbox)
    cdef bint pycui_result = cui_prop_color_ex(pycui_ctx, ctx._s(label), &pycui_out_value, &opts)
    return (bool(pycui_result), from_color(&pycui_out_value))

def prop_vec(Context ctx, label, value, components, *, min=None, max=None, step=None, format=None, suffix=None, placeholder=None, tooltip=None, disabled=False, checkbox=False):
    """Compact X, Y (Z, W) scrub fields side by side; value holds 2, 3 or 4 floats."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef float *pycui_arr_value
    cdef int pycui_count_value = components
    cdef cui_prop_opts opts
    pycui_arr_value = _float_array_io(ctx, value, pycui_count_value)
    memset(&opts, 0, sizeof(opts))
    if min is not None:
        opts.min = <float>(min)
    if max is not None:
        opts.max = <float>(max)
    if step is not None:
        opts.step = <float>(step)
    if format is not None:
        opts.format = ctx._s(format)
    if suffix is not None:
        opts.suffix = ctx._s(suffix)
    if placeholder is not None:
        opts.placeholder = ctx._s(placeholder)
    if tooltip is not None:
        opts.tooltip = ctx._s(tooltip)
    opts.disabled = <uint8_t>bool(disabled)
    opts.checkbox = <uint8_t>bool(checkbox)
    cdef bint pycui_result = cui_prop_vec_ex(pycui_ctx, ctx._s(label), pycui_arr_value, <int>components, &opts)
    return (bool(pycui_result), _float_array_out(pycui_arr_value, pycui_count_value))

def log_append_text(buf, level, time, text, len):
    """Appends len bytes (-1: up to the terminator) stamped with time."""
    cdef cui_log_buffer *pycui_ptr_buf
    cdef bytes pycui_bytes_text = _utf8(text)
    if buf is None:
        raise TypeError("this function needs a cui.LogBuffer handle")
    pycui_ptr_buf = <cui_log_buffer *>(<LogBuffer>buf)._mem
    cui_log_append_text(pycui_ptr_buf, <int>level, <double>time, <const char *>pycui_bytes_text, <int>len)
    return None

def log_clear(buf):
    """Wrap ``cui_log_clear``."""
    cdef cui_log_buffer *pycui_ptr_buf
    if buf is None:
        raise TypeError("this function needs a cui.LogBuffer handle")
    pycui_ptr_buf = <cui_log_buffer *>(<LogBuffer>buf)._mem
    cui_log_clear(pycui_ptr_buf)
    return None

def log_view(Context ctx, id, buf, *, width=None, height=None, timestamps=False, no_toolbar=False, size=None):
    """Toolbar: level filters, a search field that filters and highlights, Follow (keeps the newest line in view; scrolling up turns it off, reaching the bottom turns it back on), Copy (selected lines, or all shown) and Clear. Click a line to select it, Shift+click for a range; with the list focused, arrows move, Shift+arrows extend, Ctrl+A selects all, Ctrl+C copies, Esc clears the selection, End follows again."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_log_buffer *pycui_ptr_buf
    cdef cui_log_view_opts opts
    if buf is None:
        raise TypeError("this function needs a cui.LogBuffer handle")
    pycui_ptr_buf = <cui_log_buffer *>(<LogBuffer>buf)._mem
    memset(&opts, 0, sizeof(opts))
    if width is not None:
        to_size(width, &opts.width)
    if height is not None:
        opts.height = <float>(height)
    opts.timestamps = <uint8_t>bool(timestamps)
    opts.no_toolbar = <uint8_t>bool(no_toolbar)
    if size is not None:
        opts.size = <float>(size)
    cui_log_view_ex(pycui_ctx, ctx._s(id), pycui_ptr_buf, &opts)
    return None

def terminal_write(t, data, len):
    """Wrap ``cui_terminal_write``."""
    cdef cui_terminal_buffer *pycui_ptr_t
    cdef bytes pycui_bytes_data = _utf8(data)
    if t is None:
        raise TypeError("this function needs a cui.TerminalBuffer handle")
    pycui_ptr_t = <cui_terminal_buffer *>(<TerminalBuffer>t)._mem
    cui_terminal_write(pycui_ptr_t, <const char *>pycui_bytes_data, <int>len)
    return None

def terminal_clear(t):
    """Wrap ``cui_terminal_clear``."""
    cdef cui_terminal_buffer *pycui_ptr_t
    if t is None:
        raise TypeError("this function needs a cui.TerminalBuffer handle")
    pycui_ptr_t = <cui_terminal_buffer *>(<TerminalBuffer>t)._mem
    cui_terminal_clear(pycui_ptr_t)
    return None

def emoji_font_load_file(Context ctx, path):
    """---- Emoji ---- Color emoji come from an emoji font: the system's (cui_emoji_font_load_system, which the picker calls by itself when nothing is loaded) or one the app ships. Bitmap color fonts (sbix as on macOS, CBDT as on Linux and Android) and layered ones (COLR version 0, as on Windows) are read, as is a plain outline font for one-color emoji. Sequences with skin tones, joined people and flags are looked up through the font's ligatures. Big fonts are read from the file as needed rather than loaded whole. Drawn emoji are kept in one texture and reused."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef bint pycui_result = cui_emoji_font_load_file(pycui_ctx, ctx._s(path))
    return bool(pycui_result)

def emoji_font_load_memory(Context ctx, data, copy):
    """Wrap ``cui_emoji_font_load_memory``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef const void *pycui_ptr_data
    cdef size_t pycui_size_data
    pycui_ptr_data = ctx._c_bytes(data, &pycui_size_data)
    cdef bint pycui_result = cui_emoji_font_load_memory(pycui_ctx, pycui_ptr_data, pycui_size_data, <uint8_t>bool(copy))
    return bool(pycui_result)

def emoji_font_load_system(Context ctx):
    """Wrap ``cui_emoji_font_load_system``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef bint pycui_result = cui_emoji_font_load_system(pycui_ctx)
    return bool(pycui_result)

def emoji_supported(Context ctx, utf8, len):
    """Wrap ``cui_emoji_supported``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef bint pycui_result = cui_emoji_supported(pycui_ctx, ctx._s(utf8), <int>len)
    return bool(pycui_result)

def draw_emoji(Context ctx, utf8, len, r):
    """Wrap ``cui_draw_emoji``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_rect pycui_value_r
    to_rect(r, &pycui_value_r)
    cui_draw_emoji(pycui_ctx, ctx._s(utf8), <int>len, pycui_value_r)
    return None

def emoji(Context ctx, utf8, size):
    """Wrap ``cui_emoji``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_emoji(pycui_ctx, ctx._s(utf8), <float>size)
    return None

def emoji_picker(Context ctx, id, *, width=None, height=None, size=None, recent_cap=None, placeholder=None, empty_text=None, hint=None, group_names=None, no_search=False, no_preview=False, no_tone=False):
    """Wrap ``cui_emoji_picker_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_emoji_picker_opts opts
    memset(&opts, 0, sizeof(opts))
    if width is not None:
        to_size(width, &opts.width)
    if height is not None:
        opts.height = <float>(height)
    if size is not None:
        opts.size = <float>(size)
    if recent_cap is not None:
        opts.recent_cap = <size_t>(recent_cap)
    if placeholder is not None:
        opts.placeholder = ctx._s(placeholder)
    if empty_text is not None:
        opts.empty_text = ctx._s(empty_text)
    if hint is not None:
        opts.hint = ctx._s(hint)
    if group_names is not None:
        opts.group_names = ctx._s_array_z(group_names)
    opts.no_search = <uint8_t>bool(no_search)
    opts.no_preview = <uint8_t>bool(no_preview)
    opts.no_tone = <uint8_t>bool(no_tone)
    cdef const char *pycui_result = cui_emoji_picker_ex(pycui_ctx, ctx._s(id), &opts)
    return _decode(pycui_result)

def hex_view_goto(Context ctx, id, offset):
    """Go to offset: on the view's next frame its cursor moves to offset, that byte becomes the selection and it scrolls into view (to the middle when it was out of sight). Wire a "Go to" field to it; it is safe to call every frame."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_hex_view_goto(pycui_ctx, ctx._s(id), <size_t>offset)
    return None

def flame_span_rect(Context ctx, flame, span):
    """Where a span was drawn in the latest frame, in points (zero size when out of view). flame is the graph's id: cui_last_id(ui) right after the call."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef void *pycui_ptr_span
    cdef int pycui_n_span
    pycui_ptr_span = _pack_cui_flame_span(ctx, span, &pycui_n_span)
    cdef cui_rect pycui_result = cui_flame_span_rect(pycui_ctx, <uint32_t>flame, <const cui_flame_span *>pycui_ptr_span)
    return from_rect(&pycui_result)

def curve_eval(keys, x):
    """The curve's value at x: exactly what the editor draws. keys sorted by x."""
    cdef void *pycui_ptr_keys
    cdef int pycui_n_keys
    pycui_ptr_keys = _pack_cui_curve_key(None, keys, &pycui_n_keys)
    cdef double pycui_result = cui_curve_eval(<const cui_curve_key *>pycui_ptr_keys, pycui_n_keys, <float>x)
    return float(pycui_result)

def gradient_eval(stops, t):
    """The color at t: exactly what the ramp shows (each channel, alpha too, interpolated in sRGB between the stops on either side; the end colors continue past the first and last stop)."""
    cdef void *pycui_ptr_stops
    cdef int pycui_n_stops
    pycui_ptr_stops = _pack_cui_gradient_stop(None, stops, &pycui_n_stops)
    cdef cui_color pycui_result = cui_gradient_eval(<const cui_gradient_stop *>pycui_ptr_stops, pycui_n_stops, <float>t)
    return from_color(&pycui_result)

def status_tag(Context ctx, label, status, *, size=None, removable=False, icon=None, tone=None, id=None):
    """Wrap ``cui_status_tag_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_status_tag_opts opts
    memset(&opts, 0, sizeof(opts))
    if size is not None:
        opts.size = <int>(size)
    opts.removable = <uint8_t>bool(removable)
    if icon is not None:
        opts.icon = ctx._s(icon)
    if tone is not None:
        opts.tone = <int>(tone)
    if id is not None:
        opts.id = ctx._s(id)
    cdef bint pycui_result = cui_status_tag_ex(pycui_ctx, ctx._s(label), <int>status, &opts)
    return bool(pycui_result)

def ratio_slider(Context ctx, first, second, ratio=0.0, *, tone=None, step=None, height=None, width=None, disabled=False):
    """Wrap ``cui_ratio_slider_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef float pycui_out_ratio = <float>ratio
    cdef cui_ratio_slider_opts opts
    memset(&opts, 0, sizeof(opts))
    if tone is not None:
        opts.tone = <int>(tone)
    if step is not None:
        opts.step = <float>(step)
    if height is not None:
        opts.height = <float>(height)
    if width is not None:
        to_size(width, &opts.width)
    opts.disabled = <uint8_t>bool(disabled)
    cdef bint pycui_result = cui_ratio_slider_ex(pycui_ctx, ctx._s(first), ctx._s(second), &pycui_out_ratio, &opts)
    return (bool(pycui_result), float(pycui_out_ratio))

def gradient_slider(Context ctx, label, min, max, value=0.0, *, track=None, stop_count=None, color=None, step=None, format=None, swatch=False, tool=None, tool_tooltip=None, tool_on=False, plain=False, disabled=False):
    """Wrap ``cui_gradient_slider_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef float pycui_out_value = <float>value
    cdef cui_gradient_slider_opts opts
    memset(&opts, 0, sizeof(opts))
    if track is not None:
        opts.track = <int>(track)
    if stop_count is not None:
        opts.stop_count = <int>(stop_count)
    if color is not None:
        to_color(color, &opts.color)
    if step is not None:
        opts.step = <float>(step)
    if format is not None:
        opts.format = ctx._s(format)
    opts.swatch = <uint8_t>bool(swatch)
    if tool is not None:
        opts.tool = ctx._s(tool)
    if tool_tooltip is not None:
        opts.tool_tooltip = ctx._s(tool_tooltip)
    opts.tool_on = <uint8_t>bool(tool_on)
    opts.plain = <uint8_t>bool(plain)
    opts.disabled = <uint8_t>bool(disabled)
    cdef long long pycui_result = cui_gradient_slider_ex(pycui_ctx, ctx._s(label), &pycui_out_value, <float>min, <float>max, &opts)
    return (int(pycui_result), float(pycui_out_value))

def step_slider(Context ctx, label, min, max, value=0, *, labels=None, format=None, tool=None, tool_tooltip=None, tool_on=False, plain=False, disabled=False):
    """Wrap ``cui_step_slider_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef int pycui_out_value = <int>value
    cdef cui_step_slider_opts opts
    memset(&opts, 0, sizeof(opts))
    if labels is not None:
        opts.labels = ctx._s_array_z(labels)
    if format is not None:
        opts.format = ctx._s(format)
    if tool is not None:
        opts.tool = ctx._s(tool)
    if tool_tooltip is not None:
        opts.tool_tooltip = ctx._s(tool_tooltip)
    opts.tool_on = <uint8_t>bool(tool_on)
    opts.plain = <uint8_t>bool(plain)
    opts.disabled = <uint8_t>bool(disabled)
    cdef long long pycui_result = cui_step_slider_ex(pycui_ctx, ctx._s(label), &pycui_out_value, <int>min, <int>max, &opts)
    return (int(pycui_result), int(pycui_out_value))

def palette_strip(Context ctx, label, colors, locked, count, *, value=None, no_shuffle=False, height=None, plain=False):
    """Wrap ``cui_palette_strip_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_color *pycui_arr_colors
    cdef int pycui_count_colors = count
    cdef c_bool *pycui_arr_locked
    cdef int pycui_count_locked = count
    cdef cui_palette_strip_opts opts
    pycui_arr_colors = _color_array_io(ctx, colors, pycui_count_colors)
    pycui_arr_locked = _bool_array_io(ctx, locked, pycui_count_locked)
    memset(&opts, 0, sizeof(opts))
    if value is not None:
        opts.value = ctx._s(value)
    opts.no_shuffle = <uint8_t>bool(no_shuffle)
    if height is not None:
        opts.height = <float>(height)
    opts.plain = <uint8_t>bool(plain)
    cdef long long pycui_result = cui_palette_strip_ex(pycui_ctx, ctx._s(label), pycui_arr_colors, pycui_arr_locked, <int>count, &opts)
    return (int(pycui_result), _color_array_out(pycui_arr_colors, pycui_count_colors), _bool_array_out(pycui_arr_locked, pycui_count_locked))

def aspect_picker(Context ctx, label, index=0, *, count=None, custom=False, custom_label=None, base=None, value=None, plain=False):
    """Wrap ``cui_aspect_picker_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef int pycui_out_index = <int>index
    cdef cui_aspect_picker_opts opts
    memset(&opts, 0, sizeof(opts))
    if count is not None:
        opts.count = <int>(count)
    opts.custom = <uint8_t>bool(custom)
    if custom_label is not None:
        opts.custom_label = ctx._s(custom_label)
    if base is not None:
        opts.base = <int>(base)
    if value is not None:
        opts.value = ctx._s(value)
    opts.plain = <uint8_t>bool(plain)
    cdef bint pycui_result = cui_aspect_picker_ex(pycui_ctx, ctx._s(label), &pycui_out_index, &opts)
    return (bool(pycui_result), int(pycui_out_index))

def option_action(Context ctx, label, items, icon, index=0, *, tooltip=None, action_on=False, action_disabled=False, value=None, plain=False):
    """Wrap ``cui_option_action_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef const char *const *pycui_ptr_items
    cdef int pycui_n_items
    cdef int pycui_out_index = <int>index
    cdef cui_option_action_opts opts
    pycui_ptr_items = _s_array_any(ctx, items, &pycui_n_items)
    memset(&opts, 0, sizeof(opts))
    if tooltip is not None:
        opts.tooltip = ctx._s(tooltip)
    opts.action_on = <uint8_t>bool(action_on)
    opts.action_disabled = <uint8_t>bool(action_disabled)
    if value is not None:
        opts.value = ctx._s(value)
    opts.plain = <uint8_t>bool(plain)
    cdef long long pycui_result = cui_option_action_ex(pycui_ctx, ctx._s(label), pycui_ptr_items, pycui_n_items, &pycui_out_index, ctx._s(icon), &opts)
    return (int(pycui_result), int(pycui_out_index))

def seed_field(Context ctx, label, seed=0, locked=False, *, value=None, random_text=None, fixed_text=None, plain=False):
    """Wrap ``cui_seed_field_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef uint32_t pycui_out_seed = <uint32_t>seed
    cdef c_bool pycui_out_locked = <c_bool>bool(locked)
    cdef cui_seed_field_opts opts
    memset(&opts, 0, sizeof(opts))
    if value is not None:
        opts.value = ctx._s(value)
    if random_text is not None:
        opts.random_text = ctx._s(random_text)
    if fixed_text is not None:
        opts.fixed_text = ctx._s(fixed_text)
    opts.plain = <uint8_t>bool(plain)
    cdef long long pycui_result = cui_seed_field_ex(pycui_ctx, ctx._s(label), &pycui_out_seed, &pycui_out_locked, &opts)
    return (int(pycui_result), int(pycui_out_seed), bool(pycui_out_locked))

def query_op_name(type, op):
    """the operators of a type: text "is", "is not", "contains", "does not contain", "starts with", "ends with"; number "=", "!=", ">", ">=", "<", "<="; choice "is", "is not"; bool "is true", "is false". NULL past the last."""
    cdef const char *pycui_result = cui_query_op_name(<int>type, <int>op)
    return _decode(pycui_result)

def cron_next(cron, after, utc_offset, next=0):
    """The first time after `after` (Unix seconds) the expression matches, in the time zone that is utc_offset minutes east of UTC. Supports *, lists, ranges, steps and the names JAN-DEC and SUN-SAT. False when it is invalid or never runs in the next five years."""
    cdef bytes pycui_bytes_cron = _utf8(cron)
    cdef int64_t pycui_out_next = <int64_t>next
    cdef bint pycui_result = cui_cron_next(<const char *>pycui_bytes_cron, <int64_t>after, <int>utc_offset, &pycui_out_next)
    return (bool(pycui_result), int(pycui_out_next))

def cron_describe(Context ctx, cron):
    """"Every weekday at 09:30", in frame memory; NULL when invalid."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef const char *pycui_result = cui_cron_describe(pycui_ctx, ctx._s(cron))
    return _decode(pycui_result)

def trace_span_rect(Context ctx, trace, span):
    """Where a span is drawn, in points (zero size when out of view or in a folded lane below its top row): its time extent and row, as cui_flame_span_rect gives one; the bar inside is a point narrower, the gap between neighbours, and a selected sliver is widened to 3 points. trace is the view's id: cui_last_id(ui) right after the call. Asked right after the call, it answers at this frame's view in the rectangle of the previous frame, as this frame is not laid out yet; after cui_end_frame, where this frame drew it, until the next frame begins."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef void *pycui_ptr_span
    cdef int pycui_n_span
    pycui_ptr_span = _pack_cui_trace_span(ctx, span, &pycui_n_span)
    cdef cui_rect pycui_result = cui_trace_span_rect(pycui_ctx, <uint32_t>trace, <const cui_trace_span *>pycui_ptr_span)
    return from_rect(&pycui_result)

def regex_search(pattern, flags, text, len, from_, m):
    """Wrap ``cui_regex_search``."""
    cdef bytes pycui_bytes_pattern = _utf8(pattern)
    cdef bytes pycui_bytes_text = _utf8(text)
    cdef cui_regex_match *pycui_ptr_m
    cdef const char *pycui_out_error = NULL
    if m is None:
        raise TypeError("this function needs a cui.RegexMatch handle")
    pycui_ptr_m = <cui_regex_match *>(<RegexMatch>m)._mem
    cdef long long pycui_result = cui_regex_search(<const char *>pycui_bytes_pattern, <int>flags, <const char *>pycui_bytes_text, <int>len, <int>from_, pycui_ptr_m, &pycui_out_error)
    return (int(pycui_result), _decode(pycui_out_error))

def response_status(Context ctx, status, seconds, bytes):
    """Wrap ``cui_response_status``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_response_status(pycui_ctx, <int>status, <double>seconds, <double>bytes)
    return None

def http_reason(status):
    """Wrap ``cui_http_reason``."""
    cdef const char *pycui_result = cui_http_reason(<int>status)
    return _decode(pycui_result)

def http_method_name(method):
    """Wrap ``cui_http_method_name``."""
    cdef const char *pycui_result = cui_http_method_name(<int>method)
    return _decode(pycui_result)

def readout(Context ctx, label, value, *, unit=None, detail=None, size=None, tone=None, accent=False, align=None, width=None):
    """Wrap ``cui_readout_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_readout_opts opts
    memset(&opts, 0, sizeof(opts))
    if unit is not None:
        opts.unit = ctx._s(unit)
    if detail is not None:
        opts.detail = ctx._s(detail)
    if size is not None:
        opts.size = <int>(size)
    if tone is not None:
        opts.tone = <int>(tone)
    opts.accent = <uint8_t>bool(accent)
    if align is not None:
        opts.align = <int>(align)
    if width is not None:
        to_size(width, &opts.width)
    cui_readout_ex(pycui_ctx, ctx._s(label), ctx._s(value), &opts)
    return None

def dot_display(Context ctx, text, *, pitch=None, color=None, accent=False, no_dim=False, marquee=False, align=None, width=None):
    """Wrap ``cui_dot_display_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_dot_display_opts opts
    memset(&opts, 0, sizeof(opts))
    if pitch is not None:
        opts.pitch = <float>(pitch)
    if color is not None:
        to_color(color, &opts.color)
    opts.accent = <uint8_t>bool(accent)
    opts.no_dim = <uint8_t>bool(no_dim)
    opts.marquee = <uint8_t>bool(marquee)
    if align is not None:
        opts.align = <int>(align)
    if width is not None:
        to_size(width, &opts.width)
    cui_dot_display_ex(pycui_ctx, ctx._s(text), &opts)
    return None

def format_bar(Context ctx, id, format, *, style_count=None, color_count=None, footer=None, footer_keys=None, delete_question=None, no_delete=False, no_more=False):
    """Returns CUI_FORMAT_* flags."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_text_format *pycui_ptr_format
    cdef cui_format_bar_opts opts
    if format is None:
        raise TypeError("this function needs a cui.TextFormat handle")
    pycui_ptr_format = <cui_text_format *>(<TextFormat>format)._mem
    memset(&opts, 0, sizeof(opts))
    if style_count is not None:
        opts.style_count = <int>(style_count)
    if color_count is not None:
        opts.color_count = <int>(color_count)
    if footer is not None:
        opts.footer = ctx._s(footer)
    if footer_keys is not None:
        opts.footer_keys = ctx._s(footer_keys)
    if delete_question is not None:
        opts.delete_question = ctx._s(delete_question)
    opts.no_delete = <uint8_t>bool(no_delete)
    opts.no_more = <uint8_t>bool(no_more)
    cdef long long pycui_result = cui_format_bar_ex(pycui_ctx, ctx._s(id), pycui_ptr_format, &opts)
    return int(pycui_result)

def live_cursors(Context ctx, id, users, *, no_glide=False):
    """Wrap ``cui_live_cursors_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef void *pycui_ptr_users
    cdef int pycui_n_users
    cdef cui_live_cursors_opts opts
    pycui_ptr_users = _pack_cui_live_user(ctx, users, &pycui_n_users)
    memset(&opts, 0, sizeof(opts))
    opts.no_glide = <uint8_t>bool(no_glide)
    cui_live_cursors_ex(pycui_ctx, ctx._s(id), <const cui_live_user *>pycui_ptr_users, pycui_n_users, &opts)
    return None

def presence_pill(Context ctx, id, users, *, size=None, max_visible=None):
    """Wrap ``cui_presence_pill_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef void *pycui_ptr_users
    cdef int pycui_n_users
    cdef cui_presence_pill_opts opts
    pycui_ptr_users = _pack_cui_live_user(ctx, users, &pycui_n_users)
    memset(&opts, 0, sizeof(opts))
    if size is not None:
        opts.size = <float>(size)
    if max_visible is not None:
        opts.max_visible = <int>(max_visible)
    cui_presence_pill_ex(pycui_ctx, ctx._s(id), <const cui_live_user *>pycui_ptr_users, pycui_n_users, &opts)
    return None

def selection_ring(Context ctx, color, *, name=None, radius=None):
    """Wrap ``cui_selection_ring_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_color pycui_value_color
    cdef cui_selection_ring_opts opts
    to_color(color, &pycui_value_color)
    memset(&opts, 0, sizeof(opts))
    if name is not None:
        opts.name = ctx._s(name)
    if radius is not None:
        opts.radius = <float>(radius)
    cui_selection_ring_ex(pycui_ctx, pycui_value_color, &opts)
    return None

def canvas_controls(Context ctx, id, view, *, step_count=None, content=None, toggle_count=None, no_fit=False, start_side=False):
    """Returns CUI_CANVAS_* flags."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_node_view *pycui_ptr_view
    cdef cui_canvas_controls_opts opts
    if view is None:
        raise TypeError("this function needs a cui.NodeView handle")
    pycui_ptr_view = <cui_node_view *>(<NodeView>view)._mem
    memset(&opts, 0, sizeof(opts))
    if step_count is not None:
        opts.step_count = <int>(step_count)
    if content is not None:
        to_rect(content, &opts.content)
    if toggle_count is not None:
        opts.toggle_count = <int>(toggle_count)
    opts.no_fit = <uint8_t>bool(no_fit)
    opts.start_side = <uint8_t>bool(start_side)
    cdef long long pycui_result = cui_canvas_controls_ex(pycui_ctx, ctx._s(id), pycui_ptr_view, &opts)
    return int(pycui_result)

def result_card(Context ctx, id, image, title, *, caption=None, badge=None, badge_tone=None, image_w=None, image_h=None, width=None, aspect=None):
    """Wrap ``cui_result_card_ex``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_result_card_opts opts
    memset(&opts, 0, sizeof(opts))
    if caption is not None:
        opts.caption = ctx._s(caption)
    if badge is not None:
        opts.badge = ctx._s(badge)
    if badge_tone is not None:
        opts.badge_tone = <int>(badge_tone)
    if image_w is not None:
        opts.image_w = <int>(image_w)
    if image_h is not None:
        opts.image_h = <int>(image_h)
    if width is not None:
        to_size(width, &opts.width)
    if aspect is not None:
        opts.aspect = <float>(aspect)
    cdef bint pycui_result = cui_result_card_ex(pycui_ctx, ctx._s(id), <uintptr_t>image, ctx._s(title), &opts)
    return bool(pycui_result)

def selection_bar(Context ctx, id, count, actions, *, item_count=None, count_format=None, anchor=None, no_escape=False):
    """Returns the action picked, CUI_SELECTION_CLEARED when the clear button or Esc cleared the selection, or CUI_SELECTION_NONE."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef void *pycui_ptr_actions
    cdef int pycui_n_actions
    cdef cui_selection_bar_opts opts
    pycui_ptr_actions = _pack_cui_selection_action(ctx, actions, &pycui_n_actions)
    memset(&opts, 0, sizeof(opts))
    if item_count is not None:
        opts.item_count = <int>(item_count)
    if count_format is not None:
        opts.count_format = ctx._s(count_format)
    if anchor is not None:
        opts.anchor = <uint32_t>(anchor)
    opts.no_escape = <uint8_t>bool(no_escape)
    cdef long long pycui_result = cui_selection_bar_ex(pycui_ctx, ctx._s(id), <int>count, <const cui_selection_action *>pycui_ptr_actions, pycui_n_actions, &opts)
    return int(pycui_result)

def draw_rect(Context ctx, r, radius, fill):
    """Wrap ``cui_draw_rect``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_rect pycui_value_r
    cdef cui_corners pycui_value_radius
    cdef cui_color pycui_value_fill
    to_rect(r, &pycui_value_r)
    to_corners(radius, &pycui_value_radius)
    to_color(fill, &pycui_value_fill)
    cui_draw_rect(pycui_ctx, pycui_value_r, pycui_value_radius, pycui_value_fill)
    return None

def draw_rect_border(Context ctx, r, radius, fill, border, border_width):
    """Wrap ``cui_draw_rect_border``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_rect pycui_value_r
    cdef cui_corners pycui_value_radius
    cdef cui_color pycui_value_fill
    cdef cui_color pycui_value_border
    to_rect(r, &pycui_value_r)
    to_corners(radius, &pycui_value_radius)
    to_color(fill, &pycui_value_fill)
    to_color(border, &pycui_value_border)
    cui_draw_rect_border(pycui_ctx, pycui_value_r, pycui_value_radius, pycui_value_fill, pycui_value_border, <float>border_width)
    return None

def draw_rect_gradient(Context ctx, r, radius, top, bottom):
    """Wrap ``cui_draw_rect_gradient``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_rect pycui_value_r
    cdef cui_corners pycui_value_radius
    cdef cui_color pycui_value_top
    cdef cui_color pycui_value_bottom
    to_rect(r, &pycui_value_r)
    to_corners(radius, &pycui_value_radius)
    to_color(top, &pycui_value_top)
    to_color(bottom, &pycui_value_bottom)
    cui_draw_rect_gradient(pycui_ctx, pycui_value_r, pycui_value_radius, pycui_value_top, pycui_value_bottom)
    return None

def draw_shadow(Context ctx, r, radius, blur, spread, offset, color):
    """Wrap ``cui_draw_shadow``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_rect pycui_value_r
    cdef cui_corners pycui_value_radius
    cdef cui_vec2 pycui_value_offset
    cdef cui_color pycui_value_color
    to_rect(r, &pycui_value_r)
    to_corners(radius, &pycui_value_radius)
    to_vec2(offset, &pycui_value_offset)
    to_color(color, &pycui_value_color)
    cui_draw_shadow(pycui_ctx, pycui_value_r, pycui_value_radius, <float>blur, <float>spread, pycui_value_offset, pycui_value_color)
    return None

def draw_line(Context ctx, a, b, thickness, color):
    """Wrap ``cui_draw_line``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_vec2 pycui_value_a
    cdef cui_vec2 pycui_value_b
    cdef cui_color pycui_value_color
    to_vec2(a, &pycui_value_a)
    to_vec2(b, &pycui_value_b)
    to_color(color, &pycui_value_color)
    cui_draw_line(pycui_ctx, pycui_value_a, pycui_value_b, <float>thickness, pycui_value_color)
    return None

def draw_circle(Context ctx, center, radius, color):
    """Wrap ``cui_draw_circle``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_vec2 pycui_value_center
    cdef cui_color pycui_value_color
    to_vec2(center, &pycui_value_center)
    to_color(color, &pycui_value_color)
    cui_draw_circle(pycui_ctx, pycui_value_center, <float>radius, pycui_value_color)
    return None

def draw_arc(Context ctx, center, radius, a0, a1, thickness, color):
    """Wrap ``cui_draw_arc``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_vec2 pycui_value_center
    cdef cui_color pycui_value_color
    to_vec2(center, &pycui_value_center)
    to_color(color, &pycui_value_color)
    cui_draw_arc(pycui_ctx, pycui_value_center, <float>radius, <float>a0, <float>a1, <float>thickness, pycui_value_color)
    return None

def draw_text(Context ctx, font, size, pos, color, text, len):
    """Wrap ``cui_draw_text``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_vec2 pycui_value_pos
    cdef cui_color pycui_value_color
    to_vec2(pos, &pycui_value_pos)
    to_color(color, &pycui_value_color)
    cui_draw_text(pycui_ctx, <int>font, <float>size, pycui_value_pos, pycui_value_color, ctx._s(text), <int>len)
    return None

def draw_icon(Context ctx, icon, r, size, color):
    """Wrap ``cui_draw_icon``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_rect pycui_value_r
    cdef cui_color pycui_value_color
    to_rect(r, &pycui_value_r)
    to_color(color, &pycui_value_color)
    cui_draw_icon(pycui_ctx, ctx._s(icon), pycui_value_r, <float>size, pycui_value_color)
    return None

def draw_image(Context ctx, tex, r, uv, radius, tint):
    """Wrap ``cui_draw_image``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_rect pycui_value_r
    cdef cui_rect pycui_value_uv
    cdef cui_corners pycui_value_radius
    cdef cui_color pycui_value_tint
    to_rect(r, &pycui_value_r)
    to_rect(uv, &pycui_value_uv)
    to_corners(radius, &pycui_value_radius)
    to_color(tint, &pycui_value_tint)
    cui_draw_image(pycui_ctx, <uintptr_t>tex, pycui_value_r, pycui_value_uv, pycui_value_radius, pycui_value_tint)
    return None

def push_clip(Context ctx, r):
    """Wrap ``cui_push_clip``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_rect pycui_value_r
    to_rect(r, &pycui_value_r)
    cui_push_clip(pycui_ctx, pycui_value_r)
    return None

def pop_clip(Context ctx):
    """Wrap ``cui_pop_clip``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_pop_clip(pycui_ctx)
    return None

def request_component_focus(Context ctx, id):
    """Request focus for a submitted canvas with component_input enabled. The last request wins at end_frame and expires there. An absent, disabled, or nonparticipating target leaves the current focus unchanged. Removal revokes participating focus; built-in forward-focus behavior is unchanged."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_request_component_focus(pycui_ctx, <uint32_t>id)
    return None

def component_has_input(Context ctx, id):
    """Test eligibility from a completed submission: call after end_frame or before submitting components in the next frame. Includes window, modal and popup exclusion. Unsubmitted host visibility/disabled changes remain host-owned."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef bint pycui_result = cui_component_has_input(pycui_ctx, <uint32_t>id)
    return bool(pycui_result)

def focused_id(Context ctx):
    """Current owner, including built-ins. Ownership alone does not imply eligibility."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef long long pycui_result = cui_focused_id(pycui_ctx)
    return int(pycui_result)

def focus_id(Context ctx, id):
    """Request keyboard focus for any focusable control by id (takes effect when that control is next built; pass 0 to clear focus)."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cui_focus_id(pycui_ctx, <uint32_t>id)
    return None

def window_focused(Context ctx):
    """Wrap ``cui_window_focused``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef bint pycui_result = cui_window_focused(pycui_ctx)
    return bool(pycui_result)

def focus_visible(Context ctx, id):
    """Whether `id` has keyboard focus with its ring showing; for a painter."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef bint pycui_result = cui_focus_visible(pycui_ctx, <uint32_t>id)
    return bool(pycui_result)

def wheel_region(Context ctx, id, rect):
    """Marks the part of a canvas that takes the wheel, for a canvas that zooms, pans or scrolls what it draws the way the built-in charts, graphs and timelines do. Call it from the paint callback; over the rectangle the wheel stops there instead of scrolling an enclosing scroll area or the page. Give it an id of its own, not the canvas's: the region keeps scroll state under that id. A canvas in a disabled scope marks nothing, so the wheel scrolls the page there. Like every hit area, the region is the one painted on the previous frame."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_rect pycui_value_rect
    to_rect(rect, &pycui_value_rect)
    cui_wheel_region(pycui_ctx, <uint32_t>id, pycui_value_rect)
    return None

def wheel_take(Context ctx, id, delta=None):
    """Returns the wheel aimed at a cui_wheel_region id this frame, in lines with +y up as cui_input_scroll gives it, and consumes it, so call it once per frame. Returns false and leaves *delta alone when no wheel came, and in a disabled scope: call it in the scope the canvas was built in."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef cui_vec2 pycui_out_delta
    to_vec2(delta, &pycui_out_delta)
    cdef bint pycui_result = cui_wheel_take(pycui_ctx, <uint32_t>id, &pycui_out_delta)
    return (bool(pycui_result), from_vec2(&pycui_out_delta))

def animate(Context ctx, id, target):
    """Animation helpers. Values move toward target with a spring and request frames while moving. Reduced motion makes them snap."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef double pycui_result = cui_animate(pycui_ctx, <uint32_t>id, <float>target)
    return float(pycui_result)

def animate_spring(Context ctx, id, target, duration, bounce):
    """Wrap ``cui_animate_spring``."""
    cdef cui_ctx *pycui_ctx = ctx._ctx()
    cdef double pycui_result = cui_animate_spring(pycui_ctx, <uint32_t>id, <float>target, <float>duration, <float>bounce)
    return float(pycui_result)
