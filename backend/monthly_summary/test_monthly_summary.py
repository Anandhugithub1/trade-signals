"""
Tests for monthly_summary. No network and no Supabase.

Run:  python -m pytest backend/monthly_summary      (needs pytest)
"""
import importlib.util
import os
import sys
from datetime import datetime, timezone
from pathlib import Path
from types import SimpleNamespace
from unittest.mock import MagicMock, patch

import pytest

sys.modules.setdefault("supabase", MagicMock())
os.environ.setdefault("SUPABASE_URL", "test")
os.environ.setdefault("SUPABASE_SERVICE_ROLE_KEY", "test")

_spec = importlib.util.spec_from_file_location(
    "monthly_summary_handler", Path(__file__).with_name("handler.py"))
ms = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(ms)


class _Db:
    """Just enough of the Supabase client: fixed rows, recorded upserts."""

    def __init__(self, tables: dict):
        self.tables, self.written = tables, []

    def table(self, name):
        query = MagicMock()
        for step in (query.select, query.gte, query.order):
            step.return_value = query
        query.execute.return_value = SimpleNamespace(data=self.tables.get(name, []))
        query.upsert.side_effect = lambda row, on_conflict: (
            self.written.append(row) or query)
        return query


def _trade(day: datetime, close: float = 109.0, result: str = "win",
           strategy: str = "donchian") -> dict:
    return {"timestamp": day.isoformat(), "result": result, "direction": "long",
            "strategy": strategy,
            "entry": 100.0, "stop_loss": 95.5, "take_profit": 109.0,
            "close_price": close}


def test_a_month_that_is_losing_rows_keeps_its_totals():
    """The signals tables drop old rows, and every daily run used to write the
    month again with whatever was left."""
    now = datetime.now(timezone.utc)
    this_month = now.replace(day=1, hour=0)
    old_month = this_month.replace(year=this_month.year - 1)
    old_key, this_key = old_month.strftime("%Y-%m-%d"), this_month.strftime("%Y-%m-%d")
    db = _Db({
        "monthly_summary": [
            {"month": old_key, "market": "crypto", "trades": 38, "by_algo": None},
            {"month": this_key, "market": "crypto", "trades": 1, "by_algo": None},
        ],
        "trade_signals": [_trade(old_month), _trade(this_month), _trade(this_month)],
    })

    with patch.object(ms, "create_client", return_value=db):
        ms.handler()

    # The old month stays at 38; the current one still picks up a new close.
    assert [(r["month"], r["trades"]) for r in db.written] == [(this_key, 2)]
    assert "by_algo" in db.written[0]


def test_results_are_split_per_algo():
    """The app compares the algos from this once the trades are deleted."""
    now = datetime.now(timezone.utc)
    rows = [_trade(now), _trade(now, 95.5, "loss"), _trade(now, 98.65, "loss"),
            _trade(now, 109.0, "win", "algo4"), _trade(now, None, "expired", "algo4")]
    [month] = ms.summarise("crypto", rows, now.replace(day=1, hour=0))

    algo1, algo4 = month["by_algo"]["donchian"], month["by_algo"]["algo4"]
    assert (algo1["trades"], algo1["wins"], algo1["losses"], algo1["expired"]) == (3, 1, 2, 0)
    assert (algo1["pnl"], algo1["total_r"], algo1["lost_r"]) == (3.15, 0.7, 1.3)
    assert (algo4["trades"], algo4["wins"], algo4["expired"], algo4["lost_r"]) == (2, 1, 1, 0)
    for number in ("trades", "wins", "losses", "expired", "pnl", "total_r"):
        assert month[number] == pytest.approx(algo1[number] + algo4[number])


def test_totals_are_stored_even_without_the_newest_column():
    now = datetime.now(timezone.utc)
    db = _Db({"monthly_summary": [{"month": "2026-06-01", "market": "crypto", "trades": 6}],
              "trade_signals": [_trade(now)]})
    with patch.object(ms, "create_client", return_value=db):
        ms.handler()
    assert [r["trades"] for r in db.written] == [1]
    assert "by_algo" not in db.written[0]


def test_a_trade_closed_at_its_time_limit_counts_by_its_profit():
    now = datetime.now(timezone.utc)
    rows = [_trade(now, close, "expired") for close in (103.0, 99.0, 100.0, None)]
    [month] = ms.summarise("crypto", rows, now.replace(day=1, hour=0))
    assert (month["trades"], month["wins"], month["losses"], month["expired"]) == (4, 1, 2, 1)
    assert month["win_rate"] == 33.3

    # An option that never filled is stored with 0.0, that is not a loss.
    [month] = ms.summarise("crypto_options", [
        {"timestamp": now.isoformat(), "result": "expired", "pnl_usd": 0.0}],
        now.replace(day=1, hour=0))
    assert (month["losses"], month["expired"]) == (0, 1)


@pytest.mark.parametrize("result, close, r", [
    ("win", 109.0, 2.0),
    ("loss", 95.5, -1.0),
    ("loss", 98.65, -0.3),      # stalled trade closed early, not a full stop
    ("expired", 102.25, 0.5),
    ("expired", None, None),    # never filled
])
def test_r_comes_from_the_real_close_price(result, close, r):
    trade = _trade(datetime.now(timezone.utc), close, result)
    assert ms.trade_r(trade) == (None if r is None else pytest.approx(r))


def test_r_of_a_short_has_the_right_sign():
    short = {"direction": "short", "entry": 100, "stop_loss": 104, "close_price": 92}
    assert ms.trade_r(short) == pytest.approx(2.0)
