"""
monthly_summary — rolls closed trades up into one small row per month/market.

WHY THIS EXISTS
Every signals table deletes rows older than 90 days. Without a rollup the
long-run track record is simply lost with them. The app reads its statistics
from here as soon as the single trades of a month are no longer all there.

DESIGN
  • One row per (month, market). 3 markets = 36 rows/year, ~100 bytes each,
    so ~3.6 KB/year. It never needs a TTL of its own.
  • Upsert on the (month, market) primary key, so re-running is safe and the
    current month keeps refreshing until it is complete.
  • Recomputes the last RECOMPUTE_MONTHS months each run, not just the
    current one: a trade opened in March can close in April, and late
    closes must land in the month the trade CLOSED.
  • Only closed trades count. Pending ones are excluded entirely so a
    month's numbers cannot drift as open trades resolve.
  • A trade closed at its time limit counts as won or lost by its profit.
    "Expired" are only the orders that were never filled.
  • by_algo splits a crypto month by strategy tag, for the algo comparison.

IMPORTANT — a finished month starts losing rows 90 days after its first day.
From then on it is never written with fewer trades than it already has, or
every daily run would shrink it. To rebuild a month after deleting bad rows by
hand, delete its monthly_summary row first.

Trigger: daily via GitHub Actions.
"""

import json
import os
from collections import defaultdict
from datetime import datetime, timezone, timedelta

from supabase import create_client, Client

try:
    from dotenv import load_dotenv
    load_dotenv()
except ImportError:
    pass

SUPABASE_URL = os.environ["SUPABASE_URL"]
SUPABASE_SERVICE_KEY = os.environ["SUPABASE_SERVICE_ROLE_KEY"]

# Re-summarise this many months back on every run, so late closes are counted.
RECOMPUTE_MONTHS = 12

# Each market: table, the column holding realised P&L, and its unit.
#   crypto         — no stored P&L column, so it is derived from entry vs close_price
#   crypto_options — pnl_usd is already USD
#   new_shorts     — pnl_pct is already a percentage (replaced "stocks",
#                    deprecated 2026-09-13, see stock_signals.yml)
MARKETS = {
    "crypto": {"table": "trade_signals", "unit": "pct"},
    "crypto_options": {"table": "crypto_option_signals", "unit": "usd"},
    "new_shorts": {"table": "new_listing_shorts", "unit": "pct"},
}


def _parse(ts) -> datetime | None:
    if not ts:
        return None
    try:
        d = datetime.fromisoformat(str(ts).replace("Z", "+00:00"))
    except ValueError:
        return None
    return d if d.tzinfo else d.replace(tzinfo=timezone.utc)


def _month_key(d: datetime) -> str:
    return d.replace(day=1).strftime("%Y-%m-%d")


def trade_pnl(market: str, row: dict) -> float | None:
    """Realised P&L for one closed trade, in that market's natural unit."""
    if market == "crypto_options":
        v = row.get("pnl_usd")
        return float(v) if v is not None else None

    if market == "new_shorts":
        v = row.get("pnl_pct")
        return float(v) if v is not None else None

    # crypto: derive the % move from entry -> close_price, signed by direction.
    entry = row.get("entry") or row.get("entry_price")
    close = row.get("close_price")
    if entry in (None, 0) or close is None:
        return None
    entry, close = float(entry), float(close)
    if entry == 0:
        return None
    move = (close - entry) / entry * 100
    return move if row.get("direction") != "short" else -move


def trade_r(row: dict) -> float | None:
    """Result in R (1R = distance from entry to stop), from the real close
    price: Algo 1 closes a stalled trade before it has lost a full R."""
    pct = trade_pnl("crypto", row)
    stop = row.get("stop_loss")
    if pct is None or stop is None:
        return None
    entry = float(row.get("entry") or row.get("entry_price"))
    risk_pct = abs(entry - float(stop)) / entry * 100
    return pct / risk_pct if risk_pct else None


def outcome(market: str, row: dict) -> str:
    """check_signals marks every crypto trade that reached its time limit as
    expired, also a filled one that was closed there with a profit or a loss.
    The other jobs already store those as win or loss."""
    pnl = trade_pnl(market, row)
    if market == "crypto" and row.get("result") == "expired" and pnl is not None:
        return "win" if pnl > 0 else "loss"
    return row.get("result")


