#!/usr/bin/env python3
"""Measure public PyPI simple-index endpoints without third-party packages."""

from __future__ import annotations

import argparse
import json
import math
import statistics
import sys
import time
from typing import Dict, List
from urllib.error import HTTPError, URLError
from urllib.request import Request, urlopen


CANDIDATES = [
    ("huawei", "https://repo.huaweicloud.com/repository/pypi/simple"),
    ("ustc", "https://mirrors.ustc.edu.cn/pypi/simple"),
    ("aliyun", "https://mirrors.aliyun.com/pypi/simple"),
    ("tuna", "https://pypi.tuna.tsinghua.edu.cn/simple"),
    ("tencent", "https://mirrors.cloud.tencent.com/pypi/simple"),
    ("pypi", "https://pypi.org/simple"),
]


def measure(url: str, rounds: int, timeout: float) -> Dict[str, object]:
    timings: List[float] = []
    errors: List[str] = []
    endpoint = url.rstrip("/") + "/pip/"
    for _ in range(rounds):
        request = Request(endpoint, headers={"User-Agent": "setup-my-mac/1.0"})
        started = time.monotonic()
        try:
            with urlopen(request, timeout=timeout) as response:
                response.read(128)
                elapsed = time.monotonic() - started
                if response.status == 200:
                    timings.append(elapsed)
                else:
                    errors.append("HTTP %s" % response.status)
        except HTTPError as exc:
            errors.append("HTTP %s" % exc.code)
        except (URLError, TimeoutError, OSError) as exc:
            errors.append(type(exc).__name__)

    success = len(timings)
    result: Dict[str, object] = {
        "url": url,
        "rounds": rounds,
        "success": success,
        "success_rate": success / rounds,
        "median_seconds": statistics.median(timings) if timings else None,
        "min_seconds": min(timings) if timings else None,
        "errors": sorted(set(errors)),
    }
    return result


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--rounds", type=int, default=5, help="samples per mirror (default: 5)")
    parser.add_argument("--timeout", type=float, default=8.0, help="per-request timeout in seconds")
    parser.add_argument("--json", action="store_true", help="emit machine-readable JSON")
    args = parser.parse_args()

    if args.rounds < 1 or args.timeout <= 0:
        parser.error("--rounds must be >= 1 and --timeout must be > 0")

    results = []
    for name, url in CANDIDATES:
        result = measure(url, args.rounds, args.timeout)
        result["name"] = name
        results.append(result)

    minimum_success = max(1, math.ceil(args.rounds * 0.8))
    reliable = [item for item in results if int(item["success"]) >= minimum_success]
    reliable.sort(key=lambda item: (-float(item["success_rate"]), float(item["median_seconds"])))
    selected = reliable[0] if reliable else None

    payload = {"selected": selected, "minimum_success": minimum_success, "candidates": results}
    if args.json:
        print(json.dumps(payload, ensure_ascii=False, indent=2))
    else:
        print("PyPI mirror probe (proxy environment is inherited)")
        print("name      success     median      url")
        for item in results:
            median = "-" if item["median_seconds"] is None else "%.3fs" % item["median_seconds"]
            print("%-9s %s/%s       %-8s  %s" % (item["name"], item["success"], item["rounds"], median, item["url"]))
        if selected:
            print("selected: %s" % selected["url"])
        else:
            print("selected: none; no mirror reached the 80% reliability threshold", file=sys.stderr)

    return 0 if selected else 1


if __name__ == "__main__":
    raise SystemExit(main())
