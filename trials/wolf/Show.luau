-- Проба «Лавовый волк»: как выглядит то, что считает Hunt.luau.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Effects = require(script.Parent.Effects)
local Hunt = require(script.Parent.Hunt)
local Scenery = require(script.Parent.Scenery)
local Sfx = require(script.Parent.Sfx)
local Stage = require(script.Parent.Stage)
local Ui = require(script.Parent.Ui)
local Land = require(ReplicatedStorage.Shared.Land)
local Layout = require(ReplicatedStorage.Shared.Layout)

local kit = Effects.kit
local fire = kit.matter.Fire
local up = Vector3.yAxis

local EASY = Color3.fromRGB(150, 236, 140)
local EVEN = Color3.fromRGB(255, 226, 120)
local DEADLY = Color3.fromRGB(255, 104, 84)

local Show = {}

local bodies = {} -- [зверь] = тело из Stage
local coals = Stage.beads(Color3.fromRGB(255, 120, 30), 0.8)
local fury = Ui.make("Highlight", {
	FillTransparency = 1,
	OutlineColor = Color3.fromRGB(255, 214, 90),
	DepthMode = Enum.HighlightDepthMode.Occluded,
	Enabled = false,
}, Stage.folder)

local function sizeOf(beast): number
	return Hunt.sizeOf(beast) * Hunt.kinds[beast.species].body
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
	return body
end

function Show.body(beast)
	return bodies[beast]
end

function Show.clear()
	for beast, body in bodies do
		Stage.unmark(beast)
		Stage.remove(body)
	end
	table.clear(bodies)
end

local on = {}

function on.bite(world, event)
	local body = bodies[event.beast]
	if event.beast.kind ~= "you" then
		Stage.act(body, "Attack", 0.4, 0.9, 0.35)
	elseif event.combo == 3 then
		Stage.act(body, "Ultimate", 0.55, 1.15, 0.42)
	else
		Stage.act(body, if event.combo == 1 then "Attack" else "Cast", 0.4, 0.75, 0.28)
	end
end

-- Щёлкнули зубы
function on.snap(world, event)
	local creature = bodies[event.beast].creature
	local mouth = creature.cframe * Vector3.new(0, creature:height() * 0.55, -creature:front() - 0.6 * creature.size)
	Stage.claws(mouth, fire, creature.size, event.heavy)
	if event.touched > 0 then
		Stage.stop(if event.heavy then 0.09 else 0.035)
		kit.shake(if event.heavy then 0.75 else 0.35)
		Sfx.play("hit", if event.heavy then 0.7 else 0.95 + math.random() * 0.25)
		if event.heavy then
			Sfx.play("burst", 1.2)
		end
	else
		Sfx.play("miss", if event.heavy then 0.75 else 1)
	end
end

function on.hurt(world, event)
	local body, you = bodies[event.beast], world.you
	if event.by == you then
		Stage.hit(body, fire, event.heavy)
		Effects.float(body.creature, tostring(math.ceil(event.amount)), if event.heavy then Color3.fromRGB(255, 196, 70) else Color3.fromRGB(255, 240, 220), event.heavy)
	elseif event.beast == you then
		Stage.hit(body, Stage.family((event.by or you).species), event.heavy)
		Effects.float(body.creature, `-{math.ceil(event.amount)}`, DEADLY, event.heavy)
		Stage.stop(if event.heavy then 0.07 else 0)
		kit.shake(0.8)
		Sfx.play("hit", 0.6)
	elseif Stage.near(body.creature.cframe.Position, 90) > 0 then
		Stage.hit(body, Stage.family((event.by or event.beast).species))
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
	if beast.kind == "you" then
		Stage.act(body, "Faint", 0, 1.45, 1.2)
		Sfx.play("faint")
		return
	end
	bodies[beast] = nil
	Stage.fall(body, beast.kind == "prey")
	if event.by == world.you then
		Sfx.play("faint", if beast.kind == "prey" then 1.5 else 0.9)
		if beast.kind ~= "prey" then
			Stage.stop(0.12)
			Stage.slam(body.creature.cframe.Position, fire, 5 + 4 * body.size)
		end
	end
end

function on.back(world, event)
	local body = bodies[event.beast]
	body.busy = 0
	body.creature:play("Idle")
	Effects.enter(body.creature, "Fire")
end

function on.gone(world, event)
	if bodies[event.beast] then
		Stage.remove(bodies[event.beast])
		bodies[event.beast] = nil
	end
end

function on.scare(world, event)
	Effects.float(bodies[event.beast].creature, "!", EVEN, true)
end

local HALF = 0.09 -- столько летит сам удар после замаха, см. strike в Hunt.luau
function on.wind(world, event)
	local body = bodies[event.beast]
	Stage.windUp(body, event.zone.shape == "circle", event.seconds + HALF)
	if Stage.near(body.creature.cframe.Position, 170) > 0 then
		Stage.mark(event.beast, event.zone, event.seconds + HALF)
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

