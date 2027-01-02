-- Проба «Ты сам чудовище»: как выглядит то, что считает Hunt.luau.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Catch = require(script.Parent.Catch)
local Effects = require(script.Parent.Effects)
local Glow = require(script.Parent.Glow)
local Hunt = require(script.Parent.Hunt)
local Net = require(script.Parent.Net)
local Scenery = require(script.Parent.Scenery)
local Sfx = require(script.Parent.Sfx)
local Stage = require(script.Parent.Stage)
local Ui = require(script.Parent.Ui)
local Data = require(ReplicatedStorage.Shared.Data)
local Land = require(ReplicatedStorage.Shared.Land)
local Layout = require(ReplicatedStorage.Shared.Layout)
local Wolf = require(script.Parent.Powers.AshWolf)
local Drake = require(script.Parent.Powers.RiverDrake)
local Golem = require(script.Parent.Powers.StoneGolem)
local Panther = require(script.Parent.Powers.ShadowPanther)

local kit = Effects.kit
local fire = kit.matter.Fire
local up = Vector3.yAxis
local ice = table.clone(kit.matter.Water)
ice.plate, ice.color, ice.light = Color3.fromHex("7CC8FF"), Color3.fromHex("6CC8FF"), Color3.fromHex("E4F8FF")

-- Движения приёмов: { движение, с какой секунды, миг удара, до какой }. Сколько это длится, решает Hunt.heroes.
-- run: лапы при этом бегут или идут. Вместо true названа лапа, которая занята ударом.
-- plant: стоит на месте, а лапы всё равно под присмотром: само движение их не знает.
local MOVES = {
	AshWolf = {
		bite = { { "Attack", 0.4, 0.52, 0.75 }, { "Cast", 0.4, 0.52, 0.75 }, { "Ultimate", 0.55, 0.78, 1.15 } },
		heavy = { "Ultimate", 0.1, 0.78, 1.25 },
		first = { "Cast", 0.4, 0.5, 0.92 },
		second = { "Ultimate", 0.25, 0.5, 0.8 },
		best = { "Buff", 0.2, 0.7, 1.1 },
	},
	StoneGolem = {
		bite = { { "Punch1", 0, 0.2, 0.46, run = true }, { "Punch2", 0, 0.2, 0.46, run = true }, { "Slam", 0, 0.3, 0.66 } },
		heavy = { "Fissure", 0, 0.6, 1.1 },
		first = { "Boulder", 0, 0.35, 0.7 },
		second = { "Tremor", 0, 0.35, 0.8 },
		best = { "Quake", 0, 0.5, 2 },
	},
	RiverDrake = {
		bite = { { "Volley", 0, 0.125, 0.4, run = true }, { "Volley", 0.4375, 0.5625, 0.84, run = true }, { "Volley", 0.896, 1.021, 1.35, run = true } },
		heavy = { "Harpoon", 0, 0.5, 0.95, run = true },
		first = { "Jet", 0, 0.5, 1.1, run = true },
		second = { "Whirl", 0, 0.292, 0.68, run = "FUpR" },
		best = { "Flood", 0, 0.5, 1.05, run = true },
	},
	ShadowPanther = {
		bite = {
			{ "Claw2", 0, 0.1, 0.26, run = "FUpL", plant = true },
			{ "Claw1", 0, 0.1, 0.26, run = "FUpR", plant = true },
			{ "Claw2", 0, 0.1, 0.26, run = "FUpL", plant = true },
			{ "Claw3", 0, 0.2, 0.44, run = "FUpR", plant = true },
		},
		heavy = { "Heavy", 0, 0.34, 0.7 },
		first = { "Veil", 0, 0.3, 0.6 },
		second = { "Leap", 0, 0.6, 0.6 },
		best = { "Ambush", 0, 0.4, 0.7 },
	},
}

-- У кого своей записи нет, тот движется так: для ударов по обычаю приёма (way), для серии по очереди, last завершает серию.
local BEAST = {
	bite = { { "Attack", 0.3, 0.5, 0.78 }, { "Cast", 0.35, 0.5, 0.75 } },
	last = { "Ultimate", 0.5, 0.75, 1.15 },
	swing = { "Ultimate", 0.1, 0.75, 1.25 },
	line = { "Ultimate", 0.1, 0.75, 1.25 },
	breath = { "Cast", 0.35, 0.5, 0.92 },
	leap = { "Ultimate", 0.25, 0.5, 0.8 },
	ring = { "Buff", 0.2, 0.7, 1.1 },
	pool = { "Buff", 0.2, 0.7, 1.1 },
}
local BLUNT = { StoneGolem = true, RiverDrake = true, RuneRhino = true } -- бьют не когтями
local JET = { RiverDrake = "Jet", FrostBear = "Jet", StormGriffin = "Twister" } -- из чего струя, у остальных пламя
local SPIKE = { ShadowPanther = "Flame", Cerberus = "Flame", Sabertooth = "Bolt", StormGriffin = "Bolt" } -- что встаёт кругом, у остальных глыбы

local EASY = Color3.fromRGB(150, 236, 140)
local EVEN = Color3.fromRGB(255, 226, 120)
local DEADLY = Color3.fromRGB(255, 104, 84)

local Show = {}
Show.NET = Net.COLOR

local bodies = {} -- [зверь] = тело из Stage
local coals = Stage.beads(Color3.fromRGB(255, 120, 30), 0.8)
local GOLD, STONE = Color3.fromRGB(255, 214, 90), Color3.fromRGB(150, 236, 110)
local auras = {} -- золотая обводка после уворота, зелёная: каменная кожа. Первая для игрока, вторая для соперника в бою питомцев
for index = 1, 2 do
	auras[index] = Ui.make("Highlight", { FillTransparency = 1, OutlineColor = GOLD, DepthMode = Enum.HighlightDepthMode.Occluded, Enabled = false }, Stage.folder)
end

-- Прыжок: { движение, от, до }
local JUMPS = {
	AshWolf = { "Run", 0.1, 0.3 },
	StoneGolem = { "Jump", 0, 0.6 },
	RiverDrake = { "Run", 0.1, 0.35 },
	ShadowPanther = { "Jump", 0, 0.62 },
}
local LANDS = { ShadowPanther = { "Land", 0, 0.25 }, StoneGolem = { "Land", 0, 0.35 } } -- своё приземление, остальные сразу бегут
local DASHES = { ShadowPanther = { "Dash", 0, 0.24 }, StoneGolem = { "Dash", 0, 0.26 } } -- свой рывок, остальные просто бегут быстрее
local LEAP = { "Run", 0.1, 0.3 } -- остальные

local function sizeOf(beast): number
	return Hunt.sizeOf(beast) * Hunt.kinds[beast.species].body
end

local NEAR, AWAY = 165, 185 -- мелочь ближе первого появляется, дальше второго исчезает: её на острове много
-- Столб света над диким питомцем цвета его редкости: видно издалека, вблизи тает.
local function pillar(beast, body)
	local color = Catch.color(beast.rarity)
	for layer = 1, 2 do
		Glow.beam("thread", if layer == 1 then color else color:Lerp(Color3.new(1, 1, 1), 0.6), 1e9, function(_, beam, first, last)
			if bodies[beast] ~= body then
				return false
			end
			local at = body.creature.cframe.Position
			local far = math.clamp(((at - workspace.CurrentCamera.CFrame.Position).Magnitude - 45) / 50, 0, 1)
			local wide = (if layer == 1 then 9 else 3) + beast.rarity * (if layer == 1 then 1.5 else 0.5)
			first.WorldPosition, last.WorldPosition = at - up * 2, at + up * (110 + 25 * beast.rarity)
			beam.Width0, beam.Width1 = wide, wide
			local seen = far * (if layer == 1 then 0.55 else 0.8)
			beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1 - seen), NumberSequenceKeypoint.new(0.5, 1 - seen * 0.7), NumberSequenceKeypoint.new(1, 1) })
			return nil
		end, nil, { face = true, thick = 0.1, bright = 1.3, segments = 8 })
	end
end

local function born(beast)
	local you = beast.kind == "you"
	local body = Stage.body(beast.species, {
		size = sizeOf(beast),
		name = if you then nil else (beast.name or ""),
		reach = if beast.kind == "prey" then 55 elseif beast.kind == "boss" then 900 else 130,
	})
	body.level = beast.level
	bodies[beast] = body
	if beast.kind == "rival" then
		pillar(beast, body)
		if beast.rarity > 1 then -- редкий обведён своим цветом
			body.outline = Ui.make("Highlight", { FillTransparency = 1, OutlineColor = Catch.color(beast.rarity), OutlineTransparency = 0.15, DepthMode = Enum.HighlightDepthMode.Occluded }, Stage.folder)
		end
	end
	return body
