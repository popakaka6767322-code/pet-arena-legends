-- Проба «Логово»: как выглядит то, что считает Raid.luau.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Creature = require(script.Parent.Creature)
local Effects = require(script.Parent.Effects)
local Raid = require(script.Parent.Raid)
local Sfx = require(script.Parent.Sfx)
local Stage = require(script.Parent.Stage)
local Ui = require(script.Parent.Ui)
local Data = require(ReplicatedStorage.Shared.Data)

local kit = Effects.kit
local up = Vector3.yAxis

local WARN = Color3.fromRGB(255, 104, 84)
local COLORS = { Color3.fromRGB(255, 190, 70), Color3.fromRGB(226, 70, 56), Color3.fromRGB(150, 90, 230), Color3.fromRGB(70, 190, 110) }

local Show = {}
Show.colors = COLORS

local bodies = {} -- [хозяин или чудовище] = тело из Stage. У игрока тела нет, он ходит сам
local lairs = {}
local hero = CFrame.new() -- где стоит герой игрока

local function rare(beast): Color3
	return Color3.fromHex(Data.rarities[beast.kind.rank].color)
end
function Show.name(beast): string
	return Data.species[beast.kind.species].name
end

local function born(it)
	local body
	if it.kind then
		body = Stage.body(it.kind.species, { size = it.kind.size, name = Show.name(it), reach = if it.kind.rank == 4 then 900 else 65 })
		body.label.TextColor3 = rare(it)
	else
		body = Stage.body(it.species, { size = 1, name = it.name, reach = 160 })
		body.label.TextColor3 = COLORS[it.id]
	end
	bodies[it] = body
	return body
end
function Show.clear()
	for it, body in bodies do
		Stage.unmark(it)
		Stage.remove(body)
	end
	table.clear(bodies)
end

local function placeOf(owner): CFrame
	if owner.you then
		return hero
	end
	return (bodies[owner] or born(owner)).creature.cframe
end

-- Логова: вокруг площадки гнёзда, у входа знамёна цвета хозяина, посередине плита щита

local function glow(shape: Enum.PartType, size: Vector3, at: CFrame, color: Color3, clear: number): Part
	return Ui.make("Part", {
		Shape = shape, Size = size, CFrame = at, Color = color, Transparency = clear, Material = Enum.Material.Neon,
		Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
	}, Stage.folder)
end

function Show.build(world)
	for _, owner in world.owners do
		local lair, color = owner.lair, COLORS[owner.id]
		local middle = Stage.ground(lair.x, lair.z)
		local flat = CFrame.new(middle) * CFrame.Angles(0, 0, math.pi / 2)
		local paint = Creature.neon(color)
		local set = {
			nests = {},
			plate = glow(Enum.PartType.Cylinder, Vector3.new(0.5, 7, 7), flat, paint, 0.25),
			dome = Ui.make("Part", {
				Shape = Enum.PartType.Ball, Size = Vector3.one * Raid.ROOM * 2.1, CFrame = CFrame.new(middle), Color = color, Material = Enum.Material.ForceField,
				Transparency = 1, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
			}, Stage.folder),
		}
		glow(Enum.PartType.Cylinder, Vector3.new(0.3, Raid.ROOM * 2 + 1, Raid.ROOM * 2 + 1), flat, paint, 0.8)
		local holder = Ui.make("Part", { Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.one, CFrame = CFrame.new(middle + up * 13) }, Stage.folder)
		local sign = Ui.make("BillboardGui", { Size = UDim2.fromOffset(230, 60), AlwaysOnTop = true, LightInfluence = 0 }, holder)
		set.title = Ui.text({ Size = UDim2.new(1, 0, 0, 28), Text = if owner.you then "Ваше логово" else owner.name, TextColor3 = color }, 23, sign)
		set.note = Ui.text({ Position = UDim2.fromOffset(0, 28), Size = UDim2.new(1, 0, 0, 24), Text = "" }, 17, sign)
		Ui.outline(set.title, 2)
		Ui.outline(set.note, 2)
		lairs[owner.id] = set
		task.spawn(function()
			local facing = CFrame.lookAt(Vector3.new(lair.x, middle.Y, lair.z), Vector3.new(world.x, middle.Y, world.z))
			for side = -1, 1, 2 do
				Creature.still("Banner", facing * CFrame.new(side * 8, -0.3, -Raid.ROOM), color).Parent = Stage.folder
				Creature.still("Brazier", facing * CFrame.new(side * 12, -0.2, Raid.ROOM - 3)).Parent = Stage.folder
			end
			for index = 1, Raid.SEATS do
				local x, z = Raid.seat(owner, index)
				local nest = Creature.still("Nest", CFrame.new(x, middle.Y - 0.2, z) * CFrame.Angles(0, index * 2.1, 0))
				nest.WorldPivot = CFrame.new(x, middle.Y - 0.2, z)
				nest:ScaleTo(0.95)
				set.nests[index] = nest
			end
		end)
	end
