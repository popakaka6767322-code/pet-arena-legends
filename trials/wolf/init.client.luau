-- Проба «Ты сам чудовище»: игрок сам и есть волк, голем, дрейк или тот, кого поймал. Здесь камера, управление и ход игры.
if not game:IsLoaded() then
	game.Loaded:Wait()
end

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Creature = require(script.Creature)
local Effects = require(script.Effects)
local Hunt = require(script.Hunt)
local Music = require(script.Music)
local Rocks = require(script.Rocks)
local Scenery = require(script.Scenery)
local Screen = require(script.Screen)
local Sfx = require(script.Sfx)
local Show = require(script.Show)
local Stage = require(script.Stage)
local Ui = require(script.Ui)
local Land = require(ReplicatedStorage.Shared.Land)
local Layout = require(ReplicatedStorage.Shared.Layout)

local player = Players.LocalPlayer
local island = Land.islands.GreenHills
local HOME = { island.x + island.arrival[1], island.z + island.arrival[2] }
local LAIR = { island.x + island.arena[1], island.z + island.arena[2] }

local function dry(x: number, z: number): boolean
	local height, _, inside, id = Land.at(x, z)
	return id == "GreenHills" and inside > 0.8 and height > -2.6 -- по мелководью можно
end

local rocks = Rocks(Layout, "GreenHills") -- одни на все попытки: что сломано, то сломано
local world = Hunt.new(dry, rocks, HOME, LAIR, "AshWolf")
local playing = false

-- Экран

local health, healthText = Screen.bar(1, Color3.fromRGB(206, 58, 44))
local growth, growthText = Screen.bar(2, Color3.fromRGB(240, 140, 40))
local rage, rageText = Screen.bar(3, Color3.fromRGB(150, 84, 230))
local touch = Screen.touch
local BUTTONS = {
	{ name = "bite", icon = "claw", key = "ЛКМ", size = 88, x = 62, y = 64, color = Ui.red },
	{ name = "heavy", icon = "swords", key = "ПКМ", size = 62, x = 144, y = 44, color = Ui.red },
	{ name = "dash", icon = "arrow", key = "Shift", size = 62, x = 140, y = 114 },
	{ name = "jump", icon = "up", key = "Пробел", size = 62, x = 66, y = 146 },
	{ name = "first", icon = "Fire", key = "Q", size = 62, x = 214, y = 44 },
	{ name = "second", icon = "star", key = "E", size = 62, x = 211, y = 115 },
	{ name = "best", icon = "skull", key = "R", size = 68, x = 226, y = 190, color = Color3.fromRGB(96, 52, 160) },
	{ name = "net", icon = "trap", key = "F", size = 62, x = 148, y = 186, color = Ui.green },
}
local draw = {}
for _, info in BUTTONS do
	draw[info.name] = Screen.button(info)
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
local swap = Ui.click({ Position = UDim2.fromOffset(8, 62), Size = UDim2.fromOffset(150, 38), BackgroundColor3 = Ui.button, Text = if touch then "Сменить" else "Tab: сменить", Visible = false }, 15, Ui.gui, function()
	Screen.press("swap")
end, { icon = "claw" })

-- Окно с чудовищами: list из Hunt.heroes. Возвращает выбранное.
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
local WIDE = 5 -- столько карточек в ряду, когда существ больше четырёх
local function choose(title: string, list: { string }): string
	Screen.open = true
	local page = Ui.window(UDim2.new(0.86, 0, 0, 322), Ui.gui, title)
	local panel = page.Parent :: Frame
	panel.ZIndex = 9
	local answer = Instance.new("BindableEvent")
	local small = #list > 4 -- карточки в два ряда, только портрет и имя
	local across = if small then WIDE else math.max(3, #list)
	for index, hero in list do
		local col, row = (index - 1) % across, (index - 1) // across
		local card = Ui.tile({
			Position = UDim2.new(col / across, 4, if small then row / 2 else 0, if small then 3 * row else 0),
			Size = UDim2.new(1 / across, -8, if small then 0.5 else 1, if small then -3 else 0),
		}, page, function()
			answer:Fire(hero)
		end)
		if small then
			Ui.portrait(hero, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 6), Size = UDim2.new(1, -12, 1, -34) }, card)
			Ui.text({ Position = UDim2.new(0, 4, 1, -28), Size = UDim2.new(1, -8, 0, 21), Text = Hunt.heroes[hero].name, TextColor3 = Ui.gold }, 15, card)
			continue
		end
		Ui.portrait(hero, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8), Size = UDim2.new(1, -16, 1, -112) }, card)
		Ui.text({ Position = UDim2.new(0, 6, 1, -104), Size = UDim2.new(1, -12, 0, 24), Text = Hunt.heroes[hero].name, TextColor3 = Ui.gold }, 19, card)
		for number, line in ABOUT[hero] do
			Ui.text({ Position = UDim2.new(0, 8, 1, -100 + number * 21), Size = UDim2.new(1, -16, 0, 20), Text = line, TextColor3 = if number == 3 then Color3.fromRGB(176, 182, 214) else Ui.white }, 15, card)
		end
	end
	local chosen = answer.Event:Wait()
	panel:Destroy()
	Screen.open = false
	return chosen
