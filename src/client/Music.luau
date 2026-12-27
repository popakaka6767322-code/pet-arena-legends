-- Музыка: у каждого места и у боя свои треки. Переход плавный, после боя трек места продолжается с той же секунды.
local ContentProvider = game:GetService("ContentProvider")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Music = {}

local VOLUME = 0.3
local FADE = TweenInfo.new(1.6)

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

-- Все треки идут через один выравниватель: записи разной громкости, тихие поднимает, громкие прижимает.
local group = Instance.new("SoundGroup")
group.Name = "Music"
local even = Instance.new("CompressorSoundEffect")
even.Threshold, even.Ratio, even.GainMakeup = -36, 4, 9
even.Attack, even.Release = 0.3, 2
even.Parent = group
group.Parent = SoundService

-- Загружает трек целиком. false: такого нет или его не дают слушать.
local function load(sound: Sound, id: number): boolean
	sound.SoundId = `rbxassetid://{id}`
	local status = nil
	ContentProvider:PreloadAsync({ sound }, function(_, got)
		status = got
	end)
	return status == Enum.AssetFetchStatus.Success
end

local function start(name: string): Sound
	local list = table.clone(TRACKS[name])
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.Volume = 0
	sound.SoundGroup = group
	sound.Parent = SoundService
	local index = math.random(#list)
	local function following()
		while #list > 0 do -- незагрузившиеся вычёркиваем, чтобы не ждать их снова
			index = index % #list + 1
			if load(sound, list[index]) then
				if current == sound then
					sound:Play()
				end
				return
			end
			warn(`Музыка {name}: трек {list[index]} не загрузился`)
			table.remove(list, index)
		end
	end
	sound.Ended:Connect(following)
	task.spawn(following)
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
		if wanted.TimePosition > 0 then
			wanted:Resume()
		elseif wanted.IsLoaded then -- загружен заранее. Ещё грузится: заиграет сам
			wanted:Play()
		end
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
	for name in TRACKS do -- остальные грузим заранее, чтобы бой и новое место не начинались в тишине
		if on and not sounds[name] then
			start(name)
		end
	end
end

return Music
