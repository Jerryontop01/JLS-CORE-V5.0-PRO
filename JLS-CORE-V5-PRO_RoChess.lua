--[[
	JLS CORE v5.0 PRO  -  Created by JERRYLUVSYU
	RightShift = show / hide
	- New layout (sidebar + content), accent color themes
	- Professional boot screen (progress %, live log, blur, fade-out)
	- CHESS tab: RoChess auto-play engine ported in (no external GUI lib, no loadstring)
	- Clean unload + auto-replace of any old instance
]]

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")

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
local W, HGT, HEADER = 560, 330, 44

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

for i, name in ipairs({"CHESS", "VISUAL", "DASHBOARD", "INFO", "CREATOR", "SETTINGS"}) do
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
local function slider(page, name, min, max, default, callback, step)
	step = step or 1
	local decimals = (step < 1) and 1 or 0
	local function fmt(v) return decimals > 0 and string.format("%.1f", v) or tostring(math.floor(v + 0.5)) end

	local c = card(page, 58)
	text(name, UDim2.new(1, -80, 0, 18), UDim2.fromOffset(12, 7), c, 13, TEXT, Enum.Font.GothamMedium)
	local val = text(fmt(default), UDim2.fromOffset(60, 18), UDim2.new(1, -72, 0, 7), c, 12, ACC, Enum.Font.RobotoMono, Enum.TextXAlignment.Right)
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
		local raw = min + (max - min) * a
		local value = math.floor(raw / step + 0.5) * step
		value = math.clamp(value, min, max)
		a = (value - min) / (max - min)
		fill.Size = UDim2.fromScale(a, 1)
		knob.Position = UDim2.new(a, -7, 0.5, -7)
		val.Text = fmt(value)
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

-- tap-to-cycle "dropdown" (CyberCore has no real dropdown, this fits the card style)
local function cycler(page, name, options, default, callback)
	local idx = 1
	for i, v in ipairs(options) do if v == default then idx = i break end end

	local row = card(page, 48, true)
	text(name, UDim2.new(1, -150, 0, 18), UDim2.fromOffset(12, 7), row, 13, TEXT, Enum.Font.GothamMedium)
	text("Tap to cycle", UDim2.new(1, -150, 0, 14), UDim2.fromOffset(12, 26), row, 11, MUTED)
	local valLbl = text(options[idx], UDim2.new(0, 132, 0, 36), UDim2.new(1, -144, 0, 6), row, 11, ACC,
		Enum.Font.RobotoMono, Enum.TextXAlignment.Right)
	valLbl.TextWrapped = true
	accentText(valLbl)

	conn(row.Activated, function()
		idx = idx % #options + 1
		valLbl.Text = options[idx]
		callback(options[idx])
	end)

	return function() return options[idx] end
end

local function actionButton(page, name, callback, danger)
	local b = card(page, 38, true)
	local l = text(name, UDim2.fromScale(1, 1), nil, b, 13, danger and Color3.fromRGB(255, 120, 130) or TEXT, Enum.Font.GothamBold, Enum.TextXAlignment.Center)
	conn(b.Activated, callback)
	return b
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
-- PAGE: PLAYER / VISUAL  (empty - add your own features here)
----------------------------------------------------------------
local function emptyPage(page)
	section(page, "FEATURES")
	local c = card(page, 48)
	text("No features yet", UDim2.new(1, -24, 0, 18), UDim2.fromOffset(12, 7), c, 13, TEXT, Enum.Font.GothamMedium)
	text("Use toggle(), slider() or actionButton() to add some", UDim2.new(1, -24, 0, 14), UDim2.fromOffset(12, 26), c, 11, MUTED)
end
emptyPage("VISUAL")

