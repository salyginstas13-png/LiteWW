local Config = {
	CustomTitle = "",
	FallbackTitle = "Executor",
	TextColor = Color3.fromRGB(240, 240, 245),
	DefaultHue = 0,
	DefaultSat = 0,
	DefaultVal = 0.06,
	WmAlpha = 0.18,
	MenuAlpha = 0.14,
	Categories = { "Main", "Combat", "Radio", "Visuals", "Player", "Settings" },
	ConfigFolder = "CleanWatermarkHUD_Configs",
	Songs = {}
}

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local Stats = game:GetService("Stats")
local CoreGui = game:GetService("CoreGui")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")
local ContentProvider = game:GetService("ContentProvider")
local MarketplaceService = game:GetService("MarketplaceService")
local LP = Players.LocalPlayer

pcall(function() RunService:UnbindFromRenderStep("CleanWatermarkAspectRatio") end)

local function getExecName()
	if Config.CustomTitle ~= "" then return Config.CustomTitle end
	for _, fn in ipairs({ identifyexecutor, getexecutorname }) do
		if type(fn) == "function" then
			local ok, n = pcall(fn)
			if ok and type(n) == "string" and n ~= "" then
				local s = n:match("^%s*(.-)%s*$")
				return s:lower():find("arceus", 1, true) and "Arceus" or s
			end
		end
	end
	return Config.FallbackTitle
end

local function getHudParent()
	if type(gethui) == "function" then
		local ok, ui = pcall(gethui)
		if ok and typeof(ui) == "Instance" then return ui end
	end
	local ok = pcall(function() local _ = CoreGui.Name end)
	return ok and CoreGui or LP:WaitForChild("PlayerGui")
end

local hudParent = getHudParent()
for _, p in ipairs({ hudParent, workspace }) do
	local o1 = p:FindFirstChild("CleanWatermarkHUD")
	if o1 then o1:Destroy() end
	local o2 = p:FindFirstChild("CleanWatermarkRadioSound")
	if o2 then o2:Destroy() end
end

local conns = {}
local function bind(sig, fn)
	local c = sig:Connect(fn)
	table.insert(conns, c)
	return c
end

local function make(cls, props, par)
	local i = Instance.new(cls)
	for k, v in pairs(props) do i[k] = v end
	if par then i.Parent = par end
	return i
end

local function strokeCol(h, s, v)
	return Color3.fromHSV(h, s * math.min(1, v * 4), math.clamp(v + 0.18, 0.22, 1))
end

local initBg = Color3.fromHSV(Config.DefaultHue, Config.DefaultSat, Config.DefaultVal)
local initSt = strokeCol(Config.DefaultHue, Config.DefaultSat, Config.DefaultVal)

local ScreenGui = make("ScreenGui", {
	Name = "CleanWatermarkHUD",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling
}, hudParent)

-- 1. WATERMARK
local WmFrame = make("Frame", {
	Name = "Watermark",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -14, 0, 14),
	AutomaticSize = Enum.AutomaticSize.XY,
	BackgroundColor3 = initBg,
	BackgroundTransparency = Config.WmAlpha,
	BorderSizePixel = 0,
	Active = true,
	ZIndex = 20
}, ScreenGui)

make("UICorner", { CornerRadius = UDim.new(1, 0) }, WmFrame)
local WmStroke = make("UIStroke", { Color = initSt, Thickness = 1, Transparency = 0.35 }, WmFrame)
make("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12), PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6) }, WmFrame)
make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 10) }, WmFrame)

local function wmTxt(ord, txt, bold)
	return make("TextLabel", {
		LayoutOrder = ord,
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundTransparency = 1,
		Text = txt,
		TextColor3 = Config.TextColor,
		Font = bold and Enum.Font.GothamBold or Enum.Font.GothamMedium,
		TextSize = 13,
		ZIndex = 21
	}, WmFrame)
end

wmTxt(1, getExecName(), true)
local TimeLbl = wmTxt(2, "00:00", false)
local FpsLbl = wmTxt(3, "60 fps", false)
local PingLbl = wmTxt(4, "0 ms", false)

-- RADIO DYNAMIC ISLAND
local IslandFrame = make("TextButton", {
	Name = "RadioIsland",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 8),
	Size = UDim2.fromOffset(36, 14),
	BackgroundColor3 = initBg,
	BackgroundTransparency = 0.08,
	BorderSizePixel = 0,
	Text = "",
	AutoButtonColor = false,
	ClipsDescendants = true,
	Visible = false,
	ZIndex = 22
}, ScreenGui)
make("UICorner", { CornerRadius = UDim.new(1, 0) }, IslandFrame)
local IslandStroke = make("UIStroke", { Color = initSt, Thickness = 1, Transparency = 0.30 }, IslandFrame)

local islCoverWrap = make("Frame", {
	Position = UDim2.fromOffset(5, 5),
	Size = UDim2.fromOffset(24, 24),
	BackgroundColor3 = Color3.fromRGB(28, 28, 36),
	BorderSizePixel = 0,
	ZIndex = 23
}, IslandFrame)
make("UICorner", { CornerRadius = UDim.new(1, 0) }, islCoverWrap)
make("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "♪", TextColor3 = Color3.fromRGB(165, 165, 185), Font = Enum.Font.GothamBold, TextSize = 12, ZIndex = 23 }, islCoverWrap)

local islCoverImg = make("ImageLabel", {
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	Image = "",
	ScaleType = Enum.ScaleType.Crop,
	ZIndex = 24
}, islCoverWrap)
make("UICorner", { CornerRadius = UDim.new(1, 0) }, islCoverImg)

local islTitleLbl = make("TextLabel", {
	Position = UDim2.fromOffset(35, 4),
	Size = UDim2.new(1, -67, 0, 14),
	BackgroundTransparency = 1,
	Text = "No Track",
	TextColor3 = Color3.new(1, 1, 1),
	Font = Enum.Font.GothamBold,
	TextSize = 10,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextTruncate = Enum.TextTruncate.AtEnd,
	ZIndex = 23
}, IslandFrame)

local islTimeLbl = make("TextLabel", {
	Position = UDim2.fromOffset(35, 18),
	Size = UDim2.new(1, -67, 0, 11),
	BackgroundTransparency = 1,
	Text = "0:00 / 0:00",
	TextColor3 = Color3.fromRGB(175, 175, 195),
	Font = Enum.Font.GothamMedium,
	TextSize = 9,
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 23
}, IslandFrame)

local eqWrap = make("Frame", {
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -10, 0.5, 0),
	Size = UDim2.fromOffset(18, 16),
	BackgroundTransparency = 1,
	ZIndex = 23
}, IslandFrame)

local eqBars = {}
for i = 1, 4 do
	local bar = make("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, (i - 1) * 5, 0.5, 0),
		Size = UDim2.fromOffset(2.5, 4),
		BackgroundColor3 = Color3.fromRGB(235, 235, 245),
		BorderSizePixel = 0,
		ZIndex = 24
	}, eqWrap)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, bar)
	eqBars[i] = bar
end

-- 2. CLICKGUI MENU
local MenuContainer = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, ZIndex = 10 }, ScreenGui)
local pW, pH, pGap = 142, 285, 8
local totalW = (#Config.Categories * pW) + ((#Config.Categories - 1) * pGap)

local MenuWrapper = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.5, 0, 0.5, 10),
	Size = UDim2.fromOffset(totalW, pH),
	BackgroundTransparency = 1,
	ZIndex = 10
}, MenuContainer)

local MenuScale = make("UIScale", { Scale = 1 }, MenuWrapper)
local function updateScale()
	local cam = workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
	if vp.X <= 0 or vp.Y <= 0 then
		MenuScale.Scale = 1
	else
		MenuScale.Scale = math.clamp(math.min(1, (vp.X - 36) / totalW, (vp.Y - 96) / pH), 0.35, 1)
	end
end
updateScale()

local panels, strokes, dividers, tabs = {}, {}, {}, {}

