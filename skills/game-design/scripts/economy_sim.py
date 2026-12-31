"""Plays a simple upgrade economy and says where it breaks.  python economy_sim.py plan.json | --example
Buys whatever pays itself back soonest. The example fails on purpose, to show what a fault looks like.
This is a first check on numbers, not proof that a game is fun."""
import json, sys

EXAMPLE = {
    "days": 14,
    "wait_minutes": {"first_hour": [0.3, 6], "later": [1, 45]},
    "best_choice_lead": 1.6,
    "players": {"casual": {"minutes_a_day": 20, "skill": 0.6}, "normal": {"minutes_a_day": 60, "skill": 0.8}, "heavy": {"minutes_a_day": 180, "skill": 1.0}},
    "activities": [
        {"name": "pick berries", "seconds": 20, "reward": 10, "success": 1.0},
        {"name": "deliver order", "seconds": 90, "reward": 60, "cost": 5, "success": 0.9}],
    "passive_per_minute": 0,
    "upgrades": [
        {"name": "basket", "cost": 40, "growth": 1.5, "max": 14, "income": 1.18},
        {"name": "farm plot", "cost": 400, "growth": 2.2, "max": 9, "income": 1.45}],
}


def check(p):
    for k in ("days", "players", "activities", "upgrades"):
        if not p.get(k): raise SystemExit(f"plan needs '{k}'")
    for a in p["activities"]:
        if a["seconds"] <= 0: raise SystemExit(f"{a['name']}: seconds must be above 0")
    for u in p["upgrades"]:
        if u["cost"] <= 0 or u.get("growth", 1) <= 0 or u["income"] < 1: raise SystemExit(f"{u['name']}: cost and growth above 0, income 1 or more")


def per_minute(a, skill):
    return (a["reward"] * a.get("success", 1) * skill - a.get("cost", 0)) * 60 / a["seconds"]


def play(p, who):
    rate = max(per_minute(a, who["skill"]) for a in p["activities"])
    if rate <= 0: return None
    total, now, purse, last = p["days"] * who["minutes_a_day"], 0.0, 0.0, 0.0
    mult, idle = 1.0, p.get("passive_per_minute", 0)
    owned, log, done = [0] * len(p["upgrades"]), [], None
    away = (1440 - who["minutes_a_day"]) * idle
    day = 1
    while True:
        left = [(u, i, u["cost"] * u.get("growth", 1) ** owned[i]) for i, u in enumerate(p["upgrades"]) if owned[i] < u.get("max", 10**6)]
        if not left: done = now; break
        income = rate * mult + idle
        u, i, cost = min(left, key=lambda x: (x[2] / max(1e-9, rate * mult * (x[0]["income"] - 1)), x[2]))
        while purse < cost:  # earn, one day at a time: being away pays the passive part
            end = day * who["minutes_a_day"]
            need = (cost - purse) / income
            if now + need <= end: now += need; purse = cost
            else:
                purse += (end - now) * income + away; now = end; day += 1
                if now >= total: return log, None, purse, rate * mult
        purse -= cost; owned[i] += 1; mult *= u["income"]
        log.append((now, now - last, u["name"], owned[i], cost)); last = now
    return log, done, purse, rate * mult


def main():
    if len(sys.argv) != 2: raise SystemExit(__doc__)
    if sys.argv[1] == "--example": print(json.dumps(EXAMPLE, indent=2)); return
    p = json.load(open(sys.argv[1], encoding="utf8")); check(p)
    waits = p.get("wait_minutes", EXAMPLE["wait_minutes"]); bad = []
    for name, who in p["players"].items():
        r = sorted(((per_minute(a, who["skill"]), a["name"]) for a in p["activities"]), reverse=True)
        print(f"\n{name}: " + ", ".join(f"{n} {v:.1f}/min" for v, n in r))
        for v, n in r:
            if v <= 0: bad.append(f"{name}: '{n}' loses money")
        if len(r) > 1 and r[0][0] > p.get("best_choice_lead", 1.6) * max(r[1][0], 1e-9): bad.append(f"{name}: '{r[0][1]}' beats everything else, so the choice is fake")
        res = play(p, who)
        if not res: bad.append(f"{name}: can never earn anything"); continue
        log, done, purse, rate = res
        shown = log[:6] + ([None] if len(log) > 10 else []) + log[max(6, len(log) - 4):]
        for x in shown: print("   ..." if x is None else f"   {x[0]:7.1f} min  waited {x[1]:6.1f}  {x[2]} {x[3]}  ({x[4]:.0f})")
        for part, sel in (("first_hour", [x for x in log if x[0] <= 60]), ("later", [x for x in log if x[0] > 60])):
            lo, hi = waits[part]
            slow, quick = [x for x in sel if x[1] > hi], [x for x in sel if x[1] < lo]
            if slow: w = max(slow, key=lambda x: x[1]); bad.append(f"{name}, {part}: {len(slow)} waits over {hi} min, worst {w[1]:.0f} min before {w[2]} {w[3]}")
            if len(quick) > len(sel) / 2: bad.append(f"{name}, {part}: {len(quick)} of {len(sel)} purchases come under {lo} min apart, too fast to matter")
        total = p["days"] * who["minutes_a_day"]
        if done is not None: bad.append(f"{name}: everything bought on day {int(done // who['minutes_a_day']) + 1} of {p['days']}, then money has no use")
        elif not log: bad.append(f"{name}: buys nothing in {p['days']} days")
        elif total - log[-1][0] > waits["later"][1]: bad.append(f"{name}: stuck, no purchase in the last {total - log[-1][0]:.0f} min played")
    print("\n" + ("\n".join("FAIL  " + b for b in bad) if bad else "PASS  nothing left the chosen range"))
    sys.exit(1 if bad else 0)


if __name__ == "__main__": main()
