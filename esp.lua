--[[
	ESP + Spectate (локальный скрипт для executor'а)
	Оформление в стиле Novoline: тёмная тема, фиолетово-розовые акценты,
	плавные анимации, инерционное перетаскивание, сворачивание.
	Крестик (×) в шапке сворачивает окно в док у правого края:
	чёрный кружок «ESP» + тонкая фиолетовая линия вниз до конца экрана.
	Док перетаскивается курсором вдоль правого края; клик по кружку возвращает окно.
	Вкл/выкл: RightShift или галочкой в меню.
	Uninject — внизу меню (двойное нажатие для подтверждения).
]]

local Players = game:GetService("Players")
local UIS     = game:GetService("UserInputService")
local Tween   = game:GetService("TweenService")
local RS      = game:GetService("RunService")
local LP      = Players.LocalPlayer

local CFG = {
	Enabled      = true,
	Key          = Enum.KeyCode.RightShift,
	HideKey      = Enum.KeyCode.Home,

	CameraFollow     = false,
	ForceSpectate    = true,
	SpectateDistance = 20,

	UseTeamColor = true,
	AllyColor    = Color3.fromRGB(0, 170, 255),
	EnemyColor   = Color3.fromRGB(255, 60, 60),

	ShowSelf     = false,
	ShowAllies   = false,
	ShowEnemies  = true,

	FillAlpha    = 0.55,
	OutlineAlpha = 0,
	DepthMode    = Enum.HighlightDepthMode.AlwaysOnTop,
}

if getgenv().ESP_Destroy then pcall(getgenv().ESP_Destroy) end

local conns   = {}
local running = true
local function bind(sig, fn)
	local c = sig:Connect(fn)
	table.insert(conns, c)
	return c
end

--==================== ЯДРО ESP ====================

local active = {}

local function relation(plr)
	if plr == LP then return "self" end
	local my, their = LP.Team, plr.Team
	if my and their then
		return my == their and "ally" or "enemy"
	end
	return "enemy"
end

local function visible(plr)
	local r = relation(plr)
	if r == "self" then return CFG.ShowSelf end
	if r == "ally" then return CFG.ShowAllies end
	return CFG.ShowEnemies
end

local function pickColor(plr)
	if CFG.UseTeamColor and plr.Team then
		local ok, c = pcall(function() return plr.Team.TeamColor.Color end)
		if ok and c then return c end
	end
	return relation(plr) == "ally" and CFG.AllyColor or CFG.EnemyColor
end

local function clear(plr)
	local h = active[plr]
	if h then h:Destroy() end
	active[plr] = nil
end

local function draw(plr)
	local char = plr.Character
	local hum  = char and char:FindFirstChildOfClass("Humanoid")
	local h    = active[plr]

	if not CFG.Enabled or not visible(plr) or not hum then
		clear(plr)
		return
	end

	if h and (not h.Parent or h.Adornee ~= char) then
		clear(plr); h = nil
	end
	if not h then
		h = Instance.new("Highlight")
		h.Name = "ESP"
		h.Parent = char
		active[plr] = h
	end

	local c = pickColor(plr)
	h.Adornee             = char
	h.DepthMode           = CFG.DepthMode
	h.FillColor           = c
	h.FillTransparency    = CFG.FillAlpha
	h.OutlineColor        = c
	h.OutlineTransparency = CFG.OutlineAlpha
end

local function redrawAll()
	for _, plr in ipairs(Players:GetPlayers()) do draw(plr) end
end

local function track(plr)
	bind(plr.CharacterAdded, function()
		task.wait(0.2)
		draw(plr)
	end)
	bind(plr.CharacterRemoving, function() clear(plr) end)
	bind(plr:GetPropertyChangedSignal("Team"), function() draw(plr) end)
	draw(plr)
end

for _, plr in ipairs(Players:GetPlayers()) do track(plr) end
bind(Players.PlayerAdded, track)
bind(Players.PlayerRemoving, clear)
bind(LP:GetPropertyChangedSignal("Team"), redrawAll)

task.spawn(function()
	while running do
		task.wait(1)
		if running then redrawAll() end
	end
end)

--==================== МЕНЮ (NOVOLINE STYLE) ====================

local WIDTH      = 270
local HEADER_H   = 42
local MAX_BODY   = 430
local PAD        = 12
local EASE       = TweenInfo.new(0.35, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
local EASE_FAST  = TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local ACCENT     = Color3.fromRGB(138, 92, 255)
local ACCENT2    = Color3.fromRGB(255, 92, 178)
local BG         = Color3.fromRGB(17, 17, 22)
local BG_HEADER  = Color3.fromRGB(22, 22, 30)
local ROW        = Color3.fromRGB(26, 26, 36)
local ROW_HOVER  = Color3.fromRGB(34, 34, 48)
local TEXT       = Color3.fromRGB(232, 232, 240)
local MUTED      = Color3.fromRGB(120, 120, 140)

local function guiParent()
	local ok, h = pcall(function() return gethui and gethui() end)
	if ok and h then return h end
	local ok2, cg = pcall(function() return game:GetService("CoreGui") end)
	if ok2 and cg then return cg end
	return LP:WaitForChild("PlayerGui")
end

local parentGui = guiParent()
local prev = parentGui:FindFirstChild("ESP_Menu")
if prev then prev:Destroy() end

local gui = Instance.new("ScreenGui")
gui.Name = "ESP_Menu"
gui.ResetOnSpawn = false
gui.DisplayOrder = 999
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = parentGui

local main = Instance.new("Frame")
main.Name = "Main"
main.Size = UDim2.new(0, WIDTH, 0, HEADER_H)
main.Position = UDim2.new(0, 60, 0, 100)
main.BackgroundColor3 = BG
main.BackgroundTransparency = 1
main.BorderSizePixel = 0
main.ClipsDescendants = true
main.ZIndex = 2
main.Parent = gui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 12)
corner.Parent = main

local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(60, 60, 82)
stroke.Transparency = 0.35
stroke.Thickness = 1
stroke.Parent = main

local mainLayout = Instance.new("UIListLayout")
mainLayout.SortOrder = Enum.SortOrder.LayoutOrder
mainLayout.Parent = main

-- ── шапка ──
local header = Instance.new("Frame")
header.Name = "Header"
header.LayoutOrder = 1
header.Size = UDim2.new(1, 0, 0, HEADER_H)
header.BackgroundColor3 = BG_HEADER
header.BorderSizePixel = 0
header.Parent = main

local hcorner = Instance.new("UICorner")
hcorner.CornerRadius = UDim.new(0, 12)
hcorner.Parent = header

local hgrad = Instance.new("UIGradient")
hgrad.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, ACCENT),
	ColorSequenceKeypoint.new(1, ACCENT2),
})
hgrad.Rotation = 90
hgrad.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0.6),
	NumberSequenceKeypoint.new(1, 1),
})
hgrad.Parent = header

local dot = Instance.new("Frame")
dot.Size = UDim2.new(0, 7, 0, 7)
dot.Position = UDim2.new(0, 16, 0.5, -3)
dot.BackgroundColor3 = ACCENT
dot.BorderSizePixel = 0
dot.Parent = header
local dc = Instance.new("UICorner"); dc.CornerRadius = UDim.new(0.5, 0); dc.Parent = dot

