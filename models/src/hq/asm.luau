-- asm.luau место.rbxl папка Имя [окрас] [nopic]: собирает существо настоящим кодом игры на поддельных службах Roblox и пишет, что получилось
local fs, luau, roblox, task, process, serde, net = require("@lune/fs"), require("@lune/luau"), require("@lune/roblox"), require("@lune/task"), require("@lune/process"), require("@lune/serde"), require("@lune/net")
local file, out, name, paint, mode = table.unpack(process.args)
local game = roblox.deserializePlace(fs.readFile(file)); local I = roblox.Instance
local images, meshes, waits = {}, {}, 0
local Success = {}
local function meshObject()
	local m = { v = {}, bones = {}, vb = {}, vw = {}, uv = {}, col = {}, f = {}, fuv = {}, fc = {}, flat = {} }
	local function add(t) return function(_, x) table.insert(t, x) return #t end end
	m.AddBone = function(_, b) assert(b.CFrame and b.Name) table.insert(m.bones, b.Name) return #m.bones end
	m.AddVertex, m.AddUV = add(m.v), add(m.uv)
	m.AddColor = function(_, c, a) assert(a == 1) table.insert(m.col, c) return #m.col end
	m.AddTriangle = function(_, a, b, c) assert(m.v[a] and m.v[b] and m.v[c]) table.insert(m.f, { a, b, c }) return #m.f end
	m.SetFaceUVs = function(_, f, t) assert(m.uv[t[1]] and m.uv[t[2]] and m.uv[t[3]]) m.fuv[f] = t end
	m.SetFaceColors = function(_, f, t) assert(m.col[t[1]] and m.col[t[2]] and m.col[t[3]]) m.fc[f] = t end
	m.AddNormal = function() return 1 end
	m.SetFaceNormals = function(_, f) m.flat[f] = true end
	m.SetVertexBones = function(_, v, t) assert(#t >= 1 and #t <= 4) for _, b in t do assert(m.bones[b]) end m.vb[v] = t end
	m.SetVertexBoneWeights = function(_, v, t) local s = 0 for _, w in t do s += w end assert(math.abs(s - 1) < 0.01, s) assert(#t == #m.vb[v]) m.vw[v] = t end
	m.RemoveUnused = function() end m.Destroy = function() end
	return m
end
local env, cache = {}, {}
for k, v in roblox do env[k] = v end
local services = {
	AssetService = {
		CreateEditableMesh = meshObject,
		CreateEditableImage = function(_, o) if mode == "nopic" then return nil end return { size = o.Size, WritePixelsBuffer = function(s, p, z, b) assert(z == s.size and buffer.len(b) == z.X * z.Y * 4) s.pixels = b end, Destroy = function() end } end,
		CreateDataModelContentAsync = function(_, c) return Success, c end,
		CreateMeshPartAsync = function(_, c) local p = I.new("MeshPart") meshes[p] = c.object table.insert(meshes, { part = p, mesh = c.object }) return p end,
		CreateSurfaceAppearanceAsync = function(_, maps) for k, c in maps do images[k] = c.object end local s = I.new("Folder") s.Name = "Surface" return setmetatable({}, { __index = function(_, k) if k == "Clone" then return function() return I.new("SurfaceAppearance") end end return s[k] end, __newindex = function(_, k, v) env.print(k, v) end }) end,
	},
	EncodingService = { DecompressBuffer = function(_, b, a) assert(a == "zstd") return buffer.fromstring(serde.decompress("zstd", buffer.tostring(b))) end },
	UserInputService = { TouchEnabled = process.env.PHONE == "1", KeyboardEnabled = false },
	RunService = { PreRender = { Connect = function() end }, Heartbeat = { Connect = function() end } },
}
env.Instance = { new = I.new }
env.Content = { fromObject = function(o) return { object = o } end }
env.Enum = setmetatable({ CreateContentResult = { Success = Success }, CompressionAlgorithm = { Zstd = "zstd" } }, { __index = function(_, k) return roblox.Enum[k] end })
env.game = setmetatable({}, { __index = function(_, k) if k == "GetService" then return function(_, n) return services[n] or game:GetService(n) end end return game[k] end })
env.task = { wait = function() waits += 1 end, spawn = task.spawn, defer = task.defer, delay = task.delay }
env.warn = function(...) print("WARN", ...) end env.print = print
roblox.implementMethod("RemoteFunction", "InvokeServer", function(_, species)
	local folder, text = game:GetService("ServerStorage").Skins:FindFirstChild(species), {}
	for i = 1, #folder:GetChildren() do text[i] = luau.load(folder:FindFirstChild(tostring(i)).Source)() end
	return table.concat(text)
end)
for _, c in { "MeshPart", "Part" } do roblox.implementMethod(c, "PivotTo", function() end) end
local function run(s)
	local key = s:GetFullName()
	if cache[key] == nil then
		local e = { script = s, require = function(m) return run(if type(m) == "string" then s.Parent:FindFirstChild(m:sub(3)) else m) end } for k, v in env do e[k] = v end
		cache[key] = luau.load(s.Source, { debugName = s.Name, environment = e, injectGlobals = true, codegenEnabled = false })()
	end
	return cache[key]
end
local Creature = run(game:GetService("StarterPlayer").StarterPlayerScripts.Client.Creature)
local start = os.clock()
local tint = process.env.TINT
local built = Creature.still(name, roblox.CFrame.new(), if tint then roblox.Color3.fromHex(tint) else nil, if paint ~= "" then paint else nil)
print(name, paint, "сборка", math.round((os.clock() - start) * 1000) / 1000, "с, пауз", waits, "сеток", #meshes)
fs.writeDir(out)
local list = {}
for i, x in ipairs(meshes) do
	local m = x.mesh local c = x.part.PivotOffset.Position local d = { name = x.part.Name, neon = x.part.Material == roblox.Enum.Material.Neon, color = x.part.Color:ToHex(), v = {}, f = m.f, uv = {}, fuv = m.fuv, col = {}, fc = m.fc, flat = 0 }
	for k, v in m.v do d.v[k] = { v.X - c.X, v.Y - c.Y, v.Z - c.Z } end for k, v in m.uv do d.uv[k] = { v.X, v.Y } end for k, v in m.col do d.col[k] = { v.R, v.G, v.B } end for _ in m.flat do d.flat += 1 end
	list[i] = d
end
local pics = {} for k, p in images do pics[k] = p.size.X fs.writeFile(out .. "/" .. k, buffer.tostring(p.pixels)) end
fs.writeFile(out .. "/data.json", net and serde.encode("json", { meshes = list, images = pics, strength = tint and built:FindFirstChildWhichIsA('SurfaceAppearance', true).EmissiveStrength or 2, tint = tint and built:FindFirstChildWhichIsA('SurfaceAppearance', true).EmissiveTint:ToHex() }) or "")
process.exit(0)
