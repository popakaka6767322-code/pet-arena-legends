-- Сценка ультимейта на охоте: мир замирает, камера отъезжает, волк зовёт с неба метеорит, потом бой идёт дальше.
-- В бою двоих сценок нет: там важна скорость (так решил автор). Кого задело, считает Hunt.luau, здесь время, камера и экран.
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Effects = require(script.Parent.Effects)
local Hunt = require(script.Parent.Hunt)
local Screen = require(script.Parent.Screen)
local Sfx = require(script.Parent.Sfx)
local Show = require(script.Parent.Show)
local Stage = require(script.Parent.Stage)
local Ui = require(script.Parent.Ui)
local Land = require(game:GetService("ReplicatedStorage").Shared.Land)
local Wolf = require(script.Parent.Powers.AshWolf)
local Meteor = require(script.Parent.Powers.Meteor)

local kit = Effects.kit
local up = Vector3.yAxis

-- Движение Meteor у волка: приседает, воет, выпускает жар в небо, камень появился, удар. PACE: во сколько раз оно быстрее.
local PACE, STRIKE = 0.84, 2.125
local HOWL, FREE, BORN, HIT = 0.42 / PACE, 0.81 / PACE, 1.06 / PACE, STRIKE / PACE
local CUT = 1 / PACE -- до этого камера перед мордой, потом за спиной
local STAY, BACK = 0.95, 0.8 -- сколько смотрим на взрыв и за сколько камера возвращается
local DEAF = 0.6 -- нажатия в самом начале не пропускают сценку: в драке по кнопкам бьют не глядя
local SKIP = { "heavy", "dash", "jump", "first", "second", "best", "net" } -- левой кнопкой мыши бьют всё время, поэтому её тут нет

local Scene = { on = false }
local now = nil :: any

-- Чёрные полосы сверху и снизу и подсказка, чем пропустить. Касание в любом месте тоже пропускает.
local sheet = Ui.make("ScreenGui", { Name = "Scene", DisplayOrder = 50, ResetOnSpawn = false, IgnoreGuiInset = true, Enabled = false }, Ui.gui.Parent.Parent)
local bars = {}
for index = 0, 1 do
	bars[index + 1] = Ui.make("Frame", { AnchorPoint = Vector2.new(0, index), Position = UDim2.fromScale(0, index), Size = UDim2.fromScale(1, 0), BackgroundColor3 = Color3.new(), BorderSizePixel = 0 }, sheet)