-- пульсация точки (один повторяющийся твин, не цикл)
Tween:Create(dot, TweenInfo.new(1.1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
	{BackgroundTransparency = 0.55}):Play()

local title = Instance.new("TextLabel")
title.BackgroundTransparency = 1
title.Size = UDim2.new(0, 100, 1, 0)
title.Position = UDim2.new(0, 30, 0, 0)
title.Text = "ESP"
title.Font = Enum.Font.GothamBold
title.TextSize = 15
title.TextColor3 = TEXT
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = header

local hint = Instance.new("TextLabel")
hint.BackgroundTransparency = 1
hint.Size = UDim2.new(0, 70, 1, 0)
hint.Position = UDim2.new(1, -144, 0, 0)
hint.Text = "RShift"
hint.Font = Enum.Font.Gotham
hint.TextSize = 10
hint.TextColor3 = MUTED
hint.TextXAlignment = Enum.TextXAlignment.Right
hint.Parent = header

local minBtn = Instance.new("TextButton")
minBtn.AutoButtonColor = false
minBtn.Size = UDim2.new(0, 26, 0, 26)
minBtn.Position = UDim2.new(1, -34, 0.5, -13)
minBtn.BackgroundColor3 = Color3.fromRGB(30, 30, 42)
minBtn.BorderSizePixel = 0
minBtn.Text = ""
minBtn.Parent = header
local mc = Instance.new("UICorner"); mc.CornerRadius = UDim.new(0, 8); mc.Parent = minBtn

local arrow = Instance.new("TextLabel")
arrow.BackgroundTransparency = 1
arrow.Size = UDim2.new(1, 0, 1, 0)
arrow.Text = "▾"
arrow.Font = Enum.Font.GothamBold
arrow.TextSize = 14
arrow.TextColor3 = TEXT
arrow.Parent = minBtn

-- крестик (свернуть меню в док у правого края)
local closeBtn = Instance.new("TextButton")
closeBtn.Name = "Close"
closeBtn.AutoButtonColor = false
closeBtn.Size = UDim2.new(0, 26, 0, 26)
closeBtn.Position = UDim2.new(1, -64, 0.5, -13)
closeBtn.BackgroundColor3 = Color3.fromRGB(30, 30, 42)
closeBtn.BorderSizePixel = 0
closeBtn.Text = "×"
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 17
closeBtn.TextColor3 = MUTED
closeBtn.Parent = header
local cc = Instance.new("UICorner"); cc.CornerRadius = UDim.new(0, 8); cc.Parent = closeBtn
bind(closeBtn.MouseEnter, function()
	Tween:Create(closeBtn, EASE_FAST, {
		BackgroundColor3 = Color3.fromRGB(96, 30, 58),
		TextColor3 = Color3.fromRGB(255, 200, 225),
	}):Play()
end)
bind(closeBtn.MouseLeave, function()
	Tween:Create(closeBtn, EASE_FAST, {
		BackgroundColor3 = Color3.fromRGB(30, 30, 42),
		TextColor3 = MUTED,
	}):Play()
end)

-- ── тело (скролл) ──
local body = Instance.new("ScrollingFrame")
body.Name = "Body"
body.LayoutOrder = 2
body.Size = UDim2.new(1, 0, 0, 0)
body.BackgroundTransparency = 1
body.BorderSizePixel = 0
body.ScrollBarThickness = 3
body.ScrollBarImageColor3 = ACCENT
body.ScrollingDirection = Enum.ScrollingDirection.Y
body.CanvasSize = UDim2.new(0, 0, 0, 0)
body.AutomaticCanvasSize = Enum.AutomaticSize.Y
body.Parent = main

local content = Instance.new("Frame")
content.Name = "Content"
content.Size = UDim2.new(1, -6, 0, 0)
content.AutomaticSize = Enum.AutomaticSize.Y
content.BackgroundTransparency = 1
content.Parent = body

local bodyLayout = Instance.new("UIListLayout")
bodyLayout.SortOrder = Enum.SortOrder.LayoutOrder
bodyLayout.Padding = UDim.new(0, 3)
bodyLayout.Parent = content

local bodyPad = Instance.new("UIPadding")
bodyPad.PaddingLeft   = UDim.new(0, PAD)
bodyPad.PaddingRight  = UDim.new(0, PAD)
bodyPad.PaddingTop    = UDim.new(0, 8)
bodyPad.PaddingBottom = UDim.new(0, PAD)
bodyPad.Parent = content

local syncers = {}
local function addSyncer(fn) table.insert(syncers, fn) end
local function syncAll() for _, fn in ipairs(syncers) do fn() end end

local function hoverRow(row)
	bind(row.MouseEnter, function()
		Tween:Create(row, EASE_FAST, {BackgroundColor3 = ROW_HOVER, BackgroundTransparency = 0}):Play()
	end)
	bind(row.MouseLeave, function()
		Tween:Create(row, EASE_FAST, {BackgroundTransparency = 1}):Play()
	end)
end

local function makeSection(text)
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, 0, 0, 26)
	row.BackgroundTransparency = 1
	row.Parent = content

	local lbl = Instance.new("TextLabel")
	lbl.BackgroundTransparency = 1
	lbl.Size = UDim2.new(1, -12, 1, 0)
	lbl.Position = UDim2.new(0, 4, 0, 0)
	lbl.Text = text
	lbl.Font = Enum.Font.GothamBold
	lbl.TextSize = 10
	lbl.TextColor3 = ACCENT
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Parent = row

	local line = Instance.new("Frame")
	line.AnchorPoint = Vector2.new(0, 1)
	line.Position = UDim2.new(0, 4, 1, -2)
	line.Size = UDim2.new(1, -8, 0, 1)
	line.BackgroundColor3 = Color3.fromRGB(44, 44, 60)
	line.BorderSizePixel = 0
	line.Parent = row
end

local function makeToggle(text, get, set)
	local row = Instance.new("TextButton")
	row.AutoButtonColor = false
	row.Text = ""
	row.BackgroundColor3 = ROW
	row.BackgroundTransparency = 1
	row.Size = UDim2.new(1, 0, 0, 32)
	row.Parent = content
	local rc = Instance.new("UICorner"); rc.CornerRadius = UDim.new(0, 7); rc.Parent = row

	local box = Instance.new("Frame")
	box.Size = UDim2.new(0, 32, 0, 18)
	box.Position = UDim2.new(0, 4, 0.5, -9)
	box.BackgroundColor3 = Color3.fromRGB(42, 42, 58)
	box.BorderSizePixel = 0
	box.Parent = row
	local bc = Instance.new("UICorner"); bc.CornerRadius = UDim.new(0.5, 0); bc.Parent = box

	local knob = Instance.new("Frame")
	knob.Size = UDim2.new(0, 14, 0, 14)
	knob.Position = UDim2.new(0, 2, 0.5, -7)
	knob.BackgroundColor3 = Color3.fromRGB(180, 180, 200)
	knob.BorderSizePixel = 0
	knob.Parent = box
	local kc = Instance.new("UICorner"); kc.CornerRadius = UDim.new(0.5, 0); kc.Parent = knob

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, -50, 1, 0)
	lbl.Position = UDim2.new(0, 44, 0, 0)
	lbl.BackgroundTransparency = 1
	lbl.Text = text
	lbl.Font = Enum.Font.Gotham
	lbl.TextSize = 13
	lbl.TextColor3 = TEXT
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Parent = row

	local info = TweenInfo.new(0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
	local function sync()
		local on = get()
		Tween:Create(box, info, {
			BackgroundColor3 = on and ACCENT or Color3.fromRGB(42, 42, 58),
		}):Play()
		Tween:Create(knob, info, {
			Position = UDim2.new(0, on and 16 or 2, 0.5, -7),
			BackgroundColor3 = on and Color3.new(1, 1, 1) or Color3.fromRGB(180, 180, 200),
		}):Play()
	end

	hoverRow(row)
	bind(row.MouseButton1Click, function()
		set(not get())
		sync()
		redrawAll()
	end)
	addSyncer(sync)
	sync()
end

local function makeSlider(parent, text, getFrac, setFrac, fillColor, fmt)
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, 0, 0, 34)
	row.BackgroundTransparency = 1
	row.Parent = parent

	local lbl = Instance.new("TextLabel")
	lbl.BackgroundTransparency = 1
	lbl.Size = UDim2.new(1, -40, 0, 14)
	lbl.Position = UDim2.new(0, 2, 0, 1)
	lbl.Text = text
	lbl.Font = Enum.Font.Gotham
	lbl.TextSize = 11
	lbl.TextColor3 = Color3.fromRGB(200, 200, 220)
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Parent = row

	local val = Instance.new("TextLabel")
	val.BackgroundTransparency = 1
	val.Size = UDim2.new(0, 34, 0, 14)
	val.Position = UDim2.new(1, -36, 0, 1)
	val.Text = "0"
	val.Font = Enum.Font.Gotham
	val.TextSize = 11
	val.TextColor3 = ACCENT
	val.TextXAlignment = Enum.TextXAlignment.Right
	val.Parent = row

	local tr = Instance.new("TextButton")
	tr.AutoButtonColor = false
	tr.Text = ""
	tr.BorderSizePixel = 0
	tr.BackgroundColor3 = Color3.fromRGB(36, 36, 50)
	tr.Size = UDim2.new(1, -4, 0, 5)
	tr.Position = UDim2.new(0, 2, 0, 22)
	tr.Parent = row
	local tc = Instance.new("UICorner"); tc.CornerRadius = UDim.new(0.5, 0); tc.Parent = tr

	local fill = Instance.new("Frame")
	fill.Size = UDim2.new(0, 0, 1, 0)
	fill.BackgroundColor3 = fillColor
	fill.BorderSizePixel = 0
	fill.Parent = tr
	local fc = Instance.new("UICorner"); fc.CornerRadius = UDim.new(0.5, 0); fc.Parent = fill

	local knob = Instance.new("Frame")
	knob.AnchorPoint = Vector2.new(0.5, 0.5)
	knob.Size = UDim2.new(0, 12, 0, 12)
	knob.Position = UDim2.new(0, 0, 0.5, 0)
	knob.BackgroundColor3 = Color3.new(1, 1, 1)
	knob.BorderSizePixel = 0
	knob.Parent = tr
	local kc = Instance.new("UICorner"); kc.CornerRadius = UDim.new(0.5, 0); kc.Parent = knob

	local function sync()
		local f = math.clamp(getFrac(), 0, 1)
		fill.Size = UDim2.new(f, 0, 1, 0)
		knob.Position = UDim2.new(f, 0, 0.5, 0)
		val.Text = fmt and fmt(f) or tostring(math.floor(f * 255 + 0.5))
	end

	local down = false
	local function apply(px)
		if not tr.Parent then return end
		local w = tr.AbsoluteSize.X
		if w <= 0 then return end
		setFrac(math.clamp((px - tr.AbsolutePosition.X) / w, 0, 1))
		sync()
	end

	bind(tr.InputBegan, function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 then
			down = true
			apply(i.Position.X)
			Tween:Create(knob, EASE_FAST, {Size = UDim2.new(0, 15, 0, 15)}):Play()
		end
	end)
	bind(UIS.InputChanged, function(i)
		if down and i.UserInputType == Enum.UserInputType.MouseMovement then
			apply(i.Position.X)
		end
	end)
	bind(UIS.InputEnded, function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 then
			if down then
				Tween:Create(knob, EASE_FAST, {Size = UDim2.new(0, 12, 0, 12)}):Play()
			end
			down = false
		end
	end)

	addSyncer(sync)
	sync()
