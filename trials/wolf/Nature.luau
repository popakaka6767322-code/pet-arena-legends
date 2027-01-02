-- Живая часть острова охоты и площади: мост, водопад, сияние в арках, мелкая зелень вокруг игрока и свет, который плавно
-- меняется от солнечной долины к древнему лесу и закатным скалам. Форма земли и места предметов в Isle.luau, Plaza.luau
-- и Ring.luau.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Creature = require(script.Parent.Creature)
local Glow = require(script.Parent.Glow)
local Music = require(script.Parent.Music)
local Scenery = require(script.Parent.Scenery)
local Sfx = require(script.Parent.Sfx)
local Stage = require(script.Parent.Stage)
local Ui = require(script.Parent.Ui)
local Isle = require(ReplicatedStorage.Isle)
local Plaza = require(ReplicatedStorage.Plaza)
local Ring = require(ReplicatedStorage.Ring)
local Land = require(ReplicatedStorage.Shared.Land)
local Layout = require(ReplicatedStorage.Shared.Layout)

local Nature = {}

local FOREVER = 1e7 -- столько секунд живут водопад и сияние арок
local folder = Instance.new("Folder")
folder.Name = "Nature"
folder.Parent = Workspace

-- Три части острова, площадь и арена: название, музыка, свет, дымка, то, что летает в воздухе, и насколько виден закат.
local ZONES = {
	{
		name = "Светлая долина",
		note = "Здесь звери 1–3 уровня",
		music = "GreenHills",
		light = { ClockTime = 14.4, Brightness = 2.9, Ambient = Color3.fromRGB(96, 104, 124), OutdoorAmbient = Color3.fromRGB(132, 142, 158) },
		air = { Density = 0.27, Haze = 1.2, Glare = 0.2, Color = Color3.fromRGB(202, 226, 246), Decay = Color3.fromRGB(150, 176, 206) },
		mote = Color3.fromRGB(255, 244, 190),
	},
	{
		name = "Древний лес",
		note = "Здесь звери 4–6 уровня",
		music = "OldForest",
		light = { ClockTime = 15.9, Brightness = 2.5, Ambient = Color3.fromRGB(78, 98, 92), OutdoorAmbient = Color3.fromRGB(108, 132, 116) },
		air = { Density = 0.36, Haze = 1.9, Glare = 0.3, Color = Color3.fromRGB(178, 216, 178), Decay = Color3.fromRGB(104, 142, 116) },
		mote = Color3.fromRGB(190, 255, 120),
	},
	{
		name = "Закатные скалы",
		note = "Здесь звери 7–9 уровня. Дорога с огнями ведёт к логову вепря",
		music = "FireMountains",
		light = { ClockTime = 17.62, Brightness = 2.45, Ambient = Color3.fromRGB(122, 96, 126), OutdoorAmbient = Color3.fromRGB(162, 126, 144) },
		air = { Density = 0.4, Haze = 3.4, Glare = 0.8, Color = Color3.fromRGB(250, 178, 164), Decay = Color3.fromRGB(160, 104, 160) },
		mote = Color3.fromRGB(255, 160, 80),
		dusk = 1,
	},
	{
		name = "Площадь",
		note = "",
		music = "Square",
		light = { ClockTime = 16.9, Brightness = 2.7, Ambient = Color3.fromRGB(112, 104, 130), OutdoorAmbient = Color3.fromRGB(146, 134, 152) },
		air = { Density = 0.3, Haze = 1.8, Glare = 0.5, Color = Color3.fromRGB(240, 208, 200), Decay = Color3.fromRGB(150, 130, 180) },
		mote = Color3.fromRGB(255, 226, 150),
		dusk = 0.55,
	},
	{
		name = "Арена",
		note = "",
		music = "FireMountains",
		light = { ClockTime = 17.72, Brightness = 2.5, Ambient = Color3.fromRGB(112, 84, 122), OutdoorAmbient = Color3.fromRGB(150, 112, 140) },
		air = { Density = 0.34, Haze = 2.8, Glare = 0.7, Color = Color3.fromRGB(246, 160, 150), Decay = Color3.fromRGB(140, 86, 156) },
		mote = Color3.fromRGB(255, 140, 60),
		dusk = 1,
	},
}
-- Сколько в этом месте от каждой из них.
local function zonesAt(x: number, z: number): { number }
	if Ring.here(x) then
		return { 0, 0, 0, 0, 1 }
	elseif Plaza.here(z) then
		return { 0, 0, 0, 1, 0 }
	end
	local valley, wood, rock = Isle.zones(x, z)
	return { valley, wood, rock, 0, 0 }
