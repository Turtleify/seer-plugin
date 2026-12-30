"""Preview a GLB in Roblox Studio on this computer, without uploading anything.

    py studio_preview.py MODEL.glb [-o OUT.rbxmx]

Writes a Folder (.rbxmx) into Studio's own content folder and prints its rbxasset:// address:
    local kit = game:GetObjects("rbxasset://textures/vfxpreview/<stamp>/<Model>.rbxmx")[1]
    local model = require(kit.Build)()   -- a Model of anchored MeshParts, pivots kept

GLB units become studs. Other players and other computers see nothing: upload the model for a real game.
Emission becomes a glow mask, so its colour comes from the colour map times EmissiveTint.
"""
import base64, io, json, os, struct, sys, time
from xml.sax.saxutils import escape
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "..", "vfx", "scripts"))

BUILD = r'''
local AssetService = game:GetService("AssetService")
local EncodingService = game:GetService("EncodingService")

local function decode(folder)
	local text = {}
	for i = 1, #folder:GetChildren() do text[i] = folder[tostring(i)].Value end
	return EncodingService:Base64Decode(buffer.fromstring(table.concat(text)))
end

-- Live meshes and images share one small memory budget (a new EditableMesh reserves room for the largest
-- possible mesh, so a playtest fits only 8). Bake each mesh and free it at once; images must stay live.
local function bake(object)
	local result, content = AssetService:CreateDataModelContentAsync(Content.fromObject(object))
	if result ~= Enum.CreateContentResult.Success then
		warn(`kept live, could not bake: {result.Name}`)
		return Content.fromObject(object)
	end
	object:Destroy()
	return content
end

return function(): Model
	local kit = script.Parent
	local model = Instance.new("Model")
	model.Name = kit.Name
	-- A SurfaceAppearance refuses local files, but accepts EditableImages made from them.
	local looks = {}
	for _, look in kit.Materials:GetChildren() do
		local maps = {}
		for slot, uri in look:GetAttributes() do
			maps[slot] = Content.fromObject(AssetService:CreateEditableImageAsync(Content.fromUri(uri)))
		end
		looks[look.Name] = AssetService:CreateSurfaceAppearanceAsync(maps)
	end
	for _, piece in kit.Pieces:GetChildren() do
		local data = decode(piece.Data)
		local verts, tris = piece:GetAttribute("Vertices"), piece:GetAttribute("Triangles")
		local mesh = AssetService:CreateEditableMesh()
		local v, n, t = table.create(verts), table.create(verts), table.create(verts)
		local at = 0
		local function f32() local x = buffer.readf32(data, at) at += 4 return x end
		for i = 1, verts do
			v[i] = mesh:AddVertex(Vector3.new(f32(), f32(), f32()))
			n[i] = mesh:AddNormal(Vector3.new(f32(), f32(), f32()))
			t[i] = mesh:AddUV(Vector2.new(f32(), f32()))
		end
		for _ = 1, tris do
			local a = buffer.readu16(data, at) + 1
			local b = buffer.readu16(data, at + 2) + 1
			local c = buffer.readu16(data, at + 4) + 1
			at += 6
			local face = mesh:AddTriangle(v[a], v[b], v[c])
			mesh:SetFaceNormals(face, { n[a], n[b], n[c] })
			mesh:SetFaceUVs(face, { t[a], t[b], t[c] })
		end
		local part = AssetService:CreateMeshPartAsync(bake(mesh), {
			CollisionFidelity = Enum.CollisionFidelity.Box,
			RenderFidelity = Enum.RenderFidelity.Precise,
		})
		local pivot, centre = piece:GetAttribute("Pivot"), piece:GetAttribute("Centre")
		part.Name = piece.Name
		part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
		part.CFrame = CFrame.new(centre)
		part.PivotOffset = CFrame.new(pivot - centre)
		local look = looks[piece:GetAttribute("Material")]
		if look then look:Clone().Parent = part end
		part.Parent = model
		task.wait()
	end
	model.WorldPivot = CFrame.identity
	return model
end
'''


def read_glb(path):
    raw = open(path, "rb").read()
    n = struct.unpack("<I", raw[12:16])[0]
    return json.loads(raw[20:20 + n]), raw[28 + n:]


def accessor(doc, blob, index):
    a = doc["accessors"][index]
    view = doc["bufferViews"][a["bufferView"]]
    kind = {5121: "u1", 5123: "<u2", 5125: "<u4", 5126: "<f4"}[a["componentType"]]
    width = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
    start = view.get("byteOffset", 0) + a.get("byteOffset", 0)
    size = np.dtype(kind).itemsize * width
    step = view.get("byteStride", size)
    rows = np.frombuffer(blob, np.uint8, step * (a["count"] - 1) + size, start)
    rows = np.lib.stride_tricks.as_strided(rows, (a["count"], size), (step, 1))
    return np.frombuffer(rows.tobytes(), kind).reshape(a["count"], width)