end

local function makeColorSection(titleText, key)
	local block = Instance.new("Frame")
	block.Size = UDim2.new(1, 0, 0, 0)
	block.AutomaticSize = Enum.AutomaticSize.Y
	block.BackgroundTransparency = 1
	block.Parent = content

	local bl = Instance.new("UIListLayout")
	bl.SortOrder = Enum.SortOrder.LayoutOrder
	bl.Padding = UDim.new(0, 2)
	bl.Parent = block

	local bp = Instance.new("UIPadding")
	bp.PaddingLeft  = UDim.new(0, 6)
	bp.PaddingRight = UDim.new(0, 6)
	bp.PaddingTop   = UDim.new(0, 2)
	bp.Parent = block

	local head = Instance.new("Frame")
	head.Size = UDim2.new(1, 0, 0, 22)
	head.BackgroundTransparency = 1
	head.Parent = block

	local lbl = Instance.new("TextLabel")
	lbl.BackgroundTransparency = 1
	lbl.Size = UDim2.new(1, -44, 1, 0)
	lbl.Text = titleText
	lbl.Font = Enum.Font.GothamBold
	lbl.TextSize = 11
	lbl.TextColor3 = Color3.fromRGB(170, 170, 200)
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Parent = head

	local sw = Instance.new("Frame")
	sw.Size = UDim2.new(0, 34, 0, 14)
	sw.Position = UDim2.new(1, -34, 0.5, -7)
	sw.BorderSizePixel = 0
	sw.Parent = head
	local sc = Instance.new("UICorner"); sc.CornerRadius = UDim.new(0, 4); sc.Parent = sw

	local function updateSwatch()
		sw.BackgroundColor3 = CFG[key]
	end

	local names = {"R", "G", "B"}
	local cols  = {
		Color3.fromRGB(255, 96, 96),
		Color3.fromRGB(96, 240, 140),
		Color3.fromRGB(110, 160, 255),
	}

	for i = 1, 3 do
		makeSlider(block, names[i],
			function()
				local c = CFG[key]
				if i == 1 then return c.R elseif i == 2 then return c.G else return c.B end
			end,
			function(f)
				local c = CFG[key]
				if i == 1 then
					CFG[key] = Color3.new(f, c.G, c.B)
				elseif i == 2 then
					CFG[key] = Color3.new(c.R, f, c.B)
				else
					CFG[key] = Color3.new(c.R, c.G, f)
				end
				updateSwatch()
				redrawAll()
			end,
			cols[i]
		)
	end
	updateSwatch()
end

--==================== СЛЕЖКА (камера от 3-го лица) ====================

local spectateTarget
local listRows = {}
local spectateStatus, spectateStop, playerList
local savedMode, savedMinZoom, savedMaxZoom, savedCamType
local spectateConns = {}

local function applySpectateDistance()
	if not spectateTarget then return end
	local d = math.clamp(CFG.SpectateDistance, 6, 60)
	if LP.CameraMode ~= Enum.CameraMode.Classic then LP.CameraMode = Enum.CameraMode.Classic end
	if LP.CameraMinZoomDistance ~= d then LP.CameraMinZoomDistance = d end
	if LP.CameraMaxZoomDistance ~= d + 10 then LP.CameraMaxZoomDistance = d + 10 end
end

local function updateSpectateUI()
	if spectateStatus and spectateStatus.Parent then
		spectateStatus.Text = spectateTarget and ("Цель: " .. spectateTarget.Name) or "Цель не выбрана"
		spectateStatus.TextColor3 = spectateTarget and ACCENT2 or MUTED
	end
	if spectateStop and spectateStop.Parent then
		spectateStop.Visible = spectateTarget ~= nil
	end
	for p, row in pairs(listRows) do
		if row.Parent then
			local sel = (p == spectateTarget)
			row.BackgroundColor3 = sel and ACCENT or ROW
			row.TextColor3 = sel and Color3.new(1, 1, 1) or TEXT
		end
	end
end

local function targetHumanoid(plr)
	local char = plr and plr.Character
	return char and char:FindFirstChildOfClass("Humanoid") or nil
end

local function stopSpectate()
	if not spectateTarget then return end
	for _, c in ipairs(spectateConns) do pcall(function() c:Disconnect() end) end
	table.clear(spectateConns)
	spectateTarget = nil

	local cam = workspace.CurrentCamera
	if cam then
		cam.CameraSubject = targetHumanoid(LP)
		cam.CameraType = savedCamType or Enum.CameraType.Custom
	end
	if savedMode then LP.CameraMode = savedMode end
	if savedMinZoom then LP.CameraMinZoomDistance = savedMinZoom end
	if savedMaxZoom then LP.CameraMaxZoomDistance = savedMaxZoom end
	savedCamType = nil

	updateSpectateUI()
end

local function startSpectate(plr)
	if plr == LP or not plr.Parent then return end
	local hum = targetHumanoid(plr)
	if not hum then return end

	stopSpectate()

	savedMode     = LP.CameraMode
	savedMinZoom  = LP.CameraMinZoomDistance
	savedMaxZoom  = LP.CameraMaxZoomDistance
	savedCamType  = workspace.CurrentCamera and workspace.CurrentCamera.CameraType

	spectateTarget = plr

	-- принудительно 3-е лицо
	applySpectateDistance()

	local cam = workspace.CurrentCamera
	if cam then
		cam.CameraType = Enum.CameraType.Custom
		cam.CameraSubject = hum
	end

	table.insert(spectateConns, plr.CharacterAdded:Connect(function()
		task.wait(0.3)
		if spectateTarget == plr then
			local h = targetHumanoid(plr)
			if h and workspace.CurrentCamera then
				workspace.CurrentCamera.CameraSubject = h
			end
		end
	end))

	updateSpectateUI()
end

-- держим камеру на цели, даже если игра сбрасывает CameraSubject
local guardAcc = 0
bind(RS.RenderStepped, function(dt)
	if not spectateTarget then
		guardAcc = 0
		return
	end
	guardAcc = guardAcc + dt
	if guardAcc < 0.1 then return end
	guardAcc = 0
	if not CFG.ForceSpectate then return end

	local cam = workspace.CurrentCamera
	local h = targetHumanoid(spectateTarget)
	if not (cam and h) then return end
	if cam.CameraSubject ~= h or cam.CameraType ~= Enum.CameraType.Custom then
		cam.CameraType = Enum.CameraType.Custom
		cam.CameraSubject = h
	end
	applySpectateDistance()
end)

