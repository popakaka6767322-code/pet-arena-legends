-- Проба «Логово»: четыре робота играют много партий на настоящем острове, видно темп и честность.
-- luau -O2 tests/trial_lair.luau               проверка, 3 партии
-- luau -O2 tests/trial_lair.luau -a 1 15 show  подробный замер партий с 1 по 15
local Raid = require("../trials/lair/Raid")
local Rocks = require("../trials/common/Rocks")
local Land = require("../src/shared/Land")
Raid.level(Land, "GreenHills")
local Layout = require("../src/shared/Layout")
Raid.clear(Layout, Land, "GreenHills")

local args = { ... }
local FROM, TO, SHOW = tonumber(args[1]) or 1, tonumber(args[2]) or 3, args[3] == "show"
local ISLAND = Land.islands.GreenHills
local DT = 1 / 30

local known = {}
local function dry(x: number, z: number): boolean -- по клеткам в один шаг, иначе замер идёт вчетверо дольше
	x, z = math.round(x), math.round(z)
	local key = x * 4096 + z
	if known[key] == nil then
		local height, _, inside, id = Land.at(x, z)
		known[key] = id == "GreenHills" and inside > 0.8 and height > -2.6 -- по мелководью можно
	end
	return known[key]
end
local rocks = Rocks(Layout, "GreenHills")

for _, site in Raid.SITES do
	for angle = 0, 11 do
		local x, z = site[1] + math.cos(angle * math.pi / 6) * Raid.ROOM, site[2] + math.sin(angle * math.pi / 6) * Raid.ROOM
		assert(dry(ISLAND.x + x, ISLAND.z + z), "логово стоит в воде")
	end
end

local function clock(seconds: number?): string
	return if seconds then string.format("%d:%02d", seconds // 60, seconds % 60) else "нет"
end

local times, wins = {}, {}
for game = FROM, TO do
	math.randomseed(game)
	local world = Raid.new(dry, rocks, { ISLAND.x, ISLAND.z })
	local log = { first = nil, thefts = 0, back = 0, trips = 0, legends = 0, marks = {} }
	local stuck = {}
	-- в каждой третьей партии игрок просто стоит дома и машет дубинкой: видно, как быстро выигрывают соседи
	local lazy = if game % 3 == 0 then { x = world.you.x, z = world.you.z, fx = 1, fz = 0, slap = true, dash = false } else nil
	while world.time < 1500 and not world.won do
		for _, event in Raid.step(world, DT, lazy) do
			if event.kind == "settle" then
				log.first = log.first or world.time
				if event.victim then
					log.thefts += 1
				end
				if event.beast.kind.rank == 4 then
					log.legends += 1
				end
			elseif event.kind == "saved" then
				log.back += 1
			elseif event.kind == "trip" then
				log.trips += 1
			end
		end
		for _, beast in world.beasts do
			assert(beast.x == beast.x and dry(beast.x, beast.z), "чудовище в воде")
			assert(beast.fx ~= 0 or beast.fz ~= 0, "чудовище потеряло направление")
			assert((beast.state == "carried") == (beast.by ~= nil), "ноша без хозяина")
		end
		for _, owner in world.owners do
			assert(#Raid.home(world, owner) <= Raid.SEATS, "гнёзд меньше, чем чудовищ")
			local mark = math.floor(world.time / 60)
			if world.time % 60 < DT then
				log.marks[mark] = (log.marks[mark] or "") .. ` {math.floor(owner.gold)}(+{Raid.income(world, owner)})`
			end
			-- стоит на месте дольше 20 секунд
			local spot = stuck[owner]
			if not spot or not owner.job or (spot.x - owner.x) ^ 2 + (spot.z - owner.z) ^ 2 > 36 then
				stuck[owner] = { x = owner.x, z = owner.z, time = world.time }
			elseif world.time - spot.time > 20 and not (owner.you and lazy) then
				error(`{owner.name} застрял: {owner.x} {owner.z}, дело {owner.job}, {owner.goal and owner.goal.state}, партия {game}`)
			end
		end
		assert(#world.beasts < 60, "чудовищ всё больше")
	end
	assert(world.won, "за 25 минут никто не победил")
	assert(log.first < 40, "первая добыча слишком долго")
	table.insert(times, world.time)
	assert(not (lazy and world.won.you), "победа досталась тому, кто стоит")
	wins[world.won.name] = (wins[world.won.name] or 0) + 1
	if SHOW then
		print(`{if lazy then "игрок стоит, " else ""}победа {clock(world.time)} {world.won.name}, первая добыча {clock(log.first)}, краж {log.thefts}, отбито {log.back}, сбито с ног {log.trips}, легендарных дома {log.legends}`)
		for minute, line in log.marks do
			print(`   {minute} мин:{line}`)
		end
	end
end
table.sort(times)
local names = {}
for name, count in wins do
	table.insert(names, `{name} {count}`)
end
print(`Логово в порядке. Партия длится обычно {clock(times[(#times + 1) // 2])}, победы: {table.concat(names, ", ")}`)