----------------------------------------------------------------
-- PAGE: CHESS  (RoChess auto-play engine, ported from the standalone script)
----------------------------------------------------------------
do
	local PAGE = "CHESS"

	local f1, f2, f3, f4, f5, f6, f7, f9, f10, f11, f12
	local v28 = true -- script alive
	local v29, v30 -- VortexBot, Engine modules
	local v33 = { n = 2, b = 3, r = 4, q = 5 }
	local id

	local cfg = {
		autoPlay = false,
		autoQueue = false,
		engine = "Stockfish - stockfish.online (cloud)",
		fallback = true,
		depth = 15,
		think = 2,
		moveDelay = 0.3,
		rating = 2800,
		queueDelay = 2,
	}

	local stats = { moves = 0, games = 0, lastMove = "-", lastEngine = "-", state = "Not connected" }

	local statusLbl, lastMoveLbl, movesLbl, enginesLbl

	function f9()
		if not statusLbl then return end
		statusLbl.Text = stats.state
		lastMoveLbl.Text = stats.lastMove .. " (" .. stats.lastEngine .. ")"
		movesLbl.Text = tostring(stats.moves) .. "  |  games: " .. tostring(stats.games)
	end

	f10 = f9

	function f1(p1)
		return type(p1) == "string" and p1:match("^[a-h][1-8][a-h][1-8][qrbn]?$") ~= nil
	end

	function f11(p2)
		if v30 and v30.algToIndex64 then
			local ok, idx = pcall(v30.algToIndex64, p2)
			if ok and idx then return idx end
		end
		return (tonumber(p2:sub(2, 2)) - 1) * 8 + (p2:byte(1) - 97) + 1
	end

	function f2(p3)
		if type(p3) ~= "string" then return nil end
		local ok, v = pcall(HttpService.JSONDecode, HttpService, p3)
		return ok and v or nil
	end

	function f3(p4)
		local req = syn and syn.request or http and http.request or http_request or request
			or fluxus and fluxus.request
		if not req then return nil end
		local ok, res = pcall(req, p4)
		if ok and type(res) == "table" and (res.StatusCode == nil or res.StatusCode == 200) then
			return res.Body
		end
		return nil
	end

	function f4(p5)
		local engine = p5.engine
		if engine and engine.getFen then
			local ok, fen = pcall(engine.getFen, engine)
			if ok and type(fen) == "string" then return fen end
		end
		return nil
	end

	function f5(p6)
		local App = v30 and v30.App
		local session = App and App.session
		if not session or session.over or session.kind ~= "online" or not session:isMyTurn() then
			return false
		end
		if session.viewPly ~= #session.ucis then session.viewPly = #session.ucis end
		local promo = 0
		if #p6 >= 5 then promo = v33[p6:sub(5, 5):lower()] or 0 end
		local ok, result = pcall(App.onBoardMove, f11(p6:sub(1, 2)), f11(p6:sub(3, 4)), promo, false)
		return ok and result == true
	end

	local engines = {}

	engines["Stockfish - stockfish.online (cloud)"] = function(_, fen)
		if not fen then return nil end
		local depth = math.clamp(cfg.depth, 1, 15)
		local res = f2(f3({
			Url = "https://stockfish.online/api/s/v2.php?fen=" .. HttpService:UrlEncode(fen) .. "&depth=" .. depth,
			Method = "GET",
		}))
		if res and res.success ~= false and type(res.bestmove) == "string" then
			return res.bestmove:match("bestmove%s+(%S+)")
		end
		return nil
	end

	engines["Stockfish - chess-api.com (cloud)"] = function(_, fen)
		if not fen then return nil end
		local res = f2(f3({
			Url = "https://chess-api.com/v1",
			Method = "POST",
			Headers = { ["Content-Type"] = "application/json" },
			Body = HttpService:JSONEncode({
				fen = fen, depth = math.clamp(cfg.depth, 1, 18), variants = 1,
				maxThinkingTime = math.clamp(cfg.think * 20, 10, 100),
			}),
		}))
		return res and (res.lan or res.move) or nil
	end

	engines["Lichess Cloud Eval (cloud)"] = function(_, fen)
		if not fen then return nil end
		local res = f2(f3({
			Url = "https://lichess.org/api/cloud-eval?multiPv=1&fen=" .. HttpService:UrlEncode(fen),
			Method = "GET",
		}))
		if res and res.pvs and res.pvs[1] and type(res.pvs[1].moves) == "string" then
			return res.pvs[1].moves:match("^(%S+)")
		end
		return nil
	end

	engines["Game Bot - Vortex (local)"] = function(session)
		if not v29 then return nil end
		local startFen = session.startFen or (session.engine and session.engine.startFen)
		return (v29.think(startFen, table.clone(session.ucis), {
			rating = cfg.rating, depth = math.min(cfg.depth, 20), time = cfg.think,
		}))
	end

	local engineNames = {
		"Stockfish - stockfish.online (cloud)", "Stockfish - chess-api.com (cloud)",
		"Lichess Cloud Eval (cloud)", "Game Bot - Vortex (local)",
	}

	local thinking, retryAt = false, 0

	function f12(session, ucisLen)
		local App = v30 and v30.App
		return v28 and cfg.autoPlay and App and App.session == session and not session.over
			and session.kind == "online" and #session.ucis == ucisLen and session:isMyTurn()
	end

	function f6()
		if thinking or os.clock() < retryAt then return end
		local App = v30 and v30.App
		local session = App and App.session
		if not session or session.kind ~= "online" or session.over or not session:isMyTurn() then
			if session and session.kind == "online" and not session.over then
				stats.state = "Waiting for opponent"
			end
			return
		end

		thinking = true
		local startLen = #session.ucis
		stats.state = "Thinking..."
		f9()

		local tryList = { cfg.engine }
		if cfg.fallback and cfg.engine ~= "Game Bot - Vortex (local)" then
			table.insert(tryList, "Game Bot - Vortex (local)")
		end

		local fen = f4(session)
		local moved = false

		for _, engineName in ipairs(tryList) do
			local fn = engines[engineName]
			if fn then
				local ok, move = pcall(fn, session, fen)
				if ok and f1(move) and f12(session, startLen) then
					if cfg.moveDelay > 0 then task.wait(cfg.moveDelay) end
					if f12(session, startLen) and f5(move) then
						stats.moves = stats.moves + 1
						stats.lastMove = move
						stats.lastEngine = engineName:match("^(.-) %(") or engineName
						stats.state = "Move sent"
						moved = true
						break
					end
				end
			end
			if not f12(session, startLen) then break end
		end

		if not moved and f12(session, startLen) then
			stats.state = "No move found, retrying"
			retryAt = os.clock() + 2
		end

		f9()
		thinking = false
	end

	local queuing = false

	function f7()
		if queuing then return end
		local App = v30 and v30.App
		local session = App and App.session

		if session and session.kind == "online" and session.over then
			if session.id and session.id ~= id then
				id = session.id
				stats.games = stats.games + 1
			end
			queuing = true
			stats.state = "Game over, re-queueing"
			f9()
			task.wait(cfg.queueDelay)
			if v28 and cfg.autoQueue and App.session == session and session.over then
				pcall(App.newGame)
			end
			task.wait(1.5)
			queuing = false
			return
		end

		if App and (not session or session.kind == "idle") and not App.searching and not App.joining then
			queuing = true
			stats.state = "Searching for a game"
			f9()
			pcall(App.startSearch, App.selectedTc)
			task.wait(3)
			queuing = false
		end
	end

	-- ===== connect to the game (if present) =====
	local waitChess = ReplicatedStorage:WaitForChild("Chess", 5)
	local waitClient = ReplicatedStorage:WaitForChild("ChessClient", 5)
	local connected = false

	if waitChess and waitClient then
		local ok1, App = pcall(function() return require(waitClient:WaitForChild("App", 5)) end)
		if ok1 and type(App) == "table" then
			local ok2, bot = pcall(function() return require(waitChess:WaitForChild("VortexBot", 5)) end)
			local ok3, eng = pcall(function() return require(waitChess:WaitForChild("Engine", 5)) end)
			v29 = ok2 and bot or nil
			v30 = { App = App }
			if ok3 then v30.Engine = eng end
			connected = true
			stats.state = "Idle"
		end
	end

	section(PAGE, connected and "AUTO-PLAY (RoChess)" or "AUTO-PLAY (RoChess - not in a Chess game)")

	toggle(PAGE, "Auto Play", "Plays your side of the board automatically.", function(on)
		cfg.autoPlay = on
		stats.state = on and "Running" or "Paused"
		f9()
	end, false)

	toggle(PAGE, "Auto Queue", "Starts the next game when the current one ends.", function(on)
		cfg.autoQueue = on
	end, false)

	toggle(PAGE, "Fallback to Local Bot", "If the cloud engine fails or times out, use the local bot.", function(on)
		cfg.fallback = on
	end, true)

	cycler(PAGE, "Engine", engineNames, cfg.engine, function(v) cfg.engine = v end)

	slider(PAGE, "Depth", 1, 20, cfg.depth, function(v) cfg.depth = math.floor(v) end, 1)
	slider(PAGE, "Think Time (s)", 1, 5, cfg.think, function(v) cfg.think = math.floor(v) end, 1)
	slider(PAGE, "Move Delay (s)", 0, 3, cfg.moveDelay, function(v) cfg.moveDelay = v end, 0.1)
	slider(PAGE, "Queue Delay (s)", 0, 10, cfg.queueDelay, function(v) cfg.queueDelay = v end, 0.5)
	slider(PAGE, "Local Bot Rating", 800, 2800, cfg.rating, function(v) cfg.rating = math.floor(v) end, 100)

	section(PAGE, "STATUS")
	local statusCard = card(PAGE, 86)
	text("State", UDim2.new(0.4, 0, 0, 18), UDim2.fromOffset(12, 7), statusCard, 12, MUTED)
	statusLbl = text(stats.state, UDim2.new(0.6, -24, 0, 18), UDim2.new(0.4, 12, 0, 7), statusCard, 12, TEXT,
		Enum.Font.RobotoMono, Enum.TextXAlignment.Right)
	text("Last move", UDim2.new(0.4, 0, 0, 18), UDim2.fromOffset(12, 33), statusCard, 12, MUTED)
	lastMoveLbl = text(stats.lastMove, UDim2.new(0.6, -24, 0, 18), UDim2.new(0.4, 12, 0, 33), statusCard, 12, TEXT,
		Enum.Font.RobotoMono, Enum.TextXAlignment.Right)
	text("Moves / games", UDim2.new(0.4, 0, 0, 18), UDim2.fromOffset(12, 59), statusCard, 12, MUTED)
	movesLbl = text("0  |  games: 0", UDim2.new(0.6, -24, 0, 18), UDim2.new(0.4, 12, 0, 59), statusCard, 12, TEXT,
		Enum.Font.RobotoMono, Enum.TextXAlignment.Right)

	if not connected then
		section(PAGE, "NOTE")
		local c = card(PAGE, 48)
		text("Not in a RoChess game", UDim2.new(1, -24, 0, 18), UDim2.fromOffset(12, 7), c, 13, TEXT, Enum.Font.GothamMedium)
		text("Join a Chess match - controls above will activate once the client modules load", UDim2.new(1, -24, 0, 14), UDim2.fromOffset(12, 26), c, 11, MUTED)
	end

	f9()

	if connected then
		task.spawn(function()
			while v28 and H.alive do
				task.wait(0.3)
				if cfg.autoPlay then
					local ok, err = pcall(f6)
					if not ok then
						thinking = false
						retryAt = os.clock() + 2
						warn("[RoChess] " .. tostring(err))
					end
				end
			end
		end)

		task.spawn(function()
			while v28 and H.alive do
				task.wait(1)
				if cfg.autoQueue then
					local ok, err = pcall(f7)
					if not ok then
						queuing = false
						warn("[RoChess] " .. tostring(err))
					end
				end
			end
		end)
	end

	H.conns[#H.conns + 1] = { Disconnect = function() v28 = false end }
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
