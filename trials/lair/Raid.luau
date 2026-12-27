-- Правила пробы «Логово»: четыре хозяина тащат чудовищ к себе, воруют друг у друга, а домашние чудовища стерегут логово.
-- Без Roblox API: на этих же правилах в tests/trial_lair.luau играют роботы.
-- shortcut: всё считается у игрока, для пробы в одиночку. Для общей игры правила надо перенести на сервер.
local Raid = {}

Raid.GOAL = 25000 -- столько золота надо накопить первым
Raid.ROOM = 17 -- радиус логова
Raid.SITES = { { 72, 118 }, { -98, 84 }, { 112, -52 }, { -46, -88 } } -- от центра острова, первое ваше
Raid.SPEED = 26
Raid.COOL = { slap = 0.5, dash = 2.4 }
Raid.SHIELD, Raid.WAIT = 18, 42 -- сколько держится щит и сколько потом копится
Raid.GRACE = 70 -- первые секунды к новичку не лезут
Raid.STUN = 1.2
local SAFE = 2.2 -- после падения столько секунд не сбить снова
local WILD = 7 -- столько диких на острове
local LEGEND = { first = 55, every = 80 }
local GUARDS = 3 -- столько домашних сразу бегут за вором

-- gold: сколько золота в секунду приносит, run: как быстро убегает дикое
Raid.kinds = {
	GoblinRaider = { rank = 1, gold = 1, size = 0.8, run = 17 },
	KoboldMiner = { rank = 1, gold = 2, size = 0.8, run = 18 },
	ShadowPanther = { rank = 2, gold = 4, size = 0.75, run = 21 },
	Sabertooth = { rank = 2, gold = 5, size = 0.7, run = 20 },
	AshWolf = { rank = 2, gold = 6, size = 0.8, run = 22 },
	FrostBear = { rank = 3, gold = 10, size = 0.75, run = 15 },
	RuneRhino = { rank = 3, gold = 12, size = 0.72, run = 16 },
	StormGriffin = { rank = 3, gold = 14, size = 0.8, run = 17 },
	Cerberus = { rank = 4, gold = 26, size = 1.05, run = 16 },
	Phoenix = { rank = 4, gold = 30, size = 1.05, run = 17 },
}
-- hits: сколько ударов, чтобы оглушить, hold: сколько секунд снимать с гнезда, slow: как бежится с такой ношей
Raid.ranks = {
	{ name = "обычное", hits = 1, hold = 0.7, slow = 0.95, weight = 50 },
	{ name = "редкое", hits = 2, hold = 1, slow = 0.88, weight = 36 },
	{ name = "эпическое", hits = 4, hold = 1.4, slow = 0.8, weight = 14 },
	{ name = "легендарное", hits = 7, hold = 2, slow = 0.74, weight = 0 },
}
Raid.owners = {
	{ name = "Вы" },
	{ name = "Вождь Гром", species = "OrcWarlord", greed = 0.7, skill = 0.5 },
	{ name = "Каар", species = "RavenPriest", greed = 1.5, skill = 0.6 },
	{ name = "Шаман Квагг", species = "SwampShaman", greed = 1, skill = 0.45 },
}
Raid.SEATS = 8

local order = {}
for species, kind in Raid.kinds do
	table.insert(order, species)
	kind.species = species
end
table.sort(order, function(a, b)
	return Raid.kinds[a].gold < Raid.kinds[b].gold
end)

-- Гнёзд прибавляется вместе с золотом.
function Raid.seats(owner): number
	local share = owner.gold / Raid.GOAL
	return 5 + (if share >= 0.05 then 1 else 0) + (if share >= 0.2 then 1 else 0) + (if share >= 0.45 then 1 else 0)
end
function Raid.seat(owner, index: number): (number, number)
	local angle = (index - 0.5) / Raid.SEATS * math.pi * 2
	return owner.lair.x + math.cos(angle) * 11, owner.lair.z + math.sin(angle) * 11
