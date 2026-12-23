#!/usr/bin/env python3
"""Read the booted and staged deployments from rpm-ostree status JSON."""
from __future__ import annotations

import json
import sys
from pathlib import Path
from typing import Any


def deployment_reference(deployment: dict[str, Any]) -> str:
    return str(
        deployment.get("origin")
        or deployment.get("container-image-reference")
        or deployment.get("id")
        or ""
    )


def parse_status(document: dict[str, Any]) -> tuple[str, str]:
    deployments = document.get("deployments")
    if not isinstance(deployments, list):
        raise ValueError("missing deployments array")

    booted = next(
        (item for item in deployments if isinstance(item, dict) and item.get("booted") is True),
        None,
    )
    if booted is None:
        raise ValueError("no booted deployment")

    staged = next(
        (item for item in deployments if isinstance(item, dict) and item.get("staged") is True),
        None,
    )
    booted_reference = deployment_reference(booted)
    if not booted_reference:
        raise ValueError("booted deployment has no origin/reference")

    staged_reference = deployment_reference(staged) if staged else "-"
    return booted_reference, staged_reference or "staged"


def main() -> int:
    try:
        path = Path(sys.argv[1]) if len(sys.argv) > 1 else None
        raw = path.read_text(encoding="utf-8") if path else sys.stdin.read()
        booted, staged = parse_status(json.loads(raw))
    except (OSError, json.JSONDecodeError, ValueError, IndexError) as error:
        print(f"installer-state: {error}", file=sys.stderr)
        return 1
    print(f"{booted}\t{staged}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
