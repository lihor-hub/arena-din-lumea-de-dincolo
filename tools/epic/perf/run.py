#!/usr/bin/env python3
"""Replay a private project copy on the existing display and export templates."""

import argparse
import functools
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile
import threading
import time

import psutil

HERE = Path(__file__).resolve().parent
REPO = HERE.parents[2]
ROOT = (Path(os.environ.get("XDG_CACHE_HOME", Path.home() / ".cache")) / "arena-dincolo-perf").resolve()
GODOT = os.environ.get("GODOT", "godot")
DEFAULT_TEMPLATES = (Path(os.environ.get("XDG_DATA_HOME", Path.home() / ".local/share")) /
                     "godot/export_templates/4.5.1.stable")
DEFAULT_CHROME = Path.home() / ".cache/ms-playwright/chromium-1259/chrome-linux64/chrome"
ERROR = re.compile(r"(?:SCRIPT ERROR|(?:^|\b)ERROR:|RuntimeError|pageerror|HTTP_FAILURE|REQUEST_FAILURE)", re.M)
SPANS = {
    "campaign.gd": {
        "_ready": "", "_begin": "", "_walk": "note", "_save": "", "_fight": "",
        "_after_duel": "won", "_commit_floor": "site",
    },
    "valley.gd": {"build": "journey", "load_floor": "journey, landing", "unload_floor": ""},
    "regions/region_space.gd": {"build": "data", "restore": "data", "_build_trail": ""},
    "voice.gd": {"_ready": "", "prepare": "words, person, muted"},
    "conversation.gd": {"begin": "world, speaker, site, named_only"},
    "duel.gd": {"_ready": ""},
    "revel.gd": {"_ensure_setup": ""},
    "soundscape.gd": {"_ensure_setup": ""},
}


def environment(work, profile):
    result = dict(os.environ)
    for kind in ("data", "config", "cache"):
        directory = work / profile / kind
        directory.mkdir(parents=True, exist_ok=True)
        result[f"XDG_{kind.upper()}_HOME"] = str(directory)
    return result


def checked(command, env, log, timeout=220):
    with log.open("w") as stream:
        result = subprocess.run(command, env=env, stdout=stream, stderr=subprocess.STDOUT, timeout=timeout)
    if result.returncode or ERROR.search(log.read_text(errors="replace")):
        raise RuntimeError(f"Command failed or logged errors. See {log}")


def wrap(source, name, args, label):
    pattern = rf"^func {name}\(([^\n]*)\) -> (\w+):$"
    match = re.search(pattern, source, re.M)
    if not match:
        raise ValueError(f"Unexpected signature for {label}")
    parameters, result = match.groups()
    inner = f"perf_original{name}" if name.startswith("_") else f"perf_original_{name}"
    if "frame_budget_usec" in parameters:
        args += ", frame_budget_usec"
    call = f"{inner}({args})"
    if label in {
        "campaign.gd:_commit_floor",
        "valley.gd:load_floor",
        "regions/region_space.gd:build",
        "regions/region_space.gd:restore",
    }:
        call = "await " + call
    body = f"\tvar perf_start := Time.get_ticks_usec()\n"
    body += "\t" + (call if result == "void" else f"var perf_result := {call}") + "\n"
    body += f'\tArenaPerf.span("{label}", perf_start)\n'
    if result != "void":
        body += "\treturn perf_result\n"
    return source[:match.start()] + match[0] + "\n" + body + f"\nfunc {inner}({parameters}) -> {result}:" + source[match.end():]


