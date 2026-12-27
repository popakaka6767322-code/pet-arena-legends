-- Проба «Лавовый волк»: игрок сам и есть волк. Здесь камера, управление и ход игры.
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
local world = Hunt.new(dry, rocks, HOME, LAIR)
local playing = false

-- Экран

local health, healthText = Screen.bar(1, Color3.fromRGB(206, 58, 44))
local growth, growthText = Screen.bar(2, Color3.fromRGB(240, 140, 40))
local touch = Screen.touch
local BUTTONS = {
	{ name = "bite", icon = "claw", key = "ЛКМ", size = 88, x = 62, y = 66, color = Ui.red },
	{ name = "dash", icon = "arrow", key = "Пробел", size = 64, x = 148, y = 50 },
	{ name = "breath", icon = "Fire", key = "Q", size = 64, x = 136, y = 126 },
	{ name = "leap", icon = "up", key = "E", size = 64, x = 58, y = 152 },
}
local draw = {}
for _, info in BUTTONS do
	draw[info.name] = Screen.button(info)
end
Screen.keys({
	[Enum.UserInputType.MouseButton1] = "bite",
	[Enum.UserInputType.MouseButton2] = "dash",
	[Enum.KeyCode.Space] = "dash",
	[Enum.KeyCode.LeftShift] = "dash",
	[Enum.KeyCode.Q] = "breath",
	[Enum.KeyCode.E] = "leap",
	[Enum.KeyCode.ButtonR2] = "bite",
	[Enum.KeyCode.ButtonA] = "dash",
	[Enum.KeyCode.ButtonX] = "breath",
	[Enum.KeyCode.ButtonY] = "leap",
})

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
	elseif world.kills == 0 then
		return "Догоните добычу и укусите"
	elseif you.level < 2 then
		return "Съедайте угли, чтобы вырасти"
	elseif you.level < Hunt.UNLOCK.breath then
		return `На размере {Hunt.UNLOCK.breath} откроется Дыхание углей`
	elseif you.level < Hunt.UNLOCK.leap then
		return `На размере {Hunt.UNLOCK.leap} откроется Прыжок вулкана`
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

local yaw, pitch = 0, -0.24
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
	local size = body.creature.size
	local target = body.creature.cframe.Position + Vector3.yAxis * (1.2 + 4.4 * size - you.y * 0.6)
	focus = if focus then focus:Lerp(target, math.min(1, dt * 16)) else target
	local speed = math.sqrt(you.vx ^ 2 + you.vz ^ 2)
	local wide = 70 + 10 * math.clamp(speed / Hunt.speed(you.level) - 0.4, 0, 1.2)
	field += (wide - field) * math.min(1, dt * 7)
	local camera = Workspace.CurrentCamera
	local look = CFrame.new(focus :: Vector3) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, 0)
	local back = look * CFrame.new(0, 0, (5.5 + 10 * size) * zoom)
	local floor = Land.height(back.X, back.Z) + 1.6
	if back.Y < floor then
		back += Vector3.yAxis * (floor - back.Y)
	end
	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = field
	camera.CFrame = CFrame.lookAt(back.Position, focus :: Vector3) * CFrame.new(Effects.shakeOffset(dt))
	clearView(back.Position, target)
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
		bite = Screen.wants("bite", true),
		dash = Screen.wants("dash"),
		breath = Screen.wants("breath"),
		leap = Screen.wants("leap"),
	}
end

local NEWS = {
	breath = { "Дыхание углей", if touch then "Новая кнопка с огнём: поджигает всех перед вами" else "Клавиша Q: поджигает всех перед вами" },
	leap = { "Прыжок вулкана", if touch then "Новая кнопка со стрелкой вверх: бьёт всех вокруг" else "Клавиша E: бьёт всех вокруг места, куда упадёте" },
}

local function tell(event)
	local you = world.you
	if event.beast == you and event.kind == "grow" then
		local note = if you.level == 2 then "Чем вы крупнее, тем сильнее и быстрее" else "Мелкие деревья и камни теперь ломаются"
		note = if you.level == 2 or you.level == 5 then note else ""
		for name, level in Hunt.UNLOCK do
			if level == you.level and NEWS[name] and you.level > world.best then
				Screen.say(NEWS[name][1], NEWS[name][2])
				return
			end
		end
		Screen.say(`Размер {you.level}`, note)
	elseif event.beast == you and event.kind == "hurt" then
		Screen.pain(event.amount / you.max)
	elseif event.beast == you and event.kind == "die" then
		Screen.say(if event.by then `Вас одолел {event.by.name}` else "Вы пали", "Размер меньше на один. Часть углей осталась там, где вы упали", Color3.fromRGB(255, 104, 84))
	elseif event.kind == "die" and event.by == you and event.beast.kind == "rival" then
		Screen.say(`{event.beast.name} повержен`, "Скоро вернётся мстить")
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
	}, { { "Ещё раз" }, { "Бегать дальше", Ui.button } })
	if answer == 1 then
		Show.clear()
		world = Hunt.new(dry, rocks, HOME, LAIR)
		yaw, focus = 0, nil
	end
end

local drawn = 0
local function frame(dt: number)
	local free = Screen.open or GuiService.MenuIsOpen or UserInputService:IsKeyDown(Enum.KeyCode.LeftControl)
	UserInputService.MouseBehavior = if free then Enum.MouseBehavior.Default else Enum.MouseBehavior.LockCenter
	turn(stick.X * dt * 2.8, -stick.Y * dt * 1.8)
	if playing and not Screen.open then
		for _, event in Hunt.step(world, Stage.time(dt), read()) do
			Show.event(world, event)
			tell(event)
			if event.kind == "win" then
				task.spawn(finish)
			end
		end
	end
	Show.update(world, dt)
	film(dt)

	local you = world.you
	health.Size = UDim2.fromScale(if you.dead then 0 else you.hp / you.max, 1)
	healthText.Text = `{math.ceil(if you.dead then 0 else you.hp)} / {math.ceil(you.max)}`
	growth.Size = UDim2.fromScale(math.clamp(you.food / Hunt.need(you.level), 0, 1), 1)
	growthText.Text = `Размер {you.level}`
	for _, info in BUTTONS do
		local need = Hunt.UNLOCK[info.name]
		draw[info.name](you.cools[info.name] / Hunt.COOL[info.name], if you.level < need then `размер {need}` else nil)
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
Creature.warm("AshWolf")
for _, kind in { "Flame", "Crater" } do
	Creature.pieces("Fx" .. kind)
end
table.clear(Layout.portals) -- в пробе некуда переходить
task.spawn(Scenery.build, "GreenHills")
RunService:BindToRenderStep("Hunt", Enum.RenderPriority.Camera.Value - 1, frame)

Screen.ask("Вы лавовый волк", if touch
	then {
		"Левая сторона экрана: бег. Правая: повернуть камеру",
		"Кусайте добычу, ешьте угли и растите",
		"Красное на земле: сюда сейчас ударят. Уходите рывком",
		"Станьте самым крупным и одолейте Древнего вепря",
	}
	else {
		"WASD: бег. Мышь: камера. Левая кнопка: укус, можно держать",
		"Пробел: рывок. Красное на земле: сюда сейчас ударят, уходите",
		"Кусайте добычу, ешьте угли и растите",
		"Станьте самым крупным и одолейте Древнего вепря",
	}, { { "Охотиться" } })
playing = true
Screen.start()
Music.set(true)