end

local function part(size: Vector3, at: CFrame, material: Enum.Material, color: Color3): BasePart
	return Ui.make("Part", { Size = size, CFrame = at, Material = material, Color = color, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false }, folder)
end

-- Мост

local SPAN = { long = 34, deck = 3.2 } -- у модели: длина и высота настила
local function buildBridge()
	local bridge = Isle.BRIDGE
	local base = CFrame.lookAlong(Vector3.new(bridge.x, bridge.y, bridge.z), Vector3.new(bridge.dx, 0, bridge.dz))
	local long = bridge.long * 2
	local deck = part(Vector3.new(bridge.wide * 2, 1, long), base * CFrame.new(0, -0.5, 0), Enum.Material.Wood, Color3.new()) -- по ней ходят, её не видно
	deck.Transparency, deck.CanQuery, deck.CastShadow = 1, true, false
	Stage.floor(deck)
	local random = Random.new(3)
	local function pier(x: number, along: number, wide: number, thick: number) -- у модели камни под настилом висят: кладка до дна
		for index = 0, 3 do
			local size = Vector3.new(wide * random:NextNumber(0.95, 1.12), 2.9, thick * random:NextNumber(0.95, 1.12)) * (1 + index * 0.05)
			local at = base * CFrame.new(x, 0.35 - SPAN.deck - index * 2.8 - size.Y / 2, along) * CFrame.Angles(0, random:NextNumber(-0.06, 0.06), 0)
			local shade = random:NextNumber(0.88, 1.1)
			part(Vector3.new(size.X, size.Y, size.Z), at, Enum.Material.Slate, Color3.fromRGB(122 * shade, 124 * shade, 100 * shade))
		end
	end
	for _, side in { -1, 1 } do
		for _, along in { -18.4, -8.6, 8.6, 18.4 } do
			pier(side * 7.2, along, 2.7, 2.6)
		end
	end
	for x = -7.6, 7.6, 3.8 do
		pier(x, 0, 3.7, 5.4)
	end
	task.spawn(function() -- две одинаковые половины встык
		for _, side in { -1, 1 } do
			local at = base * CFrame.new(0, -SPAN.deck, side * long / 4)
			local half = Creature.still("WoodBridge", at)
			for _, piece in half:GetDescendants() do
				if piece:IsA("BasePart") then
					local from, squeeze = at:ToObjectSpace(piece.CFrame), long / 2 / SPAN.long
					piece.Size *= Vector3.new(1, 1, squeeze)
					piece.CFrame = at * CFrame.new(from.X, from.Y, from.Z * squeeze)
				end
			end
			half.Parent = folder
		end
	end)
end

-- Водопад: изогнутые ленты с бегущей водой, внизу пена и водяная пыль.

