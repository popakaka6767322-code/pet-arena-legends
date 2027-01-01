-- Площадь на экране игрока: мостовая, питомцы на постаментах, спутник, который ходит следом, и порталы к занятиям.
-- Форма земли и места в trials/common/Plaza.luau, ход игры в init.client.luau.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Effects = require(script.Parent.Effects)
local Glow = require(script.Parent.Glow)
local Hero = require(script.Parent.Hero)
local Hunt = require(script.Parent.Hunt)
local Nature = require(script.Parent.Nature)
local Rocks = require(script.Parent.Rocks)
local Sfx = require(script.Parent.Sfx)
local Stage = require(script.Parent.Stage)
local Ui = require(script.Parent.Ui)
local Plaza = require(ReplicatedStorage.Plaza)
local Data = require(ReplicatedStorage.Shared.Data)
local Layout = require(ReplicatedStorage.Shared.Layout)

local Square = {}

local FLOOR = Plaza.FLOOR
local middle = CFrame.new(Plaza.X, 0, Plaza.Z)
local folder = Ui.make("Folder", { Name = "Square" }, Workspace)
local rocks = Rocks(Layout, Plaza.id)

-- Мостовая: камни кольцами, каждый своего оттенка и чуть своей высоты. Ходят по невидимым ровным кругам над ними.

local function stone(size: Vector3, at: CFrame, material: Enum.Material, color: Color3): any
	return Ui.make("Part", { Size = size, CFrame = at, Material = material, Color = color, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false }, folder)
end
-- Круг с верхом на высоте top.
local function disk(at: CFrame, top: number, radius: number, material: Enum.Material, color: Color3): any
	local made = stone(Vector3.new(4, radius * 2, radius * 2), at * CFrame.new(0, top - 2, 0) * CFrame.Angles(0, 0, math.pi / 2), material, color)
	made.Shape = Enum.PartType.Cylinder
	return made
end
-- По этому кругу ходят, его не видно.
local function walk(at: CFrame, top: number, radius: number)
	local floor = disk(at, top, radius, Enum.Material.SmoothPlastic, Color3.new())
	floor.Transparency, floor.CanCollide, floor.CanQuery = 1, true, true
	Stage.floor(floor)
end

local PALE, DARK, WARM = Color3.fromRGB(176, 168, 152), Color3.fromRGB(104, 104, 116), Color3.fromRGB(166, 152, 128)
local RINGS = { -- от какого радиуса до какого, сколько камней, цвет, материал
	{ 11.6, 17, 18, PALE, Enum.Material.Limestone },
	{ 17, 19.2, 30, DARK, Enum.Material.Slate },
	{ 19.2, 25.6, 24, WARM, Enum.Material.Limestone },
	{ 25.6, 32, 30, PALE, Enum.Material.Limestone },
	{ 32, 34.4, 48, DARK, Enum.Material.Slate },
	{ 34.4, 41, 36, WARM, Enum.Material.Limestone },
	{ 41, 47.6, 42, PALE, Enum.Material.Limestone },
	{ 47.6, 54, 48, WARM, Enum.Material.Limestone },
}
local function pave()
	local random = Random.new(4)
	local function shade(color: Color3): Color3
		local times = random:NextNumber(0.84, 1.1)
		return Color3.new(math.min(1, color.R * times), math.min(1, color.G * times), math.min(1, color.B * times * random:NextNumber(0.96, 1.03)))
	end
	disk(middle, FLOOR + 0.12, Plaza.PAVED - 0.5, Enum.Material.Slate, Color3.fromRGB(66, 66, 76))
	for number, ring in RINGS do
		local from, to, count = ring[1], ring[2], ring[3]
		local turn = number * 0.37
		for index = 1, count do
			local wide = 2 * to * math.tan(math.pi / count) - 0.22
			stone(
				Vector3.new(wide, 1, to - from - 0.2),
				middle * CFrame.Angles(0, turn + index * 2 * math.pi / count, 0) * CFrame.new(0, FLOOR - 0.12 + random:NextNumber(-0.04, 0.05), (from + to) / 2),
				ring[5],
				shade(ring[4])
			)
		end
	end
	for index = 1, 64 do -- бордюр, у порталов разорван
		local angle = index * 2 * math.pi / 64
		local open = false
		for _, portal in Plaza.PORTALS :: { any } do
			open = open or math.abs((angle - portal.angle + math.pi) % (2 * math.pi) - math.pi) < 0.3
		end
		if not open then
			stone(Vector3.new(5.4, 1.7, 1.9), middle * CFrame.Angles(0, angle, 0) * CFrame.new(0, FLOOR + 0.1 + random:NextNumber(-0.06, 0.06), 55.3), Enum.Material.Slate, shade(Color3.fromRGB(132, 128, 126)))
		end
	end
	-- середина: светлый круг с золотой каймой
	disk(middle, FLOOR + 0.3, 11.4, Enum.Material.Slate, Color3.fromRGB(84, 84, 98))
	disk(middle, FLOOR + 0.36, 10.7, Enum.Material.Metal, Color3.fromRGB(206, 158, 76))
	disk(middle, FLOOR + 0.4, 10.2, Enum.Material.Limestone, Color3.fromRGB(156, 150, 144))
	walk(middle, FLOOR + 0.4, Plaza.PAVED - 0.6)
	for _, portal in Plaza.PORTALS :: { any } do -- под порталом две ступени
		local at = CFrame.new(portal.x, 0, portal.z)
		for step, radius in { 19.5, 16.5 } do
			local top = FLOOR + 0.4 + step * (Plaza.STEP - 0.4) / 2
			disk(at, top, radius, Enum.Material.Cobblestone, if step == 1 then Color3.fromRGB(122, 120, 122) else Color3.fromRGB(150, 144, 136))
			walk(at, top + 0.02, radius)
		end
	end