end
local hint = Ui.text({ AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -22, 1, -8), Size = UDim2.fromOffset(260, 24), TextXAlignment = Enum.TextXAlignment.Right, TextTransparency = 1, Text = if Screen.touch then "Коснитесь: пропустить" else "R: пропустить" }, 15, sheet)
local tap = Ui.make("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Visible = Screen.touch }, sheet)
tap.Activated:Connect(function()
	if now and now.time > DEAF then
		now.skip = true
	end
end)

local function curtain(shown: boolean)
	local info = TweenInfo.new(if shown then 0.25 else 0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	for _, bar in bars do
		TweenService:Create(bar, info, { Size = UDim2.fromScale(1, if shown then 0.105 else 0) }):Play()
	end
	TweenService:Create(hint, info, { TextTransparency = if shown then 0.25 else 1 }):Play()
end

-- Картинки огня собираются около секунды, поэтому просим их, как только волк попал на охоту.
function Scene.prepare(species: string)
	if species == "AshWolf" then
		Meteor.prepare()
	end
end

local function start(world, event)
	local you = world.you
	local body, act, size = Show.body(you), event.act, Hunt.sizeOf(you)
	local creature = body.creature
	local at, normal = Stage.ground(act.x, act.z)
	local way = Vector3.new(act.dx, 0, act.dz)
	local scene = {
		world = world,
		you = you,
		body = body,
		act = act,
		size = size,
		time = 0,
		at = at,
		normal = normal,
		way = way,
		right = way:Cross(up),
		radius = Hunt.of(event.skill.radius, size),
		calm = GuiService.ReducedMotionEnabled,
		skip = false,
		hit = nil :: number?, -- когда ударил
		leave = nil :: number?, -- когда камера пошла обратно
		cue = 1,
		look = nil :: Vector3?,
	} :: any
	local big = scene.radius * 0.46
	local from, to = at + way * 50 + up * 88 + scene.right * 30, at + up * big * 0.4
	function scene.stone(t: number): Vector3
		return from:Lerp(to, math.clamp(t, 0, 1) ^ 1.7)
	end
	local function going(): boolean -- до удара и не пропустили
		return now == scene and not scene.free
	end
	local function mouth(): Vector3
		return creature:spot("Head", Vector3.new(0, -0.3, -1.9))
	end
	scene.cues = {
		{ 0, function()
			Meteor.gloom(HIT + 0.5, function()
				return now == scene and not scene.skip
			end)
			Meteor.charge(function()
				return creature.cframe
			end, size, FREE + 0.1, going)
			Sfx.play("aura", 0.6)
			Sfx.play("storm", 0.5)
		end },
		{ HOWL - 0.22, function()
			Meteor.howl(creature.cframe, size, function()
				return going() and scene.time < CUT
			end)
		end },
		{ HOWL, function()
			Sfx.play("storm", 0.9)
			kit.shake(0.5)
		end },
		{ FREE, function()
			Meteor.roar(mouth, size, going)
			Sfx.play("burst", 0.55)
			Sfx.play("slam", 0.7)
			kit.shake(0.9)
		end },
		{ BORN, function()
			Meteor.fall(scene.stone, big, HIT - BORN, going)
			Sfx.play("thunder", 0.45)
		end },
		{ BORN + 0.3, function()
			Sfx.play("storm", 0.45)
		end },
		{ BORN + 0.7, function()
			Sfx.play("storm", 0.7)
			kit.shake(0.6)
		end },
	}
	now, Scene.on, scene.free = scene, true, false
	Show.freeze(you, true)
	Show.tags(false)
	Stage.halt = true
	Stage.act(body, "Meteor", 0, (HIT + STAY + BACK) * PACE, HIT + STAY + BACK)
	Ui.gui.Visible, sheet.Enabled = false, true
	curtain(true)
end

-- Мир снова идёт: на первом же его шаге придёт удар.
local function release()
	now.free = true
	Show.freeze(now.you, false)
	Stage.halt = false
end

local function finish()
	Show.tags(true)
	sheet.Enabled, Ui.gui.Visible = false, true
	now, Scene.on = nil, false
end

local function depart()
	now.leave = now.time
	Ui.gui.Visible = true
	curtain(false)
end

local function strike(event)
	local scene = now
	scene.hit = scene.time
	Meteor.impact(scene.at, scene.normal, scene.radius, function(x, z)
		return (Stage.ground(x, z))
	end, scene.calm)
	Stage.drag(if scene.skip then 0.15 else 0.5)
	Stage.buzz(1, 0.7)
	kit.shake(if scene.calm then 0 else 1.9)
	for pitch, name in { [0.42] = "thunder", [0.5] = "slam", [0.34] = "burst" } do
		Sfx.play(name, pitch)
	end
	task.delay(0.22, Sfx.play, "thunder", 0.3)
	if scene.skip then
		Stage.act(scene.body, "Meteor", STRIKE - 0.1, STRIKE + 0.9, 0.5)
		depart()
	end
end

-- Картинки ещё не собрались: удар без сценки.
local function plain(event)
	local at = Stage.ground(event.x, event.z)
	Wolf.erupt(at, event.radius)
	Stage.slam(at, kit.matter.Fire, event.radius)
	kit.shake(1.4)
end

-- Что случилось на охоте: сценка начинается сама.
function Scene.hear(world, event)
	if not event.skill or event.skill.way ~= "meteor" then
		return
	elseif event.kind == "skill" then
		if Meteor.ready() then
			start(world, event)
		end
	elseif event.kind == "hit" then
		if now then
			strike(event)
		else
			plain(event)
		end
	end
end

-- Кадр. Отвечает, стоит ли мир.
function Scene.step(dt: number): boolean
	local scene = now
	if not scene then
		return false
	end
	scene.time += dt
	for _, name in SKIP do -- пропускает только свежее нажатие
		local pressed = Screen.pressed[name]
		if pressed then
			Screen.pressed[name] = nil
			if scene.time > DEAF and not scene.leave then
				scene.skip = true
			end
		end
	end
	if scene.free then
		if not scene.leave and (scene.skip or (scene.hit and scene.time - scene.hit > STAY)) then
			depart()
		elseif scene.leave and scene.time - scene.leave > BACK then
			finish()
		end
		return false
	end
	while scene.cues[scene.cue] and scene.time >= scene.cues[scene.cue][1] do
		scene.cues[scene.cue][2]()
		scene.cue += 1
	end
	local you = scene.you
	Stage.place(scene.body, you.x, you.z, scene.way, dt, 0)
	if scene.skip or scene.time >= HIT then
		release()
		return false
	end
	return true
end

-- Чем игрок управляет, пока камера не вернулась: ничем, но пропустить может.
function Scene.input(you)
	local free = now.leave ~= nil and now.skip
	return { mx = 0, mz = 0, ax = you.fx, az = you.fz, skip = free }
end

-- Куда смотреть игроку после сценки.
function Scene.yaw(): number
	return math.atan2(-now.way.X, -now.way.Z)
end

-- Не под землёй, и земля не закрывает то, на что смотрим.
local function clear(from: Vector3, to: Vector3): Vector3
	local lift = 0
	for index = 0, 6 do
		local at = from:Lerp(to, index / 8)
		lift = math.max(lift, Land.height(at.X, at.Z) + 1 - at.Y)
	end
	return from + up * lift
end

local function smooth(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

-- Камера сценки. usual: где была бы обычная. Отвечает, где она, куда ушла шириной и на что смотрит.
function Scene.film(dt: number, usual: CFrame, field: number): (CFrame, number)
	local scene = now
	local time, size = scene.time, scene.size
	if scene.calm then -- игрок попросил меньше движения: камера не летает
		return usual, field
	end
	local wolf = scene.body.creature.cframe.Position
	local place, wide
	if time < CUT then -- перед мордой, снизу: волк приседает и поднимает голову
		local t = time / CUT
		local angle, rise = math.rad(56 - 22 * smooth(t)), smooth((time - HOWL) / 0.45)
		local out = (scene.way * math.cos(angle) + scene.right * math.sin(angle)) * (11.5 + 2.5 * rise) * size
		local look = wolf + up * (2.6 + 2.6 * rise) * size + scene.way * (1.5 - rise) * size
		place = CFrame.lookAt(clear(wolf + out + up * (2.1 + 0.3 * t) * size, look), look)
		wide = 52 + 8 * rise
	else -- за спиной, низко: над волком небо, потом взрыв
		local since = math.max(0, time - HIT)
		local push = 1 - math.exp(-since * 5) -- волна толкает камеру назад и вверх
		local from = wolf - scene.way * (11 * size + 3 + 7 * push) + scene.right * 4.6 * size + up * (1.5 * size + 0.6 + 4.5 * push)
		local stone = scene.stone((time - BORN) / (HIT - BORN))
		local low = scene.at + up * scene.radius * 0.55
		local part = if scene.hit then 0 else 0.62 * (1 - 0.55 * smooth((time - BORN) / (HIT - BORN)))
		local goal = low:Lerp(stone, part)
		scene.look = if scene.look then scene.look:Lerp(goal, 1 - math.exp(-dt * 11)) else goal
		place = CFrame.lookAt(clear(from, wolf + up * 3 * size), scene.look :: Vector3)
		wide = 76 + 12 * math.exp(-since * 6) * (if scene.hit then 1 else 0) - 4 * push
	end
	local shaken = Effects.shakeOffset(0)
	place *= CFrame.new(shaken) * CFrame.Angles(shaken.Y * 0.02, shaken.X * 0.02, shaken.X * 0.035)
	if scene.leave then
		local back = smooth((time - scene.leave) / (if scene.skip then 0.3 else BACK))
		return place:Lerp(usual, back), wide + (field - wide) * back
	end
	return place, wide
end

-- Куда камера смотрит, чтобы деревья между ними стали прозрачными.
function Scene.view(): (Vector3, Vector3)
	return Workspace.CurrentCamera.CFrame.Position, if now.time < CUT then now.body.creature.cframe.Position else now.at
end

return Scene
