"""
algo4 — Selective 1h Squeeze Breakout strategy for crypto (Algo 4).
Ports SelectiveSqueeze1hNoTimeout (top-10 stable pairs backtest winner).

BACKTEST (2y, Top 10 pairs, 4h/1h Binance futures, 2x leverage, after fees):
  Profit:       +66.31% (+663.09 USDT on 1,000 USDT)
  Max Drawdown: 10.73%
  Win Rate:     40.6% (367 trades: 174 Long / 193 Short)
  Profit Factor: 1.43 | SQN: 3.19 | Calmar: 16.42 | p-value: 0.0016
  Profitable in 19 of 24 months (18 of 22 full months).

STRATEGY
  Universe:   Top 10 stable pairs (removes BCH, SOL, AVAX, BTC, ETH)
  4h Regime:  EMA50 > EMA200 (long) / EMA50 < EMA200 (short) and ADX(14) > 20
  1h Trigger: Bollinger Bands (20, 2.0) squeezed inside Keltner Channels (20, 1.5*ATR20)
              for >= 3 of the prior 4 closed 1h bars, then expands/closes outside BB,
              with Wilder RSI(14) in 55..76 (Long) or 24..45 (Short)
              and Volume > 1.4x 20-bar SMA volume.
  Direction:  LONG and SHORT (market/book entry; 0.25% limit tested worse)
  Target:     1:2.14 Risk-to-Reward (+7.5% TP / -3.5% SL coin move; +15% / -7% at 2x)
  Hold:       No 24h timeout (safety expiry 38 days / 912h; exits naturally on TP or SL).
"""

from __future__ import annotations

import time
import uuid
from datetime import datetime, timezone, timedelta
import numpy as np

TP_PCT = 0.075       # +7.5% coin move (+15.0% at 2x)
SL_PCT = 0.035       # -3.5% coin move (-7.0% at 2x)
RR_RATIO = round(TP_PCT / SL_PCT, 2)  # 2.14
MAX_HOLD_HOURS = 912  # 38 days safety TTL (No 24h exit cap)
STRATEGY_TAG = "algo4"

ALGO4_PAIRS = [
    "ADAUSDT", "LINKUSDT", "UNIUSDT", "LTCUSDT", "DOGEUSDT",
    "NEARUSDT", "BNBUSDT", "TRXUSDT", "XRPUSDT", "DOTUSDT",
]

HOUR_MS = 3_600_000
FOUR_H_MS = 4 * HOUR_MS


def _trim_forming_bar(candles: list, interval_ms: int, now_ms: int | None = None) -> list:
    """Drop the trailing candle if it has not finished closing yet."""
    if not candles:
        return candles
    now = now_ms if now_ms is not None else int(time.time() * 1000)
    last_open = int(candles[-1][0])
    if last_open + interval_ms > now:
        return candles[:-1]
    return candles


def _ema_array(values: np.ndarray, period: int) -> np.ndarray:
    k = 2.0 / (period + 1)
    out = np.empty_like(values, dtype=float)
    out[0] = float(values[0])
    for i in range(1, len(values)):
        out[i] = float(values[i]) * k + out[i - 1] * (1.0 - k)
    return out


def _wilder_atr_array(high: np.ndarray, low: np.ndarray, close: np.ndarray, period: int) -> np.ndarray:
    n = len(close)
    atr = np.full(n, np.nan, dtype=float)
    if n <= period:
        return atr
    tr = np.maximum(
        high[1:] - low[1:],
        np.maximum(np.abs(high[1:] - close[:-1]), np.abs(low[1:] - close[:-1])),
    )
    atr[period] = float(np.mean(tr[:period]))
    for i in range(period + 1, n):
        atr[i] = (atr[i - 1] * (period - 1) + tr[i - 1]) / period
    return atr


def _wilder_rsi_last(close: np.ndarray, period: int = 14) -> float:
    if len(close) < period + 1:
        return 50.0
    delta = np.diff(close.astype(float))
    gains = np.where(delta > 0, delta, 0.0)
    losses = np.where(delta < 0, -delta, 0.0)
    avg_g = float(np.mean(gains[:period]))
    avg_l = float(np.mean(losses[:period]))
    for i in range(period, len(delta)):
        avg_g = (avg_g * (period - 1) + float(gains[i])) / period
        avg_l = (avg_l * (period - 1) + float(losses[i])) / period
    if avg_l == 0:
        return 100.0
    return float(100.0 - 100.0 / (1.0 + avg_g / avg_l))


def _wilder_adx_last(high: np.ndarray, low: np.ndarray, close: np.ndarray, period: int = 14) -> float:
    if len(close) < period * 2 + 1:
        return 0.0
    tr = np.maximum(
        high[1:] - low[1:],
        np.maximum(np.abs(high[1:] - close[:-1]), np.abs(low[1:] - close[:-1])),
    )
    up = high[1:] - high[:-1]
    down = low[:-1] - low[1:]
    plus_dm = np.where((up > down) & (up > 0), up, 0.0)
    minus_dm = np.where((down > up) & (down > 0), down, 0.0)

    def _wilder_sum(arr: np.ndarray) -> np.ndarray:
        out = np.zeros(len(arr), dtype=float)
        out[period - 1] = float(np.sum(arr[:period]))
        for i in range(period, len(arr)):
            out[i] = out[i - 1] - out[i - 1] / period + float(arr[i])
        return out

    tr_s = _wilder_sum(tr)
    pdm_s = _wilder_sum(plus_dm)
    mdm_s = _wilder_sum(minus_dm)

    p_di = np.where(tr_s > 0, 100.0 * pdm_s / np.where(tr_s > 0, tr_s, 1.0), 0.0)
    m_di = np.where(tr_s > 0, 100.0 * mdm_s / np.where(tr_s > 0, tr_s, 1.0), 0.0)
    di_sum = p_di + m_di
    dx = np.where(di_sum > 0, 100.0 * np.abs(p_di - m_di) / np.where(di_sum > 0, di_sum, 1.0), 0.0)

    adx_start = period * 2 - 1
    if len(dx) <= adx_start:
        return float(np.mean(dx[period - 1:]))
    adx = float(np.mean(dx[period - 1:adx_start]))
    for i in range(adx_start, len(dx)):
        adx = (adx * (period - 1) + float(dx[i])) / period
    return float(adx)


