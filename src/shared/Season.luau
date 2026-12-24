-- Сезонные события: идут по календарю, за победы дают существо, которое больше нигде не встретить. Без Roblox API.
local Data = require("./Data")
local Pets = require("./Pets")

local Season = {}

-- Идущее событие и год, когда оно началось: зимнее заканчивается уже в следующем.
function Season.now(seconds: number)
	local date = os.date("!*t", seconds)
	local today = date.month * 100 + date.day
	for _, event in Data.events do
		if event.from <= event.to then
			if today >= event.from and today <= event.to then
				return event, date.year
			end
		elseif today >= event.from then
			return event, date.year
		elseif today <= event.to then
			return event, date.year - 1
		end
	end
	return nil, 0
end

-- Новый сезон: счёт побед с нуля. Прошлый остаётся в профиле до следующего, вдруг подарок ещё не забрали.
function Season.refresh(profile, seconds: number)
	local event, year = Season.now(seconds)
	local season = profile.season
	if event and not (season and season.id == event.id and season.year == year) then
		profile.season = { id = event.id, year = year, wins = 0, given = false }
	end
end

-- Победа в бою. Возвращает существо события, один раз за сезон.
-- Второе значение: побед уже хватает, но в коллекции нет места, подарок придёт со следующей победой.
function Season.win(profile, seconds: number)
	Season.refresh(profile, seconds)
	local season = profile.season
	for _, event in Data.events do
		if season and not season.given and season.id == event.id then
			if Season.now(seconds) == event then
				season.wins = math.min(event.need, season.wins + 1)
			end
			if season.wins < event.need then
				return nil, false
			elseif #profile.pets >= Pets.limit(profile) then
				return nil, true
			end
			season.given = true
			local level = 1
			for _, id in profile.team do
				level = math.max(level, Pets.find(profile, id).level)
			end
			return Pets.new(event.species, 4, level), false
		end
	end
	return nil, false
end

return Season