for i, cat in ipairs(Config.Categories) do
	local p = make("Frame", {
		Name = cat .. "Panel",
		Size = UDim2.fromOffset(pW, pH),
		Position = UDim2.fromOffset((i - 1) * (pW + pGap), 0),
		BackgroundColor3 = initBg,
		BackgroundTransparency = Config.MenuAlpha,
		BorderSizePixel = 0,
		Active = true,
		ClipsDescendants = true,
		ZIndex = 11
	}, MenuWrapper)
	make("UICorner", { CornerRadius = UDim.new(0, 8) }, p)
	local st = make("UIStroke", { Color = initSt, Thickness = 1, Transparency = 0.35 }, p)

	local hdr = make("Frame", { Size = UDim2.new(1, 0, 0, 32), BackgroundTransparency = 1, ZIndex = 12 }, p)
	make("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = cat, TextColor3 = Config.TextColor, Font = Enum.Font.GothamBold, TextSize = 13, ZIndex = 13 }, hdr)
	local div = make("Frame", { Size = UDim2.new(1, 0, 0, 1), Position = UDim2.new(0, 0, 1, -1), BackgroundColor3 = initSt, BackgroundTransparency = 0.35, BorderSizePixel = 0, ZIndex = 13 }, hdr)

	local cnt = make("ScrollingFrame", {
		Size = UDim2.new(1, 0, 1, -32),
		Position = UDim2.fromOffset(0, 32),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 2,
		ScrollBarImageColor3 = Color3.fromRGB(95, 95, 115),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ZIndex = 12
	}, p)
	make("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), PaddingTop = UDim.new(0, 7), PaddingBottom = UDim.new(0, 8) }, cnt)
	make("UIListLayout", { FillDirection = Enum.FillDirection.Vertical, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 6) }, cnt)

	panels[i], strokes[i], dividers[i], tabs[cat] = p, st, div, cnt
end

-- 3. UI BUILDERS & CONFIG REGISTRY
local ctrls = {}
local hueKeys = {}
for i = 0, 6 do hueKeys[i + 1] = ColorSequenceKeypoint.new(i / 6, Color3.fromHSV(i / 6, 1, 1)) end
local rainbowSeq = ColorSequence.new(hueKeys)

local function addLabel(par, ord, title)
	local r = make("Frame", { LayoutOrder = ord, Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1, ZIndex = 13 }, par)
	make("TextLabel", { Size = UDim2.new(1, -22, 1, 0), BackgroundTransparency = 1, Text = title, TextColor3 = Color3.fromRGB(220, 220, 230), Font = Enum.Font.GothamBold, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 13 }, r)
	return r
end

local function addSep(par, ord)
	make("Frame", { LayoutOrder = ord, Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = Color3.fromRGB(65, 65, 80), BackgroundTransparency = 0.45, BorderSizePixel = 0, ZIndex = 13 }, par)
end

local function addSlider(par, ord, id, title, minV, maxV, defV, step, fmt, cb)
	local cur = defV
	local box = make("Frame", { LayoutOrder = ord, Size = UDim2.new(1, 0, 0, 32), BackgroundTransparency = 1, ZIndex = 13 }, par)
	local top = make("Frame", { Size = UDim2.new(1, 0, 0, 15), BackgroundTransparency = 1, ZIndex = 13 }, box)
	make("TextLabel", { Size = UDim2.new(1, -38, 1, 0), BackgroundTransparency = 1, Text = title, TextColor3 = Color3.fromRGB(220, 220, 230), Font = Enum.Font.GothamMedium, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 13 }, top)
	local vLbl = make("TextLabel", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0, 36, 1, 0), BackgroundTransparency = 1, Text = fmt and fmt(defV) or tostring(defV), TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 13 }, top)

	local trk = make("Frame", { Position = UDim2.fromOffset(0, 19), Size = UDim2.new(1, 0, 0, 8), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.86, BorderSizePixel = 0, Active = true, ZIndex = 14 }, box)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, trk)
	local a0 = math.clamp((defV - minV) / (maxV - minV), 0, 1)
	local fill = make("Frame", { Size = UDim2.fromScale(a0, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.25, BorderSizePixel = 0, ZIndex = 15 }, trk)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, fill)
	local knob = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(a0, 0.5), Size = UDim2.fromOffset(11, 11), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 16 }, trk)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, knob)

	local function setV(v, fire)
		local c = math.clamp(v, minV, maxV)
		if step and step > 0 then c = math.floor(math.clamp(math.floor((c - minV) / step + 0.5) * step + minV, minV, maxV) * 100 + 0.5) / 100 end
		cur = c
		local sa = math.clamp((c - minV) / (maxV - minV), 0, 1)
		fill.Size, knob.Position, vLbl.Text = UDim2.fromScale(sa, 1), UDim2.fromScale(sa, 0.5), fmt and fmt(c) or tostring(c)
		if fire then cb(c) end
	end

	local sl, sInp
	local function fromX(x)
		if trk.AbsoluteSize.X > 0 then setV(minV + (maxV - minV) * math.clamp((x - trk.AbsolutePosition.X) / trk.AbsoluteSize.X, 0, 1), true) end
	end
	trk.InputBegan:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
			sl, sInp, par.ScrollingEnabled = true, inp, false
			fromX(inp.Position.X)
		end
	end)
	bind(UIS.InputChanged, function(inp) if sl and inp == sInp then fromX(inp.Position.X) end end)
	bind(UIS.InputEnded, function(inp) if inp == sInp then sl, sInp, par.ScrollingEnabled = false, nil, true end end)
	if id then ctrls[id] = { get = function() return cur end, set = function(v) if type(v) == "number" then setV(v, true) end end } end
end

