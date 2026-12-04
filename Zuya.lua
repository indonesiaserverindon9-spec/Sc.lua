-- Zuya.lua : script universal Roblox (panel Fly, Spectate, Teleport + ESP, Aimbot, dll, semua dalam satu file)
local Env = (getgenv and getgenv()) or _G
if Env.ZuyaUnload then pcall(Env.ZuyaUnload) end

local function GetService(name)
	local service = game:GetService(name)
	if cloneref then
		local ok, cloned = pcall(cloneref, service)
		if ok and cloned then return cloned end
	end
	return service
end

local Players = GetService("Players")
local RunService = GetService("RunService")
local UserInputService = GetService("UserInputService")
local Lighting = GetService("Lighting")
local Workspace = GetService("Workspace")
local LocalPlayer = Players.LocalPlayer

local Config = {
	AimFovRadius = 150,
	AimSmoothness = 0.35,
	AimPart = "Head", -- "Head" atau "HumanoidRootPart"
	HitboxSize = 8,
	EspMaxDistance = 1500,
	EspColor = Color3.fromRGB(255, 60, 60),
	MenuKey = Enum.KeyCode.RightShift,
}

local Theme = {
	Background = Color3.fromRGB(15, 15, 18),
	Panel = Color3.fromRGB(20, 20, 24),
	Button = Color3.fromRGB(35, 35, 40),
	Text = Color3.fromRGB(220, 220, 220),
	Muted = Color3.fromRGB(150, 150, 150),
	On = Color3.fromRGB(80, 220, 120),
	Accent = Color3.fromRGB(50, 120, 200),
	StrokeDefault = Color3.fromRGB(50, 50, 60),
}

local State = {
	Esp = false, EspLabels = true, Fullbright = false, InfJump = false,
	Aimbot = false, AimHold = false, AimHeld = false, TeamCheck = true, WallCheck = true,
	Hitbox = false, Rgb = false,
}

local Connections = {}
local function Track(connection)
	table.insert(Connections, connection)
	return connection
end

-- Fungsi murni: bisa dites tanpa game.
local function ClampStep(value, delta, minValue, maxValue)
	return math.clamp(value + delta, minValue, maxValue)
end

local function PickClosestToCenter(candidates, screenCenter, maxRadius)
	local best, bestDistance
	for _, candidate in ipairs(candidates) do
		local distance = (candidate.ScreenPos - screenCenter).Magnitude
		if distance <= maxRadius and (not bestDistance or distance < bestDistance) then
			best, bestDistance = candidate, distance
		end
	end
	return best
end

local function FormatLabel(name, distance, health, maxHealth)
	return string.format("%s\n%dm | HP %d/%d", name, math.floor(distance), math.floor(health), math.floor(maxHealth))
end

local function IsHostile(teamCheck, playerTeam, myTeam)
	if not teamCheck then return true end
	return playerTeam == nil or playerTeam ~= myTeam
end

local function IsEnemy(player)
	return player ~= LocalPlayer and IsHostile(State.TeamCheck, player.Team, LocalPlayer.Team)
end

local function IsPress(input)
	return input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1
end

local function GetRootAndHumanoid()
	local character = LocalPlayer.Character
	if not character then return nil, nil end
	return character:FindFirstChild("HumanoidRootPart"), character:FindFirstChildOfClass("Humanoid")
end

-- Pembuat elemen UI. LayoutOrder otomatis mengikuti urutan pembuatan.
local OrderCounter = 0
local function Create(className, properties, parent)
	local instance = Instance.new(className)
	for key, value in pairs(properties) do
		instance[key] = value
	end
	if instance:IsA("GuiObject") and properties.LayoutOrder == nil then
		OrderCounter = OrderCounter + 1
		instance.LayoutOrder = OrderCounter
	end
	instance.Parent = parent
	return instance
end

local function Round(parent, radius)
	return Create("UICorner", { CornerRadius = UDim.new(0, radius or 6) }, parent)
end

local function AddList(parent, padding, horizontal)
	return Create("UIListLayout", {
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, padding or 8),
		FillDirection = horizontal and Enum.FillDirection.Horizontal or Enum.FillDirection.Vertical,
	}, parent)
end

local function GetGuiParent()
	if gethui then
		local ok, container = pcall(gethui)
		if ok and container then return container end
	end
	return LocalPlayer:WaitForChild("PlayerGui")
