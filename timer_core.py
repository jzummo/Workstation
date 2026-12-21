from datetime import datetime, timedelta


def add_interval(days, start, end):
    """Add [start, end) (epoch seconds) to per-day totals, splitting at local midnight."""
    cur = start
    while cur < end:
        d = datetime.fromtimestamp(cur)
        midnight = datetime.combine(d.date() + timedelta(days=1), datetime.min.time()).timestamp()
        seg_end = min(end, midnight)
        key = d.date().isoformat()
        days[key] = round(days.get(key, 0) + (seg_end - cur), 1)
        cur = seg_end