end

local function drop(beast, body)
	if body.outline then
		body.outline:Destroy()
		body.outline = nil
	end
	if bodies[beast] == body then
		bodies[beast] = nil
	end
end

function Show.body(beast)
	return bodies[beast]
end

-- Все, кроме игрока, замирают посреди движения или отмирают. Сколько стояли, столько их удары ещё продлятся.
local froze = 0
function Show.freeze(you, on: boolean)
	local stood = os.clock() - froze
	froze = os.clock()
	for beast, body in bodies do
		if beast == you then
			continue
		elseif on then
			body.pace, body.creature.speed = body.creature.speed, 0
		elseif body.pace then
			body.creature.speed, body.pace = body.pace, nil
			body.busy += stood
		end
	end
end
-- Имена и полоски над головами.
function Show.tags(shown: boolean)
	for _, body in bodies do
		if body.tag then
			body.label.Parent.Enabled = shown
		end
	end
end

function Show.clear()
	for beast, body in bodies do
		Stage.unmark(beast)
		drop(beast, body)
		Stage.remove(body)
	end
	Net.clear()
end

local function mine(beast) -- его стихия
	return if beast.species == "FrostBear" then ice else Stage.family(beast.species)
end

local on = {}

function on.jab(world, event) -- удар гоблина: попадает через event.seconds
	Stage.act(bodies[event.beast], "Attack", 0.05, 0.9, event.long)
end

-- Точка перед грудью: отсюда бьют кулаки и вылетают снаряды.
local function front(creature, far: number?): Vector3
	return creature.cframe * Vector3.new(0, creature:height() * 0.55, -creature:front() - (far or 0.6) * creature.size)
end

local paw = 1 -- лапы бьют по очереди: 1 или -1

-- Волк бьёт своим огнём, как только его картинки нарисованы.
local function lava(beast): boolean
	return beast.species == "AshWolf" and Glow.ready()
end

-- У дрейка своя вода и лёд.
local function water(beast): boolean
	return beast.species == "RiverDrake" and Glow.ready()
end
-- Голем бьёт настоящими глыбами.
local function stone(beast): boolean
	return beast.species == "StoneGolem" and Golem.ready()
end
-- Пантера бьёт тенью.
local function shadow(beast): boolean
	return beast.species == "ShadowPanther" and Glow.ready()
end
local function soil(x: number, z: number): Vector3
	return (Stage.ground(x, z))
end
local function fistsOf(creature): { Vector3 }
	return { creature:spot("FingL"), creature:spot("FingR") }
end
local function mouthOf(creature): Vector3
	return creature:spot("Head", Vector3.new(0, -0.5, -1.62))
end

local function moveOf(beast, use: string)
	local species, combo = beast.species, beast.combo
	local own, skill = MOVES[species], Hunt.heroes[species][use]
	if own then
		return if use == "bite" then own[use][combo] else own[use]
	elseif use == "bite" then
		return if combo == #skill then BEAST.last else BEAST.bite[(combo - 1) % #BEAST.bite + 1]
	end
	return BEAST[skill.way]
end

-- За пантерой тянется тень. bones: за какими точками тела.
local function wake(creature, seconds: number, bones: { string }?)
	local spots = bones and {}
	for index, bone in bones or {} do
		(spots :: any)[index] = function()
			return creature:spot(bone)
		end
	end
	Panther.wake(function()
		return creature.cframe
	end, creature:height(), creature.size, seconds, spots)
end

-- Игрок начал приём
function on.skill(world, event)
	if event.skill.way == "scene" then -- его показывает Scene.luau
		return
	end
	local body, skill = bodies[event.beast], event.skill
	local creature, matter, move = body.creature, mine(event.beast), moveOf(event.beast, event.use)
	if skill.hit then
		Stage.act(body, move[1], move[2], move[3], skill.hit, move.run)
	else
		Stage.act(body, move[1], move[2], move[4], skill.long, move.run)
	end
	body.plant = move.plant and move.run
	local act = event.beast.act
	local function going(): boolean -- приём ещё длится
		return event.beast.act == act and creature.model ~= nil
	end
	if stone(event.beast) then
		local size = creature.size
		if event.use == "bite" then
			for side, bone in { "FingR", "FingL" } do -- третий удар обеими руками
				if event.beast.combo == side or event.beast.combo == 3 then
					Golem.swing(function()
						return creature:spot(bone)
					end, size, skill.hit, going)
				end
			end
		elseif event.use == "first" then
			Golem.lift(function()
				return creature:spot("FingR")
			end, Hunt.of(skill.radius, Hunt.sizeOf(event.beast)) * 0.5, skill.hit, going, soil)
		elseif event.use == "second" then
			Golem.raise(function(bone)
				return creature:spot(bone)
			end, size, skill.hit, going)
		elseif skill.hit then
			Golem.charge(function(bone)
				return creature:spot(bone)
			end, function()
				return creature.cframe.Position
			end, size, skill.hit, going)
		end
	end
	if event.use == "heavy" then
		Sfx.play("aura", 1.4)
		if shadow(event.beast) then
			task.delay(math.max(0, skill.hit - Panther.FALL), function()
				if bodies[event.beast] == body and going() then
					Panther.grip(function()
						return front(creature, 2) + up * 0.5 * creature.size
					end, 1.1 * creature.size)
				end
			end)
		end
		if water(event.beast) then
			Drake.charge(function(bone)
				return creature:spot(bone)
			end, function()
				return if going() then CFrame.new(mouthOf(creature)) * creature.cframe.Rotation else nil
			end, creature.size, skill.hit)
		end
		if lava(event.beast) then
			task.delay(math.max(0, skill.hit - Wolf.SNAP), function()
				if bodies[event.beast] == body and event.beast.act and event.beast.act.skill == skill then
					Wolf.jaws(function()
						return front(creature, 2.2) + up * 0.9 * creature.size
					end, 1.35 * creature.size, creature.cframe.LookVector)
				end
			end)
		end
	elseif event.use == "best" then
		if lava(event.beast) then
			Glow.dusk(0.8, 0.7)
			Wolf.howl(function()
				return creature.cframe
			end, creature:height(), body.size, 1.1)
		elseif water(event.beast) then
			Glow.dusk(1, 0.7, Drake.DUSK)
			Drake.rise(function()
				return creature.cframe
			end, creature:height(), creature.size, skill.hit)
		elseif stone(event.beast) then
			Glow.dusk(1.6, 0.6, Color3.fromRGB(190, 226, 214))
		elseif shadow(event.beast) then
			Glow.dusk(1.4, 0.9, Panther.DUSK)
			Panther.gather(function()
				return creature.cframe
			end, creature.size, skill.hit, going)
		else
			kit.seal(CFrame.new(creature.cframe.Position + up * 0.2), matter, 5 + 4 * body.size, 0.9)
		end
		if not water(event.beast) and not stone(event.beast) and not shadow(event.beast) then
			kit.wave(CFrame.new(creature.cframe.Position + up * 0.3), matter, 6 + 5 * body.size, 0.5)
		end
		Sfx.play("thunder", 0.8)
		kit.shake(0.7)
	elseif skill.way == "breath" then
		Sfx.play("burst", 0.6)
		Sfx.play(if event.beast.species == "RiverDrake" then "rain" else "storm", 1.3)
		kit.shake(0.5)
		local reach = skill.reach[1] * Hunt.sizeOf(event.beast) + skill.reach[2]
		if lava(event.beast) then
			Wolf.breath(function(): CFrame?
				if not going() then
					return nil
				end
				return creature.cframe * CFrame.new(0, creature:height() * 0.62, -creature:front() * 0.92) * CFrame.Angles(-0.02, 0, 0)
			end, reach, skill.long, 1.7 * creature.size, 26)
		elseif water(event.beast) then
			Drake.breath(function(): CFrame?
				return if going() then CFrame.new(mouthOf(creature)) * creature.cframe.Rotation * CFrame.Angles(-0.04, 0, 0) else nil
			end, reach, skill.long, 1.6 * creature.size, 24)
		end
	elseif skill.way == "pool" and water(event.beast) then
		Drake.scoop(function()
			return creature:spot("FPawR")
		end, creature.size, skill.hit)
	elseif skill.way == "leap" then
		if shadow(event.beast) then
			local at, normal = Stage.ground(creature.cframe.Position.X, creature.cframe.Position.Z)
			Panther.spring(at, normal, Vector3.new(act.dx, 0, act.dz), creature.size)
			wake(creature, skill.long, { "BPawL", "BPawR", "Tail5" })
		else
			kit.wave(CFrame.new(creature.cframe.Position + up * 0.3), matter, 4 * creature.size + 2, 0.4)
		end
		Sfx.play("slash", 0.55)
	elseif shadow(event.beast) and event.use == "first" then
		Panther.gather(function()
			return creature.cframe
		end, 0.8 * creature.size, skill.hit, going)
		Sfx.play("aura", 0.7)
	end