end

local Gui = Create("ScreenGui", { Name = "ZuyaScript", ResetOnSpawn = false, IgnoreGuiInset = true }, nil)
if syn and syn.protect_gui then pcall(syn.protect_gui, Gui) end
Gui.Parent = GetGuiParent()
local EspFolder = Create("Folder", { Name = "EspObjects" }, Gui)

local Main = Create("Frame", {
	Name = "MainFrame", Size = UDim2.fromOffset(460, 300), Position = UDim2.new(0.5, -230, 0.5, -150),
	BackgroundColor3 = Theme.Background, BorderSizePixel = 0,
}, Gui)
Round(Main, 10)
local Stroke = Create("UIStroke", { Color = Theme.StrokeDefault, Thickness = 2 }, Main)

local OpenButton = Create("TextButton", {
	Size = UDim2.fromOffset(40, 40), Position = UDim2.new(0, 20, 0.5, -20), BackgroundColor3 = Theme.Accent,
	Text = "Z", TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 20,
	BorderSizePixel = 0, Visible = false,
}, Gui)
Round(OpenButton, 20)

local function SetMenuVisible(visible)
	Main.Visible = visible
	OpenButton.Visible = not visible
end

local function MakeDraggable(handle, target)
	local dragging, dragStart, startPosition = false, nil, nil
	Track(handle.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging, dragStart, startPosition = true, input.Position, target.Position
			local changed
			changed = input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
					changed:Disconnect()
				end
			end)
		end
	end))
	Track(UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = input.Position - dragStart
			target.Position = UDim2.new(startPosition.X.Scale, startPosition.X.Offset + delta.X, startPosition.Y.Scale, startPosition.Y.Offset + delta.Y)
		end
	end))
end

local TitleBar = Create("TextLabel", {
	Size = UDim2.new(1, 0, 0, 40), BackgroundTransparency = 1, Text = "Zuya Script",
	TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 16,
}, Main)
MakeDraggable(TitleBar, Main)

local CloseButton = Create("TextButton", {
	Size = UDim2.fromOffset(30, 30), Position = UDim2.new(1, -40, 0, 5), BackgroundColor3 = Color3.fromRGB(180, 50, 50),
	Text = "X", TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 14, BorderSizePixel = 0,
}, Main)
Round(CloseButton)
Track(CloseButton.Activated:Connect(function() SetMenuVisible(false) end))
Track(OpenButton.Activated:Connect(function() SetMenuVisible(true) end))
Track(UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if not gameProcessed and input.KeyCode == Config.MenuKey then SetMenuVisible(not Main.Visible) end
end))

local Sidebar = Create("Frame", {
	Size = UDim2.new(0, 110, 1, -40), Position = UDim2.fromOffset(0, 40), BackgroundColor3 = Theme.Panel, BorderSizePixel = 0,
}, Main)
Round(Sidebar, 10)
AddList(Sidebar, 4)
Create("UIPadding", { PaddingTop = UDim.new(0, 10), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, Sidebar)

local Content = Create("Frame", {
	Size = UDim2.new(1, -110, 1, -40), Position = UDim2.fromOffset(110, 40), BackgroundTransparency = 1,
}, Main)

local TabButtons, TabPages = {}, {}

local function SelectTab(name)
	for tabName, page in pairs(TabPages) do page.Visible = (tabName == name) end
	for tabName, button in pairs(TabButtons) do
		button.BackgroundColor3 = tabName == name and Color3.fromRGB(50, 50, 60) or Color3.fromRGB(25, 25, 28)
		button.TextColor3 = tabName == name and Color3.new(1, 1, 1) or Theme.Muted
	end
end

local function CreateTab(name)
	local button = Create("TextButton", {
		Size = UDim2.new(1, 0, 0, 32), BackgroundColor3 = Color3.fromRGB(25, 25, 28), Text = name,
		TextColor3 = Theme.Muted, Font = Enum.Font.Gotham, TextSize = 13, BorderSizePixel = 0,
	}, Sidebar)
	Round(button)
	local page = Create("ScrollingFrame", {
		Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 4,
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Visible = false,
	}, Content)
	AddList(page, 8)
	Create("UIPadding", { PaddingTop = UDim.new(0, 10), PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 14), PaddingBottom = UDim.new(0, 10) }, page)
	TabButtons[name], TabPages[name] = button, page
	Track(button.Activated:Connect(function() SelectTab(name) end))
	return page
