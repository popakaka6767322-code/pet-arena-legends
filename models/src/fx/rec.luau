-- rec.luau: проигрывает Effects.luau на виртуальных часах и пишет по кадрам, что на экране.
-- Ход боя целиком: способность = film, стихия = список «сторона:способность:Стихия[:best]» через запятую.
-- lune run rec выход.json способность стихия нападающий цель камера(x,y,z,tx,ty,tz) [best] [fps] [секунд]
local fs, process, serde = require("@lune/fs"), require("@lune/process"), require("@lune/serde")
local roblox, luau = require("@lune/roblox"), require("@lune/luau")
local G = "/home/user/pet-arena-legends/src/"
local out, fx, family, A, B, cam, best, fps, long = table.unpack(process.args :: any)
local FPS, SECONDS = tonumber(fps or 20), tonumber(long or 1.8)
math.randomseed(5)
local V3, C3 = roblox.Vector3, roblox.Color3
local CF = setmetatable({ lookAt = function(at, to) -- в lune наклонный lookAt считается неверно
	local z = (at - to).Unit local x = V3.yAxis:Cross(z) if x.Magnitude < 1e-4 then x = V3.xAxis end x = x.Unit local y = z:Cross(x)
	return roblox.CFrame.new(at.X, at.Y, at.Z, x.X, y.X, z.X, x.Y, y.Y, z.Y, x.Z, y.Z, z.Z)
end }, { __index = roblox.CFrame })
local RB = table.clone(roblox :: any) RB.CFrame = CF