local function buildFalls()
	local falls = Isle.FALLS
	local function sheet(color: Color3, side: number, out: number, width: number, speed: number, thick: number, seen: number)
		local top = Vector3.new(falls.x + side, falls.top + 0.5, falls.z - 3)
		local foot = Vector3.new(falls.x + side, Isle.SEA - 1, falls.z + 9 + out)
		Glow.beam("stream", color, FOREVER, function(_, beam, first, last)
			if beam.Width0 == width then
				return -- всё уже стоит на месте, картинка бежит сама
			end
			local function at(place: Vector3, way: Vector3): CFrame
				local across = Vector3.xAxis
				return CFrame.fromMatrix(place, way, across, way:Cross(across))
			end
			first.WorldCFrame, last.WorldCFrame = at(top, Vector3.zAxis), at(foot, -Vector3.yAxis)
			beam.CurveSize0, beam.CurveSize1 = 9 + out, 24
			beam.Width0, beam.Width1 = width, width * 1.12
			beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1 - seen * 0.4), NumberSequenceKeypoint.new(0.12, 1 - seen), NumberSequenceKeypoint.new(1, 1 - seen) })
		end, nil, { segments = 24, long = 22, speed = speed, thick = thick })
	end
	sheet(Color3.fromRGB(70, 150, 180), 0, 0, falls.wide + 3, 0.9, 1, 1)
	sheet(Color3.fromRGB(140, 214, 232), 0.4, 0.7, falls.wide + 1, 1.25, 0.9, 0.9)
	sheet(Color3.fromRGB(240, 252, 255), -2.6, 1.4, falls.wide * 0.55, 1.6, 0.7, 0.75)
	sheet(Color3.fromRGB(240, 252, 255), 3.4, 1.5, falls.wide * 0.5, 1.75, 0.7, 0.7)
	local foot = CFrame.new(falls.x, Isle.SEA + 1, falls.z + 11)
	Glow.spray("smoke", foot, { rate = 15, seconds = FOREVER, life = { 1.8, 3.4 }, speed = { 3, 7 }, size = { 5, 10, 15 }, seen = { 0, 0.34, 0 }, color = Color3.fromRGB(232, 246, 252), spread = 40, drag = 0.6, thick = 0.9, area = Vector3.new(falls.wide + 4, 1, 5), spin = 20 })
	Glow.spray("drop", foot, { rate = 22, seconds = FOREVER, life = { 0.5, 0.9 }, speed = { 12, 20 }, size = { 0.9, 0.6, 0.2 }, seen = { 1, 0.8, 0 }, color = Color3.fromRGB(226, 246, 255), spread = 38, pull = Vector3.yAxis * -44, along = true, area = Vector3.new(falls.wide + 2, 1, 4) })
end

-- Лучи солнца сквозь кроны: над полянами леса и рядом с древними деревьями.

local function buildRays()
	local random = Random.new(8)
	local function ray(x: number, z: number)
		local foot = Vector3.new(x, Isle.ground(x, z) - 1, z)
		local top = foot + Vector3.new(-17, 46, 9)
		local width, seen, turn = random:NextNumber(7, 15), random:NextNumber(0.18, 0.32), random:NextNumber(0, 6)
		Glow.beam("thread", Color3.fromRGB(255, 214, 120), FOREVER, function(_, beam, first, last)
			first.WorldPosition, last.WorldPosition = top, foot
			beam.Width0, beam.Width1 = width * 0.6, width
			local now = seen * (0.75 + 0.25 * math.sin(os.clock() * 0.5 + turn))
			beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 1 - now), NumberSequenceKeypoint.new(0.8, 1 - now * 0.8), NumberSequenceKeypoint.new(1, 1) })
		end, nil, { face = true, segments = 8, thick = 0 })
	end
	for _, spot in Isle.SPOTS do
		if spot[2] < 150 and spot[2] > -118 then
			for _ = 1, 3 do
				ray(spot[1] + random:NextNumber(-0.7, 0.7) * spot[3], spot[2] + random:NextNumber(-0.7, 0.7) * spot[3])
			end
		end
	end
	for _, prop in Layout.props do
		if prop.kind == "AncientTree" then
			local angle = random:NextNumber(0, 6.28)
			ray(prop.x + math.cos(angle) * 22, prop.z + math.sin(angle) * 22)
		end
	end
end

-- Сияние в проёме арки. Открытая горит, закрытая тёмная и разгорается, когда её открывают.

