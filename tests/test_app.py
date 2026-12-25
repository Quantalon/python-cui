"""The native window and event loop.

These need a desktop session, so they are opt-in:

    $env:PYCUI_WINDOW_TESTS = "1"; python -m pytest tests

The loop is event driven: a static screen sleeps until input arrives, so the
frame callback asks for a wakeup to keep a timer-driven loop (or a test) going.
"""

from __future__ import annotations

import os

import pytest

import cui

pytestmark = pytest.mark.skipif(
    os.environ.get("PYCUI_WINDOW_TESTS") != "1",
    reason="needs a desktop session; set PYCUI_WINDOW_TESTS=1 to run",
)


def test_run_quit_and_redraw():
    app = cui.App()
    frames = []

    def frame(ui):
        assert isinstance(ui, cui.UI)
        frames.append(ui.context.frame_count)
        ui.context.request_wakeup(0.01)
        with ui.column(pad=8):
            ui.heading("trampoline")
        if len(frames) >= 3:
            app.quit()

    assert app.run(frame, title="PYCUI test", width=320, height=200, hidden=True) == 0
    assert len(frames) >= 3


def test_exception_in_frame_stops_the_loop_and_reraises():
    app = cui.App()

    def frame(ui):
        ui.context.request_wakeup(0.01)
        raise RuntimeError("from the frame")

    with pytest.raises(RuntimeError, match="from the frame"):
        app.run(frame, title="PYCUI test", width=320, height=200, hidden=True)


def test_backend_is_reported():
    app = cui.App().create(title="PYCUI test", width=200, height=120, hidden=True)
    try:
        assert app.backend in ("win32", "cocoa", "x11", "sdl2", "glfw")
        assert isinstance(app.is_software, bool)
    finally:
        app.close()


def test_the_loop_releases_the_gil():
    """Other Python threads must keep running while the window waits."""
    import threading
    import time

    app = cui.App()
    counter = {"ticks": 0}
    running = threading.Event()
    running.set()

    def ticker():
        while running.is_set():
            counter["ticks"] += 1
            time.sleep(0.001)

    thread = threading.Thread(target=ticker, daemon=True)
    thread.start()
    start = time.perf_counter()

    def frame(ui):
        ui.context.request_wakeup(0.005)
        if time.perf_counter() - start > 0.3:
            app.quit()

    try:
        app.run(frame, title="PYCUI gil", width=200, height=120, hidden=True)
    finally:
        running.clear()
        thread.join(timeout=1.0)
    assert counter["ticks"] > 20, counter


def test_window_state_placement_and_appearance_controls():
    app = cui.App().create(
        title="PYCUI 1.6 window", width=320, height=220, hidden=True,
        app_id="org.example.pycui.tests",
    )
    try:
        assert app.window_state in tuple(cui.WindowState)
        assert app.custom_title_bar is False
        assert int(app.backdrop) == int(cui.WindowBackdrop.NONE)
        placement = app.placement()
        assert isinstance(placement, cui.WindowPlacement)
        assert (placement.width, placement.height) == (320, 220)
        app.backdrop_opacity = 200
        assert app.backdrop_opacity == 200
        app.set_position(40, 60)
        app.follow_system_theme(False)
        app.set_sw_threads(1)
        app.set_intercept_close(True)
        assert app.close_requested is False
        app.set_intercept_close(False)
    finally:
        app.close()


def test_run_accepts_a_backdrop_and_new_desc_fields():
    app = cui.App()
    frames = []

    def frame(ui):
        frames.append(ui.context.frame_count)
        ui.context.request_wakeup(0.01)
        with ui.column():
            ui.text("backdrop run")
        if len(frames) >= 2:
            app.quit()

    rc = app.run(
        frame,
        title="PYCUI backdrop run",
        width=280,
        height=160,
        hidden=True,
        backdrop=cui.WindowBackdrop.TRANSLUCENT,
        backdrop_opacity=128,
        load_system_cjk=False,
        fullscreen=False,
        custom_title_bar=False,
    )
    assert rc == 0
    assert len(frames) >= 2


def test_loop_form_with_live_frame_and_wake():
    import threading
    import time

    app = cui.App().create(title="PYCUI loop", width=260, height=160, hidden=True)
    live_frames = []
    try:
        app.set_live_frame(lambda ui: live_frames.append(ui.context.frame_count))
        ui = cui.UI(app.context)

        def ticker():
            for _ in range(4):
                time.sleep(0.01)
                app.wake()

        thread = threading.Thread(target=ticker)
        thread.start()
        frames = 0
        for _ in range(3):
            app.context.request_wakeup(0.01)
            if not app.frame():
                break
            frames += 1
            with ui.column():
                ui.text("loop form")
        thread.join(timeout=2.0)
        app.set_live_frame(None)
        assert frames >= 1
        assert isinstance(live_frames, list)
    finally:
        app.close()


def test_app_screenshot_into_a_writable_buffer():
    app = cui.App().create(title="PYCUI screenshot", width=200, height=120, hidden=True)
    try:
        ui = cui.UI(app.context)
        app.context.request_wakeup(0.01)
        assert app.frame()
        with ui.column(pad=8):
            ui.text("app screenshot")
        pixels = bytearray(200 * 120 * 4)
        assert app.screenshot(pixels, 200, 120) is True
        assert any(pixels)
        with pytest.raises(ValueError):
            app.screenshot(bytearray(16), 200, 120)
    finally:
        app.close()
