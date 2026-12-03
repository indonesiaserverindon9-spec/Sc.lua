-- Zuya_Executor.lua : edisi executor (Delta dan sejenisnya), satu file lengkap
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
local LocalPlayer = Players.LocalPlayer

local Config = {
	FlySpeed = 60,
	SpeedStep = 10,
	MinSpeed = 10,
	MaxSpeed = 300,
	AimFovRadius = 200,
	AimSmoothness = 0.35,
	TeamCheck = true,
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
	On = Color3.fromRGB(80, 220, 120),
	Accent = Color3.fromRGB(50, 120, 200),
}

local State = {
	Fly = false, Up = false, Down = false,
	Esp = false, Fullbright = false, InfJump = false,
	Aimbot = false, Hitbox = false, Rgb = false,
}

local DefaultRootSize = Vector3.new(2, 2, 1)
local Connections = {}

local function Track(connection)
	table.insert(Connections, connection)
	return connection
end

-- Fungsi murni: bisa dites tanpa game.
local function ComputeFlyVelocity(moveDirection, cameraCFrame, vertical, speed)
	local look, right = cameraCFrame.LookVector, cameraCFrame.RightVector
	local flatLook = Vector3.new(look.X, 0, look.Z)
	local flatRight = Vector3.new(right.X, 0, right.Z)
	local forward = flatLook.Magnitude > 0 and moveDirection:Dot(flatLook.Unit) or 0
	local sideways = flatRight.Magnitude > 0 and moveDirection:Dot(flatRight.Unit) or 0
	local direction = look * forward + right * sideways + Vector3.yAxis * vertical
	if direction.Magnitude > 1 then
		direction = direction.Unit
	end
	return direction * speed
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

local function IsEnemy(player)
	if player == LocalPlayer then return false end
	if Config.TeamCheck and player.Team ~= nil and player.Team == LocalPlayer.Team then return false end
	return true
end

local function GetRootAndHumanoid()
	local character = LocalPlayer.Character
	if not character then return nil, nil end
	return character:FindFirstChild("HumanoidRootPart"), character:FindFirstChildOfClass("Humanoid")
end

local function Create(className, properties, parent)
	local instance = Instance.new(className)
	for key, value in pairs(properties) do
		instance[key] = value
	end
	instance.Parent = parent
	return instance
end

local function Round(parent, radius)
	return Create("UICorner", { CornerRadius = UDim.new(0, radius or 6) }, parent)
end

-- GUI container: gethui lebih aman dari deteksi, PlayerGui sebagai cadangan.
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
-- ===== Fly =====
local FlyObjects = {}

local function SetFly(on)
	for _, object in pairs(FlyObjects) do object:Destroy() end
	FlyObjects = {}
	local root, humanoid = GetRootAndHumanoid()
	if humanoid then humanoid.PlatformStand = on end
	if not on or not root then return end
	FlyObjects.Velocity = Create("BodyVelocity", { MaxForce = Vector3.one * 1e9, Velocity = Vector3.zero }, root)
	FlyObjects.Gyro = Create("BodyGyro", { MaxTorque = Vector3.one * 1e9, P = 1e4, CFrame = root.CFrame }, root)
end

local function ChangeFlySpeed(delta)
	Config.FlySpeed = math.clamp(Config.FlySpeed + delta, Config.MinSpeed, Config.MaxSpeed)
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
	EspEntries[player] = { Highlight = highlight, Billboard = billboard, Label = label, Head = head, Humanoid = humanoid, Player = player }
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
local function SetHitbox(on)
	if on then return end
	for _, player in ipairs(Players:GetPlayers()) do
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root then root.Size, root.Transparency = DefaultRootSize, 1 end
	end
end

-- ===== Spectate dan Teleport =====
local SpectateTarget

local function StopSpectate()
	SpectateTarget = nil
	local _, humanoid = GetRootAndHumanoid()
	if humanoid then workspace.CurrentCamera.CameraSubject = humanoid end
end

local function StartSpectate(player)
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not humanoid then return end
	SpectateTarget = player
	workspace.CurrentCamera.CameraSubject = humanoid
end