end

-- ===== Spectate dan Teleport (logika) =====
local SpectateTarget

local function StopSpectate()
	SpectateTarget = nil
	local _, humanoid = GetRootAndHumanoid()
	if humanoid then Workspace.CurrentCamera.CameraSubject = humanoid end
end

local function StartSpectate(player)
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not humanoid then return end
	SpectateTarget = player
	Workspace.CurrentCamera.CameraSubject = humanoid
end

local function UpdateSpectate()
	if not SpectateTarget then return end
	local humanoid = SpectateTarget.Character and SpectateTarget.Character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then StopSpectate() end
end

local function TeleportToPlayer(player)
	local targetRoot = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local myRoot = GetRootAndHumanoid()
	if targetRoot and myRoot then myRoot.CFrame = targetRoot.CFrame + Vector3.new(0, 3, 0) end
end

-- ===== Panel terpisah: ZuyaFly, ZuyaSpectate, ZuyaTeleport =====
local OpenPanels = {}

local function ClosePanel(name)
	local panel = OpenPanels[name]
	if not panel then return end
	OpenPanels[name] = nil
	if panel.OnClose then pcall(panel.OnClose) end
	panel.Gui:Destroy()
end

local function CreatePanel(name, size, position)
	local panelGui = Create("ScreenGui", { Name = name .. "Panel", ResetOnSpawn = false }, nil)
	if syn and syn.protect_gui then pcall(syn.protect_gui, panelGui) end
	panelGui.Parent = GetGuiParent()
	local frame = Create("Frame", {
		Size = size, Position = position, BackgroundColor3 = Color3.fromRGB(20, 20, 22),
		BorderSizePixel = 0, Active = true, Draggable = true,
	}, panelGui)
	Round(frame, 8)
	Create("UIStroke", { Color = Color3.fromRGB(60, 60, 65), Thickness = 2 }, frame)
	local title = Create("TextLabel", {
		Size = UDim2.new(1, 0, 0, name == "ZuyaFly" and 24 or 28), BackgroundColor3 = Color3.fromRGB(30, 30, 35),
		BorderSizePixel = 0, Text = name, TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 13,
	}, frame)
	Round(title, 8)
	local panel = { Gui = panelGui, Frame = frame }
	OpenPanels[name] = panel
	return panel
end

local function PanelButton(parent, text, x, y, width, height)
	local button = Create("TextButton", {
		Size = UDim2.fromOffset(width, height), Position = UDim2.fromOffset(x, y), BackgroundColor3 = Color3.fromRGB(40, 40, 45),
		BorderSizePixel = 0, Text = text, TextColor3 = Color3.fromRGB(200, 200, 200), Font = Enum.Font.Gotham, TextSize = 12,
	}, parent)
	Round(button, 6)
	return button
end

