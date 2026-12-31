"""Knows where everything in a project is, so nobody has to search or read whole files.

  python map.py                     draw or refresh .seer/map.md (run in the game's folder)
  python map.py find shop buy       where is it? prints path:line, best first, at most 12
  python map.py show path [name]    print one function or heading only; without a name, the list of them
  python map.py log "shop: prices"  one dated line of version history; without words, the last 8 lines

'find' refreshes by itself, so it is never out of date. The part of map.md above the line is written by hand and kept.
"""
import datetime, json, os, re, sys
ROOT = os.getcwd()
SEER = os.path.join(ROOT, ".seer")
MAP, INDEX = os.path.join(SEER, "map.md"), os.path.join(SEER, "index.json")
SKIP = {".git", ".seer", "node_modules", "__pycache__", "Packages", "_Index", "DevPackages", ".venv", "venv", "dist", "build", "Library", "Temp"}
TEXT = {".luau", ".lua", ".py", ".md", ".js", ".ts", ".tsx", ".cs", ".gd", ".toml", ".sh", ".css", ".html"}
LINE = "<!-- drawn by map.py below this line, do not edit -->"
HEAD = """# Map

## How it fits together
(A few lines by hand: what starts what, who owns which data, where the server ends and the player's screen begins.)

## Where things are in the engine
(Paths inside Studio or the editor that matter: `ReplicatedStorage.Shop`, `workspace.Map.Spawns`.)

"""
NAMES = [
    re.compile(r"^\s*(?:export\s+)?(?:local\s+)?function\s+([\w.:]+)"),
    re.compile(r"^\s*(?:local\s+)?([\w.]+)\s*=\s*function\b"),
    re.compile(r"^\s*(?:async\s+)?(?:def|class|func)\s+(\w+)"),
    re.compile(r"^\s*(?:export\s+)?(?:default\s+)?(?:async\s+)?(?:function|class)\s+(\w+)"),
    re.compile(r"^\s*(?:public|private|protected|internal)[\w<>\[\], ]*\s(\w+)\s*\([^;]*$"),
]


def names(path, lines):
    if path.endswith(".md"):
        fence = False
        for n, l in enumerate(lines, 1):
            if l.startswith("```"): fence = not fence
            elif not fence and re.match(r"#{1,4} ", l): yield n, l.strip("# \n")
        return
    for n, l in enumerate(lines, 1):
        for rule in NAMES:
            m = rule.match(l)
            if m: yield n, m.group(1); break


def purpose(path, lines):
    for l in lines[:14]:
        l = l.strip()
        if path.endswith(".md"):
            if l.startswith("description:"): return l[12:].strip()[:110]
            if l and not l.startswith(("#", "---", "name:")): return l[:110]
        else:
            l2 = re.sub(r'^(--!\w+|--\[=*\[|--+|#!.*|#+|//+|/\*+|\*+|"""|\'\'\')\s*', "", l)
            if l2 != l and l2.strip(' "-=*/'): return l2.strip(' "')[:110]
    return ""