end

-- Каменные глыбы или языки пламени встают кругом.
local function ringOf(at: Vector3, matter, kind: string, count: number, radius: number, tall: number, seconds: number, wait: number?)
	for index = 1, count do
		local angle = index * 2 * math.pi / count + math.random() * 0.4
		local spot = at + kit.around(angle, radius * (0.8 + math.random() * 0.3))
		local place = CFrame.new((Stage.ground(spot.X, spot.Z)) - up * 0.3) * CFrame.Angles(0, -angle, 0) * CFrame.Angles(0, 0, -0.2 - math.random() * 0.25) * CFrame.Angles(0, math.random() * 6, 0)
		local high = tall * (0.7 + math.random() * 0.5)
		kit.show(kind, matter, seconds, function(t)
			local grow = kit.pop(t, 0.14, 0.3)
			return place, Vector3.new(high * math.min(1, grow + 0.2), high * grow, high * math.min(1, grow + 0.2))
		end, (wait or 0) + math.random() * 0.06)
	end
end

local function crater(at: Vector3, matter, radius: number)
	local wide = radius / 7.4
	kit.show("Crater", kit.bright(matter), 2.4, function(t)
		local grow = kit.pop(math.min(0.5, t * 4), 0.4, 0.001)
		return CFrame.new(at - up * 0.1), Vector3.new(wide, wide * 0.7 * math.max(0.1, grow), wide) * math.min(1, 0.4 + t * 6), math.max(0, t * 3 - 2)
	end)
end

-- Удар вокруг себя: прыжок вулкана, кулаки голема, дрожь земли, землетрясение.
function on.ring(world, event)
	local matter, at, radius = mine(event.beast), Stage.ground(event.x, event.z), event.radius
	if stone(event.beast) then
		local fists = fistsOf(bodies[event.beast].creature)
		if event.use == "bite" then
			Golem.slam(at, bodies[event.beast].creature.cframe.LookVector, fists, radius, soil)
			kit.shake(if event.touched > 0 then 1 else 0.7)
		elseif event.use == "best" then
			-- первый удар правой, второй левой, третий обеими
			Golem.quake(at, if event.wave < 3 then { fists[3 - event.wave] } else fists, radius, event.wave, soil)
		else
			Golem.tremor(at, radius, soil, bodies[event.beast].creature:spot("BFootR"))
		end
		Sfx.play("slam", math.clamp(1.25 - radius * 0.035, 0.55, 1.1))
	elseif shadow(event.beast) then
		local body = bodies[event.beast]
		local way = Vector3.new(event.beast.fx, 0, event.beast.fz)
		local _, normal = Stage.ground(event.x, event.z)
		if event.use == "first" then
			Panther.veil(at, normal, way, radius, body.creature.size)
			Stage.buzz(0.6, 0.3)
			Sfx.play("storm", 0.7)
			Sfx.play("burst", 0.5)
			kit.shake(0.6)
			return
		end
		Panther.land(at, normal, way, radius)
		local move = LANDS.ShadowPanther
		Stage.act(body, move[1], move[2], move[3], move[3] - move[2], true)
		Sfx.play("slam", 0.8)
		Sfx.play("slash", 0.7)
	else
		Stage.slam(at, matter, radius)
	end
	if event.use == "bite" then
		Stage.stop(if event.touched > 0 then 0.07 else 0)
		Stage.buzz(if event.touched > 0 then 0.6 else 0.3, 0.18)
		return
	end
	Stage.stop(0.08)
	Stage.buzz(1, 0.35)
	Sfx.play("burst", 0.7)
	kit.shake(1.25)
	if stone(event.beast) then
		Sfx.play("thunder", 0.5)
	elseif lava(event.beast) then
		crater(at, matter, radius)
		Wolf.erupt(at, radius)
	elseif shadow(event.beast) then
		return
	elseif event.beast.species == "AshWolf" then
		crater(at, matter, radius)
		for index = 1, 9 do
			local angle = index * 2 * math.pi / 9 + math.random() * 0.5
			local spot = at + kit.around(angle, radius * (0.65 + math.random() * 0.3))
			Stage.flame(Stage.ground(spot.X, spot.Z), matter, 0.5 + radius * 0.06, 0.5 + radius * 0.09, 1.1, 0.04 + math.random() * 0.12)
		end
	elseif SPIKE[event.beast.species] then
		ringOf(at, matter, SPIKE[event.beast.species], 9, radius * 0.85, 0.3 + radius * 0.06, 0.8)
		ringOf(at, kit.bright(matter), SPIKE[event.beast.species], 5, radius * 0.45, 0.2 + radius * 0.05, 0.7, 0.05)
	elseif event.use == "best" and matter == kit.matter.Earth then -- каменные кулаки пробивают землю
		if event.wave == 1 then
			crater(at, matter, radius)
		end
		ringOf(at, matter, "Fist", 5 + event.wave * 2, radius * 0.85, 0.12 + radius * 0.022, 0.9)
	else
		ringOf(at, matter, "Spire", 12, radius * 0.8, 0.25 + radius * 0.045, 0.9)
		ringOf(at, matter, "Spire", 6, radius * 0.4, 0.2 + radius * 0.03, 0.8, 0.04)
	end
end

local FLY = { bite = "Spire", heavy = "Icicle", first = "Rock", best = "Wave" }
local LONG = { Spire = 5, Icicle = 10.5 }
-- Снаряд дрейка: стрела, гарпун или волна. Стрела вылетает из пасти и за несколько шагов выходит на свою высоту.
local function pour(world, shot, heavy: boolean?)
	local creature = bodies[shot.by].creature
	local way = Vector3.new(shot.dx, 0, shot.dz)
	local far = shot.far / shot.skill.speed
	shot.drawn = true
	if shot.use == "best" then
		Drake.flood(function(): Vector3?
			return if shot.gone then nil else Vector3.new(shot.x, Land.height(shot.x, shot.z), shot.z)
		end, way, shot.radius, far + 0.3, Land.height)
		return
	end
	local mouth, lift = mouthOf(creature), math.max(1.2, creature:height() * 0.5)
	local off = mouth - Vector3.new(shot.x, Land.height(shot.x, shot.z) + lift, shot.z)
	Drake.spit(mouth, way, creature.size, heavy)
	Drake.arrow(function(): Vector3?
		if shot.gone then
			return nil
		end
		return Vector3.new(shot.x, Land.height(shot.x, shot.z) + lift, shot.z) + off * math.max(0, 1 - shot.way / 9) ^ 2
	end, way, creature.size, far + 0.3, heavy, shot.use == "heavy")
end