local function BuildFlyPanel()
	if OpenPanels.ZuyaFly then ClosePanel("ZuyaFly") return end
	local panel = CreatePanel("ZuyaFly", UDim2.fromOffset(200, 100), UDim2.fromScale(0.1, 0.38))
	local frame = panel.Frame
	local upButton = PanelButton(frame, "UP", 5, 30, 45, 30)
	local downButton = PanelButton(frame, "DOWN", 5, 65, 45, 30)
	local plusButton = PanelButton(frame, "+", 55, 30, 40, 30)
	local minusButton = PanelButton(frame, "-", 100, 30, 40, 30)
	local toggleButton = PanelButton(frame, "Fly: OFF", 145, 30, 50, 30)
	local closeButton = PanelButton(frame, "X", 145, 65, 50, 30)
	closeButton.BackgroundColor3 = Color3.fromRGB(180, 50, 50)
	local speedLabel = Create("TextLabel", {
		Size = UDim2.fromOffset(45, 30), Position = UDim2.fromOffset(55, 65), BackgroundColor3 = Color3.fromRGB(30, 30, 35),
		BorderSizePixel = 0, Text = "1", TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 12,
	}, frame)
	Round(speedLabel, 6)

	local speeds = 1
	local upHeld, downHeld = false, false
	local flying = false
	local flyObjects, flyConnection = {}, nil

	local function SetHumanoidStates(enabled)
		local _, humanoid = GetRootAndHumanoid()
		if not humanoid then return end
		for _, state in ipairs(Enum.HumanoidStateType:GetEnumItems()) do
			if state ~= Enum.HumanoidStateType.Dead and state ~= Enum.HumanoidStateType.None then
				pcall(function() humanoid:SetStateEnabled(state, enabled) end)
			end
		end
	end

	local function StopFly()
		if not flying then return end
		flying = false
		if flyConnection then flyConnection:Disconnect() flyConnection = nil end
		for _, object in pairs(flyObjects) do object:Destroy() end
		flyObjects = {}
		local character = LocalPlayer.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local animate = character and character:FindFirstChild("Animate")
		if animate then animate.Disabled = false end
		if humanoid then
			humanoid.PlatformStand = false
			SetHumanoidStates(true)
			humanoid:ChangeState(Enum.HumanoidStateType.RunningNoPhysics)
		end
		toggleButton.Text = "Fly: OFF"
		toggleButton.BackgroundColor3 = Color3.fromRGB(40, 40, 45)
	end

	local function StartFly()
		local root, humanoid = GetRootAndHumanoid()
		if not root or not humanoid then return end
		flying = true
		toggleButton.Text = "Fly: ON"
		toggleButton.BackgroundColor3 = Color3.fromRGB(0, 140, 80)
		local animate = LocalPlayer.Character:FindFirstChild("Animate")
		if animate then animate.Disabled = true end
		for _, track in ipairs(humanoid:GetPlayingAnimationTracks()) do track:AdjustSpeed(0) end
		SetHumanoidStates(false)
		humanoid:ChangeState(Enum.HumanoidStateType.Swimming)
		humanoid.PlatformStand = true
		flyObjects.Gyro = Create("BodyGyro", { P = 9e4, MaxTorque = Vector3.one * 9e9, CFrame = root.CFrame }, root)
		flyObjects.Velocity = Create("BodyVelocity", { Velocity = Vector3.zero, MaxForce = Vector3.one * 9e9 }, root)
		flyConnection = RunService.Heartbeat:Connect(function()
			local currentRoot, currentHumanoid = GetRootAndHumanoid()
			if not currentHumanoid or currentHumanoid.Health <= 0 or flyObjects.Gyro.Parent ~= currentRoot then
				StopFly()
				return
			end
			if currentHumanoid.MoveDirection.Magnitude > 0 then
				LocalPlayer.Character:TranslateBy(currentHumanoid.MoveDirection * speeds)
			end
			local vertical = (upHeld and 1 or 0) - (downHeld and 1 or 0)
			if vertical ~= 0 then currentRoot.CFrame = currentRoot.CFrame * CFrame.new(0, vertical, 0) end
			flyObjects.Gyro.CFrame = Workspace.CurrentCamera.CFrame
		end)
	end

	toggleButton.Activated:Connect(function()
		if flying then StopFly() else StartFly() end
	end)
	upButton.InputBegan:Connect(function(input) if IsPress(input) then upHeld = true end end)
	upButton.InputEnded:Connect(function(input) if IsPress(input) then upHeld = false end end)
	downButton.InputBegan:Connect(function(input) if IsPress(input) then downHeld = true end end)
	downButton.InputEnded:Connect(function(input) if IsPress(input) then downHeld = false end end)
	plusButton.Activated:Connect(function()
		speeds = speeds + 1
		speedLabel.Text = tostring(speeds)
	end)
	minusButton.Activated:Connect(function()
		if speeds == 1 then
			speedLabel.Text = "min 1"
			task.wait(1)
			speedLabel.Text = tostring(speeds)
		else
			speeds = speeds - 1
			speedLabel.Text = tostring(speeds)
		end
	end)
	closeButton.Activated:Connect(function() ClosePanel("ZuyaFly") end)
	panel.OnClose = StopFly
end