end

-- Стрелка вокруг середины экрана показывает, где ближайшая добыча, когда рядом никого.
local scent = Ui.icon("arrow", { AnchorPoint = Vector2.one / 2, Size = UDim2.fromOffset(38, 38), ImageColor3 = Color3.fromRGB(255, 190, 90), Visible = false }, Ui.gui)

local function place(): number
	local rank, mine = 1, Hunt.rank(world.you)
	for _, beast in world.beasts do
		if beast.kind == "rival" and Hunt.rank(beast) > mine then
			rank += 1
		end
	end
	return rank
end

local function goal(): string
	local you = world.you
	if world.won then
		return "Холмы ваши. Можно охотиться дальше"
	elseif world.boss then
		return "Древний вепрь проснулся! Он на поляне, где стоят камни"
	elseif world.kills == 0 and #world.pack == 1 then
		return if world.you.species == "RiverDrake" then "Стреляйте в добычу издалека" else "Догоните добычу и ударьте"
	elseif you.level < 2 then
		return "Съедайте угли, чтобы вырасти"
	elseif #world.pack == 1 then
		return if touch then "Ослабьте соперника и поймайте его: кнопка с сеткой" else "Ослабьте соперника и поймайте его сеткой: F"
	elseif you.level < Hunt.UNLOCK.second then
		return `На размере {Hunt.UNLOCK.second} откроется {Hunt.heroes[you.species].second.name}`
	end
	return `На размере {Hunt.BOSS_AT} проснётся Древний вепрь. Вы {place()}-й на острове`
end

local function drawBoard()
	local list = { world.you }
	for _, beast in world.beasts do
		if beast.kind == "rival" then
			table.insert(list, beast)
		end
	end
	table.sort(list, function(a, b)
		return Hunt.rank(a) > Hunt.rank(b)
	end)
	local lines = {}
	for index, beast in list do
		lines[index] = { beast.name, beast.level, beast == world.you }
	end
	Screen.board(lines)
	Screen.goal(goal())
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
local function clearView(from: Vector3, to: Vector3)
	local along = Vector3.new(to.X - from.X, 0, to.Z - from.Z)
	local long = math.max(along.Magnitude, 0.1)
	along /= long
	local now = {}
	for _, rock in rocks do
		local x, z = rock.x - from.X, rock.z - from.Z
		local ahead, side = x * along.X + z * along.Z, math.abs(x * along.Z - z * along.X)
		if ahead > -3 and ahead < long and side < rock.r + 3 then
			local model = Scenery.models[Layout.props[rock.prop]]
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

local function film(dt: number)
	local you, body = world.you, Show.body(world.you)
	local size = Hunt.sizeOf(you)
	local target = body.creature.cframe.Position + Vector3.yAxis * (1.2 + 4.4 * size - you.y * 0.4)
	focus = if focus then focus:Lerp(target, math.min(1, dt * 16)) else target
	local speed = math.sqrt(you.vx ^ 2 + you.vz ^ 2)
	local wide = 70 + 10 * math.clamp(speed / Hunt.speed(you.level) - 0.4, 0, 1.2)
	field += (wide - field) * math.min(1, dt * 7)
	local camera = Workspace.CurrentCamera
	local look = CFrame.new(focus :: Vector3) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, 0)
	local side = 0.6 + 2.2 * size -- из-за плеча: чудовище не закрывает собой цель
	local back = look * CFrame.new(side, 0, (5.5 + 10 * size) * zoom)
	local floor = Land.height(back.X, back.Z) + 1.6
	if back.Y < floor then
		back += Vector3.yAxis * (floor - back.Y)
	end
	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = field
	local shaken = Effects.shakeOffset(dt)
	if GuiService.ReducedMotionEnabled then -- игрок попросил в настройках Roblox меньше движения
		shaken = Vector3.zero
	end
	camera.CFrame = CFrame.lookAt(back.Position, look * Vector3.new(side, 0, 0)) * CFrame.new(shaken)
	clearView(back.Position, target)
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