-- Снаряд летит, пока его ведёт Hunt: shot.gone значит, что он уже разбился.
local function fly(world, shot)
	local kind, matter = FLY[shot.use], if shot.by.species == "RiverDrake" then ice else mine(shot.by)
	local ahead = Vector3.new(shot.dx, 0, shot.dz)
	local lift = bodies[shot.by].creature:height() * 0.5
	if stone(shot.by) then
		shot.drawn = true
		local hand = bodies[shot.by].creature:spot("FingR") -- летит прямо из руки
		local off = hand - Vector3.new(shot.x, Land.height(shot.x, shot.z) + lift, shot.z)
		Golem.boulder(function(): CFrame?
			if shot.gone then
				return nil
			end
			local share = shot.way / shot.far
			local at = Vector3.new(shot.x, Land.height(shot.x, shot.z) + lift * (1 - share) + 4 * share * (1 - share) * (4 + shot.far * 0.16), shot.z)
			at += off * math.max(0, 1 - shot.way / 8) ^ 2
			return CFrame.lookAt(at, at + ahead) * CFrame.Angles(-share * 9, 0, 0)
		end, shot.radius * 0.5, shot.far / shot.skill.speed + 0.4)
		return
	end
	local item
	item = kit.show(kind, matter, shot.far / shot.skill.speed + 0.4, function()
		if shot.gone then
			item.seconds = 0
		end
		local ground = Land.height(shot.x, shot.z)
		local share = shot.way / shot.far
		if kind == "Wave" then
			local big = shot.radius / 13 * math.min(1, 0.3 + shot.way / 6) * math.min(1, (1 - share) * 4 + 0.15)
			local at = Vector3.new(shot.x, ground - 0.2, shot.z)
			return CFrame.lookAt(at, at + ahead), Vector3.new(big, big * (1 + 0.05 * math.sin(shot.way)), big)
		elseif kind == "Rock" then
			local big = shot.radius * 0.36
			local at = Vector3.new(shot.x, ground + lift * (1 - share) + 4 * share * (1 - share) * (4 + shot.far * 0.16), shot.z)
			return CFrame.lookAt(at, at + ahead) * CFrame.Angles(-share * 9, 0, 0), big
		end
		local big = shot.radius * (if kind == "Spire" then 0.62 else 0.42)
		local at = Vector3.new(shot.x, ground + math.max(1.2, lift), shot.z)
		return CFrame.lookAt(at, at + ahead) * CFrame.Angles(0, 0, shot.way * 0.25) * CFrame.Angles(-math.pi / 2, 0, 0) * CFrame.new(0, -LONG[kind] * big / 2, 0), big
	end)
	shot.trail = 0
end

-- Хвост за снарядом: искры, а за волной пена.
local function trail(world, shot, dt: number)
	shot.trail = (shot.trail or 0) + dt
	while shot.trail > 0.03 do
		shot.trail -= 0.03
		local wave = shot.use == "best"
		local side = (math.random() - 0.5) * 2 * shot.radius
		local x, z = shot.x - shot.dz * side, shot.z + shot.dx * side
		local at = Vector3.new(x, Land.height(x, z) + (if wave then 0.4 else bodies[shot.by].creature:height() * 0.5), z)
		local size = (if wave then 0.5 else 0.45) * shot.radius * (0.6 + math.random() * 0.6)
		local rise = if wave then 5 else 0
		kit.show("Star", if math.random() < 0.5 then ice else kit.bright(ice), if wave then 0.6 else 0.26, function(t)
			return CFrame.new(at + up * rise * t * (1 - t) * 2) * CFrame.Angles(0, t * 6, 0), size * (1 - t)
		end)
	end
end

function on.boom(world, event)
	local shot = event.shot
	local at = Stage.ground(shot.x, shot.z)
	if event.struck or shot.use == "first" then -- валун бьёт и о землю, остальные снаряды только в цель
		Stage.buzz(if shot.use == "bite" then 0.3 else 0.8, if shot.use == "bite" then 0.1 else 0.25)
	end
	if shot.use == "first" and stone(shot.by) then
		Golem.crash(at, shot.radius, soil)
		Sfx.play("slam", 0.9)
		kit.shake(Stage.near(at, 150) * 0.9)
		Stage.stop(0.06)
	elseif shot.use == "first" then
		Stage.slam(at, mine(event.shot.by), shot.radius)
		ringOf(at, mine(event.shot.by), "Rock", 7, shot.radius * 0.6, 0.3 + shot.radius * 0.05, 0.8)
		Stage.stop(0.06)
	elseif shot.drawn then
		local way = Vector3.new(shot.dx, 0, shot.dz)
		if shot.use == "best" then
			Drake.crash(at, way, shot.radius)
			Sfx.play("burst", 0.9)
		else
			local creature = bodies[event.shot.by].creature
			Drake.splash(at + up * math.max(1.2, creature:height() * 0.5), creature.size * (if event.struck then 0.8 else 0.5), way)
			if event.struck then
				Sfx.play("hit", 1.25 + math.random() * 0.2)
			end
		end
	elseif shot.use == "best" then
		kit.wave(CFrame.new(at + up * 0.3), ice, shot.radius * 1.3, 0.6)
		ringOf(at, ice, "Spire", 9, shot.radius * 0.8, 0.2 + shot.radius * 0.05, 1)
		Sfx.play("burst", 0.9)
	else
		local middle = at + up * bodies[event.shot.by].creature:height() * 0.5
		kit.debris(middle, at.Y, ice, 5, 5)
		if event.struck then
			kit.flare(middle, ice, 1.2 + shot.radius)
			Sfx.play("hit", 1.25 + math.random() * 0.2)
		end
	end
end

-- Буря вокруг волка и водоворот: крутятся, пока место бьёт.
local function brew(world, pool)
	local storm = pool.skill.follow
	if storm and shadow(pool.by) then
		pool.drawn = true
		Panther.haunt(function(): (Vector3?, number?)
			if pool.gone or pool.left <= 0 then
				return nil, nil
			end
			return (Stage.ground(pool.x, pool.z)), pool.radius
		end, pool.skill.lasts)
		return
	elseif storm and lava(pool.by) then
		pool.drawn = true
		Wolf.storm(function(): (Vector3?, number?)
			if pool.gone or pool.left <= 0 then
				return nil, nil
			end
			return (Stage.ground(pool.x, pool.z)), pool.radius
		end, pool.skill.lasts, true)
		return
	end
	if not storm and water(pool.by) then
		pool.drawn = true
		Drake.whirlpool(function(): (Vector3?, number?)
			if pool.gone or pool.left <= 0 then
				return nil, nil
			end
			return (Stage.ground(pool.x, pool.z)), pool.radius
		end, pool.skill.lasts, Land.height, bodies[pool.by].creature:spot("FPawR"))
		return
	end
	local matter = if storm then mine(pool.by) else kit.matter.Water
	local items = {}
	local function add(kind: string, paint, look)
		local item
		item = kit.show(kind, paint, pool.skill.lasts + 0.5, function(t)
			if pool.gone then
				item.seconds = 0
			end
			local time = t * item.seconds
			local grow = math.min(1, time * 4, math.max(0.02, pool.left * 3))
			return look(time, grow, Stage.ground(pool.x, pool.z))
		end)
		table.insert(items, item)
	end
	local wide = pool.radius
	add("Ring", kit.bright(matter), function(time, grow, at)
		return CFrame.new(at + up * 0.3) * CFrame.Angles(0, time * 2, 0), Vector3.new(wide / 4.9 * grow, 2.2, wide / 4.9 * grow), 0.25
	end)
	if storm then
		for index = 1, 2 do
			add("Ring", matter, function(time, grow, at)
				local pulse = (time * 1.2 + index * 0.5) % 1
				return CFrame.new(at + up * 0.4) * CFrame.Angles(0, -time * 3, 0), Vector3.new(wide / 4.9 * pulse * grow, 3 * (1 - pulse) + 0.1, wide / 4.9 * pulse * grow), pulse
			end)
		end
	else
		for index = 1, 3 do -- воронка: чем выше, тем шире и бледнее
			add("Swirl", if index == 2 then kit.bright(matter) else matter, function(time, grow, at)
				local thick = wide / 2.7 * (0.35 + index * 0.18) * grow
				return CFrame.new(at) * CFrame.Angles(0, index * 2 - time * (13 - index * 2), 0), Vector3.new(thick, wide * (0.05 + 0.05 * index) * grow, thick), 0.1 + index * 0.12
			end)
		end
		add("Pool", matter, function(time, grow, at)
			return CFrame.new(at + up * 0.15) * CFrame.Angles(0, -time * 5, 0), Vector3.new(wide / 5 * grow, 2, wide / 5 * grow), 0.2
		end)
	end
end

local licks = 0
-- Языки пламени бегут по краю бури, капли летят к середине водоворота.
local function boil(world, pool, dt: number)
	if pool.drawn then
		return
	end
	licks += dt
	while licks > 0.035 do
		licks -= 0.035
		local angle = math.random() * 2 * math.pi
		local storm = pool.skill.follow
		local out = kit.around(angle, pool.radius * (if storm then 0.55 + math.random() * 0.45 else 0.9))
		local at = Stage.ground(pool.x + out.X, pool.z + out.Z)
		if storm then
			Stage.flame(at, mine(pool.by), 0.5 + pool.radius * 0.07, 0.5 + pool.radius * 0.1, 0.55)
		else
			kit.show("Star", ice, 0.5, function(t)
				local turn = CFrame.new(pool.x, at.Y + 0.6 + 2.5 * t, pool.z) * CFrame.Angles(0, -t * 3, 0) * CFrame.new(out * (1 - 0.8 * t))
				return turn, (0.25 + pool.radius * 0.03) * math.min(1, (1 - t) * 3)
			end)
		end
	end