-- Panel daftar pemain (dipakai Spectate dan Teleport)
local function BuildPlayerListPanel(name, size, position, onPick, withStopButton)
	if OpenPanels[name] then ClosePanel(name) return end
	local panel = CreatePanel(name, size, position)
	local frame = panel.Frame
	local closeButton = Create("TextButton", {
		Size = UDim2.fromOffset(28, 28), Position = UDim2.new(1, -28, 0, 0), BackgroundColor3 = Color3.fromRGB(180, 50, 50),
		BorderSizePixel = 0, Text = "X", TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 14,
	}, frame)
	Round(closeButton, 8)
	local list = Create("ScrollingFrame", {
		Size = UDim2.new(1, -12, 1, withStopButton and -76 or -40), Position = UDim2.fromOffset(6, 34),
		BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 4,
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
	}, frame)
	AddList(list, 4)

	local function Refresh(leavingPlayer)
		for _, child in ipairs(list:GetChildren()) do
			if child:IsA("TextButton") then child:Destroy() end
		end
		for _, player in ipairs(Players:GetPlayers()) do
			if player ~= LocalPlayer and player ~= leavingPlayer then
				local button = Create("TextButton", {
					Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = Color3.fromRGB(40, 40, 45), BorderSizePixel = 0,
					Text = player.Name, TextColor3 = Color3.fromRGB(200, 200, 200), Font = Enum.Font.Gotham, TextSize = 13,
				}, list)
				Round(button, 6)
				button.Activated:Connect(function() onPick(player) end)
			end
		end
	end
	Refresh()

	local addedConnection = Players.PlayerAdded:Connect(function() Refresh() end)
	local removingConnection = Players.PlayerRemoving:Connect(Refresh)
	closeButton.Activated:Connect(function() ClosePanel(name) end)

	if withStopButton then
		local stopButton = Create("TextButton", {
			Size = UDim2.new(1, -12, 0, 30), Position = UDim2.new(0, 6, 1, -36), BackgroundColor3 = Color3.fromRGB(180, 50, 50),
			BorderSizePixel = 0, Text = "Stop Spectate", TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 13,
		}, frame)
		Round(stopButton, 6)
		stopButton.Activated:Connect(StopSpectate)
	end

	panel.OnClose = function()
		addedConnection:Disconnect()
		removingConnection:Disconnect()
		if withStopButton then StopSpectate() end
	end
end

local function BuildSpectatePanel()
	BuildPlayerListPanel("ZuyaSpectate", UDim2.fromOffset(220, 260), UDim2.fromScale(0.6, 0.3), StartSpectate, true)
end

local function BuildTeleportPanel()
	BuildPlayerListPanel("ZuyaTeleport", UDim2.fromOffset(220, 200), UDim2.fromScale(0.3, 0.5), TeleportToPlayer, false)
end

-- ===== ESP =====
local EspEntries = {}

local function RemoveEsp(player)
	local entry = EspEntries[player]
	if not entry then return end
	entry.Highlight:Destroy()
	entry.Billboard:Destroy()
	EspEntries[player] = nil
end

local function CreateEsp(player)
	RemoveEsp(player)
	if not State.Esp or player == LocalPlayer then return end
	local character = player.Character
	local head = character and character:FindFirstChild("Head")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not head or not humanoid then return end
	local color = player.Team and player.TeamColor.Color or Config.EspColor

	local highlight = Create("Highlight", {
		Adornee = character, FillColor = color, OutlineColor = color,
		FillTransparency = 0.65, DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
	}, EspFolder)
	local billboard = Create("BillboardGui", {
		Adornee = head, AlwaysOnTop = true, Size = UDim2.fromOffset(200, 36), StudsOffset = Vector3.new(0, 2.5, 0),
	}, EspFolder)
	local label = Create("TextLabel", {
		Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, TextColor3 = color,
		TextStrokeTransparency = 0.4, TextSize = 13, Font = Enum.Font.GothamBold,
	}, billboard)
	EspEntries[player] = { Highlight = highlight, Billboard = billboard, Label = label, Head = head, Humanoid = humanoid }
end

local function SetEsp(on)
	for _, player in ipairs(Players:GetPlayers()) do
		if on then CreateEsp(player) else RemoveEsp(player) end
	end
end

local function HookEsp(player)
	if player == LocalPlayer then return end
	Track(player.CharacterAdded:Connect(function()
		task.wait(0.2)
		CreateEsp(player)
	end))
end

local function UpdateEsp()
	local camera = Workspace.CurrentCamera
	for player, entry in pairs(EspEntries) do
		if not entry.Head.Parent then
			RemoveEsp(player)
		else
			local distance = (entry.Head.Position - camera.CFrame.Position).Magnitude
			local visible = distance <= Config.EspMaxDistance
			entry.Highlight.Enabled = visible
			entry.Billboard.Enabled = visible and State.EspLabels
			if visible and State.EspLabels then
				entry.Label.Text = FormatLabel(player.DisplayName, distance, entry.Humanoid.Health, entry.Humanoid.MaxHealth)
			end
		end
	end