local now, queue = 0, {}
local function at(time, co, ...) table.insert(queue, { time = time, co = co, args = { ... }, n = #queue }) end
local function resume(co, ...)
	local ok, err = coroutine.resume(co, ...)
	if not ok then error(debug.traceback(co, err)) end
end
local task = {
	wait = function(t) local co = coroutine.running() at(now + math.max(t or 0, 1 / 60), co) return coroutine.yield() end,
	spawn = function(f, ...) local co = if type(f) == "thread" then f else coroutine.create(f) resume(co, ...) return co end,
	delay = function(t, f, ...) at(now + (t or 0), coroutine.create(f), ...) end,
}
task.defer = function(f, ...) at(now, coroutine.create(f), ...) end

local emits, all = {}, {}
local function make(class, props)
	local self = { ClassName = class, _p = props or {}, _k = {} }
	local methods = {}
	function methods.Destroy(_) self._p.Parent = nil self.dead = true all[self.proxy] = nil for k in self._k do k:Destroy() end end
	function methods.IsA(_, name) return class == name or (name == "BasePart" and (class == "Part" or class == "MeshPart")) end
	function methods.GetChildren() local r = {} for k in self._k do table.insert(r, k) end return r end
	function methods.Emit(_, n) table.insert(emits, { t = now, n = n, e = self, at = self._p.Parent.CFrame.Position }) end
	function methods.FindFirstChildOfClass() return nil end
	function methods.FindFirstChildWhichIsA() return next(self._k) end
	function methods.Clone() local p = table.clone(self._p) p.Parent = nil return make(class, p) end
	self.proxy = setmetatable({}, {
		__index = function(_, k)
			if methods[k] then return methods[k] end
			if k == "ClassName" then return class end if k == "_raw" then return self end
			if k == "Activated" then return { Connect = function() end } end
			if k == "Position" and self._p.CFrame then return self._p.CFrame.Position end
			return self._p[k]
		end,
		__newindex = function(_, k, v)
			if k == "Parent" then local old = self._p.Parent if old and old._raw then old._raw._k[self.proxy] = nil end if v and v._raw then v._raw._k[self.proxy] = true end if v then all[self.proxy] = true end end
			self._p[k] = v
		end,
	})
	return self.proxy
end
local DEFAULT = { Transparency = 0, Size = V3.new(4, 1, 2), CFrame = CF.new(), Color = C3.new(0.64, 0.64, 0.65), Material = roblox.Enum.Material.Plastic, Shape = roblox.Enum.PartType.Block, Brightness = 0, Contrast = 0, Saturation = 0, Value = 0, TintColor = C3.new(1, 1, 1) }
local Instance = { new = function(class, parent) local i = make(class, table.clone(DEFAULT)) if parent then i.Parent = parent end return i end }

local EASE = { Quad = function(t) return t * t end, Linear = function(t) return t end, Sine = function(t) return 1 - math.cos(t * math.pi / 2) end, Cubic = function(t) return t ^ 3 end, Back = function(t) return t * t * (2.7 * t - 1.7) end }
local tweens = {}
local proxies = {
	Debris = { AddItem = function(_, i, t) task.delay(t, function() i:Destroy() end) end },
	Lighting = make("Lighting"),
	Workspace = make("Workspace"),
	TweenService = { Create = function(_, object, info, goal) return { Play = function() table.insert(tweens, { o = object, info = info, goal = goal, began = now }) end } end },
}
local beats = {}
proxies.RunService = { Heartbeat = { Connect = function(_, f) beats[f] = true return { Disconnect = function() beats[f] = nil end } end } }
local modules = {}
local function load(path, env)
	local e = setmetatable({ Instance = Instance, task = task, os = { clock = function() return now end, time = os.time, date = os.date }, TweenInfo = { new = function(t, s, d) return { Time = t, Style = s and s.Name or "Quad", Dir = d and d.Name or "Out" } end } }, { __index = env or {} })
	local base = { math = math, string = string, table = table, typeof = roblox.typeof or typeof, type = type, tonumber = tonumber, tostring = tostring, print = print, warn = print, assert = assert, error = error, pcall = pcall, setmetatable = setmetatable, select = select, ipairs = ipairs, pairs = pairs, next = next, buffer = buffer, bit32 = bit32, coroutine = coroutine } for k, v in RB do base[k] = v end for k, v in e do base[k] = v end for k, v in env or {} do base[k] = v end
	return luau.load(fs.readFile(path), { debugName = path:match("[^/]+$"), environment = base, injectGlobals = false })()
end
local shared = setmetatable({}, { __index = function(_, k) return { path = G .. "shared/" .. k .. ".luau" } end })
proxies.ReplicatedStorage = { Shared = shared }
local game = { GetService = function(_, n) return proxies[n] end }
local function req(m) if type(m)=="table" and m.value then return m.value end local path=if type(m)=="string" then G.."shared/"..m:sub(3)..".luau" else m.path if modules[path]==nil then modules[path] = load(path, { game = game, require = req, script = { Parent = shared } }) end return modules[path] end
local Creature = { data = function(name) local p = G .. "shared/Props/" .. name .. ".luau" return req({ path = p }) end }
function Creature.pieces(name) local r = {} for i, m in Creature.data(name).meshes do r[i] = make("MeshPart", table.clone(DEFAULT)) r[i]._raw.mesh = name .. "/" .. i end return r end
local Effects = load(G .. "client/Effects.luau", { game = game, require = req, script = { Parent = { Creature = { value = Creature } } } })
proxies.GuiService = { ReducedMotionEnabled = false }
local DAY = { Brightness = 2.6, Ambient = C3.fromRGB(110, 116, 140), OutdoorAmbient = C3.fromRGB(140, 146, 170) }
for k, v in DAY do proxies.Lighting[k] = v end
local bars = {}
local Ui = { gui = make("ScreenGui"), muted = C3.new(1, 1, 1), text = function() end, make = function(class, props, parent) local i = Instance.new(class) for k, v in props do i[k] = v end i.Parent = parent if class == "Frame" then table.insert(bars, i) end return i end }
local files = { Signs = { path = G .. "client/Scenes/Signs.luau" }, FindFirstChild = function(_, name) return { path = G .. "client/Scenes/" .. name .. ".luau" } end, Parent = { Creature = { value = Creature }, Effects = { value = Effects }, Sfx = { value = { play = function() end } }, Ui = { value = Ui } } }
local Scenes = load(G .. "client/Scenes/init.luau", { game = game, require = req, script = files })
local glow = nil

local c = string.split(cam, ",") for i, v in c do c[i] = tonumber(v) end
proxies.Workspace.CurrentCamera = { CFrame = CF.lookAt(V3.new(c[1], c[2], c[3]), V3.new(c[4], c[5], c[6])) }
local function creature(species, side, size)
	local text = fs.readFile(G .. "shared/Creatures/" .. species .. ".luau") local h, f = text:match("height = ([%d.]+), front = ([%d.]+)")
	size = size or 1 h *= size f *= size
	local x = math.max(7, tonumber(f) + 3.5) * side
	local moves = req({ path = G .. "shared/Moves/" .. species .. ".luau" })
	local self = { species = species, front = function() return tonumber(f) end, entry = { data = { front = tonumber(f) } }, clip = "Idle", began = -side * 0.7 - 1, speed = 1, cframe = CF.lookAt(V3.new(x, 0.3, 0), V3.new(0, 0.3, 3)), hidden = {} }
	function self.length(_, clip) return moves[clip].seconds end
	function self.play(_, clip, speed) self.clip, self.began, self.speed = clip, now, speed or 1 end
	function self.now()
		local time = (now - self.began) * self.speed
		if self.clip ~= "Idle" and self.clip ~= "Run" and self.clip ~= "Walk" and time >= moves[self.clip].seconds then self:play("Idle") time = 0 end
		local look, at = self.cframe.LookVector, self.cframe.Position
		return { at.X, at.Y - 0.3, at.Z, math.atan2(-look.X, -look.Z), self.clip, time % moves[self.clip].seconds, { self.cframe:GetComponents() } }
	end
	function self.height() return tonumber(h) end function self.middle() return self.cframe.Position + V3.yAxis * tonumber(h) * 0.5 end
	function self.hide(_, on) table.insert(self.hidden, { now, on }) end
	return self
end
local one, two = creature(A, -1), creature(B, 1)
Effects.ready() for _, f in { 'Fire', 'Water', 'Air', 'Earth', 'Light', 'Shadow' } do if fs.isFile(G .. 'client/Scenes/' .. f .. '.luau') then req(files:FindFirstChild(f)) Scenes.has(f) Scenes.has(f, A) Scenes.has(f, B) end end all = {} -- файлы читаем до старта: чтение уступает время настоящим часам
local HIT = 0
local CLIPS = { slash = "Attack", slam = "Attack", aura = "Buff", heal = "Buff", shield = "Buff" }
local over = if fx == "film" or fx == "awaken" then 60 else SECONDS
local function slide(who, to, seconds)
	local from, began = who.cframe, now
	repeat
		local t = math.min(1, (now - began) / seconds)
		who.cframe = from:Lerp(to, t)
		if t < 1 then task.wait() end
	until t >= 1
end
local function turn(side, name, kind, special) -- как play в Fight.luau
	local actor, target = if side == 1 then one else two, if side == 1 then two else one
	if special == "scene" then
		actor.model = make("Model") glow = Instance.new("SurfaceAppearance") glow.EmissiveStrength = 2
		local skin = make("MeshPart", { Transparency = 1 }) skin.Parent = actor.model glow.Parent = skin
		Scenes.run(actor, target, kind, name == "miss", function() target:play("Hit") Effects.flash(target) end)
		return
	end
	local clip, home = if special then "Ultimate" else CLIPS[name] or "Cast", actor.cframe
	local melee = name == "slash" or name == "slam"
	if melee then
		local way = (target.cframe.Position - home.Position).Unit
		local spot = target.cframe.Position - way * (target:front() + actor:front() * 0.7)
		actor:play("Run", 1.5)
		slide(actor, CF.lookAt(spot, spot + way), 0.3)
	end
	local length = math.min(actor:length(clip), if special then 1.6 else 1.1)
	if special then Effects.charge(actor, kind, length * 0.45) end
	actor:play(clip, actor:length(clip) / length)
	task.wait(length * 0.45)
	Effects.cast(name, actor, target, kind, special)
	if not (CLIPS[name] == "Buff") then target:play("Hit") end
	if melee then
		task.wait(length * 0.35)
		slide(actor, home, 0.25)
		actor:play("Idle")
	end
end
if fx == "film" then task.defer(function()
	task.wait(0.35)
	for _, item in string.split(family, ",") do
		local p = string.split(item, ":")
		local began = now
		turn(tonumber(p[1]), p[2], p[3], if p[4] == "scene" then "scene" else p[4] == "best")
		task.wait((if p[4] == "scene" then 5 elseif p[4] == "best" then 2.9 else 2) - (now - began))
	end
	over = now
end) end
if fx == "awaken" then -- A и B: одно существо до и после, best: «размер до, размер после»
	local sizes = string.split(best, ":")
	one, two = creature(A, 0, tonumber(sizes[1])), creature(A, 0, tonumber(sizes[2]))
	for _, who in { one, two } do who.cframe = CF.lookAt(V3.new(0, 0.3, 0), V3.new(-3, 0.3, 1.8)) end
	local low = V3.new(0, 90, 0) two.cframe -= low
	task.defer(function() -- как awaken в Fight.luau
		task.wait(1.2)
		one:play("Buff", one:length("Buff") / 2)
		Effects.charge(one, family, 2)
		task.wait(2)
		one.cframe -= low two.cframe += low
		two:play("Ultimate")
		Effects.enter(two, family)
		Effects.cast("burst", two, two, family, true)
		task.wait(two:length("Ultimate") * 0.7 + 1.6)
		over = now
	end)
end
if fx ~= "film" and fx ~= "awaken" then task.defer(function()
	if best == "best" then Effects.charge(one, family, 0.72) task.wait(0.72) end
	if fx == "mark" then Effects.sync({}, one, { [family] = true }) elseif fx == "trap" then Effects.trap(one, two, false, nil) elseif fx == "caught" then Effects.trap(one, two, true, nil) elseif fx == "enter" then Effects.enter(one, family) else Effects.cast(fx, one, two, family, best == "best") end
	HIT = now
end) end
local function step(dt)
	now += dt
	repeat local ran = false table.sort(queue, function(a, b) return a.time < b.time or (a.time == b.time and a.n < b.n) end)
		while queue[1] and queue[1].time <= now + 1e-9 do local item = table.remove(queue, 1) ran = true resume(item.co, table.unpack(item.args)) end until not ran
	for i = #tweens, 1, -1 do local w = tweens[i]
		if not w.from then w.from = {} for k in w.goal do w.from[k] = w.o[k] end end
		local t = math.min(1, (now - w.began) / w.info.Time) local e = EASE[w.info.Style] or EASE.Quad
		local v = if w.info.Dir == "In" then e(t) elseif w.info.Dir == "Out" then 1 - e(1 - t) else (if t < 0.5 then e(t * 2) / 2 else 1 - e(2 - t * 2) / 2)
		for k, goal in w.goal do local from = w.from[k] if from then w.o[k] = if type(goal) == "number" then from + (goal - from) * v else from:Lerp(goal, v) end end
		if t >= 1 then table.remove(tweens, i) end end
	for f in beats do f(dt) end
end
local frames, SUB = {}, 3
for frame = 0, 9999 do
	if now > over then break end
	if frame > 0 then for _ = 1, SUB do step(1 / FPS / SUB) end else step(0.001) end
	local parts, lights, grades, shade = {}, {}, {}, nil
	for i in all do local r = i._raw local p = r._p
		if (r.ClassName == "Part" or r.ClassName == "MeshPart") and p.Transparency < 0.995 then
			table.insert(parts, { r.mesh or p.Shape.Name, { p.Size.X, p.Size.Y, p.Size.Z }, { p.CFrame:GetComponents() }, { p.Color.R, p.Color.G, p.Color.B }, p.Transparency, p.Material.Name })
		elseif r.ClassName == "PointLight" and p.Parent then local q = p.Parent.CFrame.Position table.insert(lights, { { q.X, q.Y, q.Z }, { p.Color.R, p.Color.G, p.Color.B }, p.Brightness, p.Range })
		elseif r.ClassName == "ColorCorrectionEffect" then table.insert(grades, { p.Brightness, p.Contrast, p.Saturation, { p.TintColor.R, p.TintColor.G, p.TintColor.B } }) shade = { p.Brightness, p.Contrast, { p.TintColor.R, p.TintColor.G, p.TintColor.B } } end end
	local s = Effects.shakeOffset(1 / FPS)
	local view, field = proxies.Workspace.CurrentCamera.CFrame, 55
	if Scenes.view then view, field = Scenes.view(1 / FPS) end
	local L = proxies.Lighting
	local function share(key) return { L[key].R / DAY[key].R, L[key].G / DAY[key].G, L[key].B / DAY[key].B } end
	table.insert(frames, { cam = { { view:GetComponents() }, field }, grades = grades, sun = L.Brightness / DAY.Brightness, sky = share("OutdoorAmbient"), glow = glow and glow.EmissiveStrength or 2, bars = bars[1] and not bars[1]._raw.dead and bars[1].Size.Y.Scale or 0, t = now, parts = parts, lights = lights, shade = shade, shake = { s.X, s.Y }, pets = { one.now(), two.now() } })
end
local function seq(s) local r = {} for _, k in s.Keypoints do table.insert(r, { k.Time, if type(k.Value) == "number" then k.Value else { k.Value.R, k.Value.G, k.Value.B } }) end return r end
local bursts = {}
for _, b in emits do local p, q = b.e._p, b.at
	table.insert(bursts, { t = b.t, n = b.n, at = { q.X, q.Y, q.Z }, texture = p.Texture, color = seq(p.Color), size = seq(p.Size), alpha = seq(p.Transparency), life = { p.Lifetime.Min, p.Lifetime.Max }, speed = { p.Speed.Min, p.Speed.Max }, drag = p.Drag, up = p.Acceleration.Y, add = p.LightEmission }) end
local top = 0 for _, f in frames do top = math.max(top, #f.parts) end
fs.writeFile(out, serde.encode("json", { frames = frames, bursts = bursts, hit = HIT, cam = c, hidden = two.hidden }))
print(fx, family, best or "", "попадание", string.format("%.2f", HIT), "деталей разом", top, "частиц", #bursts)