local function addToggle(par, ord, id, title, def, cb)
	local st = def or false
	local btn = make("TextButton", { LayoutOrder = ord, Size = UDim2.new(1, 0, 0, 23), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = st and 0.72 or 0.88, BorderSizePixel = 0, Text = "", AutoButtonColor = false, ZIndex = 14 }, par)
	make("UICorner", { CornerRadius = UDim.new(0, 5) }, btn)
	local lbl = make("TextLabel", { Size = UDim2.new(1, -34, 1, 0), Position = UDim2.fromOffset(7, 0), BackgroundTransparency = 1, Text = title, TextColor3 = st and Color3.new(1, 1, 1) or Color3.fromRGB(185, 185, 200), Font = Enum.Font.GothamMedium, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 15 }, btn)
	local pill = make("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0), Size = UDim2.fromOffset(22, 12), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = st and 0.35 or 0.80, BorderSizePixel = 0, ZIndex = 15 }, btn)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, pill)
	local knob = make("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = st and UDim2.new(1, -10, 0.5, 0) or UDim2.new(0, 2, 0.5, 0), Size = UDim2.fromOffset(8, 8), BackgroundColor3 = st and Color3.new(1, 1, 1) or Color3.fromRGB(160, 160, 175), BorderSizePixel = 0, ZIndex = 16 }, pill)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, knob)

	local function setS(v, fire)
		st = v and true or false
		btn.BackgroundTransparency = st and 0.72 or 0.88
		lbl.TextColor3 = st and Color3.new(1, 1, 1) or Color3.fromRGB(185, 185, 200)
		pill.BackgroundTransparency = st and 0.35 or 0.80
		knob.Position = st and UDim2.new(1, -10, 0.5, 0) or UDim2.new(0, 2, 0.5, 0)
		knob.BackgroundColor3 = st and Color3.new(1, 1, 1) or Color3.fromRGB(160, 160, 175)
		if fire then cb(st) end
	end

	btn.Activated:Connect(function() setS(not st, true) end)
	if id then ctrls[id] = { get = function() return st end, set = function(v) setS(v, true) end } end
end

local function addPicker(par, ord, id, title, bH, dH, dS, dV, onCol)
	local cH, cS, cV = dH, dS, dV
	local hdr = addLabel(par, ord, title)
	local prev = make("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromScale(1, 0.5), Size = UDim2.fromOffset(14, 14), BackgroundColor3 = Color3.fromHSV(cH, cS, cV), BorderSizePixel = 0, ZIndex = 14 }, hdr)
	make("UICorner", { CornerRadius = UDim.new(0, 4) }, prev)
	make("UIStroke", { Color = Color3.fromRGB(130, 130, 150), Thickness = 1 }, prev)

	local box = make("Frame", { LayoutOrder = ord + 1, Size = UDim2.new(1, 0, 0, bH), BackgroundColor3 = Color3.fromHSV(cH, 1, 1), BorderSizePixel = 0, Active = true, ClipsDescendants = true, ZIndex = 14 }, par)
	make("UICorner", { CornerRadius = UDim.new(0, 5) }, box)
	local sL = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 15 }, box)
	make("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) }) }, sL)
	local vL = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, ZIndex = 16 }, box)
	make("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0) }) }, vL)

	local dot = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(cS, 1 - cV), Size = UDim2.fromOffset(8, 8), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.2, BorderSizePixel = 0, ZIndex = 17 }, box)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, dot)
	make("UIStroke", { Color = Color3.fromRGB(15, 15, 20), Thickness = 1.5 }, dot)

	local bar = make("Frame", { LayoutOrder = ord + 2, Size = UDim2.new(1, 0, 0, 12), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Active = true, ZIndex = 14 }, par)
	make("UICorner", { CornerRadius = UDim.new(0, 4) }, bar)
	make("UIGradient", { Color = rainbowSeq }, bar)
	local knob = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(cH, 0.5), Size = UDim2.new(0, 4, 1, 2), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 15 }, bar)

	local function sync()
		local col = Color3.fromHSV(cH, cS, cV)
		box.BackgroundColor3 = Color3.fromHSV(cH, 1, 1)
		dot.Position = UDim2.fromScale(cS, 1 - cV)
		knob.Position = UDim2.fromScale(cH, 0.5)
		prev.BackgroundColor3 = col
		onCol(col, cH, cS, cV)
	end

	if id then
		ctrls[id] = {
			get = function() return { h = cH, s = cS, v = cV } end,
			set = function(t)
				if type(t) == "table" and type(t.h) == "number" and type(t.s) == "number" and type(t.v) == "number" then
					cH, cS, cV = math.clamp(t.h, 0, 1), math.clamp(t.s, 0, 1), math.clamp(t.v, 0, 1)
					sync()
				end
			end
		}
	end

	local dB, dH2, pI
	box.InputBegan:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
			dB, pI, par.ScrollingEnabled = true, inp, false
			cS = math.clamp((inp.Position.X - box.AbsolutePosition.X) / box.AbsoluteSize.X, 0, 1)
			cV = 1 - math.clamp((inp.Position.Y - box.AbsolutePosition.Y) / box.AbsoluteSize.Y, 0, 1)
			sync()
		end
	end)
	bar.InputBegan:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
			dH2, pI, par.ScrollingEnabled = true, inp, false
			cH = math.clamp((inp.Position.X - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
			sync()
		end
	end)
	bind(UIS.InputChanged, function(inp)
		if inp == pI then
			if dB and box.AbsoluteSize.X > 0 then
				cS = math.clamp((inp.Position.X - box.AbsolutePosition.X) / box.AbsoluteSize.X, 0, 1)
				cV = 1 - math.clamp((inp.Position.Y - box.AbsolutePosition.Y) / box.AbsoluteSize.Y, 0, 1)
				sync()
			elseif dH2 and bar.AbsoluteSize.X > 0 then
				cH = math.clamp((inp.Position.X - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
				sync()
			end
		end
	end)
	bind(UIS.InputEnded, function(inp)
		if inp == pI then dB, dH2, pI, par.ScrollingEnabled = false, false, nil, true end
	end)
end

-- SHARED FLY, AIMBOT & LIGHTING/OPTIMIZATION HELPERS
local pState = { ws = 16, jp = 50, fs = 50, fly = false, inf = false, noclip = false, antifling = false }
local fGyro, fVel

local aimState = {
	enabled = false,
	smoothness = 1,
	showCircle = false,
	circleColor = Color3.fromRGB(255, 255, 255),
	fillCircle = false,
	fillOpacity = 20,
	radius = 100
}

local noShadowsOn = false
local fullbrightOn = false
local fpsBoostOn = false
local pingOptOn = false
local aspectOn = false
local aspectScale = 0.75

local origCastShadow = setmetatable({}, { __mode = "k" })
local origGlobalShadows = Lighting.GlobalShadows
local origLightProps = {
	Brightness = Lighting.Brightness,
	Ambient = Lighting.Ambient,
	OutdoorAmbient = Lighting.OutdoorAmbient,
	ColorShift_Top = Lighting.ColorShift_Top,
	ColorShift_Bottom = Lighting.ColorShift_Bottom,
	ClockTime = Lighting.ClockTime,
	FogEnd = Lighting.FogEnd
}
local origFpsLight = {
	EnvironmentDiffuseScale = Lighting.EnvironmentDiffuseScale,
	EnvironmentSpecularScale = Lighting.EnvironmentSpecularScale,
	Technology = Lighting.Technology
}
local disabledPostFx = setmetatable({}, { __mode = "k" })
local disabledParticles = setmetatable({}, { __mode = "k" })
local origWater = nil
local origQualityLevel = nil

local function getRoot(char)
	return char and (char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Torso") or char:FindFirstChild("UpperTorso"))
end

local function isFirstPerson(cam, myChar)
	if not cam or not myChar then return false end
	if cam.CameraType == Enum.CameraType.Scriptable then return false end
	local head = myChar:FindFirstChild("Head")
	if head and (cam.CFrame.Position - head.Position).Magnitude <= 1.8 then
		return true
	end
	if (cam.CFrame.Position - cam.Focus.Position).Magnitude <= 1.2 then
		return true
	end
	return LP.CameraMode == Enum.CameraMode.LockFirstPerson and (not head or (cam.CFrame.Position - head.Position).Magnitude <= 2.5)
end

-- AIMBOT CIRCLE OVERLAY (ZIndex 1, below MenuContainer ZIndex 10+)
local AimCircleFrame = make("Frame", {
	Name = "AimbotCircle",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(aimState.radius * 2, aimState.radius * 2),
	BackgroundColor3 = aimState.circleColor,
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	Visible = false,
	ZIndex = 1
}, ScreenGui)
make("UICorner", { CornerRadius = UDim.new(1, 0) }, AimCircleFrame)
local AimCircleStroke = make("UIStroke", {
	Color = aimState.circleColor,
	Thickness = 1.6,
	Transparency = 0.15
}, AimCircleFrame)

local function updateAimCircle()
	AimCircleFrame.Visible = aimState.showCircle
	AimCircleFrame.Size = UDim2.fromOffset(aimState.radius * 2, aimState.radius * 2)
	AimCircleFrame.BackgroundColor3 = aimState.circleColor
	AimCircleStroke.Color = aimState.circleColor
	if aimState.fillCircle then
		AimCircleFrame.BackgroundTransparency = 1 - (math.clamp(aimState.fillOpacity, 0, 100) / 100)
	else
		AimCircleFrame.BackgroundTransparency = 1
	end
end
updateAimCircle()

local function isSameTeam(plrA, plrB)
	if not plrA or not plrB then return false end
	if plrA == plrB then return true end
	local sA = plrA:FindFirstChild("Status")
	local sB = plrB:FindFirstChild("Status")
	local tA = sA and sA:FindFirstChild("Team")
	local tB = sB and sB:FindFirstChild("Team")
	if tA and tB and tA:IsA("StringValue") and tB:IsA("StringValue") and #tA.Value > 0 and #tB.Value > 0 then
		return tA.Value == tB.Value
	end
	if plrA.Team ~= nil and plrB.Team ~= nil then
		return plrA.Team == plrB.Team
	end
	if not plrA.Neutral and not plrB.Neutral and plrA.TeamColor == plrB.TeamColor then
		return true
	end
	return false
end

local aimRayParams = RaycastParams.new()
aimRayParams.FilterType = Enum.RaycastFilterType.Exclude
aimRayParams.IgnoreWater = true

local function isAimTargetVisible(origin, targetPart, localChar, targetChar, cam)
	local filter = {}
	if localChar then table.insert(filter, localChar) end
	if cam then table.insert(filter, cam) end
	for _, ignName in ipairs({ "Ray_Ignore", "RayIgnore", "Ignore", "Debris", "Bullets", "Effects" }) do
		local f = workspace:FindFirstChild(ignName)
		if f then table.insert(filter, f) end
	end
	aimRayParams.FilterDescendantsInstances = filter
	local curOrigin = origin
	for _ = 1, 4 do
		local dir = targetPart.Position - curOrigin
		if dir.Magnitude < 0.05 then return true end
		local res = workspace:Raycast(curOrigin, dir, aimRayParams)
		if not res then return true end
		local hit = res.Instance
		if not hit then return true end
		if targetChar and hit:IsDescendantOf(targetChar) then return true end
		if (hit.Transparency >= 0.9 and not hit.CanCollide) or hit.Name == "Clip" or hit.Name == "Glass" then
			table.insert(filter, hit)
			aimRayParams.FilterDescendantsInstances = filter
			curOrigin = res.Position + (dir.Unit * 0.05)
		else
			return false
		end
	end
	return false
end

local function getClosestAimTarget()
	local cam = workspace.CurrentCamera
	local myChar = LP.Character
	local myRoot = getRoot(myChar)
	if not cam or not myRoot then return nil end

	local camOrigin = cam.CFrame.Position
	local vpCenter = Vector2.new(cam.ViewportSize.X * 0.5, cam.ViewportSize.Y * 0.5)
	local closestPos, closestDist = nil, math.huge

	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LP and not isSameTeam(plr, LP) then
			local ch = plr.Character
			local hum = ch and ch:FindFirstChildOfClass("Humanoid")
			local hrp = getRoot(ch)
			local head = ch and ch:FindFirstChild("Head")
			local targetPart = head or hrp
			if ch and hum and hum.Health > 0 and hrp and targetPart then
				local hpAttr = ch:GetAttribute("Health") or ch:GetAttribute("HP") or plr:GetAttribute("Health") or plr:GetAttribute("HP")
				if type(hpAttr) == "number" and hpAttr <= 0 then continue end

				local sp, onScreen = cam:WorldToViewportPoint(targetPart.Position)
				if onScreen and sp.Z > 0.1 then
					local screenDist = (Vector2.new(sp.X, sp.Y) - vpCenter).Magnitude
					if screenDist <= aimState.radius then
						local worldDist = (hrp.Position - myRoot.Position).Magnitude
						if worldDist < closestDist and worldDist < 400 then
							if isAimTargetVisible(camOrigin, targetPart, myChar, ch, cam) then
								closestDist = worldDist
								closestPos = targetPart.Position
							end
						end
					end
				end
			end
		end
	end
	return closestPos
end

local function stopFly()
	if fGyro then fGyro:Destroy() fGyro = nil end
	if fVel then fVel:Destroy() fVel = nil end
	local h = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
	if h then h.PlatformStand = false end
end

local function startFly()
	stopFly()
	local c = LP.Character
	local r = getRoot(c)
	local h = c and c:FindFirstChildOfClass("Humanoid")
	if not r or not h then return end
	h.PlatformStand = true
	fGyro = make("BodyGyro", { P = 9e4, maxTorque = Vector3.new(9e9, 9e9, 9e9), cframe = r.CFrame }, r)
	fVel = make("BodyVelocity", { velocity = Vector3.zero, maxForce = Vector3.new(9e9, 9e9, 9e9) }, r)
end

local function applyNoShadowsPart(obj)
	if obj:IsA("BasePart") then
		if origCastShadow[obj] == nil then
			origCastShadow[obj] = obj.CastShadow
		end
		obj.CastShadow = false
	end
end

local function setNoShadows(on)
	noShadowsOn = on
	if on then
		origGlobalShadows = Lighting.GlobalShadows
		Lighting.GlobalShadows = false
		task.spawn(function()
			local desc = workspace:GetDescendants()
			for i = 1, #desc do
				if not noShadowsOn then break end
				applyNoShadowsPart(desc[i])
				if i % 300 == 0 then task.wait() end
			end
		end)
	else
		if not fullbrightOn and not fpsBoostOn then
			Lighting.GlobalShadows = origGlobalShadows
		end
		for pt, was in pairs(origCastShadow) do
			if pt and pt.Parent and pt:IsA("BasePart") then
				pt.CastShadow = was
			end
		end
		table.clear(origCastShadow)
	end
end

local function setFullbright(on)
	fullbrightOn = on
	if on then
		origLightProps.Brightness = Lighting.Brightness
		origLightProps.Ambient = Lighting.Ambient
		origLightProps.OutdoorAmbient = Lighting.OutdoorAmbient
		origLightProps.ColorShift_Top = Lighting.ColorShift_Top
		origLightProps.ColorShift_Bottom = Lighting.ColorShift_Bottom
		origLightProps.ClockTime = Lighting.ClockTime
		origLightProps.FogEnd = Lighting.FogEnd
		Lighting.GlobalShadows = false
		Lighting.Brightness = 2
		Lighting.Ambient = Color3.new(1, 1, 1)
		Lighting.OutdoorAmbient = Color3.new(1, 1, 1)
		Lighting.ColorShift_Top = Color3.new(1, 1, 1)
		Lighting.ColorShift_Bottom = Color3.new(1, 1, 1)
		Lighting.ClockTime = 14
		Lighting.FogEnd = 1e9
	else
		Lighting.Brightness = origLightProps.Brightness
		Lighting.Ambient = origLightProps.Ambient
		Lighting.OutdoorAmbient = origLightProps.OutdoorAmbient
		Lighting.ColorShift_Top = origLightProps.ColorShift_Top
		Lighting.ColorShift_Bottom = origLightProps.ColorShift_Bottom
		Lighting.ClockTime = origLightProps.ClockTime
		Lighting.FogEnd = origLightProps.FogEnd
		if not noShadowsOn and not fpsBoostOn then
			Lighting.GlobalShadows = origGlobalShadows
		end
	end
end

local function optimizeDescendantNoTextures(obj)
	if obj:IsA("BasePart") then
		if origCastShadow[obj] == nil then origCastShadow[obj] = obj.CastShadow end
		obj.CastShadow = false
	elseif obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Beam") or obj:IsA("Fire") or obj:IsA("Smoke") or obj:IsA("Sparkles") or obj:IsA("PointLight") or obj:IsA("SpotLight") or obj:IsA("SurfaceLight") then
		if disabledParticles[obj] == nil then disabledParticles[obj] = obj.Enabled end
		obj.Enabled = false
	end
end

local function setFpsBoost(on)
	fpsBoostOn = on
	if on then
		origFpsLight.EnvironmentDiffuseScale = Lighting.EnvironmentDiffuseScale
		origFpsLight.EnvironmentSpecularScale = Lighting.EnvironmentSpecularScale
		origFpsLight.Technology = Lighting.Technology
		Lighting.GlobalShadows = false
		Lighting.EnvironmentDiffuseScale = 0
		Lighting.EnvironmentSpecularScale = 0
		pcall(function() Lighting.Technology = Enum.Technology.Compatibility end)

		for _, v in ipairs(Lighting:GetChildren()) do
			if (v:IsA("PostEffect") or v:IsA("Atmosphere") or v:IsA("Clouds")) then
				local ok, en = pcall(function() return v.Enabled end)
				if ok and en then
					disabledPostFx[v] = true
					pcall(function() v.Enabled = false end)
				end
			end
		end

		local terrain = workspace:FindFirstChildOfClass("Terrain")
		if terrain then
			origWater = {
				WaveSize = terrain.WaterWaveSize,
				WaveSpeed = terrain.WaterWaveSpeed,
				Reflectance = terrain.WaterReflectance,
				Transparency = terrain.WaterTransparency
			}
			terrain.WaterWaveSize = 0
			terrain.WaterWaveSpeed = 0
			terrain.WaterReflectance = 0
			terrain.WaterTransparency = 0
		end

		pcall(function()
			local r = settings().Rendering
			if origQualityLevel == nil then origQualityLevel = r.QualityLevel end
			r.QualityLevel = 1
			r.EnableFRM = false
			r.AutoFRMLevel = 0
		end)

		task.spawn(function()
			local desc = workspace:GetDescendants()
			for i = 1, #desc do
				if not fpsBoostOn then break end
				optimizeDescendantNoTextures(desc[i])
				if i % 300 == 0 then task.wait() end
			end
		end)
	else
		Lighting.EnvironmentDiffuseScale = origFpsLight.EnvironmentDiffuseScale
		Lighting.EnvironmentSpecularScale = origFpsLight.EnvironmentSpecularScale
		pcall(function() Lighting.Technology = origFpsLight.Technology end)
		if not noShadowsOn and not fullbrightOn then
			Lighting.GlobalShadows = origGlobalShadows
		end
		for v in pairs(disabledPostFx) do
			if v and v.Parent then pcall(function() v.Enabled = true end) end
		end
		table.clear(disabledPostFx)
		for obj, wasEn in pairs(disabledParticles) do
			if obj and obj.Parent then pcall(function() obj.Enabled = wasEn end) end
		end
		table.clear(disabledParticles)
		if not noShadowsOn then
			for pt, was in pairs(origCastShadow) do
				if pt and pt.Parent and pt:IsA("BasePart") then pt.CastShadow = was end
			end
			table.clear(origCastShadow)
		end
		local terrain = workspace:FindFirstChildOfClass("Terrain")
		if terrain and origWater then
			terrain.WaterWaveSize = origWater.WaveSize
			terrain.WaterWaveSpeed = origWater.WaveSpeed
			terrain.WaterReflectance = origWater.Reflectance
			terrain.WaterTransparency = origWater.Transparency
			origWater = nil
		end
		pcall(function()
			local r = settings().Rendering
			if origQualityLevel ~= nil then
				r.QualityLevel = origQualityLevel
				origQualityLevel = nil
			end
			r.EnableFRM = true
		end)
	end
end

local function setPingOptimization(on)
	pingOptOn = on
	pcall(function()
		local net = settings():FindFirstChild("Network")
		if net then net.IncomingReplicationLag = 0 end
	end)
	pcall(function()
		if type(setoutgoingkbpslimit) == "function" then
			setoutgoingkbpslimit(on and 0 or 1000)
		end
	end)
	if on then
		pcall(function()
			local r = getRoot(LP.Character)
			if r then LP.ReplicationFocus = r end
		end)
	else
		pcall(function() LP.ReplicationFocus = nil end)
	end
end

local function setAspectRatio(on)
	aspectOn = on
	pcall(function() RunService:UnbindFromRenderStep("CleanWatermarkAspectRatio") end)
	if on then
		RunService:BindToRenderStep("CleanWatermarkAspectRatio", Enum.RenderPriority.Camera.Value + 5, function()
			if not aspectOn then return end
			local cam = workspace.CurrentCamera
			if cam then
				cam.CFrame = cam.CFrame * CFrame.new(0, 0, 0, 1, 0, 0, 0, aspectScale, 0, 0, 0, 1)
			end
		end)
	end
end

bind(workspace.DescendantAdded, function(d)
	if noShadowsOn then applyNoShadowsPart(d) end
	if fpsBoostOn then optimizeDescendantNoTextures(d) end
end)

-- 4. MAIN TAB (MY FPS, MY PING, SERVER ONLINE + PING OPTIMIZATION, INJECTORS)
local mainFpsLbl, mainPingLbl, mainSrvLbl
do
	local mTab = tabs["Main"]

	local function statCard(ord, title, initVal)
		local c = make("Frame", {
			LayoutOrder = ord,
			Size = UDim2.new(1, 0, 0, 33),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.90,
			BorderSizePixel = 0,
			ZIndex = 13
		}, mTab)
		make("UICorner", { CornerRadius = UDim.new(0, 5) }, c)
		make("TextLabel", {
			Position = UDim2.fromOffset(8, 3),
			Size = UDim2.new(1, -16, 0, 12),
			BackgroundTransparency = 1,
			Text = title,
			TextColor3 = Color3.fromRGB(165, 165, 180),
			Font = Enum.Font.GothamMedium,
			TextSize = 10,
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 14
		}, c)
		return make("TextLabel", {
			Position = UDim2.fromOffset(8, 15),
			Size = UDim2.new(1, -16, 0, 15),
			BackgroundTransparency = 1,
			Text = initVal,
			TextColor3 = Color3.new(1, 1, 1),
			Font = Enum.Font.GothamBold,
			TextSize = 12,
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 14
		}, c)
	end

	mainFpsLbl = statCard(1, "My Fps", "60")
	mainPingLbl = statCard(2, "My Ping", "0")
	mainSrvLbl = statCard(3, "Server Online", #Players:GetPlayers() .. "/" .. Players.MaxPlayers)

	addSep(mTab, 4)

	addToggle(mTab, 5, "PingOptimization", "Ping Optimization", false, function(on)
		setPingOptimization(on)
	end)

	addSep(mTab, 6)

	local function makeActionBtn(ord, text, fn)
		local b = make("TextButton", {
			LayoutOrder = ord,
			Size = UDim2.new(1, 0, 0, 24),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.82,
			BorderSizePixel = 0,
			Text = text,
			TextColor3 = Color3.new(1, 1, 1),
			Font = Enum.Font.GothamBold,
			TextSize = 10,
			ZIndex = 14
		}, mTab)
		make("UICorner", { CornerRadius = UDim.new(0, 5) }, b)
		b.Activated:Connect(function() fn(b) end)
	end

	local function loadExternal(btn, baseText, urls)
		if btn.Text == "Loading..." then return end
		btn.Text = "Loading..."
		task.spawn(function()
			local okRun = false
			for _, u in ipairs(urls) do
				local ok, src = pcall(function() return game:HttpGet(u) end)
				if ok and type(src) == "string" and #src > 10 then
					local fn = loadstring(src)
					if type(fn) == "function" then
						task.spawn(fn)
						okRun = true
						break
					end
				end
			end
			btn.Text = okRun and "Injected!" or "Failed"
			task.wait(1.5)
			if btn and btn.Parent then btn.Text = baseText end
		end)
	end

	makeActionBtn(7, "Inject Infinite Yield", function(b)
		loadExternal(b, "Inject Infinite Yield", {
			"https://raw.githubusercontent.com/EdgeIY/infiniteyield/master/source"
		})
	end)

	makeActionBtn(8, "Inject Dex", function(b)
		loadExternal(b, "Inject Dex", {
			"https://raw.githubusercontent.com/infyiff/backup/main/dex.lua",
			"https://raw.githubusercontent.com/Babyhamsta/RBLX_Scripts/main/Universal/BypassedDarkDexV3.lua"
		})
	end)
end

-- 5. COMBAT TAB (AIMBOT, SHOW AIMBOT CIRCLE, AIMBOT CIRCLE COLOR, ЗАЛИВАТЬ КРУГ, СИЛА ЗАЛИВКИ КРУГА)
do
	local cTab = tabs["Combat"]

	addToggle(cTab, 1, "Aimbot", "Aimbot", false, function(on)
		aimState.enabled = on
	end)

	addToggle(cTab, 2, "ShowAimbotCircle", "Show Aimbot Circle", false, function(on)
		aimState.showCircle = on
		updateAimCircle()
	end)

	addPicker(cTab, 3, "AimbotCircleColor", "Aimbot Circle Color", 58, 0, 0, 1, function(col)
		aimState.circleColor = col
		updateAimCircle()
	end)

	addToggle(cTab, 6, "FillAimbotCircle", "Заливать Круг", false, function(on)
		aimState.fillCircle = on
		updateAimCircle()
	end)

	addSlider(cTab, 7, "AimbotCircleFillOpacity", "Сила Заливки Круга", 0, 100, 20, 1, function(v)
		return tostring(v) .. "%"
	end, function(v)
		aimState.fillOpacity = v
		updateAimCircle()
	end)
end

-- 6. VISUALS TAB (FPS BOOST, NO SHADOWS, FULLBRIGHT, ASPECT RATIO)
do
	local vTab = tabs["Visuals"]

	addToggle(vTab, 1, "FpsBoost", "Fps Boost", false, function(on)
		setFpsBoost(on)
	end)

	addToggle(vTab, 2, "NoShadows", "No Shadows", false, function(on)
		setNoShadows(on)
	end)

	addToggle(vTab, 3, "Fullbright", "Fullbright", false, function(on)
		setFullbright(on)
	end)

	addSep(vTab, 4)

	addToggle(vTab, 5, "AspectRatio", "Aspect Ratio", false, function(on)
		setAspectRatio(on)
	end)

	addSlider(vTab, 6, "AspectRatioScale", "Ratio Stretch", 0.50, 1.00, 0.75, 0.01, function(v)
		return string.format("%.2f", v)
	end, function(v)
		aspectScale = v
	end)
end

-- 7. RADIO TAB & RADIO ISLAND
local radioSound = make("Sound", {
	Name = "CleanWatermarkRadioSound",
	Volume = 0.7,
	Looped = false
}, workspace)

local curSongIdx = 1
local autoPlayAgain = false
local radioIslandOn = false
local islandShown = false
local hasStartedSong = false
local shouldPlay = false
local isPaused = false
local isLoading = false
local loadFailed = false
local loadToken = 0
local seeking = false

local seekFill, seekKnob, timePosLbl, statusLbl

local function fmtTime(s)
	s = math.max(0, math.floor(s or 0))
	return string.format("%d:%02d", math.floor(s / 60), s % 60)
end

local function replayTrackNow()
	if radioSound.SoundId == "" or isLoading or loadFailed then return end
	hasStartedSong = true
	shouldPlay = true
	isPaused = false
	radioSound.TimePosition = 0
	radioSound:Play()
end

local function setIslandVisible(show)
	if show == islandShown then return end
	islandShown = show
	if show then
		IslandFrame.Visible = true
		TweenService:Create(IslandFrame, TweenInfo.new(0.26, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Size = UDim2.fromOffset(182, 34),
			Position = UDim2.new(0.5, 0, 0, 10)
		}):Play()
	else
		local tw = TweenService:Create(IslandFrame, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Size = UDim2.fromOffset(36, 14),
			Position = UDim2.new(0.5, 0, 0, 6)
		})
		tw:Play()
		tw.Completed:Connect(function()
			if not islandShown and IslandFrame then
				IslandFrame.Visible = false
			end
		end)
	end
end

IslandFrame.Activated:Connect(function()
	if not hasStartedSong or radioSound.SoundId == "" then return end
	if radioSound.IsPlaying then
		shouldPlay = false
		isPaused = true
		radioSound:Pause()
	else
		shouldPlay = true
		isPaused = false
		local len = radioSound.TimeLength
		if len > 0 and radioSound.TimePosition >= len - 0.1 then
			radioSound.TimePosition = 0
		end
		radioSound:Resume()
		if not radioSound.IsPlaying then
			radioSound:Play()
		end
	end
end)

do
	local rTab = tabs["Radio"]
	local firstSong = Config.Songs[1]

	local card = make("Frame", {
		LayoutOrder = 1,
		Size = UDim2.new(1, 0, 0, 96),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.90,
		BorderSizePixel = 0,
		ZIndex = 13
	}, rTab)
	make("UICorner", { CornerRadius = UDim.new(0, 6) }, card)

	local coverWrap = make("Frame", {
		Position = UDim2.fromOffset(6, 6),
		Size = UDim2.fromOffset(40, 40),
		BackgroundColor3 = Color3.fromRGB(28, 28, 36),
		BorderSizePixel = 0,
		ZIndex = 14
	}, card)
	make("UICorner", { CornerRadius = UDim.new(0, 5) }, coverWrap)
	make("UIStroke", { Color = Color3.fromRGB(80, 80, 95), Thickness = 1, Transparency = 0.4 }, coverWrap)

	make("TextLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = "♪",
		TextColor3 = Color3.fromRGB(160, 160, 180),
		Font = Enum.Font.GothamBold,
		TextSize = 18,
		ZIndex = 14
	}, coverWrap)

	local coverImg = make("ImageLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Image = firstSong and ("rbxthumb://type=Asset&id=" .. firstSong.id .. "&w=150&h=150") or "",
		ScaleType = Enum.ScaleType.Crop,
		ZIndex = 15
	}, coverWrap)
	make("UICorner", { CornerRadius = UDim.new(0, 5) }, coverImg)

	local songTitleLbl = make("TextLabel", {
		Position = UDim2.fromOffset(52, 7),
		Size = UDim2.new(1, -58, 0, 14),
		BackgroundTransparency = 1,
		Text = firstSong and firstSong.name or "No Track",
		TextColor3 = Color3.new(1, 1, 1),
		Font = Enum.Font.GothamBold,
		TextSize = 11,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 14
	}, card)

	statusLbl = make("TextLabel", {
		Position = UDim2.fromOffset(52, 22),
		Size = UDim2.new(1, -58, 0, 11),
		BackgroundTransparency = 1,
		Text = "Stopped",
		TextColor3 = Color3.fromRGB(165, 165, 180),
		Font = Enum.Font.GothamMedium,
		TextSize = 9,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 14
	}, card)

	timePosLbl = make("TextLabel", {
		Position = UDim2.fromOffset(52, 34),
		Size = UDim2.new(1, -58, 0, 11),
		BackgroundTransparency = 1,
		Text = "0:00 / 0:00",
		TextColor3 = Color3.fromRGB(195, 195, 210),
		Font = Enum.Font.GothamMedium,
		TextSize = 9,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 14
	}, card)

	local seekHit = make("Frame", {
		Position = UDim2.fromOffset(6, 51),
		Size = UDim2.new(1, -12, 0, 14),
		BackgroundTransparency = 1,
		Active = true,
		ZIndex = 14
	}, card)

	local seekTrk = make("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.new(1, 0, 0, 5),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.85,
		BorderSizePixel = 0,
		ZIndex = 14
	}, seekHit)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, seekTrk)

	seekFill = make("Frame", {
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.2,
		BorderSizePixel = 0,
		ZIndex = 15
	}, seekTrk)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, seekFill)

	seekKnob = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.fromOffset(9, 9),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		ZIndex = 16
	}, seekTrk)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, seekKnob)

	local seekInp
	local function seekFromX(x)
		if seekTrk.AbsoluteSize.X <= 0 then return end
		local a = math.clamp((x - seekTrk.AbsolutePosition.X) / seekTrk.AbsoluteSize.X, 0, 1)
		seekFill.Size = UDim2.fromScale(a, 1)
		seekKnob.Position = UDim2.fromScale(a, 0.5)
		if radioSound.TimeLength > 0 then
			radioSound.TimePosition = a * radioSound.TimeLength
		end
	end

	seekHit.InputBegan:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
			seeking, seekInp, rTab.ScrollingEnabled = true, inp, false
			seekFromX(inp.Position.X)
		end
	end)
	bind(UIS.InputChanged, function(inp)
		if seeking and inp == seekInp then seekFromX(inp.Position.X) end
	end)
	bind(UIS.InputEnded, function(inp)
		if inp == seekInp then seeking, seekInp, rTab.ScrollingEnabled = false, nil, true end
	end)

	local btnRow = make("Frame", {
		Position = UDim2.fromOffset(6, 69),
		Size = UDim2.new(1, -12, 0, 21),
		BackgroundTransparency = 1,
		ZIndex = 14
	}, card)

	local function makeCtrlBtn(pos, label, fn)
		local b = make("TextButton", {
			Position = pos,
			Size = UDim2.fromScale(0.48, 1),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.82,
			BorderSizePixel = 0,
			Text = label,
			TextColor3 = Color3.new(1, 1, 1),
			Font = Enum.Font.GothamBold,
			TextSize = 10,
			ZIndex = 15
		}, btnRow)
		make("UICorner", { CornerRadius = UDim.new(0, 5) }, b)
		b.Activated:Connect(fn)
	end

	local idBox = make("TextBox", {
		LayoutOrder = 6,
		Size = UDim2.new(1, 0, 0, 21),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.88,
		BorderSizePixel = 0,
		Text = firstSong and firstSong.id or "",
		PlaceholderText = "Audio ID...",
		TextColor3 = Color3.new(1, 1, 1),
		PlaceholderColor3 = Color3.fromRGB(145, 145, 160),
		Font = Enum.Font.GothamMedium,
		TextSize = 10,
		ClearTextOnFocus = false,
		ZIndex = 14
	}, rTab)
	make("UICorner", { CornerRadius = UDim.new(0, 5) }, idBox)
	make("UIPadding", { PaddingLeft = UDim.new(0, 7), PaddingRight = UDim.new(0, 7) }, idBox)

	local songBtns = {}
	local function playAssetId(rawId, displayName, autoStart)
		local cleanId = tostring(rawId):match("%d+")
		if not cleanId then return end

		loadToken += 1
		local tok = loadToken
		shouldPlay = false
		isPaused = false
		loadFailed = false
		isLoading = true

		local title = displayName or ("ID: " .. cleanId)
		local thumb = "rbxthumb://type=Asset&id=" .. cleanId .. "&w=150&h=150"
		songTitleLbl.Text = title
		islTitleLbl.Text = title
		coverImg.Image = thumb
		islCoverImg.Image = thumb
		idBox.Text = cleanId
		seekFill.Size = UDim2.fromScale(0, 1)
		seekKnob.Position = UDim2.fromScale(0, 0.5)

		radioSound:Stop()
		radioSound.SoundId = "rbxassetid://" .. cleanId
		radioSound.TimePosition = 0

		if not displayName then
			task.spawn(function()
				local ok, info = pcall(function()
					return MarketplaceService:GetProductInfo(tonumber(cleanId))
				end)
				if loadToken == tok and ok and type(info) == "table" and type(info.Name) == "string" and info.Name ~= "" then
					songTitleLbl.Text = info.Name
					islTitleLbl.Text = info.Name
				end
			end)
		end

		task.spawn(function()
			pcall(function()
				ContentProvider:PreloadAsync({ radioSound })
			end)
			if loadToken ~= tok then return end
			isLoading = false
			if radioSound.TimeLength <= 0 and not radioSound.IsLoaded then
				loadFailed = true
			elseif autoStart then
				hasStartedSong = true
				shouldPlay = true
				radioSound:Play()
			end
		end)
	end

	local function selectSong(idx, autoStart)
		local song = Config.Songs[idx]
		if not song then return end
		curSongIdx = idx
		for i, entry in ipairs(songBtns) do
			local act = (i == idx)
			entry.btn.BackgroundTransparency = act and 0.65 or 0.88
			entry.lbl.TextColor3 = act and Color3.new(1, 1, 1) or Color3.fromRGB(175, 175, 190)
			entry.dot.BackgroundTransparency = act and 0 or 0.75
		end
		playAssetId(song.id, song.name, autoStart)
	end

	idBox.FocusLost:Connect(function()
		local cleanId = idBox.Text:match("%d+")
		if cleanId then
			local matchedName = nil
			for _, s in ipairs(Config.Songs) do
				if s.id == cleanId then matchedName = s.name break end
			end
			playAssetId(cleanId, matchedName, true)
		end
	end)

	makeCtrlBtn(UDim2.fromScale(0, 0), "Stop", function()
		shouldPlay = false
		if radioSound.IsPlaying then
			radioSound:Pause()
			isPaused = true
		else
			radioSound:Stop()
			isPaused = false
		end
	end)

	makeCtrlBtn(UDim2.fromScale(0.52, 0), "Continue", function()
		if radioSound.SoundId == "" then
			local cleanId = idBox.Text:match("%d+")
			if cleanId then
				playAssetId(cleanId, nil, true)
			elseif Config.Songs[curSongIdx] then
				selectSong(curSongIdx, true)
			end
		elseif radioSound.TimeLength <= 0 and not radioSound.IsLoaded then
			playAssetId(idBox.Text, songTitleLbl.Text, true)
		else
			hasStartedSong = true
			shouldPlay = true
			isPaused = false
			local len = radioSound.TimeLength
			if len > 0 and radioSound.TimePosition >= len - 0.1 then
				radioSound.TimePosition = 0
			end
			radioSound:Resume()
			if not radioSound.IsPlaying then
				radioSound:Play()
			end
		end
	end)

	addSlider(rTab, 2, "RadioVolume", "Volume", 0, 100, 70, 1, function(v)
		return tostring(v) .. "%"
	end, function(v)
		radioSound.Volume = v / 100
	end)

	addToggle(rTab, 3, "AutoPlayAgain", "Auto Play Again", false, function(on)
		autoPlayAgain = on
	end)

	addToggle(rTab, 4, "RadioIsland", "Radio Island", false, function(on)
		radioIslandOn = on
		setIslandVisible(on and hasStartedSong)
	end)

	bind(radioSound.Ended, function()
		if autoPlayAgain and shouldPlay then
			task.defer(replayTrackNow)
		else
			shouldPlay = false
			isPaused = false
		end
	end)

	addSep(rTab, 5)