end

-- Полоса вперёд: каменный хребет вырастает от голема к врагу.
local function ridge(zone, matter, kind: string?)
	local at = Stage.ground(zone.x, zone.z)
	kit.crack(at + up * 0.1, matter, zone.wide * 2, 1)
	for index = 1, 9 do
		local far = zone.long * index / 9
		for side = -1, 1, 2 do
			local off = side * zone.wide * (0.15 + math.random() * 0.35)
			local x, z = zone.x + zone.dx * far - zone.dz * off, zone.z + zone.dz * far + zone.dx * off
			local place = CFrame.new((Stage.ground(x, z)) - up * 0.4) * CFrame.lookAt(Vector3.zero, Vector3.new(zone.dx, 0, zone.dz)) * CFrame.Angles(-0.35, 0, -side * 0.3) * CFrame.Angles(0, math.random() * 6, 0)
			local high = zone.wide * (0.28 + 0.03 * index) * (0.8 + math.random() * 0.4)
			kit.show(kind or "Spire", matter, 0.95, function(t)
				local grow = kit.pop(t, 0.12, 0.3)
				return place, Vector3.new(high * 1.3 * math.min(1, grow + 0.2), high * grow, high * 1.3 * math.min(1, grow + 0.2))
			end, index * 0.022)
		end
	end
	kit.shake(1)
	Sfx.play("slam", 0.7)
end

-- Приём игрока ударил: клыки сомкнулись, кулак дошёл, снаряд вылетел.
function on.hit(world, event)
	if event.skill.way == "scene" then
		return
	end
	local body, skill = bodies[event.beast], event.skill
	local creature, matter, move = body.creature, mine(event.beast), moveOf(event.beast, event.use)
	local waves = skill.waves or 1
	if waves == 1 then
		Stage.act(body, move[1], move[3], move[4], skill.long - skill.hit, move.run)
	else -- бьёт несколько раз: удар, снова замах
		Stage.act(body, move[1], move[3], move[4], skill.gap * 0.4)
		if event.wave < waves then
			task.delay(skill.gap * 0.42, function()
				Stage.act(body, move[1], move[2] + 0.2, move[3], skill.gap * 0.56)
			end)
		end
	end
	if skill.way == "ring" then
		on.ring(world, event)
	elseif skill.way == "line" then
		if stone(event.beast) then
			local zone = event.zone
			Golem.fissure(Stage.ground(zone.x, zone.z), Vector3.new(zone.dx, 0, zone.dz), zone.long, zone.wide, fistsOf(creature), soil)
			kit.shake(1.1)
			Sfx.play("slam", 0.7)
			task.delay(0.3, Sfx.play, "burst", 0.6)
		else
			ridge(event.zone, matter)
		end
		Stage.stop(if event.touched > 0 then 0.12 else 0.03)
		Stage.buzz(1, 0.3)
	elseif skill.way == "shot" then
		local wet = water(event.beast)
		if wet then
			pour(world, event.shot, event.heavy)
		else
			fly(world, event.shot)
		end
		local at = front(creature, 0.2)
		if event.use == "bite" then
			Sfx.play("bolt", 1.2 + math.random() * 0.2)
			if not wet then
				kit.puff(at, ice, 5, 0.6 * creature.size, 6)
			end
		else
			if stone(event.beast) then
				Golem.dust(CFrame.new(at), 6, 2.2 * creature.size, 12 * creature.size, 60)
			elseif not wet then
				kit.flare(at, if event.use == "first" then matter else ice, 2.2 * creature.size)
			end
			Sfx.play(if event.use == "best" then "rain" else "slash", 0.6)
			kit.shake(if event.use == "best" then 1.2 else 0.6)
		end
	elseif skill.way == "pool" then
		brew(world, event.pool)
		if event.use == "best" and shadow(event.beast) then -- щелчок челюстей из мглы
			local size = creature.size
			Panther.claws(front(creature, 1.9) + up * 0.9 * size, 1.25 * size, math.rad(38), 2)
			Panther.claws(front(creature, 1.9) + up * 0.9 * size, 1.25 * size, math.rad(-38), 2)
			Panther.impact(front(creature, 2) + up * 0.7 * size, size, creature.cframe.LookVector)
		end
		Sfx.play("storm", if skill.follow then 0.6 else 0.9)
		kit.shake(0.9)
	else
		local at, strong = front(creature), event.use == "heavy"
		if lava(event.beast) then
			-- камера за спиной: следы крупные и выше волка, иначе он сам их закроет
			local size = creature.size * (if event.heavy then 1.35 else 0.95)
			if not strong then -- сильный удар это пасть, она началась ещё на замахе
				local spot = front(creature, 1.8) + up * 0.7 * creature.size
				paw = -paw
				Wolf.claws(spot, size, math.rad(38 + math.random() * 14) * paw, if event.heavy then 4 else 3)
				if event.touched > 0 then
					Wolf.impact(spot, size * 0.7, creature.cframe.LookVector)
				end
			end
		elseif shadow(event.beast) then
			local size, ahead = creature.size, creature.cframe.LookVector
			if strong then -- ленты начались ещё на замахе
				local paws = (creature:spot("FPawL") + creature:spot("FPawR")) / 2
				local at, normal = Stage.ground(paws.X, paws.Z)
				Panther.slam(at, normal, ahead, size)
				if event.touched > 0 then
					Panther.impact(front(creature, 2) + up * 0.6 * size, size, ahead)
				end
			else
				local side = if event.beast.combo % 2 == 1 then -1 else 1 -- какой лапой
				local spot, big = front(creature, 1.8) + up * 0.75 * size, size * (if event.heavy then 1.3 else 0.92)
				Panther.claws(spot, big, math.rad(34 + math.random() * 14) * side, if event.heavy then 3 else 2)
				if event.touched > 0 then
					Panther.impact(spot, size * (if event.heavy then 0.85 else 0.62), ahead)
				end
			end
		elseif stone(event.beast) then
			local side = if event.beast.combo == 2 then -1 else 1
			Golem.punch(creature:spot(if side == 1 then "FingR" else "FingL"), creature.cframe.LookVector, side, creature.size, event.touched > 0, soil)
		elseif not BLUNT[event.beast.species] then
			Stage.claws(at + up * 0.4 * creature.size, matter, creature.size * (if strong then 1.6 else 1.1), event.heavy)
		else
			kit.flare(at, matter, 1.8 * creature.size)
			kit.wave(CFrame.lookAt(at, at + creature.cframe.LookVector) * CFrame.Angles(math.pi / 2, 0, 0), matter, 2.6 * creature.size, 0.26)
			kit.puff(at, matter, 6, 0.8 * creature.size, 8)
		end
		if event.touched > 0 then
			Stage.stop(if strong then 0.13 elseif event.heavy then 0.09 else 0.035)
			kit.shake(if strong then 1.1 elseif event.heavy then 0.75 else 0.35)
			Stage.buzz(if strong then 1 elseif event.heavy then 0.65 else 0.35, if strong then 0.28 elseif event.heavy then 0.18 else 0.1)
			Sfx.play("hit", if event.heavy then 0.7 else 0.95 + math.random() * 0.25)
			if event.heavy then
				Sfx.play("burst", 1.2)
			end
		else
			Sfx.play("miss", if event.heavy then 0.75 else 1)
		end
	end
end

function on.jump(world, event)
	local body = bodies[event.beast]
	local at, matter = body.creature.cframe.Position, mine(event.beast)
	Sfx.play("miss", 0.7)
	kit.puff(at + up * 0.3, matter, 6, 0.9 * body.size, 7)
	local move = JUMPS[event.beast.species] or LEAP
	if not event.beast.act then
		Stage.act(body, move[1], move[2], move[3], Hunt.heroes[event.beast.species].jump.long)
	end
end

function on.touch(world, event)
	local body = bodies[event.beast]
	local at = body.creature.cframe.Position
	local move = LANDS[event.beast.species]
	if move and not event.beast.act then
		Stage.act(body, move[1], move[2], move[3], move[3] - move[2], true)
	end
	if event.radius then
		Stage.slam(at, mine(event.beast), event.radius)
	else
		kit.wave(CFrame.new(at + up * 0.2), mine(event.beast), 1.5 + 2 * body.size, 0.3)
		Sfx.play("click", 0.6)
	end
end

