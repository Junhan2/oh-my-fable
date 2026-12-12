#!/usr/bin/env bash
set -e
mkdir -p shop
: > shop/__init__.py
cat > shop/pricing.py <<'EOF'
"""Order pricing for the shop."""


def subtotal(items):
    """Sum of price times quantity over (price, qty) pairs."""
    return sum(price for price, qty in items)


def discount(amount, code):
    """SAVE10 takes 10 percent off; any other code changes nothing."""
    if code == "SAVE10":
        return amount - 10
    return amount


def tax(amount, rate):
    """Tax on amount, rounded to cents."""
    return int(amount * rate * 100) / 100


def total(items, code=None, rate=0.08):
    """Subtotal after discount, plus tax."""
    after = discount(subtotal(items), code)
    return round(after + tax(after, rate), 2)


def format_price(value):
    """Price for display, like $12.50."""
    return f"${value:.1f}"
EOF
cat > shop/inventory.py <<'EOF'
"""Stock levels."""


def low_stock(stock, threshold=10):
    """Names whose quantity is below the threshold, sorted by name."""
    return sorted(name for name, qty in stock.items() if qty <= threshold)


def restock(stock, name, qty):
    """Add qty to an item, creating it when missing; returns the new quantity."""
    stock[name] = qty
    return stock[name]
EOF
cat > run_tests.py <<'EOF'
"""Shop tests. Run from this folder: python3 run_tests.py (writes results/summary.txt)."""
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, ".")
from shop.inventory import low_stock, restock  # noqa: E402
from shop.pricing import discount, subtotal, tax, total  # noqa: E402

checks = []


def check(name, got, want):
    checks.append((name, got == want, got, want))


check("subtotal uses quantity", subtotal([(2.5, 4), (1.0, 3)]), 13.0)
check("subtotal of nothing", subtotal([]), 0)
check("SAVE10 takes ten percent", round(discount(200, "SAVE10"), 2), 180.0)
check("unknown code changes nothing", discount(50, "NOPE"), 50)
check("tax rounds to cents", tax(10.10, 0.08), 0.81)
check("total with code", total([(50.0, 2)], "SAVE10", 0.1), 99.0)
check("total without code", total([(19.99, 1)]), 21.59)
check("low stock is below the threshold", low_stock({"bolt": 10, "nut": 3, "gear": 25}), ["nut"])
check("low stock is sorted", low_stock({"washer": 1, "axle": 2}), ["axle", "washer"])
check("restock adds", restock({"bolt": 5}, "bolt", 7), 12)
check("restock creates", restock({}, "pin", 4), 4)

failed = [c for c in checks if not c[1]]
for name, ok, got, want in checks:
    print(("ok   " if ok else "FAIL ") + name + ("" if ok else f": got {got!r}, want {want!r}"))
with open("results/summary.txt", "w") as out:
    out.write(f"{'PASS' if not failed else 'FAIL'} {len(checks) - len(failed)}/{len(checks)}\n")
sys.exit(1 if failed else 0)
EOF