local function refreshPlayerList()
	if not playerList then return end
	-- чистим мёртвые соединения от прошлых списков
	for i = #conns, 1, -1 do
		if not conns[i].Connected then table.remove(conns, i) end
	end
	for _, child in ipairs(playerList:GetChildren()) do
		if child:IsA("TextButton") then child:Destroy() end
	end
	listRows = {}

	local list = {}
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= LP then table.insert(list, p) end
	end
	table.sort(list, function(a, b) return a.Name:lower() < b.Name:lower() end)

	for _, p in ipairs(list) do
		local row = Instance.new("TextButton")
		row.AutoButtonColor = false
		row.Text = p.Name
		row.Font = Enum.Font.Gotham
		row.TextSize = 12
		row.TextXAlignment = Enum.TextXAlignment.Left
		row.TextTruncate = Enum.TextTruncate.AtEnd
		row.Size = UDim2.new(1, -2, 0, 24)
		row.BackgroundColor3 = ROW
		row.BorderSizePixel = 0
		row.TextColor3 = TEXT
		row.Parent = playerList
		local rc = Instance.new("UICorner"); rc.CornerRadius = UDim.new(0, 6); rc.Parent = row
		local rp = Instance.new("UIPadding"); rp.PaddingLeft = UDim.new(0, 8); rp.Parent = row

		bind(row.MouseEnter, function()
			if spectateTarget ~= p then
				Tween:Create(row, EASE_FAST, {BackgroundColor3 = ROW_HOVER}):Play()
			end
		end)
		bind(row.MouseLeave, function()
			if spectateTarget ~= p then
				Tween:Create(row, EASE_FAST, {BackgroundColor3 = ROW}):Play()
			end
		end)
		bind(row.MouseButton1Click, function()
			if spectateTarget == p then
				stopSpectate()
			else
				startSpectate(p)
			end
			updateSpectateUI()
		end)

		listRows[p] = row
	end

	updateSpectateUI()
end

bind(Players.PlayerRemoving, function(p)
	if p == spectateTarget then stopSpectate() end
	refreshPlayerList()
end)
bind(Players.PlayerAdded, function() refreshPlayerList() end)
bind(LP.CharacterAdded, function()
	if spectateTarget then
		task.wait(0.4)
		local h = targetHumanoid(spectateTarget)
		if h and workspace.CurrentCamera then
			workspace.CurrentCamera.CameraSubject = h
		end
	end
end)

-- ── перетаскивание с инерцией ──
local menuHidden = false
local dragging, dragStart, startPos, velocity, lastPos, lastTime

local function overMin(p)
	local a, s = minBtn.AbsolutePosition, minBtn.AbsoluteSize
	return p.X >= a.X and p.X <= a.X + s.X and p.Y >= a.Y and p.Y <= a.Y + s.Y
end

local function overClose(p)
	local a, s = closeBtn.AbsolutePosition, closeBtn.AbsoluteSize
	return p.X >= a.X and p.X <= a.X + s.X and p.Y >= a.Y and p.Y <= a.Y + s.Y
end

bind(header.InputBegan, function(i)
	if i.UserInputType == Enum.UserInputType.MouseButton1 and not overMin(i.Position) and not overClose(i.Position) then
		dragging = true
		dragStart = i.Position
		startPos = main.Position
		velocity = Vector2.new(0, 0)
		lastPos = i.Position
		lastTime = tick()
	end
end)

bind(UIS.InputChanged, function(i)
	if dragging and i.UserInputType == Enum.UserInputType.MouseMovement then
		local now = tick()
		local dt = math.max(now - lastTime, 1/120)
		local delta = i.Position - lastPos
		velocity = delta / dt
		lastPos = i.Position
		lastTime = now

		local d = i.Position - dragStart
		main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
	end
end)

bind(UIS.InputEnded, function(i)
	if i.UserInputType == Enum.UserInputType.MouseButton1 and dragging then
		dragging = false
		local v = velocity
		local pos = main.Position
		local startX, startY = pos.X.Offset, pos.Y.Offset
		local t, dur = 0, 0.35
		task.spawn(function()
			while t < dur and running and not menuHidden do
				local dt = task.wait()
				t = t + dt
				local k = 1 - t / dur
				local ease = k * k
				main.Position = UDim2.new(0, startX + v.X * (dur * 0.12) * ease, 0, startY + v.Y * (dur * 0.12) * ease)
			end
		end)
	end
end)

bind(minBtn.MouseEnter, function()
	Tween:Create(minBtn, EASE_FAST, {BackgroundColor3 = ACCENT}):Play()
end)
bind(minBtn.MouseLeave, function()
	Tween:Create(minBtn, EASE_FAST, {BackgroundColor3 = Color3.fromRGB(30, 30, 42)}):Play()
end)

-- ── элементы ──
makeSection("НАСТРОЙКИ")
makeToggle("ESP включён",                function() return CFG.Enabled end,      function(v) CFG.Enabled = v end)
makeToggle("Цвет из команды",            function() return CFG.UseTeamColor end, function(v) CFG.UseTeamColor = v end)
makeToggle("Подсвечивать свою команду",  function() return CFG.ShowAllies end,   function(v) CFG.ShowAllies = v end)
makeToggle("Подсвечивать чужую команду", function() return CFG.ShowEnemies end,  function(v) CFG.ShowEnemies = v end)
makeToggle("Подсвечивать себя",          function() return CFG.ShowSelf end,     function(v) CFG.ShowSelf = v end)

makeSection("СЛЕЖКА · 3-Е ЛИЦО")

local stRow = Instance.new("Frame")
stRow.Size = UDim2.new(1, 0, 0, 26)
stRow.BackgroundTransparency = 1
stRow.Parent = content

spectateStatus = Instance.new("TextLabel")
spectateStatus.BackgroundTransparency = 1
spectateStatus.Size = UDim2.new(1, -62, 1, 0)
spectateStatus.Position = UDim2.new(0, 4, 0, 0)
spectateStatus.Text = "Цель не выбрана"
spectateStatus.Font = Enum.Font.Gotham
spectateStatus.TextSize = 12
spectateStatus.TextColor3 = MUTED
spectateStatus.TextXAlignment = Enum.TextXAlignment.Left
spectateStatus.TextTruncate = Enum.TextTruncate.AtEnd
spectateStatus.Parent = stRow

spectateStop = Instance.new("TextButton")
spectateStop.AutoButtonColor = false
spectateStop.Size = UDim2.new(0, 52, 0, 20)
spectateStop.Position = UDim2.new(1, -56, 0.5, -10)
spectateStop.BackgroundColor3 = Color3.fromRGB(48, 28, 56)
spectateStop.BorderSizePixel = 0
spectateStop.Text = "Стоп"
spectateStop.Font = Enum.Font.GothamBold
spectateStop.TextSize = 11
spectateStop.TextColor3 = ACCENT2
spectateStop.Visible = false
spectateStop.Parent = stRow
local ssc = Instance.new("UICorner"); ssc.CornerRadius = UDim.new(0, 6); ssc.Parent = spectateStop
bind(spectateStop.MouseButton1Click, function() stopSpectate() end)

playerList = Instance.new("ScrollingFrame")
playerList.BackgroundTransparency = 1
playerList.BorderSizePixel = 0
playerList.Size = UDim2.new(1, 0, 0, 116)
playerList.ScrollBarThickness = 3
playerList.ScrollBarImageColor3 = ACCENT
playerList.ScrollingDirection = Enum.ScrollingDirection.Y
playerList.CanvasSize = UDim2.new(0, 0, 0, 0)
playerList.AutomaticCanvasSize = Enum.AutomaticSize.Y
playerList.Parent = content

local plLayout = Instance.new("UIListLayout")
plLayout.SortOrder = Enum.SortOrder.LayoutOrder
plLayout.Padding = UDim.new(0, 2)
plLayout.Parent = playerList

local plPad = Instance.new("UIPadding")
plPad.PaddingLeft  = UDim.new(0, 1)
plPad.PaddingRight = UDim.new(0, 1)
plPad.Parent = playerList

refreshPlayerList()

