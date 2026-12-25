-- Башня испытаний: кто ждёт на этаже и что за него дают. Без Roblox API.
local Data = require("./Data")
local Pets = require("./Pets")

local Tower = {}

Tower.gift = 10 -- на каждом десятом этаже хранитель и подарок

local function around(floor: number)
	for _, location in Data.locations do
		if floor <= location.max then
			return location
		end
	end
	-- выше сотого этажа земли идут по кругу, по десять этажей
	return Data.locations[1 + (math.ceil(floor / 10) - 1) % #Data.locations]
end

-- Соперник и условия боя для Battle.new. Выше сотого этажа растёт только здоровье.
function Tower.foe(floor: number)
	local location = around(floor)
	local boss = floor % Tower.gift == 0
	local pool = table.clone(location.wild)
	table.move(location.rares, 1, #location.rares, #pool + 1, pool)
	local pet = Pets.new(if boss then location.guardian.species else pool[1 + floor % #pool], 2, math.min(floor, Data.maxLevel))
	local extra = 1 + 0.01 * math.max(0, floor - Data.maxLevel)
	return pet, { health = (if boss then 2.3 else 2) * extra, noTrap = true }
end

-- Существо в подарок или nil.
function Tower.reward(floor: number)
	if floor % Tower.gift ~= 0 then
		return nil
	end
	local rares = around(floor).rares
	return Pets.new(rares[1 + floor // Tower.gift % #rares], if floor <= 50 then 3 else 4, math.min(floor, Data.maxLevel))
end

return Tower