end

-- 8. PLAYER TAB
local function restoreCol(c)
	if not c then return end
	for _, pt in ipairs(c:GetDescendants()) do
		if pt:IsA("BasePart") and (pt.Name == "Torso" or pt.Name == "UpperTorso" or pt.Name == "LowerTorso" or pt.Name == "HumanoidRootPart" or pt.Name == "Head") then
			pt.CanCollide = true
		end
	end
end

do
	local pTab = tabs["Player"]
	addSlider(pTab, 1, "WalkSpeed", "WalkSpeed", 16, 50, 16, 1, nil, function(v)
		pState.ws = v
		local h = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
		if h then h.WalkSpeed = v end
	end)
	addSlider(pTab, 2, "JumpPower", "Jump Power", 50, 100, 50, 1, nil, function(v)
		pState.jp = v
		local h = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
		if h then
			h.UseJumpPower = true
			h.JumpPower = v
		end
	end)
	addSlider(pTab, 3, "FlySpeed", "FlySpeed", 50, 200, 50, 1, nil, function(v)
		pState.fs = v
	end)
	addSep(pTab, 4)
	addToggle(pTab, 5, "Fly", "Fly", false, function(on)
		pState.fly = on
		if on then
			startFly()
		else
			stopFly()
		end
	end)
	addToggle(pTab, 6, "InfinityJump", "Infinity Jump", false, function(on)
		pState.inf = on
	end)
	addToggle(pTab, 7, "Noclip", "Noclip", false, function(on)
		pState.noclip = on
		if not on then restoreCol(LP.Character) end
	end)
	addToggle(pTab, 8, "AntiFling", "Anti Fling", false, function(on)
		pState.antifling = on
		if not on then
			for _, p in ipairs(Players:GetPlayers()) do
				if p ~= LP then restoreCol(p.Character) end
			end
		end
	end)