local curtains: { () -> () }? = {} -- завесы ждут, пока нарисуются картинки света
-- x, z, turn: где в Layout.props стоит арка. title и note: надпись над ней. У ответа меняют open.
function Nature.portal(x: number, z: number, turn: number, color: Color3, title: string, note: string)
	local arch = nil :: any
	for _, prop in Layout.props do
		if prop.kind == "Arch" and prop.x == x and prop.z == z then
			arch = prop
		end
	end
	local base = CFrame.new(x, arch.y, z) * CFrame.Angles(0, turn, 0)
	local gate = { open = false, lit = 0, color = color, stones = {} :: { BasePart }, base = base, sign = nil :: TextLabel? }
	local top = part(Vector3.one, base * CFrame.new(0, 13.5, -11), Enum.Material.Air, color) -- перед проёмом: выше её закроет цель вверху экрана, ближе столбы арки
	top.Transparency = 1
	local sign = Ui.make("BillboardGui", { Size = UDim2.fromScale(20, 5), LightInfluence = 0, MaxDistance = 200 }, top)
	Ui.outline(Ui.text({ Size = UDim2.fromScale(1, 0.6), Text = title, TextColor3 = color:Lerp(Color3.new(1, 1, 1), 0.55) }, 100, sign), 2)
	local line = Ui.text({ Position = UDim2.fromScale(0, 0.62), Size = UDim2.fromScale(1, 0.34), Text = note }, 60, sign)
	Ui.outline(line, 1.5)
	gate.sign = line
	local lamp = Ui.make("PointLight", { Color = color, Range = 34, Brightness = 0 }, part(Vector3.one, base * CFrame.new(0, 10, -3), Enum.Material.Air, color))
	lamp.Parent.Transparency = 1
	Glow.each(FOREVER, function()
		gate.lit += math.clamp((if gate.open then 1 else 0) - gate.lit, -1 / 60, 1 / 90)
		lamp.Brightness = gate.lit
		sign.Enabled = (Workspace.CurrentCamera.CFrame.Position - top.Position).Magnitude > 20 -- вплотную надпись закрыла бы полэкрана
		for _, stone in gate.stones do
			stone.Color = Color3.fromRGB(58, 60, 72):Lerp(color, gate.lit)
		end
	end)
	task.spawn(function() -- камни в столбах арки
		while not Scenery.models[arch] do
			task.wait(0.2)
		end
		for _, stone in Scenery.models[arch]:GetChildren() do
			if stone.Name == "Glow" then
				stone:ClearAllChildren()
				stone.TextureContent = Content.none
				stone.Material = Enum.Material.Neon
				stone.CastShadow = false
				table.insert(gate.stones, stone)
			end
		end
	end)
	local function curtain(picture: string, tint: Color3, depth: number, width: number, speed: number, seen: number, long: number)
		Glow.beam(picture, tint, FOREVER, function(_, beam, first, last)
			local function at(y: number): CFrame
				return base * CFrame.fromMatrix(Vector3.new(0, y, depth), Vector3.yAxis, Vector3.xAxis, -Vector3.zAxis)
			end
			first.WorldCFrame, last.WorldCFrame = at(-0.5), at(21.5)
			beam.Width0, beam.Width1 = width, width
			local now = seen * gate.lit
			beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1 - now), NumberSequenceKeypoint.new(0.72, 1 - now * 0.8), NumberSequenceKeypoint.new(1, 1) })
		end, nil, { segments = 10, long = long, speed = speed, thick = 0.35 })
	end
	local white = color:Lerp(Color3.new(1, 1, 1), 0.6)
	local function hang()
		curtain("whirl", color, 0.3, 17, 0.16, 0.85, 20)
		curtain("whirl", color:Lerp(Color3.new(), 0.3), 0.8, 16.5, -0.1, 0.8, 28)
		curtain("stream", white, -0.2, 16, 0.3, 0.3, 16)
		Glow.quad("dot", white, FOREVER, function(t)
			return base * CFrame.new(0, 10, -0.5) * CFrame.Angles(math.pi / 2, 0, 0), 19, 21 + math.sin(t * FOREVER * 1.4), 0.3 * gate.lit
		end)
	end
	if curtains then
		table.insert(curtains, hang)
	else
		hang()
	end
	task.spawn(function()
		while true do
			if gate.lit > 0.5 and Stage.near(base.Position, 260) > 0 then
				Glow.spray("ember", base * CFrame.new(0, 8, -0.6) * CFrame.Angles(-math.pi / 2, 0, 0), { count = 3, life = { 1.4, 2.6 }, speed = { 2, 5 }, size = { 0.9, 0.5, 0 }, color = white, spread = 30, area = Vector3.new(14, 0.5, 15), pull = Vector3.yAxis * 1.4 })
			end
			task.wait(0.25)
		end
	end)
	return gate
end
local gates = {}
-- Какая по счёту арка в Isle.ARCHES и горит ли она.
function Nature.gate(index: number, open: boolean)
	gates[index].open = open
end

-- Вход в логово вепря: поперёк дороги стоит скала. Когда вепрь просыпается, она уходит под землю.