def prepare(args):
    ROOT.mkdir(mode=0o700, exist_ok=True, parents=True)
    work = Path(tempfile.mkdtemp(prefix="arena-perf.", dir=ROOT))
    print(work, flush=True)
    revision = subprocess.check_output(
        ["git", "rev-parse", "--verify", "--end-of-options", f"{args.commit}^{{commit}}"], cwd=REPO, text=True
    ).strip()
    project = work / "godot"
    if args.source:
        source = args.source.resolve()
        if not (source / "project.godot").is_file() or work.is_relative_to(source):
            raise ValueError("Source must be a Godot project directory")
        shutil.copytree(source, project, ignore=shutil.ignore_patterns(".godot"))
        (work / "source.txt").write_text(f"{source}\n")
    else:
        archive_path = work / "baseline.tar"
        with archive_path.open("wb") as stream:
            subprocess.run(["git", "archive", revision, "godot"], cwd=REPO, stdout=stream, check=True)
        subprocess.run(["tar", "-xf", archive_path, "-C", work], check=True)
        archive_path.unlink()
    if (project / ".godot").exists():
        raise RuntimeError("Archive unexpectedly tracks .godot")
    (work / "commit.txt").write_text(revision + "\n")
    install(project, args.skip_voice, args.reuse_trail, args.portal_cycles)
    env = environment(work, "build")
    if args.web:
        templates = Path(env["XDG_DATA_HOME"]) / "godot/export_templates/4.5.1.stable"
        templates.mkdir(parents=True)
        shutil.copyfile(args.templates / "web_nothreads_debug.zip", templates / "web_nothreads_debug.zip")
    checked([GODOT, "--headless", "--path", project, "--editor", "--import"], env, work / "import.log")
    if args.web:
        web = work / "web"
        web.mkdir()
        checked([GODOT, "--headless", "--path", project, "--export-debug", "Web", web / "index.html"],
                env, work / "export.log")
        add_wasm_counter(web / "index.js")


def install(project, skip_voice, reuse_trail, portal_cycles):
    probe = project / "arena_perf"
    probe.mkdir()
    for name in ("route.gd", "beyond.json"):
        shutil.copyfile(HERE / name, probe / name)
    (probe / "config.json").write_text(json.dumps({
        "skip_voice": skip_voice, "reuse_trail": reuse_trail, "portal_cycles": portal_cycles,
    }))

    settings = project / "project.godot"
    source = settings.read_text()
    if "[autoload]" in source:
        raise ValueError("Check existing autoload ordering before installing")
    settings.write_text(source + '\n[autoload]\nArenaPerf="*res://arena_perf/route.gd"\n')
    export = project / "export_presets.cfg"
    export.write_text(export.read_text().replace('sounds/*.bank"', 'sounds/*.bank,arena_perf/*.json"'))
    for file, functions in SPANS.items():
        path = project / file
        source = path.read_text()
        if file == "voice.gd":
            needle = "\tstream=AudioStreamOggVorbis.load_from_buffer(source.get_buffer(int(entry[1])))"
            if source.count(needle) != 1:
                raise ValueError("Voice payload code changed")
            source = source.replace(needle, '''\tif ArenaPerf.options.skip_voice: return
\tvar perf_read := Time.get_ticks_usec()
\tvar perf_payload := source.get_buffer(int(entry[1]))
\tArenaPerf.span("voice.bank_read", perf_read)
\tvar perf_decode := Time.get_ticks_usec()
\tstream=AudioStreamOggVorbis.load_from_buffer(perf_payload)
\tArenaPerf.span("voice.ogg_parse", perf_decode)''')
        if file == "regions/region_space.gd" and reuse_trail:
            needle = "func _build_trail() -> void:"
            if source.count(needle) != 1:
                raise ValueError("Floor trail builder code changed")
            source = source.replace(needle, """func _build_trail() -> void:
	var previous := ArenaPerf.cached_grid(bounds, solids)
	if previous:
		trail = previous
		return
	# A fresh grid keeps the previous grid immutable while it is held by the probe.
	trail = AStarGrid2D.new()
	perf_uncached_trail()
	ArenaPerf.remember_grid(bounds, solids, trail)

func perf_uncached_trail() -> void:""")
        for method, params in functions.items():
            source = wrap(source, method, params, f"{file}:{method}")
        path.write_text(source)


def add_wasm_counter(script):
    # The 4.5.1 single-threaded export keeps the Emscripten heap in a closure.
    source = script.read_text()
    match = re.search(r"HEAPU8\s*=\s*new Uint8Array\(b\)", source)
    if match:
        source = source[:match.end()] + ",globalThis.arenaHeap=()=>HEAPU8.buffer.byteLength" + source[match.end():]
        script.write_text(source)
    else:
        print(f"WASM heap counter unavailable in {script}. Process RSS and game monitors remain enabled.", file=sys.stderr)