end

-- ===== Fullbright =====
local SavedLighting
local function SetFullbright(on)
	if on then
		SavedLighting = SavedLighting or {
			Brightness = Lighting.Brightness, ClockTime = Lighting.ClockTime, FogEnd = Lighting.FogEnd,
			GlobalShadows = Lighting.GlobalShadows, Ambient = Lighting.Ambient,
		}
		Lighting.Brightness, Lighting.ClockTime, Lighting.FogEnd = 2, 14, 1e6
		Lighting.GlobalShadows, Lighting.Ambient = false, Color3.new(1, 1, 1)
	elseif SavedLighting then
		for property, value in pairs(SavedLighting) do Lighting[property] = value end
		SavedLighting = nil
	end
end

-- ===== Hitbox =====
local OriginalRootData = {}

local function RestoreHitboxes()
	for root, data in pairs(OriginalRootData) do
		if root.Parent then
			root.Size, root.Transparency, root.CanCollide = data.Size, data.Transparency, data.CanCollide
		end
	end
	OriginalRootData = {}
end

local function ApplyHitboxes()
	for _, player in ipairs(Players:GetPlayers()) do
		if IsEnemy(player) then
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if root then
				OriginalRootData[root] = OriginalRootData[root]
					or { Size = root.Size, Transparency = root.Transparency, CanCollide = root.CanCollide }
				root.Size, root.Transparency, root.CanCollide = Vector3.one * Config.HitboxSize, 0.7, false
			end
		end
	end
end

local function SetHitbox(on)
	if not on then RestoreHitboxes() end
end

-- ===== Aimbot =====
local FovCircle = Create("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(Config.AimFovRadius * 2, Config.AimFovRadius * 2),
	BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false,
}, Gui)
Create("UICorner", { CornerRadius = UDim.new(1, 0) }, FovCircle)
Create("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 1, Transparency = 0.4 }, FovCircle)

local AimButton = Create("TextButton", {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.8, 0.5), Size = UDim2.fromOffset(64, 64),
	BackgroundColor3 = Color3.fromRGB(180, 50, 50), BackgroundTransparency = 0.25, Text = "AIM",
	TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 14, BorderSizePixel = 0, Visible = false,
}, Gui)
Create("UICorner", { CornerRadius = UDim.new(1, 0) }, AimButton)

local function RefreshAimUi()
	FovCircle.Size = UDim2.fromOffset(Config.AimFovRadius * 2, Config.AimFovRadius * 2)
	FovCircle.Visible = State.Aimbot
	AimButton.Visible = State.Aimbot and State.AimHold
end

local function IsTargetVisible(camera, targetPart)
	local ignored = { camera }
	if LocalPlayer.Character then table.insert(ignored, LocalPlayer.Character) end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignored
	local origin = camera.CFrame.Position
	local result = Workspace:Raycast(origin, targetPart.Position - origin, params)
	return result == nil or result.Instance:IsDescendantOf(targetPart.Parent)
end

local function UpdateAimbot()
	if not State.Aimbot then return end
	if State.AimHold and not State.AimHeld then return end
	local camera = Workspace.CurrentCamera
	local viewport = camera.ViewportSize
	local center = Vector2.new(viewport.X / 2, viewport.Y / 2)
	local candidates = {}
	for _, player in ipairs(Players:GetPlayers()) do
		local character = player.Character
		local part = character and (character:FindFirstChild(Config.AimPart) or character:FindFirstChild("HumanoidRootPart"))
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if IsEnemy(player) and part and humanoid and humanoid.Health > 0 then
			local point, onScreen = camera:WorldToViewportPoint(part.Position)
			if onScreen and (not State.WallCheck or IsTargetVisible(camera, part)) then
				table.insert(candidates, { Part = part, ScreenPos = Vector2.new(point.X, point.Y) })
			end
		end
	end
	local target = PickClosestToCenter(candidates, center, Config.AimFovRadius)
	if target then
		local goal = CFrame.lookAt(camera.CFrame.Position, target.Part.Position)
		camera.CFrame = camera.CFrame:Lerp(goal, Config.AimSmoothness)
	end
end

-- ===== Loop utama =====
Track(RunService.RenderStepped:Connect(function()
	UpdateEsp()
	UpdateAimbot()
	UpdateSpectate()
	if State.Rgb then Stroke.Color = Color3.fromHSV((tick() % 5) / 5, 0.8, 1) end
end))

