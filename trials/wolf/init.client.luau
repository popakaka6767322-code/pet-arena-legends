-- Проба «Ты сам чудовище». На площади игрок человечком выбирает питомца, и тот ходит за ним. В портале охоты игрок
-- превращается в своего питомца: волка, голема, дрейка или того, кого поймал. В портале боёв бьётся им же с другим игроком
-- или с компьютером, см. Duel.luau. Здесь камера, управление и ход игры.
if not game:IsLoaded() then
	game.Loaded:Wait()
end

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Land = require(ReplicatedStorage.Shared.Land)
local Layout = require(ReplicatedStorage.Shared.Layout)
local Isle = require(ReplicatedStorage.Isle)
local Plaza = require(ReplicatedStorage.Plaza)
local Ring = require(ReplicatedStorage.Ring)
Isle.raise(Land, Layout) -- раньше всех, кто рисует острова
Plaza.raise(Land, Layout)
Ring.raise(Land, Layout)

local Arena = require(script.Arena)
local Catch = require(script.Catch)
local Creature = require(script.Creature)
local Duel = require(script.Duel)
local Effects = require(script.Effects)
local Gem = require(script.Gem)
local Hero = require(script.Hero)
local Hud = require(script.Hud)
local Hunt = require(script.Hunt)
local Music = require(script.Music)
local Nature = require(script.Nature)
local Pets = require(script.Pets)
local Prompts = require(script.Prompts)
local Rocks = require(script.Rocks)
local Scene = require(script.Scene)
local Scenery = require(script.Scenery)
local Screen = require(script.Screen)
local Sfx = require(script.Sfx)
local Show = require(script.Show)
local Square = require(script.Square)
local Stage = require(script.Stage)
local Ui = require(script.Ui)

local player = Players.LocalPlayer
local rocks = Rocks(Layout, Isle.id) -- одни на все попытки: что сломано, то сломано
local place = Isle.place(rocks)
local world = Hunt.new(place, Hunt.order[1]) -- на площади отсюда берём только отряд: кто пойман и как вырос
local hunting = false -- игрок на острове, а не на площади
local dueling = false -- игрок на арене
local playing = false -- охота идёт
local chosen = false -- стартовый питомец выбран
local moving = false -- игрок переносится через портал

-- Экран

local hud = Ui.make("Frame", { Name = "Hud", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false }, Ui.gui) -- нужно только на охоте
local only = Ui.make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, hud) -- а это не нужно на арене
Hud.build(hud, only)
local touch = Screen.touch
-- w, h: размер, x, y: от правого нижнего угла до середины
local BUTTONS = if touch
	then {
		{ name = "bite", w = 72, h = 72, x = 54, y = 52 },
		{ name = "heavy", w = 62, h = 62, x = 129, y = 47 },
		{ name = "first", w = 52, h = 52, x = 166, y = 125 },
		{ name = "second", w = 52, h = 52, x = 108, y = 128 },
		{ name = "best", w = 62, h = 62, x = 45, y = 133 },
		{ name = "dash", w = 50, h = 50, x = 251, y = 42 },
		{ name = "jump", w = 50, h = 50, x = 223, y = 100, icon = "jump" },
		{ name = "net", w = 52, h = 52, x = 192, y = 42, icon = "net" },
	}
	else {
		{ name = "bite", key = "ЛКМ", w = 76, h = 60, x = 52, y = 88 },
		{ name = "heavy", key = "ПКМ", w = 68, h = 60, x = 130, y = 88 },
		{ name = "first", key = "Q", w = 52, h = 52, x = 168, y = 150 },
		{ name = "second", key = "E", w = 52, h = 52, x = 110, y = 150 },
		{ name = "best", key = "R", w = 64, h = 62, x = 46, y = 155 },
		{ name = "dash", key = "Shift", w = 50, h = 40, x = 151, y = 34 },
		{ name = "jump", key = "Пробел", w = 50, h = 40, x = 95, y = 34, icon = "jump" },
		{ name = "net", key = "F", w = 50, h = 40, x = 39, y = 34, icon = "net" },
	}
local draw = {}
for _, info in BUTTONS :: { any } do
	info.parent = if info.name == "net" then only else hud
	draw[info.name] = Hud.button(info)
end
Screen.keys({
	[Enum.UserInputType.MouseButton1] = "bite",
	[Enum.UserInputType.MouseButton2] = "heavy",
	[Enum.KeyCode.Space] = "jump",
	[Enum.KeyCode.LeftShift] = "dash",
	[Enum.KeyCode.Q] = "first",
	[Enum.KeyCode.E] = "second",
	[Enum.KeyCode.R] = "best",
	[Enum.KeyCode.F] = "net",
	[Enum.KeyCode.Tab] = "swap",
	[Enum.KeyCode.ButtonR2] = "bite",
	[Enum.KeyCode.ButtonL2] = "heavy",
	[Enum.KeyCode.ButtonA] = "jump",
	[Enum.KeyCode.ButtonB] = "dash",
	[Enum.KeyCode.ButtonX] = "first",
	[Enum.KeyCode.ButtonY] = "second",
	[Enum.KeyCode.ButtonL1] = "best",
	[Enum.KeyCode.ButtonR1] = "net",
	[Enum.KeyCode.ButtonSelect] = "swap",
})
local swap = Hud.corner("Сменить", "swap")
local yield = Hud.corner("Сдаться", "flag", Gem.red)