def analyze_algo4(pair: str, candles_1h: list, candles_4h: list,
                  live_price: float | None = None,
                  now_ms: int | None = None) -> dict | None:
    """
    Evaluate pair for Algo 4 (SelectiveSqueeze1hNoTimeout).
    Requires completed 1h and 4h candles in [open_time_ms, o, h, l, c, v, ...] format.
    """
    if pair not in ALGO4_PAIRS:
        return None

    c1 = _trim_forming_bar(candles_1h or [], HOUR_MS, now_ms)
    c4 = _trim_forming_bar(candles_4h or [], FOUR_H_MS, now_ms)
    if len(c1) < 60 or len(c4) < 210:
        return None

    # ── 4h Macro Trend + ADX Regime Gate ──────────────────────────────────────
    h4 = np.array([float(x[2]) for x in c4], dtype=float)
    l4 = np.array([float(x[3]) for x in c4], dtype=float)
    cl4 = np.array([float(x[4]) for x in c4], dtype=float)

    ema50_4h = float(_ema_array(cl4, 50)[-1])
    ema200_4h = float(_ema_array(cl4, 200)[-1])
    adx_4h = _wilder_adx_last(h4, l4, cl4, 14)

    if adx_4h <= 20.0:
        return None

    # ── 1h Bollinger-inside-Keltner Squeeze Release ──────────────────────────
    h1 = np.array([float(x[2]) for x in c1], dtype=float)
    l1 = np.array([float(x[3]) for x in c1], dtype=float)
    cl1 = np.array([float(x[4]) for x in c1], dtype=float)
    v1 = np.array([float(x[5]) for x in c1], dtype=float)

    ema20_1h = _ema_array(cl1, 20)
    atr20_1h = _wilder_atr_array(h1, l1, cl1, 20)
    rsi_1h = _wilder_rsi_last(cl1, 14)

    n = len(cl1)
    squeeze_flags = []
    bb_upper_last = 0.0
    bb_lower_last = 0.0

    # Evaluate squeeze_on for the last 5 closed 1h bars (4 prior + current)
    for idx in range(n - 5, n):
        win = cl1[idx - 19:idx + 1]
        sma = float(np.mean(win))
        std = float(np.std(win, ddof=1))
        bb_u = sma + 2.0 * std
        bb_l = sma - 2.0 * std
        atr = float(atr20_1h[idx])
        if not np.isfinite(atr) or atr <= 0:
            return None
        kc_u = float(ema20_1h[idx]) + 1.5 * atr
        kc_l = float(ema20_1h[idx]) - 1.5 * atr
        squeeze_flags.append(bool((bb_u < kc_u) and (bb_l > kc_l)))
        if idx == n - 1:
            bb_upper_last = bb_u
            bb_lower_last = bb_l

    prior_squeeze_count = sum(1 for s in squeeze_flags[:-1] if s)
    squeeze_released = (not squeeze_flags[-1]) and (prior_squeeze_count >= 3)
    if not squeeze_released:
        return None

    vol_sma = float(np.mean(v1[-20:]))
    last_vol = float(v1[-1])
    if vol_sma <= 0 or last_vol <= vol_sma * 1.4:
        return None

    last_close = float(cl1[-1])
    vol_ratio = last_vol / vol_sma

    is_long = (
        last_close > bb_upper_last
        and ema50_4h > ema200_4h
        and 55.0 < rsi_1h < 76.0
    )
    is_short = (
        last_close < bb_lower_last
        and ema50_4h < ema200_4h
        and 24.0 < rsi_1h < 45.0
    )

    if not (is_long or is_short):
        return None

    direction = "long" if is_long else "short"
    entry = float(live_price) if live_price else last_close
    if is_long:
        sl = entry * (1.0 - SL_PCT)
        tp = entry * (1.0 + TP_PCT)
    else:
        sl = entry * (1.0 + SL_PCT)
        tp = entry * (1.0 - TP_PCT)

    now = datetime.now(timezone.utc)
    expires = now + timedelta(hours=MAX_HOLD_HOURS)
    rank_score = vol_ratio + (adx_4h / 25.0) + prior_squeeze_count

    return {
        "id": str(uuid.uuid4()),
        "pair": pair,
        "direction": direction,
        "entry": round(entry, 6),
        "stop_loss": round(sl, 6),
        "take_profit": round(tp, 6),
        "confidence": 85,
        "rr_ratio": RR_RATIO,
        "timestamp": now.isoformat(),
        "expires_at": expires.isoformat(),
        "result": "pending",
        "close_price": None,
        "entry_confirmed": False,
        "strategy": STRATEGY_TAG,
        "note": (
            f"Algo 4: 1h Squeeze Release {direction.upper()} (1:{RR_RATIO:.2f}). "
            f"4h EMA50 {'>' if is_long else '<'} EMA200, ADX={adx_4h:.1f}, "
            f"1h RSI={rsi_1h:.1f}, Vol={vol_ratio:.1f}x. "
            f"Market entry @ {entry:.4f}. TP +7.5%, SL -3.5%."
        ),
        "_rank": float(rank_score),
    }