end

-- Маяк над легендарным: его видно со всего острова
local beacon = glow(Enum.PartType.Cylinder, Vector3.new(260, 2.4, 2.4), CFrame.new(0, -500, 0), Creature.neon(Color3.fromRGB(255, 176, 46)), 0.45)

local on = {}

function on.scare(world, event)
	Effects.float(bodies[event.beast].creature, "!", Color3.fromRGB(255, 226, 120), true)
end

function on.wind(world, event)
	local body = bodies[event.beast]
	Stage.windUp(body, true, event.seconds + 0.2)
	if Stage.near(body.creature.cframe.Position, 150) > 0 then
		Stage.mark(event.beast, event.zone, event.seconds + 0.26)
	end
end
function on.strike(world, event)
	Stage.unmark(event.beast)
	Stage.follow(bodies[event.beast])
	Stage.slam(Stage.ground(event.zone.x, event.zone.z), Stage.family(event.beast.kind.species), event.zone.radius)
end
function on.calm(world, event)
	Stage.unmark(event.beast)
	Stage.act(bodies[event.beast], "Hit", 0, 0.5, 0.45)
end

function on.slap(world, event)
	local owner = event.owner
	local at = placeOf(owner)
	if not owner.you then
		Stage.act(bodies[owner], "Attack", 0.3, 0.95, 0.4)
	end
	if Stage.near(at.Position, 70) <= 0 then
		return
	end
	local matter = if owner.you then kit.matter.Light else Stage.family(owner.species)
	local facing = CFrame.lookAt(at.Position, at.Position + Vector3.new(owner.fx, 0, owner.fz))
	kit.show("Blade", kit.bright(matter), 0.22, function(t)
		return facing * CFrame.Angles(0, 1.5 - 3 * kit.out(t), 0) * CFrame.new(0, 0.6, -4.6) * CFrame.Angles(0, 0, math.pi / 2),
			Vector3.new(1.1 * (1 - t) + 0.05, 4.6, 1.3 * (1 - t) + 0.05)
	end)
	Sfx.play(if event.touched > 0 then "hit" else "miss", if owner.you then 1.05 else 0.8)
	if owner.you and event.touched > 0 then
		Stage.stop(0.04)
		kit.shake(0.4)
	end
end

function on.hurt(world, event)
	local beast, body = event.beast, bodies[event.beast]
	Stage.hit(body, if event.by.you then kit.matter.Light else Stage.family(event.by.species), beast.hits <= 0)
	if event.by.you and beast.state == "wild" then
		Effects.float(body.creature, `ещё {beast.hits}`, Color3.fromRGB(255, 240, 220))
	elseif event.by.you and beast.state == "dizzy" then
		Effects.float(body.creature, "оглушено!", Color3.fromRGB(255, 226, 120), true)
		Sfx.play("good", 1.2)
	end
end

function on.trip(world, event)
	local owner = event.owner
	if owner.you then
		kit.shake(0.9)
		Sfx.play("hit", 0.6)
		return
	end
	local body = bodies[owner]
	Stage.act(body, "Faint", 0, 0.9, Raid.STUN)
	Effects.flash(body.creature)
	Effects.float(body.creature, "сбит!", Color3.fromRGB(255, 226, 120), true)
end

function on.dash(world, event)
	local owner = event.owner
	Sfx.play("miss", 0.6)
	for index = 0, 4 do
		task.delay(index * 0.05, function()
			kit.puff(placeOf(owner).Position - up * 1.5, kit.matter.Earth, 5, 1.2, 5, 1)
		end)
	end
end

function on.take(world, event)
	local body = bodies[event.beast]
	Stage.unmark(event.beast)
	body.busy = 0
	if event.by.you then
		Sfx.play("good")
	end
	kit.puff(body.creature:middle(), Stage.family(event.beast.kind.species), 10, 1, 8)
end

