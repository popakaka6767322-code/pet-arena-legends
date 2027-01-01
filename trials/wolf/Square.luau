-- Площадь на экране игрока: мостовая, выбор первого питомца, спутники всех игроков и порталы к занятиям.
-- Форма земли и места в trials/common/Plaza.luau, ход игры в init.client.luau.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Catch = require(script.Parent.Catch)
local Effects = require(script.Parent.Effects)
local Glow = require(script.Parent.Glow)
local Hero = require(script.Parent.Hero)
local Hunt = require(script.Parent.Hunt)
local Nature = require(script.Parent.Nature)
local Rocks = require(script.Parent.Rocks)
local Scenery = require(script.Parent.Scenery)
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

-- Выбор первого питомца. Постаменты у каждого игрока свои: выбрал, и они уходят под мостовую.

local ALTAR = 1.55 -- верх постамента над мостовой
local seats = {} :: { any }
for _, prop in Layout.props do
	if prop.island == Plaza.id and prop.kind == "Altar" then
		local solid = disk(CFrame.new(prop.x, 0, prop.z), FLOOR + 1.35, 4.6, Enum.Material.SmoothPlastic, Color3.new())
		solid.Transparency, solid.CanCollide = 1, true
		table.insert(seats, { x = prop.x, z = prop.z, prop = prop, solid = solid, look = Vector3.zAxis })
	end
end
local PINK, GOLD = Color3.fromRGB(255, 150, 180), Ui.gold

local function sizeOf(species: string, level: number): number
	local first = Hunt.size(1)
	return (first + (Hunt.size(math.min(level, 40)) - first) * 0.4) * Hunt.kinds[species].body -- на площади питомцы растут меньше, чтобы не закрывать вид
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

-- Ставит на постаменты питомцев из list. act(вид) зовут, когда игрок подошёл и нажал.
function Square.seat(list: { string }, act: (string) -> ())
	for index, species in list do
		local seat = seats[index]
		seat.body = Stage.body(species, { name = Hunt.heroes[species].name, size = sizeOf(species, 1), reach = 70 })
		seat.body.label.TextColor3 = GOLD
		seat.point = stone(Vector3.one, CFrame.new(seat.x, FLOOR + 5, seat.z), Enum.Material.Air, Color3.new())
		seat.point.Transparency = 1
		seat.prompt = prompt(seat.point, Enum.KeyCode.E, Enum.KeyCode.ButtonX, 13, "Познакомиться", Hunt.heroes[species].name, function()
			act(species)
		end)
	end
end

local function sink(seat)
	seat.gone = true
	seat.solid:Destroy()
	while not Scenery.models[seat.prop] do -- предметы площади ещё собираются
		task.wait(0.2)
	end
	local model = Scenery.models[seat.prop]
	local from = model:GetPivot()
	Glow.spray("smoke", CFrame.new(seat.x, FLOOR + 0.8, seat.z), { count = 16, life = { 0.7, 1.4 }, speed = { 3, 7 }, size = { 1.6, 2.8, 3.6 }, seen = { 0, 0.4, 0 }, color = Color3.fromRGB(190, 180, 164), spread = 80, area = Vector3.new(9, 0.3, 9) })
	Glow.each(1.1, function(t)
		model:PivotTo(from * CFrame.new(0, -5 * t * t, 0))
	end, nil, function()
		Scenery.models[seat.prop] = nil
		model:Destroy()
	end)
end

-- Выбор сделан: остальные питомцы пропадают, середина площади освобождается.
function Square.clear()
	for index, seat in seats do
		if seat.prompt then
			seat.prompt:Destroy()
			seat.prompt = nil
			task.delay(0.5 + 0.2 * index, function()
				seat.point:Destroy()
				if seat.body then
					vanish(seat.body)
					seat.body = nil
				end
				sink(seat)
			end)
		end
	end
end

-- Сияние под питомцем на постаменте цвета стихии.
local function shine(seat)
	Glow.quad("dot", Color3.new(1, 1, 1), 1e7, function(t)
		if seat.body then
			return CFrame.new(seat.x, FLOOR + 0.4 + ALTAR + 0.12, seat.z), 10, 10, 0.34 + 0.08 * math.sin(t * 1e7 * 1.7)
		end
		return nil, 0, 0, 0
	end)
	task.spawn(function()
		while seat.body do
			if Stage.near(Vector3.new(seat.x, FLOOR, seat.z), 120) > 0 then
				Glow.spray("ember", CFrame.new(seat.x, FLOOR + 2, seat.z), { count = 2, life = { 1.2, 2.2 }, speed = { 2, 5 }, size = { 0.5, 0.35, 0 }, color = Stage.family(seat.body.species).light, spread = 12, area = Vector3.new(7, 0.3, 7), pull = Vector3.yAxis * 1.2 })
			end
			task.wait(0.3)
		end
	end)
end

-- Спутники: свой и чужие

local mine = nil :: any -- спутник этого игрока
local HOP = 0.55 -- столько секунд он спрыгивает с постамента