end
-- Чьи чудовища дома: занятые гнёзда.
function Raid.home(world, owner): { any }
	local list = {}
	for _, beast in world.beasts do
		if beast.owner == owner and beast.state ~= "carried" then
			table.insert(list, beast)
		end
	end
	return list
end
function Raid.income(world, owner): number
	local sum = 0
	for _, beast in Raid.home(world, owner) do
		sum += beast.kind.gold
	end
	return sum
end
function Raid.pace(owner): number
	return Raid.SPEED * (if owner.you then 1 else 0.86) * (if owner.carry then Raid.ranks[owner.carry.kind.rank].slow else 1)
end

-- Готовит остров: логова стоят на ровных мощёных площадках без деревьев. Звать до постройки и до require(Layout).
function Raid.level(Land, id: string)
	local island = Land.islands[id]
	local height, material = Land.height, Land.material
	local spots = {}
	for index, site in Raid.SITES do
		local x, z = island.x + site[1], island.z + site[2]
		spots[index] = { x, z, height(x, z) }
	end
	function Land.height(x: number, z: number): number
		for _, spot in spots do
			local away = math.sqrt((x - spot[1]) ^ 2 + (z - spot[2]) ^ 2)
			if away < Raid.ROOM + 12 then
				local t = math.clamp((away - Raid.ROOM - 2) / 10, 0, 1)
				return spot[3] + (height(x, z) - spot[3]) * t * t * (3 - 2 * t)
			end
		end
		return height(x, z)
	end
	function Land.material(x: number, z: number): string
		for _, spot in spots do
			if (x - spot[1]) ^ 2 + (z - spot[2]) ^ 2 < (Raid.ROOM - 1) ^ 2 then
				return "Cobblestone"
			end
		end
		return material(x, z)
	end
end
function Raid.clear(Layout, Land, id: string)
	local island = Land.islands[id]
	for index = #Layout.props, 1, -1 do
		local prop = Layout.props[index]
		for _, site in Raid.SITES do
			if (prop.x - island.x - site[1]) ^ 2 + (prop.z - island.z - site[2]) ^ 2 < (Raid.ROOM + 5) ^ 2 then
				table.remove(Layout.props, index)
				break
			end
		end
	end
	table.clear(Layout.portals)
end

local function say(world, kind: string, more)
	more.kind = kind
	table.insert(world.events, more)
end
local function flat(x: number, z: number): (number, number, number)
	local long = math.sqrt(x * x + z * z)
	if long < 1e-4 then
		return 0, 0, 0
	end
	return x / long, z / long, long
end
local function far(a, b): number
	return math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2)
end

-- Сухое место без камней.
local function free(world, x: number, z: number, room: number): boolean
	if not world.dry(x, z) then
		return false
	end
	for _, rock in world.rocks do
		if (rock.x - x) ^ 2 + (rock.z - z) ^ 2 < (rock.r + room) ^ 2 then
			return false
		end
	end
	return true
end

