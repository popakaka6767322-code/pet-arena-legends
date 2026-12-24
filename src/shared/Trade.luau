-- Правила обмена: существо на существо, до трёх с каждой стороны. Без Roblox API.
-- Функции получают данные от клиента и не доверяют им.
local Pets = require("./Pets")

local Trade = {}

Trade.most = 3
Trade.seconds = 5 -- отсчёт после того, как согласились оба

-- offers: списки id с каждой стороны. version растёт при любой правке, согласие дают на конкретную версию.
-- painted: можно ли отдавать перекрашенных. Окрас куплен, а менять купленное Roblox разрешает не всем игрокам.
function Trade.new(first, second, painted: boolean)
	return { painted = painted, profiles = { first, second }, offers = { {}, {} }, ready = { false, false }, version = 1 }
end

-- Кладёт существо в обмен или забирает обратно. Любая правка снимает оба согласия.
function Trade.toggle(trade, side: number, id): boolean
	local offer, profile = trade.offers[side], trade.profiles[side]
	local slot, pet = table.find(offer, id), Pets.find(profile, id)
	if slot then
		table.remove(offer, slot)
	elseif #offer < Trade.most and #offer + 1 < #profile.pets and pet and (trade.painted or not pet.paint) then
		table.insert(offer, id)
	else
		return false
	end
	trade.ready = { false, false }
	trade.version += 1
	return true
end

function Trade.agree(trade, side: number, version): boolean
	if trade.ready[side] or version ~= trade.version or #trade.offers[1] == 0 or #trade.offers[2] == 0 then
		return false
	end
	trade.ready[side] = true
	return true
end

-- Почему обмен не состоится или nil. Проверяем перед самым обменом ещё раз.
function Trade.problem(trade): string?
	for side = 1, 2 do
		local profile, offer = trade.profiles[side], trade.offers[side]
		if not trade.ready[side] or #offer == 0 or #offer >= #profile.pets then
			return "обмен ещё не подтверждён"
		elseif #profile.pets - #offer + #trade.offers[3 - side] > Pets.limit(profile) then
			return "в коллекции одного из игроков нет места"
		end
		for _, id in offer do
			if not Pets.find(profile, id) then
				return "одного из существ уже нет"
			end
		end
	end
	return nil
end

function Trade.swap(trade)
	assert(Trade.problem(trade) == nil)
	local given = { {}, {} }
	for side = 1, 2 do
		local profile = trade.profiles[side]
		for _, id in trade.offers[side] do
			local pet = Pets.find(profile, id)
			table.remove(profile.pets, table.find(profile.pets, pet))
			local slot = table.find(profile.team, id)
			if slot then
				table.remove(profile.team, slot)
			end
			table.insert(given[side], pet)
		end
	end
	for side = 1, 2 do
		for _, pet in given[3 - side] do
			Pets.add(trade.profiles[side], pet) -- даст новый id и займёт пустое место в отряде
		end
	end
end

return Trade