-- Питомец появляется рядом с человечком. owner: имя хозяина над чужим питомцем.
local function bring(species: string, level: number, root: BasePart?, owner: string?): any
	local from = if root then root.CFrame * CFrame.new(4, 0, 5) else middle * CFrame.new(0, 0, Plaza.ARRIVAL[2])
	local pal = { x = from.X, z = from.Z, look = if root then root.CFrame.LookVector else -Vector3.zAxis, speed = 0, hop = nil :: number? } :: any
	pal.body = Stage.body(species, { name = "", size = sizeOf(species, level), reach = if owner then 60 else 45 })
	if owner then
		Ui.outline(Ui.text({ Position = UDim2.fromOffset(0, 22), Size = UDim2.new(1, 0, 0, 17), Text = owner, TextTruncate = Enum.TextTruncate.AtEnd, TextColor3 = Color3.fromRGB(206, 210, 230) }, 14, pal.body.label.Parent))
	end
	Stage.place(pal.body, pal.x, pal.z, pal.look, 0)
	return pal
end
-- Рост и подпись: имя цвета редкости и уровень.
local function sign(pal, level: number, rank: number)
	pal.level, pal.rank = level, rank
	pal.body.size = sizeOf(pal.body.species, level)
	pal.body.label.Text, pal.body.label.TextColor3 = `{Hunt.heroes[pal.body.species].name}  {level}`, Catch.color(rank)
	pal.body.label.Parent.AlwaysOnTop = false -- в толпе имена не просвечивают сквозь дома и арки
	if pal.prompt then
		pal.prompt.MaxActivationDistance = 6 + 5.5 * pal.body.size -- точка над головой: у большого она дальше
	end
end

local function stroke(pal)
	local creature = pal.body.creature
	Stage.act(pal.body, "Buff", 0.15, 1.15, 1.1)
	for index = 0, 2 do
		task.delay(index * 0.22, function()
			if not pal.body.gone then
				Effects.float(creature, "♥", PINK, index == 1)
			end
		end)
	end
end

-- Сервер покажет этого питомца остальным игрокам.
local told = ""
function Square.tell(species: string, level: number, rank: number)
	local word = `{species} {level} {rank}`
	if word ~= told then
		told = word
		ReplicatedStorage.Pal:FireServer(species, level, rank)
	end
end

-- Кто идёт за игроком. Стоял на постаменте: спрыгивает оттуда.
function Square.follow(species: string, level: number, rank: number)
	if mine and mine.body.species ~= species then
		vanish(mine.body)
		mine = nil
	end
	if not mine then
		for _, seat in seats do
			if seat.body and seat.body.species == species then
				mine = { x = seat.x, z = seat.z, look = seat.look, speed = 0, hop = 0, body = seat.body }
				seat.body = nil
			end
		end
		if not mine then
			mine = bring(species, level, (Hero.get()))
			Effects.enter(mine.body.creature, familyOf(species))
		end
		local pal = mine
		pal.prompt = prompt(pal.body.tag, Enum.KeyCode.F, Enum.KeyCode.ButtonY, 9, "Погладить", Hunt.heroes[species].name, function()
			if os.clock() >= pal.body.busy then
				stroke(pal)
				Sfx.play("heal", 1.2)
				ReplicatedStorage.Pal:FireServer()
			end
		end)
	end
	sign(mine, level, rank)
	Square.tell(species, level, rank)
end

-- Не даёт спутнику стоять внутри предметов, постаментов и хозяина.
local function aside(pal, x: number, z: number, root: BasePart): (number, number)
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
		if not seat.gone then
			push(seat.x, seat.z, 6)
		end
	end
	push(root.Position.X, root.Position.Z, 2.5 + 1.5 * pal.body.size)
	return x, z
end

local function toward(look: Vector3, way: Vector3, share: number): Vector3
	local mixed = look:Lerp(way, math.min(1, share))
	return if mixed.Magnitude > 0.05 then mixed.Unit else look:Cross(Vector3.yAxis).Unit -- смотрел ровно назад
end

local function stepPal(pal, dt: number, root: BasePart)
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
		pal.hop += dt / HOP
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
		x, z = aside(pal, x, z, root)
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

-- Другие игроки: сервер рассказывает, кто за кем ходит (Pal, PalLevel, PalRank у игрока), где идёт питомец, считаем сами.

local CROWD = 10 -- больше чужих питомцев сразу не показываем: слабому телефону тяжело
local guests = {} :: { [Player]: any }
local hunting = false -- сам игрок на охоте