Track(RunService.Heartbeat:Connect(function()
	if State.Hitbox then ApplyHitboxes() end
end))

Track(UserInputService.JumpRequest:Connect(function()
	if not State.InfJump then return end
	local _, humanoid = GetRootAndHumanoid()
	if humanoid then humanoid:ChangeState(Enum.HumanoidStateType.Jumping) end
end))

Track(AimButton.InputBegan:Connect(function(input) if IsPress(input) then State.AimHeld = true end end))
Track(AimButton.InputEnded:Connect(function(input) if IsPress(input) then State.AimHeld = false end end))
Track(UserInputService.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton2 then State.AimHeld = true end
end))
Track(UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton2 then State.AimHeld = false end
end))

-- ===== Komponen UI =====
local function MakeButton(page, text, callback)
	local button = Create("TextButton", {
		Size = UDim2.new(1, 0, 0, 36), BackgroundColor3 = Theme.Button, Text = text,
		TextColor3 = Theme.Text, Font = Enum.Font.Gotham, TextSize = 13, BorderSizePixel = 0,
	}, page)
	Round(button)
	Track(button.Activated:Connect(callback))
	return button
end

local Toggles = {}
local function MakeToggle(page, key, label, setter)
	local button
	local function Set(on)
		State[key] = on
		if setter then setter(on) end
		button.Text = label .. (on and ": ON" or ": OFF")
		button.TextColor3 = on and Theme.On or Theme.Text
	end
	button = MakeButton(page, label .. (State[key] and ": ON" or ": OFF"), function() Set(not State[key]) end)
	button.TextColor3 = State[key] and Theme.On or Theme.Text
	Toggles[key] = Set
end

local function MakeStepper(page, label, format, get, change)
	local row = Create("Frame", { Size = UDim2.new(1, 0, 0, 36), BackgroundColor3 = Theme.Button, BorderSizePixel = 0 }, page)
	Round(row)
	local text = Create("TextLabel", {
		Size = UDim2.new(1, -100, 1, 0), Position = UDim2.fromOffset(10, 0), BackgroundTransparency = 1,
		TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Theme.Text, Font = Enum.Font.Gotham, TextSize = 13,
	}, row)
	local function Refresh() text.Text = label .. ": " .. format(get()) end
	local function StepButton(symbol, offset, direction)
		local button = Create("TextButton", {
			Size = UDim2.fromOffset(40, 28), Position = UDim2.new(1, offset, 0, 4), BackgroundColor3 = Color3.fromRGB(50, 50, 60),
			Text = symbol, TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 16, BorderSizePixel = 0,
		}, row)
		Round(button, 4)
		Track(button.Activated:Connect(function()
			change(direction)
			Refresh()
		end))
	end
	StepButton("-", -90, -1)
	StepButton("+", -46, 1)
	Refresh()
end

local function MakeColorRow(page, title, options, onPick)
	Create("TextLabel", {
		Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1, Text = title, TextColor3 = Theme.Text,
		Font = Enum.Font.GothamBold, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left,
	}, page)
	local row = Create("Frame", { Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1 }, page)
	AddList(row, 6, true)
	for _, option in ipairs(options) do
		local button = Create("TextButton", {
			Size = UDim2.fromOffset(58, 30), BackgroundColor3 = option.Color, Text = option.Name,
			TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 12, BorderSizePixel = 0,
		}, row)
		Round(button, 4)
		Track(button.Activated:Connect(function() onPick(option.Color) end))
	end
end

local function PlainNumber(value) return tostring(value) end

-- ===== Isi tab =====
local MovementPage = CreateTab("Movement")
local VisualPage = CreateTab("Visual")
local CombatPage = CreateTab("Combat")
local MiscPage = CreateTab("Misc")
local SettingsPage = CreateTab("Settings")

-- Movement: tiga panel terpisah
MakeButton(MovementPage, "ZuyaFly", BuildFlyPanel)
MakeButton(MovementPage, "ZuyaSpectate", BuildSpectatePanel)
MakeButton(MovementPage, "ZuyaTeleport", BuildTeleportPanel)

