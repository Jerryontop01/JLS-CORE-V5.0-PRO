--[[
	JLS CORE v5.0 PRO  -  Created by JERRYLUVSYU
	RightShift = show / hide
	- New layout (sidebar + content), accent color themes
	- Professional boot screen (progress %, live log, blur, fade-out)
	- GUI ONLY: all gameplay features removed (empty pages ready for your own)
	- Clean unload + auto-replace of any old instance
]]

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")

----------------------------------------------------------------
-- CONFIG  (put your YouTube and Discord links here)
----------------------------------------------------------------
local CONFIG = {
	Name      = "JLS CORE",
	Version   = "v5.0 PRO",
	Creator   = "JERRYLUVSYU",
	Role      = "Roblox Developer",
	Tagline   = "Scripting  •  Creating  •  Innovating",
	Date      = "©2026",
	DateShort = "©2026",
	YouTube   = "https://youtube.com/@jerry-luvsyu?si=26ymZlXCrG9ejfPT",
	Discord   = "https://discord.gg/84cmn7JeDz",
}

if not game:IsLoaded() then game.Loaded:Wait() end
local player = Players.LocalPlayer
while not player do task.wait() player = Players.LocalPlayer end
local playerGui = player:WaitForChild("PlayerGui")

-- Remove the previous instance first, if any
local env = (getgenv and getgenv()) or _G
if env.CyberCore and env.CyberCore.Unload then pcall(env.CyberCore.Unload) end

local okHui, HUI = pcall(function() return gethui and gethui() end)
if not (okHui and HUI) then HUI = game:GetService("CoreGui") end

----------------------------------------------------------------
-- GAME BACKEND (Murderers vs Sheriffs: Duels)  -  remotes + helpers
----------------------------------------------------------------
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local coreGui = game:GetService("CoreGui")
local currentCamera = Workspace.CurrentCamera

local remotesOk, remotes = pcall(function() return ReplicatedStorage:WaitForChild("Remotes", 10) end)
local throwStart   = remotesOk and remotes and remotes:FindFirstChild("ThrowStart")
local throwHit     = remotesOk and remotes and remotes:FindFirstChild("ThrowHit")
local shootGun      = remotesOk and remotes and remotes:FindFirstChild("ShootGun")

getgenv().modsRequireMatch = true -- gate movement mods to an active duel (Match attribute)
local function matchGate()
	return not getgenv().modsRequireMatch or player:GetAttribute("Match")
end

local function equippedTool()
	local char = player.Character
	if not char then return nil end
	for _, tool in ipairs(char:GetChildren()) do
		if tool:IsA("Tool") then return tool end
	end
	return nil
end

local function getTargets(range, teamCheck)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then return {} end
	local out = {}
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= player and (not teamCheck or not plr.Team or plr.Team ~= player.Team) then
			local tchar = plr.Character
			local troot = tchar and tchar:FindFirstChild("HumanoidRootPart")
			local thum = tchar and tchar:FindFirstChild("Humanoid")
			if troot and thum and thum.Health > 0 then
				local dist = (troot.Position - root.Position).Magnitude
				if not range or dist <= range then
					out[#out + 1] = {player = plr, root = troot, char = tchar, dist = dist}
				end
			end
		end
	end
	return out
end

----------------------------------------------------------------
-- CORE STATE
----------------------------------------------------------------
local H = {alive = true, conns = {}, insts = {}}
env.CyberCore = H

local function conn(sig, f)
	local c = sig:Connect(function(...) if H.alive then pcall(f, ...) end end)
	H.conns[#H.conns + 1] = c
	return c
end

function H.Unload()
	if not H.alive then return end
	H.alive = false
	for _, c in ipairs(H.conns) do pcall(function() c:Disconnect() end) end
	for _, i in ipairs(H.insts) do pcall(function() i:Destroy() end) end
	H.conns, H.insts = {}, {}
end

----------------------------------------------------------------
-- THEME
----------------------------------------------------------------
local BG      = Color3.fromRGB(8, 12, 14)
local PANEL   = Color3.fromRGB(13, 19, 22)
local CARD    = Color3.fromRGB(17, 25, 29)
local CARD_HI = Color3.fromRGB(24, 35, 40)
local LINE    = Color3.fromRGB(34, 48, 54)
local TEXT    = Color3.fromRGB(226, 236, 236)
local MUTED   = Color3.fromRGB(122, 142, 148)
local WHITE   = Color3.new(1, 1, 1)
local BLACK   = Color3.new(0, 0, 0)

local ACCENTS = {
	{"GREEN",  Color3.fromRGB(0, 255, 136)},
	{"CYAN",   Color3.fromRGB(0, 210, 255)},
	{"PURPLE", Color3.fromRGB(176, 108, 255)},
	{"ORANGE", Color3.fromRGB(255, 159, 67)},
	{"RED",    Color3.fromRGB(255, 82, 100)},
}
local ACC = ACCENTS[1][2]

local themeFns = {}
local function themed(fn) themeFns[#themeFns + 1] = fn fn() end
local function setAccent(c)
	ACC = c
	for _, f in ipairs(themeFns) do pcall(f) end
end

----------------------------------------------------------------
-- HELPERS
----------------------------------------------------------------
local function make(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	H.insts[#H.insts + 1] = o
	return o
end

local function tween(o, t, props, style, dir)
	local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quint, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

local function corner(o, r) return make("UICorner", {CornerRadius = UDim.new(0, r or 8)}, o) end
local function stroke(o, color, th)
	return make("UIStroke", {Color = color or LINE, Thickness = th or 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, o)
end

local function frame(size, pos, parent, color, r)
	local f = make("Frame", {Size = size, Position = pos or UDim2.new(), BackgroundColor3 = color or CARD, BorderSizePixel = 0}, parent)
	if r ~= 0 then corner(f, r or 8) end
	return f
end

local function button(size, pos, parent, color, r)
	local b = make("TextButton", {
		Size = size, Position = pos or UDim2.new(), BackgroundColor3 = color or CARD,
		BorderSizePixel = 0, Text = "", AutoButtonColor = false,
	}, parent)
	corner(b, r or 8)
	return b
end

local function text(str, size, pos, parent, ts, color, font, align)
	return make("TextLabel", {
		Text = str, Size = size, Position = pos or UDim2.new(), BackgroundTransparency = 1,
		TextColor3 = color or TEXT, Font = font or Enum.Font.GothamMedium, TextSize = ts or 13,
		TextXAlignment = align or Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
	}, parent)
end

local function accentText(l) themed(function() l.TextColor3 = ACC end) end
local function accentBg(f) themed(function() f.BackgroundColor3 = ACC end) end

local function hover(b, normal, over)
	conn(b.MouseEnter, function() tween(b, 0.15, {BackgroundColor3 = over}) end)
	conn(b.MouseLeave, function() tween(b, 0.2, {BackgroundColor3 = normal}) end)
end

local function ring(d, parent)
	local f = make("Frame", {
		Size = UDim2.fromOffset(d, d), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = BG, BorderSizePixel = 0,
	}, parent)
	make("UICorner", {CornerRadius = UDim.new(1, 0)}, f)
	stroke(f, LINE, 1)
	return f
end

----------------------------------------------------------------
-- ROOT GUI
----------------------------------------------------------------
local gui = make("ScreenGui", {
	Name = "JLSCore", ResetOnSpawn = false, IgnoreGuiInset = true,
	DisplayOrder = 999, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, nil)
if not pcall(function() gui.Parent = HUI end) then gui.Parent = playerGui end

----------------------------------------------------------------
-- NOTIFICATIONS
----------------------------------------------------------------
local holder = make("Frame", {
	Size = UDim2.new(0, 230, 1, -80), Position = UDim2.new(1, -242, 0, 66), BackgroundTransparency = 1,
}, gui)
make("UIListLayout", {
	Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder,
	HorizontalAlignment = Enum.HorizontalAlignment.Right,
}, holder)

local notifCount = 0
local function notify(title, msg)
	if not H.alive then return end
	notifCount += 1
	local n = frame(UDim2.new(1, 0, 0, 44), nil, holder, PANEL, 8)
	n.LayoutOrder = notifCount
	stroke(n, LINE, 1)
	local bar = frame(UDim2.fromOffset(3, 24), UDim2.fromOffset(8, 10), n, ACC, 2)
	accentBg(bar)
	text(title, UDim2.new(1, -28, 0, 16), UDim2.fromOffset(20, 6), n, 12, TEXT, Enum.Font.GothamBold)
	text(msg, UDim2.new(1, -28, 0, 14), UDim2.fromOffset(20, 23), n, 11, MUTED)
	local s = make("UIScale", {Scale = 0}, n)
	tween(s, 0.3, {Scale = 1}, Enum.EasingStyle.Back)
	task.delay(2.4, function()
		if not H.alive then return end
		tween(s, 0.2, {Scale = 0})
		task.wait(0.2)
		pcall(function() n:Destroy() end)
	end)
end

----------------------------------------------------------------
-- MAIN WINDOW
----------------------------------------------------------------
local W, HGT, HEADER = 640, 460, 44

local main = frame(UDim2.fromOffset(W, HGT), UDim2.fromScale(0.5, 0.5), gui, WHITE, 12)
main.AnchorPoint = Vector2.new(0.5, 0.5)
main.ClipsDescendants = true
make("UIGradient", {Color = ColorSequence.new(Color3.fromRGB(12, 20, 22), Color3.fromRGB(5, 8, 10)), Rotation = 60}, main)
local uiScale = make("UIScale", {}, main)

local mainStroke = stroke(main, WHITE, 1.5)
local mainGrad = make("UIGradient", {}, mainStroke)
themed(function()
	mainGrad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, ACC), ColorSequenceKeypoint.new(0.5, LINE), ColorSequenceKeypoint.new(1, ACC),
	})
end)

-- HEADER
local top = make("Frame", {Size = UDim2.new(1, 0, 0, HEADER), BackgroundTransparency = 1, Active = true}, main)

-- logo (circle). Shows "J" until the image loads
local headerLogo = make("ImageLabel", {
	Size = UDim2.fromOffset(32, 32), Position = UDim2.fromOffset(10, 6), BackgroundColor3 = BG,
	BorderSizePixel = 0, Image = "", ScaleType = Enum.ScaleType.Fit,
}, top)
make("UICorner", {CornerRadius = UDim.new(1, 0)}, headerLogo)
local headerStroke = stroke(headerLogo, ACC, 1.5)
themed(function() headerStroke.Color = ACC end)
local headerLogoText = text("J", UDim2.fromScale(1, 1), nil, headerLogo, 16, ACC, Enum.Font.GothamBlack, Enum.TextXAlignment.Center)
accentText(headerLogoText)

local title = text(CONFIG.Name, UDim2.fromOffset(170, 18), UDim2.fromOffset(48, 5), top, 15, TEXT, Enum.Font.GothamBold)
text("Created by " .. CONFIG.Creator .. "  •  " .. CONFIG.DateShort, UDim2.fromOffset(240, 12), UDim2.fromOffset(48, 24), top, 10, MUTED, Enum.Font.RobotoMono)

-- status pill
local pill = frame(UDim2.fromOffset(172, 24), UDim2.new(1, -262, 0, 10), top, CARD, 12)
stroke(pill, LINE, 1)
local dot = frame(UDim2.fromOffset(8, 8), UDim2.fromOffset(10, 8), pill, ACC, 4)
local status = text("-- FPS  |  -- ms", UDim2.new(1, -28, 1, 0), UDim2.fromOffset(26, 0), pill, 11, TEXT, Enum.Font.RobotoMono)

local function topButton(str, x)
	local b = button(UDim2.fromOffset(26, 26), UDim2.new(1, x, 0, 9), top, CARD, 7)
	stroke(b, LINE, 1)
	text(str, UDim2.fromScale(1, 1), nil, b, 16, TEXT, Enum.Font.GothamBold, Enum.TextXAlignment.Center)
	return b
end
local minBtn = topButton("–", -68)
local closeBtn = topButton("×", -36)
hover(minBtn, CARD, CARD_HI)
hover(closeBtn, CARD, Color3.fromRGB(130, 32, 44))

-- header divider + shimmer
frame(UDim2.new(1, 0, 0, 1), UDim2.fromOffset(0, HEADER), main, LINE, 0)
local shimmer = frame(UDim2.new(1, 0, 0, 2), UDim2.fromOffset(0, HEADER - 1), main, ACC, 0)
accentBg(shimmer)
local shimGrad = make("UIGradient", {
	Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.15), NumberSequenceKeypoint.new(1, 1),
	}),
	Offset = Vector2.new(-1, 0),
}, shimmer)
TweenService:Create(shimGrad, TweenInfo.new(2.2, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1), {Offset = Vector2.new(1, 0)}):Play()

-- BODY
local body = make("Frame", {
	Size = UDim2.new(1, 0, 1, -HEADER - 1), Position = UDim2.fromOffset(0, HEADER + 1),
	BackgroundTransparency = 1, ClipsDescendants = true,
}, main)
local BODY_H = HGT - HEADER - 1

-- subtle matrix rain (toggle in Settings)
local fx = make("Frame", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ClipsDescendants = true}, body)
local rain, fxOn = {}, true
for i = 1, 16 do
	local chars = {}
	for j = 1, 7 do chars[j] = tostring(math.random(0, 1)) end
	local col = text(table.concat(chars, "\n"), UDim2.fromOffset(12, 110), UDim2.fromOffset((i - 1) * 34 + 8, math.random(-110, BODY_H)),
		fx, 11, ACC, Enum.Font.Code, Enum.TextXAlignment.Center)
	col.TextTransparency = 0.92
	accentText(col)
	rain[i] = {obj = col, y = col.Position.Y.Offset, speed = math.random(25, 60)}