end

bind(UIS.JumpRequest, function()
	if pState.inf and not pState.fly then
		local h = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
		if h then h:ChangeState(Enum.HumanoidStateType.Jumping) end
	end
end)

bind(RunService.Stepped, function()
	if pState.noclip and LP.Character then
		for _, pt in ipairs(LP.Character:GetDescendants()) do
			if pt:IsA("BasePart") then pt.CanCollide = false end
		end
	end
	if pState.antifling then
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= LP and p.Character then
				for _, pt in ipairs(p.Character:GetDescendants()) do
					if pt:IsA("BasePart") then
						pt.CanCollide = false
						if pt.AssemblyAngularVelocity.Magnitude > 50 then pt.AssemblyAngularVelocity = Vector3.zero end
						if pt.AssemblyLinearVelocity.Magnitude > 120 then pt.AssemblyLinearVelocity = Vector3.zero end
					end
				end
			end
		end
	end
end)

bind(LP.CharacterAdded, function(c)
	local h = c:WaitForChild("Humanoid", 5)
	if h then
		h.WalkSpeed = pState.ws
		h.UseJumpPower = true
		h.JumpPower = pState.jp
	end
	if pState.fly then
		task.wait(0.1)
		startFly()
	end
	if pingOptOn then
		local r = getRoot(c)
		if r then pcall(function() LP.ReplicationFocus = r end) end
	end
end)