local function read()
	local early = 0 -- приём, нажатый посреди обычного удара, ждёт его конца
	for _, skill in Hunt.heroes[world.you.species].bite do
		early = math.max(early, skill.long + 0.05)
	end
	local want = wish()
	local right, ahead = Vector3.new(math.cos(yaw), 0, -math.sin(yaw)), Vector3.new(-math.sin(yaw), 0, -math.cos(yaw))
	local go = right * want.X - ahead * want.Z
	local aim = ahead
	if touch then -- на телефоне целимся туда, куда бежим: крутить камеру третьим пальцем неудобно
		aim = if go.Magnitude > 0.2 then go.Unit else Vector3.new(world.you.fx, 0, world.you.fz)
	end
	return {
		mx = go.X,
		mz = go.Z,
		ax = aim.X,
		az = aim.Z,
		auto = touch,
		bite = Screen.wants("bite", true),
		heavy = Screen.wants("heavy", false, early),
		dash = Screen.wants("dash"),
		jump = Screen.wants("jump"),
		first = Screen.wants("first", false, early),
		second = Screen.wants("second", false, early),
		best = Screen.wants("best", false, early),
		net = Screen.wants("net"),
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
local ready, taught = false, false -- про полную шкалу уже сказали: крупно только в первый раз

local function she(beast): boolean
	return beast.info ~= nil and beast.info.she == true
end

local function tell(event)
	local you = world.you
	if event.beast == you and event.kind == "grow" then
		local note = if you.level == 2 then "Чем вы крупнее, тем сильнее и быстрее" else "Мелкие деревья и камни теперь ломаются"
		note = if you.level == 2 or you.level == 5 then note else ""
		for name, level in Hunt.UNLOCK do
			if level == you.level and you.level > world.best then
				local key = if name == "first" then "Q" else "E"
				Screen.say(Hunt.heroes[you.species][name].name, `{if touch then "Новая кнопка" else `Клавиша {key}`}: {NEWS[you.species][name]}`)
				return
			end
		end
		Screen.say(`Размер {you.level}`, note)
	elseif event.beast == you and event.kind == "hurt" then
		Screen.pain(event.amount / you.max)
	elseif event.beast == you and event.kind == "die" then
		Screen.say(if event.by then `Вас {if she(event.by) then "одолела" else "одолел"} {event.by.name}` else "Вы пали", "Размер меньше на один. Часть углей осталась там, где вы упали", Color3.fromRGB(255, 104, 84))
	elseif event.kind == "caught" then
		local name = event.beast.name
		task.delay(0.9, function() -- искра как раз долетит
			Screen.say(`{name} {if she(event.beast) then "поймана" else "пойман"}!`, `{Hunt.heroes[event.beast.species].name} теперь в вашем отряде. {if touch then "Кнопка «Сменить»" else "Tab"}: превратиться`, Show.NET)
		end)
	elseif event.kind == "free" and #world.pack == 1 then
		Screen.say("Сетка порвана", "Чем слабее соперник, тем вернее поимка. Второй раз поймать легче", Color3.fromRGB(255, 104, 84))
	elseif event.kind == "die" and event.by == you and event.beast.kind == "rival" then
		Screen.say(`{event.beast.name} {if she(event.beast) then "повержена" else "повержен"}`, "Скоро вернётся мстить")
	elseif event.kind == "boss" then
		Screen.say("Древний вепрь проснулся", "Он на поляне, где стоят камни. Победите его, и холмы ваши", Color3.fromRGB(255, 104, 84))
	end
end

local function clock(seconds: number): string
	return string.format("%d:%02d", seconds // 60, seconds % 60)
end

local function finish()
	task.wait(2.2)
	local answer = Screen.ask("Зелёные холмы ваши!", {
		`Вепрь повержен за {clock(world.won)}`,
		`Добыто: {world.kills}. Поражений: {world.deaths}. Размер: {world.you.level}`,
		`Существ в отряде: {#world.pack}`,
	}, { { "Ещё раз" }, { "Бегать дальше", Ui.button } })
	if answer == 1 then
		local hero, pack = choose("Кем теперь?", world.pack), world.pack
		Show.clear()
		world = Hunt.new(dry, rocks, HOME, LAIR, hero, pack) -- пойманные остаются с игроком
		yaw, focus = 0, nil
	end
end

local function change()
	if #world.pack == 1 then
		Screen.say("Пока вы один", "Ослабьте соперника и поймайте его сеткой")
		return
	end
	local hero = choose("В кого превратиться?", world.pack)
	if hero ~= world.you.species and not world.you.dead then
		Hunt.swap(world, hero)
		Show.swap(world)
	end
end

local drawn = 0
local function frame(dt: number)
	local free = Screen.open or GuiService.MenuIsOpen or UserInputService:IsKeyDown(Enum.KeyCode.LeftControl)
	UserInputService.MouseBehavior = if free then Enum.MouseBehavior.Default else Enum.MouseBehavior.LockCenter
	turn(stick.X * dt * 2.8, -stick.Y * dt * 1.8)
	local target, prize = nil, nil
	if playing and not Screen.open and Screen.wants("swap") and not world.you.dead then
		Screen.pressed.swap = nil
		task.spawn(change)
	end
	if playing and not Screen.open then
		local input = read()
		target, prize = Hunt.target(world, input), Hunt.prize(world, input)
		for _, event in Hunt.step(world, Stage.time(dt), input) do
			Show.event(world, event)
			tell(event)
			if event.kind == "win" then
				task.spawn(finish)
			end
		end
	end
	Show.update(world, dt, target)
	film(dt)

	local you = world.you
	health.Size = UDim2.fromScale(if you.dead then 0 else you.hp / you.max, 1)
	healthText.Text = `{math.ceil(if you.dead then 0 else you.hp)} / {math.ceil(you.max)}`
	growth.Size = UDim2.fromScale(math.clamp(you.food / Hunt.need(you.level), 0, 1), 1)
	growthText.Text = `Размер {you.level}`
	local full = you.rage >= 1
	rage.Size = UDim2.fromScale(you.rage, 1)
	rageText.Text = if not full then "Ультимейт" elseif touch then "Ультимейт готов!" else "Ультимейт готов: R"
	if full and not ready then
		Sfx.play("good", 1.2)
		if not taught then
			taught = true
			Screen.say(Hunt.heroes[you.species].best.name, if touch then "Ультимейт готов: кнопка с черепом" else "Ультимейт готов: клавиша R")
		end
	end
	ready = full
	for _, info in BUTTONS do
		if info.name == "net" then
			local chance = prize and Hunt.chance(world, prize) or 0
			info.label = if chance > 0 then `{if touch then "" else "F  "}{math.floor(chance * 100)}%` else nil
			draw.net(you.cools.net / Hunt.NET.cool)
			continue
		end
		local need, move = Hunt.UNLOCK[info.name] or 1, Hunt.heroes[you.species][info.name]
		local wait = if info.name == "best" then 1 - you.rage elseif info.name == "bite" or info.name == "jump" then 0 else you.cools[info.name] / move.cool
		draw[info.name](wait, if you.level < need then `размер {need}` else nil, move and move.icon)
	end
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
		scent.Visible = playing and close ~= nil and far > 45
		scent:SetAttribute("X", close and close.x)
		scent:SetAttribute("Z", close and close.z)
		if playing then
			drawBoard()
			Music.battle(if world.boss and not world.boss.dead and world.boss.target == you then "Guardian" else nil)
		end
		local character = player.Character -- за ним следят свет острова и музыка
		if character then
			character:PivotTo(CFrame.new(you.x, Land.height(you.x, you.z) + 3, you.z))
		end
	end
	if scent.Visible then
		local x, z = scent:GetAttribute("X") - you.x, scent:GetAttribute("Z") - you.z
		local angle = math.atan2(x * math.cos(yaw) - z * math.sin(yaw), -(x * math.sin(yaw) + z * math.cos(yaw)))
		scent.Position = UDim2.new(0.5, math.sin(angle) * 128, 0.5, -math.cos(angle) * 128)
		scent.Rotation = math.deg(angle)
	end
end

Effects.ready()
for _, hero in Hunt.order do
	task.spawn(Creature.warm, hero)
end
for _, kind in { "Flame", "Crater", "Fist", "Icicle", "Wave", "Jet", "Pool", "Twister" } do
	Creature.pieces("Fx" .. kind)
end
table.clear(Layout.portals) -- в пробе некуда переходить
task.spawn(Scenery.build, "GreenHills")
RunService:BindToRenderStep("Hunt", Enum.RenderPriority.Camera.Value - 1, frame)

world.pack = { choose("Кем вы будете?", Hunt.order) }
Hunt.swap(world, world.pack[1])
Show.swap(world)
Screen.ask(Hunt.heroes[world.you.species].name, if touch
	then {
		"Слева на экране: бег. Справа: камера",
		"Большая кнопка: удар. Мечи: тяжёлый удар",
		"Ослабьте соперника и ловите сеткой: зелёная кнопка",
		"Красный след: рывок. Оранжевый: прыжок",
		"Ешьте угли. В бою копится ультимейт",
		"Растите и одолейте Древнего вепря",
	}
	else {
		"WASD: бег. Мышь: камера. Пробел: прыжок. Shift: рывок",
		"Левая кнопка мыши: удар. Правая: тяжёлый удар",
		"Красный след: рывок. Оранжевый: прыжок",
		"Q и E: способности. R: ультимейт, он копится в бою",
		"F: сетка. Ослабьте соперника, поймайте и превращайтесь",
		"Ешьте угли, растите и одолейте Древнего вепря",
	}, { { "Охотиться" } })
playing = true
Screen.start()
swap.Visible = true
Music.set(true)