end

-- SIDEBAR
local SIDE = 128
local sidebar = make("Frame", {Size = UDim2.new(0, SIDE, 1, 0), BackgroundTransparency = 1}, body)
frame(UDim2.new(0, 1, 1, 0), UDim2.fromOffset(SIDE, 0), body, LINE, 0)

local pages, tabs, orders = {}, {}, {}
local function nextOrder(page) orders[page] = (orders[page] or 0) + 1 return orders[page] end

local function selectTab(name)
	for n, t in pairs(tabs) do
		local sel = n == name
		pages[n].Visible = sel
		t.ind.Visible = sel
		tween(t.btn, 0.15, {BackgroundTransparency = sel and 0 or 1})
		tween(t.lbl, 0.15, {TextColor3 = sel and TEXT or MUTED})
	end
end

for i, name in ipairs({"PLAYER", "AIMBOT", "ESP", "HITBOX", "DASHBOARD", "INFO", "CREATOR", "SETTINGS"}) do
	local tab = button(UDim2.new(1, -20, 0, 32), UDim2.fromOffset(10, 10 + (i - 1) * 36), sidebar, CARD, 8)
	tab.BackgroundTransparency = 1
	local lbl = text(name, UDim2.new(1, -24, 1, 0), UDim2.fromOffset(16, 0), tab, 12, MUTED, Enum.Font.GothamBold)
	local ind = frame(UDim2.fromOffset(3, 16), UDim2.new(0, 0, 0.5, -8), tab, ACC, 2)
	accentBg(ind)
	ind.Visible = false
	tabs[name] = {btn = tab, lbl = lbl, ind = ind}

	local page = make("ScrollingFrame", {
		Size = UDim2.new(1, -SIDE - 22, 1, -20), Position = UDim2.fromOffset(SIDE + 10, 10),
		BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3,
		ScrollBarImageColor3 = Color3.fromRGB(70, 92, 100), CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y, Visible = false,
	}, body)
	make("UIListLayout", {Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder}, page)
	make("UIPadding", {PaddingRight = UDim.new(0, 8), PaddingBottom = UDim.new(0, 6)}, page)
	pages[name] = page
	conn(tab.Activated, function() selectTab(name) end)
end

-- profile card (sidebar bottom)
local prof = frame(UDim2.new(1, -20, 0, 40), UDim2.new(0, 10, 1, -50), sidebar, CARD, 10)
stroke(prof, LINE, 1)
local avatar = make("ImageLabel", {
	Size = UDim2.fromOffset(28, 28), Position = UDim2.fromOffset(6, 6), BackgroundColor3 = BG,
	BorderSizePixel = 0, Image = "",
}, prof)
make("UICorner", {CornerRadius = UDim.new(1, 0)}, avatar)
task.spawn(function()
	local ok, img = pcall(function()
		return Players:GetUserThumbnailAsync(player.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size48x48)
	end)
	if ok and H.alive then avatar.Image = img end
end)
text(player.DisplayName, UDim2.new(1, -42, 0, 14), UDim2.fromOffset(40, 6), prof, 11, TEXT, Enum.Font.GothamBold)
text("@" .. player.Name, UDim2.new(1, -42, 0, 12), UDim2.fromOffset(40, 21), prof, 10, MUTED, Enum.Font.RobotoMono)

