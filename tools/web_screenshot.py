#!/usr/bin/env python3
"""Opens build/web in a headless browser sized like a phone held landscape,
optionally taps/presses keys, saves a screenshot and prints the console log.
Lets Claude look at UI work before the user tests it on a phone.

    tools/export_web.sh                       # build first
    python3 tools/web_screenshot.py --out reports/shot.png --wait 8
    python3 tools/web_screenshot.py --keys ArrowUp,ArrowUp,z --out reports/after.png
    python3 tools/web_screenshot.py --tap 600,380 --out reports/tap.png   # game pixels (640x480)
    python3 tools/web_screenshot.py --hold ArrowLeft:1.5,ArrowUp:0.5 --out reports/hold.png
    python3 tools/web_screenshot.py --touch 560,352+458,450:1.5 --out reports/fingers.png

--touch puts several fingers down at once (game pixels, joined by "+"), keeps
them there for the given seconds and takes the screenshot while they are down.
It runs after --keys, --hold and --tap.

Needs Playwright plus Chrome/Chromium. Setup (if missing):
    pip install playwright   # then either a system Chrome, or: python3 -m playwright install chromium
If the browser cannot be installed in the session, skip this step and say so in the PR.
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
        ctx = await browser.new_context(viewport={"width": 915, "height": 412}, device_scale_factor=2,
                                        is_mobile=True, has_touch=True)
        page = await ctx.new_page()
        logs = []
        page.on("console", lambda m: logs.append(f"[{m.type}] {m.text}"))
        page.on("pageerror", lambda e: logs.append(f"[pageerror] {e}"))
        await page.goto(f"http://127.0.0.1:{port}/index.html")
        await page.wait_for_timeout(int(args.wait * 1000))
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

        if args.tap and box:
            await page.touchscreen.tap(*to_page(args.tap))
            await page.wait_for_timeout(500)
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
    print("\n".join(logs[-40:]))
    errors = [l for l in logs if l.startswith("[error]") or l.startswith("[pageerror]") or "SCRIPT ERROR" in l]
    return 1 if errors else 0


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", default="reports/web_screenshot.png")
    ap.add_argument("--wait", type=float, default=8.0, help="seconds to wait after load")
    ap.add_argument("--keys", help="comma separated keys, e.g. ArrowUp,z")
    ap.add_argument("--tap", help="x,y in game pixels (640x480)")
    ap.add_argument("--hold", help="keys held one after another, e.g. ArrowLeft:1.5,ArrowUp:0.5 (seconds)")
    ap.add_argument("--touch", help="fingers held together during the screenshot, e.g. 560,352+458,450:1.5")
    try:
        import playwright  # noqa: F401
    except ImportError:
        print("playwright is not installed: pip install playwright")
        return 3
    return asyncio.run(run(ap.parse_args()))


if __name__ == "__main__":
    sys.exit(main())
