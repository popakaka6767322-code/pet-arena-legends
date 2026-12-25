-- Ежедневные задания: три на день, за каждое опыт отряду, за все сразу редкое существо. Без Roblox API.
local Data = require("./Data")
local Pets = require("./Pets")

local Daily = {}

local function farthest(profile)
	local result = nil
	for _, location in Data.locations do
		if Pets.unlocked(profile, location.id) then
			result = location
		end
	end
	return result
end

-- Новый день (номер суток): новые задания. До конца обучения их нет.
function Daily.refresh(profile, day: number)
	local location = farthest(profile)
	if not location or (profile.daily and profile.daily.day == day) then
		return
	end
	profile.daily = {
		day = day,
		gift = false,
		tasks = {
			{ kind = "win", need = 5, have = 0 },
			{ kind = "hunt", need = 3, have = 0, species = location.wild[1 + day % #location.wild] },
			if day % 2 == 0 then { kind = "catch", need = 2, have = 0 } else { kind = "tower", need = 2, have = 0 },
		},
	}
end

function Daily.describe(task): string
	if task.kind == "hunt" then
		return `Победить {task.need} раза: {Data.species[task.species].name}`
	end
	return ({ win = "Победить в {n} боях", catch = "Поймать {n} существ", tower = "Пройти {n} этажа башни" })[task.kind]:gsub(
		"{n}",
		tostring(task.need)
	)
end

-- kinds: что случилось в бою, например { win = true, catch = true }. Возвращает выполненные только что задания.
function Daily.count(profile, kinds, species: string)
	local finished = {}
	for _, task in if profile.daily then profile.daily.tasks else {} do
		if task.have < task.need and kinds[task.kind] and (not task.species or task.species == species) then
			task.have += 1
			if task.have == task.need then
				table.insert(finished, task)
			end
		end
	end
	return finished
end

-- Подарок за все задания дня, один раз. nil, если ещё рано или в коллекции нет места.
function Daily.gift(profile)
	local daily = profile.daily
	if not daily or daily.gift or #profile.pets >= Pets.limit(profile) then
		return nil
	end
	for _, task in daily.tasks do
		if task.have < task.need then
			return nil
		end
	end
	daily.gift = true
	local location = farthest(profile)
	return Pets.new(location.rares[math.random(#location.rares)], 3, location.min)
end

return Daily