def gpu_clients():
    clients = []
    for proc in psutil.process_iter(["name"]):
        try:
            descriptors = list(Path(f"/proc/{proc.pid}/fd").iterdir())
        except OSError:
            continue
        for descriptor in descriptors:
            try:
                device = os.readlink(descriptor)
                if device.startswith("/dev/dri/"):
                    fdinfo = Path(f"/proc/{proc.pid}/fdinfo/{descriptor.name}").read_text()
                    clients.append([proc.pid, proc.info["name"], device,
                                    [line for line in fdinfo.splitlines() if line.startswith("drm-")]])
            except OSError:
                continue
    return clients


def process_sample(root, include_pss):
    paths = [root, *root.children(recursive=True)]
    rows = []
    for proc in paths:
        try:
            rss = proc.memory_info().rss
            cpu = proc.cpu_times()
            cmd = proc.cmdline()
            kind = next((arg.split("=", 1)[1] for arg in cmd if arg.startswith("--type=")), "main")
            row = {"pid": proc.pid, "kind": kind, "name": proc.name(),
                   "rss_bytes": rss, "cpu_sec": cpu.user + cpu.system,
                   "threads": proc.num_threads()}
            if include_pss:
                try:
                    row["pss_bytes"] = proc.memory_full_info().pss
                except (OSError, psutil.Error):
                    pass
            rows.append(row)
        except (OSError, psutil.Error):
            continue
    return rows


def sample_until(find_root, result, stop):
    with (result / "process.jsonl").open("w", buffering=1) as log, (result / "gpu.jsonl").open("w", buffering=1) as gpu:
        next_gpu = 0
        while not stop.is_set():
            now = time.monotonic_ns()
            try:
                root = find_root()
                if root:
                    log.write(json.dumps({"monotonic_ns": now, "processes": process_sample(root, now >= next_gpu)}) + "\n")
            except psutil.Error:
                pass
            if now >= next_gpu:
                gpu.write(json.dumps({"monotonic_ns": now, "clients": gpu_clients()}) + "\n")
                next_gpu = now + 8_000_000_000
            stop.wait(0.75)


class Handler(SimpleHTTPRequestHandler):
    def log_message(self, fmt, *args):
        pass