-- 9. SETTINGS (COLOR PALETTE & DYNAMIC CONFIGS)
local memCfg = {}
local hasW = type(writefile) == "function"
local hasR = type(readfile) == "function"
local hasIf = type(isfile) == "function"
local hasDel = type(delfile) == "function"
local hasLs = type(listfiles) == "function"

local function ensureDir()
	if type(makefolder) == "function" and type(isfolder) == "function" then
		pcall(function()
			if not isfolder(Config.ConfigFolder) then makefolder(Config.ConfigFolder) end
		end)
	end
end
ensureDir()

local function cleanName(s)
	return type(s) == "string" and (s:gsub('[\\/:*?"<>|%.]', ""):match("^%s*(.-)%s*$") or "") or ""
end

local function saveJson(fn, tbl)
	local ok, enc = pcall(function() return HttpService:JSONEncode(tbl) end)
	if not ok then return false end
	memCfg[fn] = enc
	if hasW then
		ensureDir()
		pcall(function() writefile(Config.ConfigFolder .. "/" .. fn .. ".json", enc) end)
	end
	return true
end

local function loadJson(fn)
	local raw = memCfg[fn]
	if not raw and hasR and hasIf then
		local p = Config.ConfigFolder .. "/" .. fn .. ".json"
		local ok, ex = pcall(isfile, p)
		if ok and ex then
			local rOk, txt = pcall(readfile, p)
			if rOk then raw, memCfg[fn] = txt, txt end
		end
	end
	if not raw then return nil end
	local ok, dec = pcall(function() return HttpService:JSONDecode(raw) end)
	return (ok and type(dec) == "table") and dec or nil