end

-- Питомцы на постаментах

local ALTAR = 1.55 -- верх постамента над мостовой
local seats = {} :: { any }
for index, spot in Plaza.SEATS do
	seats[index] = { x = Plaza.X + spot[1], z = Plaza.Z + spot[2], look = Vector3.zAxis }
end
local PINK, GOLD = Color3.fromRGB(255, 150, 180), Ui.gold

local function sizeOf(species: string, level: number): number
	local first = Hunt.size(1)
	return (first + (Hunt.size(level) - first) * 0.4) * Hunt.kinds[species].body -- на площади питомцы растут меньше, чтобы не закрывать вид
end
local function familyOf(species: string): string
	return Data.species[species].family
end
local function prompt(parent: Instance, key: Enum.KeyCode, pad: Enum.KeyCode, reach: number, action: string, object: string, act: () -> ()): ProximityPrompt
	local made = Ui.make("ProximityPrompt", {
		ActionText = action,
		ObjectText = object,
		KeyboardKeyCode = key,
		GamepadKeyCode = pad,
		MaxActivationDistance = reach,
		RequiresLineOfSight = false,
		Style = Enum.ProximityPromptStyle.Custom, -- рисует Prompts.luau
	}, parent)
	made.Triggered:Connect(act)
	return made
end
local function vanish(body)
	Effects.kit.puff(body.creature:middle(), Stage.family(body.species), 16, 1.5, 9)
	Stage.remove(body)
end

-- Кто стоит на постаментах: list из { вид, уровень }. word: что с ним можно сделать, act(вид) зовут по нажатию.
function Square.seat(list: { { any } }, word: string, act: (string) -> ())
	for index, seat in seats do
		local want = list[index]
		if seat.body and (not want or want[1] ~= seat.body.species) then
			vanish(seat.body)
			seat.body = nil
		end
		if seat.point then
			seat.point:Destroy()
			seat.point = nil
		end
		if want then
			local species, level = want[1], want[2]
			seat.body = seat.body or Stage.body(species, { name = "", size = sizeOf(species, level), reach = 70 })
			seat.body.size = sizeOf(species, level)
			seat.body.label.Text, seat.body.label.TextColor3 = Hunt.heroes[species].name, GOLD
			seat.point = stone(Vector3.one, CFrame.new(seat.x, FLOOR + 5, seat.z), Enum.Material.Air, Color3.new())
			seat.point.Transparency = 1
			prompt(seat.point, Enum.KeyCode.E, Enum.KeyCode.ButtonX, 13, word, `{Hunt.heroes[species].name}, ур. {level}`, function()
				act(species)
			end)
		end
	end
end

-- Сияние над занятым постаментом цвета стихии.
local function shine(seat)
	Glow.quad("dot", Color3.new(1, 1, 1), 1e7, function(t)
		if seat.body then
			return CFrame.new(seat.x, FLOOR + 0.4 + ALTAR + 0.12, seat.z), 10, 10, 0.34 + 0.08 * math.sin(t * 1e7 * 1.7)
		end
		return nil, 0, 0, 0
	end)
	task.spawn(function()
		while true do
			if seat.body and Stage.near(Vector3.new(seat.x, FLOOR, seat.z), 120) > 0 then
				Glow.spray("ember", CFrame.new(seat.x, FLOOR + 2, seat.z), { count = 2, life = { 1.2, 2.2 }, speed = { 2, 5 }, size = { 0.5, 0.35, 0 }, color = Stage.family(seat.body.species).light, spread = 12, area = Vector3.new(7, 0.3, 7), pull = Vector3.yAxis * 1.2 })
			end
			task.wait(0.3)
		end
	end)