local function TeleportToPlayer(player)
	local targetRoot = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local myRoot = GetRootAndHumanoid()
	if targetRoot and myRoot then myRoot.CFrame = targetRoot.CFrame + Vector3.new(0, 3, 0) end
end
-- ===== Loop utama =====
Track(RunService.RenderStepped:Connect(function()
	local camera = workspace.CurrentCamera

	if State.Fly and FlyObjects.Velocity and FlyObjects.Velocity.Parent then
		local _, humanoid = GetRootAndHumanoid()
		if humanoid then
			local vertical = (State.Up and 1 or 0) - (State.Down and 1 or 0)
			FlyObjects.Velocity.Velocity = ComputeFlyVelocity(humanoid.MoveDirection, camera.CFrame, vertical, Config.FlySpeed)
			FlyObjects.Gyro.CFrame = camera.CFrame
		end
	end

	for player, entry in pairs(EspEntries) do
		if not entry.Head.Parent then
			RemoveEsp(player)
		else
			local distance = (entry.Head.Position - camera.CFrame.Position).Magnitude
			local visible = distance <= Config.EspMaxDistance
			entry.Highlight.Enabled = visible
			entry.Billboard.Enabled = visible
			if visible then
				entry.Label.Text = FormatLabel(player.DisplayName, distance, entry.Humanoid.Health, entry.Humanoid.MaxHealth)
			end
		end
	end

	if State.Aimbot then
		local viewport = camera.ViewportSize
		local center = Vector2.new(viewport.X / 2, viewport.Y / 2)
		local candidates = {}
		for _, player in ipairs(Players:GetPlayers()) do
			local character = player.Character
			local head = character and character:FindFirstChild("Head")
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if IsEnemy(player) and head and humanoid and humanoid.Health > 0 then
				local screenPoint, onScreen = camera:WorldToViewportPoint(head.Position)
				if onScreen then
					table.insert(candidates, { Head = head, ScreenPos = Vector2.new(screenPoint.X, screenPoint.Y) })
				end
			end
		end
		local target = PickClosestToCenter(candidates, center, Config.AimFovRadius)
		if target then
			local goal = CFrame.lookAt(camera.CFrame.Position, target.Head.Position)
			camera.CFrame = camera.CFrame:Lerp(goal, Config.AimSmoothness)
		end
	end

	if SpectateTarget then
		local humanoid = SpectateTarget.Character and SpectateTarget.Character:FindFirstChildOfClass("Humanoid")
		if not humanoid or humanoid.Health <= 0 then StopSpectate() end
	end

	if State.Rgb and Env.ZuyaStroke then
		Env.ZuyaStroke.Color = Color3.fromHSV((tick() % 5) / 5, 0.8, 1)
	end
end))

Track(RunService.Heartbeat:Connect(function()
	if not State.Hitbox then return end
	for _, player in ipairs(Players:GetPlayers()) do
		local root = IsEnemy(player) and player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root then
			root.Size, root.Transparency, root.CanCollide = Vector3.one * Config.HitboxSize, 0.7, false
		end
	end
end))