makeSlider(content, "Дистанция камеры",
	function() return (CFG.SpectateDistance - 6) / 54 end,
	function(f)
		CFG.SpectateDistance = math.floor(6 + f * 54 + 0.5)
		applySpectateDistance()
	end,
	ACCENT,
	function(f) return tostring(math.floor(6 + f * 54 + 0.5)) end
)
makeToggle("Жёсткая привязка камеры", function() return CFG.ForceSpectate end, function(v) CFG.ForceSpectate = v end)

makeSection("ЦВЕТА")
makeColorSection("Своя команда", "AllyColor")
makeColorSection("Чужая команда", "EnemyColor")

addSyncer(function()
	Tween:Create(dot, EASE_FAST, {
		BackgroundColor3 = CFG.Enabled and ACCENT or Color3.fromRGB(90, 90, 110),
	}):Play()
end)

-- ── Uninject ──
makeSection("СЕРВИС")

local unBtn = Instance.new("TextButton")
unBtn.AutoButtonColor = false
unBtn.Size = UDim2.new(1, 0, 0, 32)
unBtn.BackgroundColor3 = Color3.fromRGB(56, 28, 40)
unBtn.BorderSizePixel = 0
unBtn.Text = "Uninject"
unBtn.Font = Enum.Font.GothamBold
unBtn.TextSize = 13
unBtn.TextColor3 = Color3.fromRGB(255, 130, 152)
unBtn.Parent = content
local uc = Instance.new("UICorner"); uc.CornerRadius = UDim.new(0, 7); uc.Parent = unBtn

local confirmUntil = 0
bind(unBtn.MouseButton1Click, function()
	if tick() < confirmUntil then
		local destroy = getgenv().ESP_Destroy
		if destroy then destroy() end
		return
	end
	confirmUntil = tick() + 2.5
	unBtn.Text = "Нажми ещё раз для Uninject"
	unBtn.TextSize = 11
	task.delay(2.5, function()
		if unBtn.Parent and tick() >= confirmUntil then
			unBtn.Text = "Uninject"
			unBtn.TextSize = 13
		end
	end)
end)

local hideHint = Instance.new("TextLabel")
hideHint.BackgroundTransparency = 1
hideHint.Size = UDim2.new(1, 0, 0, 16)
hideHint.Font = Enum.Font.Gotham
hideHint.TextSize = 10
hideHint.TextColor3 = MUTED
hideHint.Text = "Home — скрыть/показать меню"
hideHint.TextXAlignment = Enum.TextXAlignment.Left
hideHint.Parent = content

-- ── плавное сворачивание / разворачивание ──
local expandedH
local isCollapsed = false
local collapseTween

local function setCollapsed(state)
	if isCollapsed == state or not expandedH then return end
	isCollapsed = state
	if collapseTween then collapseTween:Cancel() end

	if state then
		body.Visible = false
		collapseTween = Tween:Create(main, EASE, {Size = UDim2.new(0, WIDTH, 0, HEADER_H)})
		collapseTween:Play()
	else
		collapseTween = Tween:Create(main, EASE, {Size = UDim2.new(0, WIDTH, 0, expandedH)})
		collapseTween:Play()
		task.delay(0.36, function()
			if not isCollapsed and not menuHidden and body.Parent then body.Visible = true end
		end)
	end

	Tween:Create(arrow, EASE, {Rotation = state and -90 or 0}):Play()
end

bind(minBtn.MouseButton1Click, function() setCollapsed(not isCollapsed) end)

--==================== КРЕСТИК → ДОК У ПРАВОГО КРАЯ ====================

local DOCK_R    = 40   -- радиус кружка «ESP» (видна левая половина у края)
local DOCK_LINE = 3    -- толщина линии у самого края экрана
local DOCK_MIN  = 34   -- размер окна в конце сворачивания
local DOCK_PAD  = 8    -- отступ при перетаскивании вдоль края

local dockY = 140      -- центр кружка по вертикали (перетаскивается курсором)
local dockDragging, dockStartY, dockStartInputY, dockDragMoved
local dockCloseTween, dockOpenTween, knobTween, lineTweenA, lineTweenB
local restorePos = UDim2.new(0, 60, 0, 100)

local function viewportSize()
	local cam = workspace.CurrentCamera
	return (cam and cam.ViewportSize) or Vector2.new(1280, 720)
end

local function clampDockY(y)
	local vs = viewportSize()
	return math.clamp(math.floor(y), DOCK_R + DOCK_PAD, math.max(DOCK_R + DOCK_PAD, vs.Y - DOCK_R - DOCK_PAD))
end

local function clampMenuPos(pos, h)
	local vs = viewportSize()
	local x = math.clamp(math.floor(pos.X.Offset), 8, math.max(8, vs.X - WIDTH - 8))
	local y = math.clamp(math.floor(pos.Y.Offset), 8, math.max(8, vs.Y - h - 8))
	return UDim2.new(0, x, 0, y)
end

-- точка, куда «всасывается» окно (центр видимой половины кружка)
local function foldedPosition()
	local vs = viewportSize()
	local cx, cy = vs.X - DOCK_R * 0.5, clampDockY(dockY)
	return UDim2.new(0, math.floor(cx - DOCK_MIN / 2), 0, math.floor(cy - DOCK_MIN / 2))
end

-- ── док: правый край экрана (полоса шириной DOCK_R, во всю высоту) ──
local dockRoot = Instance.new("Frame")
dockRoot.Name = "Dock"
dockRoot.AnchorPoint = Vector2.new(1, 0)
dockRoot.Position = UDim2.new(1, 0, 0, 0)
dockRoot.Size = UDim2.new(0, DOCK_R, 1, 0)
dockRoot.BackgroundTransparency = 1
dockRoot.BorderSizePixel = 0
dockRoot.Visible = false
dockRoot.Parent = gui

-- тонкая линия у самого правого края: от кружка вниз до конца экрана
local dockLineGlow = Instance.new("Frame")
dockLineGlow.Name = "LineGlow"
dockLineGlow.Position = UDim2.new(1, -(DOCK_LINE + 3), 0, dockY)
dockLineGlow.Size = UDim2.new(0, DOCK_LINE + 6, 1, -dockY)
dockLineGlow.BackgroundColor3 = Color3.fromRGB(94, 48, 255)
dockLineGlow.BackgroundTransparency = 0.78
dockLineGlow.BorderSizePixel = 0
dockLineGlow.ZIndex = 1
dockLineGlow.Parent = dockRoot
local dlgc = Instance.new("UICorner"); dlgc.CornerRadius = UDim.new(1, 0); dlgc.Parent = dockLineGlow
local dlgg = Instance.new("UIGradient")
dlgg.Rotation = 90
dlgg.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(94, 48, 255)),
	ColorSequenceKeypoint.new(0.6, Color3.fromRGB(140, 54, 242)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(190, 70, 255)),
})
dlgg.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0.2),
	NumberSequenceKeypoint.new(0.75, 0.5),
	NumberSequenceKeypoint.new(1, 1),
})
dlgg.Parent = dockLineGlow

local dockLine = Instance.new("Frame")
dockLine.Name = "Line"
dockLine.Position = UDim2.new(1, -DOCK_LINE, 0, dockY)
dockLine.Size = UDim2.new(0, DOCK_LINE, 1, -dockY)
dockLine.BackgroundColor3 = Color3.fromRGB(94, 48, 255)
dockLine.BorderSizePixel = 0
dockLine.ZIndex = 2
dockLine.Parent = dockRoot
local dlc = Instance.new("UICorner"); dlc.CornerRadius = UDim.new(1, 0); dlc.Parent = dockLine
local dlg = Instance.new("UIGradient")
dlg.Rotation = 90
dlg.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(94, 48, 255)),
	ColorSequenceKeypoint.new(0.55, Color3.fromRGB(130, 52, 240)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(190, 70, 255)),
})
dlg.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0),
	NumberSequenceKeypoint.new(0.7, 0.1),
	NumberSequenceKeypoint.new(0.9, 0.55),
	NumberSequenceKeypoint.new(1, 1),
})
dlg.Parent = dockLine

