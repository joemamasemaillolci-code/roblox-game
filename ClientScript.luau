--!strict
-- SNATCH A GOOBER | Client
-- Típus: LocalScript
-- Hely:  StarterPlayer > StarterPlayerScripts > Client
--
-- Amit csinál:
--   - kirajzolja a pénzt a képernyő bal felső sarkába,
--   - kattintásra megkeresi a szalagon lévő Goobert, és elküldi az azonosítóját,
--   - kiírja a szerver üzeneteit (vásárlás, hiba, ritka spawn).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local buyEvent = remotes:WaitForChild("BuyBeltItem") :: RemoteEvent
local notifyEvent = remotes:WaitForChild("Notify") :: RemoteEvent

-------------------------------------------------------------------------------
-- Felület
-------------------------------------------------------------------------------

local playerGui = player:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "GooberHud"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

local cashLabel = Instance.new("TextLabel")
cashLabel.Name = "Cash"
cashLabel.AnchorPoint = Vector2.new(0, 0)
cashLabel.Position = UDim2.fromOffset(20, 20)
cashLabel.Size = UDim2.fromOffset(260, 56)
cashLabel.BackgroundColor3 = Color3.fromRGB(25, 25, 32)
cashLabel.BackgroundTransparency = 0.3
cashLabel.Font = Enum.Font.FredokaOne
cashLabel.TextScaled = true
cashLabel.TextColor3 = Color3.fromRGB(140, 255, 130)
cashLabel.TextXAlignment = Enum.TextXAlignment.Left
cashLabel.Text = "$0"
cashLabel.Parent = gui

local baseLabel = Instance.new("TextLabel")
baseLabel.Name = "BaseInfo"
baseLabel.Position = UDim2.fromOffset(20, 80)
baseLabel.Size = UDim2.fromOffset(300, 30)
baseLabel.BackgroundTransparency = 1
baseLabel.Font = Enum.Font.FredokaOne
baseLabel.TextScaled = true
baseLabel.TextColor3 = Color3.fromRGB(255, 245, 160)
baseLabel.TextXAlignment = Enum.TextXAlignment.Left
baseLabel.Text = ""
baseLabel.Parent = gui

local hint = Instance.new("TextLabel")
hint.Name = "Hint"
hint.AnchorPoint = Vector2.new(0.5, 1)
hint.Position = UDim2.fromScale(0.5, 0.97)
hint.Size = UDim2.fromOffset(520, 30)
hint.BackgroundTransparency = 1
hint.Font = Enum.Font.FredokaOne
hint.TextScaled = true
hint.TextColor3 = Color3.new(1, 1, 1)
hint.TextStrokeTransparency = 0.4
hint.Text = "Buy Goobers on the belt. Upgrade your base at the UPGRADES board."
hint.Parent = gui

local notice = Instance.new("TextLabel")
notice.Name = "Notice"
notice.AnchorPoint = Vector2.new(0.5, 0)
notice.Position = UDim2.fromScale(0.5, 0.12)
notice.Size = UDim2.fromOffset(640, 46)
notice.BackgroundColor3 = Color3.fromRGB(20, 20, 26)
notice.BackgroundTransparency = 1
notice.Font = Enum.Font.FredokaOne
notice.TextScaled = true
notice.TextColor3 = Color3.new(1, 1, 1)
notice.TextTransparency = 1
notice.Text = ""
notice.Parent = gui

local noticeToken = 0

local function showNotice(text: string)
	noticeToken += 1
	local token = noticeToken

	notice.Text = text
	notice.TextTransparency = 0
	notice.BackgroundTransparency = 0.35

	task.delay(3, function()
		if token == noticeToken then
			notice.TextTransparency = 1
			notice.BackgroundTransparency = 1
		end
	end)
end

local function refreshCash()
	local value = player:GetAttribute("Cash")
	if typeof(value) ~= "number" then
		cashLabel.Text = "$..."
		return
	end
	cashLabel.Text = "$" .. GameConfig.FormatNumber(value)
end

local function refreshBase()
	local level = player:GetAttribute("BaseLevel")
	if typeof(level) ~= "number" then
		baseLabel.Text = ""
		return
	end

	local slots = player:GetAttribute("BaseSlots") or 0
	local used = player:GetAttribute("BaseUsed") or 0
	baseLabel.Text = `BASE LVL {level} · {used}/{slots} SLOTS`
end

refreshCash()
refreshBase()
player:GetAttributeChangedSignal("Cash"):Connect(refreshCash)
player:GetAttributeChangedSignal("BaseLevel"):Connect(refreshBase)
player:GetAttributeChangedSignal("BaseSlots"):Connect(refreshBase)
player:GetAttributeChangedSignal("BaseUsed"):Connect(refreshBase)

notifyEvent.OnClientEvent:Connect(function(payload)
	if type(payload) == "string" then
		showNotice(payload)
	end
end)

-------------------------------------------------------------------------------
-- Kattintás a szalagon lévő Gooberre
-------------------------------------------------------------------------------

-- Megkeresi a legközelebbi olyan Modelt, amin van BeltId attribútum.
local function findBeltId(instance: Instance?): number?
	local current = instance
	while current do
		if current:IsA("Model") then
			local id = current:GetAttribute("BeltId")
			if typeof(id) == "number" then
				return id
			end
		end
		current = current.Parent
	end
	return nil
end

UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
	if gameProcessed then
		return
	end

	if
		input.UserInputType ~= Enum.UserInputType.MouseButton1
		and input.UserInputType ~= Enum.UserInputType.Touch
	then
		return
	end

	local camera = Workspace.CurrentCamera
	local character = player.Character
	if not camera or not character then
		return
	end

	local mouse = player:GetMouse()
	local ray = camera:ViewportPointToRay(mouse.X, mouse.Y)

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }

	local result = Workspace:Raycast(ray.Origin, ray.Direction * 300, params)
	if not result then
		return
	end

	local beltId = findBeltId(result.Instance)
	if beltId then
		buyEvent:FireServer(beltId)
	end
end)