Track(UserInputService.JumpRequest:Connect(function()
	if not State.InfJump then return end
	local _, humanoid = GetRootAndHumanoid()
	if humanoid then humanoid:ChangeState(Enum.HumanoidStateType.Jumping) end
end))
-- ===== UI =====
local Main = Create("Frame", {
	Name = "MainFrame", Size = UDim2.fromOffset(460, 300), Position = UDim2.new(0.5, -230, 0.5, -150),
	BackgroundColor3 = Theme.Background, BorderSizePixel = 0,
}, Gui)
Round(Main, 10)
local Stroke = Create("UIStroke", { Color = Color3.fromRGB(50, 50, 60), Thickness = 2 }, Main)
Env.ZuyaStroke = Stroke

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
Create("UIListLayout", { Padding = UDim.new(0, 4) }, Sidebar)
Create("UIPadding", { PaddingTop = UDim.new(0, 10), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, Sidebar)

local Content = Create("Frame", {
	Size = UDim2.new(1, -110, 1, -40), Position = UDim2.fromOffset(110, 40), BackgroundTransparency = 1,
}, Main)

local TabButtons, TabPages = {}, {}

local function SelectTab(name)
	for tabName, page in pairs(TabPages) do page.Visible = (tabName == name) end
	for tabName, button in pairs(TabButtons) do
		button.BackgroundColor3 = tabName == name and Color3.fromRGB(50, 50, 60) or Color3.fromRGB(25, 25, 28)
		button.TextColor3 = tabName == name and Color3.new(1, 1, 1) or Color3.fromRGB(150, 150, 150)
	end
end

local function CreateTab(name)
	local button = Create("TextButton", {
		Size = UDim2.new(1, 0, 0, 32), BackgroundColor3 = Color3.fromRGB(25, 25, 28), Text = name,
		TextColor3 = Color3.fromRGB(150, 150, 150), Font = Enum.Font.Gotham, TextSize = 13, BorderSizePixel = 0,
	}, Sidebar)
	Round(button)
	local page = Create("ScrollingFrame", {
		Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 4,
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Visible = false,
	}, Content)
	Create("UIListLayout", { Padding = UDim.new(0, 8) }, page)
	Create("UIPadding", { PaddingTop = UDim.new(0, 10), PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 14) }, page)
	TabButtons[name], TabPages[name] = button, page
	Track(button.Activated:Connect(function() SelectTab(name) end))
	return page
end

local MovementPage = CreateTab("Movement")
local VisualPage = CreateTab("Visual")
local CombatPage = CreateTab("Combat")
local PlayersPage = CreateTab("Players")
local SettingsPage = CreateTab("Settings")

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
		setter(on)
		button.Text = label .. (on and ": ON" or ": OFF")
		button.TextColor3 = on and Theme.On or Theme.Text
	end
	button = MakeButton(page, label .. ": OFF", function() Set(not State[key]) end)
	Toggles[key] = Set
end

local function MakeHoldButton(page, text, stateKey)
	local button = Create("TextButton", {
		Size = UDim2.new(1, 0, 0, 36), BackgroundColor3 = Theme.Button, Text = text,
		TextColor3 = Theme.Text, Font = Enum.Font.Gotham, TextSize = 13, BorderSizePixel = 0,
	}, page)
	Round(button)
	local function IsPress(input)
		return input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1
	end
	Track(button.InputBegan:Connect(function(input) if IsPress(input) then State[stateKey] = true end end))
	Track(button.InputEnded:Connect(function(input) if IsPress(input) then State[stateKey] = false end end))
end
-- Movement
MakeToggle(MovementPage, "Fly", "Fly", SetFly)
MakeHoldButton(MovementPage, "Naik (tahan)", "Up")
MakeHoldButton(MovementPage, "Turun (tahan)", "Down")
local SpeedButton
SpeedButton = MakeButton(MovementPage, "Kecepatan fly: " .. Config.FlySpeed .. "  (ketuk = +)", function()
	ChangeFlySpeed(Config.SpeedStep)
	if Config.FlySpeed >= Config.MaxSpeed then Config.FlySpeed = Config.MinSpeed end
	SpeedButton.Text = "Kecepatan fly: " .. Config.FlySpeed .. "  (ketuk = +)"
end)
MakeToggle(MovementPage, "InfJump", "Infinite Jump", function() end)

-- Visual
MakeToggle(VisualPage, "Esp", "ESP Player", SetEsp)
MakeToggle(VisualPage, "Fullbright", "Fullbright", SetFullbright)

-- Combat
MakeToggle(CombatPage, "Aimbot", "Aimbot", function() end)
MakeToggle(CombatPage, "Hitbox", "Hitbox", SetHitbox)

-- Players
MakeButton(PlayersPage, "Berhenti spectate", StopSpectate)

