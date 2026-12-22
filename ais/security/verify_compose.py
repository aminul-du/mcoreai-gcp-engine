#!/usr/bin/env python3
"""Check the rendered Compose engine without printing config or credentials."""

import json
import sys


def violations(config: dict) -> list[str]:
    engine = config.get("services", {}).get("engine")
    if not isinstance(engine, dict):
        return ["engine service is missing"]

    checks = {
        "engine root filesystem must be read-only": engine.get("read_only") is True,
        "engine must drop all Linux capabilities": "ALL" in engine.get("cap_drop", []),
        "engine must not add Linux capabilities": not engine.get("cap_add"),
        "engine must not be privileged": not engine.get("privileged"),
        "engine must disable new privileges": any(
            opt in ("no-new-privileges:true", "no-new-privileges=true", "no-new-privileges")
            for opt in engine.get("security_opt", [])
        ),
        "engine must not share host process, IPC or network namespaces": all(
            engine.get(key) != "host" for key in ("pid", "ipc", "network_mode")
        ),
        "engine published ports must bind to loopback": all(
            isinstance(port, dict) and port.get("host_ip") in ("127.0.0.1", "::1")
            for port in engine.get("ports", [])
        ),
        "engine must not mount host paths or sockets": all(
            isinstance(volume, dict) and volume.get("type") == "volume"
            for volume in engine.get("volumes", [])
        ),
    }
    return [message for message, passed in checks.items() if not passed]


if __name__ == "__main__":
    try:
        config = json.load(sys.stdin)
        if not isinstance(config, dict):
            raise ValueError
        errors = violations(config)
    except (ValueError, TypeError, AttributeError):
        print("FAIL: invalid rendered Compose JSON", file=sys.stderr)
        sys.exit(2)

    for error in errors:
        print(f"FAIL: {error}", file=sys.stderr)
    if not errors:
        print("PASS: engine Compose security baseline")
    sys.exit(bool(errors))