-- Вспышка там, где кто-то ушёл в портал или вернулся. Днём одного света не видно, поэтому в ней и плотные детали.
local function flash(at: Vector3)
	local kit = Effects.kit
	local matter = table.clone(kit.matter.Air)
	matter.color = Color3.fromRGB(table.unpack((Plaza.PORTALS[1] :: any).color))
	for _, portal in Plaza.PORTALS :: { any } do
		local gate = Vector3.new(portal.x, at.Y, portal.z)
		if (gate - at).Magnitude < 16 then
			matter.color = Color3.fromRGB(table.unpack(portal.color))
			at = gate + (middle.Position * Vector3.new(1, 0, 1) + Vector3.yAxis * at.Y - gate).Unit * 3 -- перед завесой: за ней ничего не видно
		end
	end
	matter.light = matter.color:Lerp(Color3.new(1, 1, 1), 0.55)
	local ground = Stage.ground(at.X, at.Z)
	kit.flare(at + Vector3.yAxis * 2, matter, 13, 0.55)
	kit.wave(CFrame.new(ground + Vector3.yAxis * 0.1), matter, 15, 0.8)
	for index = 1, 12 do -- лучи вверх
		local angle, tall = index * 2.4, 9 + index * 5 % 7
		local base = CFrame.new(ground + Vector3.new(math.cos(angle), 0, math.sin(angle)) * (2.4 + index % 3 * 1.1)) * CFrame.Angles(math.pi / 2, 0, index)
		kit.show("Ray", if index % 2 == 0 then kit.bright(matter) else matter, 0.75, function(t)
			local thin = 0.34 * math.sin(math.min(1, t * 1.1) * math.pi) + 0.01
			return base, Vector3.new(thin, thin, tall / 10 * Glow.out(t)), 0.15 + t * 0.7
		end, index % 4 * 0.06)
	end
	-- dot и ember уже светятся в порталах: новая картинка в первый миг показалась бы белым квадратом
	Glow.quad("dot", matter.light, 0.7, function(t)
		return Glow.facing(at + Vector3.yAxis), 14 + 18 * Glow.out(t), 14 + 18 * Glow.out(t), (1 - t) ^ 1.3
	end, nil, { bright = 2.2, near = 4, thick = 0.5 })
	Glow.spray("ember", CFrame.new(at), { count = 30, life = { 0.7, 1.4 }, speed = { 9, 24 }, size = { 2.2, 1.6, 0 }, color = matter.light, bright = 1.8, drag = 2.5, spread = 180, near = 2, area = Vector3.new(3, 5, 3) })
	Glow.lamp(at, matter.color, 36, 5, 0.9)
end

local function part(guest)
	if guest.pal then
		vanish(guest.pal.body)
		guest.pal = nil
	end
end

-- Кто из игроков на площади и с кем: смотрим несколько раз в секунду.
local function meet(me: Vector3)
	local near = {}
	for player, guest in guests do
		if player.Parent ~= Players then -- вышел из игры
			part(guest)
			guests[player] = nil
		end
	end
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if player == Players.LocalPlayer or not root then
			continue
		end
		local hunts = character:GetAttribute("Beast") == true -- он сейчас на охоте
		local guest = guests[player]
		if not guest then
			guest = { hunts = hunts, strokes = player:GetAttribute("Strokes") }
			guests[player] = guest
		elseif guest.hunts ~= hunts then
			guest.hunts, guest.back = hunts, not hunts
			flash(if hunts then guest.at or root.Position else root.Position)
		end
		guest.root = if hunts then nil else root
		if hunts then
			part(guest)
		else
			table.insert(near, { player = player, guest = guest, away = (root.Position - me).Magnitude - (if guest.pal then 12 else 0) }) -- уже показан: уступит только тому, кто заметно ближе
		end
	end
	table.sort(near, function(a, b)
		return a.away < b.away
	end)
	for index, one in near do
		local player, guest = one.player, one.guest
		local species, level, rank = player:GetAttribute("Pal"), player:GetAttribute("PalLevel"), player:GetAttribute("PalRank")
		local other = guest.pal and guest.pal.body.species ~= species
		if other or index > CROWD then
			part(guest)
		end
		if Hunt.heroes[species] and index <= CROWD then
			if not guest.pal then
				guest.pal = bring(species, level, guest.root, player.DisplayName)
				if other or guest.back then
					Effects.enter(guest.pal.body.creature, familyOf(species))
				end
			end
			if guest.pal.level ~= level or guest.pal.rank ~= rank then
				sign(guest.pal, level, rank)
			end
			if guest.strokes ~= player:GetAttribute("Strokes") and Stage.near(guest.pal.body.creature.cframe.Position, 90) > 0 then
				stroke(guest.pal)
			end
		end
		guest.strokes, guest.back = player:GetAttribute("Strokes"), false
	end
end

local met = 0
local function stepGuests(dt: number, me: Vector3)
	if hunting then
		return
	end
	met += dt
	if met > 0.2 then
		met = 0
		meet(me)
	end
	for _, guest in guests do
		if guest.root and guest.root.Parent then
			guest.at = guest.root.Position
			if guest.pal then
				stepPal(guest.pal, dt, guest.root)
			end
		end
	end
end

-- Игрок ушёл с площади: ни его питомец, ни чужие тут больше не нужны.
function Square.leave()
	hunting = true
	if mine then
		vanish(mine.body)
		mine = nil
	end
	for _, guest in guests do
		part(guest)
	end
	table.clear(guests)
end

-- Игрок вернулся.
function Square.back()
	hunting = false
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
	stepGuests(dt, if root then root.Position else middle.Position)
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
			if seat.prompt then
				seat.prompt.Enabled = free
			end
		end
	end
	if not root then
		return
	end
	if mine then
		stepPal(mine, dt, root)
		mine.prompt.Enabled = free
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