----------------------------------------------------------------
-- COMPONENTS
----------------------------------------------------------------
local function section(page, str)
	local l = text(str, UDim2.new(1, 0, 0, 16), nil, pages[page], 10, MUTED, Enum.Font.GothamBold)
	l.LayoutOrder = nextOrder(page)
end

local function card(page, h, clickable)
	local c
	if clickable then
		c = button(UDim2.new(1, 0, 0, h), nil, pages[page], CARD, 8)
		hover(c, CARD, CARD_HI)
	else
		c = frame(UDim2.new(1, 0, 0, h), nil, pages[page], CARD, 8)
	end
	c.LayoutOrder = nextOrder(page)
	stroke(c, LINE, 1)
	return c
end

local function toggle(page, name, desc, callback, default)
	local row = card(page, 48, true)
	text(name, UDim2.new(1, -70, 0, 18), UDim2.fromOffset(12, 7), row, 13, TEXT, Enum.Font.GothamMedium)
	text(desc, UDim2.new(1, -70, 0, 14), UDim2.fromOffset(12, 26), row, 11, MUTED)
	local track = frame(UDim2.fromOffset(38, 20), UDim2.new(1, -50, 0.5, -10), row, LINE, 10)
	local knob = frame(UDim2.fromOffset(14, 14), UDim2.fromOffset(3, 3), track, MUTED, 7)
	local state = default == true
	if state then knob.Position = UDim2.fromOffset(21, 3) knob.BackgroundColor3 = WHITE end
	themed(function() if state then track.BackgroundColor3 = ACC end end)
	conn(row.Activated, function()
		state = not state
		tween(knob, 0.18, {Position = UDim2.fromOffset(state and 21 or 3, 3), BackgroundColor3 = state and WHITE or MUTED})
		tween(track, 0.18, {BackgroundColor3 = state and ACC or LINE})
		callback(state)
		notify(name, state and "Enabled" or "Disabled")
	end)
end

local activeSlider
local function slider(page, name, min, max, default, callback)
	local c = card(page, 58)
	text(name, UDim2.new(1, -80, 0, 18), UDim2.fromOffset(12, 7), c, 13, TEXT, Enum.Font.GothamMedium)
	local val = text(tostring(default), UDim2.fromOffset(60, 18), UDim2.new(1, -72, 0, 7), c, 12, ACC, Enum.Font.RobotoMono, Enum.TextXAlignment.Right)
	accentText(val)

	local hit = make("TextButton", {
		Text = "", BackgroundTransparency = 1, Size = UDim2.new(1, -24, 0, 24), Position = UDim2.fromOffset(12, 28),
	}, c)
	local bar = frame(UDim2.new(1, 0, 0, 6), UDim2.new(0, 0, 0.5, -3), hit, LINE, 3)
	local a0 = (default - min) / (max - min)
	local fill = frame(UDim2.fromScale(a0, 1), nil, bar, ACC, 3)
	accentBg(fill)
	local knob = frame(UDim2.fromOffset(14, 14), UDim2.new(a0, -7, 0.5, -7), bar, WHITE, 7)
	knob.ZIndex = 2

	local function setAlpha(a)
		a = math.clamp(a, 0, 1)
		local value = math.floor(min + (max - min) * a + 0.5)
		fill.Size = UDim2.fromScale(a, 1)
		knob.Position = UDim2.new(a, -7, 0.5, -7)
		val.Text = tostring(value)
		callback(value)
	end
	local function setX(x)
		setAlpha((x - bar.AbsolutePosition.X) / math.max(bar.AbsoluteSize.X, 1))
	end

	conn(hit.InputBegan, function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			activeSlider = setX
			pages[page].ScrollingEnabled = false
			setX(input.Position.X)
		end
	end)
	return function(v) setAlpha((v - min) / (max - min)) end
end

local function actionButton(page, name, callback, danger)
	local b = card(page, 38, true)
	local l = text(name, UDim2.fromScale(1, 1), nil, b, 13, danger and Color3.fromRGB(255, 120, 130) or TEXT, Enum.Font.GothamBold, Enum.TextXAlignment.Center)
	conn(b.Activated, callback)
	return b
end

local function dropdown(page, name, values, defaultIndex, callback)
	local row = card(page, 48, true)
	text(name, UDim2.new(1, -150, 0, 18), UDim2.fromOffset(12, 15), row, 13, TEXT, Enum.Font.GothamMedium)
	local idx = defaultIndex or 1
	local valLbl = text(values[idx], UDim2.fromOffset(130, 18), UDim2.new(1, -142, 0, 15), row, 12, ACC, Enum.Font.RobotoMono, Enum.TextXAlignment.Right)
	accentText(valLbl)
	conn(row.Activated, function()
		idx = idx % #values + 1
		valLbl.Text = values[idx]
		callback(values[idx], idx)
	end)
	return {get = function() return values[idx] end}
end

local function keybind(page, name, defaultKeyName, mode, callback)
	local row = card(page, 48, true)
	text(name, UDim2.new(1, -150, 0, 18), UDim2.fromOffset(12, 15), row, 13, TEXT, Enum.Font.GothamMedium)
	local keyLbl = text(defaultKeyName, UDim2.fromOffset(130, 18), UDim2.new(1, -142, 0, 15), row, 12, ACC, Enum.Font.RobotoMono, Enum.TextXAlignment.Right)
	accentText(keyLbl)
	local currentKey = Enum.KeyCode[defaultKeyName]
	local waiting, state = false, false
	conn(row.Activated, function()
		waiting = true
		keyLbl.Text = "press a key..."
	end)
	conn(UserInputService.InputBegan, function(input, processed)
		if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
		if waiting then
			waiting = false
			currentKey = input.KeyCode
			keyLbl.Text = input.KeyCode.Name
			return
		end
		if processed or not currentKey or input.KeyCode ~= currentKey then return end
		if mode == "Toggle" then
			state = not state
			callback(state)
		else
			callback(true)
		end
	end)
	if mode == "Hold" then
		conn(UserInputService.InputEnded, function(input)
			if input.UserInputType == Enum.UserInputType.Keyboard and currentKey and input.KeyCode == currentKey then
				callback(false)
			end
		end)
	end
	return {get_key = function() return currentKey end}
end

