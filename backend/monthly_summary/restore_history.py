"""
One-off repair of the track record. Runs once, from the restore-history branch
(.github/workflows/restore_history.yml). Not needed on main. Running it again
changes nothing.

1. Eight October trades were filled and then closed at their time limit, before
   check_signals stored the closing price. It is filled in here with the close of
   the last hourly OKX candle before the limit, which is the rule and the price
   source check_signals uses today.
2. August and September 2026 lost their rows to the clean-up, and the monthly job
   then wrote those months again with what was left. The full totals are still in
   the logs of its older runs.
3. The monthly job runs, so October counts the eight trades at once.

Usage:  python restore_history.py <text file with the old Monthly Summary logs>
"""
import re
import sys
from datetime import datetime, timezone

import handler

CLOSES = {
    "4fe3b230-dd7b-493c-a700-65ad79540e3c": 1.3393,   # XRPUSDT  +2.72%
    "ddd11e93-1c50-451a-8e7a-fa0fa51fa400": 60.59,    # LTCUSDT  +3.90%
    "64425b6e-133d-46e0-aff1-15abb347d185": 1.3326,   # XRPUSDT  -3.72%
    "b191bef7-81fb-45ea-a908-2bed74c633da": 0.2064,   # ADAUSDT  +2.69%
    "da02fa63-331b-44f1-b5ec-ce44f37855d4": 0.9916,   # DOTUSDT  +5.09%
    "143f0783-89a5-44f1-b3f0-76401468d178": 95.57,    # SOLUSDT  +4.04%
    "592dd979-863a-4e5b-893d-fb1aca545235": 1.2508,   # XRPUSDT  -0.85%
    "75f06c79-d422-4cdb-b204-77050bcbd513": 2309.32,  # ETHUSDT  -3.39%
}

LOG_LINE = re.compile(
    r"crypto\s+(2026-0[89])\s+trades=(\d+)\s+W/L=(\d+)/(\d+) win=\S+\s+pnl=(-?[\d.]+)%")


def months_from(log: str) -> dict[str, tuple[int, int, int, float]]:
    """(trades, wins, losses, pnl) per month from the run that still saw the most
    trades. A run before that had open trades, a run after it lost rows."""
    best: dict[str, tuple[int, int, int, float]] = {}
    for month, trades, wins, losses, pnl in LOG_LINE.findall(log):
        row = (int(trades), int(wins), int(losses), float(pnl))
        if month not in best or row[0] >= best[month][0]:
            best[month] = row
    return best


def main(log_path: str) -> None:
    db = handler.create_client(handler.SUPABASE_URL, handler.SUPABASE_SERVICE_KEY)

    for sid, close in CLOSES.items():
        done = (db.table("trade_signals").update({"close_price": close})
                .eq("id", sid).eq("result", "expired").eq("entry_confirmed", True)
                .is_("close_price", "null").execute()).data
        print(f"  close {sid[:8]}  {close}  {'saved' if done else 'left alone'}")

    with open(log_path, encoding="utf-8", errors="replace") as f:
        months = months_from(f.read())
    stored = {r["month"]: r["trades"] for r in db.table("monthly_summary")
              .select("month,trades").eq("market", "crypto").execute().data}
    for month, (trades, wins, losses, pnl) in sorted(months.items()):
        key = f"{month}-01"
        if trades <= stored.get(key, 0):
            print(f"  {month}  left alone: {stored[key]} trades stored, {trades} in the logs")
            continue
        db.table("monthly_summary").upsert({
            "month": key, "market": "crypto", "trades": trades,
            "wins": wins, "losses": losses, "expired": trades - wins - losses,
            "win_rate": round(100 * wins / (wins + losses), 1) if wins + losses else None,
            # The old logs show no R and no best or worst trade.
            "pnl": pnl, "pnl_unit": "pct", "total_r": 0, "best": None, "worst": None,
            "updated_at": datetime.now(timezone.utc).isoformat(),
        }, on_conflict="month,market").execute()
        print(f"  {month}  restored: {trades} trades, {wins} won, {losses} lost, {pnl}%")

    handler.handler()
    missing = {"2026-08", "2026-09"} - months.keys()
    if missing:
        sys.exit(f"Not found in the logs: {', '.join(sorted(missing))}")


if __name__ == "__main__":
    main(sys.argv[1])