def totals(market: str, trades: list, digits: int = 2) -> dict:
    """A group of closed trades in numbers: a month, or one algo in a month."""
    results = [outcome(market, t) for t in trades]
    pnls = [p for p in (trade_pnl(market, t) for t in trades) if p is not None]
    r_values = [r for r in (trade_r(t) for t in trades) if r is not None]
    return {
        "trades": len(trades),
        "wins": results.count("win"),
        "losses": results.count("loss"),
        "expired": results.count("expired"),
        "pnl": round(sum(pnls), digits),
        "total_r": round(sum(r_values), digits),
        # Profit factor = (total_r + lost_r) / lost_r
        "lost_r": round(-sum(r for r in r_values if r < 0), digits),
        "best": round(max(pnls), 2) if pnls else None,
        "worst": round(min(pnls), 2) if pnls else None,
    }


def summarise(market: str, rows: list, since: datetime) -> list[dict]:
    """Group closed trades into per-month summary rows."""
    buckets: dict[str, list] = defaultdict(list)

    for r in rows:
        result = r.get("result")
        if result == "pending":
            continue          # only closed trades count
        # Bucket by when the trade CLOSED, falling back to its creation time
        # for older rows written before closed_at existed.
        when = _parse(r.get("closed_at")) or _parse(r.get("timestamp"))
        if when is None or when < since:
            continue
        buckets[_month_key(when)].append(r)

    out = []
    for month, trades in buckets.items():
        row = totals(market, trades)
        del row["lost_r"]               # not a column, only stored per algo
        decided = row["wins"] + row["losses"]

        if market == "crypto":
            by_algo = defaultdict(list)
            for t in trades:
                by_algo[t.get("strategy") or "donchian"].append(t)
            # The app adds these up over all months: more digits, so that no cent
            # changes when a month switches from its trades to these numbers.
            row["by_algo"] = {tag: totals(market, ts, digits=4)
                              for tag, ts in by_algo.items()}

        out.append({
            "month": month,
            "market": market,
            **row,
            "win_rate": round(100 * row["wins"] / decided, 1) if decided else None,
            "pnl_unit": MARKETS[market]["unit"],
            "updated_at": datetime.now(timezone.utc).isoformat(),
        })
    return out


def handler(event=None, context=None):
    supabase: Client = create_client(SUPABASE_URL, SUPABASE_SERVICE_KEY)
    now = datetime.now(timezone.utc)
    since = (now - timedelta(days=31 * RECOMPUTE_MONTHS)).replace(
        day=1, hour=0, minute=0, second=0, microsecond=0)

    print(f"\n[monthly_summary] {now:%Y-%m-%d %H:%M UTC}")
    print(f"[monthly_summary] recomputing months from {since:%Y-%m}")

    # Without this the job must not write at all, so let an error stop the run.
    old = supabase.table("monthly_summary").select("*").execute().data
    stored = {(r["month"], r["market"]): r["trades"] for r in old}

    # The totals must not wait for the newest column of schema.sql.
    split = not old or "by_algo" in old[0]
    if not split:
        print("  [WARN] monthly_summary has no by_algo column: the results per algo "
              "are NOT kept. Run the last line of backend/monthly_summary/schema.sql.")

    written = 0
    for market, cfg in MARKETS.items():
        table = cfg["table"]
        try:
            # Newest first: Supabase returns 1000 rows at most, and an old
            # month that is cut short keeps the totals it already has.
            rows = (supabase.table(table).select("*")
                    .gte("timestamp", since.isoformat())
                    .order("timestamp", desc=True).execute()).data or []
        except Exception as exc:
            # A market whose table does not exist yet must not break the rest.
            print(f"  [SKIP] {market:<7} ({table}): {exc}")
            continue

        summaries = summarise(market, rows, since)
        if not summaries:
            print(f"  {market:<7} no closed trades in range")
            continue

        for s in sorted(summaries, key=lambda x: x["month"]):
            had = stored.get((s["month"], market), 0)
            if s["trades"] < had:
                print(f"  {market:<7} {s['month'][:7]}  kept: {had} trades stored, "
                      f"only {s['trades']} left in {table}")
                continue
            if not split:
                s.pop("by_algo", None)
            try:
                supabase.table("monthly_summary").upsert(
                    s, on_conflict="month,market").execute()
                written += 1
                unit = "%" if s["pnl_unit"] == "pct" else "Rs."
                pnl = f"{unit}{s['pnl']}" if unit == "Rs." else f"{s['pnl']}{unit}"
                print(f"  {market:<7} {s['month'][:7]}  "
                      f"trades={s['trades']:<3} W/L={s['wins']}/{s['losses']} "
                      f"win={s['win_rate']}%  pnl={pnl}")
            except Exception as exc:
                print(f"  [DB ERR] {market} {s['month']}: {exc}")

    print(f"\n[monthly_summary] wrote {written} row(s)")
    return {"statusCode": 200, "body": json.dumps({"rows": written})}


if __name__ == "__main__":
    print(json.dumps(json.loads(handler()["body"]), indent=2))