def web_run(args, env, result, profile):
    from playwright.sync_api import sync_playwright

    with ThreadingHTTPServer(("127.0.0.1", args.port),
                             functools.partial(Handler, directory=args.work / "web")) as server:
        thread = threading.Thread(target=server.serve_forever, daemon=True)
        thread.start()
        try:
            base = f"http://127.0.0.1:{server.server_port}/"
            (result / "origin.txt").write_text(base + "\n")
            headless = args.browser_mode == "egl"
            angle = "gl-egl" if headless else "gl"
            platform = "headless" if headless else "x11"
            with sync_playwright() as pw, (result / "engine.log").open("w", buffering=1) as log:
                context = pw.chromium.launch_persistent_context(
                    str(profile), executable_path=str(args.chrome), headless=headless, env=env,
                    viewport={"width": args.width, "height": args.height},
                    args=["--no-sandbox", "--ignore-gpu-blocklist", "--use-gl=angle", f"--use-angle={angle}",
                          "--disable-background-networking", f"--ozone-platform={platform}"],
                )
                try:
                    page = context.pages[0]
                    page.on("console", lambda msg: log.write(f"{msg.type} {msg.text}\n"))
                    page.on("pageerror", lambda err: log.write(f"pageerror {err}\n"))
                    page.on("requestfailed", lambda req: log.write(f"REQUEST_FAILURE {req.url} {req.failure}\n"))
                    page.on("response", lambda r: log.write(f"HTTP_FAILURE {r.status} {r.url}\n") if r.status >= 400 else None)
                    page.add_init_script("""(() => {
                        const raf = [], longTasks = [];
                        let last;
                        function tick(now) {
                            if (last !== undefined) raf.push([now, now-last]);
                            last = now;
                            requestAnimationFrame(tick);
                        }
                        requestAnimationFrame(tick);
                        new PerformanceObserver(list => {
                            for (const e of list.getEntries()) longTasks.push([e.startTime,e.duration,e.name]);
                        }).observe({type:'longtask',buffered:true});
                        window.arenaBrowser = {raf, longTasks, markers:[], lifecycle:[]};
                        for (const kind of ['visibilitychange','focus','blur','webglcontextlost']) {
                            window.addEventListener(kind, () => {
                                window.arenaBrowser.lifecycle.push([performance.now(),kind,document.visibilityState,document.hasFocus()]);
                            }, true);
                        }
                        const original = console.log;
                        console.log = (...args) => {
                            if (String(args[0]).startsWith('ARENA_PERF ')) {
                                const event = JSON.parse(args[0].slice(11));
                                window.arenaBrowser.markers.push([performance.now(),event.kind,event.data.stage]);
                                if (event.kind === 'ready') window.arenaReady = true;
                                if (event.kind === 'done') window.arenaDone = event.data;
                            }
                            original.apply(console,args);
                        };
                    })();""")
                    cdp = context.browser.new_browser_cdp_session() if context.browser else None
                    if cdp:
                        gpu = cdp.send("SystemInfo.getInfo")["gpu"]
                    else:
                        # Persistent contexts expose only page CDP, so also qualify WebGL via a test context.
                        gpu = {}
                    navigation_started_ns = time.monotonic_ns()
                    page.goto(base, wait_until="domcontentloaded", timeout=60000)
                    page.wait_for_function("window.arenaReady === true", timeout=120000)
                    adapter = page.evaluate("""() => {
                        const canvas = document.querySelector('#canvas');
                        const gl = canvas.getContext('webgl2');
                        const debug = gl?.getExtension('WEBGL_debug_renderer_info');
                        return {renderer: debug && gl.getParameter(debug.UNMASKED_RENDERER_WEBGL),
                                width:canvas.width,height:canvas.height,
                                msaa:gl?.getContextAttributes()?.antialias, visibility:document.visibilityState,
                                focus:document.hasFocus(), userAgent:navigator.userAgent};
                    }""")
                    adapter["navigation_started_ns"] = navigation_started_ns
                    adapter["navigation_to_ready_observed_ms"] = (time.monotonic_ns() - navigation_started_ns) / 1e6
                    adapter["resources"] = page.evaluate("""() => performance.getEntriesByType('resource').map(e => ({
                        name: new URL(e.name).pathname, transferBytes:e.transferSize, bodyBytes:e.encodedBodySize,
                        startMs:e.startTime, durationMs:e.duration
                    }))""")
                    adapter["gpu"] = gpu
                    (result / "adapter.json").write_text(json.dumps(adapter, indent=2))
                    if not adapter["renderer"] or re.search("SwiftShader|llvmpipe|software", adapter["renderer"], re.I):
                        raise RuntimeError(f"Invalid WebGL acceleration {adapter}")
                    if (adapter["width"], adapter["height"], adapter["visibility"]) != (args.width, args.height, "visible"):
                        raise RuntimeError(f"Wrong canvas size or visibility {adapter}")
                    # Actual browser gesture unlocks audio. The first actionable menu click is common to both routes.
                    page.mouse.click(args.width - 12, 12)
                    page.evaluate("window.arenaArmed = true")
                    page.wait_for_function("window.arenaDone !== undefined", timeout=230000)
                    (result / "browser.json").write_text(json.dumps(page.evaluate("window.arenaBrowser")))
                    page.screenshot(path=result / "final.png", timeout=20000)
                finally:
                    context.close()
        finally:
            server.shutdown()