local function RefreshPlayers()
	for _, child in ipairs(PlayersPage:GetChildren()) do
		if child:IsA("Frame") then child:Destroy() end
	end
	for _, player in ipairs(Players:GetPlayers()) do
		if player ~= LocalPlayer then
			local row = Create("Frame", { Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = Theme.Button, BorderSizePixel = 0 }, PlayersPage)
			Round(row)
			Create("TextLabel", {
				Size = UDim2.new(1, -130, 1, 0), Position = UDim2.fromOffset(8, 0), BackgroundTransparency = 1,
				Text = player.DisplayName, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Theme.Text,
				Font = Enum.Font.Gotham, TextSize = 13, TextTruncate = Enum.TextTruncate.AtEnd,
			}, row)
			local function RowButton(text, offset, callback)
				local button = Create("TextButton", {
					Size = UDim2.fromOffset(56, 26), Position = UDim2.new(1, offset, 0, 4), BackgroundColor3 = Color3.fromRGB(50, 50, 60),
					Text = text, TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 12, BorderSizePixel = 0,
				}, row)
				Round(button, 4)
				button.Activated:Connect(callback)
			end
			RowButton("TP", -122, function() TeleportToPlayer(player) end)
			RowButton("SPEC", -62, function() StartSpectate(player) end)
		end
	end
end
RefreshPlayers()

-- Settings
local function MakeColorRow(title, options, onPick)
	Create("TextLabel", {
		Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1, Text = title, TextColor3 = Theme.Text,
		Font = Enum.Font.GothamBold, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left,
	}, SettingsPage)
	local row = Create("Frame", { Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1 }, SettingsPage)
	Create("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6) }, row)
	for _, option in ipairs(options) do
		local button = Create("TextButton", {
			Size = UDim2.fromOffset(58, 30), BackgroundColor3 = option.Color, Text = option.Name,
			TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 12, BorderSizePixel = 0,
		}, row)
		Round(button, 4)
		Track(button.Activated:Connect(function() onPick(option.Color) end))
	end
end

MakeColorRow("Warna garis", {
	{ Name = "Biru", Color = Color3.fromRGB(50, 120, 200) },
	{ Name = "Merah", Color = Color3.fromRGB(180, 50, 50) },
	{ Name = "Hijau", Color = Color3.fromRGB(50, 150, 50) },
	{ Name = "Ungu", Color = Color3.fromRGB(120, 50, 180) },
}, function(color)
	State.Rgb = false
	Stroke.Color = color
end)

MakeColorRow("Warna background", {
	{ Name = "Hitam", Color = Color3.fromRGB(15, 15, 18) },
	{ Name = "Biru", Color = Color3.fromRGB(15, 20, 35) },
	{ Name = "Merah", Color = Color3.fromRGB(35, 15, 15) },
	{ Name = "Hijau", Color = Color3.fromRGB(15, 35, 20) },
}, function(color)
	Main.BackgroundColor3 = color
end)

local RgbButton
RgbButton = MakeButton(SettingsPage, "Garis RGB: OFF", function()
	State.Rgb = not State.Rgb
	RgbButton.Text = "Garis RGB: " .. (State.Rgb and "ON" or "OFF")
	RgbButton.TextColor3 = State.Rgb and Theme.On or Theme.Text
	if not State.Rgb then Stroke.Color = Color3.fromRGB(50, 50, 60) end
end)

-- Hook pemain dan respawn
for _, player in ipairs(Players:GetPlayers()) do HookEsp(player) end
Track(Players.PlayerAdded:Connect(function(player)
	HookEsp(player)
	RefreshPlayers()
end))
Track(Players.PlayerRemoving:Connect(function(player)
	RemoveEsp(player)
	if SpectateTarget == player then StopSpectate() end
	RefreshPlayers()
end))
Track(LocalPlayer.CharacterAdded:Connect(function()
	if State.Fly then Toggles.Fly(false) end
end))

-- Unload: matikan semua fitur lalu bersihkan koneksi dan GUI
local function Unload()
	for _, key in ipairs({ "Fly", "Esp", "Fullbright", "Hitbox", "Aimbot", "InfJump" }) do
		if State[key] and Toggles[key] then pcall(Toggles[key], false) end
	end
	StopSpectate()
	for _, connection in ipairs(Connections) do connection:Disconnect() end
	Gui:Destroy()
	Env.ZuyaUnload, Env.ZuyaStroke = nil, nil
end
Env.ZuyaUnload = Unload

MakeButton(SettingsPage, "Unload script", Unload)

SelectTab("Movement")