function on.hurt(world, event)
	local body, you, by = bodies[event.beast], world.you, event.by
	local fighter = by ~= nil and (by == you or by == world.foe)
	if fighter then
		if lava(by) or water(by) or stone(by) or shadow(by) then
			local creature = body.creature
			local size = math.clamp(creature.size, 0.6, 2.2) * (if event.heavy then 1.3 else 0.8)
			Effects.flash(creature, if lava(by) then Wolf.HEAT elseif water(by) then Drake.COLD elseif shadow(by) then Panther.GLOW else Golem.AQUA, if event.heavy then 0.75 else 0.5)
			if stone(by) then
				Golem.crumble(creature:middle(), size)
			elseif lava(by) then
				Wolf.scorch(creature:middle(), size)
			elseif shadow(by) then
				Panther.bruise(creature:middle(), size)
			else
				Drake.chill(creature:middle(), size)
			end
			if os.clock() > body.busy then
				Stage.act(body, "Hit", 0.05, 0.4, 0.3)
			end
		else
			Stage.hit(body, mine(by), event.heavy)
		end
	end
	if by == you then
		Effects.float(body.creature, tostring(math.ceil(event.amount)), if event.heavy then Color3.fromRGB(255, 196, 70) else Color3.fromRGB(255, 240, 220), event.heavy)
	elseif event.beast == you then
		if not fighter then
			Stage.hit(body, Stage.family((by or you).species), event.heavy)
		end
		Effects.float(body.creature, `-{math.ceil(event.amount)}`, DEADLY, event.heavy)
		Stage.stop(if event.heavy then 0.07 else 0)
		Stage.buzz(0.8, 0.25)
		kit.shake(0.8)
		Sfx.play("hit", 0.6)
	elseif Stage.near(body.creature.cframe.Position, 90) > 0 then
		Stage.hit(body, Stage.family((by or event.beast).species))
	end
end

function on.stagger(world, event)
	Stage.unmark(event.beast)
	Effects.float(bodies[event.beast].creature, "сбит!", EVEN)
	Stage.act(bodies[event.beast], "Hit", 0, 0.6, 0.6)
end

function on.die(world, event)
	local beast, body = event.beast, bodies[event.beast]
	Stage.unmark(beast)
	if beast.kind == "you" or beast.kind == "foe" then
		Stage.act(body, "Faint", 0, 1.45, 1.2)
		Sfx.play("faint")
		local victor = event.by and event.by.kind ~= "prey" and event.by.kind ~= "boss" and bodies[event.by]
		if victor then -- торжествует и уходит, см. quits в Hunt
			Stage.act(victor, "Buff", 0.3, 1.2, 0.7)
		end
		return
	end
	drop(beast, body)
	Stage.fall(body, beast.kind == "prey")
	if event.by == world.you then
		Sfx.play("faint", if beast.kind == "prey" then 1.5 else 0.9)
		if beast.kind ~= "prey" then
			Stage.stop(0.12)
			Stage.slam(body.creature.cframe.Position, mine(world.you), 5 + 4 * body.size)
		end
	end
end

function on.back(world, event)
	if event.fell then -- вместо упавшего вышел другой
		Show.swap(world)
		return
	end
	local body = bodies[event.beast]
	body.busy = 0
	body.creature:play("Idle")
	Effects.enter(body.creature, Data.species[event.beast.species].family)
end

function on.rested(world, event)
	Sfx.play("heal", 1.2)
end

function on.gone(world, event) -- погостил и ушёл
	local body = bodies[event.beast]
	Stage.unmark(event.beast)
	if body then
		kit.puff(body.creature:middle(), Stage.family(event.beast.species), 20, 1.6 * body.size, 10)
		drop(event.beast, body)
		Stage.remove(body)
	end
end

function on.appear(world, event)
	Sfx.play("heal", 0.7)
	Sfx.play("thunder", 1.3 - 0.15 * event.beast.rarity)
end

function on.scare(world, event)
	Effects.float(bodies[event.beast].creature, "!", EVEN, true)
end

local LOW = Color3.fromRGB(255, 150, 20) -- такой удар можно перепрыгнуть
local HALF = 0.09 -- столько летит сам удар после замаха, см. strike в Hunt.luau
function on.wind(world, event)
	local body = bodies[event.beast]
	Stage.windUp(body, event.zone.shape == "circle", event.seconds + HALF)
	if Stage.near(body.creature.cframe.Position, 170) > 0 then
		Stage.mark(event.beast, event.zone, event.seconds + HALF, if event.low then LOW else nil)
		if event.target == world.you then
			Sfx.play("aura", 0.8)
		end
	end
end

function on.strike(world, event)
	local body, zone = bodies[event.beast], event.zone
	Stage.unmark(event.beast)
	Stage.follow(body)
	local matter = Stage.family(event.beast.species)
	local at = Stage.ground(zone.x, zone.z)
	if zone.shape == "circle" then
		Stage.slam(at, matter, zone.radius)
	elseif Stage.near(at, 120) > 0 then
		Sfx.play("slash", 0.75)
		for index = 1, 4 do
			local x, z = zone.x + zone.dx * zone.long * index / 4, zone.z + zone.dz * zone.long * index / 4
			kit.puff(Stage.ground(x, z) + up, matter, 7, zone.wide * 0.5, 8, 2)
		end
	end
end

-- Особый удар: рык, потом сразу несколько мест на земле.
function on.special(world, event)
	local body = bodies[event.beast]
	Stage.windUp(body, true, event.seconds + HALF)
	local at = body.creature.cframe.Position
	if Stage.near(at, 150) > 0 then
		kit.wave(CFrame.new(at + up * 0.3), Stage.family(event.beast.species), 3 + 4 * body.size, 0.5)
		Sfx.play("storm", 0.5)
		kit.shake(0.4)
	end
end

local FALLS = 0.4 -- столько летит с неба то, что падает кругом
function on.danger(world, event)
	local zone, danger = event.zone, event.danger
	Stage.mark(danger, zone, event.seconds, if event.low then LOW else nil)
	if danger.special == "rain" then
		local matter, at = Stage.family(event.beast.species), Stage.ground(zone.x, zone.z)
		local kind = SPIKE[event.beast.species] or "Rock"
		local big = zone.radius * (if kind == "Rock" then 0.3 else 0.24)
		kit.show(kind, matter, FALLS, function(t)
			if danger.off then
				return CFrame.new(0, -500, 0), 0.01
			end
			return CFrame.new(at + up * (1 + 46 * (1 - t) ^ 1.4) + Vector3.new(9 * (1 - t), 0, 5 * (1 - t))) * CFrame.Angles(math.pi + t * 2, t * 5, 0), big
		end, math.max(0, event.seconds - FALLS))
	end
end

function on.blast(world, event)
	local zone, matter = event.zone, Stage.family(event.beast.species)
	Stage.unmark(event.danger)
	if bodies[event.beast] then
		Stage.follow(bodies[event.beast])
	end
	if zone.shape == "line" then
		ridge(zone, matter, SPIKE[event.beast.species])
	else
		local at = Stage.ground(zone.x, zone.z)
		Stage.slam(at, matter, zone.radius)
		ringOf(at, matter, SPIKE[event.beast.species] or "Spire", 7, zone.radius * 0.6, 0.25 + zone.radius * 0.06, 0.75)
	end
end

function on.fade(world, event)
	if event.danger then -- удар сорвался
		event.danger.off = true
		Stage.unmark(event.danger)
	end
end

function on.fury(world, event)
	local body = bodies[event.beast]
	Effects.float(body.creature, "В ярости!", DEADLY, true)
	Effects.flash(body.creature, DEADLY, 0.8)
	Stage.act(body, "Buff", 0.3, 1.2, 0.6)
	kit.wave(CFrame.new(body.creature.cframe.Position + up * 0.3), Stage.family(event.beast.species), 6 + 6 * body.size, 0.6)
	kit.shake(0.9)
	Sfx.play("thunder", 0.9)
	Sfx.play("storm", 0.45)
end

-- Без сил: лежит и ждёт сетку.
function on.down(world, event)
	local body = bodies[event.beast]
	Stage.unmark(event.beast)
	Stage.act(body, "Faint", 0, 1.45, 0.9)
	body.busy, body.clip = math.huge, nil
	Effects.float(body.creature, "Без сил!", Net.COLOR, true)
	Stage.drag(0.5)
	Sfx.play("faint", 0.8)
	Sfx.play("good", 1.3)
end

function on.dodge(world, event)
	Stage.drag(0.35)
	Effects.float(bodies[event.beast].creature, "Уворот! Удары сильнее", EVEN, true)
	Sfx.play("good", 1.5)
end