local DOOR = { size = 0.95, deep = 36, seconds = 3.6 }
local door = { open = false, down = 0, model = nil :: Model?, note = nil :: TextLabel? }
local function buildDoor()
	local spot = Isle.DOOR
	local base = CFrame.new(spot.x, spot.y - 3, spot.z) * CFrame.Angles(0, spot.turn, 0)
	local front = CFrame.new(spot.x - 12, spot.y, spot.z) -- отсюда приходит игрок
	local top = part(Vector3.one, front * CFrame.new(0, 10, 0), Enum.Material.Air, Color3.new())
	top.Transparency = 1
	local sign = Ui.make("BillboardGui", { Size = UDim2.fromScale(24, 6), LightInfluence = 0, MaxDistance = 300 }, top)
	local gold = Color3.fromRGB(255, 206, 120)
	Ui.outline(Ui.text({ Size = UDim2.fromScale(1, 0.58), Text = "Логово Древнего вепря", TextColor3 = gold }, 100, sign), 2.5)
	local note = Ui.text({ Position = UDim2.fromScale(0, 0.6), Size = UDim2.fromScale(1, 0.36), Text = "" }, 70, sign)
	Ui.outline(note, 2)
	door.note = note
	task.spawn(function()
		local model = Creature.still("RidgeTwin", base)
		model.WorldPivot = base
		model:ScaleTo(DOOR.size)
		model:PivotTo(base)
		model.Parent = folder
		door.model = model
	end)
	local last = os.clock()
	Glow.each(FOREVER, function()
		local now = os.clock()
		local step = math.min(0.1, now - last) / DOOR.seconds
		last = now
		sign.Enabled = not door.open and (Workspace.CurrentCamera.CFrame.Position - top.Position).Magnitude > 27 -- вплотную закрыла бы полэкрана, там говорит подсказка
		local goal = if door.open then 1 else 0
		if door.down == goal or not door.model then
			return
		end
		door.down = if goal == 0 then 0 else math.min(1, door.down + step) -- закрывается сразу: игрок в это время на площади
		local shiver = if door.down > 0 and door.down < 1 then math.sin(os.clock() * 70) * 0.12 else 0
		door.model:PivotTo(base * CFrame.new(shiver, -DOOR.deep * door.down * door.down, 0))
	end)
end
-- level: с какого уровня пускают
function Nature.door(open: boolean, level: number)
	local spot = Isle.DOOR
	local foot = CFrame.new(spot.x, spot.y, spot.z)
	local note = door.note :: TextLabel
	note.Text = `Откроется, когда питомец дорастёт до {level} уровня`
	if open and not door.open and Stage.near(foot.Position, 400) > 0 then
		Sfx.play("thunder", 0.6)
		Glow.spray("smoke", foot, { rate = 40, seconds = DOOR.seconds, life = { 1.2, 2.4 }, speed = { 4, 11 }, size = { 5, 10, 14 }, seen = { 0, 0.55, 0 }, color = Color3.fromRGB(226, 178, 150), spread = 60, drag = 1.4, thick = 0.9, area = Vector3.new(12, 1, 32), spin = 30 })
	end
	door.open = open
end

-- Зелень: кусками по 48 стадов, стоит только то, что рядом с камерой. Мелкие предметы вдалеке тоже прячем: телефону они ни к чему.