end

local function getCfgList()
	local out, seen = {}, {}
	local function add(n)
		local s = cleanName(n)
		if s ~= "" and not seen[s] then
			seen[s] = true
			table.insert(out, s)
		end
	end
	if hasLs then
		ensureDir()
		local ok, fs = pcall(listfiles, Config.ConfigFolder)
		if ok and type(fs) == "table" then
			for _, f in ipairs(fs) do
				local b = tostring(f):match("([^/\\]+)%.json$")
				if b and b:sub(1, 4) == "cfg_" then add(b:sub(5)) end
			end
		end
	end
	for k in pairs(memCfg) do
		if k:sub(1, 4) == "cfg_" then add(k:sub(5)) end
	end
	table.sort(out)
	return out
end

do
	local sTab = tabs["Settings"]

	addPicker(sTab, 1, "MenuColor", "Color Palette", 64, Config.DefaultHue, Config.DefaultSat, Config.DefaultVal, function(bg, h, s, v)
		local st = strokeCol(h, s, v)
		WmFrame.BackgroundColor3 = bg
		WmStroke.Color = st
		IslandFrame.BackgroundColor3 = bg
		IslandStroke.Color = st
		for _, p in ipairs(panels) do p.BackgroundColor3 = bg end
		for _, sk in ipairs(strokes) do sk.Color = st end
		for _, d in ipairs(dividers) do d.BackgroundColor3 = st end
	end)

	addSep(sTab, 4)
	addLabel(sTab, 5, "Configs")

	local meta = loadJson("_meta") or { auto = false, sel = "" }
	local selCfg = cleanName(meta.sel)
	local autoOn, loadedOnce = meta.auto == true, nil

	local nameBox = make("TextBox", {
		LayoutOrder = 6,
		Size = UDim2.new(1, 0, 0, 22),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.88,
		BorderSizePixel = 0,
		Text = selCfg,
		PlaceholderText = "Config name...",
		TextColor3 = Color3.new(1, 1, 1),
		PlaceholderColor3 = Color3.fromRGB(145, 145, 160),
		Font = Enum.Font.GothamMedium,
		TextSize = 11,
		ClearTextOnFocus = false,
		ZIndex = 14
	}, sTab)
	make("UICorner", { CornerRadius = UDim.new(0, 5) }, nameBox)
	make("UIPadding", { PaddingLeft = UDim.new(0, 7), PaddingRight = UDim.new(0, 7) }, nameBox)

	local listFrm = make("ScrollingFrame", {
		LayoutOrder = 7,
		Size = UDim2.new(1, 0, 0, 0),
		Visible = false,
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.92,
		BorderSizePixel = 0,
		ScrollBarThickness = 2,
		ScrollBarImageColor3 = Color3.fromRGB(110, 110, 125),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ZIndex = 14
	}, sTab)
	make("UICorner", { CornerRadius = UDim.new(0, 5) }, listFrm)
	make("UIPadding", { PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4), PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4) }, listFrm)
	make("UIListLayout", { FillDirection = Enum.FillDirection.Vertical, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 2) }, listFrm)

	local cfgSt = make("TextLabel", {
		LayoutOrder = 11,
		Size = UDim2.new(1, 0, 0, 14),
		BackgroundTransparency = 1,
		Text = "",
		TextColor3 = Color3.fromRGB(165, 165, 180),
		Font = Enum.Font.GothamMedium,
		TextSize = 10,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 13
	}, sTab)

	local function saveMeta()
		saveJson("_meta", { auto = autoOn, sel = selCfg })
	end

	local refList
	local function loadCfg(nm, isA)
		local t = cleanName(nm)
		if t == "" then return end
		local d = loadJson("cfg_" .. t)
		if not d then
			if not isA then cfgSt.Text = "Empty: " .. t end
			return
		end
		for k, v in pairs(d) do
			if ctrls[k] then ctrls[k].set(v) end
		end
		selCfg, nameBox.Text, loadedOnce = t, t, t
		cfgSt.Text = (isA and "Auto: " or "Loaded: ") .. t
		saveMeta()
		refList()
	end

	local function tryAuto()
		if autoOn and selCfg ~= "" and loadedOnce ~= selCfg then
			loadCfg(selCfg, true)
		end
	end

	refList = function()
		for _, ch in ipairs(listFrm:GetChildren()) do
			if ch:IsA("TextButton") then ch:Destroy() end
		end
		local list = getCfgList()
		local count = #list
		if count == 0 then
			listFrm.Visible = false
			listFrm.Size = UDim2.new(1, 0, 0, 0)
			return
		end

		local visibleRows = math.min(count, 4)
		local exactHeight = 8 + (visibleRows * 17) + ((visibleRows - 1) * 2)
		listFrm.Size = UDim2.new(1, 0, 0, exactHeight)
		listFrm.Visible = true

		for idx, nm in ipairs(list) do
			local act = nm == selCfg
			local rb = make("TextButton", {
				LayoutOrder = idx,
				Size = UDim2.new(1, 0, 0, 17),
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = act and 0.68 or 0.90,
				BorderSizePixel = 0,
				Text = nm,
				TextColor3 = act and Color3.new(1, 1, 1) or Color3.fromRGB(175, 175, 190),
				Font = act and Enum.Font.GothamBold or Enum.Font.GothamMedium,
				TextSize = 10,
				TextXAlignment = Enum.TextXAlignment.Left,
				ZIndex = 15
			}, listFrm)
			make("UICorner", { CornerRadius = UDim.new(0, 4) }, rb)
			make("UIPadding", { PaddingLeft = UDim.new(0, 6) }, rb)
			rb.Activated:Connect(function()
				selCfg, nameBox.Text, cfgSt.Text = nm, nm, nm
				saveMeta()
				refList()
				tryAuto()
			end)
		end
	end

	nameBox.FocusLost:Connect(function()
		local t = cleanName(nameBox.Text)
		selCfg = t
		nameBox.Text = t
		saveMeta()
		refList()
	end)

	local function actBtn(par, pos, label, fn)
		local b = make("TextButton", {
			Position = pos,
			Size = UDim2.fromScale(0.48, 1),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.84,
			BorderSizePixel = 0,
			Text = label,
			TextColor3 = Color3.new(1, 1, 1),
			Font = Enum.Font.GothamBold,
			TextSize = 10,
			ZIndex = 14
		}, par)
		make("UICorner", { CornerRadius = UDim.new(0, 5) }, b)
		b.Activated:Connect(fn)
	end

	local r1 = make("Frame", { LayoutOrder = 8, Size = UDim2.new(1, 0, 0, 21), BackgroundTransparency = 1, ZIndex = 13 }, sTab)
	actBtn(r1, UDim2.fromScale(0, 0), "Save", function()
		local t = cleanName(nameBox.Text)
		if t == "" then
			cfgSt.Text = "Enter config name"
			return
		end
		selCfg, nameBox.Text = t, t
		local snap = {}
		for k, c in pairs(ctrls) do snap[k] = c.get() end
		if saveJson("cfg_" .. t, snap) then
			cfgSt.Text = "Saved: " .. t
			saveMeta()
			refList()
		end
	end)
	actBtn(r1, UDim2.fromScale(0.52, 0), "Load", function()
		local t = cleanName(nameBox.Text)
		if t ~= "" then loadCfg(t, false) end
	end)

	local r2 = make("Frame", { LayoutOrder = 9, Size = UDim2.new(1, 0, 0, 21), BackgroundTransparency = 1, ZIndex = 13 }, sTab)
	actBtn(r2, UDim2.fromScale(0, 0), "Delete", function()
		local t = cleanName(nameBox.Text)
		if t == "" then return end
		memCfg["cfg_" .. t] = nil
		if hasDel and hasIf then
			pcall(function()
				local p = Config.ConfigFolder .. "/cfg_" .. t .. ".json"
				if isfile(p) then delfile(p) end
			end)
		end
		if loadedOnce == t then loadedOnce = nil end
		local nextCfg = getCfgList()[1] or ""
		selCfg, nameBox.Text, cfgSt.Text = nextCfg, nextCfg, "Deleted: " .. t
		saveMeta()
		refList()
	end)
	actBtn(r2, UDim2.fromScale(0.52, 0), "Refresh", function()
		refList()
		cfgSt.Text = "Refreshed"
	end)

	addToggle(sTab, 10, nil, "Auto Load Config", autoOn, function(on)
		autoOn = on
		saveMeta()
		if on then tryAuto() else cfgSt.Text = "Auto Load: Off" end
	end)

	refList()
	if autoOn and selCfg ~= "" then task.defer(tryAuto) end
