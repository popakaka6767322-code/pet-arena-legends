-- Сценка ультимейта на охоте: мир замирает, камера отъезжает, волк зовёт с неба метеорит, дрейк поднимает волну, а голем стену скал. Потом бой идёт дальше.
-- В бою двоих сценок нет: там важна скорость (так решил автор). Кого задело, считает Hunt.luau, здесь время, камера и экран.
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Effects = require(script.Parent.Effects)
local Glow = require(script.Parent.Glow)
local Hunt = require(script.Parent.Hunt)
local Screen = require(script.Parent.Screen)
local Sfx = require(script.Parent.Sfx)
local Show = require(script.Parent.Show)
local Stage = require(script.Parent.Stage)
local Ui = require(script.Parent.Ui)
local Land = require(game:GetService("ReplicatedStorage").Shared.Land)
local Wolf = require(script.Parent.Powers.AshWolf)
local Drake = require(script.Parent.Powers.RiverDrake)
local Meteor = require(script.Parent.Powers.Meteor)
local Flood = require(script.Parent.Powers.Flood)
local Golem = require(script.Parent.Powers.StoneGolem)
local Uprise = require(script.Parent.Powers.Uprise)

local kit = Effects.kit
local up = Vector3.yAxis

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

local function smooth(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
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
local function ground(x: number, z: number): Vector3
	return (Stage.ground(x, z))
end

-- Сценки. hit: когда удар, stay и back: сколько смотрим на него и за сколько камера возвращается, power: что показывает.
-- begin: начало, отвечает, что и когда случится. strike: удар. film: где камера и какой ширины взгляд. aim: что деревья не должны закрывать.
-- plain: удар без сценки, если картинки ещё не собрались.
local plays: { [string]: any } = {}

-- Лавовый волк. Движение Meteor: приседает, воет, выпускает жар в небо, камень появился, удар. PACE: во сколько раз оно быстрее.
do
	local PACE, STRIKE = 0.84, 2.125
	local HOWL, FREE, BORN, HIT = 0.42 / PACE, 0.81 / PACE, 1.06 / PACE, STRIKE / PACE
	local CUT = 1 / PACE -- до этого камера перед мордой, потом за спиной
	local play = { power = Meteor, hit = HIT, stay = 0.95, back = 0.8 }
	plays.AshWolf = play

	function play.begin(scene)
		local body, size, going = scene.body, scene.size, scene.going
		local creature = body.creature
		local big = scene.radius * 0.46
		local from, to = scene.at + scene.way * 50 + up * 88 + scene.right * 30, scene.at + up * big * 0.4
		function scene.stone(t: number): Vector3
			return from:Lerp(to, math.clamp(t, 0, 1) ^ 1.7)
		end
		local function mouth(): Vector3
			return creature:spot("Head", Vector3.new(0, -0.3, -1.9))
		end
		Stage.act(body, "Meteor", 0, (HIT + play.stay + play.back) * PACE, HIT + play.stay + play.back)
		return {
			{ 0, function()
				Glow.gloom(HIT + 0.5, scene.lasting, Color3.fromRGB(255, 190, 164))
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
	end

	function play.strike(scene)
		Meteor.impact(scene.at, scene.normal, scene.radius, ground, scene.calm)
		for pitch, name in { [0.42] = "thunder", [0.5] = "slam", [0.34] = "burst" } do
			Sfx.play(name, pitch)
		end
		task.delay(0.22, Sfx.play, "thunder", 0.3)
		if scene.skip then
			Stage.act(scene.body, "Meteor", STRIKE - 0.1, STRIKE + 0.9, 0.5)
		end
	end

	function play.plain(event)
		local at = ground(event.x, event.z)
		Wolf.erupt(at, event.radius)
		Stage.slam(at, kit.matter.Fire, event.radius)
	end

	function play.film(scene, dt: number, wolf: Vector3): (CFrame, number)
		local time, size = scene.time, scene.size
		if time < CUT then -- перед мордой, снизу: волк приседает и поднимает голову
			local t = time / CUT
			local angle, rise = math.rad(56 - 22 * smooth(t)), smooth((time - HOWL) / 0.45)
			local out = (scene.way * math.cos(angle) + scene.right * math.sin(angle)) * (11.5 + 2.5 * rise) * size
			local look = wolf + up * (2.6 + 2.6 * rise) * size + scene.way * (1.5 - rise) * size
			return CFrame.lookAt(clear(wolf + out + up * (2.1 + 0.3 * t) * size, look), look), 52 + 8 * rise
		end
		-- за спиной, низко: над волком небо, потом взрыв
		local since = math.max(0, time - HIT)
		local push = 1 - math.exp(-since * 5) -- волна толкает камеру назад и вверх
		local from = wolf - scene.way * (11 * size + 3 + 7 * push) + scene.right * 4.6 * size + up * (1.5 * size + 0.6 + 4.5 * push)
		local stone = scene.stone((time - BORN) / (HIT - BORN))
		local low = scene.at + up * scene.radius * 0.55
		local part = if scene.hit then 0 else 0.62 * (1 - 0.55 * smooth((time - BORN) / (HIT - BORN)))
		return CFrame.lookAt(clear(from, wolf + up * 3 * size), scene.gaze(low:Lerp(stone, part), dt)), 76 + 12 * math.exp(-since * 6) * (if scene.hit then 1 else 0) - 4 * push
	end

	function play.aim(scene): Vector3
		return if scene.time < CUT then scene.body.creature.cframe.Position else scene.at
	end
end

-- Речной дрейк: зовёт воду рёвом, встаёт на дыбы, за ним вырастает волна, удар лапами пускает её вперёд.
do
	local ROAR, REAR, HANG, SLAM = 0.32, 0.95, 1.6, 2.0
	local BORN, HIT = 0.45, 3 -- волна начала расти, дошла
	local play = { power = Flood, hit = HIT, stay = 1.15, back = 0.8 }
	plays.RiverDrake = play

	function play.begin(scene)
		local body, size, going = scene.body, scene.size, scene.going
		local creature = body.creature
		local home = creature.cframe.Position
		local far = (scene.at - home):Dot(scene.way)
		local tall = scene.radius * 1.4
		scene.tall = tall
		-- где сейчас волна: сначала растёт за спиной, потом катится через дрейка
		function scene.wave(time: number): (Vector3, number, number)
			local rise = smooth((time - BORN) / 1.25) ^ 0.8
			local run = math.clamp((time - SLAM + 0.08) / (HIT - SLAM + 0.08), 0, 1) ^ 1.45
			local back = -(4.5 * size + 0.45 * tall)
			local along = back + (far - 0.35 * tall - back) * run
			local after = math.max(0, time - HIT)
			local spot = home + scene.way * (along + 16 * after)
			local fall = math.clamp(after / 0.38, 0, 1)
			return ground(spot.X, spot.Z), tall * rise * (1 - 0.95 * fall ^ 0.8), 0.15 * rise + 0.25 * smooth((time - REAR) / 1) + 0.6 * smooth((time - SLAM) / 0.7)
		end
		-- куда отъедет камера: туда, где её не закроет палатка или дерево
		local least = math.huge
		for _, hand in { 1, -1 } do
			for _, off in { 5, 9, 13 } do
				for _, ahead in { 3, 7, -3 } do
					local spot = scene.at + scene.way * (tall * 0.5 + ahead) + scene.right * hand * (off + 2 * size)
					local cost = math.abs(off - 7) * 0.1 + math.abs(ahead - 3) * 0.15
					for _, rock in scene.world.rocks do
						local gap = math.sqrt((rock.x - spot.X) ^ 2 + (rock.z - spot.Z) ^ 2) - rock.r
						cost += math.max(0, 4 - gap) * 3
					end
					if cost < least then
						least, scene.hand, scene.seat = cost, hand, spot
					end
				end
			end
		end
		local function mouth(): CFrame
			local at = creature:spot("Head", Vector3.new(0, -0.5, -1.62))
			return CFrame.lookAt(at, at + (at - creature:spot("Neck")).Unit)
		end
		Stage.act(body, "Buff", 0.12, 1.12, REAR)
		return {
			{ 0, function()
				Glow.gloom(HIT + 0.4, scene.lasting, Color3.fromRGB(182, 208, 234))
				Flood.rain(function()
					return Workspace.CurrentCamera.CFrame * Vector3.new(0, 0, -24)
				end, HIT + 0.2, going)
				Flood.gather(function()
					return creature.cframe
				end, size, SLAM, going)
				Sfx.play("aura", 0.5)
				Sfx.play("storm", 0.45)
			end },
			{ ROAR, function()
				Flood.roar(mouth, size, going)
				Sfx.play("storm", 0.8)
				Sfx.play("burst", 0.5)
				kit.shake(0.6)
			end },
			{ BORN, function()
				local start = scene.time
				Flood.wave(function(t: number)
					local time = start + t * (HIT + 0.55 - start)
					if now ~= scene or scene.skip then
						return nil, 0, 0
					end
					local at, rise, curl = scene.wave(time)
					return CFrame.lookAt(at, at + scene.way), math.max(0.05, rise), curl
				end, scene.radius * 1.6, tall, HIT + 0.55 - start, Land.height)
				Sfx.play("rain", 0.5)
			end },
			{ REAR, function()
				Stage.act(body, "Ultimate", 0.14, 0.56, HANG - REAR)
				Sfx.play("storm", 0.4)
				kit.shake(0.4)
			end },
			{ HANG, function() -- завис на задних лапах
				Stage.act(body, "Ultimate", 0.56, 0.62, SLAM - HANG - 0.14)
				Sfx.play("thunder", 0.35)
			end },
			{ SLAM - 0.14, function()
				Stage.act(body, "Ultimate", 0.62, 0.72, 0.14)
			end },
			{ SLAM, function()
				Stage.act(body, "Ultimate", 0.72, 1.6, HIT - SLAM + play.stay + 0.3)
				Drake.crash(home + scene.way * 2.4 * size, scene.way, 6 * size)
				Sfx.play("slam", 0.55)
				Sfx.play("thunder", 0.5)
				kit.shake(1.1)
			end },
			{ SLAM + 0.3, function()
				Sfx.play("storm", 0.6)
				Sfx.play("rain", 0.4)
				kit.shake(0.8)
			end },
		}
	end

	function play.strike(scene)
		Flood.impact(scene.at, scene.normal, scene.way, scene.radius, ground, scene.calm)
		for pitch, name in { [0.4] = "thunder", [0.45] = "rain", [0.5] = "slam" } do
			Sfx.play(name, pitch)
		end
		task.delay(0.18, Sfx.play, "rain", 0.7)
		task.delay(0.34, Sfx.play, "burst", 2.1) -- вода застыла
		if scene.skip then
			Stage.act(scene.body, "Ultimate", 0.62, 1.5, 0.6)
		end
	end

	function play.plain(event)
		Drake.crash(ground(event.x, event.z), Vector3.new(event.beast.fx, 0, event.beast.fz), event.radius)
	end

	function play.film(scene, dt: number, drake: Vector3): (CFrame, number)
		local time, size = scene.time, scene.size
		if time < HIT + 0.12 then -- перед мордой, снизу. Отъезжает: волна растёт и гонится за камерой
			local at, rise = scene.wave(time)
			local pull, chase = smooth((time - 0.25) / (HANG - 0.25)), smooth((time - SLAM + 0.15) / (HIT - SLAM + 0.15))
			local angle = math.rad(40 - 20 * pull) * scene.hand
			local first = drake + (scene.way * math.cos(angle) + scene.right * math.sin(angle)) * (11.5 + 5.5 * pull) * size + up * (1.8 + 0.3 * pull) * size
			local second = ground(scene.seat.X, scene.seat.Z) + up * (4 + size)
			local low = drake + up * (3.2 + 0.6 * pull) * size
			local high = at + up * rise * 0.62
			local from = first:Lerp(second, chase)
			local look = low:Lerp(high, 0.5 * pull + 0.45 * chase)
			return CFrame.lookAt(clear(from, drake + up * 3 * size), scene.gaze(look, dt)), 54 + 14 * pull + 6 * chase
		end
		local since = time - HIT - 0.12
		local push = 1 - math.exp(-since * 4)
		local from = drake - scene.way * (12 * size + 3 + 7 * push) + scene.right * 4.8 * size + up * (3.4 * size + 1 + 5 * push)
		return CFrame.lookAt(clear(from, drake + up * 3 * size), scene.at + up * scene.radius * (0.5 - 0.15 * push)), 80 - 6 * push
	end

	function play.aim(scene): Vector3
		return if scene.time < HIT + 0.12 then (scene.wave(scene.time)) else scene.at
	end
end

-- Каменный голем: три удара в землю. От первого по бокам встают столбы, от второго к врагам бежит гребень, от третьего под ними встаёт стена скал.
do
	local FIRST, CUT, SECOND, HIT = 1.45, 1.78, 2.35, 3.2 -- CUT: до этого камера перед големом, потом за спиной
	local play = { power = Uprise, hit = HIT, stay = 1.35, back = 0.8 }
	plays.StoneGolem = play

	function play.begin(scene)
		local body, size, going = scene.body, scene.size, scene.going
		local creature = body.creature
		local home, tall = creature.cframe.Position, creature:height()
		scene.tall = tall
		local least = math.huge
		for _, hand in { 1, -1 } do -- с какой стороны камере ничего не мешает
			local cost = if hand == 1 then 0 else 0.1
			for _, spot in { home + (scene.way * 9 + scene.right * hand * 7) * size, home - scene.way * (12 * size + 4) + scene.right * hand * 5 * size } do
				for _, rock in scene.world.rocks do
					cost += math.max(0, 4 - math.sqrt((rock.x - spot.X) ^ 2 + (rock.z - spot.Z) ^ 2) + rock.r)
				end
			end
			if cost < least then
				least, scene.hand = cost, hand
			end
		end
		local function spot(bone: string): Vector3
			return creature:spot(bone)
		end
		local function place(): Vector3
			return creature.cframe.Position
		end
		local function charge(seconds: number)
			Golem.charge(spot, place, creature.size, seconds, going)
		end
		local function act(clip: string, from: number, to: number, seconds: number)
			return function()
				Stage.act(body, clip, from, to, seconds)
			end
		end
		act("Fissure", 0, 0.16, 0.72)()
		return {
			{ 0, function()
				Glow.gloom(HIT + 0.4, scene.lasting, Color3.fromRGB(186, 222, 212))
				Uprise.lift(place, creature.size, HIT, going)
				charge(FIRST)
				Sfx.play("aura", 0.45)
				Sfx.play("storm", 0.4)
			end },
			{ 0.5, function()
				Sfx.play("slam", 0.35)
				kit.shake(0.4)
			end },
			{ 0.72, act("Slam", 0, 0.25, 0.6) },
			{ FIRST - 0.13, act("Slam", 0.25, 0.3, 0.13) },
			{ FIRST, function()
				act("Slam", 0.3, 0.5, 0.45)()
				Uprise.pillars(home, creature:spot("FingR"), scene.way, tall, HIT - FIRST + 1.2, ground)
				Sfx.play("slam", 0.6)
				Sfx.play("thunder", 0.55)
				kit.shake(1.1)
			end },
			{ FIRST + 0.45, function()
				act("Slam", 0, 0.25, 0.33)()
				charge(SECOND - FIRST - 0.45)
			end },
			{ SECOND - 0.12, act("Slam", 0.25, 0.3, 0.12) },
			{ SECOND, function()
				act("Slam", 0.3, 0.46, 0.25)()
				Uprise.ridge(creature:spot("FingL"), scene.at - scene.way * scene.radius * 0.5, tall, 0.5, HIT - SECOND + 1.1, ground)
				Sfx.play("slam", 0.5)
				Sfx.play("burst", 0.45)
				Sfx.play("thunder", 0.42)
				kit.shake(1.3)
			end },
			{ SECOND + 0.25, function()
				act("Fissure", 0, 0.52, HIT - SECOND - 0.38)()
				charge(HIT - SECOND - 0.25)
				Sfx.play("storm", 0.6)
				kit.shake(0.7)
			end },
			{ HIT - 0.13, act("Fissure", 0.52, 0.6, 0.13) },
		}
	end

	function play.strike(scene)
		local creature = scene.body.creature
		Stage.act(scene.body, "Fissure", if scene.skip then 0.5 else 0.6, 1.1, if scene.skip then 0.6 else 1.3)
		Uprise.wall({ creature:spot("FingL"), creature:spot("FingR") }, scene.at, scene.normal, scene.way, scene.radius, scene.tall, ground, scene.calm)
		for pitch, name in { [0.4] = "thunder", [0.45] = "slam", [0.36] = "burst" } do
			Sfx.play(name, pitch)
		end
		task.delay(0.25, Sfx.play, "thunder", 0.32)
		for index = 0, 2 do -- скалы валятся
			task.delay(1.25 + index * 0.13, function()
				Sfx.play("slam", 0.5 + index * 0.08)
				kit.shake(if scene.calm then 0 else 0.8)
			end)
		end
	end

	function play.plain(event)
		Stage.slam(ground(event.x, event.z), kit.matter.Earth, event.radius)
	end

	function play.film(scene, dt: number, golem: Vector3): (CFrame, number)
		local time, size, side = scene.time, scene.body.creature.size, scene.right * scene.hand
		if time < CUT then -- перед ним, снизу: голем нависает
			local t = time / CUT
			local angle = math.rad(56 - 24 * smooth(t))
			local hit = math.max(0, time - FIRST)
			local out = (scene.way * math.cos(angle) + side * math.sin(angle)) * (15 - 2 * smooth(time / FIRST) + 9 * hit) * size
			local look = golem + up * (4.4 - 0.5 * t) * size
			return CFrame.lookAt(clear(golem + out + up * (1.5 + 0.5 * t) * size, look), look), 56 + 5 * t
		end
		-- за спиной: сначала низко, к последнему удару поднимается, волна отбрасывает её назад
		local lift = smooth((time - SECOND) / (HIT - SECOND))
		local since = math.max(0, time - HIT)
		local push = if scene.hit then 1 - math.exp(-since * 4) else 0
		local from = golem - scene.way * (12.5 * size + 3 + 3 * lift + 9 * push) + side * (6 - 1.5 * push) * size + up * ((2.2 + 3 * lift) * size + 1 + 6 * push)
		local low = golem:Lerp(scene.at, 0.45) + up * 3 * size
		local high = scene.at + up * scene.tall * (0.35 + 0.35 * push)
		return CFrame.lookAt(clear(from, golem + up * 4 * size), scene.gaze(low:Lerp(high, math.max(lift, push)), dt)), 68 + 8 * lift + 4 * push
	end

	function play.aim(scene): Vector3
		return if scene.time < CUT then scene.body.creature.cframe.Position else scene.at
	end
end

-- Картинки собираются около секунды, поэтому просим их, как только питомец попал на охоту.
function Scene.prepare(species: string)
	if plays[species] then
		plays[species].power.prepare()
	end
end

local function start(world, event)
	local you, play = world.you, plays[event.beast.species]
	local act, size = event.act, Hunt.sizeOf(you)
	local at, normal = Stage.ground(act.x, act.z)
	local way = Vector3.new(act.dx, 0, act.dz)
	local scene = {
		play = play,
		world = world,
		you = you,
		body = Show.body(you),
		size = size,
		time = 0,
		at = at,
		normal = normal,
		way = way,
		right = way:Cross(up),
		radius = Hunt.of(event.skill.radius, size),
		calm = GuiService.ReducedMotionEnabled,
		free = false,
		skip = false,
		hit = nil :: number?, -- когда ударил
		leave = nil :: number?, -- когда камера пошла обратно
		cue = 1,
		look = nil :: Vector3?,
	} :: any
	function scene.going(): boolean -- до удара и не пропустили
		return now == scene and not scene.free
	end
	function scene.lasting(): boolean
		return now == scene and not scene.skip
	end
	function scene.gaze(goal: Vector3, dt: number): Vector3 -- взгляд догоняет то, на что смотрит
		scene.look = if scene.look then scene.look:Lerp(goal, 1 - math.exp(-dt * 11)) else goal
		return scene.look
	end
	now, Scene.on = scene, true
	Show.freeze(you, true)
	Show.tags(false)
	Stage.halt = true
	scene.cues = play.begin(scene)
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

local function strike()
	local scene = now
	scene.hit = scene.time
	scene.play.strike(scene)
	Stage.drag(if scene.skip then 0.15 else 0.5)
	Stage.buzz(1, 0.7)
	kit.shake(if scene.calm then 0 else 1.9)
	if scene.skip then
		depart()
	end
end

-- Что случилось на охоте: сценка начинается сама.
function Scene.hear(world, event)
	if not event.skill or event.skill.way ~= "scene" then
		return
	end
	local play = plays[event.beast.species]
	if event.kind == "skill" then
		if play.power.ready() then
			start(world, event)
		end
	elseif event.kind == "hit" then
		if now then
			strike()
		else
			play.plain(event)
			kit.shake(1.4)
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
		if not scene.leave and (scene.skip or (scene.hit and scene.time - scene.hit > scene.play.stay)) then
			depart()
		elseif scene.leave and scene.time - scene.leave > scene.play.back then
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
	if scene.skip or scene.time >= scene.play.hit then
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

-- Камера сценки. usual: где была бы обычная. Отвечает, где она, куда ушла шириной и на что смотрит.
function Scene.film(dt: number, usual: CFrame, field: number): (CFrame, number)
	local scene = now
	if scene.calm then -- игрок попросил меньше движения: камера не летает
		return usual, field
	end
	local place, wide = scene.play.film(scene, dt, scene.body.creature.cframe.Position)
	local shaken = Effects.shakeOffset(0)
	place *= CFrame.new(shaken) * CFrame.Angles(shaken.Y * 0.02, shaken.X * 0.02, shaken.X * 0.035)
	if scene.leave then
		local back = smooth((scene.time - scene.leave) / (if scene.skip then 0.3 else scene.play.back))
		return place:Lerp(usual, back), wide + (field - wide) * back
	end
	return place, wide
end

-- Куда камера смотрит, чтобы деревья между ними стали прозрачными. Третье число: насколько шире обычного расчищать рядом с камерой.
function Scene.view(): (Vector3, Vector3, number)
	return Workspace.CurrentCamera.CFrame.Position, now.play.aim(now), 9
end

return Scene