local PATCH, NEAR, AWAY = 48, 130, 165
local FAR = { AncientTree = math.huge, Cliff = math.huge, Pillar = math.huge, Arch = math.huge, BoarDen = math.huge, TuskLeft = math.huge, RidgeTall = math.huge, RidgeTwin = math.huge, RidgeLow = 420, GorgeEdge = 420, Column = 420, ValleyTree = 380, Spruce = 380, BoulderSlate = 340, OldWall = 420 }
local SMALL = 260 -- остальные видно отсюда
local patches, found = {}, {}
local function sortFlora()
	local plants = Isle.flora()
	table.move(Plaza.flora(Layout.props), 1, 1e4, #plants + 1, plants)
	for _, plant in plants do
		local i, j = plant.x // PATCH, plant.z // PATCH
		local key = i * 1000 + j
		if not found[key] then
			found[key] = { x = (i + 0.5) * PATCH, z = (j + 0.5) * PATCH, plants = {}, folder = nil :: Folder?, models = {} }
			table.insert(patches, found[key])
		end
		table.insert(found[key].plants, plant)
	end
end
local function grow(patch)
	local home = Instance.new("Folder")
	patch.folder = home
	for index, plant in patch.plants do
		local at = CFrame.new(plant.x, plant.y, plant.z) * CFrame.Angles(0, plant.yaw, 0)
		local model = Creature.still(plant.kind, at)
		model.WorldPivot = at
		model:ScaleTo(plant.scale)
		model:PivotTo(at)
		for _, piece in model:GetChildren() do
			if piece:IsA("BasePart") then
				piece.CastShadow = false
			end
		end
		model.Parent = home
		patch.models[index] = model
		if index % 8 == 0 then
			task.wait()
		end
	end
end
-- Трава и кусты вплотную к камере прячутся: иначе у самой земли смотришь сквозь листья.
local hidden = {}
function Nature.part(eye: Vector3)
	local now = {}
	for i = (eye.X - 5) // PATCH, (eye.X + 5) // PATCH do
		for j = (eye.Z - 5) // PATCH, (eye.Z + 5) // PATCH do
			local patch = found[i * 1000 + j]
			for index, model in if patch then patch.models else {} do
				local plant = patch.plants[index]
				if (plant.x - eye.X) ^ 2 + (plant.z - eye.Z) ^ 2 < (2 + 1.8 * plant.scale) ^ 2 and eye.Y < plant.y + 1 + 3 * plant.scale then
					now[model] = true
				end
			end
		end
	end
	for _, list in { hidden, now } do
		for model in list do
			if hidden[model] ~= now[model] then
				for _, piece in model:GetChildren() do
					if piece:IsA("BasePart") then
						piece.LocalTransparencyModifier = if now[model] then 1 else 0
					end
				end
			end
		end
	end
	hidden = now
end

local homes = {} -- [предмет] = папка, куда его поставила Scenery: у площади и острова они разные
local function tend(eye: Vector3)
	for _, patch in patches do
		local away = math.max(math.abs(patch.x - eye.X), math.abs(patch.z - eye.Z))
		if away < NEAR then
			if not patch.folder then
				task.spawn(grow, patch)
			end
			(patch.folder :: Folder).Parent = folder
		elseif away > AWAY and patch.folder then
			patch.folder.Parent = nil
		end
	end
	for _, prop in Layout.props do
		local model = Scenery.models[prop]
		if model then
			local away = math.sqrt((prop.x - eye.X) ^ 2 + (prop.z - eye.Z) ^ 2) - (FAR[prop.kind] or SMALL)
			if away > 20 and model.Parent then
				homes[prop] = model.Parent
				model.Parent = nil
			elseif away < 0 and not model.Parent then
				model.Parent = homes[prop]
			end
		end
	end
end

-- Свет

local air, motes, cloud
local current, seen = 0, {}
-- Смесь частей по долям.
local function blend(field: string, key: string, parts: { number }): any
	local first = (ZONES[1] :: any)[field][key]
	if type(first) == "number" then
		local sum = 0
		for index, zone in ZONES :: { any } do
			sum += zone[field][key] * parts[index]
		end
		return sum
	end
	local r, g, b = 0, 0, 0
	for index, zone in ZONES :: { any } do
		local color = zone[field][key]
		r += color.R * parts[index]
		g += color.G * parts[index]
		b += color.B * parts[index]
	end
	return Color3.new(r, g, b)
end
-- Закат в скалах: зарево кольцом по горизонту. Дымка Roblox на слабом компьютере неба не красила, а это видно и там.
local DUSK_SIDES, DUSK_AWAY = 16, 1100
local DUSK = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 196, 108)),
	ColorSequenceKeypoint.new(0.2, Color3.fromRGB(255, 142, 104)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(230, 106, 152)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(124, 86, 176)),
})
local dusk, glows, glowing = nil :: any, {}, -1

