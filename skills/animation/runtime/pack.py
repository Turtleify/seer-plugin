"""Clips, moves, effects, sound, weapon and pictures -> one script Studio can load, without uploading.

    python pack.py FOLDER NAME          prints the address

FOLDER holds:  body.json                  measure_body.luau's answer
               out/*.json                 clips from `rig.py .. bake` (and _boxes.json, the stand-in weapon)
               Moves.luau  Effects.luau   what there is, how it looks (Effects_Part.luau goes inside Effects); start from runtime/demo
optional:      Sound.luau                 return function(K) K.sound = function(name, at, power) .. end end
               Weapon.rbxmx               studio_preview.py weapon.glb -o Weapon.rbxmx   (grip at the origin, shaft up +Z, edge +Y in Blender)
               tex/<group>/<name>.png     K.tex("<group>/<name>")
Load it in a playtest, on the client:
    local s = game:GetObjects("<address>")[1]   s.Parent = game.Players.LocalPlayer.PlayerGui
Tests from outside: workspace:SetAttribute("SeerDo", "attack"|"dash"|"charge"|"release"|"play:S_A2"), ("SeerSlow", .2), ("SeerCam", Vector3.new(10,3,0)).
"""
import base64, glob, hashlib, json, os, re, struct, sys, time
from xml.sax.saxutils import escape

if len(sys.argv) != 3:
    sys.exit(__doc__)
folder, name = sys.argv[1:]
here = os.path.dirname(os.path.abspath(__file__))
setup = os.path.expanduser("~/.seer/setup.json")
content = json.load(open(setup, encoding="utf8")).get("studio_content") if os.path.exists(setup) else None
if not content or not os.path.isdir(content):
    sys.exit("Studio not found: run the start skill's doctor.py first (also after a Studio update)")
place = os.path.join(content, "textures", "vfxpreview", name)
os.makedirs(place, exist_ok=True)
at = lambda *p: os.path.join(folder, *p)
read = lambda p: open(p, encoding="utf8").read()
count = 0


def item(cls, title, source=None, kids=""):
    global count
    count += 1
    text = "" if source is None else f'<ProtectedString name="Source">{escape(source)}</ProtectedString>'
    return f'<Item class="{cls}" referent="R{count}"><Properties><string name="Name">{escape(title)}</string>{text}</Properties>{kids}</Item>'


clips, missing = "", [f for f in ("body.json", "Moves.luau", "Effects.luau") if not os.path.exists(at(f))]
if missing:
    sys.exit("missing in the folder: " + ", ".join(missing))
names = []
for path in sorted(glob.glob(at("out", "*.json"))):
    clip = os.path.basename(path)[:-5]
    if clip.startswith("_"):
        continue
    data, numbers = json.load(open(path)), []
    for row in data.pop("frames"):
        for i, x in enumerate(row):  # studs of the body fine, turns finer
            k = round(x * (800 if 45 <= i < 52 else 2000 if i >= 61 else 10000))
            if len(row) != 63 or abs(k) > 32767:
                sys.exit(f"{clip}: a number does not fit ({i}: {x})")
            numbers.append(k)
    data["info"] = data["info"] or {"_": 0}
    code = base64.b64encode(struct.pack("<%dh" % len(numbers), *numbers)).decode()
    clips += item("ModuleScript", clip, 'return { info = [==[%s]==], data = "%s" }' % (json.dumps(data), code))
    names.append(clip)
if not any(n.endswith("_Stance") for n in names):
    sys.exit("no .._Stance clip in out/: every set needs one, everything falls back to it")
kids = item("Folder", "Clips", None, clips) + item("ModuleScript", "Body", f"return [==[{read(at('body.json'))}]==]")
if os.path.exists(at("out", "_boxes.json")):
    kids += item("ModuleScript", "Boxes", f"return [==[{read(at('out', '_boxes.json'))}]==]")
kids += item("ModuleScript", "Toolkit", read(os.path.join(here, "Toolkit.luau"))) + item("ModuleScript", "Moves", read(at("Moves.luau")))
parts = "".join(item("ModuleScript", os.path.basename(p)[8:-5], read(p)) for p in sorted(glob.glob(at("Effects_*.luau"))))
kids += item("ModuleScript", "Effects", read(at("Effects.luau")), parts)
if os.path.exists(at("Sound.luau")):
    kids += item("ModuleScript", "Sound", read(at("Sound.luau")))
if os.path.exists(at("Weapon.rbxmx")):
    kit = read(at("Weapon.rbxmx"))
    kit = kit[kit.index("<Item"):kit.rindex("</Item>") + 7]
    kit = re.sub(r'(<string name="Name">)[^<]*', r"\1WeaponKit", kit, count=1)
    kids += re.sub(r'referent="', 'referent="W', kit)
pictures = {}
for p in glob.glob(at("tex", "*", "*.png")):
    data = open(p, "rb").read()
    copy = hashlib.sha1(data).hexdigest()[:12] + ".png"
    with open(os.path.join(place, copy), "wb") as f:
        f.write(data)
    pictures[os.path.basename(os.path.dirname(p)) + "/" + os.path.basename(p)[:-4]] = f"rbxasset://textures/vfxpreview/{name}/{copy}"
kids += item("ModuleScript", "Textures", 'return game:GetService("HttpService"):JSONDecode([==[' + json.dumps(pictures or {"_": ""}) + "]==])")
xml = '<roblox version="4">' + item("LocalScript", name, read(os.path.join(here, "Player.client.luau")), kids) + "</roblox>"
file = time.strftime("%H%M%S") + ".rbxmx"
for target in (os.path.join(place, file), at(name + ".rbxmx")):
    with open(target, "w", encoding="utf8") as f:
        f.write(xml)
print(f"rbxasset://textures/vfxpreview/{name}/{file}")
print(f"{len(names)} clips, {len(pictures)} pictures, {len(xml) // 1024} KB")
