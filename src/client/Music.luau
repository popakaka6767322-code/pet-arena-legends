-- Музыка: у каждого места и у боя свои треки. Переход плавный, после боя трек места продолжается с той же секунды.
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Music = {}

local VOLUME = 0.3
local FADE = TweenInfo.new(1.6)
local LOAD_SECONDS = 12 -- не загрузился за это время: берём следующий

-- Лицензионная библиотека Roblox: в играх Roblox она бесплатна, загружать ничего не надо.
-- shortcut: треки подобраны по названиям из каталогов, на слух не проверены. Послушайте в Studio и замените номера неподходящих.
local TRACKS = {
	Square = { 1840182602, 1840524543, 1840524308 }, -- Celtic Rhapsody; Valleys Green (Jim Rattigan); Suite For Harp A (он же)
	GreenHills = { 1841428876, 1840524543 }, -- Magic by Moonlight; Valleys Green
	OldForest = { 1844266547, 1840255184 }, -- Fairy Magic (Adam Saunders); Celtic Lulaby (Richard Myhill)
	Ruins = { 1843503016, 1842896397 }, -- Curious Shadows (George Alexander Christie); Dark Aura (Jeffrey C Rona)
	FireMountains = { 1843501729, 1843412526 }, -- Mythic Mountain (George Alexander Christie); Forces of Nature (Michael Werner Maas)
	SkyLimit = { 1843202143, 1843184774 }, -- Winter Fields; Aftermath (Must Save Jane)
	Battle = { 1836334472, 1843397155, 1843501853 }, -- Sword Fight (Sam Fonteyn); The Fight (François Rousselot); Beast Rider
	Guardian = { 1842754978, 1843289757 }, -- It's War (Hans Hummer); Danger (Justement Music)
}

local on = false -- до загрузки профиля тишина: вдруг игрок выключил музыку
local place: string?, battle: string? = nil, nil
local sounds: { [string]: Sound } = {}
local current: Sound? = nil

local function start(name: string): Sound
	local list = TRACKS[name]
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.Volume = 0
	sound.Parent = SoundService
	local index, failed = math.random(#list), 0
	local function following()
		index = index % #list + 1
		local id = `rbxassetid://{list[index]}`
		sound.SoundId = id
		sound:Play()
		task.delay(LOAD_SECONDS, function()
			if sound.IsLoaded then
				failed = 0
			elseif sound.SoundId == id then
				failed += 1
				if failed < #list then -- не играет ни один: остаёмся в тишине
					following()
				end
			end
		end)
	end
	sound.Ended:Connect(following)
	following()
	sounds[name] = sound
	return sound
end

local function refresh()
	local name = if on then battle or place else nil
	local wanted = if name then sounds[name] or start(name) else nil
	local old = current
	if wanted == old then
		return
	end
	current = wanted
	if old then
		TweenService:Create(old, FADE, { Volume = 0 }):Play()
		task.delay(FADE.Time, function()
			if current ~= old then
				old:Pause()
			end
		end)
	end
	if wanted then
		wanted:Resume()
		TweenService:Create(wanted, FADE, { Volume = VOLUME }):Play()
	end
end

function Music.place(id: string)
	place = id
	refresh()
end

-- "Battle", "Guardian" или nil, когда бой кончился
function Music.battle(kind: string?)
	battle = kind
	refresh()
end

function Music.set(enabled: boolean)
	on = enabled
	refresh()
end

return Music
