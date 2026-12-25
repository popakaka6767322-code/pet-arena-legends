-- Правила коллекции: характеристики, опыт, команда, набор способностей. Без Roblox API.
local Data = require("./Data")

local Pets = {}

function Pets.stats(pet)
	local species = Data.species[pet.species]
	local mul = (1 + 0.05 * (pet.level - 1)) * Data.rarities[pet.rarity].mul
	local awake = Data.awakenings[pet.stage]
	local more = if awake then awake.stats else 1
	return {
		health = math.round(species.health * mul * more),
		power = math.round(species.power * mul * more),
		speed = math.round(species.speed * mul),
	}
end

function Pets.xpForWin(wildLevel: number): number
	return 10 + 2 * wildLevel
end

function Pets.coinsForWin(wildLevel: number): number
	return 10 + wildLevel
end

-- 1 бой за уровень в начале, около 11 к сотому: примерно 600 побед до максимума
function Pets.xpToNext(level: number): number
	return math.round(Pets.xpForWin(level) * (1 + level / 10))
end

-- Открыта ли способность. Особую (шестую) раньше срока открывает пробуждение.
function Pets.open(pet, index: number): boolean
	local ability = Data.species[pet.species].abilities[index]
	return ability ~= nil and (ability.level <= pet.level or (index == 6 and pet.stage ~= nil))
end

local function fillLoadout(pet)
	for index in Data.species[pet.species].abilities do
		if #pet.abilities >= Data.loadoutSize then
			return
		end
		if Pets.open(pet, index) and not table.find(pet.abilities, index) then
			table.insert(pet.abilities, index)
		end
	end
end

function Pets.new(species: string, rarity: number, level: number)
	local pet = { species = species, rarity = rarity, level = level, xp = 0, abilities = {} }
	fillLoadout(pet)
	return pet
end

function Pets.rollRarity(random: () -> number): number
	local total = 0
	for _, rarity in Data.rarities do
		total += rarity.weight
	end
	local roll = random() * total
	for index, rarity in Data.rarities do
		roll -= rarity.weight
		if roll < 0 then
			return index
		end
	end
	return 1
end

-- Возвращает, сколько уровней получено.
function Pets.gainXp(pet, amount: number): number
	local before = pet.level
	pet.xp += amount
	while pet.level < Data.maxLevel and pet.xp >= Pets.xpToNext(pet.level) do
		pet.xp -= Pets.xpToNext(pet.level)
		pet.level += 1
	end
	if pet.level >= Data.maxLevel then
		pet.xp = 0
	end
	fillLoadout(pet)
	return pet.level - before
end

function Pets.newProfile()
	return { nextId = 1, pets = {}, team = {}, tutorial = false, guardians = {}, known = {}, tower = 0, rating = 1000, coins = 0, traps = {}, auras = {}, passes = {}, flasks = 0, receipts = {}, shiny = {}, bosses = 0 }
end

-- Локация открыта, если побеждён хранитель предыдущей.
function Pets.unlocked(profile, id: string): boolean
	local location, index = Data.location(id)
	return location ~= nil and profile.tutorial and (index == 1 or profile.guardians[Data.locations[index - 1].id] == true)
end

-- Сколько очков рейтинга переходит от проигравшего к победителю: за победу над сильным больше.
function Pets.ratingStake(winner: number, loser: number): number
	return math.max(1, math.round(32 / (1 + 10 ^ ((winner - loser) / 400))))
end

function Pets.find(profile, id)
	for _, pet in profile.pets do
		if pet.id == id then
			return pet
		end
	end
	return nil
end

-- Сколько существ помещается в коллекцию.
function Pets.limit(profile): number
	return Data.maxPets + (if profile.passes.Storage then Data.storageBonus else 0)
end

-- Как красить существо: купленный окрас, а без него сияющие блестят своим цветом.
function Pets.look(pet): string?
	return pet.paint or (if pet.shiny then "Shiny" else nil)
end

-- Смыть окрас. Флакон, купленный за Robux, возвращается владельцу.
function Pets.wash(profile, pet)
	profile.flasks += if pet.flask then 1 else 0
	pet.paint, pet.flask = nil, nil
end

function Pets.add(profile, pet): boolean
	if #profile.pets >= Pets.limit(profile) then
		return false
	end
	pet.id = profile.nextId
	profile.nextId += 1
	table.insert(profile.pets, pet)
	profile.known[pet.species] = true -- для книги существ: остаётся, даже если отпустить
	if pet.shiny then
		profile.shiny[pet.species] = true
	end
	if #profile.team < Data.teamSize then
		table.insert(profile.team, pet.id)
	end
	return true
end

-- Дальше функции получают данные от клиента и не доверяют им: неверный запрос ничего не меняет.

function Pets.chooseStarter(profile, species)
	local data = Data.species[species]
	if #profile.pets == 0 and data and data.starter then
		Pets.add(profile, Pets.new(species, 1, 1))
	end
end

function Pets.toggleTeam(profile, id)
	local slot = table.find(profile.team, id)
	if slot then
		if #profile.team > 1 then
			table.remove(profile.team, slot)
		end
	elseif #profile.team < Data.teamSize and Pets.find(profile, id) then
		table.insert(profile.team, id)
	end
end

-- Последнее существо и существ из отряда отпустить нельзя.
function Pets.release(profile, id)
	local pet = Pets.find(profile, id)
	if pet and not table.find(profile.team, id) then
		Pets.wash(profile, pet)
		table.remove(profile.pets, table.find(profile.pets, pet))
	end
end

function Pets.toggleAbility(profile, id, index)
	local pet = Pets.find(profile, id)
	if not pet then
		return
	end
	local abilities = Data.species[pet.species].abilities
	local slot = table.find(pet.abilities, index)
	if slot then
		-- в наборе всегда остаётся атака без перезарядки, иначе в бою может быть нечем ходить
		for _, other in pet.abilities do
			if other ~= index and abilities[other].power and not abilities[other].cooldown then
				table.remove(pet.abilities, slot)
				return
			end
		end
	elseif #pet.abilities < Data.loadoutSize and Pets.open(pet, index) then
		table.insert(pet.abilities, index)
	end
end

return Pets