local function buildDusk()
	dusk = part(Vector3.one, CFrame.new(), Enum.Material.Air, Color3.new())
	dusk.Transparency = 1
	local wide = 2 * DUSK_AWAY * math.tan(math.pi / DUSK_SIDES)
	for index = 1, DUSK_SIDES do
		local angle = index / DUSK_SIDES * math.pi * 2
		local x, z = math.cos(angle) * DUSK_AWAY, math.sin(angle) * DUSK_AWAY
		glows[index] = Ui.make("Beam", {
			Attachment0 = Ui.make("Attachment", { Position = Vector3.new(x, -60, z) }, dusk),
			Attachment1 = Ui.make("Attachment", { Position = Vector3.new(x, 860, z) }, dusk),
			FaceCamera = true,
			Segments = 12,
			Width0 = wide,
			Width1 = wide,
			LightInfluence = 0,
			LightEmission = 0,
			Color = DUSK,
			Enabled = false,
		}, dusk)
	end
end

-- share: 0 дневное небо, 1 закат.
local function glow(eye: Vector3, share: number)
	dusk.CFrame = CFrame.new(eye.X, 0, eye.Z)
	share = math.round(share * 50) / 50
	if share == glowing then
		return
	end
	glowing = share
	local veil = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1 - 0.97 * share),
		NumberSequenceKeypoint.new(0.25, 1 - 0.9 * share),
		NumberSequenceKeypoint.new(0.6, 1 - 0.6 * share),
		NumberSequenceKeypoint.new(1, 1),
	})
	for _, beam in glows do
		beam.Transparency, beam.Enabled = veil, share > 0
	end
end

local function shine(x: number, z: number, say: (string, string) -> ())
	local parts = zonesAt(x, z)
	for key in ZONES[1].light do
		(Lighting :: any)[key] = blend("light", key, parts)
	end
	for key in ZONES[1].air do
		air[key] = blend("air", key, parts)
	end
	for index, zone in ZONES do
		if parts[index] > 0.6 and current ~= index then
			current = index
			Music.place(zone.music)
			motes.Color = ColorSequence.new(zone.mote)
			if not seen[index] then
				seen[index] = true
				if index == 2 or index == 3 then -- про площадь и долину и так всё ясно
					say(zone.name, zone.note)
				end
			end
		end
	end
end

-- Каждый кадр. x, z: где игрок, say: крупная надпись.
local wait = 0
function Nature.step(x: number, z: number, dt: number, say: (string, string) -> ())
	wait -= dt
	if wait > 0 then
		return
	end
	wait = 0.2
	shine(x, z, say)
	local parts, sunset = zonesAt(x, z), 0
	for index, zone in ZONES :: { any } do
		sunset += parts[index] * (zone.dusk or 0)
	end
	local eye = Workspace.CurrentCamera.CFrame.Position
	tend(eye)
	glow(eye, sunset)
	cloud.CFrame = CFrame.new(x, Land.height(x, z) + 9, z)
end

function Nature.start()
	air = Lighting:WaitForChild("Atmosphere")
	buildDusk()
	cloud = part(Vector3.new(90, 18, 90), CFrame.new(), Enum.Material.Air, Color3.new())
	cloud.Transparency = 1
	motes = Ui.make("ParticleEmitter", {
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		LightEmission = 1,
		Rate = 20,
		Lifetime = NumberRange.new(4, 7),
		Speed = NumberRange.new(0.4, 1.6),
		SpreadAngle = Vector2.new(180, 180),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.34), NumberSequenceKeypoint.new(1, 0) }),
	}, cloud)
	buildBridge()
	buildDoor()
	sortFlora()
	task.spawn(function()
		Glow.prepare()
		local began = os.clock()
		while not Glow.ready() and os.clock() - began < 90 do
			task.wait(0.3)
		end
		buildFalls()
		buildRays()
		local waiting = curtains :: { () -> () }
		curtains = nil
		for _, hang in waiting do
			hang()
		end
	end)
	local function gate(index: number, color: Color3, title: string, note: string)
		local spot = Isle.ARCHES[index]
		gates[index] = Nature.portal(spot[1], spot[2], spot[3], color, title, note)
	end
	gate(1, Color3.fromRGB(70, 226, 190), "Площадь", "Вернуться с охоты")
	gate(2, Color3.fromRGB(176, 120, 255), "Следующий остров", "Ещё строится")
	Nature.gate(1, true)
end

return Nature
