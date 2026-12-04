#!/usr/bin/env python3
"""Opens build/web in a headless browser sized like a phone held landscape,
optionally taps/presses keys, saves a screenshot and prints the console log.
Lets Claude look at UI work before the user tests it on a phone.

    tools/export_web.sh                       # build first
    python3 tools/web_screenshot.py --out reports/shot.png --wait 8
    python3 tools/web_screenshot.py --keys ArrowUp,ArrowUp,z --out reports/after.png
    python3 tools/web_screenshot.py --tap 600,380 --out reports/tap.png   # game pixels (640x480)
    python3 tools/web_screenshot.py --tap 300,200 --tap 134,246:1.5 --tap 300,200 --out reports/taps.png
    python3 tools/web_screenshot.py --hold ArrowLeft:1.5,ArrowUp:0.5 --out reports/hold.png
    python3 tools/web_screenshot.py --touch 560,352+458,450:1.5 --out reports/fingers.png
    python3 tools/web_screenshot.py --audio --tap 300,200 --out reports/audio.png
    python3 tools/web_screenshot.py --locale tr-TR --out reports/turkish_phone.png

--tap can be given several times; the taps run in order, each followed by a
wait (":seconds", default 0.5).
--locale sets the browser's language, as a phone's language setting does.
--touch puts several fingers down at once (game pixels, joined by "+"), keeps
them there for the given seconds and takes the screenshot while they are down.
Input runs in this order: --keys, --hold, --tap, --touch.
--audio plays the phone rule "no sound before the first touch" inside the page
(headless Chrome itself never locks sound) and prints the audio state before
any input and after all of it: "suspended" means sound is still locked,
"running" means unlocked.

Needs Playwright plus Chrome/Chromium. In the cloud image Chromium is ready and
only the Python package is missing (decision 0004); install the version of the
Node Playwright, and do not run "playwright install":
    python3 -m pip install "playwright==$(node -p "require('playwright/package.json').version")"
If the browser cannot be started in the session, skip this step and say so in the PR.
"""
import argparse
import asyncio
import functools
import http.server
import shutil
import sys
import threading
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

# --audio: headless Chrome never locks sound, whatever --autoplay-policy says, so
# this script plays the phone rule inside the page before the page's own
# scripts run. An audio context starts suspended, and resume() works only after
# the first touch, click or key press. Every state goes to the console.
# The rule watches real input events rather than navigator.userActivation,
# because Playwright's own page.evaluate() counts as a user gesture.
AUDIO_PROBE = """
(() => {
  let touched = false;
  for (const type of ["keydown", "mousedown", "pointerup", "touchend"]) {
    window.addEventListener(type, () => { touched = true; }, {capture: true});
  }
  for (const name of ["AudioContext", "webkitAudioContext"]) {
    const Base = window[name];
    if (!Base) continue;
    window[name] = class extends Base {
      constructor(...args) {
        super(...args);
        const report = () => console.log("[audio] " + this.state);
        this.addEventListener("statechange", report);
        if (touched) report(); else super.suspend().then(report);
      }
      resume() {
        return touched ? super.resume() : new Promise(() => {});
      }
    };
  }
})();
"""


def audio_state(logs: list) -> str:
    """The last audio state the page logged, or "none" if it made no audio context."""
    states = [line.rsplit(" ", 1)[1] for line in logs if line.startswith("[log] [audio] ")]
    return states[-1] if states else "none"


def serve(directory: Path) -> int:
    class QuietHandler(http.server.SimpleHTTPRequestHandler):
        def log_message(self, *args):
            pass

    handler = functools.partial(QuietHandler, directory=str(directory))
    httpd = http.server.ThreadingHTTPServer(("127.0.0.1", 0), handler)
    threading.Thread(target=httpd.serve_forever, daemon=True).start()
    return httpd.server_address[1]