def run(args):
    if not args.work.is_dir() or not args.work.resolve().is_relative_to(ROOT) or not (args.work / "commit.txt").is_file():
        raise ValueError(f"Use a private project prepared under {ROOT}")
    result = args.work / args.label
    result.mkdir()
    env = environment(args.work, f"profile-{args.profile}")
    env["ARENA_PERF_CAPTURE"] = str(result / "final.png")
    profile = args.work / f"profile-{args.profile}" / "chromium"
    own = psutil.Process()
    native_pid = None

    def find_root():
        if args.target == "native":
            return psutil.Process(native_pid) if native_pid else None
        for proc in own.children(recursive=True):
            try:
                if f"--user-data-dir={profile}" in proc.cmdline() and not any(
                        arg.startswith("--type=") for arg in proc.cmdline()):
                    return proc
            except psutil.Error:
                continue
        return None

    import fcntl
    with (ROOT / "gpu.lock").open("a") as lock:
        started_wait = time.monotonic()
        fcntl.flock(lock, fcntl.LOCK_EX)
        (result / "run.json").write_text(json.dumps({"lock_wait_sec": time.monotonic() - started_wait,
            "target": args.target, "profile": args.profile, "width": args.width, "height": args.height,
            "browser_mode": args.browser_mode if args.target == "web" else None,
            "started_monotonic_ns": time.monotonic_ns()}, indent=2))
        (result / "gpu-before.json").write_text(json.dumps(gpu_clients(), indent=2))
        stop = threading.Event()
        sampler = threading.Thread(target=sample_until, args=(find_root, result, stop), daemon=True)
        sampler.start()
        try:
            if args.target == "web":
                web_run(args, env, result, profile)
            else:
                command = [GODOT, "--path", args.work / "godot", "--rendering-method", "forward_plus",
                           "--rendering-driver", "vulkan", "--gpu-index", "0", "--resolution",
                           f"{args.width}x{args.height}", "--single-window"]
                with (result / "engine.log").open("w") as log, subprocess.Popen(
                        command, env=env, stdout=log, stderr=subprocess.STDOUT) as proc:
                    native_pid = proc.pid
                    try:
                        code = proc.wait(timeout=200)
                    except subprocess.TimeoutExpired:
                        proc.kill()
                        raise
                    if code:
                        raise RuntimeError(f"Native exited {code}; see {result / 'engine.log'}")
        finally:
            stop.set()
            sampler.join()
            (result / "gpu-after.json").write_text(json.dumps(gpu_clients(), indent=2))
    content = (result / "engine.log").read_text(errors="replace")
    active = content.split('"kind":"done"', 1)[0]
    if ERROR.search(content[len(active):]):
        print(f"Shutdown diagnostics present in {result / 'engine.log'}")
    if ERROR.search(active):
        raise RuntimeError(f"Runtime errors; see {result / 'engine.log'}")
    events = [json.loads(line.split("ARENA_PERF ", 1)[1]) for line in content.splitlines() if "ARENA_PERF {" in line]
    if args.target == "native":
        ready = next((event["data"] for event in events if event["kind"] == "ready"), {})
        if ready.get("renderer") != "forward_plus" or ready.get("window") != f"({args.width}, {args.height})":
            raise RuntimeError(f"Native renderer or window size did not match request: {ready}")
    if not events or events[-1]["kind"] != "done" or not events[-1]["data"]["ok"]:
        raise RuntimeError(f"Route assertions did not pass; see {result / 'engine.log'}")
    print(result)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    modes = parser.add_subparsers(dest="mode", required=True)
    build = modes.add_parser("prepare")
    build.add_argument("--commit", default="5b51210")
    build.add_argument("--source", type=Path, help="copy an explicit project snapshot instead of the Git archive")
    build.add_argument("--templates", type=Path, default=DEFAULT_TEMPLATES)
    build.add_argument("--web", action="store_true")
    build.add_argument("--skip-voice", action="store_true")
    build.add_argument("--reuse-trail", action="store_true")
    build.add_argument("--portal-cycles", type=int, choices=range(3, 61), default=3, metavar="3–60")
    replay = modes.add_parser("run")
    replay.add_argument("work", type=lambda p: Path(p).resolve())
    replay.add_argument("target", choices=["native", "web"])
    replay.add_argument("label")
    replay.add_argument("--profile", default="default")
    replay.add_argument("--width", type=int, default=1280)
    replay.add_argument("--height", type=int, default=720)
    replay.add_argument("--port", type=int, default=0)
    replay.add_argument("--browser-mode", choices=["egl", "x11"], default="egl")
    replay.add_argument("--chrome", type=Path, default=DEFAULT_CHROME)
    args = parser.parse_args()
    if args.mode == "run":
        for name in [args.label, args.profile]:
            if not re.fullmatch(r"[a-zA-Z0-9][a-zA-Z0-9_.-]*", name):
                parser.error("Use a simple name for label and profile")
    {"prepare": prepare, "run": run}[args.mode](args)


if __name__ == "__main__":
    main()
