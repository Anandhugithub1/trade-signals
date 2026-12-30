"""
Tests for check_signals. No network and no Supabase.

Run:  python -m pytest backend/check_signals      (needs pytest and requests)
"""
import importlib.util
import os
import sys
from datetime import datetime, timedelta, timezone
from pathlib import Path
from types import SimpleNamespace
from unittest.mock import MagicMock, patch

import pytest

for _name in ("supabase", "google", "google.oauth2", "google.auth",
              "google.auth.transport", "google.auth.transport.requests"):
    sys.modules.setdefault(_name, MagicMock())
os.environ.setdefault("SUPABASE_URL", "test")
os.environ.setdefault("SUPABASE_SERVICE_ROLE_KEY", "test")

_spec = importlib.util.spec_from_file_location(
    "check_signals_handler", Path(__file__).with_name("handler.py"))
cs = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(cs)

HOUR = cs.HOUR_MS


def _signal(posted_hours_ago: float, limit_hours: float, **changes) -> dict:
    posted = datetime.now(timezone.utc) - timedelta(hours=posted_hours_ago)
    return {
        "id": "1", "pair": "SOLUSDT", "direction": "short", "strategy": "algo2",
        "entry": 100.0, "stop_loss": 104.0, "take_profit": 92.0,
        "timestamp": posted.isoformat(),
        "expires_at": (posted + timedelta(hours=limit_hours)).isoformat(),
        "entry_confirmed": True, **changes,
    }


def _candle(open_ms: int, price: float) -> list:
    return [open_ms, price, price, price, price, 1]


def test_overdue_trade_is_closed_at_the_price_of_its_time_limit():
    """Filled trades that reached their limit crashed the log line, so they
    stayed open for ever and blocked new signals on the pair."""
    signal = _signal(posted_hours_ago=240, limit_hours=144)
    first = (cs.iso_to_ms(signal["timestamp"]) // HOUR + 1) * HOUR
    limit = cs.iso_to_ms(signal["expires_at"])
    # Filled at 100, at 99 when the time runs out, then on to the target.
    candles = [_candle(first, 100.0)] + [
        _candle(t, 99.0 if t < limit else 91.0)
        for t in range(first + HOUR, cs.now_ms(), HOUR)]

    db = MagicMock()
    db.table.return_value.select.return_value.eq.return_value.execute.return_value = (
        SimpleNamespace(data=[signal]))
    with patch.object(cs, "create_client", return_value=db), \
            patch.object(cs, "fetch_candles", return_value=candles), \
            patch.object(cs, "_notify_signal_result"):
        body = cs.handler()["body"]

    assert '"errors": []' in body
    written = db.table.return_value.update.call_args.args[0]
    assert written == {"result": "expired", "entry_confirmed": True, "close_price": 99.0}


class _Exchange:
    """The three candle APIs as they really behave (checked live 2026-12-29):
    each one silently returns less than what was asked for."""

    def __init__(self, only: str):
        self.only = only

    def get(self, url, params, headers, timeout):
        reply = SimpleNamespace(status_code=200, raise_for_status=lambda: None)
        if self.only not in url:
            return SimpleNamespace(status_code=451)
        end = params.get("endTime") or params.get("end") or params["after"]
        start = params.get("startTime") or params.get("start") or 0
        last = (int(end) - 1) // HOUR * HOUR
        hours = [_candle(t, 1.0) for t in
                 range(last, max(start, last - 1439 * HOUR) - 1, -HOUR)]  # newest first
        if "binance" in url:
            hours.reverse()
            body = hours[:min(params["limit"], 1500)]
        elif "bybit" in url:
            body = {"result": {"list": hours[:min(params["limit"], 1000)]}}
        else:
            body = {"data": hours[:min(params["limit"], 300)]}
        reply.json = lambda: body
        return reply


@pytest.mark.parametrize("provider", ["binance", "bybit", "okx"])
def test_candles_cover_the_whole_life_of_a_38_day_trade(provider):
    now = cs.now_ms()
    posted = now - 912 * HOUR
    with patch.object(cs.requests, "get", _Exchange(provider).get):
        times = [int(c[0]) for c in cs.fetch_candles("XRPUSDT", posted)]

    assert times == sorted(set(times))
    assert times[0] <= posted
    assert times[-1] > now - 2 * HOUR


@pytest.mark.parametrize("close, title", [
    (104.0, "SOLUSDT SHORT — Stop Loss Hit"),
    (101.5, "SOLUSDT SHORT — Closed Early"),   # Algo 1 cut a stalled trade
])
def test_push_says_stop_only_when_the_stop_was_hit(close, title):
    db = MagicMock()
    db.table.return_value.select.return_value.eq.return_value.execute.return_value = (
        SimpleNamespace(data=[{"device_token": "t"}]))
    with patch.object(cs, "_fcm_token", return_value=("bearer", "project")), \
            patch.object(cs.requests, "post") as post:
        cs._notify_signal_result(db, _signal(30, 240), "loss", close)

    assert post.call_args.kwargs["json"]["message"]["notification"]["title"] == title