-- Visual
MakeToggle(VisualPage, "Esp", "ESP Player", SetEsp)
MakeToggle(VisualPage, "EspLabels", "Label nama dan jarak")
MakeStepper(VisualPage, "Jarak ESP", PlainNumber, function() return Config.EspMaxDistance end, function(direction)
	Config.EspMaxDistance = ClampStep(Config.EspMaxDistance, direction * 250, 250, 5000)
end)
MakeToggle(VisualPage, "Fullbright", "Fullbright", SetFullbright)

-- Combat
MakeToggle(CombatPage, "Aimbot", "Aimbot", RefreshAimUi)
MakeToggle(CombatPage, "AimHold", "Aim hanya saat tombol AIM ditahan", RefreshAimUi)
MakeToggle(CombatPage, "TeamCheck", "Abaikan satu tim")
MakeToggle(CombatPage, "WallCheck", "Abaikan musuh di balik tembok")
local AimPartButton
AimPartButton = MakeButton(CombatPage, "Bidik: " .. Config.AimPart .. " (ketuk untuk ganti)", function()
	Config.AimPart = Config.AimPart == "Head" and "HumanoidRootPart" or "Head"
	AimPartButton.Text = "Bidik: " .. Config.AimPart .. " (ketuk untuk ganti)"
end)
MakeStepper(CombatPage, "Radius FOV", PlainNumber, function() return Config.AimFovRadius end, function(direction)
	Config.AimFovRadius = ClampStep(Config.AimFovRadius, direction * 25, 25, 500)
	RefreshAimUi()
end)
MakeStepper(CombatPage, "Kehalusan bidik", function(value) return string.format("%.2f", value) end,
	function() return Config.AimSmoothness end, function(direction)
		Config.AimSmoothness = ClampStep(Config.AimSmoothness, direction * 0.05, 0.05, 1)
	end)
MakeToggle(CombatPage, "Hitbox", "Hitbox", SetHitbox)
MakeStepper(CombatPage, "Ukuran hitbox", PlainNumber, function() return Config.HitboxSize end, function(direction)
	Config.HitboxSize = ClampStep(Config.HitboxSize, direction, 2, 30)
end)

-- Misc
MakeToggle(MiscPage, "InfJump", "Infinite Jump")

-- Settings
MakeColorRow(SettingsPage, "Warna garis", {
	{ Name = "Biru", Color = Color3.fromRGB(50, 120, 200) },
	{ Name = "Merah", Color = Color3.fromRGB(180, 50, 50) },
	{ Name = "Hijau", Color = Color3.fromRGB(50, 150, 50) },
	{ Name = "Ungu", Color = Color3.fromRGB(120, 50, 180) },
}, function(color)
	if Toggles.Rgb then Toggles.Rgb(false) end
	Stroke.Color = color
end)

MakeColorRow(SettingsPage, "Warna background", {
	{ Name = "Hitam", Color = Color3.fromRGB(15, 15, 18) },
	{ Name = "Biru", Color = Color3.fromRGB(15, 20, 35) },
	{ Name = "Merah", Color = Color3.fromRGB(35, 15, 15) },
	{ Name = "Hijau", Color = Color3.fromRGB(15, 35, 20) },
}, function(color) Main.BackgroundColor3 = color end)

MakeToggle(SettingsPage, "Rgb", "Garis RGB", function(on)
	if not on then Stroke.Color = Theme.StrokeDefault end
end)

-- Hook pemain
for _, player in ipairs(Players:GetPlayers()) do HookEsp(player) end
Track(Players.PlayerAdded:Connect(HookEsp))
Track(Players.PlayerRemoving:Connect(function(player)
	RemoveEsp(player)
	if SpectateTarget == player then StopSpectate() end
end))

-- Unload: tutup panel, matikan semua fitur, lalu bersihkan koneksi dan GUI
local function Unload()
	local panelNames = {}
	for name in pairs(OpenPanels) do table.insert(panelNames, name) end
	for _, name in ipairs(panelNames) do ClosePanel(name) end
	for _, key in ipairs({ "Esp", "Fullbright", "Hitbox", "Aimbot", "InfJump" }) do
		if State[key] and Toggles[key] then pcall(Toggles[key], false) end
	end
	StopSpectate()
	for _, connection in ipairs(Connections) do connection:Disconnect() end
	Gui:Destroy()
	Env.ZuyaUnload = nil
end
Env.ZuyaUnload = Unload

MakeButton(SettingsPage, "Unload script", Unload)

SelectTab("Movement")
