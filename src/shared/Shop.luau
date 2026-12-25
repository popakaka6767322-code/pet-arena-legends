-- Покупки за монеты и выдача купленного за Robux. Товары в Data. За Robux силу не продают. Без Roblox API.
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

-- Аура покупается один раз, потом её можно надевать и снимать. Особые ауры открывает пропуск.
function Shop.aura(profile, id): boolean
	local item = Shop.find(Data.auras, id)
	if not item then
		return false
	elseif profile.auras[item.id] or profile.passes[item.pass] then
		profile.aura = if profile.aura == item.id then nil else item.id
		return true
	elseif item.pass or not pay(profile, item.price) then
		return false
	end
	profile.auras[item.id] = true
	profile.aura = item.id
	return true
end

-- Окрас ложится на одно существо и остаётся с ним, даже при обмене. Без id: смыть бесплатно.
-- flask: заплатить флаконом, а не монетами. Флакон с прошлого окраса можно сразу пустить на новый.
function Shop.paint(profile, petId, id, flask: boolean?): boolean
	local pet = Pets.find(profile, petId)
	if not pet then
		return false
	elseif id == nil then
		Pets.wash(profile, pet)
		return true
	end
	local item = Shop.find(Data.paints, id)
	if not item or pet.paint == item.id then
		return false
	elseif flask then
		if profile.flasks < 1 and not pet.flask then
			return false
		end
	elseif not pay(profile, item.price) then
		return false
	end
	Pets.wash(profile, pet)
	if flask then
		profile.flasks -= 1
		pet.flask = true
	end
	pet.paint = item.id
	return true
end

-- Следующее пробуждение существа за монеты, заработанные в боях.
function Shop.awaken(profile, petId): boolean
	local pet = Pets.find(profile, petId)
	local stage = pet and (pet.stage or 0) + 1
	local item = Data.awakenings[stage]
	if not item or pet.level < item.level or not pay(profile, item.price) then
		return false
	end
	pet.stage = stage
	return true
end

-- owned: какие пропуска есть сейчас. Пробный срок кончился или Roblox вернул деньги: особая аура снимается.
function Shop.setPasses(profile, owned)
	profile.passes = owned
	local worn = Shop.find(Data.auras, profile.aura)
	if worn and worn.pass and not owned[worn.pass] then
		profile.aura = nil
	end
end

-- Выдаёт товар по квитанции Roblox. Одна квитанция может прийти несколько раз: выдаём один.
-- true: товар у игрока, false: такого товара нет.
function Shop.receive(profile, product, receipt: string): boolean
	if product ~= Shop.find(Data.robux, "Flask").product then
		return false
	elseif not table.find(profile.receipts, receipt) then
		profile.flasks += 1
		table.insert(profile.receipts, receipt)
		if #profile.receipts > 100 then
			table.remove(profile.receipts, 1)
		end
	end
	return true
end

return Shop