def matrix(node):
    if "matrix" in node:
        return np.array(node["matrix"], float).reshape(4, 4).T
    x, y, z, w = node.get("rotation", [0, 0, 0, 1])
    m = np.eye(4)
    m[:3, :3] = np.array([
        [1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
        [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
        [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)],
    ]) * np.array(node.get("scale", [1, 1, 1]))
    m[:3, 3] = node.get("translation", [0, 0, 0])
    return m


def item(cls, name, props="", children=""):
    return (f'<Item class="{cls}"><Properties><string name="Name">{escape(name)}</string>{props}</Properties>'
            f'{children}</Item>')


def attributes(values):
    """Roblox's binary attribute format: numbers (6), strings (2) and Vector3s (0x11)."""
    out = struct.pack("<I", len(values))
    for key, v in values.items():
        out += struct.pack("<I", len(key)) + key.encode()
        if isinstance(v, str):
            out += b"\x02" + struct.pack("<I", len(v.encode())) + v.encode()
        elif isinstance(v, (int, float)):
            out += b"\x06" + struct.pack("<d", v)
        else:
            out += b"\x11" + struct.pack("<3f", *map(float, v))
    return f'<BinaryString name="AttributesSerialize">{base64.b64encode(out).decode()}</BinaryString>'


def main(argv):
    if len(argv) < 2 or argv[1] in ("-h", "--help"):
        print(__doc__)
        return 0
    from vfxtex import _studio_texture_dirs
    path = argv[1]
    name = os.path.splitext(os.path.basename(path))[0].title()
    doc, blob = read_glb(path)
    dirs = _studio_texture_dirs()
    if not dirs:
        raise SystemExit("Roblox Studio's content/textures folder was not found")
    stamp = time.strftime("%H%M%S")
    address = f"rbxasset://textures/vfxpreview/{stamp}/"
    files = {}

    def picture(index):
        source = doc["images"][doc["textures"][index]["source"]]
        view = doc["bufferViews"][source["bufferView"]]
        start = view.get("byteOffset", 0)
        return Image.open(io.BytesIO(blob[start:start + view["byteLength"]]))

    def save(image, label):
        # A playtest shares one small memory budget between all live images and meshes (4 bytes a pixel),
        # so only the colour map keeps its full size here. Uploaded models are not limited like this.
        if not label.endswith("_color.png"):
            image.thumbnail((512, 512), Image.LANCZOS)
        data = io.BytesIO()
        image.save(data, "PNG")
        files[label] = data.getvalue()
        return address + label

    looks, names = "", []
    for k, m in enumerate(doc.get("materials", [])):
        names.append(m.get("name", f"Material{k}"))
        pbr, maps = m.get("pbrMetallicRoughness", {}), {}
        if "baseColorTexture" in pbr:
            maps["ColorMap"] = save(picture(pbr["baseColorTexture"]["index"]).convert("RGB"), f"{k}_color.png")
        if "metallicRoughnessTexture" in pbr:
            _, rough, metal = picture(pbr["metallicRoughnessTexture"]["index"]).convert("RGB").split()
            maps["RoughnessMap"] = save(rough, f"{k}_rough.png")
            maps["MetalnessMap"] = save(metal, f"{k}_metal.png")
        if "normalTexture" in m:
            maps["NormalMap"] = save(picture(m["normalTexture"]["index"]).convert("RGB"), f"{k}_normal.png")
        if "emissiveTexture" in m:
            glow = np.asarray(picture(m["emissiveTexture"]["index"]).convert("RGB")).max(axis=2)
            maps["EmissiveMask"] = save(Image.fromarray(glow), f"{k}_glow.png")
        looks += item("Configuration", names[-1], attributes(maps))

    pieces, total = "", 0

    def walk(index, parent):
        nonlocal pieces, total
        node = doc["nodes"][index]
        m = parent @ matrix(node)
        for number, prim in enumerate(doc["meshes"][node["mesh"]]["primitives"] if "mesh" in node else []):
            at = prim["attributes"]
            pos = accessor(doc, blob, at["POSITION"]) @ m[:3, :3].T + m[:3, 3]
            nor = accessor(doc, blob, at["NORMAL"]) @ np.linalg.inv(m[:3, :3])
            nor /= np.maximum(np.linalg.norm(nor, axis=1, keepdims=True), 1e-9)
            uv = accessor(doc, blob, at["TEXCOORD_0"]) if "TEXCOORD_0" in at else np.zeros((len(pos), 2))
            tri = accessor(doc, blob, prim["indices"]).reshape(-1, 3)
            label = node.get("name", f"Piece{index}") + (f"_{number + 1}" if number else "")
            if len(pos) > 60000 or len(tri) > 20000:
                raise SystemExit(f"{label}: {len(tri)} triangles, {len(pos)} vertices is too big; split it")
            centre = (pos.min(0) + pos.max(0)) / 2
            data = (np.hstack([pos - centre, nor, uv]).astype("<f4").tobytes() + tri.astype("<u2").tobytes())
            text = base64.b64encode(data).decode()
            chunks = [text[i:i + 150000] for i in range(0, len(text), 150000)]
            body = "".join(item("StringValue", str(i + 1), f'<string name="Value">{c}</string>')
                           for i, c in enumerate(chunks))
            info = {"Vertices": len(pos), "Triangles": len(tri), "Pivot": m[:3, 3], "Centre": centre,
                    "Material": names[prim["material"]] if "material" in prim else ""}
            pieces += item("Folder", label, attributes(info), item("Folder", "Data", "", body))
            total += len(tri)
        for child in node.get("children", []):
            walk(child, m)

    for root in doc["scenes"][doc.get("scene", 0)]["nodes"]:
        walk(root, np.eye(4))
    build = item("ModuleScript", "Build", f'<ProtectedString name="Source"><![CDATA[{BUILD}]]></ProtectedString>')
    xml = ('<roblox version="4">' + item("Folder", name, "", build + item("Folder", "Materials", "", looks)
           + item("Folder", "Pieces", "", pieces)) + "</roblox>")
    files[name + ".rbxmx"] = xml.encode()
    if "-o" in argv:
        open(argv[argv.index("-o") + 1], "wb").write(files[name + ".rbxmx"])
    for d in dirs:
        target = os.path.join(d, "vfxpreview", stamp)
        os.makedirs(target, exist_ok=True)
        for label, data in files.items():
            open(os.path.join(target, label), "wb").write(data)
    print(f"{total} triangles, {len(files) - 1} textures -> {address}{name}.rbxmx")
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv))
