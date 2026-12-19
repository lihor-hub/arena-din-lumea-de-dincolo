#!/usr/bin/env python3
"""Summarize measured frame intervals and memory from one or more run directories."""

import argparse
import csv
import json
import math
from pathlib import Path
import sys


def events(path):
    for line in path.read_text(errors="replace").splitlines():
        if "ARENA_PERF {" in line:
            yield json.loads(line.split("ARENA_PERF ", 1)[1])


def frame_stats(samples):
    if not samples:
        return [0, "", "", "", "", 0, 0, 0]
    values = sorted(samples)
    return [len(values), *(round(values[math.ceil(q * len(values)) - 1], 3) for q in (.5, .95, .99)),
            round(values[-1], 3), *(sum(value > t for value in values) for t in (50, 100, 250))]


def write_frames(run, records, writer):
    stats = ["n", "p50_ms", "p95_ms", "p99_ms", "worst_ms", "over_50", "over_100", "over_250"]
    metrics = ["game_static_bytes", "chrome_js_heap_bytes", "wasm_heap_capacity_bytes", "video_bytes",
               "nodes", "orphan_nodes", "resources", "draw_calls", "primitives", "pipelines_canvas",
               "pipelines_mesh", "pipelines_surface", "pipelines_draw", "pipelines_specialization"]
    writer.writerow(["run", "source", "stage", *stats, "dispatch_ms", "state_check_ms", "next_post_draw_ms",
                     *metrics])
    for event in records:
        if event["kind"] != "stage":
            continue
        data = event["data"]
        extra = data["details"]
        writer.writerow([run.name, "engine", data["stage"], *frame_stats(data["frames_ms"]),
                         *(extra.get(key, "") for key in ("dispatch_ms", "state_check_ms", "next_post_draw_ms")),
                         *(data["monitors"].get(key, "") for key in metrics)])
    browser = run / "browser.json"
    if browser.exists():
        data = json.loads(browser.read_text())
        starts = {}
        for stamp, kind, stage in data["markers"]:
            if kind == "start":
                starts[stage] = stamp
            if kind == "stage":
                # Attribute at the end of the rAF interval, including the frame that straddles the action.
                samples = [delta for at, delta in data["raf"] if starts[stage] < at <= stamp]
                writer.writerow([run.name, "browser_raf", stage, *frame_stats(samples)])


def process_memory(path, metric):
    timelines = {}
    for line in path.read_text().splitlines():
        row = json.loads(line)
        if not row["processes"] or any(metric not in proc for proc in row["processes"]):
            continue
        grouped = {"tree": sum(proc[metric] for proc in row["processes"])}
        for proc in row["processes"]:
            group = proc["kind"]
            grouped[group] = grouped.get(group, 0) + proc[metric]
        for group, usage in grouped.items():
            timelines.setdefault(group, []).append([row["monotonic_ns"], usage])
    return {group: {"samples": len(series), "first_MiB": round(series[0][1] / 2**20, 1),
                    "max_MiB": round(max(usage for _, usage in series) / 2**20, 1),
                    "last_MiB": round(series[-1][1] / 2**20, 1)}
            for group, series in timelines.items()}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("runs", type=Path, nargs="+")
    args = parser.parse_args()
    for run in args.runs:
        records = list(events(run / "engine.log"))
        with (run / "frames.csv").open("w", newline="") as stream:
            write_frames(run, records, csv.writer(stream))
        summary = {
            "ready": next((event["data"] for event in records if event["kind"] == "ready"), None),
            "done": next((event["data"] for event in records if event["kind"] == "done"), None),
            "spans_ms": next((event["data"] for event in records if event["kind"] == "spans"), {}),
            "failures": [event["data"] for event in records if event["kind"] == "failure"],
            "rss": process_memory(run / "process.jsonl", "rss_bytes"),
            "pss": process_memory(run / "process.jsonl", "pss_bytes"),
        }
        browser = run / "browser.json"
        if browser.exists():
            data = json.loads(browser.read_text())
            summary["long_tasks"] = frame_stats([duration for _, duration, _ in data["longTasks"]])
        (run / "summary.json").write_text(json.dumps(summary, indent=2))
        print(f"{run}: {summary['done'] and summary['done']['ok']}", file=sys.stderr)


if __name__ == "__main__":
    main()