def scan():
    old = {}
    if os.path.exists(INDEX):
        try: old = json.load(open(INDEX, encoding="utf8"))
        except ValueError: pass
    new, other = {}, {}
    for d, subs, files in os.walk(ROOT):
        subs[:] = sorted(s for s in subs if s not in SKIP and not s.startswith("."))
        for f in sorted(files):
            full = os.path.join(d, f)
            rel = os.path.relpath(full, ROOT).replace("\\", "/")
            ext = os.path.splitext(f)[1].lower()
            try: st = os.stat(full)
            except OSError: continue
            if ext not in TEXT or st.st_size > 1_500_000:
                key = (os.path.dirname(rel) or ".", ext or "no ending")
                other[key] = other.get(key, 0) + 1
                continue
            stamp = [st.st_mtime_ns, st.st_size]
            if rel in old and old[rel]["stamp"] == stamp: new[rel] = old[rel]; continue
            lines = open(full, encoding="utf8", errors="replace").read().splitlines()
            new[rel] = {"stamp": stamp, "tokens": st.st_size // 4, "about": purpose(rel, lines), "names": list(names(rel, lines))}
    return old, new, other


def refresh():
    old, new, other = scan()
    if old != new or not os.path.exists(MAP):
        os.makedirs(SEER, exist_ok=True)
        json.dump(new, open(INDEX, "w", encoding="utf8"))
        head = open(MAP, encoding="utf8").read().split(LINE)[0] if os.path.exists(MAP) else HEAD
        out, folder = [LINE, "", "Number: rough tokens to read it whole. **!** = never read whole, use `map.py show`.", ""], None
        many = len(new) > 150  # big project: folders only, 'find' does the rest
        if many:
            sums = {}
            for p, v in new.items():
                k = "/".join(p.split("/")[:-1][:3]) or "."
                s = sums.setdefault(k, [0, 0, []]); s[0] += 1; s[1] += v["tokens"]; s[2].append(p.split("/")[-1])
            out += [f"- `{k}/` {n} files, {t}: {', '.join(x[:4])}{' ...' if n > 4 else ''}" for k, (n, t, x) in sorted(sums.items())]
        else:
            for p, v in new.items():
                d = os.path.dirname(p) or "."
                if d != folder: out.append(f"\n**{d}/**"); folder = d
                out.append(f"- `{os.path.basename(p)}` {v['tokens']}{'!' if v['tokens'] > 3000 else ''} {v['about'][:80]}".rstrip())
        if other: out += ["", "**Pictures, models and other files**"] + [f"- `{d}/` {n} x {e}" for (d, e), n in sorted(other.items())][:40]
        open(MAP, "w", encoding="utf8").write(head + "\n".join(out) + "\n")
    return new


def find(words):
    words = [w.lower() for w in words]
    hits = []
    for p, v in refresh().items():
        low = p.lower()
        for n, name in [(1, "")] + [tuple(x) for x in v["names"]]:
            text = (name or low + " " + v["about"]).lower()
            score = sum((3 if w in name.lower() else 2 if name == "" and w in os.path.basename(low) else 1) for w in words if w in text)
            score += sum(1 for w in words if name and w in low)
            if score and any(w in text for w in words): hits.append((-score, len(name), p, n, name or v["about"][:80]))
    hits.sort()
    for _, _, p, n, name in hits[:12]: print(f"{p}:{n}  {name}")
    if len(hits) > 12: print(f"... {len(hits) - 12} more, add a word")
    if not hits: print("nothing by that name. Try another word, then search inside files (or inside Studio with studio_find.luau).")


def show(path, name=None):
    lines = open(os.path.join(ROOT, path), encoding="utf8", errors="replace").read().splitlines()
    found = list(names(path, lines))
    if not name:
        print("  ".join(f"{n}:{x}" for n, x in found)); return
    pick = [f for f in found if f[1].lower() == name.lower()] or [f for f in found if name.lower() in f[1].lower()]
    if not pick: print("not in there. It has:", ", ".join(x for _, x in found)[:1500]); return
    n = pick[0][0]
    indent = len(lines[n - 1]) - len(lines[n - 1].lstrip())
    level = len(lines[n - 1]) - len(lines[n - 1].lstrip("#"))
    end = len(lines)
    for i in range(n, len(lines)):
        l = lines[i]
        if path.endswith(".md"):
            if re.match(r"#{1,%d} " % level, l): end = i; break
        elif l.strip() and len(l) - len(l.lstrip()) <= indent and not l.lstrip().startswith((")", "]")):
            end = i + 1 if re.match(r"\s*(end|\})", l) else i; break
    while n > 1 and lines[n - 2].strip().startswith(("--", "#", "//", "@")) and not path.endswith(".md"): n -= 1
    print(f"{path}:{n}-{end}"); print("\n".join(lines[n - 1:end]))


def log(text):
    p = os.path.join(SEER, "history.md")
    lines = open(p, encoding="utf8").read().splitlines() if os.path.exists(p) else []
    if not text: print("\n".join(lines[-8:]) or "no history yet"); return
    os.makedirs(SEER, exist_ok=True)
    nr = 1 + max([int(m.group(1)) for l in lines if (m := re.match(r"(\d+) ", l))] or [0])
    line = f"{nr} {datetime.date.today()} {' '.join(text.split())[:200]}"
    open(p, "a", encoding="utf8").write(line + "\n"); print(line)


if __name__ == "__main__":
    a = sys.argv[1:]
    sys.stdout.reconfigure(encoding="utf8")
    if not a: r = refresh(); print(f"{len(r)} files, {sum(len(v['names']) for v in r.values())} names. .seer/map.md costs about {os.path.getsize(MAP) // 4} tokens to read")
    elif a[0] == "find" and a[1:]: find(a[1:])
    elif a[0] == "show" and a[1:]: show(a[1], " ".join(a[2:]) or None)
    elif a[0] == "log": log(" ".join(a[1:]))
    else: print(__doc__)