async def run(args) -> int:
    from playwright.async_api import async_playwright

    web = ROOT / "build" / "web"
    if not (web / "index.html").exists():
        print("build/web/index.html not found; run tools/export_web.sh first")
        return 2
    port = serve(web)
    chrome = next((p for p in ("google-chrome", "chromium", "chromium-browser") if shutil.which(p)), None)
    launch = {"args": ["--use-angle=swiftshader", "--enable-unsafe-swiftshader", "--ignore-gpu-blocklist"]}
    if chrome:
        launch["executable_path"] = shutil.which(chrome)
    async with async_playwright() as p:
        browser = await p.chromium.launch(**launch)
        # 915x412 CSS px ~ a typical Android phone in landscape.
        options = {"locale": args.locale} if args.locale else {}
        ctx = await browser.new_context(viewport={"width": 915, "height": 412}, device_scale_factor=2,
                                        is_mobile=True, has_touch=True, **options)
        if args.audio:
            await ctx.add_init_script(AUDIO_PROBE)
        page = await ctx.new_page()
        logs = []
        page.on("console", lambda m: logs.append(f"[{m.type}] {m.text}"))
        page.on("pageerror", lambda e: logs.append(f"[pageerror] {e}"))
        await page.goto(f"http://127.0.0.1:{port}/index.html")
        await page.wait_for_timeout(int(args.wait * 1000))
        audio_before = audio_state(logs)
        canvas = await page.query_selector("canvas")
        box = await canvas.bounding_box() if canvas else None
        for key in filter(None, (args.keys or "").split(",")):
            await page.keyboard.press(key)
            await page.wait_for_timeout(250)
        for item in filter(None, (args.hold or "").split(",")):
            key, _, seconds = item.partition(":")
            await page.keyboard.down(key)
            await page.wait_for_timeout(int(float(seconds or "1") * 1000))
            await page.keyboard.up(key)
        def to_page(point: str):
            # 640x480 game coordinates -> page coordinates (4:3, letterboxed).
            gx, gy = (float(v) for v in point.split(","))
            scale = min(box["width"] / 640, box["height"] / 480)
            ox = box["x"] + (box["width"] - 640 * scale) / 2
            oy = box["y"] + (box["height"] - 480 * scale) / 2
            return ox + gx * scale, oy + gy * scale

        taps = (args.tap or []) if box else []
        for item in taps:
            point, _, seconds = item.partition(":")
            await page.touchscreen.tap(*to_page(point))
            await page.wait_for_timeout(int(float(seconds or "0.5") * 1000))
        out = ROOT / args.out
        out.parent.mkdir(parents=True, exist_ok=True)
        if args.touch and box:
            spec, _, seconds = args.touch.partition(":")
            fingers = []
            for i, point in enumerate(spec.split("+")):
                x, y = to_page(point)
                fingers.append({"x": x, "y": y, "id": i})
            cdp = await ctx.new_cdp_session(page)
            await cdp.send("Input.dispatchTouchEvent", {"type": "touchStart", "touchPoints": fingers})
            await page.wait_for_timeout(int(float(seconds or "1") * 1000))
            await page.screenshot(path=str(out))  # while the fingers are still down
            await cdp.send("Input.dispatchTouchEvent", {"type": "touchEnd", "touchPoints": []})
            await page.wait_for_timeout(300)
        else:
            await page.screenshot(path=str(out))
        await browser.close()
    print(f"screenshot: {out.relative_to(ROOT)}")
    if args.audio:
        print(f"audio: before input {audio_before} -> after input {audio_state(logs)}")
    print("\n".join(logs[-40:]))
    errors = [l for l in logs if l.startswith("[error]") or l.startswith("[pageerror]") or "SCRIPT ERROR" in l]
    return 1 if errors else 0


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", default="reports/web_screenshot.png")
    ap.add_argument("--wait", type=float, default=8.0, help="seconds to wait after load")
    ap.add_argument("--keys", help="comma separated keys, e.g. ArrowUp,z")
    ap.add_argument("--tap", action="append",
                    help="x,y in game pixels (640x480), optionally :seconds to wait after it (default 0.5); "
                         "repeat for several taps in order")
    ap.add_argument("--hold", help="keys held one after another, e.g. ArrowLeft:1.5,ArrowUp:0.5 (seconds)")
    ap.add_argument("--touch", help="fingers held together during the screenshot, e.g. 560,352+458,450:1.5")
    ap.add_argument("--audio", action="store_true",
                    help="phone sound rule; print the audio state before and after the input")
    ap.add_argument("--locale", help="browser language, e.g. tr-TR (default: the browser's own)")
    try:
        import playwright  # noqa: F401
    except ImportError:
        print("playwright is not installed; see the setup note at the top of this file")
        return 3
    return asyncio.run(run(ap.parse_args()))


if __name__ == "__main__":
    sys.exit(main())
