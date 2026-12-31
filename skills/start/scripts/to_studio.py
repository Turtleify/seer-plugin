"""Hands scripts and pictures to Studio on this computer, without uploading.

    python to_studio.py NAME FILE_OR_FOLDER...      prints the address to load

.luau files become ModuleScripts (NAME.client.luau a LocalScript, NAME.server.luau a Script); in a folder, X_Part.luau goes inside X.luau.
.png/.jpg files are copied next to them; their addresses come as a module called Textures: { ["folder/name"] = "rbxasset://..." }.
Load it:  local kit = game:GetObjects("<address>")[1]    then parent it and require what you need.
Every run gets a new address, because Studio remembers old files. Only this computer sees them (see the start skill, "What stays").
"""
import glob, hashlib, json, os, sys, time
from xml.sax.saxutils import escape

if len(sys.argv) < 3:
    sys.exit(__doc__)
name, given = sys.argv[1], sys.argv[2:]
setup = os.path.expanduser("~/.seer/setup.json")
content = json.load(open(setup, encoding="utf8")).get("studio_content") if os.path.exists(setup) else None
if not content or not os.path.isdir(content):
    sys.exit("Studio not found: run doctor.py first (also after a Studio update)")
place = os.path.join(content, "textures", "vfxpreview", name)
os.makedirs(place, exist_ok=True)

files = []
for g in given:
    if os.path.isdir(g):
        files += [(p, os.path.relpath(p, g)) for p in sorted(glob.glob(os.path.join(g, "**", "*"), recursive=True)) if os.path.isfile(p)]
    else:
        files.append((g, os.path.join(os.path.basename(os.path.dirname(os.path.abspath(g))), os.path.basename(g)) if g.endswith((".png", ".jpg")) else os.path.basename(g)))
count = 0


def item(cls, title, source=None, kids=""):
    global count
    count += 1
    text = "" if source is None else f'<ProtectedString name="Source">{escape(source)}</ProtectedString>'
    return f'<Item class="{cls}" referent="R{count}"><Properties><string name="Name">{escape(title)}</string>{text}</Properties>{kids}</Item>'


pictures, scripts = {}, {}
for path, short in files:
    stem, end = os.path.splitext(os.path.basename(path))
    if end in (".png", ".jpg"):
        data = open(path, "rb").read()
        copy = hashlib.sha1(data).hexdigest()[:12] + end
        with open(os.path.join(place, copy), "wb") as f:
            f.write(data)
        pictures[os.path.splitext(short)[0].replace("\\", "/")] = f"rbxasset://textures/vfxpreview/{name}/{copy}"
    elif end in (".luau", ".lua"):
        cls = "ModuleScript"
        for tail, kind in ((".client", "LocalScript"), (".server", "Script")):
            if stem.endswith(tail):
                stem, cls = stem[: -len(tail)], kind
        scripts[stem] = (cls, open(path, encoding="utf8").read())
parent = {s: s.rsplit("_", 1)[0] for s in scripts if "_" in s and s.rsplit("_", 1)[0] in scripts}


def build(stem):
    cls, source = scripts[stem]
    inside = "".join(build(k) for k in sorted(parent) if parent[k] == stem)
    return item(cls, stem.rsplit("_", 1)[-1] if stem in parent else stem, source, inside)


kids = "".join(build(s) for s in sorted(scripts) if s not in parent)
if pictures:
    kids += item("ModuleScript", "Textures", 'return game:GetService("HttpService"):JSONDecode([==[' + json.dumps(pictures) + "]==])")
file = time.strftime("%H%M%S") + ".rbxmx"
with open(os.path.join(place, file), "w", encoding="utf8") as f:
    f.write('<roblox version="4">' + item("Folder", name, None, kids) + "</roblox>")
print(f"rbxasset://textures/vfxpreview/{name}/{file}")
print(f"{len(scripts)} scripts, {len(pictures)} pictures")
