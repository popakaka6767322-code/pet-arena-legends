-- Покупки за монеты. Товары и цены в Data. Силу здесь не продают. Без Roblox API.
-- Функции получают данные от клиента и не доверяют им: возвращают false и ничего не меняют.
local Data = require("./Data")
local Pets = require("./Pets")

local Shop = {}

function Shop.find(list, id)
	for _, item in list do
		if item.id == id then
			return item
		end
	end
	return nil
end

local function pay(profile, price: number): boolean
	if profile.coins < price then
		return false
	end
	profile.coins -= price
	return true
end

function Shop.buyTrap(profile, id): boolean
	local item = Shop.find(Data.traps, id)
	local count = item and profile.traps[item.id] or 0
	if not item or count >= Data.maxTraps or not pay(profile, item.price) then
		return false
	end
	profile.traps[item.id] = count + 1
	return true
end

-- Аура покупается один раз, потом её можно надевать и снимать.
function Shop.aura(profile, id): boolean
	local item = Shop.find(Data.auras, id)
	if not item then
		return false
	elseif profile.auras[item.id] then
		profile.aura = if profile.aura == item.id then nil else item.id
		return true
	elseif not pay(profile, item.price) then
		return false
	end
	profile.auras[item.id] = true
	profile.aura = item.id
	return true
end

-- Окрас ложится на одно существо и остаётся с ним, даже при обмене. Без id: смыть бесплатно.
function Shop.paint(profile, petId, id): boolean
	local pet = Pets.find(profile, petId)
	if not pet then
		return false
	elseif id == nil then
		pet.paint = nil
		return true
	end
	local item = Shop.find(Data.paints, id)
	if not item or pet.paint == item.id or not pay(profile, item.price) then
		return false
	end
	pet.paint = item.id
	return true
end

return Shop