local function spawn(world, rank: number)
	local picks = {}
	for _, species in order do
		if Raid.kinds[species].rank == rank then
			table.insert(picks, Raid.kinds[species])
		end
	end
	local kind = picks[math.random(#picks)]
	local x, z = world.x, world.z
	for _ = 1, 60 do
		local angle, away = math.random() * math.pi * 2, math.sqrt(math.random()) * (if rank == 4 then 40 else 150)
		local px, pz = world.x + math.cos(angle) * away, world.z + math.sin(angle) * away
		local clear = free(world, px, pz, 3)
		for _, owner in world.owners do
			if (owner.lair.x - px) ^ 2 + (owner.lair.z - pz) ^ 2 < 34 ^ 2 or (owner.x - px) ^ 2 + (owner.z - pz) ^ 2 < 30 ^ 2 then
				clear = false
			end
		end
		if clear then
			x, z = px, pz
			break
		end
	end
	world.count += 1
	local beast = {
		id = world.count, kind = kind, state = "wild", hits = Raid.ranks[rank].hits,
		x = x, z = z, y = 0, fx = 0, fz = 1, vx = 0, vz = 0, kx = 0, kz = 0,
		cool = 1, down = 0, wind = 2.5, wait = math.random() * 3, dizzy = 0,
	} :: any
	table.insert(world.beasts, beast)
	say(world, "spawn", { beast = beast })
	return beast
end

-- dry(x, z): можно ли там ходить, rocks: преграды из common/Rocks, уже без предметов в логовах, center: середина острова
function Raid.new(dry: (number, number) -> boolean, rocks, center: { number })
	local world = {
		time = 0, count = 0, x = center[1], z = center[2], dry = dry, rocks = rocks, events = {},
		owners = {}, beasts = {}, legend = LEGEND.first, fresh = 0, won = nil,
	} :: any
	for index, info in Raid.owners do
		local lair = { x = center[1] + Raid.SITES[index][1], z = center[2] + Raid.SITES[index][2] }
		local dx, dz = flat(center[1] - lair.x, center[2] - lair.z)
		world.owners[index] = {
			id = index, you = index == 1, name = info.name, species = info.species, greed = info.greed or 1, skill = info.skill or 0.6,
			lair = lair, x = lair.x + dx * 6, z = lair.z + dz * 6, fx = dx, fz = dz, vx = 0, vz = 0, kx = 0, kz = 0,
			gold = 0, shield = 0, lock = 0, stun = 0, safe = 0, rush = 0, hold = 0, cools = { slap = 0, dash = 0 },
			think = index * 0.3, stolen = 0, lost = 0,
		}
	end
	world.you = world.owners[1]
	for _ = 1, WILD do
		spawn(world, if math.random() < 0.7 then 1 else 2)
	end
	return world
end

-- Чудовище выпало из рук: своё лежит оглушённым, краденое бежит домой.
local function drop(world, owner)
	local beast = owner.carry
	if beast then
		owner.carry, beast.by = nil, nil
		beast.x, beast.z, beast.y = owner.x, owner.z, 0
		if beast.owner then
			beast.state, beast.down = "home", 0.9
			say(world, "saved", { beast = beast, from = owner })
		else
			beast.state, beast.dizzy = "dizzy", 3
		end
		say(world, "drop", { beast = beast, by = owner })
	end
end

-- Сбивает хозяина с ног. Рывок спасает.
local function trip(world, owner, dx: number, dz: number, by): boolean
	if owner.rush > 0 then
		say(world, "dodge", { owner = owner })
		return false
	elseif owner.safe > 0 then
		return false
	end
	owner.stun, owner.safe, owner.hold, owner.from = Raid.STUN, Raid.STUN + SAFE, 0, nil
	owner.kx, owner.kz = dx * 34, dz * 34
	say(world, "trip", { owner = owner, by = by })
	drop(world, owner)
	return true
end

local function take(world, owner, beast)
	owner.carry, owner.hold, owner.from = beast, 0, nil
	beast.state, beast.by, beast.act, beast.y = "carried", owner, nil, 0
	say(world, "take", { beast = beast, by = owner })
	local victim = beast.owner
	if victim then
		owner.stolen += 1
		local guards = Raid.home(world, victim)
		table.sort(guards, function(a, b)
			return a.kind.gold > b.kind.gold
		end)
		for index = 1, math.min(GUARDS, #guards) do
			if guards[index].state == "home" then
				guards[index].state, guards[index].target, guards[index].cool = "guard", owner, 0.3 + index * 0.35
			end
		end
	end
end

-- Донёс до логова: занимает гнездо, а если мест нет, отпускает самое слабое.
local function settle(world, owner)
	local beast = owner.carry
	local home = Raid.home(world, owner)
	local taken = {}
	for _, other in world.beasts do -- гнездо того, кого сейчас уносит вор, ждёт его
		if other.owner == owner then
			taken[other.seat] = other
		end
	end
	local seat = nil
	for index = 1, Raid.seats(owner) do
		if not taken[index] then
			seat = index
			break
		end
	end
	if not seat and #home == 0 then -- всех унесли, а гнёзда ждут: отпускаем ношу
		drop(world, owner)
		return
	elseif not seat then
		local weak = home[1]
		for _, other in home do
			if other.kind.gold < weak.kind.gold then
				weak = other
			end
		end
		seat = weak.seat
		weak.owner, weak.seat, weak.state, weak.hits = nil, nil, "wild", Raid.ranks[weak.kind.rank].hits
		say(world, "free", { beast = weak, owner = owner })
	end
	local victim = beast.owner
	if victim then
		victim.lost += 1
	end
	owner.carry, beast.by = nil, nil
	beast.owner, beast.seat, beast.state, beast.x, beast.z = owner, seat, "home", owner.x, owner.z
	owner.idle = if owner.you then 0 else world.time + 3 + math.random() * 6
	say(world, "settle", { beast = beast, owner = owner, victim = victim })
end

-- Удар дубинкой: сбивает чужих хозяев с ног, оглушает диких, отгоняет стражу.
local function slap(world, owner, ax: number, az: number)
	owner.cools.slap = Raid.COOL.slap * (if owner.you then 1 else 2.4)
	owner.fx, owner.fz = ax, az
	local touched = 0
	for _, other in world.owners do
		local dx, dz, away = flat(other.x - owner.x, other.z - owner.z)
		if other ~= owner and away < 9 and (dx * ax + dz * az > 0.25 or away < 3) and trip(world, other, dx, dz, owner) then
			touched += 1
		end
	end
	for _, beast in world.beasts do
		local dx, dz, away = flat(beast.x - owner.x, beast.z - owner.z)
		if (beast.state == "wild" or beast.state == "guard" and beast.owner ~= owner) and away < 8.5 + beast.kind.size * 2 and (dx * ax + dz * az > 0.25 or away < 4) then
			touched += 1
			beast.kx, beast.kz = dx * 22, dz * 22
			beast.cool = math.max(beast.cool, 0.9)
			if not (beast.act and beast.act.name == "strike") then
				beast.act = nil
				say(world, "calm", { beast = beast })
			end
			if beast.state == "wild" then
				beast.hits -= 1
				beast.anger = owner
				if beast.hits <= 0 then
					beast.state, beast.dizzy = "dizzy", 5
				end
			end
			say(world, "hurt", { beast = beast, by = owner })
		end
	end
	say(world, "slap", { owner = owner, touched = touched })
end

-- Сдвигает тело: преграды обтекает, в воду не идёт.
local function move(world, body, dx: number, dz: number, speed: number, dt: number, wide: number)
	local snap = math.min(1, dt * 11)
	body.vx += (dx * speed - body.vx) * snap
	body.vz += (dz * speed - body.vz) * snap
	local fade = math.exp(-dt * 5)
	body.kx *= fade
	body.kz *= fade
	if speed > 0 and dx * dx + dz * dz > 0.01 then
		local fx, fz, long = flat(body.fx + (dx - body.fx) * math.min(1, dt * 10), body.fz + (dz - body.fz) * math.min(1, dt * 10))
		if long > 0 then
			body.fx, body.fz = fx, fz
		end
	end
	local x, z = body.x + (body.vx + body.kx) * dt, body.z + (body.vz + body.kz) * dt
	for _, rock in world.rocks do
		local gx, gz = x - rock.x, z - rock.z
		local reach = rock.r + wide
		if gx * gx + gz * gz < reach * reach then
			local nx, nz, long = flat(gx, gz)
			if long == 0 then
				nx, nz = 1, 0
			end
			local side = if nx * dz - nz * dx > 0 then 1 else -1 -- упёрся прямо: обходит боком
			x, z = rock.x + nx * reach - nz * side * speed * dt * 0.5, rock.z + nz * reach + nx * side * speed * dt * 0.5
		end
	end
	if world.dry(x, z) then
		body.x, body.z = x, z
	elseif world.dry(x, body.z) then
		body.x = x
	elseif world.dry(body.x, z) then
		body.z = z
	end
end

-- Чем займётся сосед (или робот вместо игрока в проверке).
local function plan(world, owner)
	owner.job, owner.goal = nil, nil
	if owner.carry then
		owner.job = "carry"
		return
	end
	for _, other in world.owners do -- уносят моё
		if other.carry and other.carry.owner == owner and far(other, owner) < 95 then
			owner.job, owner.goal = "chase", other
			return
		end
	end
	local home = Raid.home(world, owner)
	local inside = far(owner, owner.lair) < Raid.ROOM + 10
	if inside and owner.lock <= 0 and #home >= 3 then
		for _, other in world.owners do
			if other ~= owner and far(other, owner.lair) < 45 then
				owner.job = "shield"
				return
			end
		end
	end
	local full, weakest = #home >= Raid.seats(owner), math.huge
	for _, beast in home do
		weakest = math.min(weakest, beast.kind.gold)
	end
	local best, score = nil, 0
	local raiders = 0
	for _, other in world.owners do
		if other ~= owner and other.goal and other.goal.owner == world.you then
			raiders += 1
		end
	end
	for _, beast in world.beasts do
		local value, away = 0, far(beast, owner)
		if full and beast.kind.gold <= weakest then
			continue
		end
		if beast.state == "wild" or beast.state == "dizzy" then
			value = (beast.kind.gold + 2) / (away + 26 + beast.hits * 12)
			for _, other in world.owners do
				if other ~= owner and other.goal == beast and far(other, beast) < away then
					value *= if beast.kind.rank == 4 then 0.8 else 0.3
				end
			end
		elseif beast.state == "home" and beast.owner ~= owner and beast.owner.shield <= 0 and #home >= 2 then
			if beast.owner == world.you and (world.time < Raid.GRACE or raiders > 0 or (owner.shy or 0) > world.time) then
				continue
			end
			value = beast.kind.gold * owner.greed * 0.9 / (away + far(beast, owner.lair) + 30)
		end
		value *= 0.75 + ((beast.id * 7 + owner.id * 13) % 10) / 20 -- у каждого свой вкус
		if value > score then
			best, score = beast, value
		end
	end
	owner.goal = best
	owner.job = best and "get"
end

local function auto(world, owner, dt: number): (number, number)
	owner.think -= dt
	if owner.think <= 0 or owner.goal and owner.goal.state == "carried" then
		owner.think = 0.35 + math.random() * 0.3
		plan(world, owner)
	end
	-- шагнуть из-под удара
	for _, beast in world.beasts do
		local act = beast.act
		if act and act.name == "wind" and act.target == owner and act.slip and act.time > 0.25 then
			if owner.cools.dash <= 0 then
				owner.rush, owner.cools.dash = 0.22, Raid.COOL.dash * 1.6
				say(world, "dash", { owner = owner })
			end
			return -owner.fz * 0.6 + owner.fx * 0.8, owner.fx * 0.6 + owner.fz * 0.8
		end
	end
	local job, goal = owner.job, owner.goal
	local tx, tz = owner.lair.x, owner.lair.z
	if job == "chase" or job == "get" then
		tx, tz = goal.x, goal.z
	end
	if job == "get" and (owner.idle or 0) > world.time then -- отдыхает дома, прежде чем снова идти на дело
		return 0, 0
	end
	local dx, dz, away = flat(tx - owner.x, tz - owner.z)
	if (job == "chase" and away < 7.5 or job == "get" and goal.state == "wild" and away < 7.5) and owner.cools.slap <= 0 then
		slap(world, owner, dx, dz)
	elseif job == nil and away < 5 or job == "get" and away < 3 then
		return 0, 0
	end
	-- бежит, а с места не сходит: секунду обходит боком
	owner.round = math.max(0, (owner.round or 0) - dt)
	if owner.round > 0 then
		return -dz * owner.side + dx * 0.3, dx * owner.side + dz * 0.3
	end
	owner.stuck = if (owner.x - (owner.px or 0)) ^ 2 + (owner.z - (owner.pz or 0)) ^ 2 < (5 * dt) ^ 2 then (owner.stuck or 0) + dt else 0
	owner.px, owner.pz = owner.x, owner.z
	if owner.stuck > 0.3 then
		owner.stuck, owner.round, owner.side = 0, 0.8 + math.random() * 1.2, if math.random() < 0.5 then 1 else -1
	end
	return dx, dz
end

local function stepOwner(world, owner, input, dt: number)
	owner.cools.slap = math.max(0, owner.cools.slap - dt)
	owner.cools.dash = math.max(0, owner.cools.dash - dt)
	owner.safe = math.max(0, owner.safe - dt)
	owner.shield, owner.lock = math.max(0, owner.shield - dt), math.max(0, owner.lock - dt)
	owner.rush = math.max(0, owner.rush - dt)
	if owner.stun > 0 then
		owner.stun = math.max(0, owner.stun - dt)
		if not (input and input.x) then
			move(world, owner, 0, 0, 0, dt, 1.5)
		end
	elseif input then
		if input.dash and owner.cools.dash <= 0 then
			owner.rush, owner.cools.dash = 0.24, Raid.COOL.dash
			say(world, "dash", { owner = owner })
		end
		if input.slap and owner.cools.slap <= 0 and not owner.carry then
			-- бьёт того, кто ближе, если он не за спиной
			local ax, az, best = input.fx, input.fz, 11
			for _, list in { world.owners, world.beasts } do
				for _, other in list do
					if other ~= owner and (not other.state or other.state == "wild" or other.state == "guard" and other.owner ~= owner) then
						local dx, dz, away = flat(other.x - owner.x, other.z - owner.z)
						if away < best and dx * input.fx + dz * input.fz > -0.3 and away > 0 then
							ax, az, best = dx, dz, away
						end
					end
				end
			end
			slap(world, owner, ax, az)
		end
	end
	if input and input.x then -- игрока двигает Roblox
		owner.vx, owner.vz = (input.x - owner.x) / dt, (input.z - owner.z) / dt
		owner.x, owner.z, owner.fx, owner.fz = input.x, input.z, input.fx, input.fz
		local fade = math.exp(-dt * 5)
		owner.kx *= fade
		owner.kz *= fade
	elseif owner.stun <= 0 then
		local dx, dz = auto(world, owner, dt)
		move(world, owner, dx, dz, Raid.pace(owner) * (if owner.rush > 0 then 2.4 else 1), dt, 1.5)
	end

	for _, other in world.owners do -- щит чужого логова выталкивает
		if other ~= owner and other.shield > 0 then
			local dx, dz, away = flat(owner.x - other.lair.x, owner.z - other.lair.z)
			if away < Raid.ROOM + 1 then
				owner.kx, owner.kz = dx * 40, dz * 40
				owner.hold, owner.from = 0, nil
			end
		end
	end
	if owner.stun > 0 then
		return
	end
	if owner.carry then
		if far(owner, owner.lair) < Raid.ROOM * 0.8 then
			settle(world, owner)
		end
		return
	end
	if far(owner, owner.lair) < 4 and owner.lock <= 0 and #Raid.home(world, owner) > 0 and (owner.you or owner.job == "shield") then
		owner.shield, owner.lock = Raid.SHIELD, Raid.SHIELD + Raid.WAIT
		say(world, "shield", { owner = owner })
	end
	-- оглушённое подбирается само, чужое домашнее надо снять с гнезда
	local near, room = nil, math.huge
	for _, beast in world.beasts do
		local away = far(beast, owner)
		if beast.state == "dizzy" and beast.dizzy < 4.7 and away < 5 then
			take(world, owner, beast)
			return
		elseif beast.state == "home" and beast.owner ~= owner and beast.owner.shield <= 0 and beast.down <= 0 and away < 5.5 and away < room then
			near, room = beast, away
		end
	end
	if near ~= owner.from then
		owner.from, owner.hold = near, 0
		if near then
			say(world, "grab", { beast = near, by = owner })
		end
	elseif near then
		owner.hold += dt / Raid.ranks[near.kind.rank].hold
		if owner.hold >= 1 then
			take(world, owner, near)
		end
	end
end

-- Замах: круг на земле, потом прыжок туда.
local function pounce(world, beast, target, wind: number)
	local size = beast.kind.size
	local zone = {
		shape = "circle",
		x = target.x + target.vx * wind * 0.55,
		z = target.z + target.vz * wind * 0.55,
		radius = 3.4 + beast.kind.rank * 0.7,
	}
	beast.act = { name = "wind", time = 0, long = wind, zone = zone, target = target, slip = not target.you and math.random() < target.skill, high = 3 + 2 * size }
	beast.fx, beast.fz = flat(zone.x - beast.x, zone.z - beast.z)
	say(world, "wind", { beast = beast, zone = zone, seconds = wind })
end

local function stepBeast(world, beast, dt: number)
	beast.cool = math.max(0, beast.cool - dt)
	beast.down = math.max(0, beast.down - dt)
	local kind = beast.kind
	if beast.state == "carried" then
		beast.x, beast.z, beast.fx, beast.fz = beast.by.x, beast.by.z, beast.by.fx, beast.by.fz
		return
	elseif beast.state == "dizzy" then
		beast.dizzy -= dt
		if beast.dizzy <= 0 then
			beast.state, beast.hits = "wild", Raid.ranks[kind.rank].hits
		end
		move(world, beast, 0, 0, 0, dt, 1.5)
		return
	end
	if beast.down > 0 then
		move(world, beast, 0, 0, 0, dt, 1.5)
		return
	end
	local act = beast.act
	if act then
		act.time += dt
		if act.name == "wind" then
			if act.time >= act.long then
				local dx, dz, away = flat(act.zone.x - beast.x, act.zone.z - beast.z)
				act.name, act.time, act.long, act.dx, act.dz, act.speed = "strike", 0, 0.26, dx, dz, away / 0.26
			end
			return
		elseif act.name == "strike" then
			local share = math.min(1, act.time / act.long)
			beast.y = 4 * act.high * share * (1 - share)
			local x, z = beast.x + act.dx * act.speed * dt, beast.z + act.dz * act.speed * dt
			if world.dry(x, z) then
				beast.x, beast.z = x, z
			end
			if share == 1 then
				beast.y = 0
				beast.act = { name = "rest", time = 0, long = 0.9 }
				say(world, "strike", { beast = beast, zone = act.zone })
				for _, owner in world.owners do
					local dx, dz, away = flat(owner.x - act.zone.x, owner.z - act.zone.z)
					if owner ~= beast.owner and away < act.zone.radius + 0.8 and not (act.slip and owner == act.target) then
						trip(world, owner, dx, dz, beast)
					end
				end
			end
			return
		elseif act.time >= act.long then
			beast.act = nil
		end
		move(world, beast, 0, 0, 0, dt, 1.5)
		return
	end

	if beast.state == "guard" then
		local thief = beast.target
		if not thief.carry or thief.carry.owner ~= beast.owner or far(beast, beast.owner.lair) > 95 then
			beast.state, beast.target = "home", nil
			return
		end
		local dx, dz, away = flat(thief.x - beast.x, thief.z - beast.z)
		if away < 15 and beast.cool <= 0 then
			beast.cool = 2.2
			pounce(world, beast, thief, 0.62)
			return
		end
		move(world, beast, dx, dz, 23 + kind.rank, dt, 1.5)
		return
	elseif beast.state == "home" then
		local x, z = Raid.seat(beast.owner, beast.seat)
		local dx, dz, away = flat(x - beast.x, z - beast.z)
		if away > 1 then
			move(world, beast, dx, dz, math.min(22, 5 + away), dt, 0)
			return
		end
		beast.x, beast.z, beast.vx, beast.vz = x, z, 0, 0
		beast.fx, beast.fz = flat(x - beast.owner.lair.x, z - beast.owner.lair.z)
		return
	end

	-- дикое: мелкие убегают, крупные дерутся
	local close, away = nil, math.huge
	for _, owner in world.owners do
		local gap = far(owner, beast)
		if gap < away and owner.stun <= 0 then
			close, away = owner, gap
		end
	end
	if kind.rank >= 3 then
		if close and away < 24 then
			local dx, dz = flat(close.x - beast.x, close.z - beast.z)
			if away < 13 and beast.cool <= 0 then
				beast.cool = 2.4
				pounce(world, beast, close, if kind.rank == 4 then 0.65 else 0.75)
				return
			end
			move(world, beast, dx, dz, if away > 7 then kind.run else 0, dt, 2)
			return
		end
	elseif close and away < (if beast.scared then 24 else 15) then
		if not beast.scared then
			beast.scared = true
			say(world, "scare", { beast = beast })
		end
		beast.wind = math.max(0, beast.wind - dt)
		local dx, dz = flat(beast.x - close.x, beast.z - close.z)
		if not world.dry(beast.x + dx * 8, beast.z + dz * 8) then
			dx, dz = -dz, dx
			if not world.dry(beast.x + dx * 8, beast.z + dz * 8) then
				dx, dz = -dx, -dz
			end
		end
		move(world, beast, dx, dz, kind.run * (if beast.wind > 0 then 1 else 0.7), dt, 1.5)
		return
	end
	beast.scared, beast.wind = false, math.min(2.5, beast.wind + dt * 0.5)
	beast.wait -= dt
	if beast.goal then
		local dx, dz, left = flat(beast.goal[1] - beast.x, beast.goal[2] - beast.z)
		if left < 1.5 or beast.wait < -8 then
			beast.goal, beast.wait = nil, 1 + math.random() * 4
		end
		move(world, beast, dx, dz, 6, dt, 1.5)
		return
	elseif beast.wait <= 0 then
		local x, z = beast.x + math.random(-22, 22), beast.z + math.random(-22, 22)
		if world.dry(x, z) then
			beast.goal = { x, z }
		end
	end
	move(world, beast, 0, 0, 0, dt, 1.5)
end

-- input: { x, z, fx, fz, slap, dash } где стоит и куда смотрит игрок. Без input за игрока играет робот.
-- Возвращает, что случилось за это время: список { kind = ... }
function Raid.step(world, dt: number, input): { any }
	world.events = {}
	if world.won then
		return world.events
	end
	world.time += dt

	local wild = 0
	for _, beast in world.beasts do
		if not beast.owner and beast.state ~= "carried" then
			wild += 1
		end
	end
	world.fresh -= dt
	if wild < WILD and world.fresh <= 0 then
		world.fresh = 4
		local roll = math.random() * 100
		-- со временем на острове появляются звери получше
		local shift = math.min(26, world.time / 12)
		local rank = if roll < Raid.ranks[1].weight - shift then 1 elseif roll < Raid.ranks[1].weight + Raid.ranks[2].weight - shift * 0.5 then 2 else 3
		spawn(world, rank)
	end
	world.legend -= dt
	if world.legend <= 0 then
		world.legend = LEGEND.every
		say(world, "legend", { beast = spawn(world, 4) })
	end

	for _, owner in world.owners do
		stepOwner(world, owner, if owner.you then input else nil, dt)
	end
	for _, beast in table.clone(world.beasts) do
		stepBeast(world, beast, dt)
	end
	for _, owner in world.owners do
		owner.gold += Raid.income(world, owner) * dt
		if owner.gold >= Raid.GOAL and not world.won then
			world.won = owner
			say(world, "win", { owner = owner })
		end
	end
	return world.events
end

return Raid