local function clock(seconds: number): string
	return string.format("%d:%02d", seconds // 60, seconds % 60)
end

-- Под кнопкой «Сменить»: кто отдыхает после поражения и сколько ещё.
local resting = {}
local function drawRest()
	local count = 0
	for _, hero in world.pack do
		local left, row = Hunt.tired(world, hero), resting[hero]
		if left > 0 and not row then
			local words
			row, words = Hud.rest(hero)
			words.Name = "Left"
			resting[hero] = row
		end
		if row then
			row.Visible = left > 0
			row.Position = UDim2.fromOffset(if touch then 10 else 14, Hud.restTop + 40 * count)
			row.Left.Text = `отдых {clock(math.ceil(left))}`
			count += if left > 0 then 1 else 0
		end
	end
end

-- О каждом питомце коротко: для знакомства.
local ABOUT = {
	AshWolf = { "Быстрый. Бьёт сериями", "и поджигает", "Подходит вплотную" },
	StoneGolem = { "Медленный и крепкий.", "Бросает валуны", "Тяжело приземляется" },
	RiverDrake = { "Стреляет издалека", "и замедляет льдом", "Вблизи уязвим" },
	ShadowPanther = { "Самая быстрая.", "Бьёт из мрака", "Мало здоровья" },
	Sabertooth = { "Хищник бури.", "Оглушает рыком", "Подходит вплотную" },
	StormGriffin = { "Падает с неба", "и сдувает врагов", "Мало здоровья" },
	Cerberus = { "Три пасти, тёмное", "пламя и вой", "Немного медленный" },
	FrostBear = { "Крепкий. Морозит", "и колет льдом", "Медленный" },
	RuneRhino = { "Самый крепкий.", "Таранит насквозь", "Медленно бьёт" },
}

-- Стрелка вокруг середины экрана показывает, где ближайшая добыча, когда рядом никого, а когда проснулся вепрь, где его логово.
local HUNGER = Color3.fromRGB(255, 190, 90)
local scent = Ui.icon("arrow", { AnchorPoint = Vector2.one / 2, Size = UDim2.fromOffset(38, 38), ImageColor3 = HUNGER, Visible = false }, hud)

local function nameOf(beast): string
	return beast.name or (if beast.species == "GoblinRaider" then "гоблин" else "кобольд")
end

-- Кто сейчас бьётся с игроком: о нём полоса сверху.
local function rival()
	local you, best, near = world.you, nil, 60
	for _, beast in world.beasts do
		local away = math.sqrt((beast.x - you.x) ^ 2 + (beast.z - you.z) ^ 2)
		if (beast.kind == "rival" or beast.kind == "boss") and away < near and (beast.target == you or beast.calm < 6 or beast.down or beast.net) then
			best, near = beast, away
		end
	end
	return best
end

-- Игрок стоит у закрытого логова.
local function byDoor(): boolean
	return not world.boss and (world.you.x - Isle.DOOR.x) ^ 2 + (world.you.z - Isle.DOOR.z) ^ 2 < 26 ^ 2
end

local function goal(): string
	local you, wild = world.you, nil
	if not hunting then
		return if chosen and Duel.waiting then "Ждём соперника для боя" elseif chosen then "Войдите в портал и станете своим питомцем" else "Выберите питомца: подойдите к любому из трёх"
	end
	local foe = rival()
	if foe then
		return Catch.advice(world, foe)
	elseif byDoor() then
		return `Логово закрыто: нужен питомец {Hunt.BOSS_AT} уровня`
	end
	for _, beast in world.beasts do
		if Hunt.wanted(world, beast) and (not wild or beast.rarity > wild.rarity) then
			wild = beast
		end
	end
	if world.won then
		return "Остров ваш, арка за ареной зажглась. Можно охотиться дальше"
	elseif world.boss then
		return "Древний вепрь проснулся! Идите по красной стрелке, в скалах по дороге с огнями"
	elseif wild and you.level >= wild.level - 1 then
		return `На острове {wild.name}: идите на столб света и поймайте`
	elseif you.level == 1 then
		return "Побеждайте гоблинов и собирайте угли: это опыт"
	elseif you.level < Hunt.UNLOCK.second then
		return `На уровне {Hunt.UNLOCK.second} откроется {Hunt.heroes[you.species].second.name}`
	end
	return `Дальше от входа гоблины сильнее. На уровне {Hunt.BOSS_AT} откроется логово Древнего вепря`
end

-- Дикие питомцы справа сверху и подсказка.
local function drawBoard()
	local list, you = {}, world.you
	for _, beast in world.beasts do
		if beast.kind == "rival" then
			local away = math.round(math.sqrt((beast.x - you.x) ^ 2 + (beast.z - you.z) ^ 2) / 3) -- стадов в метры
			table.insert(list, { `{beast.name}, ур. {beast.level}`, Catch.color(beast.rarity), away })
		end
	end
	Hud.wilds(list)
	Hud.goal(goal())
end

-- Камера: своя, чтобы крутилась мышью без зажатой кнопки и отъезжала, когда волк растёт

local yaw, pitch = 0, -0.3
local zoom, field, focus = 1, 70, nil :: Vector3?

local function turn(dx: number, dy: number)
	yaw -= dx
	pitch = math.clamp(pitch - dy, -1.1, 0.35)
end

local dragging = nil -- палец, который крутит камеру
UserInputService.InputBegan:Connect(function(input, taken)
	if input.UserInputType == Enum.UserInputType.Touch and not taken and input.Position.X > Workspace.CurrentCamera.ViewportSize.X * 0.4 then
		dragging = dragging or input
	end
end)
UserInputService.InputChanged:Connect(function(input)
	if input == dragging then
		turn(input.Delta.X * 0.0075, input.Delta.Y * 0.006)
	elseif input.UserInputType == Enum.UserInputType.MouseMovement and UserInputService.MouseBehavior == Enum.MouseBehavior.LockCenter then
		turn(input.Delta.X * 0.0042, input.Delta.Y * 0.0036)
	elseif input.UserInputType == Enum.UserInputType.MouseWheel then
		zoom = math.clamp(zoom - input.Position.Z * 0.12, 0.65, 1.7)
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if input == dragging then
		dragging = nil
	end
end)

local stick = Vector3.zero -- правый стик геймпада
UserInputService.InputChanged:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.Thumbstick2 then
		stick = if input.Position.Magnitude > 0.15 then input.Position else Vector3.zero
	end
end)