function on.settle(world, event)
	local beast, creature = event.beast, bodies[event.beast].creature
	if Stage.near(creature.cframe.Position, 130) > 0 then
		task.defer(Effects.enter, creature, Data.species[beast.kind.species].family)
		Effects.float(creature, `+{beast.kind.gold} в секунду`, Color3.fromRGB(255, 214, 90), true)
	end
	if event.owner.you then
		task.spawn(Sfx.tune, true)
	end
end

function on.shield(world, event)
	local at = Stage.ground(event.owner.lair.x, event.owner.lair.z)
	if Stage.near(at, 150) > 0 then
		kit.wave(CFrame.new(at + up * 0.4), kit.matter.Light, Raid.ROOM, 0.7)
		Sfx.play("aura", 1.1)
	end
end

function on.legend(world, event)
	Stage.slam(Stage.ground(event.beast.x, event.beast.z), Stage.family(event.beast.kind.species), 14)
	Sfx.play("thunder", 0.7)
end

function Show.event(world, event)
	local beast = event.beast
	if beast and not bodies[beast] then
		born(beast)
	end
	local owner = event.owner
	if owner and not owner.you and not bodies[owner] then
		born(owner)
	end
	if on[event.kind] then
		on[event.kind](world, event)
	end
end

-- at: где сейчас герой игрока
function Show.update(world, dt: number, at: CFrame)
	hero = at
	for _, owner in world.owners do
		if not owner.you then
			local body = bodies[owner] or born(owner)
			Stage.place(body, owner.x, owner.z, Vector3.new(owner.fx, 0, owner.fz), dt, 0, nil, true)
			Stage.walk(body, math.sqrt(owner.vx ^ 2 + owner.vz ^ 2))
		end
		local set = lairs[owner.id]
		if set then
			local seats = Raid.seats(owner)
			for index, nest in set.nests do
				local parent = if index <= seats then Stage.folder else nil
				if nest.Parent ~= parent then
					nest.Parent = parent
				end
			end
			local closed = owner.shield > 0
			set.dome.Transparency = if closed then 0 else 1
			set.plate.Transparency = if owner.lock <= 0 then 0.15 else 0.75
			set.note.Text = if closed then `Щит: {math.ceil(owner.shield)} с`
				elseif not owner.you then `{math.floor(owner.gold)} золота, +{Raid.income(world, owner)} в секунду`
				elseif owner.lock > 0 then `Щит будет через {math.ceil(owner.lock)} с`
				else "Встаньте на плиту: закроет щитом"
		end
	end
	local lit = false
	for _, beast in world.beasts do
		local body = bodies[beast] or born(beast)
		if beast.state == "carried" then
			local base = placeOf(beast.by)
			local tall = if beast.by.you then 2.2 else bodies[beast.by].creature:height()
			body.creature.cframe = base * CFrame.new(0, tall + 0.2, 0) * CFrame.Angles(0.12 * math.sin(os.clock() * 13), math.pi / 2, 0.1 * math.sin(os.clock() * 9))
			body.tag.CFrame = CFrame.new(body.creature.cframe.Position + up * (body.creature:height() + 1))
			body.creature:play("Run")
			body.creature.speed = 0.9
		else
			local act, tilt = beast.act, nil
			if beast.y > 0 and act then
				tilt = 0.5 * (1 - 2 * act.time / act.long)
			end
			local lift = if beast.state == "home" and beast.vx == 0 and beast.vz == 0 then 0.7 else beast.y
			Stage.place(body, beast.x, beast.z, Vector3.new(beast.fx, 0, beast.fz), dt, lift, tilt, beast.kind.rank == 1)
			if beast.state == "dizzy" or beast.down > 0 then
				if body.creature.clip ~= "Faint" and os.clock() > body.busy then
					Stage.act(body, "Faint", 0, 1.1, 0.5)
				end
			else
				Stage.walk(body, math.sqrt(beast.vx ^ 2 + beast.vz ^ 2))
			end
		end
		local owner = beast.owner
		Stage.health(body, if beast.state == "wild" then beast.hits / Raid.ranks[beast.kind.rank].hits else 1)
		body.label.Text = if beast.state == "guard" then `{Show.name(beast)} гонится!` else `{Show.name(beast)}  +{beast.kind.gold}`
		body.label.TextColor3 = if beast.state == "guard" and not owner.you then WARN else rare(beast)
		if beast.kind.rank == 4 and not owner and beast.state ~= "carried" then
			lit = true
			beacon.CFrame = CFrame.new(body.creature.cframe.Position + up * 130) * CFrame.Angles(0, 0, math.pi / 2)
		end
	end
	beacon.Transparency = if lit then 0.45 else 1
end

return Show