-- чёрный кружок (центр на правом краю экрана → видна левая половина)
local knob = Instance.new("Frame")
knob.Name = "Knob"
knob.AnchorPoint = Vector2.new(0.5, 0.5)
knob.Position = UDim2.new(1, 0, 0, dockY)
knob.Size = UDim2.new(0, DOCK_R * 2, 0, DOCK_R * 2)
knob.BackgroundColor3 = Color3.fromRGB(3, 2, 6)
knob.BorderSizePixel = 0
knob.ZIndex = 5
knob.Parent = dockRoot
local kc = Instance.new("UICorner"); kc.CornerRadius = UDim.new(0.5, 0); kc.Parent = knob

local knobStroke = Instance.new("UIStroke")
knobStroke.Color = Color3.fromRGB(120, 80, 255)
knobStroke.Thickness = 1.2
knobStroke.Transparency = 0.55
knobStroke.Parent = knob

local knobScale = Instance.new("UIScale")
knobScale.Scale = 1
knobScale.Parent = knob

-- надпись «ESP» по центру видимой половины кружка
local espLabel = Instance.new("TextLabel")
espLabel.BackgroundTransparency = 1
espLabel.AnchorPoint = Vector2.new(0.5, 0.5)
espLabel.Position = UDim2.new(0.25, 0, 0.5, 0)
espLabel.Size = UDim2.new(0, DOCK_R, 0, DOCK_R)
espLabel.Text = "ESP"
espLabel.Font = Enum.Font.GothamBold
espLabel.TextSize = 11
espLabel.TextColor3 = Color3.new(1, 1, 1)
espLabel.ZIndex = 6
espLabel.Parent = knob

-- пересчёт позиций при перетаскивании
local function updateDockLayout()
	dockY = clampDockY(dockY)
	knob.Position = UDim2.new(1, 0, 0, dockY)
	dockLine.Position = UDim2.new(1, -DOCK_LINE, 0, dockY)
	dockLine.Size = UDim2.new(0, DOCK_LINE, 1, -dockY)
	dockLineGlow.Position = UDim2.new(1, -(DOCK_LINE + 3), 0, dockY)
	dockLineGlow.Size = UDim2.new(0, DOCK_LINE + 6, 1, -dockY)
end

-- ── анимации дока ──
local function showDock()
	if not dockRoot or not dockRoot.Parent then return end
	if knobTween then knobTween:Cancel() end
	if lineTweenA then lineTweenA:Cancel() end
	if lineTweenB then lineTweenB:Cancel() end

	dockRoot.Visible = true
	updateDockLayout()
	knobScale.Scale = 0.3
	dockLine.Size = UDim2.new(0, DOCK_LINE, 0, 0)
	dockLineGlow.Size = UDim2.new(0, DOCK_LINE + 6, 0, 0)

	knobTween = Tween:Create(knobScale, TweenInfo.new(0.38, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1})
	knobTween:Play()

	local li = TweenInfo.new(0.45, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, 0, false, 0.06)
	lineTweenA = Tween:Create(dockLine, li, {Size = UDim2.new(0, DOCK_LINE, 1, -dockY)})
	lineTweenB = Tween:Create(dockLineGlow, li, {Size = UDim2.new(0, DOCK_LINE + 6, 1, -dockY)})
	lineTweenA:Play()
	lineTweenB:Play()
end

local function hideDock()
	if not dockRoot or not dockRoot.Visible then return end
	if knobTween then knobTween:Cancel() end
	if lineTweenA then lineTweenA:Cancel() end
	if lineTweenB then lineTweenB:Cancel() end

	dockDragging = false
	knobTween = Tween:Create(knobScale, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {Scale = 0.25})
	knobTween:Play()
	local li = TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	lineTweenA = Tween:Create(dockLine, li, {Size = UDim2.new(0, DOCK_LINE, 0, 0)})
	lineTweenB = Tween:Create(dockLineGlow, li, {Size = UDim2.new(0, DOCK_LINE + 6, 0, 0)})
	lineTweenA:Play()
	lineTweenB:Play()

	task.delay(0.2, function()
		if dockRoot and dockRoot.Parent and not menuHidden then dockRoot.Visible = false end
	end)
end

local function collapseToDock()
	if menuHidden then return end
	menuHidden = true
	dragging = false
	dockDragging = false
	if collapseTween then collapseTween:Cancel() end
	if dockCloseTween then dockCloseTween:Cancel() end
	if dockOpenTween then dockOpenTween:Cancel() end

	dockY = clampDockY(dockY)
	local curH = isCollapsed and HEADER_H or (expandedH or (HEADER_H + 120))
	restorePos = clampMenuPos(main.Position, curH)

	-- контент прячем сразу, чтобы интерфейс не вылезал поверх анимации
	body.Visible = false
	header.Visible = false
	stroke.Color = ACCENT
	stroke.Transparency = 0.15
	stroke.Thickness = 1.3

	-- карточка «приподнимается» с лёгким наклоном, затем улетает в док
	dockCloseTween = Tween:Create(main, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = UDim2.new(0, math.floor(WIDTH * 0.92), 0, math.floor(curH * 0.88)),
		Rotation = -5,
	})
	dockCloseTween:Play()

	task.delay(0.14, function()
		if not menuHidden or not main.Parent then return end
		if dockCloseTween then dockCloseTween:Cancel() end
		dockCloseTween = Tween:Create(main, TweenInfo.new(0.34, Enum.EasingStyle.Quint, Enum.EasingDirection.InOut), {
			Size = UDim2.new(0, DOCK_MIN, 0, DOCK_MIN),
			Position = foldedPosition(),
			Rotation = -12,
		})
		dockCloseTween:Play()
	end)

	task.delay(0.49, function()
		if not menuHidden or not main.Parent then return end
		main.Visible = false
		main.Rotation = 0
		showDock()
	end)
end

local function expandFromDock()
	if not menuHidden then return end
	menuHidden = false
	dockDragging = false
	hideDock()

	local h = isCollapsed and HEADER_H or (expandedH or (HEADER_H + 120))
	if dockCloseTween then dockCloseTween:Cancel() end
	if dockOpenTween then dockOpenTween:Cancel() end

	-- во время разворота контент скрыт: карточка разворачивается «пустой»
	header.Visible = false
	body.Visible = false
	main.Size = UDim2.new(0, DOCK_MIN, 0, DOCK_MIN)
	main.Position = foldedPosition()
	main.Rotation = 12
	main.Visible = true
	dockOpenTween = Tween:Create(main, TweenInfo.new(0.44, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
		Size = UDim2.new(0, WIDTH, 0, h),
		Position = clampMenuPos(restorePos, h),
		Rotation = 0,
	})
	dockOpenTween:Play()

	task.delay(0.44, function()
		if menuHidden or not main.Parent or not main.Visible then return end
		header.Visible = true
		if not isCollapsed then body.Visible = true end
	end)
end

-- ── ввод: крестик, перетаскивание дока вдоль края, клик для разворота ──
bind(closeBtn.MouseButton1Click, collapseToDock)

local function knobHover(on)
	Tween:Create(knobScale, EASE_FAST, {Scale = on and 1.07 or 1}):Play()
	Tween:Create(knobStroke, EASE_FAST, {Transparency = on and 0.15 or 0.55}):Play()
end
bind(knob.MouseEnter, function()
	if not dockDragging then knobHover(true) end
end)
bind(knob.MouseLeave, function() knobHover(false) end)

bind(knob.InputBegan, function(i)
	if dockRoot.Visible and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) then
		dockDragging = true
		dockStartY = dockY
		dockStartInputY = i.Position.Y
		dockDragMoved = 0
		if knobTween then knobTween:Cancel() end
		if lineTweenA then lineTweenA:Cancel() end
		if lineTweenB then lineTweenB:Cancel() end
	end
end)

bind(UIS.InputChanged, function(i)
	if dockDragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
		local dy = i.Position.Y - dockStartInputY
		dockDragMoved = math.max(dockDragMoved, math.abs(dy))
		dockY = clampDockY(dockStartY + dy)
		updateDockLayout()
	end
end)

bind(UIS.InputEnded, function(i)
	if dockDragging and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) then
		dockDragging = false
		if dockDragMoved < 6 then expandFromDock() end
	end
end)

--==================== HOVER: ПРОЯВЛЯЮЩАЯСЯ ОБВОДКА ====================
-- Никаких сдвигов/наклонов/масштаба main. При наведении курсора (и при
-- перетаскивании) плавно проявляется и слегка утолщается обводка окна.