local faded = {} -- деревья между камерой и волком становятся прозрачными
local CROWN = { Spruce = { 6, 5 }, ValleyTree = { 9, 12 }, AncientTree = { 22, 24 } } -- насколько ветки шире ствола и с какой высоты начинаются
local function clearView(from: Vector3, to: Vector3, more: number?)
	local along = Vector3.new(to.X - from.X, 0, to.Z - from.Z)
	local long = math.max(along.Magnitude, 0.1)
	along /= long
	local now = {}
	for _, rock in rocks do
		local x, z = rock.x - from.X, rock.z - from.Z
		local ahead, side = x * along.X + z * along.Z, math.abs(x * along.Z - z * along.X)
		local prop = Layout.props[rock.prop]
		local crown = CROWN[prop.kind]
		local wide = if crown and from.Y > prop.y + crown[2] * prop.scale then crown[1] * prop.scale else 0 -- под ветками мешает только ствол
		if ahead > -3 - wide - (more or 0) and ahead < long and side < rock.r + 3 + wide + (more or 0) * (1 - math.max(0, ahead) / long) then
			local model = Scenery.models[prop]
			if model then
				now[model] = true
			end
		end
	end
	for model in faded do
		if not now[model] then
			for _, part in model:GetDescendants() do
				if part:IsA("BasePart") then
					part.LocalTransparencyModifier = 0
				end
			end
		end
	end
	for model in now do
		if not faded[model] then
			for _, part in model:GetDescendants() do
				if part:IsA("BasePart") then
					part.LocalTransparencyModifier = 0.75
				end
			end
		end
	end
	faded = now
end

local near = 1 -- доля обычного расстояния до камеры
local soil = RaycastParams.new()
soil.FilterType = Enum.RaycastFilterType.Include
soil.FilterDescendantsInstances = { Workspace.Terrain }
-- На сколько поднять камеру, чтобы она не легла в траву.
local function sunk(at: Vector3): number
	local floor = math.max(0, Land.height(at.X, at.Z)) -- не ниже моря
	for _, side in { Vector3.zero, Vector3.xAxis, -Vector3.xAxis, Vector3.zAxis, -Vector3.zAxis } do -- земля в Roblox лежит не точно по расчёту
		local hit = Workspace:Raycast(at + side * 2.5 + Vector3.yAxis * 30, Vector3.yAxis * -60, soil)
		floor = if hit then math.max(floor, hit.Position.Y) else floor
	end
	return math.max(0, floor + 3 - at.Y)
end
local RAIL = 50.5 -- на арене камера не выезжает за круг: там чаши, знамёна и статуи
-- scene: мир охоты или боя питомцев
local function film(scene, dt: number)
	local you, body = scene.you, Show.body(scene.you)
	local prey = scene.net and scene.net.on
	if prey then -- пока держим сетку, камера смотрит на пойманного
		local turned = (math.atan2(you.x - prey.x, you.z - prey.z) - yaw + math.pi) % (2 * math.pi) - math.pi
		yaw += turned * math.min(1, dt * 4)
		pitch += (-0.32 - pitch) * math.min(1, dt * 3)
	end
	local size = Hunt.sizeOf(you)
	local bulk = math.max(0, body.creature:height() - 5.5 * size) -- голем вдвое выше волка: над ним и сбоку от него нужно больше места, иначе он закроет свои удары
	local target = body.creature.cframe.Position + Vector3.yAxis * (1.2 + 4.4 * size + 0.75 * bulk - you.y * 0.4)
	focus = if focus then focus:Lerp(target, math.min(1, dt * 16)) else target
	local speed = math.sqrt(you.vx ^ 2 + you.vz ^ 2)
	local wide = 70 + 10 * math.clamp(speed / Hunt.speed(you.level) - 0.4, 0, 1.2)
	field += (wide - field) * math.min(1, dt * 7)
	local camera = Workspace.CurrentCamera
	local look = CFrame.new(focus :: Vector3) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, 0)
	local side = 0.6 + 2.2 * size + 0.75 * bulk -- из-за плеча: чудовище не закрывает собой цель
	local back = look * CFrame.new(side, 0, (5.5 + 10 * size + 1.3 * bulk) * zoom)
	-- у отвесной скалы камера подъезжает ближе, на пологом склоне приподнимается
	local free, steps = 1, 12
	for step = 1, steps do
		local at = (focus :: Vector3):Lerp(back.Position, step / steps)
		if Land.height(at.X, at.Z) > at.Y + 3 or (dueling and (at.X - Ring.X) ^ 2 + (at.Z - Ring.Z) ^ 2 > RAIL ^ 2) then
			free = math.max(0.25, (step - 1.5) / steps)
			break
		end
	end
	near += (free - near) * math.min(1, dt * (if free < near then 14 else 3))
	back = CFrame.new((focus :: Vector3):Lerp(back.Position, near)) * back.Rotation
	if dueling then -- у края смотрим сверху, иначе питомец закроет весь экран
		back += Vector3.yAxis * (1 - near) * 6.5 * size
	end
	back += Vector3.yAxis * sunk(back.Position)
	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = field
	local shaken = Effects.shakeOffset(dt)
	if GuiService.ReducedMotionEnabled then -- игрок попросил в настройках Roblox меньше движения
		shaken = Vector3.zero
	end
	camera.CFrame = CFrame.lookAt(back.Position, look * Vector3.new(side, 0, 0)) * CFrame.new(shaken)
	if Scene.on then
		camera.CFrame, camera.FieldOfView = Scene.film(dt, camera.CFrame, field)
		clearView(Scene.view())
		Show.veil(you, camera.CFrame.Position, dt)
		return
	end
	clearView(back.Position, target)
	Nature.part(back.Position)
	Show.veil(you, back.Position, dt)
end