function on.dodge(world, event)
	Stage.drag(0.35)
	Effects.float(bodies[event.beast].creature, "Уворот! Укусы сильнее", EVEN, true)
	Sfx.play("good", 1.5)
end

function on.dash(world, event)
	local body = bodies[event.beast]
	body.busy = 0
	Sfx.play("miss", 0.6)
	for index = 0, 5 do
		task.delay(index * 0.045, function()
			local creature = body.creature
			Stage.flame(creature.cframe.Position - up * 0.2, fire, 0.55 * creature.size, 0.75 * creature.size, 0.5)
		end)
	end
end

function on.breath(world, event)
	Stage.act(bodies[event.beast], "Cast", 0.4, 0.92, 1.2)
	Sfx.play("burst", 0.6)
	Sfx.play("storm", 1.3)
	kit.shake(0.5)
end

function on.leap(world, event)
	local creature = bodies[event.beast].creature
	Stage.act(bodies[event.beast], "Ultimate", 0.25, 0.8, 0.72)
	kit.wave(CFrame.new(creature.cframe.Position + up * 0.3), fire, 4 * creature.size + 2, 0.4)
	Sfx.play("slash", 0.55)
end

function on.land(world, event)
	local at, reach = bodies[event.beast].creature.cframe.Position, event.reach
	Stage.slam(at, fire, reach)
	Stage.stop(0.08)
	Sfx.play("burst", 0.7)
	kit.shake(1.25)
	local wide = reach / 7.4
	kit.show("Crater", kit.bright(fire), 2.4, function(t)
		local grow = kit.pop(math.min(0.5, t * 4), 0.4, 0.001)
		return CFrame.new(at - up * 0.1), Vector3.new(wide, wide * 0.7 * math.max(0.1, grow), wide) * math.min(1, 0.4 + t * 6), math.max(0, t * 3 - 2)
	end)
	for index = 1, 9 do
		local angle = index * 2 * math.pi / 9 + math.random() * 0.5
		local spot = at + kit.around(angle, reach * (0.65 + math.random() * 0.3))
		Stage.flame(Stage.ground(spot.X, spot.Z), fire, 0.5 + reach * 0.06, 0.5 + reach * 0.09, 1.1, 0.04 + math.random() * 0.12)
	end
end

function on.grow(world, event)
	local body = bodies[event.beast]
	Stage.grow(body, sizeOf(event.beast))
	local at = body.creature.cframe.Position
	if event.beast.kind == "you" then
		kit.wave(CFrame.new(at + up * 0.3), fire, 6 + 5 * body.size, 0.6)
		kit.seal(CFrame.new(at + up * 0.2), fire, 4 + 3 * body.size, 1)
		for index = 1, 10 do
			local spot = at + kit.around(index * 0.63, 2.6 * body.size)
			Stage.flame(spot, fire, 0.5 * body.size, 0.9 * body.size, 0.8, index * 0.02)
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
	if event.beast and not bodies[event.beast] and event.kind ~= "gone" then
		born(event.beast)
	end
	if on[event.kind] then
		on[event.kind](world, event)
	end
end

local puffed = 0
function Show.update(world, dt: number)
	local you = world.you
	for _, beast in world.beasts do
		local body = bodies[beast] or born(beast)
		local act, tilt = beast.act, nil
		if beast.y > 0 and act then -- в прыжке нос сперва вверх, потом вниз
			tilt = 0.5 * (1 - 2 * act.time / act.long)
		end
		Stage.place(body, beast.x, beast.z, Vector3.new(beast.fx, 0, beast.fz), dt, beast.y, tilt, beast.kind == "prey")
		Stage.walk(body, math.sqrt(beast.vx ^ 2 + beast.vz ^ 2))
		if body.tag then
			Stage.health(body, beast.hp / beast.max)
			body.label.Text = if beast.name then `{beast.name}  {beast.level}` else tostring(beast.level)
			local ahead = beast.level - you.level
			body.label.TextColor3 = if beast.kind == "prey" or ahead < 0 then EASY elseif ahead < 2 then EVEN else DEADLY
		end
		if beast.burn then -- горит
			body.smoke = (body.smoke or 0) - dt
			if body.smoke <= 0 then
				body.smoke = 0.13
				local spot = beast.x + (math.random() - 0.5) * 2.4 * body.size
				Stage.flame(Vector3.new(spot, body.creature.cframe.Y + body.creature:height() * 0.35, beast.z + (math.random() - 0.5) * 2.4 * body.size), fire, 0.35 * body.size, 0.5 * body.size, 0.45)
			end
		end
	end
	local body = bodies[you]
	if body then
		body.creature:step(0) -- иначе волк отстаёт от камеры на кадр
		fury.Adornee = body.creature.model
		fury.Enabled = you.fury > 0
		if you.act and you.act.name == "breath" then
			puffed += dt
			while puffed > 0 do
				puffed -= 0.03
				Stage.jet(body, fire, 7 + 8 * Hunt.sizeOf(you))
			end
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