local STROKE_BASE_C, STROKE_BASE_T, STROKE_BASE_TH = Color3.fromRGB(60, 60, 82), 0.35, 1
local STROKE_HOT_C,  STROKE_HOT_T,  STROKE_HOT_TH  = Color3.fromRGB(176, 150, 255), 0.10, 1.45
local STROKE_DRAG_C, STROKE_DRAG_T, STROKE_DRAG_TH = ACCENT, 0.2, 1.35

local hStrokeC, hStrokeT, hStrokeTh = STROKE_BASE_C, STROKE_BASE_T, STROKE_BASE_TH
local hoverMouse

local function setMainStroke(c, t, th)
	if stroke.Color ~= c then stroke.Color = c end
	if stroke.Transparency ~= t then stroke.Transparency = t end
	if stroke.Thickness ~= th then stroke.Thickness = th end
end

bind(UIS.InputChanged, function(i)
	if i.UserInputType == Enum.UserInputType.MouseMovement then
		hoverMouse = i.Position
	end
end)

bind(RS.RenderStepped, function(dt)
	if not main.Parent then return end
	if menuHidden or not main.Visible then
		hStrokeC, hStrokeT, hStrokeTh = ACCENT, 0.15, 1.3
		setMainStroke(hStrokeC, hStrokeT, hStrokeTh)
		return
	end

	local tC, tT, tTh = STROKE_BASE_C, STROKE_BASE_T, STROKE_BASE_TH
	local ready = expandedH and header.Visible and main.BackgroundTransparency <= 0.02
		and not (dockOpenTween and dockOpenTween.PlaybackState == Enum.PlaybackState.Playing)

	if dragging then
		tC, tT, tTh = STROKE_DRAG_C, STROKE_DRAG_T, STROKE_DRAG_TH
	elseif ready and hoverMouse then
		local a, s = main.AbsolutePosition, main.AbsoluteSize
		if s.X > 1 and s.Y > 1
			and hoverMouse.X >= a.X and hoverMouse.X <= a.X + s.X
			and hoverMouse.Y >= a.Y and hoverMouse.Y <= a.Y + s.Y then
			tC, tT, tTh = STROKE_HOT_C, STROKE_HOT_T, STROKE_HOT_TH
		end
	end

	local k = 1 - math.exp(-dt * 14)
	hStrokeT = hStrokeT + (tT - hStrokeT) * k
	hStrokeTh = hStrokeTh + (tTh - hStrokeTh) * k
	hStrokeC = hStrokeC:Lerp(tC, k)
	if math.abs(hStrokeT - tT) < 0.002 then hStrokeT = tT end
	if math.abs(hStrokeTh - tTh) < 0.004 then hStrokeTh = tTh end
	if math.abs(hStrokeC.R - tC.R) + math.abs(hStrokeC.G - tC.G) + math.abs(hStrokeC.B - tC.B) < 0.004 then
		hStrokeC = tC
	end
	setMainStroke(hStrokeC, hStrokeT, hStrokeTh)
end)

-- фиксируем высоту после расчёта контента
task.spawn(function()
	local contentH = 0
	for _ = 1, 10 do
		task.wait()
		contentH = content.AbsoluteSize.Y
		if contentH > 100 then break end
	end

	local bodyH = math.min(contentH, MAX_BODY)
	body.Size = UDim2.new(1, 0, 0, bodyH)
	expandedH = HEADER_H + bodyH

	main.AutomaticSize = Enum.AutomaticSize.None
	main.Size = UDim2.new(0, WIDTH, 0, expandedH)

	-- плавное появление
	main.Position = UDim2.new(0, 60, 0, 116)
	Tween:Create(main, TweenInfo.new(0.45, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
		BackgroundTransparency = 0,
		Position = UDim2.new(0, 60, 0, 100),
	}):Play()
end)

-- ── клавиша ──
bind(UIS.InputBegan, function(input, processed)
	if processed then return end
	if input.KeyCode == CFG.Key then
		CFG.Enabled = not CFG.Enabled
		syncAll()
		redrawAll()
	end
end)

