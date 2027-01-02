-- Подсказка «что можно сделать» у алтарей, порталов, торговца и существ: каменная плашка вместо обычной серой.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Ui = require(script.Parent.Ui)

local Prompts = {}

local WIDTH, HEIGHT = 224, 58

-- Что нажать: клавиша, кнопка геймпада, а на телефоне сама плашка, поэтому там камень.
local function key(prompt: ProximityPrompt, input: Enum.ProximityPromptInputType): string?
	if input == Enum.ProximityPromptInputType.Keyboard then
		return UserInputService:GetStringForKeyCode(prompt.KeyboardKeyCode)
	elseif input == Enum.ProximityPromptInputType.Gamepad then
		return (prompt.GamepadKeyCode.Name:gsub("^Button", ""))
	end
	return nil
end

-- Вид плашки. Проба может поставить свой. Возвращает, что сделать, когда нажали и когда отпустили.
function Prompts.draw(plate: TextButton, prompt: ProximityPrompt, words: string?): (boolean) -> ()
	Ui.skin(plate, "card")
	local edge = Ui.border(plate)
	local well = Ui.make("Frame", { Position = UDim2.fromOffset(9, 9), Size = UDim2.fromOffset(40, 40) }, plate)
	if words then
		Ui.skin(well, "slot")
		Ui.text({ Position = UDim2.fromOffset(5, 5), Size = UDim2.new(1, -10, 1, -10), Text = words, TextColor3 = Ui.gold }, 22, well)
	else
		well.BackgroundTransparency = 1
		Ui.icon("gem", { Size = UDim2.fromScale(1, 1) }, well)
	end
	Ui.text({
		Position = UDim2.fromOffset(56, 7),
		Size = UDim2.new(1, -66, 0, 24),
		Text = prompt.ActionText,
		TextColor3 = Ui.gold,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, 17, plate)
	Ui.text({
		Position = UDim2.fromOffset(56, 31),
		Size = UDim2.new(1, -66, 0, 19),
		Text = prompt.ObjectText,
		TextColor3 = Ui.muted,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, 13, plate)
	return function(pressed)
		edge.Visible = not pressed
	end
end

local function show(prompt: ProximityPrompt, input: Enum.ProximityPromptInputType)
	local times = Ui.scale.Scale
	local gui = Ui.make("BillboardGui", {
		Name = "Prompt",
		Adornee = prompt.Parent,
		Active = true, -- иначе плашка не нажимается
		AlwaysOnTop = true,
		ResetOnSpawn = false,
		Size = UDim2.fromOffset(WIDTH * times, HEIGHT * times),
		SizeOffset = Vector2.new(prompt.UIOffset.X / WIDTH, prompt.UIOffset.Y / HEIGHT),
	}, Players.LocalPlayer:WaitForChild("PlayerGui"))
	local plate = Ui.make("TextButton", { Size = UDim2.fromOffset(WIDTH, HEIGHT), AutoButtonColor = false, Text = "" }, gui)
	Ui.make("UIScale", { Scale = times }, plate)
	local mark = Prompts.draw(plate, prompt, key(prompt, input))

	-- если нужно подержать, снизу бежит золотая полоска
	local hold = Ui.make("Frame", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 8, 1, -5),
		Size = UDim2.fromOffset(0, 3),
		BackgroundColor3 = Ui.gold,
	}, plate)
	local function run(to: UDim2, seconds: number)
		TweenService:Create(hold, TweenInfo.new(seconds, Enum.EasingStyle.Linear), { Size = to }):Play()
	end
	local pressed = false
	plate.InputBegan:Connect(function(event: InputObject)
		local kind = event.UserInputType
		if (kind == Enum.UserInputType.Touch or kind == Enum.UserInputType.MouseButton1) and event.UserInputState ~= Enum.UserInputState.Change then
			pressed = true
			prompt:InputHoldBegin()
		end
	end)
	plate.InputEnded:Connect(function()
		if pressed then
			pressed = false
			prompt:InputHoldEnd()
		end
	end)
	local signals = {
		prompt.PromptButtonHoldBegan:Connect(function()
			run(UDim2.new(1, -16, 0, 3), prompt.HoldDuration)
		end),
		prompt.PromptButtonHoldEnded:Connect(function()
			run(UDim2.fromOffset(0, 3), 0.1)
		end),
		prompt.Triggered:Connect(function()
			mark(true)
		end),
		prompt.TriggerEnded:Connect(function()
			mark(false)
		end),
	}
	prompt.PromptHidden:Wait()
	for _, signal in signals do
		signal:Disconnect()
	end
	gui:Destroy()
end

function Prompts.start()
	ProximityPromptService.PromptShown:Connect(function(prompt, input)
		if prompt.Style == Enum.ProximityPromptStyle.Custom then
			show(prompt, input)
		end
	end)
end

return Prompts