function on.dash(world, event)
	local body = bodies[event.beast]
	body.busy = 0
	Sfx.play("miss", 0.6)
	local move = DASHES[event.beast.species]
	if move then
		Stage.act(body, move[1], move[2], move[3], event.beast.act.long)
	end
	if shadow(event.beast) then
		local creature = body.creature
		local at, normal = Stage.ground(creature.cframe.Position.X, creature.cframe.Position.Z)
		Panther.spring(at, normal, Vector3.new(event.beast.act.dx, 0, event.beast.act.dz), 0.75 * creature.size)
		wake(creature, 0.3)
		return
	elseif lava(event.beast) then
		local creature = body.creature
		Wolf.dash(function()
			return creature.cframe
		end, creature:height(), 1.7 * creature.size, 0.3)
		return
	elseif water(event.beast) then
		local creature = body.creature
		Drake.dash(function()
			return creature.cframe
		end, creature:height(), 1.5 * creature.size, 0.3)
		return
	elseif stone(event.beast) then
		local creature = body.creature
		Golem.dash(function()
			return creature.cframe
		end, creature.size, 0.3, soil)
		return
	end
	for index = 0, 5 do
		task.delay(index * 0.045, function()
			local creature = body.creature
			local at, matter = creature.cframe.Position - up * 0.2, mine(event.beast)
			if matter == fire then
				Stage.flame(at, fire, 0.55 * creature.size, 0.75 * creature.size, 0.5)
			else
				kit.puff(at + up * creature.size, if event.beast.species == "RiverDrake" then ice else matter, 8, 1.3 * creature.size, 6)
			end
		end)
	end
end

function on.grow(world, event)
	local body = bodies[event.beast]
	Stage.grow(body, sizeOf(event.beast))
	local at = body.creature.cframe.Position
	if event.beast.kind == "you" then
		kit.wave(CFrame.new(at + up * 0.3), mine(event.beast), 6 + 5 * body.size, 0.6)
		if lava(event.beast) then
			local creature = body.creature
			Wolf.howl(function()
				return creature.cframe
			end, creature:height(), body.size, 1.2)
			kit.shake(0.7)
			task.spawn(Sfx.tune, true)
			return
		end
		kit.seal(CFrame.new(at + up * 0.2), mine(event.beast), 4 + 3 * body.size, 1)
		for index = 1, 10 do
			local spot = at + kit.around(index * 0.63, 2.6 * body.size)
			Stage.flame(spot, mine(event.beast), 0.5 * body.size, 0.9 * body.size, 0.8, index * 0.02)
		end
		kit.shake(0.7)
		task.spawn(Sfx.tune, true)
	elseif Stage.near(at, 90) > 0 then
		kit.wave(CFrame.new(at + up * 0.3), Stage.family(event.beast.species), 3 + 3 * body.size, 0.5)
	end
end

function on.smash(world, event)
	local model = Scenery.models[Layout.props[event.prop]]
	if model then -- его могли ещё не поставить
		Scenery.models[Layout.props[event.prop]] = nil
		Stage.topple(model, bodies[event.beast].creature.cframe.Position)
	end
end

-- Сетка

function on.throw(world, event)
	local body = bodies[event.beast]
	if not event.beast.act then
		Stage.act(body, "Cast", 0.35, 0.8, 0.32)
	end
	Net.throw(event.net, front(body.creature, 0.4) + up * 0.5 * body.creature.size, Hunt.sizeOf(event.beast))
	Sfx.play("slash", 0.7)
end

function on.snare(world, event)
	local body = bodies[event.beast]
	Stage.unmark(event.beast)
	body.clip = nil
	Effects.flash(body.creature, Net.COLOR, 0.6)
	if not event.beast.down then
		Stage.act(body, "Hit", 0.05, 0.4, 0.28)
	end
	Stage.stop(0.06)
	Stage.buzz(0.6, 0.15)
	Sfx.play("trap", 0.9)
	Net.hold(event.net, body.creature)
end

-- Сетку затянули или промахнулись.
local function pull(world, event)
	local body, own, net = bodies[event.beast], bodies[world.you], event.net
	local good = event.kind ~= "miss"
	Catch.pull(event.kind)
	Net.pull(net, good, math.min(1, net.got / net.need), net.slips / (Hunt.NET.slips + 1))
	if not event.beast.down then
		Stage.act(body, "Hit", 0.05, 0.45, 0.3)
	end
	Stage.act(own, "Cast", 0.35, 0.8, 0.3)
	if good then
		Sfx.play("trap", 1 + 0.9 * net.got / net.need)
		Sfx.play("good", 0.9 + 0.7 * net.got / net.need)
		Effects.flash(body.creature, Net.COLOR, if event.kind == "great" then 0.7 else 0.35)
		kit.shake(if event.kind == "great" then 0.6 else 0.3)
		Stage.buzz(if event.kind == "great" then 0.9 else 0.5, 0.14)
	else
		Sfx.play("bad", 1.2)
		kit.shake(0.7)
		Stage.buzz(0.7, 0.25)
	end
end
on.great, on.good, on.miss = pull, pull, pull

function on.caught(world, event)
	local body = bodies[event.beast]
	drop(event.beast, body)
	if body.tag then
		body.tag:Destroy()
		body.tag = nil
	end
	Stage.drag(0.5)
	Stage.buzz(1, 0.35)
	Sfx.play("shield", 0.8)
	Net.gather(event.net, body.creature, function()
		Stage.remove(body)
		Sfx.play("burst", 1.3)
	end, function(): Vector3?
		local own = bodies[world.you]
		return own and own.creature:middle()
	end, function()
		local own = bodies[world.you]
		if own then
			Effects.flash(own.creature, Net.COLOR, 0.7)
		end
		task.spawn(Sfx.tune, true)
	end)
end

function on.free(world, event)
	local body = bodies[event.beast]
	Net.tear(event.net)
	body.busy = 0
	Stage.act(body, "Buff", 0.3, 1.2, 0.7)
	Effects.float(body.creature, "Сетка порвана!", DEADLY, true)
	Stage.stop(0.05)
	Stage.buzz(0.8, 0.25)
	kit.shake(0.8)
	Sfx.play("bad", 1)
	Sfx.play("burst", 1.6)
end

local WHY = { strong = "Ещё слишком силён", own = "Такой или лучше у вас уже есть", boss = "Вепря сеткой не взять" }
function on.slip(world, event)
	Net.fall(event.net)
	Effects.float(bodies[event.beast].creature, WHY[event.why], EVEN)
	Sfx.play("miss", 0.6)
end

function on.fall(world, event)
	Net.fall(event.net)
end

function on.eat(world, event)
	Sfx.play("click", 1.3 + math.random() * 0.5)
end

function on.boss(world, event)
	local at = Stage.ground(event.beast.x, event.beast.z)
	born(event.beast)
	Stage.slam(at, kit.matter.Earth, 24)
	Sfx.play("thunder", 0.6)
end

function Show.event(world, event)
	if event.beast and not bodies[event.beast] then
		if event.beast.dead then -- погиб или ушёл там, где его не было видно
			return
		end
		born(event.beast)
	end
	if on[event.kind] then
		on[event.kind](world, event)
	end
end

-- Что с ним: горит, вязнет в холоде, оглушён.
local function ail(beast, body, dt: number)
	if not (beast.burn or beast.slow > 0 or beast.stun > 0) then
		return
	end
	body.smoke = (body.smoke or 0) - dt
	if body.smoke > 0 then
		return
	end
	body.smoke = 0.13
	local size, base = body.size, body.creature.cframe.Position
	local x, z = beast.x + (math.random() - 0.5) * 2.4 * size, beast.z + (math.random() - 0.5) * 2.4 * size
	if beast.burn then
		Stage.flame(Vector3.new(x, base.Y + body.creature:height() * 0.35, z), fire, 0.35 * size, 0.5 * size, 0.45)
	end
	if beast.slow > 0 then
		local place = CFrame.new(x, base.Y - 0.2, z) * CFrame.Angles(math.random() * 0.6 - 0.3, math.random() * 6, math.random() * 0.6 - 0.3)
		kit.show("Spire", ice, 0.6, function(t)
			return place, 0.3 * size * kit.pop(t, 0.2, 0.4)
		end)
	end
	if beast.stun > 0 then
		local high, turn = body.creature:height() + 0.4, math.random() * 6
		kit.show("Star", kit.bright(kit.matter.Light), 0.4, function(t)
			return CFrame.new(base + kit.around(turn + t * 5, 0.9 * size, high)), 0.3 * size * kit.pop(t, 0.3, 0.3)
		end)
	end