end

-- Спутник

local pal = nil :: any
local hopped = 0.55 -- столько секунд он спрыгивает с постамента

local function stroke()
	if not pal or os.clock() < pal.body.busy then
		return
	end
	local creature = pal.body.creature
	Stage.act(pal.body, "Buff", 0.15, 1.15, 1.1)
	Sfx.play("heal", 1.2)
	for index = 0, 2 do
		task.delay(index * 0.22, function()
			if pal and pal.body.creature == creature then
				Effects.float(creature, "♥", PINK, index == 1)
			end
		end)
	end
end

-- Кто идёт за игроком. Стоял на постаменте: спрыгивает оттуда. nil: никто.
function Square.follow(species: string?, level: number)
	if pal and pal.body.species ~= species then
		pal.prompt:Destroy()
		vanish(pal.body)
		pal = nil
	end
	if not species then
		return
	end
	if not pal then
		local root = Hero.get()
		local from = if root then root.CFrame * CFrame.new(4, 0, 5) else middle * CFrame.new(0, 0, Plaza.ARRIVAL[2])
		pal = { x = from.X, z = from.Z, look = if root then root.CFrame.LookVector else -Vector3.zAxis, speed = 0, hop = nil :: number? }
		for _, seat in seats do
			if seat.body and seat.body.species == species then
				pal.x, pal.z, pal.look, pal.hop, pal.body = seat.x, seat.z, seat.look, 0, seat.body
				seat.body = nil
			end
		end
		if not pal.body then
			pal.body = Stage.body(species, { name = "", size = sizeOf(species, level), reach = 45 })
			Stage.place(pal.body, pal.x, pal.z, pal.look, 0)
			Effects.enter(pal.body.creature, familyOf(species))
		end
		pal.prompt = prompt(pal.body.tag, Enum.KeyCode.F, Enum.KeyCode.ButtonY, 9, "Погладить", Hunt.heroes[species].name, stroke)
	end
	pal.body.size = sizeOf(species, level)
	pal.body.label.Text, pal.body.label.TextColor3 = `{Hunt.heroes[species].name}  {level}`, Ui.white
end

-- Не даёт спутнику стоять внутри предметов, постаментов и игрока.
local function aside(x: number, z: number, root: BasePart): (number, number)
	local function push(cx: number, cz: number, r: number)
		local dx, dz = x - cx, z - cz
		local away = math.max(math.sqrt(dx * dx + dz * dz), 0.01)
		if away < r then
			x, z = cx + dx / away * r, cz + dz / away * r
		end
	end
	for _, rock in rocks do
		push(rock.x, rock.z, rock.r + 1.6)
	end
	for _, seat in seats do
		push(seat.x, seat.z, 6)
	end
	push(root.Position.X, root.Position.Z, 2.5 + 1.5 * pal.body.size)
	return x, z
end

local function toward(look: Vector3, way: Vector3, share: number): Vector3
	local mixed = look:Lerp(way, math.min(1, share))
	return if mixed.Magnitude > 0.05 then mixed.Unit else look:Cross(Vector3.yAxis).Unit -- смотрел ровно назад
end

local function stepPal(dt: number, root: BasePart)
	local body = pal.body
	local facing = root.CFrame.LookVector * Vector3.new(1, 0, 1)
	facing = if facing.Magnitude > 0.1 then facing.Unit else pal.look
	local right = facing:Cross(Vector3.yAxis)
	local goal = root.Position + right * (3 + 2.4 * body.size) - facing * (0.5 + 0.5 * body.size) -- сбоку: сзади он закрыл бы камеру
	local dx, dz = goal.X - pal.x, goal.Z - pal.z
	local away = math.sqrt(dx * dx + dz * dz)
	if away > 70 then -- игрок перенёсся
		pal.x, pal.z, away = goal.X, goal.Z, 0
	end
	local high = 0
	if pal.hop then
		pal.hop += dt / hopped
		if pal.hop >= 1 then
			pal.hop = nil
			Effects.kit.puff(body.creature.cframe.Position, Stage.family(body.species), 10, 1.2, 7)
		else
			high = ALTAR * (1 - pal.hop) + 9 * pal.hop * (1 - pal.hop)
		end
	end
	local way = if away > 0.1 then Vector3.new(dx, 0, dz) / away else pal.look
	pal.going = away > (if pal.going then 1 else 4.5)
	local want = if pal.hop then 15 elseif pal.going then math.clamp(away * 2.4, 3, 28) else 0
	pal.speed += math.clamp(want - pal.speed, -70 * dt, 45 * dt)
	local x, z = pal.x + way.X * pal.speed * dt, pal.z + way.Z * pal.speed * dt
	if not pal.hop then
		x, z = aside(x, z, root)
	end
	local moved = math.sqrt((x - pal.x) ^ 2 + (z - pal.z) ^ 2) / math.max(dt, 1e-3)
	pal.seen = (pal.seen or 0) + (moved - (pal.seen or 0)) * math.min(1, dt * 12) -- походка без дёрганья
	if pal.seen > 2 then
		pal.look = toward(pal.look, Vector3.new(x - pal.x, 0, z - pal.z).Unit, dt * 9)
	elseif not pal.going then
		pal.look = toward(pal.look, facing, dt * 3)
	end
	pal.x, pal.z = x, z
	Stage.place(body, x, z, pal.look, dt, high, nil, Hunt.kinds[body.species].stands)
	Stage.walk(body, pal.seen, pal.hop ~= nil)