end

-- 10. TOGGLE MENU ON WATERMARK TAP
WmFrame.InputBegan:Connect(function(inp)
	if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
		updateScale()
		MenuContainer.Visible = not MenuContainer.Visible
	end
end)

-- 11. RUNTIME LOOP
local frames, el = 0, 0
bind(RunService.RenderStepped, function(dt)
	if not ScreenGui or not ScreenGui.Parent then
		stopFly()
		setAspectRatio(false)
		setFullbright(false)
		setNoShadows(false)
		setFpsBoost(false)
		setPingOptimization(false)
		if radioSound then radioSound:Destroy() end
		for _, c in ipairs(conns) do
			if c.Connected then c:Disconnect() end
		end
		return
	end

	local cam = workspace.CurrentCamera
	if aimState.enabled and cam and isFirstPerson(cam, LP.Character) then
		local targetPos = getClosestAimTarget()
		if targetPos then
			cam.CFrame = cam.CFrame:Lerp(CFrame.new(cam.CFrame.Position, targetPos), aimState.smoothness)
		end
	end

	if fullbrightOn then
		Lighting.GlobalShadows = false
		Lighting.Brightness = 2
		Lighting.Ambient = Color3.new(1, 1, 1)
		Lighting.OutdoorAmbient = Color3.new(1, 1, 1)
		Lighting.ClockTime = 14
		Lighting.FogEnd = 1e9
	elseif noShadowsOn and Lighting.GlobalShadows then
		Lighting.GlobalShadows = false
	end

	if pingOptOn then
		pcall(function()
			local net = settings():FindFirstChild("Network")
			if net and net.IncomingReplicationLag ~= 0 then
				net.IncomingReplicationLag = 0
			end
		end)
	end

	local len = radioSound.TimeLength
	local pos = radioSound.TimePosition
	local playing = radioSound.IsPlaying

	if shouldPlay and not playing and not isLoading and not loadFailed and radioSound.SoundId ~= "" then
		if autoPlayAgain then
			replayTrackNow()
			playing = radioSound.IsPlaying
			pos = radioSound.TimePosition
		else
			shouldPlay = false
			isPaused = false
		end
	end

	local timeStr = fmtTime(pos) .. " / " .. fmtTime(len)
	if not seeking then
		local a = (len > 0) and math.clamp(pos / len, 0, 1) or 0
		seekFill.Size = UDim2.fromScale(a, 1)
		seekKnob.Position = UDim2.fromScale(a, 0.5)
	end
	timePosLbl.Text = timeStr
	islTimeLbl.Text = timeStr

	if isLoading then
		statusLbl.Text = "Loading..."
	elseif loadFailed and not playing then
		statusLbl.Text = "Blocked / Private ID"
	else
		statusLbl.Text = playing and "Playing" or (isPaused and "Paused" or "Stopped")
	end

	setIslandVisible(radioIslandOn and hasStartedSong)
	if islandShown then
		if playing then
			local t = os.clock() * 9
			for i, bar in ipairs(eqBars) do
				local h = 4 + math.abs(math.sin(t + i * 1.45)) * 10
				bar.Size = UDim2.fromOffset(2.5, h)
			end
		else
			for _, bar in ipairs(eqBars) do
				bar.Size = UDim2.fromOffset(2.5, 3)
			end
		end
	end

	local c = LP.Character
	local h = c and c:FindFirstChildOfClass("Humanoid")
	local r = getRoot(c)
	if h then
		if pState.ws ~= 16 and h.WalkSpeed ~= pState.ws then h.WalkSpeed = pState.ws end
		if pState.jp ~= 50 then
			h.UseJumpPower = true
			if h.JumpPower ~= pState.jp then h.JumpPower = pState.jp end
		end
	end
	if pState.fly and h and r then
		if not fGyro or not fGyro.Parent or not fVel or not fVel.Parent then startFly() end
		if cam and fGyro and fVel then
			fGyro.cframe = cam.CFrame
			local fl = Vector3.new(cam.CFrame.LookVector.X, 0, cam.CFrame.LookVector.Z)
			local fr = Vector3.new(cam.CFrame.RightVector.X, 0, cam.CFrame.RightVector.Z)
			fl = fl.Magnitude > 0.001 and fl.Unit or Vector3.zero
			fr = fr.Magnitude > 0.001 and fr.Unit or Vector3.zero

			local fwd = h.MoveDirection:Dot(fl)
			local right = h.MoveDirection:Dot(fr)
			local up = 0
			if not UIS:GetFocusedTextBox() then
				if UIS:IsKeyDown(Enum.KeyCode.W) then fwd += 1 end
				if UIS:IsKeyDown(Enum.KeyCode.S) then fwd -= 1 end
				if UIS:IsKeyDown(Enum.KeyCode.D) then right += 1 end
				if UIS:IsKeyDown(Enum.KeyCode.A) then right -= 1 end
				if UIS:IsKeyDown(Enum.KeyCode.Space) or UIS:IsKeyDown(Enum.KeyCode.E) then up += 1 end
				if UIS:IsKeyDown(Enum.KeyCode.LeftControl) or UIS:IsKeyDown(Enum.KeyCode.LeftShift) or UIS:IsKeyDown(Enum.KeyCode.Q) then up -= 1 end
			end
			local dir = (cam.CFrame.LookVector * fwd) + (cam.CFrame.RightVector * right) + Vector3.new(0, up, 0)
			fVel.velocity = (dir.Magnitude > 1 and dir.Unit or dir) * pState.fs
		end
	end

	frames += 1
	el += dt
	if el >= 0.5 then
		local fps = math.floor(frames / el + 0.5)
		local ok, pV = pcall(function() return math.floor(Stats.Network.ServerStatsItem["Data Ping"]:GetValue()) end)
		local ping = (ok and pV) or math.floor(LP:GetNetworkPing() * 1000)
		local srvStr = #Players:GetPlayers() .. "/" .. Players.MaxPlayers
		frames, el = 0, 0
		TimeLbl.Text = os.date("%H:%M")
		FpsLbl.Text = fps .. " fps"
		PingLbl.Text = ping .. " ms"
		mainFpsLbl.Text = tostring(fps)
		mainPingLbl.Text = tostring(ping)
		mainSrvLbl.Text = srvStr
		if pingOptOn and r then
			pcall(function() LP.ReplicationFocus = r end)
			pcall(collectgarbage, "step", 150)
		end
	end
end)