local function infoCard(page, rows)
	local c = card(page, #rows * 26 + 14)
	for i, r in ipairs(rows) do
		text(r[1], UDim2.new(0.4, 0, 0, 18), UDim2.fromOffset(12, 7 + (i - 1) * 26), c, 12, MUTED)
		text(tostring(r[2]), UDim2.new(0.6, -24, 0, 18), UDim2.new(0.4, 12, 0, 7 + (i - 1) * 26), c, 12, TEXT, Enum.Font.RobotoMono, Enum.TextXAlignment.Right)
	end
	return c
end

----------------------------------------------------------------
-- DRAG (window)
----------------------------------------------------------------
local activeDrag
conn(top.InputBegan, function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		activeDrag = {start = input.Position, pos = main.Position}
	end
end)
conn(UserInputService.InputChanged, function(input)
	if input.UserInputType ~= Enum.UserInputType.MouseMovement and input.UserInputType ~= Enum.UserInputType.Touch then return end
	if activeSlider then
		activeSlider(input.Position.X)
	elseif activeDrag then
		local d = input.Position - activeDrag.start
		local p = activeDrag.pos
		main.Position = UDim2.new(p.X.Scale, p.X.Offset + d.X, p.Y.Scale, p.Y.Offset + d.Y)
	end
end)
conn(UserInputService.InputEnded, function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		activeDrag, activeSlider = nil, nil
		for _, p in pairs(pages) do p.ScrollingEnabled = true end
	end
end)

----------------------------------------------------------------
-- PAGE: PLAYER  (movement mods, kill aura, kill buttons, weapon mods)
----------------------------------------------------------------
getgenv().killAuraEnabled = false
getgenv().killAuraRange = 15
getgenv().killButton = {gun = false, knife = false}
getgenv().killLoop = {gun = false, knife = false}
getgenv().speedEnabled = false
getgenv().walkSpeedValue = 16
getgenv().speedMode = "Normal"
getgenv().jumpEnabled = false
getgenv().jumpPowerValue = 50
getgenv().spinEnabled = false
getgenv().spinSpeed = 100
getgenv().bunnyHopEnabled = false
getgenv().antiStunEnabled = false
getgenv().weaponMods = {
	gunCooldownOverride = false, gunCooldownValue = 0,
	knifeCooldownOverride = false, knifeCooldownValue = 0,
	knifeThrowSpeedOverride = false, knifeThrowSpeedValue = 100,
}

section("PLAYER", "MATCH GATE")
toggle("PLAYER", "Require Active Match", "Gate movement mods to the Match attribute", function(v)
	getgenv().modsRequireMatch = v
end, true)

section("PLAYER", "KILL AURA")
toggle("PLAYER", "Kill Aura", "Auto hit anyone with your equipped tool in range", function(v)
	getgenv().killAuraEnabled = v
end)
slider("PLAYER", "Kill Aura Range", 3, 60, 15, function(v) getgenv().killAuraRange = v end)

local killAuraHit = {}
conn(RunService.Heartbeat, function()
	if not getgenv().killAuraEnabled then return end
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then return end
	local tool = equippedTool()
	local equipAnim = tool and tool:GetAttribute("EquipAnimation")
	if not equipAnim then return end
	for _, t in ipairs(getTargets(getgenv().killAuraRange, true)) do
		local now = os.clock()
		if not killAuraHit[t.player] or now - killAuraHit[t.player] >= 0.3 then
			killAuraHit[t.player] = now
			if equipAnim == "Knife_Equip" and throwStart and throwHit then
				local dir = (t.root.Position - root.Position).Unit
				pcall(function() throwStart:FireServer(root.Position, dir) end)
				pcall(function() throwHit:FireServer(t.root, t.root.Position) end)
			elseif equipAnim == "Gun_Equip" and shootGun then
				pcall(function() shootGun:FireServer(root.Position, t.root.Position, t.root, t.root.Position) end)
			end
		end
	end
end)

section("PLAYER", "KILL BUTTONS / LOOP")
actionButton("PLAYER", "Kill All (Knife)", function() getgenv().killButton.knife = true end)
actionButton("PLAYER", "Kill All (Gun)", function() getgenv().killButton.gun = true end)
toggle("PLAYER", "Loop Kill (Knife)", "Repeatedly fire the knife kill at nearby targets", function(v)
	getgenv().killLoop.knife = v
end)
toggle("PLAYER", "Loop Kill (Gun)", "Repeatedly fire the gun kill at nearby targets", function(v)
	getgenv().killLoop.gun = v
end)
conn(RunService.Heartbeat, function()
	local fireKnife = getgenv().killButton.knife or getgenv().killLoop.knife
	local fireGun = getgenv().killButton.gun or getgenv().killLoop.gun
	if not (fireKnife or fireGun) then return end
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then return end
	for _, t in ipairs(getTargets(nil, true)) do
		if fireKnife and throwStart and throwHit then
			local dir = (t.root.Position - root.Position).Unit
			pcall(function() throwStart:FireServer(root.Position, dir) end)
			pcall(function() throwHit:FireServer(t.root, t.root.Position) end)
		elseif fireGun and shootGun then
			pcall(function() shootGun:FireServer(root.Position, t.root.Position, t.root, t.root.Position) end)
		end
	end
	getgenv().killButton.knife, getgenv().killButton.gun = false, false
end)

section("PLAYER", "AUTO FARM")
toggle("PLAYER", "Auto Farm Duels", "Loop-kills with the knife to grind duel wins", function(v)
	getgenv().autoFarmDuels = v
	getgenv().killLoop.knife = v
end)

section("PLAYER", "MOVEMENT MODS")
toggle("PLAYER", "Speed", "Override WalkSpeed", function(v) getgenv().speedEnabled = v end)
slider("PLAYER", "Speed Value", 16, 200, 16, function(v) getgenv().walkSpeedValue = v end)
dropdown("PLAYER", "Speed Mode", {"Normal", "Blatant"}, 1, function(v) getgenv().speedMode = v end)
toggle("PLAYER", "Jump Power", "Override JumpPower", function(v) getgenv().jumpEnabled = v end)
slider("PLAYER", "Jump Power Value", 50, 400, 50, function(v) getgenv().jumpPowerValue = v end)
toggle("PLAYER", "Spin", "Spin the HumanoidRootPart", function(v)
	getgenv().spinEnabled = v
	if not v then
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root then root.AngularVelocity = Vector3.new() end
	end
end)
slider("PLAYER", "Spin Speed", 10, 1000, 100, function(v) getgenv().spinSpeed = v end)
toggle("PLAYER", "Bunny Hop", "Auto jump while moving", function(v) getgenv().bunnyHopEnabled = v end)
toggle("PLAYER", "Anti Stun", "Unanchor your character parts on stun", function(v) getgenv().antiStunEnabled = v end)

conn(RunService.Heartbeat, function()
	local char = player.Character
	local hum = char and char:FindFirstChild("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not (char and hum) then return end
	local gated = matchGate()

	if getgenv().speedEnabled and gated then
		if getgenv().speedMode == "Blatant" and root then
			root.CFrame = root.CFrame + hum.MoveDirection * (getgenv().walkSpeedValue / 50)
		else
			hum.WalkSpeed = getgenv().walkSpeedValue
		end
	end
	if getgenv().jumpEnabled and gated then hum.JumpPower = getgenv().jumpPowerValue end
	if getgenv().spinEnabled and gated and root then
		root.AngularVelocity = Vector3.new(0, getgenv().spinSpeed / 10, 0)
	end
	if getgenv().bunnyHopEnabled and gated then
		if hum.MoveDirection.Magnitude > 0 and hum.FloorMaterial ~= Enum.Material.Air then
			hum:ChangeState(Enum.HumanoidStateType.Jumping)
		end
	end
	if getgenv().antiStunEnabled then
		for _, part in ipairs(char:GetChildren()) do
			if part:IsA("BasePart") and part.Anchored then part.Anchored = false end
		end
	end
end)

section("PLAYER", "WEAPON MODS")
toggle("PLAYER", "Gun Cooldown Override", "Force the equipped gun's Cooldown attribute", function(v)
	getgenv().weaponMods.gunCooldownOverride = v
end)
slider("PLAYER", "Gun Cooldown Value", 0, 5, 0, function(v) getgenv().weaponMods.gunCooldownValue = v end)
toggle("PLAYER", "Knife Cooldown Override", "Force the equipped knife's Cooldown attribute", function(v)
	getgenv().weaponMods.knifeCooldownOverride = v
end)
slider("PLAYER", "Knife Cooldown Value", 0, 5, 0, function(v) getgenv().weaponMods.knifeCooldownValue = v end)
toggle("PLAYER", "Knife Throw Speed Override", "Force the equipped knife's ThrowSpeed attribute", function(v)
	getgenv().weaponMods.knifeThrowSpeedOverride = v
end)
slider("PLAYER", "Knife Throw Speed Value", 50, 500, 100, function(v)
	getgenv().weaponMods.knifeThrowSpeedValue = v
end)
conn(RunService.Heartbeat, function()
	local tool = equippedTool()
	if not tool then return end
	local anim = tool:GetAttribute("EquipAnimation")
	local wm = getgenv().weaponMods
	if anim == "Gun_Equip" and wm.gunCooldownOverride then
		tool:SetAttribute("Cooldown", wm.gunCooldownValue)
	elseif anim == "Knife_Equip" then
		if wm.knifeCooldownOverride then tool:SetAttribute("Cooldown", wm.knifeCooldownValue) end
		if wm.knifeThrowSpeedOverride then tool:SetAttribute("ThrowSpeed", wm.knifeThrowSpeedValue) end
	end
end)

----------------------------------------------------------------
-- PAGE: AIMBOT  (camera/mouse aimbot, silent aim, triggerbot)
----------------------------------------------------------------
local aim = {Enabled = false, TargetPart = "Head", Sensitivity = 0.5, MaxDistance = 500, AimMode = "Camera", FOVEnabled = false, FOVRadius = 100}
getgenv().silentAimEnabled = false
getgenv().silentAimTargetPart = "Head"
getgenv().silentAimMaxDistance = 400

section("AIMBOT", "MAIN AIMBOT")
toggle("AIMBOT", "Enable Aimbot", "Master switch, held or toggled by the key below", function(v) aim.Enabled = v end)
local aimKeyState = false
keybind("AIMBOT", "Aimbot Key", "Q", "Hold", function(s) aimKeyState = s end)
dropdown("AIMBOT", "Aim Mode", {"Camera", "Mouse"}, 1, function(v) aim.AimMode = v end)
dropdown("AIMBOT", "Target Part", {"Head", "HumanoidRootPart"}, 1, function(v) aim.TargetPart = v end)
slider("AIMBOT", "Max Distance", 10, 2000, 500, function(v) aim.MaxDistance = v end)
slider("AIMBOT", "Sensitivity", 1, 100, 50, function(v) aim.Sensitivity = v / 100 end)
toggle("AIMBOT", "FOV Circle", "Draw the aim FOV on screen", function(v) aim.FOVEnabled = v end)
slider("AIMBOT", "FOV Radius", 30, 500, 100, function(v) aim.FOVRadius = v end)

local okCircle, fovCircle = pcall(function() return Drawing.new("Circle") end)
if okCircle then
	fovCircle.Visible = false
	fovCircle.Thickness = 1.5
	fovCircle.Color = Color3.fromRGB(255, 255, 255)
	fovCircle.Transparency = 0.8
	fovCircle.NumSides = 64
end

local function bestAimTarget()
	local best, bestDist = nil, math.huge
	local mouseLoc = UserInputService:GetMouseLocation()
	local screenCenter = Vector2.new(currentCamera.ViewportSize.X / 2, currentCamera.ViewportSize.Y / 2)
	local refPoint = aim.AimMode == "Mouse" and mouseLoc or screenCenter
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= player and plr.Character and plr.Character:FindFirstChild(aim.TargetPart)
			and (not plr.Team or plr.Team ~= player.Team) then
			local hum = plr.Character:FindFirstChild("Humanoid")
			local part = plr.Character[aim.TargetPart]
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if hum and hum.Health > 0 and root and (part.Position - root.Position).Magnitude <= aim.MaxDistance then
				local screenPos, onScreen = currentCamera:WorldToViewportPoint(part.Position)
				if onScreen then
					local dist = (Vector2.new(screenPos.X, screenPos.Y) - refPoint).Magnitude
					if (not aim.FOVEnabled or dist <= aim.FOVRadius) and dist < bestDist then
						best, bestDist = part, dist
					end
				end
			end
		end
	end
	return best
end

conn(RunService.RenderStepped, function()
	if okCircle then
		fovCircle.Visible = aim.FOVEnabled and aim.Enabled
		fovCircle.Radius = aim.FOVRadius
		fovCircle.Position = aim.AimMode == "Camera"
			and Vector2.new(currentCamera.ViewportSize.X / 2, currentCamera.ViewportSize.Y / 2)
			or UserInputService:GetMouseLocation()
	end
	if aim.Enabled and aimKeyState then
		local targetPart = bestAimTarget()
		if targetPart then
			if aim.AimMode == "Camera" then
				local cf = currentCamera.CFrame
				currentCamera.CFrame = cf:Lerp(CFrame.new(cf.Position, targetPart.Position), aim.Sensitivity)
			elseif mousemoverel then
				local screenPos = currentCamera:WorldToViewportPoint(targetPart.Position)
				local mouseLoc = UserInputService:GetMouseLocation()
				local delta = (Vector2.new(screenPos.X, screenPos.Y) - mouseLoc) * aim.Sensitivity
				pcall(mousemoverel, delta.X, delta.Y)
			end
		end
	end
end)

section("AIMBOT", "SILENT AIM")
toggle("AIMBOT", "Silent Aim", "Hitscan-lock on server-fired shots, no camera movement", function(v)
	getgenv().silentAimEnabled = v
end)
dropdown("AIMBOT", "Silent Aim Part", {"Head", "HumanoidRootPart"}, 1, function(v)
	getgenv().silentAimTargetPart = v
end)
slider("AIMBOT", "Silent Aim Max Distance", 50, 2000, 400, function(v)
	getgenv().silentAimMaxDistance = v
end)

section("AIMBOT", "TRIGGERBOT")
local triggerbotEnabled = false
toggle("AIMBOT", "Triggerbot", "Auto fire while a target crosses your crosshair", function(v) triggerbotEnabled = v end)
keybind("AIMBOT", "Triggerbot Key", "T", "Toggle", function(s) triggerbotEnabled = s end)
local triggerDelay = 0.1
slider("AIMBOT", "Triggerbot Delay", 1, 100, 10, function(v) triggerDelay = v / 100 end)
local triggerAccum = 0
conn(RunService.Heartbeat, function(dt)
	if not triggerbotEnabled then return end
	triggerAccum += dt
	if triggerAccum < triggerDelay then return end
	triggerAccum = 0
	local tool = equippedTool()
	if not tool or tool:GetAttribute("EquipAnimation") ~= "Gun_Equip" or not shootGun then return end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root then return end
	local closest, closestRoot, closestDist = nil, nil, math.huge
	for _, t in ipairs(getTargets(400, true)) do
		if t.dist < closestDist then closest, closestRoot, closestDist = t.player, t.root, t.dist end
	end
	if closestRoot then
		pcall(function() shootGun:FireServer(root.Position, closestRoot.Position, closestRoot, closestRoot.Position) end)
	end
end)

----------------------------------------------------------------
-- PAGE: ESP  (boxes/tracers, chams, checks)
----------------------------------------------------------------
getgenv().espEnemies = true
getgenv().espTeamMates = false
getgenv().espTracers = false
getgenv().espTracerRange = 0

local chamsContainer = make("Folder", {Name = "ChamsContainer"}, nil)
pcall(function() chamsContainer.Parent = coreGui end)
local chams = {Enabled = false, Color = Color3.fromRGB(255, 50, 50), OutlineColor = BLACK, FillTransparency = 0.45, OutlineTransparency = 0}
local espChecks = {TeamCheck = true, MaxDistance = 2000}
local espTrack = {}

local function okDrawing() return Drawing ~= nil end

local function ensureTracer(plr)
	if espTrack[plr] then return espTrack[plr] end
	local line
	if okDrawing() then
		line = Drawing.new("Line")
		line.Visible, line.Thickness, line.Transparency = false, 1.5, 0.8
	end
	espTrack[plr] = {tracer = line}
	return espTrack[plr]
end

local function ensureHighlight(plr)
	local name = "hx_" .. plr.UserId
	local hl = chamsContainer:FindFirstChild(name)
	if not hl then
		hl = Instance.new("Highlight")
		hl.Name = name
		hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		hl.Parent = chamsContainer
		hl.Enabled = false
	end
	hl.Adornee = plr.Character
	return hl
end

for _, plr in ipairs(Players:GetPlayers()) do
	if plr ~= player then ensureTracer(plr) end
end
conn(Players.PlayerAdded, function(plr) if plr ~= player then ensureTracer(plr) end end)
conn(Players.PlayerRemoving, function(plr)
	if espTrack[plr] then
		if espTrack[plr].tracer then pcall(function() espTrack[plr].tracer:Remove() end) end
		espTrack[plr] = nil
	end
end)

section("ESP", "MAIN ESP")
toggle("ESP", "ESP Enemies", "Highlight and track non-team players", function(v) getgenv().espEnemies = v end, true)
toggle("ESP", "ESP Teammates", "Also track same-team players", function(v) getgenv().espTeamMates = v end)
toggle("ESP", "Tracers", "Draw lines from screen-bottom to each target", function(v)
	getgenv().espTracers = v
	getgenv().espTracerRange = v and 300 or 0
end)

section("ESP", "CHAMS")
toggle("ESP", "Chams Enabled", "Highlight outline through walls", function(v) chams.Enabled = v end)
slider("ESP", "Chams Fill Transparency", 0, 100, 45, function(v) chams.FillTransparency = v / 100 end)
slider("ESP", "Chams Outline Transparency", 0, 100, 0, function(v) chams.OutlineTransparency = v / 100 end)

section("ESP", "CHECKS")
toggle("ESP", "ESP Team Check", "Skip same-team players", function(v) espChecks.TeamCheck = v end, true)
slider("ESP", "ESP Max Distance", 100, 5000, 2000, function(v) espChecks.MaxDistance = v end)

conn(RunService.RenderStepped, function()
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	for plr, data in pairs(espTrack) do
		local tchar = plr.Character
		local thum = tchar and tchar:FindFirstChild("Humanoid")
		local troot = tchar and tchar:FindFirstChild("HumanoidRootPart")
		local alive = thum and thum.Health > 0
		local sameTeam = plr.Team ~= nil and plr.Team == player.Team
		local wanted = (getgenv().espEnemies and not sameTeam) or (getgenv().espTeamMates and sameTeam)

		if data.tracer then
			if wanted and troot and root and alive and getgenv().espTracers and currentCamera then
				local dist = (root.Position - troot.Position).Magnitude
				local inRange = (getgenv().espTracerRange or 0) <= 0 or dist <= getgenv().espTracerRange
				local screenPos, onScreen = currentCamera:WorldToViewportPoint(troot.Position)
				if onScreen and inRange then
					data.tracer.Visible = true
					data.tracer.From = Vector2.new(currentCamera.ViewportSize.X / 2, currentCamera.ViewportSize.Y)
					data.tracer.To = Vector2.new(screenPos.X, screenPos.Y)
					data.tracer.Color = sameTeam and Color3.fromRGB(30, 214, 134) or Color3.fromRGB(255, 41, 121)
				else
					data.tracer.Visible = false
				end
			else
				data.tracer.Visible = false
			end
		end
	end

	if chams.Enabled and getgenv().espEnemies then
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= player then
				local hl = ensureHighlight(plr)
				hl.FillColor, hl.OutlineColor = chams.Color, chams.OutlineColor
				hl.FillTransparency, hl.OutlineTransparency = chams.FillTransparency, chams.OutlineTransparency
				local sameTeam = plr.Team ~= nil and plr.Team == player.Team
				local troot = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
				if not plr.Character or (espChecks.TeamCheck and sameTeam) then
					hl.Enabled = false
				elseif troot and root then
					hl.Enabled = (troot.Position - root.Position).Magnitude <= espChecks.MaxDistance
				else
					hl.Enabled = false
				end
			end
		end
	else
		for _, inst in ipairs(chamsContainer:GetChildren()) do
			if inst:IsA("Highlight") then inst.Enabled = false end
		end
	end
end)

----------------------------------------------------------------
-- PAGE: HITBOX  (HumanoidRootPart size/visibility manipulation)
----------------------------------------------------------------
local hitbox = {Enabled = false, Show = false, Size = 5, Transparency = 0.5, Color = Color3.fromRGB(255, 0, 0)}
local hitboxOriginal = {}

local function applyHitbox(plr)
	if plr == player or not plr.Character then return end
	if plr.Team and player.Team and plr.Team == player.Team then return end
	local root = plr.Character:FindFirstChild("HumanoidRootPart")
	if not root then return end
	if not hitboxOriginal[plr] then
		hitboxOriginal[plr] = {Size = root.Size, Transparency = root.Transparency, Color = root.Color}
	end
	root.Size = Vector3.new(hitbox.Size, hitbox.Size, hitbox.Size)
	root.CanCollide = false
	root.Transparency = hitbox.Show and hitbox.Transparency or 1
	root.Color = hitbox.Color
end

local function restoreHitbox(plr)
	local orig = hitboxOriginal[plr]
	local root = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
	if orig and root then
		root.Size, root.Transparency, root.Color = orig.Size, orig.Transparency, orig.Color
	end
	hitboxOriginal[plr] = nil
end

section("HITBOX", "MAIN HITBOX")
toggle("HITBOX", "Enable Hitbox", "Resize non-team HumanoidRootParts", function(v)
	hitbox.Enabled = v
	for _, plr in ipairs(Players:GetPlayers()) do
		if v then applyHitbox(plr) else restoreHitbox(plr) end
	end
end)
toggle("HITBOX", "Show Hitboxes", "Make the resized hitbox visible", function(v)
	hitbox.Show = v
	for _, plr in ipairs(Players:GetPlayers()) do
		local root = plr ~= player and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
		if root and hitbox.Enabled then root.Transparency = v and hitbox.Transparency or 1 end
	end
end)
slider("HITBOX", "Hitbox Size", 1, 50, 5, function(v)
	hitbox.Size = v
	for _, plr in ipairs(Players:GetPlayers()) do
		local root = plr ~= player and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
		if root and hitbox.Enabled then root.Size = Vector3.new(v, v, v) end
	end
end)
slider("HITBOX", "Hitbox Transparency", 0, 100, 50, function(v)
	hitbox.Transparency = v / 100
	for _, plr in ipairs(Players:GetPlayers()) do
		local root = plr ~= player and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
		if root and hitbox.Enabled then root.Transparency = hitbox.Show and hitbox.Transparency or 1 end
	end
end)

conn(Players.PlayerAdded, function(plr)
	conn(plr.CharacterAdded, function()
		if hitbox.Enabled then task.wait(0.2) applyHitbox(plr) end
	end)
end)
for _, plr in ipairs(Players:GetPlayers()) do
	if plr ~= player then
		conn(plr.CharacterAdded, function()
			if hitbox.Enabled then task.wait(0.2) applyHitbox(plr) end
		end)
	end
end

----------------------------------------------------------------
-- PAGE: DASHBOARD
----------------------------------------------------------------
section("DASHBOARD", "LIVE METRICS")
local row = make("Frame", {Size = UDim2.new(1, 0, 0, 60), BackgroundTransparency = 1, LayoutOrder = nextOrder("DASHBOARD")}, pages.DASHBOARD)
make("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8)}, row)

local function tile(titleStr)
	local t = frame(UDim2.new(1 / 3, -5, 1, 0), nil, row, CARD, 8)
	stroke(t, LINE, 1)
	text(titleStr, UDim2.new(1, -16, 0, 14), UDim2.fromOffset(10, 8), t, 10, MUTED, Enum.Font.GothamBold)
	local v = text("--", UDim2.new(1, -16, 0, 26), UDim2.fromOffset(10, 26), t, 19, ACC, Enum.Font.RobotoMono)
	accentText(v)
	return v
end
local fpsVal, pingVal, upVal = tile("FPS"), tile("PING"), tile("UPTIME")

section("DASHBOARD", "FPS HISTORY")
local graph = card("DASHBOARD", 96)
local N = 24
local area = make("Frame", {Size = UDim2.new(1, -20, 1, -18), Position = UDim2.fromOffset(10, 10), BackgroundTransparency = 1}, graph)
local bars, heights = {}, {}
for i = 1, N do
	heights[i] = 2
	local b = frame(UDim2.new(1 / N, -2, 0, 2), UDim2.new((i - 1) / N, 1, 1, 0), area, ACC, 2)
	b.AnchorPoint = Vector2.new(0, 1)
	accentBg(b)
	bars[i] = b
end

section("DASHBOARD", "PROXIMITY RADAR")
local radarCard = card("DASHBOARD", 130)
local radar = ring(104, radarCard)
radar.Position = UDim2.fromOffset(66, 65)
ring(68, radar)
ring(32, radar)
local sweep = make("Frame", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1}, radar)
local sweepLine = frame(UDim2.new(0.5, 0, 0, 2), UDim2.new(0.5, 0, 0.5, -1), sweep, ACC, 0)
accentBg(sweepLine)
for i, p in ipairs({{0.30, 0.35}, {0.66, 0.28}, {0.58, 0.70}}) do
	local blip = frame(UDim2.fromOffset(6, 6), UDim2.fromScale(p[1], p[2]), radar, ACC, 3)
	accentBg(blip)
	blip.BackgroundTransparency = 0.8
	task.delay(i * 0.4, function()
		if not H.alive then return end
		TweenService:Create(blip, TweenInfo.new(1.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {BackgroundTransparency = 0}):Play()
	end)
end
text("AREA SCAN", UDim2.new(1, -150, 0, 18), UDim2.fromOffset(140, 30), radarCard, 13, TEXT, Enum.Font.GothamBold)
local statusLbl = text("Status: ACTIVE", UDim2.new(1, -150, 0, 16), UDim2.fromOffset(140, 50), radarCard, 11, MUTED, Enum.Font.RobotoMono)
local plrVal = text("Players: --", UDim2.new(1, -150, 0, 16), UDim2.fromOffset(140, 68), radarCard, 11, MUTED, Enum.Font.RobotoMono)
text("Decorative module", UDim2.new(1, -150, 0, 14), UDim2.fromOffset(140, 88), radarCard, 10, Color3.fromRGB(80, 100, 106), Enum.Font.GothamMedium)

----------------------------------------------------------------
-- PAGE: INFO
----------------------------------------------------------------
section("INFO", "ACCOUNT")
infoCard("INFO", {
	{"Username", player.Name},
	{"Display", player.DisplayName},
	{"User ID", player.UserId},
	{"Account age", player.AccountAge .. " days"},
})
section("INFO", "SESSION")
infoCard("INFO", {
	{"Place ID", game.PlaceId},
	{"Hide / Show", "RightShift"},
	{"Version", "v5.0 PRO"},
})

----------------------------------------------------------------
-- PAGE: CREATOR
----------------------------------------------------------------
section("CREATOR", "DEVELOPER")
local devCard = card("CREATOR", 100)
local creatorLogo = make("ImageLabel", {
	Size = UDim2.fromOffset(68, 68), Position = UDim2.fromOffset(12, 16), BackgroundColor3 = BG,
	BorderSizePixel = 0, Image = "", ScaleType = Enum.ScaleType.Fit,
}, devCard)
make("UICorner", {CornerRadius = UDim.new(1, 0)}, creatorLogo)
local creatorStroke = stroke(creatorLogo, ACC, 2)
themed(function() creatorStroke.Color = ACC end)
local creatorLogoText = text("J", UDim2.fromScale(1, 1), nil, creatorLogo, 28, ACC, Enum.Font.GothamBlack, Enum.TextXAlignment.Center)
accentText(creatorLogoText)
text(CONFIG.Creator, UDim2.new(1, -100, 0, 20), UDim2.fromOffset(92, 12), devCard, 16, TEXT, Enum.Font.GothamBold)
local roleLbl = text(CONFIG.Role, UDim2.new(1, -100, 0, 16), UDim2.fromOffset(92, 34), devCard, 12, ACC, Enum.Font.GothamBold)
accentText(roleLbl)
text(CONFIG.Tagline, UDim2.new(1, -100, 0, 14), UDim2.fromOffset(92, 52), devCard, 11, MUTED)
text(CONFIG.Date .. " " .. CONFIG.Creator, UDim2.new(1, -100, 0, 14), UDim2.fromOffset(92, 70), devCard, 10, MUTED, Enum.Font.RobotoMono)

section("CREATOR", "ABOUT")
local aboutCard = card("CREATOR", 70)
local aboutTxt = text(CONFIG.Name .. " is a custom utility suite designed, scripted and maintained by " .. CONFIG.Creator .. ". Thank you for using it!",
	UDim2.new(1, -24, 1, -16), UDim2.fromOffset(12, 8), aboutCard, 12, MUTED)
aboutTxt.TextWrapped = true
aboutTxt.TextTruncate = Enum.TextTruncate.None
aboutTxt.TextYAlignment = Enum.TextYAlignment.Top

section("CREATOR", "CONNECT")
local copyFn = setclipboard or toclipboard
local function linkButton(name, url, color)
	local b = card("CREATOR", 48, true)
	frame(UDim2.fromOffset(4, 28), UDim2.fromOffset(10, 10), b, color, 2)
	text(name, UDim2.new(1, -140, 0, 18), UDim2.fromOffset(24, 7), b, 13, TEXT, Enum.Font.GothamBold)
	text(url ~= "" and url or "Link coming soon", UDim2.new(1, -140, 0, 14), UDim2.fromOffset(24, 26), b, 10, MUTED, Enum.Font.RobotoMono)
	text("TAP TO COPY", UDim2.fromOffset(90, 18), UDim2.new(1, -100, 0.5, -9), b, 10, color, Enum.Font.GothamBold, Enum.TextXAlignment.Right)
	conn(b.Activated, function()
		if url == "" then
			notify(name, "Link not set yet")
		elseif copyFn and pcall(copyFn, url) then
			notify(name, "Link copied to clipboard")
		else
			notify(name, "Clipboard not supported")
		end
	end)
end
linkButton("YouTube", CONFIG.YouTube, Color3.fromRGB(255, 70, 70))
linkButton("Discord", CONFIG.Discord, Color3.fromRGB(110, 125, 255))

----------------------------------------------------------------
-- PAGE: SETTINGS
----------------------------------------------------------------
local userScale = 1
local function baseScale()
	local c = workspace.CurrentCamera
	local v = c and c.ViewportSize or Vector2.new(1920, 1080)
	return math.min(1, v.X / 600, v.Y / 420)
end

section("SETTINGS", "ACCENT COLOR")
local accCard = card("SETTINGS", 52)
for i, a in ipairs(ACCENTS) do
	local b = button(UDim2.fromOffset(28, 28), UDim2.fromOffset(12 + (i - 1) * 38, 12), accCard, a[2], 14)
	conn(b.Activated, function()
		setAccent(a[2])
		notify("Theme", a[1] .. " accent applied")
	end)
end

section("SETTINGS", "INTERFACE")
slider("SETTINGS", "UI Scale (%)", 70, 120, 100, function(v)
	userScale = v / 100
	uiScale.Scale = baseScale() * userScale
end)
toggle("SETTINGS", "Background FX", "Matrix rain animation", function(on)
	fxOn = on
	fx.Visible = on
end, true)
section("SETTINGS", "SCRIPT")
actionButton("SETTINGS", "UNLOAD " .. CONFIG.Name, function()
	notify(CONFIG.Name, "Unloading...")
	task.wait(0.6)
	H.Unload()
end, true)

selectTab("PLAYER")

----------------------------------------------------------------
-- OPEN BUTTON / WINDOW CONTROLS
----------------------------------------------------------------
local open = button(UDim2.fromOffset(84, 34), UDim2.new(0, 12, 0.5, -17), gui, BG, 17)
stroke(open, LINE, 1)
local openDot = frame(UDim2.fromOffset(8, 8), UDim2.fromOffset(14, 13), open, ACC, 4)
accentBg(openDot)
local openLogo = make("ImageLabel", {
	Size = UDim2.fromOffset(26, 26), Position = UDim2.fromOffset(4, 4), BackgroundTransparency = 1,
	Image = "", ScaleType = Enum.ScaleType.Fit, Visible = false,
}, open)
make("UICorner", {CornerRadius = UDim.new(1, 0)}, openLogo)
text("MENU", UDim2.new(1, -38, 1, 0), UDim2.fromOffset(34, 0), open, 12, TEXT, Enum.Font.GothamBold)
hover(open, BG, CARD_HI)

local function setOpen(show)
	main.Visible = show
	if show then
		uiScale.Scale = baseScale() * userScale * 0.85
		tween(uiScale, 0.35, {Scale = baseScale() * userScale}, Enum.EasingStyle.Back)
	end
end

local minimized = false
conn(minBtn.Activated, function()
	minimized = not minimized
	tween(main, 0.3, {Size = UDim2.fromOffset(W, minimized and HEADER or HGT)})
end)
conn(closeBtn.Activated, function() setOpen(false) end)
conn(open.Activated, function() setOpen(not main.Visible) end)
conn(UserInputService.InputBegan, function(input, processed)
	if not processed and input.KeyCode == Enum.KeyCode.RightShift then
		setOpen(not main.Visible)
	end
end)

----------------------------------------------------------------
-- ANIMATION + METRICS LOOP
----------------------------------------------------------------
local frames, last, started, barTimer = 0, os.clock(), os.clock(), 0
conn(RunService.RenderStepped, function(dt)
	if not main.Visible then
		frames = 0
		last = os.clock()
		return
	end
	mainGrad.Rotation = (mainGrad.Rotation + dt * 60) % 360
	sweep.Rotation = (sweep.Rotation + dt * 120) % 360

	if fxOn then
		for _, r in ipairs(rain) do
			r.y += r.speed * dt
			if r.y > BODY_H then r.y = -110 end
			r.obj.Position = UDim2.fromOffset(r.obj.Position.X.Offset, r.y)
		end
	end

	frames += 1
	barTimer += dt
	if barTimer >= 0.12 then
		barTimer = 0
		for i = 1, N - 1 do heights[i] = heights[i + 1] end
		heights[N] = math.clamp((1 / math.max(dt, 0.001)) / 120 * 66, 2, 66)
		for i = 1, N do bars[i].Size = UDim2.new(1 / N, -2, 0, heights[i]) end
	end

	if os.clock() - last >= 1 then
		local ok, ping = pcall(function() return player:GetNetworkPing() end)
		local ms = (ok and ping) and math.floor(ping * 1000) or 0
		local up = math.floor(os.clock() - started)

		status.Text = string.format("%d FPS  |  %d ms", frames, ms)
		fpsVal.Text, pingVal.Text = tostring(frames), ms .. "ms"
		upVal.Text = string.format("%02d:%02d", math.floor(up / 60), up % 60)
		plrVal.Text = "Players: " .. #Players:GetPlayers()
		tween(dot, 0.3, {BackgroundColor3 = frames >= 50 and ACC or (frames >= 30 and Color3.fromRGB(255, 200, 60) or Color3.fromRGB(255, 82, 100))})
		frames, last = 0, os.clock()
	end
end)

-- subtle glitch on the title
task.spawn(function()
	while H.alive and gui.Parent do
		task.wait(4)
		for _ = 1, 5 do
			if not H.alive then return end
			title.Text = "JL" .. string.char(math.random(35, 47)) .. " CORE"
			title.TextColor3 = ACC
			task.wait(0.05)
		end
		title.Text, title.TextColor3 = CONFIG.Name, TEXT
	end
end)

----------------------------------------------------------------
-- BOOT / LOADING SCREEN
----------------------------------------------------------------
-- LOGO SETTINGS (choose one):
-- 1) Roblox asset: upload the logo as a Decal/Image on Creator Hub, then paste the ID
local LOGO_ASSET = "" -- example: "rbxassetid://1234567890"
-- 2) Direct PNG link (GitHub raw / Imgur .png). Requires an executor with writefile + getcustomasset
local LOGO_URL = "https://raw.githubusercontent.com/Jerryontop01/JERRYLUVSYU-Official-LOGO/main/JERRYLUVSYU_watermark_under_1MB.png"

local function resolveLogo()
	if LOGO_ASSET ~= "" then return LOGO_ASSET end
	if LOGO_URL ~= "" and writefile and getcustomasset then
		local ok, asset = pcall(function()
			local data = game:HttpGet(LOGO_URL)
			writefile("CyberCore_logo.png", data)
			return getcustomasset("CyberCore_logo.png")
		end)
		if ok and asset then return asset end
	end
	return nil
end

main.Visible, open.Visible = false, false

local blur = make("BlurEffect", {Size = 0}, Lighting)
tween(blur, 0.6, {Size = 8})

-- plain Frame (safer across executors than CanvasGroup)
local boot = make("Frame", {
	Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE,
	BackgroundTransparency = 0, BorderSizePixel = 0, ZIndex = 100, Active = true,
}, gui)
-- bright purple-dark gradient so the screen is not pure black
make("UIGradient", {
	Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(46, 18, 84)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(20, 9, 44)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(8, 4, 20)),
	}),
	Rotation = 45,
}, boot)