end

-- Порталы

local gates = {}
local enter: (any) -> ()
local function stepGates(root: BasePart)
	for _, gate in gates do
		local at = gate.at:PointToObjectSpace(root.Position)
		if math.abs(at.X) < 8 and math.abs(at.Z) < 2 and at.Y < 20 then
			if not gate.inside then
				gate.inside = true
				enter(gate.portal)
			end
		elseif math.abs(at.Z) > 5 or math.abs(at.X) > 11 then
			gate.inside = false
		end
	end
end

local spouts = {}
for _, prop in Layout.props do
	if prop.island == Plaza.id and prop.kind == "Fountain" then
		table.insert(spouts, CFrame.new(prop.x, prop.y + 10.2 * prop.scale, prop.z))
	end
end

-- act(portal из Plaza.PORTALS): игрок вошёл в портал.
function Square.start(act: (any) -> ())
	enter = act
	pave()
	for index, portal in Plaza.PORTALS :: { any } do
		local color = Color3.fromRGB(table.unpack(portal.color))
		local gate = Nature.portal(portal.x, portal.z, portal.angle, color, portal.title, portal.note)
		gate.open = portal.open == true
		gates[index] = { portal = portal, at = gate.base, inside = false }
	end
	task.spawn(function()
		local began = os.clock()
		while not Glow.ready() and os.clock() - began < 90 do
			task.wait(0.3)
		end
		for _, seat in seats do
			shine(seat)
		end
		for _, at in spouts do
			Glow.spray("drop", at, { rate = 34, seconds = 1e7, life = { 0.9, 1.3 }, speed = { 9, 13 }, size = { 0.5, 0.42, 0.2 }, seen = { 1, 0.9, 0 }, color = Color3.fromRGB(206, 240, 255), spread = 17, pull = Vector3.yAxis * -30, along = true })
			Glow.spray("smoke", at * CFrame.new(0, -7.6, 0), { rate = 5, seconds = 1e7, life = { 1, 1.8 }, speed = { 1, 2 }, size = { 1.5, 2.6, 3.4 }, seen = { 0, 0.22, 0 }, color = Color3.fromRGB(226, 244, 252), spread = 60, area = Vector3.new(8, 0.3, 8) })
		end
	end)
end

-- free: окна закрыты, можно нажимать и входить в порталы.
function Square.step(dt: number, free: boolean)
	local root = Hero.get()
	for _, seat in seats do
		if seat.body then
			local look = Vector3.zAxis
			if root then
				local to = Vector3.new(root.Position.X - seat.x, 0, root.Position.Z - seat.z)
				if to.Magnitude > 1 and to.Magnitude < 24 then
					look = to.Unit
				end
			end
			seat.look = toward(seat.look, look, dt * 3)
			Stage.place(seat.body, seat.x, seat.z, seat.look, dt, ALTAR)
			Stage.walk(seat.body, 0)
			seat.point.ProximityPrompt.Enabled = free
		end
	end
	if not root then
		return
	end
	if pal then
		stepPal(dt, root)
		pal.prompt.Enabled = free
	end
	if free then
		stepGates(root)
		local away = (root.Position - middle.Position) * Vector3.new(1, 0, 1)
		if away.Magnitude > 150 or root.Position.Y < -12 then -- уплыл в море
			(root.Parent :: Model):PivotTo(middle * CFrame.new(Plaza.ARRIVAL[1], FLOOR + 4, Plaza.ARRIVAL[2]))
		end
	end
end

return Square