-- Куда бежать: стандартное управление Roblox, оно же рисует палочку на телефоне.
local controls = nil
task.spawn(function()
	local ok, got = pcall(function()
		return (require(player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule")) :: any):GetControls()
	end)
	if ok then
		controls = got
	else
		warn("Управление Roblox не отдалось, бегаем по клавишам WASD.", got)
	end
end)
local function wish(): Vector3
	if controls then
		return controls:GetMoveVector()
	end
	local function key(code: Enum.KeyCode): number
		return if UserInputService:IsKeyDown(code) then 1 else 0
	end
	return Vector3.new(key(Enum.KeyCode.D) - key(Enum.KeyCode.A), 0, key(Enum.KeyCode.S) - key(Enum.KeyCode.W))
end

local function read(you, net)
	local want = wish()
	local right, ahead = Vector3.new(math.cos(yaw), 0, -math.sin(yaw)), Vector3.new(-math.sin(yaw), 0, -math.cos(yaw))
	local go = right * want.X - ahead * want.Z
	local aim = ahead
	if touch then -- на телефоне целимся туда, куда бежим: крутить камеру третьим пальцем неудобно
		aim = if go.Magnitude > 0.2 then go.Unit else Vector3.new(you.fx, 0, you.fz)
	end
	return {
		mx = go.X,
		mz = go.Z,
		ax = aim.X,
		az = aim.Z,
		auto = touch,
		bite = Screen.wants("bite", true),
		heavy = Screen.wants("heavy"),
		dash = Screen.wants("dash"),
		jump = Screen.wants("jump"),
		first = Screen.wants("first"),
		second = Screen.wants("second"),
		best = Screen.wants("best"),
		net = Screen.wants("net") or (net ~= nil and net.on ~= nil and Screen.wants("bite")), -- затягивать сетку можно и ударом
	}
end

local NEWS = {
	AshWolf = { first = "поджигает всех перед вами", second = "бьёт всех вокруг места, куда упадёте" },
	StoneGolem = { first = "летит в цель и бьёт всех рядом с ней", second = "оглушает всех вокруг" },
	RiverDrake = { first = "отталкивает и замедляет всех перед вами", second = "стягивает врагов в одно место" },
	ShadowPanther = { first = "оглушает и замедляет всех вокруг", second = "бьёт всех вокруг места, куда упадёте" },
	Sabertooth = { first = "оглушает всех вокруг", second = "бьёт всех вокруг места, куда упадёте" },
	StormGriffin = { first = "сдувает всех перед вами", second = "оглушает всех вокруг места, куда упадёте" },
	Cerberus = { first = "поджигает всех перед вами", second = "оглушает и замедляет всех вокруг" },
	FrostBear = { first = "замедляет всех перед вами", second = "оглушает всех впереди" },
	RuneRhino = { first = "оглушает и замедляет всех вокруг", second = "сносит всех, до кого добежите" },
}
local ready, taught, told = false, false, {} -- про полную шкалу и про сетку крупно говорим только в первый раз
local RED = Color3.fromRGB(255, 104, 84)

local function she(beast): boolean
	return Hunt.heroes[beast.species] ~= nil and Hunt.heroes[beast.species].she == true
end

-- Сказать один раз за игру.
local function once(name: string, text: string, note: string, color: Color3?)
	if not told[name] then
		told[name] = true
		Screen.say(text, note, color)
	end
end

local function celebrate(event)
	task.wait(1.15) -- искра долетела
	local beast, hero = event.beast, Hunt.heroes[event.beast.species]
	local lines = {}
	for index, name in { "first", "second" } do
		lines[index] = `{hero[name].name}: {NEWS[beast.species][name]}`
	end
	lines[3] = `Ультимейт: {Hunt.best(world, beast.species).name}`
	Scene.prepare(beast.species)
	if Catch.card(beast, world.grown[beast.species][1], event.fresh, lines, world.you.species == beast.species) and not world.you.dead then
		Hunt.swap(world, beast.species)
		Show.swap(world)
	end
end

-- Упавшего сменил другой. Есть из кого выбирать: спрашиваем.
local function relay(fell: string)
	local name, free = Hunt.heroes[fell].name, 0
	for _, hero in world.pack do
		free += if Hunt.tired(world, hero) == 0 then 1 else 0
	end
	if free > 1 then
		Hunt.keep(world)
		local hero = Pets.choose(world, `{name} отдыхает. Кем продолжить?`, "Превратиться")
		if hero ~= world.you.species then
			Hunt.swap(world, hero)
			Show.swap(world)
		end
	else
		Screen.say(`{name} отдыхает`, `Вернётся через {clock(math.round(Hunt.tired(world, fell)))}. Теперь вы {Hunt.heroes[world.you.species].name}`)
	end
end

local function tell(event)
	local you, beast = world.you, event.beast
	local net = if touch then "зелёная кнопка" else "F"
	if beast == you and event.kind == "grow" then
		for name, level in Hunt.UNLOCK do
			if level == you.level then
				local key = if name == "first" then "Q" else "E"
				Screen.say(Hunt.heroes[you.species][name].name, `{if touch then "Новая кнопка" else `Клавиша {key}`}: {NEWS[you.species][name]}`)
				return
			end
		end
		Screen.say(`Уровень {you.level}`, if you.level == 3 then "Дальше от входа гоблины сильнее, и опыта в них больше" elseif you.level == 5 then "Мелкие деревья и камни теперь ломаются" else "")
	elseif beast == you and event.kind == "hurt" then
		Screen.pain(event.amount / you.max)
	elseif beast == you and event.kind == "die" then
		local wild = event.quits[1]
		local quit = if not wild then "" elseif wild ~= event.by then `{wild.name} уходит. ` elseif she(wild) then "Она уходит. " else "Он уходит. "
		Screen.say(if event.by then `Вас {if she(event.by) then "одолела" else "одолел"} {nameOf(event.by)}` else "Вы пали", `{quit}Часть опыта осталась там, где вы упали`, RED)
	elseif beast == you and event.kind == "back" then
		if event.fell then
			task.spawn(relay, event.fell)
		else
			Screen.say("Вы снова у входа", if #world.pack > 1 then "Остальные ещё отдыхают. Здоровья половина, ультимейт с нуля" else "Здоровья половина, ультимейт с нуля. Поймайте питомца, и он вас подменит")
		end
	elseif event.kind == "rested" then
		if not world.net then -- место под кольцо
			local hero = Hunt.heroes[event.species]
			Screen.say(`{hero.name} снова в строю`, if touch then "Превратиться: кнопка «Сменить»" else "Превратиться: Tab", Color3.fromRGB(140, 226, 130))
		end
	elseif event.kind == "appear" then
		Screen.say(beast.name, `{Catch.word(beast)}, уровень {beast.level}. {if Hunt.wanted(world, beast) then "Ищите столб света" else "Такой у вас уже есть"}`, Catch.color(beast.rarity))
	elseif event.kind == "gone" and not event.won then
		Screen.say(`{beast.name} {if she(beast) then "ушла" else "ушёл"}`, "Скоро придёт кто-нибудь ещё", Catch.color(beast.rarity))
	elseif event.kind == "fury" and beast.kind == "rival" then
		once("fury", "Питомец в ярости", "Бьёт чаще. Метка на его полосе: отсюда держит сетка", RED)
	elseif event.kind == "hurt" and event.by == you and Hunt.ripe(world, beast) and not beast.down then
		once("ripe", "Пора! Бросайте сетку", net, Show.NET)
	elseif event.kind == "down" then
		once("down", "Он без сил", `Накройте сеткой, пока не поздно: {net}`, Show.NET)
	elseif event.kind == "snare" then
		Screen.say("") -- место под кольцо
	elseif event.kind == "caught" then
		task.spawn(celebrate, event)
	elseif event.kind == "free" then
		Screen.say("Сетка порвана", "Он отдышался. Ослабьте его снова и жмите точнее", RED)
	elseif event.kind == "boss" then
		Screen.say("Древний вепрь проснулся", "Логово открыто, стрелка покажет дорогу. Победите его, и остров ваш", RED)
		Nature.door(true, Hunt.BOSS_AT)
	end
end

-- Площадь и порталы

-- Спутник идёт рядом, остальные пойманные стоят на постаментах, сколько поместится.
local function gather()
	Hud.dye(world.you.species)
	Square.follow(world.you.species, world.you.level, world.ranks[world.you.species] or 1)
end

-- Знакомство с одним из трёх стартовых.
local function meet(hero: string)
	local info, about = Hunt.heroes[hero], ABOUT[hero]
	Hud.dye(hero)
	local answer = Screen.ask(info.name, {
		`{about[1]} {about[2]}`,
		about[3],
		`Способности: {info.first.name}, {info.second.name}`,
		`Ультимейт: {Hunt.best(world, hero).name}`,
	}, { { "Выбрать" }, { "Назад", Ui.button } })
	if answer == 1 and not chosen then
		chosen = true
		world = Hunt.new(place, hero)
		gather()
		Square.clear()
		Sfx.tune(true)
		Screen.say(`{info.name} теперь с вами`, if touch then "Он ходит за вами. Портал охоты впереди" else "Он ходит за вами. Погладить: F. Портал охоты впереди")
		swap.Visible = true
	end
end

-- Новая охота с тем же отрядом. Кто отдыхал, продолжает отдыхать.
local function renew()
	Hunt.keep(world)
	local old = world
	world = Hunt.new(place, old.you.species, old.pack, old.ranks, old.grown)
	for hero in old.tired do
		local left = Hunt.tired(old, hero)
		world.tired[hero] = if left > 0 then left else nil
	end
	Square.tell(world.you.species, world.you.level, world.ranks[world.you.species] or 1) -- раньше человечка, чтобы другие не увидели прежнего питомца
end

-- Человечек снова на площади, камера за его спиной.
local function land()
	UserInputService.MouseBehavior = Enum.MouseBehavior.Default
	local camera, character = Workspace.CurrentCamera, player.Character :: Model
	local at = character:GetPivot()
	camera.FieldOfView = 70
	camera.CFrame = CFrame.lookAt((at * CFrame.new(0, 5, 14)).Position, at.Position + Vector3.yAxis * 2)
	camera.CameraType = Enum.CameraType.Custom
	camera.CameraSubject = character:FindFirstChildOfClass("Humanoid")
	Square.back()
	gather()
end
-- Сервер меняет человечка на зверя или обратно. Ждём, пока сменит.
local function become(beast: boolean)
	ReplicatedStorage.Transform:FireServer(beast)
	local began = os.clock()
	repeat
		task.wait(0.1)
		local character = player.Character
	until (character and character:FindFirstChild("HumanoidRootPart") and (character:GetAttribute("Beast") == true) == beast) or os.clock() - began > 8
end

local greeted = false -- как играть, рассказываем только в первый раз
local VEIL = Color3.fromRGB(206, 250, 238)
-- Перенос через портал: out с площади на охоту, иначе обратно. Человечка на зверя и обратно меняет сервер.
local function travel(out: boolean)
	if moving then
		return
	end
	moving, playing = true, false
	Sfx.play("thunder", 1.4)
	Screen.veil(1, 0.45, VEIL)
	renew()
	if out then
		Square.leave()
	else
		Show.clear()
	end
	become(out)
	hunting, hud.Visible, only.Visible, scent.Visible = out, out, true, false
	yaw, pitch, focus = 0, -0.3, nil
	Nature.gate(2, false)
	Nature.door(false, Hunt.BOSS_AT)
	if not out then
		land()
	end
	Hud.goal(goal())
	task.wait(0.9) -- остров и свет успевают смениться
	task.spawn(Screen.veil, 0, 0.7)
	if not out then
		moving = false
		return
	end
	Show.swap(world)
	for _, species in world.pack do
		Scene.prepare(species)
	end
	if not greeted then
		greeted = true
		task.wait(1)
		Screen.ask(Hunt.heroes[world.you.species].name, if touch
			then {
				"Слева на экране: бег. Справа: камера",
				"Большая кнопка: удар. Рядом с ней: тяжёлый удар",
				"Ослабьте дикого питомца и ловите сеткой: зелёная кнопка",
				"Красный след: рывок. Оранжевый: прыжок",
				"Гоблины дают опыт. В бою копится ультимейт",
				"Растите и одолейте Древнего вепря",
			}
			else {
				"WASD: бег. Мышь: камера. Пробел: прыжок. Shift: рывок",
				"Левая кнопка мыши: удар. Правая: тяжёлый удар",
				"Красный след: рывок. Оранжевый: прыжок",
				"Q и E: способности. R: ультимейт, он копится в бою",
				"F: сетка. Ослабьте дикого питомца и поймайте его",
				"Гоблины дают опыт. Растите и одолейте Древнего вепря",
			}, { { "Охотиться" } })
	end
	moving, playing = false, true
end

-- Бои питомцев

local BLAZE = Color3.fromRGB(255, 214, 190)
-- Повернуть камеру к сопернику: начало раунда.
local function face()
	local you, foe = Duel.view.world.you, Duel.view.world.foe
	yaw, pitch, focus = math.atan2(you.x - foe.x, you.z - foe.z), -0.22, nil
end

local BOOKS = { -- как биться, рассказываем только в первый раз
	touch = { "Слева на экране: бег. Справа: камера", "Большая кнопка: удар. Рядом с ней: тяжёлый удар", "Рывок проносит сквозь чужие удары", "Тяжёлый удар сбивает чужой замах", "Ультимейт копится в бою и остаётся на следующий раунд" },
	keys = { "WASD: бег. Мышь: камера. Пробел: прыжок", "Левая кнопка мыши: удар. Правая: тяжёлый, он сбивает чужой замах", "Shift: рывок, он проносит сквозь чужие удары", "Q и E: способности. R: ультимейт", "Ультимейт копится в бою и остаётся на следующий раунд" },
}
local schooled = false
-- Бой найден: на арену.
local function toArena()
	moving = true
	if Screen.cancel then
		Screen.cancel()
	end
	Sfx.play("thunder", 1.4)
	Screen.veil(1, 0.45, BLAZE)
	Square.leave()
	become(true)
	dueling, hud.Visible, only.Visible = true, true, false
	Hud.place(true)
	swap.Visible, yield.Visible = false, true
	for _, row in resting do
		row.Visible = false
	end
	Hud.start(true)
	face()
	Show.swap(Duel.view.world)
	task.wait(1) -- арена и свет успевают смениться
	task.spawn(Screen.veil, 0, 0.7)
	moving = false
	if not schooled then
		schooled = true
		task.wait(0.6)
		Screen.ask("Бой питомцев", if touch then BOOKS.touch else BOOKS.keys, { { "В бой!" } })
	end
	if Duel.view then
		Duel.ready()
	end
end

-- С арены на площадь.
local function fromArena()
	moving = true
	Sfx.play("thunder", 1.4)
	Screen.veil(1, 0.45, BLAZE)
	Duel.close()
	become(false)
	dueling, hud.Visible, only.Visible = false, false, true
	Hud.place(false)
	swap.Visible, yield.Visible = true, false
	Hud.start()
	land()
	Hud.goal(goal())
	task.wait(0.9)
	task.spawn(Screen.veil, 0, 0.7)
	moving = false
end

-- Бой кончился. Опыт за него идёт питомцу насовсем.
local function award(result)
	local you = world.you
	local was = you.level
	Hunt.gain(world, result.gain)
	yield.Visible = false
	task.wait(if result.fled then 0.6 else 2.4)
	if Screen.cancel then
		Screen.cancel()
	end
	local prize = if result.gain == 0 then "За этот бой опыта нет" else `Опыт: {math.round(result.gain * 100)}% уровня`
	local buttons = { { "На площадь" } } :: { { any } }
	if result.robot then
		table.insert(buttons, 1, { "Ещё бой" })
		buttons[2][2] = Ui.button
	end
	local answer = Screen.ask(if result.won then "Победа!" else "Поражение", {
		if result.fled then (if result.won then `{result.owner} уходит с арены` else "Вы сдались") else `Раунды {result.wins[1]} : {result.wins[2]}`,
		`{prize}{if you.level > was then `. Новый уровень: {you.level}!` else ""}`,
		`{Hunt.heroes[you.species].name}: уровень {you.level}, до следующего {100 - math.floor(you.food / Hunt.need(you.level) * 100)}%`,
	}, buttons)
	if result.robot and answer == 1 then
		yield.Visible = true
		Duel.computer(true)
	else
		fromArena()
	end
end

-- Другой игрок ждёт боя: зовём всех, кто на площади.
local function invite(name: string?)
	local line = Square.signs.Duel
	if line then
		line.Text = if name then `{name} ждёт соперника!` else "Один на один"
	end
	if name and chosen and not hunting and not dueling and not moving and not Duel.waiting then
		Screen.say(`{name} ждёт соперника`, "Портал «Бои питомцев» на площади", Color3.fromRGB(255, 160, 110))
	end
end

-- Игрок вошёл в портал на площади.
local function enter(portal)
	if not portal.open then
		Screen.say(portal.title, "Этот портал ещё не открыт")
		Sfx.play("bad", 1.2)
	elseif not chosen then
		Screen.say("Сначала выберите питомца", "Они ждут посреди площади")
		Sfx.play("bad", 1.2)
	elseif portal.id == "Duel" then
		task.spawn(Duel.offer)
	else
		Duel.cancel() -- с охоты на арену не выдернут
		task.spawn(travel, true)
	end
end

-- Игрок подошёл к арке, через которую пришёл на остров.
local leaving = false
local function home()
	local exit, you = Isle.ARCHES[1], world.you
	local close = math.abs(you.x - exit[1]) < 8 and math.abs(you.z - exit[2]) < 4
	if close and not leaving and not you.dead and not world.net then
		leaving = true
		task.spawn(function()
			if Screen.ask("Вернуться на площадь?", { "Питомцы и их уровни останутся с вами", "Охота начнётся заново" }, { { "Вернуться" }, { "Остаться", Ui.button } }) == 1 then
				travel(false)
			end
		end)
	elseif not close and math.abs(you.z - exit[2]) > 7 then
		leaving = false
	end
end

local function finish()
	Nature.gate(2, true)
	task.wait(2.2)
	local answer = Screen.ask("Остров ваш!", {
		`Вепрь повержен за {clock(world.won)}`,
		`Добыто: {world.kills}. Поражений: {world.deaths}. Уровень: {world.you.level}`,
		`Питомцев: {#world.pack}`,
		"Арка за ареной зажглась. Остров за ней ещё строится",
	}, { { "На площадь" }, { "Бегать дальше", Ui.button } })
	if answer == 1 then
		travel(false)
	end
end

local function change()
	if #world.pack == 1 then
		Screen.say("Пока вы один", "Ослабьте дикого питомца и поймайте его сеткой")
		return
	end
	Hunt.keep(world)
	local hero = Pets.choose(world, if hunting then "В кого превратиться?" else "Кто пойдёт с вами?", if hunting then "Превратиться" else "Взять с собой")
	if hero ~= world.you.species and not world.you.dead then
		Hunt.swap(world, hero)
		if hunting then
			Show.swap(world)
		else
			gather()
		end
	end
end

-- Название части острова, когда игрок вошёл туда впервые.
local function hail(name: string, note: string)
	if playing then
		Screen.say(name, note, Color3.fromRGB(255, 226, 160))
	end
end

local drawn = 0
-- Кадр на площади: бегает человечек Roblox, камера тоже обычная.
local function stroll(dt: number)
	local root = Hero.get()
	local at = if root then root.Position else Vector3.new(Plaza.X, 0, Plaza.Z)
	world.time += dt -- упавшие отдыхают и тут
	if chosen and not Screen.open and not moving and Screen.wants("swap") then
		Screen.pressed.swap = nil
		task.spawn(change)
	end
	Square.step(dt, not Screen.open and not moving)
	Nature.step(at.X, at.Z, dt, hail)
	drawn += dt
	if drawn > 0.4 then
		drawn = 0
		Hud.goal(goal())
		drawRest()
	end
end

-- Полосы внизу и кнопки приёмов.
local function drawYou(you)
	Hud.dye(you.species)
	Hud.status(
		Hunt.heroes[you.species].name,
		you.level,
		if you.dead then 0 else you.hp,
		you.max,
		if you.level < Hunt.LAST then you.food / Hunt.need(you.level) else nil,
		you.rage
	)
	local full = you.rage >= 1 and not you.dead -- иначе надпись закроет ту, что о поражении
	if full and not ready then
		Sfx.play("good", 1.2)
		if not taught then
			taught = true
			Screen.say(Hunt.best(if dueling then Duel.view.world else world, you.species).name, if touch then "Ультимейт готов: кнопка горит золотом" else "Ультимейт готов: клавиша R")
		end
	end
	ready = full
	for _, info in BUTTONS do
		if info.name ~= "net" then
			local need, move = Hunt.UNLOCK[info.name] or 1, Hunt.heroes[you.species][info.name]
			local wait = if info.name == "best" then 1 - you.rage elseif info.name == "bite" or info.name == "jump" then 0 else you.cools[info.name] / move.cool
			local glow = info.name == "best" and full
			draw[info.name](wait, if you.level < need then `ур. {need}` else nil, you.cools[info.name], glow, if glow then "ГОТОВ" else nil)
		end
	end
end

-- Стрелка вокруг середины экрана показывает на это место.
local function point(you, x: number, z: number)
	x, z = x - you.x, z - you.z
	local angle = math.atan2(x * math.cos(yaw) - z * math.sin(yaw), -(x * math.sin(yaw) + z * math.cos(yaw)))
	scent.Position = UDim2.new(0.5, math.sin(angle) * 128, 0.5, -math.cos(angle) * 128)
	scent.Rotation = math.deg(angle) - 90 -- на картинке стрелка смотрит вправо
end

-- Мышь крутит камеру, пока не открыто окно.
local function look(dt: number)
	local free = Screen.open or GuiService.MenuIsOpen or UserInputService:IsKeyDown(Enum.KeyCode.LeftControl)
	UserInputService.MouseBehavior = if free then Enum.MouseBehavior.Default else Enum.MouseBehavior.LockCenter
	turn(stick.X * dt * 2.8, -stick.Y * dt * 1.8)
end
-- За невидимой точкой вместо человечка следят музыка и свет.
local function follow(you)
	local character = player.Character
	if character then
		character:PivotTo(CFrame.new(you.x, Land.height(you.x, you.z) + 3, you.z))
	end
end

local giving = false
-- Кадр боя питомцев.
local function brawl(dt: number)
	look(dt)
	Stage.time(dt) -- время в бою ведёт сервер, остановки на ударе тут нет, но часы экрана идут отсюда
	local scene = Duel.view.world
	local you = scene.you
	world.time += dt -- упавшие на охоте отдыхают и тут
	if not Screen.open and not giving and Duel.view.phase ~= "end" and Screen.wants("swap") then
		Screen.pressed.swap = nil
		giving = true
		task.spawn(function()
			if Screen.ask("Сдаться?", { "Победу получит соперник", "Питомец останется таким же" }, { { "Сдаться", Ui.red }, { "Биться дальше" } }) == 1 then
				Duel.quit()
			end
			giving = false
		end)
	end
	local input = if Screen.open then { mx = 0, mz = 0, ax = you.fx, az = you.fz } :: any else read(you)
	local target = Hunt.target(scene, input)
	Duel.step(dt, input)
	Show.update(scene, dt, target)
	film(scene, dt)
	Nature.step(you.x, you.z, dt, hail)
	drawYou(you)
	local foe = scene.foe
	local _, seen = Workspace.CurrentCamera:WorldToViewportPoint(Vector3.new(foe.x, Land.height(foe.x, foe.z) + 2, foe.z))
	scent.Visible, scent.ImageColor3 = not seen and not foe.dead, HUNGER -- соперник за спиной: стрелка покажет, где он
	if scent.Visible then
		point(you, foe.x, foe.z)
	end
	drawn += dt
	if drawn > 0.4 then
		drawn = 0
		follow(you)
		Music.battle(if Duel.view.phase == "fight" then "Guardian" else nil)
	end
end

local function frame(dt: number)
	if dueling and Duel.view then
		brawl(dt)
		return
	elseif not hunting then
		stroll(dt)
		return
	end
	look(dt)
	local target, prize = nil, nil
	local still = Scene.step(dt) -- идёт начало сценки: мир стоит
	if Scene.on then
		yaw, pitch = Scene.yaw(), -0.27
	elseif playing and not Screen.open and Screen.wants("swap") and not world.you.dead and not (world.net and world.net.on) then
		Screen.pressed.swap = nil
		task.spawn(change)
	end
	if playing and not Screen.open and not still then
		local input = if Scene.on then Scene.input(world.you) else read(world.you, world.net)
		target, prize = Hunt.target(world, input), Hunt.prize(world, input)
		for _, event in Hunt.step(world, Stage.time(dt), input) do
			Show.event(world, event)
			tell(event)
			Scene.hear(world, event)
			if event.kind == "win" then
				task.spawn(finish)
			end
		end
	end
	if not still then
		Show.update(world, dt, target)
	end
	film(world, dt)
	Nature.step(world.you.x, world.you.z, dt, hail)
	local held, at = world.net and world.net.on, nil
	if held then
		local point = Workspace.CurrentCamera:WorldToScreenPoint(Show.body(held).creature:middle())
		at = Vector2.new(point.X, point.Y) / Ui.gui.AbsoluteSize
	end
	Catch.draw(world.net, at)
	Hud.hush(held ~= nil)
	Catch.duel(world, if playing then rival() else nil)

	local you = world.you
	drawYou(you)
	local hot = prize ~= nil and Hunt.ripe(world, prize) == true
	draw.net(you.cools.net / Hunt.NET.cool, nil, you.cools.net, hot, if hot then "Бросай!" else nil)
	drawn += dt
	if drawn > 0.4 then
		drawn = 0
		local close, far = nil, math.huge
		for _, beast in world.beasts do
			if beast.kind == "prey" then
				local away = math.sqrt((beast.x - you.x) ^ 2 + (beast.z - you.z) ^ 2)
				if away < far then
					close, far = beast, away
				end
			end
		end
		local lair = world.boss and not world.boss.dead and (you.x - world.lair[1]) ^ 2 + (you.z - world.lair[2]) ^ 2 > 80 ^ 2
		scent.Visible = playing and (lair or (close ~= nil and far > 45))
		scent.ImageColor3 = if lair then RED else HUNGER
		local x, z = close and close.x, close and close.z
		if lair then
			x, z = Isle.ahead(you.x, you.z) -- ведёт по дороге, а не сквозь гору
		end
		scent:SetAttribute("X", x)
		scent:SetAttribute("Z", z)
		if playing then
			home()
			if byDoor() then
				once("door", "Логово закрыто", `Вепрь проснётся, когда питомец дорастёт до {Hunt.BOSS_AT} уровня`, RED)
			end
			drawBoard()
			drawRest()
			Music.battle(if world.boss and not world.boss.dead and world.boss.target == you then "Guardian" else nil)
		end
		follow(you)
	end
	if scent.Visible then
		point(you, scent:GetAttribute("X"), scent:GetAttribute("Z"))
	end
end

Effects.ready()
for _, hero in Hunt.order do
	task.spawn(Creature.warm, hero)
end
for _, kind in { "Flame", "Crater", "Fist", "Icicle", "Wave", "Jet", "Pool", "Twister" } do
	Creature.pieces("Fx" .. kind)
end
task.spawn(function()
	Scenery.build(Plaza.id)
	Scenery.dress(Ring.id, Vector3.new(Ring.X, 0, Ring.Z))
	Scenery.dress(Isle.id, Vector3.new(place.home[1], 0, place.home[2])) -- остров собирается, пока игрок выбирает питомца
end)
Nature.start()
Nature.door(false, Hunt.BOSS_AT)
Prompts.start()
Square.start(enter)
Square.seat(Hunt.order, function(hero)
	task.spawn(meet, hero)
end)
Arena.start()
Duel.start({
	go = function(again: boolean): boolean
		if again then
			if not Screen.open then
				task.spawn(face)
			end
			return true
		elseif hunting or moving or not chosen then
			return false
		end
		task.defer(toArena)
		return true
	end,
	face = face,
	over = award,
	heard = invite,
})
RunService:BindToRenderStep("Hunt", Enum.RenderPriority.Camera.Value - 1, frame)
RunService:BindToRenderStep("Lift", Enum.RenderPriority.Camera.Value + 1, function() -- на площади камеру ведёт сам Roblox и опускает её в траву
	local camera = Workspace.CurrentCamera
	local at, head = camera.CFrame.Position, camera.Focus.Position
	if camera.CameraType == Enum.CameraType.Custom and (at - head).Magnitude > 2 then
		local up = sunk(at)
		if up > 0 then
			camera.CFrame = CFrame.lookAt(at + Vector3.yAxis * up, head)
		end
		Nature.part(camera.CFrame.Position)
	end
end)
Hud.start()
Hud.goal(goal())
Music.set(true)
