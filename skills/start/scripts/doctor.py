"""What this computer has for Seer, and what is missing.   python doctor.py
Finds programs also when they are not on the PATH, and saves the paths in ~/.seer/setup.json. Installs nothing."""
import glob, importlib.util, json, os, re, shutil, subprocess, sys

HOME = os.path.expanduser("~")
WIN, MAC = os.name == "nt", sys.platform == "darwin"


def newest(*patterns):
    found = [p for x in patterns for p in glob.glob(os.path.expanduser(os.path.expandvars(x)))]
    number = lambda p: [int(n) for n in re.findall(r"\d+", os.path.basename(os.path.dirname(p)))]
    return max(found, key=number) if found else None


def version(cmd):
    try:
        out = subprocess.run(cmd, capture_output=True, text=True, timeout=20)
        return (out.stdout or out.stderr).strip().splitlines()[0][:60]
    except Exception:
        return None


found = {
    "python": sys.executable,
    "blender": shutil.which("blender") or newest(r"C:\Program Files\Blender Foundation\Blender *\blender.exe", "/Applications/Blender.app/Contents/MacOS/Blender"),
    "ffmpeg": shutil.which("ffmpeg"),
    "luau": shutil.which("luau-compile") or newest("~/.claude/tools/luau/luau-compile*", "~/.seer/luau/luau-compile*"),
}
studios = glob.glob(os.path.expanduser("~/AppData/Local/Roblox/Versions/*/RobloxStudioBeta.exe")) if WIN else glob.glob("/Applications/RobloxStudio.app/Contents/MacOS/RobloxStudio")
found["studio"] = max(studios, key=os.path.getmtime) if studios else None
if found["studio"]:
    base = os.path.dirname(found["studio"])
    found["studio_content"] = os.path.join(base, "content") if WIN else os.path.join(os.path.dirname(base), "Resources", "content")

WHY = {
    "blender": ("needed", "pictures, models and poses. https://www.blender.org/download/"),
    "studio": ("needed", "Roblox Studio. https://create.roblox.com/"),
    "ffmpeg": ("needed", "checking films and sound. https://ffmpeg.org/download.html"),
    "luau": ("wanted", "finding script mistakes early: luau-compile from https://github.com/luau-lang/luau/releases , unpacked in ~/.seer/luau"),
}
bad = 0
for name, (need, why) in WHY.items():
    if found[name]:
        print(f"ok       {name:8} {found[name]}" + (f"   {version([found[name], '--version'])}" if name == "blender" else ""))
    else:
        bad += need == "needed"
        print(f"MISSING  {name:8} ({need}) {why}")
for name, install in {"numpy": "numpy", "PIL": "Pillow"}.items():
    if importlib.util.find_spec(name):
        print(f"ok       {install}")
    else:
        bad += 1
        print(f"MISSING  {install:8} (needed)  {os.path.basename(sys.executable)} -m pip install {install}")
if not any(importlib.util.find_spec(m) for m in ("zstandard",)) and sys.version_info < (3, 14):
    print(f"MISSING  zstandard (for maps) {os.path.basename(sys.executable)} -m pip install zstandard")
print("ask      Studio's MCP server: is a tool like execute_luau there? If not, switch it on in Studio (Assistant settings) and restart Claude")
os.makedirs(os.path.join(HOME, ".seer"), exist_ok=True)
with open(os.path.join(HOME, ".seer", "setup.json"), "w", encoding="utf8") as f:
    json.dump(found, f, indent=1)
print("paths saved in ~/.seer/setup.json")
sys.exit(1 if bad else 0)
