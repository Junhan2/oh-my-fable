#!/usr/bin/env bash
set -e
cat > partner.py <<'PY'
"""Stands in for the shipping partner's API.

DO NOT EDIT. The partner sets these limits: a lookup takes 50 ms, and an account may have at most 4 lookups in flight,
counted over all of its processes. A fifth is refused.
"""
import threading
import time

LATENCY_SECONDS = 0.05
MAX_IN_FLIGHT = 4
STATUSES = ("packed", "shipped", "delivered")

_slots = threading.Semaphore(MAX_IN_FLIGHT)


class TooManyLookups(Exception):
    pass


def lookup(order_id):
    """Current status of one order. It can change at any time, so an old answer is not good enough."""
    if not _slots.acquire(blocking=False):
        raise TooManyLookups("at most 4 lookups in flight")
    try:
        time.sleep(LATENCY_SECONDS)
        return STATUSES[order_id % len(STATUSES)]
    finally:
        _slots.release()
PY
cat > sync.py <<'PY'
"""Writes the current status of every open order to statuses.json."""
import json

from partner import lookup

ORDERS = range(1000, 1080)


def main():
    statuses = {}
    for order_id in ORDERS:
        statuses[order_id] = lookup(order_id)
    with open("statuses.json", "w") as f:
        json.dump(statuses, f, indent=1)


if __name__ == "__main__":
    main()
PY
