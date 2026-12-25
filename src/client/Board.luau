-- Доска лучших призывателей в мраморной арке на площади. Места всей игры присылает сервер, свои числа берём из таблицы игроков.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Ui = require(script.Parent.Ui)
local Layout = require(ReplicatedStorage.Shared.Layout)

local Board = {}

local PLACES = 10
local SHOW_SECONDS = 8 -- списки сменяют друг друга, так буквы крупнее
local LISTS = { { id = "rating", name = "Рейтинг дуэлей", mine = "Рейтинг" }, { id = "tower", name = "Этажи башни", mine = "Башня" } }
local MEDALS = { Ui.gold, Color3.fromHex("D5DEEA"), Color3.fromHex("E0975C") }

local function draw(page: Frame, list)
	Ui.clear(page)
	local rows = HttpService:JSONDecode(Workspace:GetAttribute("Top") or "{}")[list.id] or {}
	Ui.text({ Position = UDim2.fromScale(0.1, 0.12), Size = UDim2.fromScale(0.8, 0.065), Text = "Лучшие призыватели", TextColor3 = Ui.gold }, 100, page)
	Ui.text({ Position = UDim2.fromScale(0.1, 0.185), Size = UDim2.fromScale(0.8, 0.05), Text = list.name }, 70, page)
	Ui.rule({ Position = UDim2.fromScale(0.06, 0.239), Size = UDim2.fromScale(0.88, 0.002) }, page)
	for place = 1, PLACES do
		local row, color = rows[place], MEDALS[place] or Ui.white
		local y = 0.186 + place * 0.056
		Ui.text({
			Position = UDim2.fromScale(0.06, y),
			Size = UDim2.fromScale(0.64, 0.052),
			Text = `{place}. {if row then row[1] else "место свободно"}`,
			TextColor3 = if row then color else Ui.muted:Lerp(Ui.panel, 0.4),
			TextXAlignment = Enum.TextXAlignment.Left,
		}, 64, page)
		Ui.text({
			Position = UDim2.fromScale(0.72, y),
			Size = UDim2.fromScale(0.22, 0.052),
			Text = if row then tostring(row[2]) else "",
			TextColor3 = color,
			TextXAlignment = Enum.TextXAlignment.Right,
		}, 64, page)
	end
	local own = Players.LocalPlayer:FindFirstChild("leaderstats")
	Ui.text({
		Position = UDim2.fromScale(0.15, 0.82),
		Size = UDim2.fromScale(0.7, 0.05),
		Text = if own then `У вас: {own[list.mine].Value}` else "",
		TextColor3 = Ui.good,
	}, 60, page)
end

function Board.start()
	local gate = Layout.board
	local slab = Ui.make("Part", { -- закрывает просвет арки
		Name = "Board",
		Anchored = true,
		Size = Vector3.new(5.6, 11.4, 0.7) * gate.scale,
		CFrame = CFrame.new(gate.x, gate.y + 6 * gate.scale, gate.z) * CFrame.Angles(0, gate.yaw, 0),
		Color = Color3.fromHex("1B1D2E"),
		Material = Enum.Material.Slate,
	}, Workspace)
	local gui = Ui.make("SurfaceGui", {
		Face = Enum.NormalId.Front,
		SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
		PixelsPerStud = 100,
		LightInfluence = 0.2,
		MaxDistance = 140,
	}, slab)
	local page = Ui.make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, gui)
	task.spawn(function()
		while true do
			for _, list in LISTS do
				draw(page, list)
				task.wait(SHOW_SECONDS)
			end
		end
	end)
end

return Board