end

local aim: any = nil -- кого заденет обычный удар
local function ring()
	kit.show("Ring", kit.bright(kit.matter.Light), 1e9, function()
		if not aim or aim.dead or not bodies[aim] then
			return CFrame.new(0, -500, 0), 0.01, 1
		end
		local wide = 0.45 * bodies[aim].size + 0.12
		return CFrame.new((Stage.ground(aim.x, aim.z)) + up * 0.15) * CFrame.Angles(0, os.clock() * 2, 0), Vector3.new(wide, 0.7, wide), 0.35
	end)
end

-- Зверь между камерой и игроком бледнеет, как деревья. В ближнем бою голова вепря накрывает волка целиком, поэтому
-- смотрим, проходит ли взгляд сквозь тело, а не где у зверя середина.
local VEIL = 0.5 -- вдвое бледнее: и волка видно, и босс не призрак
function Show.veil(you, from: Vector3, dt: number)
	local to = bodies[you].creature:middle()
	for beast, body in bodies do
		local creature = body.creature
		local long, high = creature:front(), creature:height()
		local want = 0
		if beast ~= you and (creature.cframe.Position - to).Magnitude < long + (to - from).Magnitude then
			for step = 0, 8 do
				local at = creature.cframe:PointToObjectSpace(from:Lerp(to, step / 10))
				if math.abs(at.X) < high * 0.3 and at.Y < high * 0.95 and math.abs(at.Z) < long * 0.9 then
					want = VEIL
					break
				end
			end
		end
		local veil = body.veil or 0
		veil += (want - veil) * math.min(1, dt * 12)
		veil = if math.abs(want - veil) < 0.01 then want else veil
		if veil ~= (body.veil or 0) or body.veiled ~= creature.model then -- у собранного существа модель уже другая
			body.veil, body.veiled = veil, creature.model
			for _, part in creature.model:GetChildren() do
				if part:IsA("BasePart") then
					part.LocalTransparencyModifier = veil
				end
			end
		end
	end
end

-- На повороте бегущий зверь кренится внутрь, как мотоцикл.
local function bank(body, beast, speed: number, dt: number)
	local face = math.atan2(-beast.fx, -beast.fz)
	local turned = (face - (body.face or face) + math.pi) % (2 * math.pi) - math.pi
	body.face = face
	local want = if dt > 0 and not beast.act then math.clamp(turned / dt * speed * 0.0035, -0.2, 0.2) else 0
	body.roll = (body.roll or 0) + (want - (body.roll or 0)) * math.min(1, dt * 7)
	if math.abs(body.roll) > 0.002 then
		body.creature.cframe *= CFrame.Angles(0, 0, body.roll)
	end
end

-- Искры вокруг редкого питомца: чем он реже, тем их больше.
local function sparkle(beast, body, dt: number)
	body.spark = (body.spark or 0) + dt * (beast.rarity - 1) * 5
	if body.spark < 1 or not Glow.ready() or Stage.near(body.creature.cframe.Position, 130) <= 0 then
		return
	end
	local count, color, size = math.floor(body.spark), Catch.color(beast.rarity), body.creature.size
	body.spark = 0
	local at = body.creature:middle() + kit.around(math.random() * 6, 2.4 * size * math.random())
	Glow.spray("star", CFrame.new(at), {
		count = count,
		life = { 0.6, 1.2 },
		speed = { 1, 3 },
		size = { 0.5 * size, 0.9 * size, 0 },
		color = { Color3.new(1, 1, 1), color, color },
		bright = 1.4,
		spread = 180,
		drag = 1,
		spin = 90,
	})
end

local ringed = false
-- Игрок сменил чудовище: новое тело сразу, со вспышкой.
function Show.swap(world)
	local you = world.you
	if bodies[you] and bodies[you].species ~= you.species then
		Stage.remove(bodies[you])
		bodies[you] = nil
	end
	local body = bodies[you] or born(you)
	Stage.place(body, you.x, you.z, Vector3.new(you.fx, 0, you.fz), 0, 0)
	Effects.enter(body.creature, Data.species[you.species].family)
	Effects.flash(body.creature)
	Stage.act(body, "Buff", 0.2, 1.1, 0.7)
	kit.shake(0.5)
	Sfx.play("burst", 0.9)
end

-- Новый раунд боя питомцев: оба снова на ногах.
function Show.again(world)
	for _, beast in { world.you, world.foe } do
		local body = bodies[beast] or born(beast)
		body.busy, body.clip = 0, nil
		body.creature:play("Idle")
		Stage.place(body, beast.x, beast.z, Vector3.new(beast.fx, 0, beast.fz), 0, 0)
		Effects.enter(body.creature, Data.species[beast.species].family)
	end
end

-- target: кого обвести на земле
function Show.update(world, dt: number, target)
	local you = world.you
	aim = target
	if not ringed then
		ringed = true
		ring()
	end
	for _, beast in world.beasts do
		local away = math.sqrt((beast.x - you.x) ^ 2 + (beast.z - you.z) ^ 2)
		if beast.kind == "prey" and away > (if bodies[beast] then AWAY else NEAR) then
			if bodies[beast] then
				Stage.remove(bodies[beast])
				bodies[beast] = nil
			end
			continue
		end
		local body = bodies[beast] or born(beast)
		local fly, tilt = beast.hop or beast.act, nil
		local stands = beast.kind == "prey" or Hunt.kinds[beast.species].stands
		if beast.y > 0 and fly and not stands then -- в прыжке нос сперва вверх, потом вниз
			tilt = (if beast.hop then 0.3 else 0.5) * (1 - 2 * fly.time / fly.long)
		end
		Stage.place(body, beast.x, beast.z, Vector3.new(beast.fx, 0, beast.fz), dt, beast.y, tilt, stands)
		local speed = math.sqrt(beast.vx ^ 2 + beast.vz ^ 2)
		if not stands then
			bank(body, beast, speed, dt)
		end
		Stage.walk(body, speed, beast.y > 0)
		if body.plant and speed < 1.5 and beast.y == 0 and os.clock() < body.busy and body.run == body.plant then
			body.creature:stride("Idle", 1, body.plant)
		end
		if body.tag then
			Stage.health(body, beast.hp / beast.max)
			local ahead = beast.level - you.level
			if beast.kind == "rival" then
				body.label.Text, body.label.TextColor3 = `{beast.name}  {beast.level}`, Catch.color(beast.rarity)
				if body.outline then
					body.outline.Adornee = body.creature.model
				end
				sparkle(beast, body, dt)
			else
				body.label.Text = if beast.kind == "foe" then beast.name elseif beast.name then `{beast.name}  {beast.level}` else `ур. {beast.level}`
				body.label.TextColor3 = if beast.kind == "foe" then Catch.color(beast.rarity) elseif ahead < 0 then EASY elseif ahead < 2 then EVEN else DEADLY
			end
		end
		ail(beast, body, dt)
	end
	Net.step(dt)
	for index, aura in auras do
		local beast = if index == 1 then you else world.foe
		local body = beast and bodies[beast]
		aura.Enabled = body ~= nil and (beast.fury > 0 or beast.guard > 0)
		if not body then
			continue
		end
		aura.Adornee, aura.OutlineColor = body.creature.model, if beast.guard > 0 then STONE else GOLD
		if beast.act and beast.act.name == "breath" and not lava(beast) and not water(beast) then
			local reach = beast.act.skill.reach
			body.puffed = (body.puffed or 0) + dt
			while body.puffed > 0 do
				body.puffed -= 0.03
				Stage.jet(body, if beast.species == "RiverDrake" then ice else mine(beast), reach[1] * Hunt.sizeOf(beast) + reach[2], JET[beast.species])
			end
		end
	end
	local body = bodies[you]
	if body then
		body.creature:step(0) -- иначе волк отстаёт от камеры на кадр
		for _, shot in world.shots do
			if shot.use ~= "first" and not shot.drawn then
				trail(world, shot, dt)
			end
		end
		for _, pool in world.pools do
			boil(world, pool, dt)
		end
	end
	local places = {}
	for index, ember in world.embers do
		local land = Land.height(ember.x, ember.z) + 0.8
		local hop = if ember.age < 0.45 then 4.5 * math.sin(math.pi * ember.age / 0.45) else 0.25 * math.sin(ember.age * 5 + index)
		places[index] = Vector3.new(ember.x, land + hop, ember.z)
	end
	coals(places)
end

return Show