-- ── «стирание» GUI волной с частицами (Uninject и скрытие по клавише) ──
-- opts: dur — длительность, rate — частиц в секунду, reverse — проявление.
local function playWipe(g, target, opts)
	opts = opts or {}
	local dur = opts.dur or 0.55
	local rate = opts.rate or 200
	local reverse = opts.reverse == true

	local origPos = target.Position

	-- опорный full-screen кадр: координаты внутри gui
	local ref = Instance.new("Frame")
	ref.Size = UDim2.new(1, 0, 1, 0)
	ref.Position = UDim2.new(0, 0, 0, 0)
	ref.BackgroundTransparency = 1
	ref.BorderSizePixel = 0
	ref.Parent = g
	local origin = ref.AbsolutePosition
	local guiW, guiH = ref.AbsoluteSize.X, ref.AbsoluteSize.Y
	ref:Destroy()

	local a, s = target.AbsolutePosition, target.AbsoluteSize
	local cardX, cardY = a.X - origin.X, a.Y - origin.Y
	local cardW, cardH = s.X, s.Y
	if cardW <= 1 or cardH <= 1 then error("bad target") end

	local PADW = 14
	local startX = math.max(0, cardX - PADW)
	local endX = math.min(guiW, cardX + cardW + PADW)
	local sweep = endX - startX
	if sweep <= 1 then error("bad bounds") end

	-- маска, которая «съедает» контент слева направо
	local clipFrame = Instance.new("Frame")
	clipFrame.Name = "WipeClip"
	clipFrame.BackgroundTransparency = 1
	clipFrame.BorderSizePixel = 0
	clipFrame.ClipsDescendants = true
	clipFrame.ZIndex = 2
	clipFrame.Parent = g

	local function placeTarget(clipX, clipW)
		local compX = origPos.X.Offset + origPos.X.Scale * (guiW - clipW) - clipX
		target.Position = UDim2.new(origPos.X.Scale, compX, origPos.Y.Scale, origPos.Y.Offset)
	end

	if reverse then
		clipFrame.Position = UDim2.new(0, startX, 0, 0)
		clipFrame.Size = UDim2.new(0, 0, 1, 0)
		placeTarget(startX, 0)
	else
		clipFrame.Position = UDim2.new(0, startX, 0, 0)
		clipFrame.Size = UDim2.new(1, -startX, 1, 0)
		placeTarget(startX, guiW - startX)
	end
	target.Parent = clipFrame

	-- светящаяся линия-фронт
	local edgeY = math.max(0, cardY - PADW)
	local edgeH = math.max(1, math.min(guiH - edgeY, cardH + PADW * 2))

	local edgeGlow = Instance.new("Frame")
	edgeGlow.Name = "WipeGlow"
	edgeGlow.BackgroundColor3 = ACCENT
	edgeGlow.BackgroundTransparency = 0.82
	edgeGlow.BorderSizePixel = 0
	edgeGlow.ZIndex = 9
	edgeGlow.Size = UDim2.new(0, 20, 0, edgeH)
	edgeGlow.Position = UDim2.new(0, startX - 10, 0, edgeY)
	edgeGlow.Parent = g
	local gg = Instance.new("UIGradient")
	gg.Rotation = 90
	gg.Color = ColorSequence.new(ACCENT, ACCENT2)
	gg.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.2, 0),
		NumberSequenceKeypoint.new(0.8, 0),
		NumberSequenceKeypoint.new(1, 1),
	})
	gg.Parent = edgeGlow

	local edge = Instance.new("Frame")
	edge.Name = "WipeEdge"
	edge.BackgroundColor3 = Color3.fromRGB(205, 185, 255)
	edge.BackgroundTransparency = 0.08
	edge.BorderSizePixel = 0
	edge.ZIndex = 10
	edge.Size = UDim2.new(0, 2, 0, edgeH)
	edge.Position = UDim2.new(0, startX - 1, 0, edgeY)
	edge.Parent = g
	local eg = Instance.new("UIGradient")
	eg.Rotation = 90
	eg.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, ACCENT2),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(205, 185, 255)),
		ColorSequenceKeypoint.new(1, ACCENT),
	})
	eg.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.12, 0),
		NumberSequenceKeypoint.new(0.88, 0),
		NumberSequenceKeypoint.new(1, 1),
	})
	eg.Parent = edge

	-- частицы, в которые «рассыпается» меню
	local rand = Random.new()
	local P_COLORS = {
		Color3.fromRGB(138, 92, 255),
		Color3.fromRGB(255, 92, 178),
		Color3.fromRGB(205, 185, 255),
		Color3.fromRGB(255, 255, 255),
	}
	local parts = {}

	local function updateParts(step)
		for i = #parts, 1, -1 do
			local p = parts[i]
			p.life = p.life + step
			local k = p.life / p.maxLife
			if k >= 1 then
				p.obj:Destroy()
				parts[i] = parts[#parts]
				parts[#parts] = nil
			else
				p.x = p.x + p.vx * step
				p.y = p.y + p.vy * step
				p.vy = p.vy + 90 * step
				p.vx = p.vx * (1 - 1.1 * step)
				p.obj.Position = UDim2.new(0, p.x, 0, p.y)
				p.obj.Rotation = p.obj.Rotation + p.rot * step
				p.obj.BackgroundTransparency = math.min(1, k * k)
				local sz = p.size * (1 - 0.65 * k)
				p.obj.Size = UDim2.new(0, sz, 0, sz)
			end
		end
	end

	local function spawnParticle(fx, fy, dir)
		local sz = rand:NextNumber(2, 5.5)
		local f = Instance.new("Frame")
		f.BackgroundColor3 = P_COLORS[rand:NextInteger(1, #P_COLORS)]
		f.BackgroundTransparency = 0
		f.BorderSizePixel = 0
		f.Size = UDim2.new(0, sz, 0, sz)
		f.Position = UDim2.new(0, fx, 0, fy)
		f.Rotation = rand:NextNumber(0, 90)
		f.ZIndex = 11
		local cr = Instance.new("UICorner")
		cr.CornerRadius = UDim.new(0.35, 0)
		cr.Parent = f
		f.Parent = g
		parts[#parts + 1] = {
			obj = f,
			x = fx,
			y = fy,
			vx = dir * rand:NextNumber(10, 90) + rand:NextNumber(-25, 25),
			vy = rand:NextNumber(-60, 40),
			life = 0,
			maxLife = rand:NextNumber(0.3, 0.65),
			size = sz,
			rot = rand:NextNumber(-260, 260),
		}
	end

	local elapsed = 0
	local spawnAcc = 0
	while elapsed < dur do
		local step = math.clamp(RS.RenderStepped:Wait(), 0, 0.05)
		elapsed = elapsed + step
		local t = math.clamp(elapsed / dur, 0, 1)
		local e = t * t * (3 - 2 * t) -- smoothstep

		local frontX, dir
		if reverse then
			local clipW = sweep * e
			clipFrame.Position = UDim2.new(0, startX, 0, 0)
			clipFrame.Size = UDim2.new(0, clipW, 1, 0)
			placeTarget(startX, clipW)
			frontX, dir = startX + clipW, 1
		else
			local clipX = startX + sweep * e
			clipFrame.Position = UDim2.new(0, clipX, 0, 0)
			clipFrame.Size = UDim2.new(1, -clipX, 1, 0)
			placeTarget(clipX, guiW - clipX)
			frontX, dir = clipX, -1
		end

		edge.Position = UDim2.new(0, frontX - 1, 0, edgeY)
		edgeGlow.Position = UDim2.new(0, frontX - 10, 0, edgeY)

		local lineFade = 1
		if t < 0.12 then
			lineFade = t / 0.12
		elseif t > 0.86 then
			lineFade = (1 - t) / 0.14
		end
		edge.BackgroundTransparency = 0.08 + (1 - lineFade) * 0.92
		edgeGlow.BackgroundTransparency = 0.82 + (1 - lineFade) * 0.18

		-- «рассыпание»: частицы по всей площади карточки у фронта
		spawnAcc = spawnAcc + step * rate
		while spawnAcc >= 1 do
			spawnAcc = spawnAcc - 1
			local fx = frontX + dir * rand:NextNumber(0, 52)
			local fy = cardY + rand:NextNumber(0, 1) * cardH
			spawnParticle(fx, fy, dir)
		end
		updateParts(step)
	end

	edge:Destroy()
	edgeGlow:Destroy()

	-- даём пыли догореть, пока карточка ещё под маской
	local tail = 0.5
	while tail > 0 and #parts > 0 do
		local step = math.clamp(RS.RenderStepped:Wait(), 0, 0.05)
		tail = tail - step
		updateParts(step)
	end
	for _, p in ipairs(parts) do
		p.obj:Destroy()
	end

	target.Parent = g
	target.Position = origPos
	clipFrame:Destroy()
end

-- ── стирание меню при Uninject ──
local function wipeOutGui(g)
	if not main or not main.Parent then error("no main") end
	if dockRoot then
		pcall(function() dockRoot.Visible = false end)
	end
	playWipe(g, main, {dur = 0.6, rate = 260})
end

-- ── плавное «стирание» GUI при Uninject (запасной вариант) ──
local function fadeOutGui(g)
	local FADE = 0.34
	local twInfo = TweenInfo.new(FADE, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	local done = false
	pcall(function()
		local group = Instance.new("CanvasGroup")
		group.Name = "Fade"
		group.Size = UDim2.new(1, 0, 1, 0)
		group.BackgroundTransparency = 1
		group.BorderSizePixel = 0
		group.ZIndex = 0
		group.Parent = g
		for _, ch in ipairs(g:GetChildren()) do
			if ch ~= group and ch:IsA("GuiObject") then ch.Parent = group end
		end
		Tween:Create(group, twInfo, {GroupTransparency = 1}):Play()
		done = true
	end)
	if done then
		task.wait(FADE + 0.03)
		return
	end

	-- fallback: гасим прозрачность каждого элемента отдельно
	local any = false
	for _, d in ipairs(g:GetDescendants()) do
		if d:IsA("GuiObject") then
			any = true
			local props = {BackgroundTransparency = 1}
			if d:IsA("TextLabel") or d:IsA("TextButton") or d:IsA("TextBox") then
				props.TextTransparency = 1
			end
			if d:IsA("TextLabel") or d:IsA("TextButton") then
				props.TextStrokeTransparency = 1
			end
			if d:IsA("ImageLabel") or d:IsA("ImageButton") then
				props.ImageTransparency = 1
			end
			pcall(function() Tween:Create(d, twInfo, props):Play() end)
		elseif d:IsA("UIStroke") then
			pcall(function() Tween:Create(d, twInfo, {Transparency = 1}):Play() end)
		end
	end
	if any then task.wait(FADE + 0.03) end
end

-- ── скрытие/показ всего меню по клавише (Home) ──
local menuVisible = true
local hideAnimating = false

local function visibleTarget()
	if main.Visible then return main end
	if dockRoot and dockRoot.Visible then return dockRoot end
	return nil
end

local function toggleMenuVisible()
	if hideAnimating then return end
	if (dockCloseTween and dockCloseTween.PlaybackState == Enum.PlaybackState.Playing)
		or (dockOpenTween and dockOpenTween.PlaybackState == Enum.PlaybackState.Playing) then
		return
	end
	dragging = false
	if menuVisible then
		menuVisible = false
		local target = visibleTarget()
		if not target then
			gui.Enabled = false
			return
		end
		hideAnimating = true
		task.spawn(function()
			pcall(playWipe, gui, target, {dur = 0.5, rate = 420})
			gui.Enabled = false
			hideAnimating = false
		end)
	else
		menuVisible = true
		gui.Enabled = true
		local target = visibleTarget()
		if not target then
			hideAnimating = false
			return
		end
		hideAnimating = true
		task.spawn(function()
			pcall(playWipe, gui, target, {dur = 0.42, rate = 380, reverse = true})
			hideAnimating = false
		end)
	end
end

bind(UIS.InputBegan, function(input, processed)
	if processed then return end
	if input.KeyCode == CFG.HideKey then
		toggleMenuVisible()
	end
end)

-- ── экспорт ──
getgenv().ESP_Config = CFG
getgenv().ESP_Menu   = gui
getgenv().ESP_Destroy = function()
	if not running then return end
	running = false
	stopSpectate()
	for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
	table.clear(conns)
	for plr in pairs(active) do clear(plr) end
	getgenv().ESP_Config  = nil
	getgenv().ESP_Menu    = nil
	getgenv().ESP_Destroy = nil
	local g = gui
	gui = nil
	if not g then return end
	task.spawn(function()
		local ok = pcall(wipeOutGui, g)
		if not ok then pcall(fadeOutGui, g) end
		pcall(function() g:Destroy() end)
	end)
end
