-- Звуки. Берём только те, что лежат в самом Roblox: загружать ничего не надо, а разницу даёт высота звука.
-- shortcut: музыки нет, для неё нужен загруженный или выбранный в Creator Store трек.
local Debris = game:GetService("Debris")
local SoundService = game:GetService("SoundService")

local Sfx = {}

-- файл, высота, громкость. bolt, slam и другие: виды способностей из Data.
local SOUNDS = {
	click = { "volume_slider.ogg", 1.5, 0.35 },
	good = { "volume_slider.ogg", 1, 0.7 },
	bad = { "volume_slider.ogg", 0.5, 0.7 },
	hit = { "action_jump_land.mp3", 1.1, 0.8 },
	miss = { "action_jump.mp3", 1.7, 0.6 },
	faint = { "action_get_up.mp3", 0.6, 0.9 },
	trap = { "action_jump_land.mp3", 0.6, 1 },
	slash = { "action_jump.mp3", 1.4, 0.8 },
	slam = { "impact_explosion_03.mp3", 1.4, 0.5 },
	bolt = { "action_jump.mp3", 0.75, 0.8 },
	beam = { "action_jump.mp3", 0.5, 0.9 },
	burst = { "impact_explosion_03.mp3", 1.7, 0.45 },
	rain = { "impact_water.mp3", 1, 0.6 },
	storm = { "action_swim.mp3", 0.6, 0.9 },
	aura = { "volume_slider.ogg", 0.7, 0.6 },
	heal = { "volume_slider.ogg", 1.25, 0.6 },
	shield = { "action_get_up.mp3", 1.3, 0.8 },
}

function Sfx.play(name: string, pitch: number?)
	local info = SOUNDS[name]
	local sound = Instance.new("Sound")
	sound.SoundId = "rbxasset://sounds/" .. info[1]
	sound.PlaybackSpeed = info[2] * (pitch or 1)
	sound.Volume = info[3]
	sound.Parent = SoundService
	sound:Play()
	Debris:AddItem(sound, 5)
end

-- Короткая мелодия: победа идёт вверх, поражение вниз.
function Sfx.tune(won: boolean)
	local notes = if won then { 1, 1.26, 1.5, 2 } else { 1, 0.84, 0.67 }
	for _, pitch in notes do
		Sfx.play(if won then "good" else "bad", pitch)
		task.wait(0.14)
	end
end

return Sfx