local core = make("Frame", {
	Size = UDim2.fromOffset(380, 330), Position = UDim2.fromScale(0.5, 0.5),
	AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1,
}, boot)
make("UIScale", {Scale = math.min(1, baseScale() * 1.15)}, core)

-- glow behind the logo
local glow = make("Frame", {
	Size = UDim2.fromOffset(230, 230), Position = UDim2.new(0.5, 0, 0, 80),
	AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = Color3.fromRGB(150, 70, 255),
	BackgroundTransparency = 0.78, BorderSizePixel = 0,
}, core)
make("UICorner", {CornerRadius = UDim.new(1, 0)}, glow)
TweenService:Create(glow, TweenInfo.new(1.3, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
	{Size = UDim2.fromOffset(260, 260), BackgroundTransparency = 0.88}):Play()

-- LOGO (circle)
local bLogo = make("ImageLabel", {
	Size = UDim2.fromOffset(160, 160), Position = UDim2.new(0.5, 0, 0, 80), AnchorPoint = Vector2.new(0.5, 0.5),
	BackgroundColor3 = Color3.fromRGB(14, 8, 30), BorderSizePixel = 0, Image = "", ScaleType = Enum.ScaleType.Fit,
}, core)
make("UICorner", {CornerRadius = UDim.new(1, 0)}, bLogo)
local bLogoStroke = stroke(bLogo, WHITE, 3)
local bLogoGrad = make("UIGradient", {
	Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(190, 120, 255)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(90, 160, 255)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(190, 120, 255)),
	}),
}, bLogoStroke)
-- fallback letter when there is no logo image
local bLogoText = text("J", UDim2.fromScale(1, 1), nil, bLogo, 64, Color3.fromRGB(190, 120, 255), Enum.Font.GothamBlack, Enum.TextXAlignment.Center)
local logoScale = make("UIScale", {}, bLogo)
TweenService:Create(logoScale, TweenInfo.new(1.3, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {Scale = 1.05}):Play()

task.spawn(function()
	local asset = resolveLogo()
	if asset and H.alive then
		bLogo.Image = asset
		bLogoText.Visible = false
		if creatorLogo then
			creatorLogo.Image = asset
			creatorLogoText.Visible = false
		end
		headerLogo.Image = asset
		headerLogoText.Visible = false
		openLogo.Image = asset
		openLogo.Visible = true
		openDot.Visible = false
	end
end)

text(CONFIG.Name, UDim2.new(1, 0, 0, 30), UDim2.fromOffset(0, 176), core, 26, WHITE, Enum.Font.GothamBold, Enum.TextXAlignment.Center)
text("Created by " .. CONFIG.Creator .. "  •  " .. CONFIG.Date, UDim2.new(1, 0, 0, 14), UDim2.fromOffset(0, 208), core, 11, Color3.fromRGB(190, 170, 230), Enum.Font.RobotoMono, Enum.TextXAlignment.Center)

-- progress bar
local bTrack = frame(UDim2.fromOffset(320, 6), UDim2.fromOffset(30, 240), core, Color3.fromRGB(50, 34, 84), 3)
local bFill = frame(UDim2.fromScale(0, 1), nil, bTrack, WHITE, 3)
make("UIGradient", {Color = ColorSequence.new(Color3.fromRGB(176, 108, 255), Color3.fromRGB(90, 190, 255))}, bFill)
local bStatus = text("Starting...", UDim2.fromOffset(240, 16), UDim2.fromOffset(30, 254), core, 12, Color3.fromRGB(200, 190, 230))
local bPct = text("0%", UDim2.fromOffset(60, 16), UDim2.fromOffset(290, 254), core, 12, WHITE, Enum.Font.RobotoMono, Enum.TextXAlignment.Right)

-- live log (3 lines)
local bLog = text("", UDim2.fromOffset(320, 40), UDim2.fromOffset(30, 276), core, 10, Color3.fromRGB(150, 135, 190), Enum.Font.RobotoMono)
bLog.TextYAlignment = Enum.TextYAlignment.Top
bLog.TextTruncate = Enum.TextTruncate.None

text("Tip: press RightShift to show / hide the menu", UDim2.new(1, 0, 0, 16), UDim2.new(0, 0, 1, -34), boot, 11,
	Color3.fromRGB(170, 155, 210), Enum.Font.GothamMedium, Enum.TextXAlignment.Center)

local logLines = {}
local function addLog(str)
	logLines[#logLines + 1] = "[ OK ] " .. str
	if #logLines > 3 then table.remove(logLines, 1) end
	bLog.Text = table.concat(logLines, "\n")
end

local pct = 0
local function setProgress(p)
	pct = p
	bFill.Size = UDim2.fromScale(p, 1)
	bPct.Text = string.format("%d%%", math.floor(p * 100 + 0.5))
end

local steps = {
	{"Initializing core", 0.18},
	{"Loading modules", 0.42},
	{"Building interface", 0.66},
	{"Securing connection", 0.88},
	{"Finalizing", 1},
}
local bootStart = os.clock()
for _, s in ipairs(steps) do
	if not H.alive then return end
	bStatus.Text = s[1] .. "..."
	local from, to = pct, s[2]
	local dur = 0.45 + math.random() * 0.35
	local t0 = os.clock()
	while H.alive do
		local a = math.clamp((os.clock() - t0) / dur, 0, 1)
		setProgress(from + (to - from) * (1 - (1 - a) ^ 3))
		bLogoGrad.Rotation = ((os.clock() - bootStart) * 200) % 360
		if a >= 1 then break end
		RunService.RenderStepped:Wait()
	end
	addLog(s[1])
end
if not H.alive then return end

bStatus.Text = "Access granted"
bStatus.TextColor3 = Color3.fromRGB(120, 255, 170)
task.wait(0.6)

-- fade out (manual, no CanvasGroup)
tween(boot, 0.5, {BackgroundTransparency = 1})
for _, d in ipairs(boot:GetDescendants()) do
	pcall(function()
		if d:IsA("TextLabel") then tween(d, 0.5, {TextTransparency = 1}) end
		if d:IsA("ImageLabel") then tween(d, 0.5, {ImageTransparency = 1, BackgroundTransparency = 1}) end
		if d:IsA("Frame") then tween(d, 0.5, {BackgroundTransparency = 1}) end
		if d:IsA("UIStroke") then tween(d, 0.5, {Transparency = 1}) end
	end)
end
tween(blur, 0.5, {Size = 0})
task.wait(0.55)
pcall(function() boot:Destroy() end)
pcall(function() blur:Destroy() end)

open.Visible = true
setOpen(true)
notify("System Ready", CONFIG.Name .. " " .. CONFIG.Version .. " loaded")
