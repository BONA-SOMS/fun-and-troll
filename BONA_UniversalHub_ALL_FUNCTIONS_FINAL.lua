--[[ UNIVERSAL HUB v2 | Liquid Blue Glass Dashboard
     Sidebar nav, glowing cards, live FPS/Ping/Server widgets,
     avatar panel on the right. Toggle: RightShift or the floating button ]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local TeleportService = game:GetService("TeleportService")
local VirtualUser = game:GetService("VirtualUser")
local Stats = game:GetService("Stats")
local lp = Players.LocalPlayer

---------------------------------------------------------------- ROOT
local gui = Instance.new("ScreenGui")
gui.Name = "UniversalHub"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
local ok = pcall(function() gui.Parent = (gethui and gethui()) or game:GetService("CoreGui") end)
if not ok or not gui.Parent then gui.Parent = lp:WaitForChild("PlayerGui") end

---------------------------------------------------------------- THEME (swap BLUE for purple if you want Pic 2 colors)
local BLUE = Color3.fromRGB(120, 170, 255)
local BLUE2 = Color3.fromRGB(150, 90, 255)
local ACCENT2 = Color3.fromRGB(60, 225, 215)
local INK = Color3.fromRGB(6, 8, 16)
local CARD = Color3.fromRGB(16, 20, 38)
local WHITE = Color3.new(1, 1, 1)
local MUTED = Color3.fromRGB(140, 168, 190)

-- BONA custom assets
local FLOATING_ICON_IMAGE = "rbxassetid://11603715677"
local WING_RIGHT_IMAGE = "rbxassetid://6322040181"
local WING_LEFT_IMAGE = "rbxassetid://6322037950"
local WING_SPIN_SPEED = 0    -- degrees per second (negative = spin the other way)
local WING_LENGTH = 62       -- size of each wing in pixels
local WING_INSET = 16        -- how far each wing starts inside the icon (so it looks attached)
local WING_RING_SIZE = 200   -- invisible spinning frame, must be bigger than the wings
local WING_FLAP_SPEED = 1.5   -- flaps per second
local WING_FLAP_ANGLE = 32    -- how far the wings swing up and down (degrees)
local WING_FLAP_REST = 14     -- resting angle, positive = wings tilted up (degrees)
local WING_MIRROR_LEFT = false -- false = left wing uses its own image as-is; true = mirror it (only if left looks backwards)
local WING_USE_IMAGE = true   -- false = built-in crimson feather wings (no asset id needed), true = use the image ids above
local WING_FEATHERS = 7      -- feathers per wing (built-in wings)
local WING_TILT = 28         -- how much each feather leans to make the swirl
local MENU_BACKGROUND_IMAGE = "rbxassetid://10110319522"

local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end
local function corner(o, r) new("UICorner", {CornerRadius = UDim.new(0, r or 16)}, o) end
local function stroke(o, t, c)
	return new("UIStroke", {Color = c or WHITE, Transparency = t or 0.75, Thickness = 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, o)
end
local function tween(o, t, props)
	TweenService:Create(o, TweenInfo.new(t, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), props):Play()
end
local function txt(parent, text, pos, size, o)
	o = o or {}
	return new("TextLabel", {Text = text, Font = o.font or Enum.Font.GothamMedium, TextSize = o.size or 13,
		TextColor3 = o.color or WHITE, BackgroundTransparency = 1, Position = pos, Size = size,
		TextXAlignment = o.align or Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd}, parent)
end
local function glass(parent, size, pos)
	local f = new("Frame", {Size = size, Position = pos, BackgroundColor3 = WHITE, BackgroundTransparency = 0.1,
		BorderSizePixel = 0, ClipsDescendants = true}, parent)
	corner(f, 16); stroke(f, 0.3, BLUE).Thickness = 1.6
	new("UIGradient", {Rotation = 115, Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(42, 30, 72)),
		ColorSequenceKeypoint.new(0.45, Color3.fromRGB(16, 20, 42)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(5, 7, 16))})}, f)
	return f
end

---------------------------------------------------------------- HOLDER (window + avatar panel)
local holder = new("Frame", {Name = "Holder", Size = UDim2.new(0, 720, 0, 360), AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 60), BackgroundTransparency = 1}, gui)
local uiScale = new("UIScale", {}, holder)
local baseScale = 1
local function fit()
	local cam = workspace.CurrentCamera
	if not cam then return end
	local v = cam.ViewportSize
	baseScale = math.clamp(math.min((v.X - 16) / 720, (v.Y - 70) / 360), 0.4, 1)
	uiScale.Scale = baseScale
end
fit()
if workspace.CurrentCamera then workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit) end

local main = glass(holder, UDim2.new(0, 540, 1, 0), UDim2.new(0, 0, 0, 0))

-- BONA menu background (behind the existing menu controls)
local menuBackground = new("ImageLabel", {
    Name = "BONA_MenuBackground",
    Size = UDim2.fromScale(1, 1),
    Position = UDim2.fromScale(0, 0),
    BackgroundTransparency = 1,
    Image = MENU_BACKGROUND_IMAGE,
    ImageTransparency = 0.08,
    ScaleType = Enum.ScaleType.Crop,
    ZIndex = 1
}, main)
corner(menuBackground, 16)

local menuShade = new("Frame", {
    Name = "MenuBackgroundShade",
    Size = UDim2.fromScale(1, 1),
    Position = UDim2.fromScale(0, 0),
    BackgroundColor3 = INK,
    BackgroundTransparency = 0.52,
    BorderSizePixel = 0,
    ZIndex = 1
}, main)
corner(menuShade, 16)

local avatarPanel = glass(holder, UDim2.new(0, 170, 1, 0), UDim2.new(0, 550, 0, 0))

-- drag (moves both)
local dragZone = new("Frame", {Size = UDim2.new(1, 0, 0, 44), BackgroundTransparency = 1}, main)
do
	local dragging, startPos, startInput
	dragZone.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging, startPos, startInput = true, holder.Position, i.Position
		end
	end)
	UIS.InputChanged:Connect(function(i)
		if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
			local d = (i.Position - startInput) / uiScale.Scale
			holder.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
		end
	end)
	UIS.InputEnded:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then dragging = false end
	end)
end

---------------------------------------------------------------- SIDEBAR
txt(main, "◆", UDim2.new(0, 14, 0, 14), UDim2.new(0, 16, 0, 22), {font = Enum.Font.GothamBold, size = 14, color = BLUE})
txt(main, "BONA HUB", UDim2.new(0, 31, 0, 14), UDim2.new(0, 80, 0, 22), {font = Enum.Font.GothamBold, size = 14})
corner(new("Frame", {Position = UDim2.new(0, 114, 0, 21), Size = UDim2.new(0, 8, 0, 8), BackgroundColor3 = BLUE, BorderSizePixel = 0}, main), 4)
new("Frame", {Position = UDim2.new(0, 12, 1, -52), Size = UDim2.new(0, 108, 0, 1), BackgroundColor3 = BLUE,
	BackgroundTransparency = 0.85, BorderSizePixel = 0}, main)
new("Frame", {Position = UDim2.new(0, 132, 0, 12), Size = UDim2.new(0, 1, 1, -24), BackgroundColor3 = BLUE,
	BackgroundTransparency = 0.82, BorderSizePixel = 0}, main)
local nav = new("ScrollingFrame", {Position = UDim2.new(0, 8, 0, 54), Size = UDim2.new(0, 118, 1, -110), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 2, ScrollBarImageColor3 = BLUE, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y}, main)
new("UIListLayout", {Padding = UDim.new(0, 4)}, nav)

local content = new("Frame", {Position = UDim2.new(0, 142, 0, 0), Size = UDim2.new(1, -152, 1, 0), BackgroundTransparency = 1}, main)
local titleIcon = new("ImageLabel", {BackgroundTransparency = 1, BorderSizePixel = 0, ScaleType = Enum.ScaleType.Fit,
	Position = UDim2.new(0, 0, 0, 15), Size = UDim2.new(0, 18, 0, 18)}, content)
local pageTitle = txt(content, "Dashboard", UDim2.new(0, 26, 0, 12), UDim2.new(0.4, -26, 0, 24), {font = Enum.Font.GothamBold, size = 18})

-- profile chip + minimize
local chip = new("Frame", {Position = UDim2.new(1, -156, 0, 10), Size = UDim2.new(0, 90, 0, 28),
	BackgroundColor3 = INK, BackgroundTransparency = 0.4}, content)
corner(chip, 14); stroke(chip, 0.55, BLUE)
local headImg = new("ImageLabel", {Position = UDim2.new(0, 3, 0, 3), Size = UDim2.new(0, 22, 0, 22),
	BackgroundColor3 = BLUE2, BackgroundTransparency = 0.4, BorderSizePixel = 0}, chip)
corner(headImg, 11)
txt(chip, lp.DisplayName, UDim2.new(0, 31, 0, 0), UDim2.new(1, -36, 1, 0), {size = 11})
local minBtn = new("TextButton", {Text = "–", Font = Enum.Font.GothamBold, TextSize = 18, TextColor3 = WHITE,
	BackgroundColor3 = INK, BackgroundTransparency = 0.4, Size = UDim2.new(0, 28, 0, 28),
	Position = UDim2.new(1, -30, 0, 10), AutoButtonColor = false}, content)
corner(minBtn, 14); stroke(minBtn, 0.45, BLUE)

-- search pill (filters the sidebar) + inspector toggle
local searchPill = new("Frame", {Position = UDim2.new(1, -266, 0, 10), Size = UDim2.new(0, 104, 0, 28), BackgroundColor3 = INK,
	BackgroundTransparency = 0.4, BorderSizePixel = 0}, content)
corner(searchPill, 14); stroke(searchPill, 0.55, BLUE)
new("ImageLabel", {Image = "rbxassetid://121018724060431", ImageColor3 = MUTED, BackgroundTransparency = 1, BorderSizePixel = 0,
	Position = UDim2.new(0, 8, 0, 6), Size = UDim2.new(0, 16, 0, 16)}, searchPill)
local searchBox = new("TextBox", {Position = UDim2.new(0, 28, 0, 0), Size = UDim2.new(1, -32, 1, 0), BackgroundTransparency = 1,
	Font = Enum.Font.GothamMedium, TextSize = 12, TextColor3 = WHITE, PlaceholderText = "Search", PlaceholderColor3 = MUTED,
	Text = "", ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left}, searchPill)
local inspBtn = new("TextButton", {Text = "", AutoButtonColor = false, BackgroundColor3 = INK, BackgroundTransparency = 0.4,
	BorderSizePixel = 0, Size = UDim2.new(0, 28, 0, 28), Position = UDim2.new(1, -62, 0, 10)}, content)
corner(inspBtn, 14); stroke(inspBtn, 0.45, BLUE)
new("ImageLabel", {Image = "rbxassetid://123109928624974", ImageColor3 = WHITE, BackgroundTransparency = 1, BorderSizePixel = 0,
	Position = UDim2.new(0, 6, 0, 6), Size = UDim2.new(0, 16, 0, 16)}, inspBtn)
inspBtn.MouseButton1Click:Connect(function() avatarPanel.Visible = not avatarPanel.Visible end)

---------------------------------------------------------------- TABS
-- TAB ICONS: emoji by default. To use your own picture for a tab, put its asset id in TAB_ICON_IMAGES,
-- for example:  Dashboard = "123456789",
local TAB_ICONS = {
	Dashboard = "🏠", Player = "🏃", Camera = "🎥", Spectate = "👀", Skins = "🎭",
	Movement = "💨", ["Death FX"] = "💀", Executor = "⚡", Visuals = "✨", Misc = "⚙️",
}
local TAB_ICON_IMAGES = {
	Dashboard = "139929981863901",   -- layout-dashboard
	Player = "81589895647169",       -- user
	Camera = "79950339943067",       -- camera
	Spectate = "100033680381365",    -- eye
	Skins = "106579555405966",       -- shirt
	Movement = "139192589041315",    -- footprints
	["Death FX"] = "137726256442333", -- skull
	Executor = "106783148545356",    -- terminal
	Visuals = "138635884129147",     -- sparkles
	["Executor Test"] = "128406680901165", -- flask
	AI = "80451686744860",                 -- bot
	Wings = "91872927606406",        -- feather
	Battle = "6994187978",            -- Obito
	Phone = "128804946640049",         -- phone
	Teamer = "115398113982385",        -- users
	SUMMON = "83995100553930",         -- ship
	Misc = "80758916183665",         -- settings
}
local ICON_RADAR = "138528222906635"  -- radar (SSPY)
local tabIcons = {}
local TAB_LABEL = {Misc = "Settings"}
local tabStrokes = {}
local pages, tabBtns = {}, {}
local function selectTab(name)
	local pic = TAB_ICON_IMAGES[name]
	titleIcon.Visible = pic ~= nil
	if pic then titleIcon.Image = "rbxassetid://" .. pic end
	pageTitle.Position = UDim2.new(0, pic and 26 or 0, 0, 12)
	pageTitle.Text = ((TAB_ICONS[name] and not pic) and (TAB_ICONS[name] .. "  ") or "") .. (TAB_LABEL[name] or name)
	for n, st in pairs(tabStrokes) do tween(st, 0.2, {Transparency = (n == name) and 0.05 or 1}) end
	for n, p in pairs(pages) do p.Visible = (n == name) end
	for n, ic in pairs(tabIcons) do tween(ic, 0.2, {ImageColor3 = (n == name) and WHITE or MUTED}) end
	for n, b in pairs(tabBtns) do
		tween(b, 0.2, {BackgroundTransparency = (n == name) and 0.3 or 1,
			TextColor3 = (n == name) and WHITE or MUTED})
	end
end
local function addTab(name)
	local img = TAB_ICON_IMAGES[name]
	local label = TAB_LABEL[name] or name
	local pinned = (name == "Misc")      -- Settings sits at the bottom of the sidebar
	local b = new("TextButton", {Text = img and label or ((TAB_ICONS[name] or "") .. "  " .. label), Font = Enum.Font.GothamMedium,
		TextSize = 13, TextColor3 = MUTED, TextXAlignment = Enum.TextXAlignment.Left, BackgroundColor3 = BLUE2,
		BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 32), AutoButtonColor = false}, pinned and main or nav)
	if pinned then b.Position = UDim2.new(0, 8, 1, -46); b.Size = UDim2.new(0, 118, 0, 32) end
	corner(b, 10)
	tabStrokes[name] = stroke(b, 1, BLUE)
	tabStrokes[name].Thickness = 1.3
	new("UIPadding", {PaddingLeft = UDim.new(0, img and 38 or 12)}, b)
	if img then
		tabIcons[name] = new("ImageLabel", {Image = "rbxassetid://" .. img, ImageColor3 = MUTED, BackgroundTransparency = 1,
			BorderSizePixel = 0, ScaleType = Enum.ScaleType.Fit, Size = UDim2.new(0, 18, 0, 18),
			Position = UDim2.new(0, -26, 0.5, -9)}, b)   -- the 38px text padding also shifts children, so -26 = 12px from the left edge
	end
	local p = new("ScrollingFrame", {Position = UDim2.new(0, 0, 0, 50), Size = UDim2.new(1, 0, 1, -58),
		BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 2, ScrollBarImageColor3 = BLUE,
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Visible = false}, content)
	new("UIListLayout", {Padding = UDim.new(0, 8)}, p)
	pages[name], tabBtns[name] = p, b
	b.MouseButton1Click:Connect(function() selectTab(name) end)
	return p
end

-- search pill filters the sidebar tabs (Settings stays)
searchBox:GetPropertyChangedSignal("Text"):Connect(function()
	local q = searchBox.Text:lower()
	for n, b in pairs(tabBtns) do
		if n ~= "Misc" then b.Visible = (q == "") or ((TAB_LABEL[n] or n):lower():find(q, 1, true) ~= nil) end
	end
end)

---------------------------------------------------------------- CARDS + CONTROLS
local function baseCard(parent, size)
	local c = new("Frame", {Size = size, BackgroundColor3 = CARD, BackgroundTransparency = 0.18, BorderSizePixel = 0}, parent)
	corner(c, 16); stroke(c, 0.45, BLUE)
	new("UIGradient", {Rotation = 70, Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(30, 26, 52)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(12, 14, 28))})}, c)
	return c
end
local function listCard(page, title)
	local c = baseCard(page, UDim2.new(1, -6, 0, 0))
	c.AutomaticSize = Enum.AutomaticSize.Y
	new("UIPadding", {PaddingTop = UDim.new(0, 12), PaddingBottom = UDim.new(0, 12),
		PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12)}, c)
	new("UIListLayout", {Padding = UDim.new(0, 7)}, c)
	local head = new("Frame", {Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1}, c)
	local bar = new("Frame", {Size = UDim2.new(0, 3, 0, 14), Position = UDim2.new(0, 0, 0.5, -7), BackgroundColor3 = ACCENT2, BorderSizePixel = 0}, head)
	corner(bar, 2)
	txt(head, title, UDim2.new(0, 10, 0, 0), UDim2.new(1, -10, 1, 0), {font = Enum.Font.GothamBold, size = 12, color = BLUE})
	return c
end
local function row(parent, h)
	local r = new("Frame", {Size = UDim2.new(1, 0, 0, h), BackgroundColor3 = WHITE, BackgroundTransparency = 0.92,
		BorderSizePixel = 0}, parent)
	corner(r, 12)
	return r
end

local function toggle(parent, text, cb, default)
	local r = row(parent, 36)
	txt(r, text, UDim2.new(0, 12, 0, 0), UDim2.new(1, -70, 1, 0))
	local on = default or false
	local sw = new("Frame", {Size = UDim2.new(0, 40, 0, 20), Position = UDim2.new(1, -50, 0.5, -10),
		BackgroundColor3 = on and BLUE or INK, BackgroundTransparency = on and 0.1 or 0.2}, r)
	corner(sw, 10); stroke(sw, 0.6)
	local knob = new("Frame", {Size = UDim2.new(0, 14, 0, 14),
		Position = on and UDim2.new(1, -17, 0.5, -7) or UDim2.new(0, 3, 0.5, -7), BackgroundColor3 = WHITE}, sw)
	corner(knob, 7)
	local btn = new("TextButton", {Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = ""}, r)
	local function apply(v, silent)
		on = v
		tween(knob, 0.2, {Position = on and UDim2.new(1, -17, 0.5, -7) or UDim2.new(0, 3, 0.5, -7)})
		tween(sw, 0.2, {BackgroundColor3 = on and BLUE or INK, BackgroundTransparency = on and 0.1 or 0.2})
		if not silent then cb(on) end
	end
	btn.MouseButton1Click:Connect(function() apply(not on) end)
	return apply
end

local function slider(parent, text, min, max, default, cb)
	local r = row(parent, 50)
	txt(r, text, UDim2.new(0, 12, 0, 5), UDim2.new(1, -70, 0, 18))
	local val = txt(r, tostring(default), UDim2.new(1, -62, 0, 5), UDim2.new(0, 50, 0, 18), {align = Enum.TextXAlignment.Right})
	local bar = new("Frame", {Position = UDim2.new(0, 12, 0, 32), Size = UDim2.new(1, -24, 0, 10),
		BackgroundColor3 = INK, BackgroundTransparency = 0.3}, r)
	corner(bar, 5)
	local fill = new("Frame", {Size = UDim2.new((default - min) / (max - min), 0, 1, 0), BackgroundColor3 = BLUE}, bar)
	corner(fill, 5)
	local dragging = false
	local function set(x)
		local a = math.clamp((x - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
		local v = math.floor(min + (max - min) * a + 0.5)
		fill.Size = UDim2.new(a, 0, 1, 0); val.Text = tostring(v); cb(v)
	end
	bar.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging = true; set(i.Position.X)
		end
	end)
	UIS.InputChanged:Connect(function(i)
		if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then set(i.Position.X) end
	end)
	UIS.InputEnded:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then dragging = false end
	end)
end

local function button(parent, text, cb)
	local r = row(parent, 34)
	local b = new("TextButton", {Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = text,
		Font = Enum.Font.GothamMedium, TextSize = 13, TextColor3 = WHITE}, r)
	b.MouseButton1Click:Connect(function()
		tween(r, 0.1, {BackgroundTransparency = 0.7})
		task.delay(0.15, function() tween(r, 0.2, {BackgroundTransparency = 0.93}) end)
		cb()
	end)
end

local function infoRow(parent, name)
	local r = row(parent, 28)
	txt(r, name, UDim2.new(0, 12, 0, 0), UDim2.new(0.5, 0, 1, 0), {color = MUTED, size = 12})
	return txt(r, "-", UDim2.new(0.5, 0, 0, 0), UDim2.new(0.5, -12, 1, 0), {align = Enum.TextXAlignment.Right, size = 12})
end

---------------------------------------------------------------- FEATURES
local HubAPI = {}   -- toggle setters, so the AI tab can switch hub features on and off
local S = {speedOn = false, speed = 32, jumpOn = false, jump = 100, infJump = false,
	noclip = false, fly = false, flySpeed = 60, esp = false}
local function hum() local c = lp.Character return c and c:FindFirstChildOfClass("Humanoid") end

RunService.Heartbeat:Connect(function()
	local h = hum(); if not h then return end
	if S.speedOn and not S.moveOwns then h.WalkSpeed = S.speed end
	if S.jumpOn then h.UseJumpPower = true; h.JumpPower = S.jump end
end)
UIS.JumpRequest:Connect(function()
	if S.infJump then local h = hum() if h then h:ChangeState(Enum.HumanoidStateType.Jumping) end end
end)
RunService.Stepped:Connect(function()
	if not S.noclip then return end
	local c = lp.Character; if not c then return end
	for _, p in ipairs(c:GetDescendants()) do
		if p:IsA("BasePart") then p.CanCollide = false end
	end
end)

local flyBV, flyBG
local function stopFly()
	if flyBV then flyBV:Destroy() flyBV = nil end
	if flyBG then flyBG:Destroy() flyBG = nil end
	local h = hum(); if h then h.PlatformStand = false end
end
RunService.RenderStepped:Connect(function()
	local c = lp.Character
	local root = c and c:FindFirstChild("HumanoidRootPart")
	local h = hum()
	if S.fly and root and h then
		if not flyBV then
			flyBV = new("BodyVelocity", {MaxForce = Vector3.new(9e9, 9e9, 9e9), Velocity = Vector3.zero}, root)
			flyBG = new("BodyGyro", {MaxTorque = Vector3.new(9e9, 9e9, 9e9), P = 9e4}, root)
		end
		local cam = workspace.CurrentCamera
		local mv, vel = h.MoveDirection, Vector3.zero
		if mv.Magnitude > 0 then
			local look, right = cam.CFrame.LookVector, cam.CFrame.RightVector
			local flat, flatR = Vector3.new(look.X, 0, look.Z), Vector3.new(right.X, 0, right.Z)
			if flat.Magnitude > 0.01 and flatR.Magnitude > 0.01 then
				vel = look * mv:Dot(flat.Unit) + right * mv:Dot(flatR.Unit)
			end
		end
		if UIS:IsKeyDown(Enum.KeyCode.Space) then vel += Vector3.yAxis end
		if UIS:IsKeyDown(Enum.KeyCode.LeftControl) then vel -= Vector3.yAxis end
		flyBV.Velocity = vel * S.flySpeed
		flyBG.CFrame = cam.CFrame
		h.PlatformStand = true
	elseif flyBV then
		stopFly()
	end
end)

local espObjs = {}
local function clearESP(p) if espObjs[p] then espObjs[p]:Destroy() espObjs[p] = nil end end
local function addESP(p)
	if p == lp or not S.esp or not p.Character then return end
	clearESP(p)
	espObjs[p] = new("Highlight", {FillColor = BLUE, OutlineColor = WHITE, FillTransparency = 0.5,
		DepthMode = Enum.HighlightDepthMode.AlwaysOnTop}, p.Character)
end
local function hookPlayer(p) p.CharacterAdded:Connect(function() task.wait(0.5) addESP(p) end) end
for _, p in ipairs(Players:GetPlayers()) do hookPlayer(p) end
Players.PlayerAdded:Connect(hookPlayer)
Players.PlayerRemoving:Connect(clearESP)

local oldLight
local function setFullbright(on)
	if on then
		oldLight = {Lighting.Brightness, Lighting.ClockTime, Lighting.GlobalShadows, Lighting.Ambient}
		Lighting.Brightness, Lighting.ClockTime, Lighting.GlobalShadows = 2, 14, false
		Lighting.Ambient = Color3.fromRGB(200, 200, 200)
	elseif oldLight then
		Lighting.Brightness, Lighting.ClockTime, Lighting.GlobalShadows, Lighting.Ambient = unpack(oldLight)
	end
end

lp.Idled:Connect(function()
	VirtualUser:CaptureController()
	VirtualUser:ClickButton2(Vector2.new())
end)

---------------------------------------------------------------- DASHBOARD PAGE
local pDash = addTab("Dashboard")
-- HERO (profile header like the reference pics: avatar, title, badge, quick access, live stats)
-- FAKE BADGES (cosmetic, local only: only you see them inside this hub)
local BADGES = {
	{"Developer", "127904742940104"},
	{"Premium", "10885647358"},
	{"Verified", "77631816405170"},
	{"Roblox", "6842176083"},
	{"HD Admin", "9739215872"},
	{"HD Admin Plus", "8150415107"},
	{"Secret Person", "12440587221"},
	{"Kamui", "131851943362354"},
	{"Majima Family", "13696923800"},
	{"Obito Eye", "135059608215715"},
	{"Koten Hashira", "91973650376854"},
	{"Command Script", "13436029894"},
	{"The Client", "120274788136096"},
	{"The Editor", "115785392375042"},
	{"The Ticket", "17480213324"},
}
local BadgeOn = {}      -- badge name -> true
local badgeSlots = {}   -- places that show the selected badges
local function addBadgeSlot(frame, size, max, hint, dynamic)
	new("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, Wraps = not dynamic, Padding = UDim.new(0, 4),
		SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center}, frame)
	table.insert(badgeSlots, {frame = frame, size = size, max = max, hint = hint, dynamic = dynamic})
end
local function refreshBadges()
	for i = #badgeSlots, 1, -1 do
		if badgeSlots[i].dynamic and not badgeSlots[i].frame.Parent then table.remove(badgeSlots, i) end
	end
	for _, slot in ipairs(badgeSlots) do
		for _, c in ipairs(slot.frame:GetChildren()) do
			if c:IsA("ImageLabel") or c:IsA("TextLabel") then c:Destroy() end
		end
		local shown, extra, order = 0, 0, 0
		for _, b in ipairs(BADGES) do
			if BadgeOn[b[1]] then
				if shown < slot.max then
					shown += 1
					order += 1
					new("ImageLabel", {Name = "Badge", LayoutOrder = order, Image = "rbxassetid://" .. b[2], BackgroundTransparency = 1,
						BorderSizePixel = 0, ScaleType = Enum.ScaleType.Fit, Size = UDim2.new(0, slot.size, 0, slot.size)}, slot.frame)
				else
					extra += 1
				end
			end
		end
		if extra > 0 then
			new("TextLabel", {Name = "More", LayoutOrder = 99, Text = "+" .. extra, Font = Enum.Font.GothamBold, TextSize = 11,
				TextColor3 = MUTED, BackgroundTransparency = 1, Size = UDim2.new(0, 22, 0, slot.size)}, slot.frame)
		end
		if shown == 0 and slot.hint then
			new("TextLabel", {Name = "Hint", Text = "No badges yet. Turn some on in Settings > Fake Badges.", Font = Enum.Font.Gotham,
				TextSize = 11, TextColor3 = MUTED, BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left,
				Size = UDim2.new(1, 0, 0, slot.size)}, slot.frame)
		end
	end
end

-- LEADERBOARD BADGES: finds your own name on the Roblox leaderboard / player list (and game leaderboards)
-- and draws the selected badges right after it. Local only: other players never see it.
do
	local function attachToLabel(label)
		if label:FindFirstChild("BONA_Badges") then return end
		local h = math.clamp(label.AbsoluteSize.Y - 6, 14, 22)
		local box = new("Frame", {Name = "BONA_Badges", BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.new(0, 0, 0, h), AnchorPoint = Vector2.new(0, 0.5), ZIndex = label.ZIndex + 1}, label)
		addBadgeSlot(box, h, 6, false, true)
		local function place()
			local w = label.TextBounds.X
			local al = label.TextXAlignment
			local x
			if al == Enum.TextXAlignment.Left then
				x = w + 6
			elseif al == Enum.TextXAlignment.Center then
				x = (label.AbsoluteSize.X + w) / 2 + 6
			else
				x = label.AbsoluteSize.X + 6
			end
			box.Position = UDim2.new(0, x, 0.5, 0)
		end
		place()
		label:GetPropertyChangedSignal("TextBounds"):Connect(place)
		label:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
		refreshBadges()
	end

	local function scanLeaderboards()
		local roots = {}
		local okCG, cg = pcall(function() return game:GetService("CoreGui") end)
		if okCG and cg then
			local pl = cg:FindFirstChild("PlayerList")
			if pl then table.insert(roots, pl) end
		end
		for _, g in ipairs(lp.PlayerGui:GetChildren()) do
			if g:IsA("ScreenGui") then
				local n = g.Name:lower()
				if n:find("leader") or n:find("playerlist") or n:find("scoreboard") then table.insert(roots, g) end
			end
		end
		local a, b, c = lp.DisplayName, lp.Name, "@" .. lp.Name
		for _, root in ipairs(roots) do
			for _, d in ipairs(root:GetDescendants()) do
				if (d:IsA("TextLabel") or d:IsA("TextButton")) and (d.Text == a or d.Text == b or d.Text == c) then
					attachToLabel(d)
				end
			end
		end
	end

	task.spawn(function()
		while gui.Parent do
			if next(BadgeOn) ~= nil then pcall(scanLeaderboards) end
			task.wait(1)
		end
	end)
end

local HERO = {}
do
	local MarketplaceService = game:GetService("MarketplaceService")
	local TextService = game:GetService("TextService")
	local LocalizationService = game:GetService("LocalizationService")
	local GREENC, YELLOWC, REDC = Color3.fromRGB(80, 220, 130), Color3.fromRGB(255, 205, 90), Color3.fromRGB(255, 110, 120)

	-- profile card
	local hero = new("Frame", {Size = UDim2.new(1, -6, 0, 118), BackgroundColor3 = WHITE, BackgroundTransparency = 0.1,
		BorderSizePixel = 0, ClipsDescendants = true}, pDash)
	corner(hero, 14); stroke(hero, 0.3, BLUE).Thickness = 1.6
	new("UIGradient", {Rotation = 15, Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(38, 96, 150)),
		ColorSequenceKeypoint.new(0.6, Color3.fromRGB(14, 30, 50)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(8, 16, 28))})}, hero)
	txt(hero, "BONA - PREMIUM MEMBER", UDim2.new(0, 14, 0, 8), UDim2.new(1, -28, 0, 16), {font = Enum.Font.GothamBold, size = 11, color = BLUE})

	local ring = new("Frame", {Position = UDim2.new(0, 14, 0, 28), Size = UDim2.new(0, 60, 0, 60), BackgroundColor3 = INK, BorderSizePixel = 0}, hero)
	corner(ring, 30); stroke(ring, 0.05, BLUE).Thickness = 2.5
	local av = new("ImageLabel", {Position = UDim2.new(0, 3, 0, 3), Size = UDim2.new(1, -6, 1, -6), BackgroundTransparency = 1, BorderSizePixel = 0}, ring)
	corner(av, 27)
	local online = new("Frame", {Position = UDim2.new(0, 56, 0, 70), Size = UDim2.new(0, 14, 0, 14), BackgroundColor3 = GREENC, BorderSizePixel = 0}, hero)
	corner(online, 7); stroke(online, 0, INK).Thickness = 2
	task.spawn(function()
		local ok1, img = pcall(function()
			return Players:GetUserThumbnailAsync(lp.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150)
		end)
		if ok1 then av.Image = img end
	end)

	-- name + the small picture right after it
	txt(hero, lp.DisplayName, UDim2.new(0, 88, 0, 24), UDim2.new(1, -150, 0, 28), {font = Enum.Font.GothamBold, size = 22})
	local nw = TextService:GetTextSize(lp.DisplayName, 22, Enum.Font.GothamBold, Vector2.new(400, 30)).X
	new("ImageLabel", {Name = "NamePic", Image = "rbxassetid://9892064833", BackgroundTransparency = 1, BorderSizePixel = 0,
		ScaleType = Enum.ScaleType.Fit, Size = UDim2.new(0, 20, 0, 20), Position = UDim2.new(0, math.min(88 + nw + 8, 280), 0, 28)}, hero)
	txt(hero, "ID: " .. lp.UserId, UDim2.new(0, 88, 0, 52), UDim2.new(0, 110, 0, 16), {color = MUTED, size = 11})
	local pill = new("Frame", {Position = UDim2.new(0, 192, 0, 51), Size = UDim2.new(0, 62, 0, 18), BackgroundColor3 = INK,
		BackgroundTransparency = 0.45, BorderSizePixel = 0}, hero)
	corner(pill, 6); stroke(pill, 0.2, BLUE)
	txt(pill, "Premium", UDim2.new(), UDim2.new(1, 0, 1, 0), {font = Enum.Font.GothamBold, size = 10, color = BLUE, align = Enum.TextXAlignment.Center})
	local sess = txt(hero, "Session: 00:00", UDim2.new(0, 88, 0, 70), UDim2.new(0, 140, 0, 16), {color = MUTED, size = 11})

	-- quick buttons (jump to tabs)
	local qa = new("Frame", {Position = UDim2.new(0, 12, 0, 90), Size = UDim2.new(1, -24, 0, 22), BackgroundTransparency = 1}, hero)
	new("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6)}, qa)
	local quick = {{"Player Mod", "Player", TAB_ICON_IMAGES.Player}, {"Speed & Jump", "Movement", "125020872044147"},
		{"Script Exec", "Executor", TAB_ICON_IMAGES.Executor}, {"ESP / Visuals", "Visuals", TAB_ICON_IMAGES.Visuals}}
	for _, q in ipairs(quick) do
		local b = new("TextButton", {Text = "", AutoButtonColor = false, BackgroundColor3 = INK, BackgroundTransparency = 0.45,
			BorderSizePixel = 0, Size = UDim2.new(0.25, -5, 1, 0)}, qa)
		corner(b, 11); stroke(b, 0.4, BLUE)
		new("ImageLabel", {Image = "rbxassetid://" .. q[3], ImageColor3 = BLUE, BackgroundTransparency = 1, BorderSizePixel = 0,
			ScaleType = Enum.ScaleType.Fit, Position = UDim2.new(0, 7, 0, 4), Size = UDim2.new(0, 14, 0, 14)}, b)
		txt(b, q[1], UDim2.new(0, 25, 0, 0), UDim2.new(1, -27, 1, 0), {size = 10})
		b.MouseButton1Click:Connect(function() if pages[q[2]] then selectTab(q[2]) end end)
	end

	-- four stat cards
	local grid = new("Frame", {Size = UDim2.new(1, -6, 0, 184), BackgroundTransparency = 1}, pDash)
	new("UIGridLayout", {CellSize = UDim2.new(0.5, -4, 0, 88), CellPadding = UDim2.new(0, 8, 0, 8),
		SortOrder = Enum.SortOrder.LayoutOrder}, grid)
	local function statCard(order, titleText, iconId, rows)
		local c = baseCard(grid, UDim2.new())
		c.LayoutOrder = order
		new("ImageLabel", {Image = "rbxassetid://" .. iconId, ImageColor3 = BLUE, BackgroundTransparency = 1, BorderSizePixel = 0,
			ScaleType = Enum.ScaleType.Fit, Position = UDim2.new(0, 10, 0, 7), Size = UDim2.new(0, 16, 0, 16)}, c)
		txt(c, titleText, UDim2.new(0, 32, 0, 5), UDim2.new(1, -40, 0, 20), {font = Enum.Font.GothamBold, size = 13})
		local vals = {}
		for i, r in ipairs(rows) do
			local y = 30 + (i - 1) * 18
			txt(c, r[1], UDim2.new(0, 12, 0, y), UDim2.new(0.45, -12, 0, 16), {color = MUTED, size = 11})
			vals[r[1]] = txt(c, r[2], UDim2.new(0.45, 0, 0, y), UDim2.new(0.55, -12, 0, 16), {size = 11, align = Enum.TextXAlignment.Right})
		end
		return vals, c
	end
	statCard(1, "Player Stats", "97915995538580", {{"Username", lp.Name}, {"Account Age", lp.AccountAge .. " Days"},
		{"Role", (lp.UserId == game.CreatorId) and "Creator" or "User"}})
	local sInfo = statCard(2, "Server Info", "92188766517878", {{"Game", "Loading..."}, {"Status", "Active"}})
	local perf, perfCard = statCard(3, "Performance", "110273524101447", {{"Ping", "-"}, {"FPS", "-"}, {"Local Time", "-"}})
	local lobby = statCard(4, "Lobby Info", "98755624629571", {{"Players", "-"}, {"Region", "-"}})
	local pingDot = new("Frame", {Position = UDim2.new(1, -70, 0, 36), Size = UDim2.new(0, 8, 0, 8), BackgroundColor3 = GREENC,
		BorderSizePixel = 0}, perfCard)
	corner(pingDot, 4)

	task.spawn(function()
		local ok1, info = pcall(function() return MarketplaceService:GetProductInfo(game.PlaceId) end)
		sInfo.Game.Text = (ok1 and info and info.Name) or tostring(game.PlaceId)
	end)
	task.spawn(function()
		local ok1, region = pcall(function() return LocalizationService:GetCountryRegionForPlayerAsync(lp) end)
		lobby.Region.Text = ok1 and region or "-"
	end)

	local started = os.clock()
	HERO.update = function(fpsValue, pingValue)
		local pc = pingValue < 80 and GREENC or (pingValue < 160 and YELLOWC or REDC)
		perf.Ping.Text = pingValue .. " ms"
		perf.Ping.TextColor3 = pc
		local w = TextService:GetTextSize(perf.Ping.Text, 11, Enum.Font.GothamMedium, Vector2.new(200, 20)).X
		pingDot.Position = UDim2.new(1, -(12 + w + 14), 0, 36)
		pingDot.BackgroundColor3 = pc
		perf.FPS.Text = fpsValue .. " fps"
		perf["Local Time"].Text = os.date("%H:%M")
		lobby.Players.Text = #Players:GetPlayers() .. " / " .. Players.MaxPlayers
		local t = math.floor(os.clock() - started)
		sess.Text = string.format("Session: %02d:%02d", t // 60, t % 60)
	end
end
do
	local bc = baseCard(pDash, UDim2.new(1, -6, 0, 0))
	bc.AutomaticSize = Enum.AutomaticSize.Y
	new("UIPadding", {PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10), PaddingLeft = UDim.new(0, 10),
		PaddingRight = UDim.new(0, 10)}, bc)
	new("UIListLayout", {Padding = UDim.new(0, 6)}, bc)
	txt(bc, "Your badges  (local only)", UDim2.new(), UDim2.new(1, 0, 0, 16), {font = Enum.Font.GothamBold, size = 12, color = BLUE})
	local strip = new("Frame", {Size = UDim2.new(1, 0, 0, 26), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1}, bc)
	addBadgeSlot(strip, 24, 30, true)
end
---------------------------------------------------------------- PLAYER PAGE
local pPlayer = addTab("Player")
local mv = listCard(pPlayer, "Movement")
HubAPI.speed = toggle(mv, "Speed", function(v)
	S.speedOn = v
	if not v then local h = hum() if h then h.WalkSpeed = 16 end end
end)
slider(mv, "Walk Speed", 16, 200, S.speed, function(v) S.speed = v end)
HubAPI.jump = toggle(mv, "Jump Power", function(v)
	S.jumpOn = v
	if not v then local h = hum() if h then h.JumpPower = 50 end end
end)
slider(mv, "Jump Height", 50, 300, S.jump, function(v) S.jump = v end)
toggle(mv, "Infinite Jump", function(v) S.infJump = v end)
local ab = listCard(pPlayer, "Abilities")
HubAPI.noclip = toggle(ab, "Noclip", function(v) S.noclip = v end)
HubAPI.fly = toggle(ab, "Fly", function(v) S.fly = v end)
slider(ab, "Fly Speed", 20, 200, S.flySpeed, function(v) S.flySpeed = v end)

---------------------------------------------------------------- VISUALS PAGE
---------------------------------------------------------------- CAMERA (freecam ported from universal_freecam_v13) + SPECTATE
local ContextActionService = game:GetService("ContextActionService")
local StarterGui = game:GetService("StarterGui")
local function cam() return workspace.CurrentCamera end

local FC = {active = false, speed = 100, remember = false, yaw = 0, pitch = 0, pos = Vector3.zero,
	savedPos = nil, savedPitch = nil, savedYaw = nil, frozen = nil, origAnchored = false,
	falling = false, fallStart = 0, conn = nil}
local SINK = 2000000
local keys = {W = false, A = false, S = false, D = false, E = false, Q = false, LeftShift = false}
local keyMap = {[Enum.KeyCode.W] = "W", [Enum.KeyCode.A] = "A", [Enum.KeyCode.S] = "S", [Enum.KeyCode.D] = "D",
	[Enum.KeyCode.E] = "E", [Enum.KeyCode.Q] = "Q", [Enum.KeyCode.LeftShift] = "LeftShift"}

local controls
pcall(function()
	local ps = lp:WaitForChild("PlayerScripts", 2)
	local pm = ps and ps:FindFirstChild("PlayerModule")
	if pm then controls = require(pm):GetControls() end
end)

-- executor hook: games polling IsKeyDown don't see WASD/Space while freecam is on
pcall(function()
	if hookfunction then
		local old
		old = hookfunction(UIS.IsKeyDown, function(self, key)
			if FC.active and (keyMap[key] or key == Enum.KeyCode.Space) then return false end
			return old(self, key)
		end)
	end
end)

-- dynamic glass joystick (mobile)
local joy = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.new(0, 110, 0, 110),
	BackgroundColor3 = INK, BackgroundTransparency = 0.45, Visible = false}, gui)
corner(joy, 55); stroke(joy, 0.4, BLUE)
local knob = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.new(0, 46, 0, 46),
	Position = UDim2.new(0.5, 0, 0.5, 0), BackgroundColor3 = BLUE, BackgroundTransparency = 0.25}, joy)
corner(knob, 23); stroke(knob, 0.3)
local moveTouch, lookTouch, joyCenter, joyVec = nil, nil, Vector2.zero, Vector2.zero
local joyRadius = 50

local function overHub(pos)
	if not holder.Visible then return false end
	local p0, sz = holder.AbsolutePosition, holder.AbsoluteSize
	return pos.X >= p0.X and pos.X <= p0.X + sz.X and pos.Y >= p0.Y and pos.Y <= p0.Y + sz.Y
end

local function keyAction(_, state, input)
	if not FC.active then return Enum.ContextActionResult.Pass end
	local k = input and keyMap[input.KeyCode]
	if k then keys[k] = (state == Enum.UserInputState.Begin) end
	return Enum.ContextActionResult.Sink
end

UIS.InputBegan:Connect(function(input, gp)
	if not FC.active or gp or input.UserInputType ~= Enum.UserInputType.Touch then return end
	local p = Vector2.new(input.Position.X, input.Position.Y)
	if overHub(p) then return end
	local vp = cam().ViewportSize
	if p.X < vp.X * 0.48 and not moveTouch then
		moveTouch, joyCenter, joyVec = input, p, Vector2.zero
		joy.Position = UDim2.new(0, p.X, 0, p.Y)
		knob.Position = UDim2.new(0.5, 0, 0.5, 0)
		joy.Visible = true
	elseif p.X >= vp.X * 0.48 and not lookTouch then
		lookTouch = input
	end
end)
UIS.InputChanged:Connect(function(input)
	if not FC.active then return end
	if input.UserInputType == Enum.UserInputType.Touch then
		if input == moveTouch then
			local d = Vector2.new(input.Position.X, input.Position.Y) - joyCenter
			if d.Magnitude > joyRadius then d = d.Unit * joyRadius end
			knob.Position = UDim2.new(0.5, d.X, 0.5, d.Y)
			joyVec = Vector2.new(d.X / joyRadius, -d.Y / joyRadius)
		elseif input == lookTouch then
			FC.yaw = FC.yaw - input.Delta.X * 0.35
			FC.pitch = math.clamp(FC.pitch - input.Delta.Y * 0.35, -89, 89)
		end
	elseif input.UserInputType == Enum.UserInputType.MouseMovement
		and UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then
		FC.yaw = FC.yaw - input.Delta.X * 0.2
		FC.pitch = math.clamp(FC.pitch - input.Delta.Y * 0.2, -89, 89)
	end
end)
UIS.InputEnded:Connect(function(input)
	if input == moveTouch then moveTouch, joyVec = nil, Vector2.zero; joy.Visible = false
	elseif input == lookTouch then lookTouch = nil end
end)

local stopSpectate -- defined in the Spectate section
local fcSet

local function startFreecam()
	local char = lp.Character
	local h = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not (h and root) then return false end
	if stopSpectate then stopSpectate() end
	h:UnequipTools()
	pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false) end)
	FC.falling = false
	FC.origAnchored = root.Anchored
	FC.frozen = root.CFrame
	root.Anchored = true
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
	if controls then controls:Disable() end
	local tg = lp:FindFirstChild("PlayerGui") and lp.PlayerGui:FindFirstChild("TouchGui")
	if tg then tg.Enabled = false end
	ContextActionService:BindActionAtPriority("UniversalHubFreecamSink", keyAction, false, SINK,
		Enum.KeyCode.W, Enum.KeyCode.A, Enum.KeyCode.S, Enum.KeyCode.D, Enum.KeyCode.E, Enum.KeyCode.Q,
		Enum.KeyCode.Space, Enum.KeyCode.LeftShift,
		Enum.PlayerActions.CharacterForward, Enum.PlayerActions.CharacterBackward,
		Enum.PlayerActions.CharacterLeft, Enum.PlayerActions.CharacterRight, Enum.PlayerActions.CharacterJump)

	if FC.remember and FC.savedPos then
		FC.pos, FC.pitch, FC.yaw = FC.savedPos, FC.savedPitch, FC.savedYaw
	else
		local cf = cam().CFrame
		FC.pos = cf.Position
		local x, y = cf:ToOrientation()
		FC.pitch, FC.yaw = math.deg(x), math.deg(y)
	end
	cam().CameraType = Enum.CameraType.Scriptable
	FC.active = true

	FC.conn = RunService.RenderStepped:Connect(function(dt)
		local c = lp.Character
		local r = c and c:FindFirstChild("HumanoidRootPart")
		if r then
			if FC.falling then
				local vel = r.AssemblyLinearVelocity
				local rp = RaycastParams.new()
				rp.FilterType = Enum.RaycastFilterType.Exclude
				rp.FilterDescendantsInstances = {c}
				local hit = workspace:Raycast(r.Position, Vector3.new(0, -(r.Size.Y / 2 + 0.35), 0), rp)
				local elapsed = tick() - FC.fallStart
				if elapsed > 0.15 and ((hit and math.abs(vel.Y) < 1.5) or elapsed > 8) then
					FC.falling = false
					r.Anchored = true
					r.AssemblyLinearVelocity = Vector3.zero
					r.AssemblyAngularVelocity = Vector3.zero
					FC.frozen = r.CFrame
				end
			else
				r.CFrame = FC.frozen
				r.Anchored = true
				r.AssemblyLinearVelocity = Vector3.zero
				r.AssemblyAngularVelocity = Vector3.zero
			end
		end

		local rot = CFrame.Angles(0, math.rad(FC.yaw), 0) * CFrame.Angles(math.rad(FC.pitch), 0, 0)
		local mv = Vector3.zero
		if joyVec.Magnitude > 0.05 then
			mv += rot.RightVector * joyVec.X + rot.LookVector * joyVec.Y
		end
		local f = (keys.W and 1 or 0) - (keys.S and 1 or 0)
		local rt = (keys.D and 1 or 0) - (keys.A and 1 or 0)
		local u = (keys.E and 1 or 0) - (keys.Q and 1 or 0)
		if f ~= 0 or rt ~= 0 or u ~= 0 then
			mv += rot.LookVector * f + rot.RightVector * rt + Vector3.yAxis * u
		end
		if mv.Magnitude > 0 then
			FC.pos += mv.Unit * (FC.speed * (keys.LeftShift and 2 or 1) * dt)
		end
		cam().CFrame = CFrame.new(FC.pos) * rot
	end)
	return true
end

local function stopFreecam()
	if not FC.active then return end
	FC.active = false
	if FC.conn then FC.conn:Disconnect() FC.conn = nil end
	ContextActionService:UnbindAction("UniversalHubFreecamSink")
	pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, true) end)
	moveTouch, lookTouch, joyVec = nil, nil, Vector2.zero
	joy.Visible = false
	if controls then controls:Enable() end
	local tg = lp:FindFirstChild("PlayerGui") and lp.PlayerGui:FindFirstChild("TouchGui")
	if tg then tg.Enabled = true end
	for k in pairs(keys) do keys[k] = false end
	if FC.remember then FC.savedPos, FC.savedPitch, FC.savedYaw = FC.pos, FC.pitch, FC.yaw end
	local c = lp.Character
	local h = c and c:FindFirstChildOfClass("Humanoid")
	local r = c and c:FindFirstChild("HumanoidRootPart")
	if h then cam().CameraSubject = h end
	if r then
		r.Anchored = FC.origAnchored
		if not FC.falling then
			r.AssemblyLinearVelocity = Vector3.zero
			r.AssemblyAngularVelocity = Vector3.zero
		end
	end
	FC.falling = false
	cam().CameraType = Enum.CameraType.Custom
end

-- Camera page
local pCam = addTab("Camera")
local fcCard = listCard(pCam, "Freecam")
fcSet = toggle(fcCard, "Freecam", function(v)
	if v then
		if not startFreecam() then fcSet(false, true) end
	else
		stopFreecam()
	end
end)
slider(fcCard, "Cam Speed", 10, 1000, FC.speed, function(v) FC.speed = v end)
toggle(fcCard, "Remember Position", function(v)
	FC.remember = v
	if not v then FC.savedPos, FC.savedPitch, FC.savedYaw = nil, nil, nil end
end)
button(fcCard, "Teleport Me To Cam", function()
	local c = lp.Character
	local h = c and c:FindFirstChildOfClass("Humanoid")
	local r = c and c:FindFirstChild("HumanoidRootPart")
	if FC.active and r and h then
		FC.falling = true
		FC.fallStart = tick()
		r.Anchored = false
		r.CFrame = CFrame.new(cam().CFrame.Position) * CFrame.Angles(0, math.rad(FC.yaw), 0)
		r.AssemblyLinearVelocity = Vector3.zero
		r.AssemblyAngularVelocity = Vector3.zero
		pcall(function() h:ChangeState(Enum.HumanoidStateType.Freefall) end)
	end
end)
local helpRow = row(fcCard, 44)
new("TextLabel", {Text = "PC: WASD + Q/E, hold right mouse to look, Shift = fast.\nMobile: left side joystick, right side drag to look.",
	Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = MUTED, TextWrapped = true, BackgroundTransparency = 1,
	Position = UDim2.new(0, 10, 0, 0), Size = UDim2.new(1, -20, 1, 0), TextXAlignment = Enum.TextXAlignment.Left}, helpRow)

-- Spectate page
local pSpec = addTab("Spectate")
local specCard = listCard(pSpec, "Spectate")
local specLbl = txt(specCard, "Not spectating", UDim2.new(), UDim2.new(1, 0, 0, 18), {color = MUTED, size = 12})
local spectating = nil

stopSpectate = function()
	spectating = nil
	specLbl.Text = "Not spectating"
	local h = hum()
	if h then cam().CameraSubject = h end
end
local function spectate(p)
	if not p or not p.Character then return end
	local h = p.Character:FindFirstChildOfClass("Humanoid")
	if not h then return end
	if FC.active then fcSet(false) end
	spectating = p
	cam().CameraType = Enum.CameraType.Custom
	cam().CameraSubject = h
	specLbl.Text = "Spectating: " .. p.DisplayName
end
local function others()
	local t = {}
	for _, p in ipairs(Players:GetPlayers()) do if p ~= lp then table.insert(t, p) end end
	return t
end
local function step(d)
	local t = others()
	if #t == 0 then return end
	local i = table.find(t, spectating) or (d > 0 and 0 or 1)
	spectate(t[((i - 1 + d) % #t) + 1])
end
button(specCard, "◀  Previous Player", function() step(-1) end)
button(specCard, "Next Player  ▶", function() step(1) end)
button(specCard, "Stop Spectating", stopSpectate)
button(specCard, "Teleport To Spectated Player", function()
	local r = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
	local tr = spectating and spectating.Character and spectating.Character:FindFirstChild("HumanoidRootPart")
	if r and tr then r.CFrame = tr.CFrame * CFrame.new(0, 0, 4) end
end)

local listCardF = listCard(pSpec, "Players")
local listRows = {}
local function refreshList()
	for _, r in ipairs(listRows) do r:Destroy() end
	listRows = {}
	local t = others()
	if #t == 0 then
		local r = row(listCardF, 30)
		txt(r, "No other players", UDim2.new(0, 12, 0, 0), UDim2.new(1, -24, 1, 0), {color = MUTED, size = 12})
		table.insert(listRows, r)
	end
	for _, p in ipairs(t) do
		local r = row(listCardF, 30)
		local b = new("TextButton", {Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1,
			Text = p.DisplayName .. "  (@" .. p.Name .. ")", Font = Enum.Font.GothamMedium, TextSize = 12,
			TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd}, r)
		new("UIPadding", {PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 8)}, b)
		b.MouseButton1Click:Connect(function() spectate(p) end)
		table.insert(listRows, r)
	end
end
refreshList()
Players.PlayerAdded:Connect(function() task.wait(0.2) refreshList() end)
Players.PlayerRemoving:Connect(function(p)
	if p == spectating then stopSpectate() end
	task.defer(refreshList)
end)
-- keep following the target after they (or you) respawn
RunService.RenderStepped:Connect(function()
	if not spectating or FC.active then return end
	local c = spectating.Character
	local h = c and c:FindFirstChildOfClass("Humanoid")
	if h and cam().CameraSubject ~= h then cam().CameraSubject = h end
end)

---------------------------------------------------------------- SKINS (ported from BONA Skin Changer, wrapped in do-block to save locals)
local ExecHub = {}    -- the Executor fills this in (editor text, run, show) for the AI tab
local PopupHub = {}   -- the Executor fills in PopupHub.show so other tabs can use the animated popup
local function BONA_initSkins()
	local InsertService = game:GetService("InsertService")

	local SKINS = {
		{name = "ALIEN", sub = "Local outfit"},
		{name = "OUTFIT 1", sub = "Local outfit"},
		{name = "OUTFIT 2", sub = "Local outfit"},
		{name = "OUTFIT 6", sub = "Headless"},
		{name = "BONA", sub = "Signature outfit"},
		{name = "NEW SKIN", sub = "Invisible legs - visual"},
	}
	local SKIN_ASSETS = {
		[1] = {ids = {135296002070804, 97875527870836, 16072291686, 135610651695612}},
		[2] = {ids = {15592661894, 5550364408, 6312623103, 117643913811336}},
		[3] = {ids = {138754481686105, 83972993348410, 75902648004142, 346678359}},
		[4] = {ids = {84919411340444, 18852198255, 9843097284, 123913269946783, 72864103625783}},
		[5] = {ids = {111835011450307, 105131101388933, 89792283174629, 138489178542039}},
		[6] = {ids = {104705732583473, 1145116885, 9843097284, 15046427166, 128823533211252}},
	}

	local SK = {active = false, selected = 1, visualParts = {}, charConn = nil, generation = 0}
	local function bumpGen() SK.generation += 1 return SK.generation end

	local function resetChar()
		for _, obj in ipairs(SK.visualParts) do pcall(function() obj:Destroy() end) end
		SK.visualParts = {}
		if SK.charConn then SK.charConn:Disconnect() SK.charConn = nil end
	end

	local function getObjects(assetId)
		local ok1, objs = pcall(function() return game:GetObjects("rbxassetid://" .. tostring(assetId)) end)
		if ok1 and objs and #objs > 0 then return objs end
		local ok2, model = pcall(function() return InsertService:LoadAsset(assetId) end)
		if ok2 and model then return {model} end
		return nil
	end

	local function findAttachment(char, name)
		for _, obj in ipairs(char:GetDescendants()) do
			if obj:IsA("Attachment") and obj.Name == name and not obj:FindFirstAncestorWhichIsA("Accessory") then
				return obj
			end
		end
	end

	local function hideWearables(char)
		for _, obj in ipairs(char:GetChildren()) do
			if obj:IsA("Accessory") or obj:IsA("Shirt") or obj:IsA("Pants") or obj:IsA("ShirtGraphic")
				or obj:IsA("CharacterMesh") then
				obj:Destroy()
			end
		end
		for _, obj in ipairs(char:GetDescendants()) do
			if obj:IsA("Decal") or obj:IsA("Texture") then obj:Destroy() end
		end
	end

	local function attachAccessory(acc, char, root, track)
		local handle = acc:FindFirstChild("Handle") or acc:FindFirstChildWhichIsA("BasePart", true)
		if not handle then return false end
		for _, obj in ipairs(acc:GetDescendants()) do
			if obj:IsA("BasePart") then
				obj.Anchored = false; obj.CanCollide = false; obj.CanTouch = false
				obj.CanQuery = false; obj.Massless = true
			end
		end
		acc.Parent = char
		local targetPart
		for _, obj in ipairs(handle:GetChildren()) do
			if obj:IsA("Attachment") then
				local att = findAttachment(char, obj.Name)
				if att then
					targetPart = att.Parent
					handle.CFrame = att.WorldCFrame * obj.CFrame:Inverse()
					break
				end
			end
		end
		if not targetPart then
			targetPart = char:FindFirstChild("LowerTorso") or char:FindFirstChild("Torso")
				or char:FindFirstChild("UpperTorso") or root
			handle.CFrame = root.CFrame
		end
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = targetPart
		weld.Part1 = handle
		weld.Parent = handle
		if track ~= false then table.insert(SK.visualParts, acc) end
		return true
	end

	local function applyOutfitToRig(char, idx, track)
		local data = SKIN_ASSETS[idx]
		if not data then return end
		hideWearables(char)
		local root = char:FindFirstChild("HumanoidRootPart")
		if not root then return end

		for _, id in ipairs(data.ids) do
			local objects = getObjects(id)
			if objects then
				for _, obj in ipairs(objects) do
					if obj:IsA("Accessory") or obj:IsA("Accoutrement") then
						attachAccessory(obj, char, root, track)
					else
						for _, sub in ipairs(obj:GetDescendants()) do
							if sub:IsA("Accessory") or sub:IsA("Accoutrement") then
								attachAccessory(sub:Clone(), char, root, track)
							end
						end
						local function addClothing(cl)
							if not (cl:IsA("Shirt") or cl:IsA("Pants") or cl:IsA("ShirtGraphic")) then return end
							for _, ex in ipairs(char:GetChildren()) do
								if ex.ClassName == cl.ClassName then ex:Destroy() end
							end
							local cloned = cl:Clone()
							cloned.Parent = char
							if track ~= false then table.insert(SK.visualParts, cloned) end
						end
						addClothing(obj)
						for _, sub in ipairs(obj:GetDescendants()) do addClothing(sub) end
						pcall(function() obj:Destroy() end)
					end
				end
			end
		end
	end

	local function applyOutfit(char, idx)
		if not char then return end
		local gen = bumpGen()
		task.wait()
		if gen ~= SK.generation then return end
		if lp.Character ~= char or not char.Parent then return end
		applyOutfitToRig(char, idx, true)
	end

	local function stopSkin()
		bumpGen()
		SK.active = false
		resetChar()
		local char = lp.Character
		if not char then return end
		for _, obj in ipairs(char:GetDescendants()) do
			if obj:IsA("Decal") or obj:IsA("Texture") then obj:Destroy() end
		end
		local head = char:FindFirstChild("Head")
		if head then
			head.Transparency = 0
			head.CanCollide = true
		end
		for _, name in ipairs({"LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "Left Leg"}) do
			local part = char:FindFirstChild(name)
			if part then part.Transparency = 0 end
		end
	end

	local function applySkin(idx)
		SK.selected = math.clamp(idx, 1, #SKINS)
		stopSkin()
		local char = lp.Character
		if not char then return end
		SK.active = true
		local selected = SK.selected
		applyOutfit(char, selected)
		SK.charConn = lp.CharacterAdded:Connect(function(newChar)
			task.wait(0.6)
			if SK.active and SK.selected == selected then applyOutfit(newChar, selected) end
		end)
	end

	-- 3D previews
	local function createPreviewRig()
		local ok1, rig = pcall(function()
			return Players:CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
		end)
		if ok1 and rig then return rig end
		local char = lp.Character
		if char then
			local prev = char.Archivable
			char.Archivable = true
			local clone = char:Clone()
			char.Archivable = prev
			if clone then
				for _, obj in ipairs(clone:GetDescendants()) do
					if obj:IsA("Script") or obj:IsA("LocalScript") or obj:IsA("ForceField") then obj:Destroy() end
				end
				return clone
			end
		end
		return nil
	end

	local orbitTargets = {}
	local function loadPreview(viewport, idx, loadingLbl)
		local world = Instance.new("WorldModel")
		world.Parent = viewport
		local pcam = Instance.new("Camera")
		pcam.FieldOfView = 38
		pcam.Parent = viewport
		viewport.CurrentCamera = pcam
		task.spawn(function()
			local rig = createPreviewRig()
			if not rig or not viewport.Parent then
				if loadingLbl then loadingLbl.Text = "N/A" end
				return
			end
			for _, part in ipairs(rig:GetDescendants()) do
				if part:IsA("BasePart") then part.Color = Color3.fromRGB(220, 220, 225) end
			end
			local root = rig:FindFirstChild("HumanoidRootPart")
			if root then
				root.Anchored = true
				rig:PivotTo(CFrame.new(0, 0, 0))
			end
			rig.Parent = world
			applyOutfitToRig(rig, idx, false)
			local okBox, cf, size = pcall(function() return rig:GetBoundingBox() end)
			local center = (okBox and cf and cf.Position) or (root and root.Position) or Vector3.zero
			local maxDim = (okBox and size and math.max(size.Y, size.X * 1.15, 5.2)) or 5.5
			local dist = (maxDim * 0.5 / math.tan(math.rad(pcam.FieldOfView * 0.5))) * 1.25
			pcam.CFrame = CFrame.lookAt(center + Vector3.new(0, dist * 0.08, -dist), center)
			table.insert(orbitTargets, {cam = pcam, center = center, dist = dist, offset = (idx - 1) * 0.65})
			if loadingLbl and loadingLbl.Parent then loadingLbl:Destroy() end
		end)
	end

	-- Skins tab UI
	local pSkin = addTab("Skins")
	local skCard = listCard(pSkin, "Skin Changer")
	local skLbl = txt(skCard, "No skin active", UDim2.new(), UDim2.new(1, 0, 0, 18), {color = MUTED, size = 12})
	local cards = {}
	local function refreshCards()
		for i, c in ipairs(cards) do
			local on = SK.active and SK.selected == i
			c.stroke.Color = on and BLUE or WHITE
			c.stroke.Transparency = on and 0.1 or 0.82
			c.check.Visible = on
		end
		skLbl.Text = SK.active and ("Active: " .. SKINS[SK.selected].name) or "No skin active"
	end
	button(skCard, "Remove Skin (respawn restores your look)", function() stopSkin() refreshCards() end)

	local grid = new("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1}, skCard)
	new("UIGridLayout", {CellSize = UDim2.new(0.5, -4, 0, 168), CellPadding = UDim2.new(0, 8, 0, 8),
		SortOrder = Enum.SortOrder.LayoutOrder}, grid)

	local thumbData = {}
	for i, skin in ipairs(SKINS) do
		local card = new("TextButton", {LayoutOrder = i, Text = "", AutoButtonColor = false, BackgroundColor3 = WHITE,
			BackgroundTransparency = 0.93, BorderSizePixel = 0}, grid)
		corner(card, 12)
		local cs = stroke(card, 0.82)
		local tb = new("Frame", {Position = UDim2.new(0, 6, 0, 6), Size = UDim2.new(1, -12, 0, 118),
			BackgroundColor3 = INK, BackgroundTransparency = 0.3, BorderSizePixel = 0}, card)
		corner(tb, 9)
		local vp = new("ViewportFrame", {Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1,
			Ambient = Color3.fromRGB(225, 225, 225), LightColor = WHITE, LightDirection = Vector3.new(0, -1, 1)}, tb)
		corner(vp, 9)
		local ll = txt(vp, "...", UDim2.new(), UDim2.new(1, 0, 1, 0), {color = MUTED, size = 11, align = Enum.TextXAlignment.Center})
		txt(card, skin.name, UDim2.new(0, 8, 0, 128), UDim2.new(1, -16, 0, 16), {font = Enum.Font.GothamBold, size = 11})
		txt(card, skin.sub, UDim2.new(0, 8, 0, 146), UDim2.new(1, -16, 0, 14), {color = MUTED, size = 9})
		local chk = new("TextLabel", {Text = "ON", Font = Enum.Font.GothamBold, TextSize = 9, TextColor3 = INK,
			BackgroundColor3 = BLUE, Size = UDim2.new(0, 30, 0, 18), AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -10, 0, 10), Visible = false, ZIndex = 3}, card)
		corner(chk, 9)
		card.Activated:Connect(function() applySkin(i) refreshCards() end)
		cards[i] = {stroke = cs, check = chk}
		thumbData[i] = {vp = vp, ll = ll}
	end

	-- load previews lazily (first time the tab is opened), staggered to avoid lag
	local started = false
	tabBtns["Skins"].MouseButton1Click:Connect(function()
		if started then return end
		started = true
		for i, t in ipairs(thumbData) do
			task.delay((i - 1) * 0.4, function() loadPreview(t.vp, i, t.ll) end)
		end
	end)

	RunService.RenderStepped:Connect(function()
		if not holder.Visible or not pages["Skins"].Visible then return end
		local t = os.clock()
		for _, item in ipairs(orbitTargets) do
			if item.cam and item.cam.Parent then
				local a = t * 0.85 + item.offset
				local pos = item.center + Vector3.new(math.sin(a) * item.dist, item.dist * 0.08, -math.cos(a) * item.dist)
				item.cam.CFrame = CFrame.lookAt(pos, item.center)
			end
		end
	end)
end
do
	local ok, err = pcall(BONA_initSkins)
	if not ok then warn("[BONA] Skins failed to load: " .. tostring(err)) end
end

---------------------------------------------------------------- BONA MOVEMENT (ported from Velvet Movement v1.8, renamed to BONA)
local function BONA_initMovement()
	local MV = {
		Anim = {
			PeekLeft = "122321203757460", PeekRight = "76424982385842",
			CrouchIdle = "109602961761132", CrouchWalk = "134301743319119",
			HeadLock = "121974370703684", Slide = "78375600391909", Crawl = "106501741606953",
			Run = "77128372412361", Walk = "71118455586086",
		},
		CrouchSpeed = 7, CrawlSpeed = 4, RunMult = 1, WalkMult = 0.7, Accel = 45, Decel = 70, Fade = 0.2,
		SlideDur = 0.8, SlideDelay = 0.2, SlideBoost = 12, SlideAnimStart = 2.4, SlideAnimNormal = 1, SlideAnimEase = 0.67,
		PeekStart = 17, PeekFreeze = 0.35, FirstPerson = 1.2, FirstPersonExit = 1.8,
	}
	local P = {Enabled = true, Walking = false, RunAnim = MV.Anim.Run, WalkAnim = MV.Anim.Walk}

	local Chr, Hum, Head, Animator, Neck
	local Tracks, BaseTrack, PeekTrack = {}, nil, nil
	local Crouching, Crawling, RunOn, RunHeld, PeekDir = false, false, false, false, nil
	local Sliding, SlideBoostOn, SlideSpeed, SlideDir = false, false, 16, Vector3.new(0, 0, -1)
	local NormalSpeed, CurrentSpeed, wasActive = 16, 16, false
	local setupToken, slideToken, peekGen = 0, 0, 0
	local TurnAttach, TurnAlign
	local prevAuto, camOwned, HeadHidden, CrawlMoving = true, false, false, false
	local syncUI, SetCrawling, SetRun, SetCrouch
	local tCrouch, tCrawl, tRun, tPeekL, tPeekR
	local fb = {}

	local function Running() return RunOn or RunHeld end

	---------------------------------------------------------------- tracks
	local function LoadTrack(id, priority)
		local a = Instance.new("Animation")
		a.AnimationId = "rbxassetid://" .. id
		local ok1, t = pcall(function() return Animator:LoadAnimation(a) end)
		if ok1 and t then
			t.Priority = priority
			t.Looped = true
			return t
		end
		return nil
	end
	local function RebuildLoco(kind)
		local old = Tracks[kind]
		if old then
			if BaseTrack == old then BaseTrack = nil end
			pcall(function() old:Stop(0) old:Destroy() end)
			Tracks[kind] = nil
		end
		if not Animator then return end
		local id = (kind == "Run") and P.RunAnim or P.WalkAnim
		if id and id ~= "" then Tracks[kind] = LoadTrack(id, Enum.AnimationPriority.Movement) end
	end
	local function SetupTracks()
		local A, AP = MV.Anim, Enum.AnimationPriority
		Tracks.CrouchIdle = LoadTrack(A.CrouchIdle, AP.Movement)
		Tracks.CrouchWalk = LoadTrack(A.CrouchWalk, AP.Movement)
		RebuildLoco("Run")
		RebuildLoco("Walk")
		Tracks.Crawl = LoadTrack(A.Crawl, AP.Movement)
		Tracks.PeekLeft = LoadTrack(A.PeekLeft, AP.Action)
		Tracks.PeekRight = LoadTrack(A.PeekRight, AP.Action)
		Tracks.HeadLock = LoadTrack(A.HeadLock, AP.Action2)
		Tracks.Slide = LoadTrack(A.Slide, AP.Action)
		if Tracks.Slide then Tracks.Slide.Looped = false end
	end
	local function SetupRotation(root)
		if TurnAlign then TurnAlign:Destroy() end
		if TurnAttach then TurnAttach:Destroy() end
		TurnAttach = Instance.new("Attachment")
		TurnAttach.Parent = root
		TurnAlign = Instance.new("AlignOrientation")
		TurnAlign.Mode = Enum.OrientationAlignmentMode.OneAttachment
		TurnAlign.Attachment0 = TurnAttach
		TurnAlign.Responsiveness = 11.5
		TurnAlign.MaxTorque = 100000
		TurnAlign.RigidityEnabled = false
		TurnAlign.Enabled = false
		TurnAlign.Parent = root
	end

	local function SetupCharacter(char)
		setupToken += 1
		slideToken += 1
		local tk = setupToken
		Chr, Hum, Head, Animator, Neck = nil, nil, nil, nil, nil
		Tracks, BaseTrack, PeekTrack = {}, nil, nil
		Sliding, SlideBoostOn, Crawling = false, false, false
		local h = char:WaitForChild("Humanoid")
		local hd = char:WaitForChild("Head")
		local root = char:WaitForChild("HumanoidRootPart")
		if tk ~= setupToken or not char.Parent then return end
		Chr, Hum, Head = char, h, hd
		local n = char:FindFirstChild("Neck", true)
		if n and n:IsA("Motor6D") then Neck = n end
		Animator = h:FindFirstChildOfClass("Animator")
		if not Animator then
			Animator = Instance.new("Animator")
			Animator.Parent = h
		end
		NormalSpeed = S.speedOn and 16 or h.WalkSpeed
		CurrentSpeed = h.WalkSpeed
		wasActive = false
		SetupTracks()
		SetupRotation(root)
	end

	---------------------------------------------------------------- base layer
	local function PlayBase(name)
		local t = Tracks[name]
		if not t then return end
		if BaseTrack == t and t.IsPlaying then return end
		if BaseTrack then BaseTrack:Stop(MV.Fade) end
		BaseTrack = t
		t:Play(MV.Fade)
	end
	local function StopBase()
		if BaseTrack then BaseTrack:Stop(MV.Fade) BaseTrack = nil end
	end
	local function CanLoco()
		if not Hum or Hum.FloorMaterial == Enum.Material.Air then return false end
		local st = Hum:GetState()
		return st ~= Enum.HumanoidStateType.Climbing and st ~= Enum.HumanoidStateType.Swimming
			and st ~= Enum.HumanoidStateType.Seated and st ~= Enum.HumanoidStateType.Freefall
			and st ~= Enum.HumanoidStateType.Jumping
	end
	local function UpdateBase()
		if not Hum or Hum.Health <= 0 or SlideBoostOn then return end
		if not P.Enabled then StopBase() return end
		if Crawling then StopBase() return end
		local moving = Hum.MoveDirection.Magnitude > 0.05
		if Crouching then
			PlayBase(moving and "CrouchWalk" or "CrouchIdle")
		elseif moving and Running() and Tracks.Run and CanLoco() then
			PlayBase("Run")
		elseif moving and P.Walking and not Running() and Tracks.Walk and CanLoco() then
			PlayBase("Walk")
		else
			StopBase()
		end
	end

	---------------------------------------------------------------- camera
	local function UpdateCamera()
		local cam = workspace.CurrentCamera
		if not cam or not Hum or not Head or FC.active or spectating then return end
		if PeekDir or Sliding or Crawling then
			cam.CameraSubject = Head
			camOwned = true
		elseif camOwned then
			cam.CameraSubject = Hum
			camOwned = false
		end
	end

	---------------------------------------------------------------- peek
	local function PlayPeek(name)
		local t = Tracks[name]
		if not t then return end
		if PeekTrack == t and t.IsPlaying then return end
		peekGen += 1
		local gen = peekGen
		if PeekTrack then PeekTrack:Stop(0) end
		PeekTrack = t
		t.Looped = false
		t:Play(0.05, 1, MV.PeekStart)
		task.spawn(function()
			while gen == peekGen and PeekTrack == t and t.IsPlaying do
				local len = t.Length
				if len > 0 then
					local freeze = math.max(0, len - MV.PeekFreeze)
					if t.TimePosition >= freeze then
						t.TimePosition = freeze
						t:AdjustSpeed(0)
						break
					end
				end
				task.wait()
			end
		end)
	end
	local function StopPeek()
		peekGen += 1
		if PeekTrack then PeekTrack:Stop(0.15) PeekTrack = nil end
	end
	local function UpdatePeek()
		if not Hum or Hum.Health <= 0 then return end
		local lock = Tracks.HeadLock
		if PeekDir and P.Enabled then
			if lock and not lock.IsPlaying then
				lock.Looped = true
				lock:Play(0, 1, 0)
				lock.TimePosition = 0
				lock:AdjustSpeed(0)
			end
			PlayPeek(PeekDir == "Left" and "PeekLeft" or "PeekRight")
		else
			StopPeek()
			if lock and lock.IsPlaying then lock:Stop(0.1) end
		end
		UpdateCamera()
	end
	local function StartPeek(dir)
		if not P.Enabled then return end
		PeekDir = dir
		UpdatePeek()
		syncUI()
	end
	local function EndPeek(dir)
		if PeekDir == dir then
			PeekDir = nil
			UpdatePeek()
			syncUI()
		end
	end

	---------------------------------------------------------------- speed (only writes WalkSpeed while a stance is active)
	local function BaseSpeed() return (S.speedOn and S.speed) or NormalSpeed end
	local function StanceSpeed()
		if Crawling then return MV.CrawlSpeed
		elseif Crouching then return MV.CrouchSpeed
		elseif Running() then return BaseSpeed() * MV.RunMult
		elseif P.Walking then return BaseSpeed() * MV.WalkMult end
		return nil
	end
	local function StepSpeed(dt)
		if not Hum or Hum.Health <= 0 or not P.Enabled then S.moveOwns = false return end
		if SlideBoostOn then
			CurrentSpeed = SlideSpeed
			wasActive = true
			S.moveOwns = true
			Hum.WalkSpeed = CurrentSpeed
			return
		end
		local target = StanceSpeed()
		if not target then
			if wasActive and math.abs(CurrentSpeed - BaseSpeed()) > 0.05 then
				target = BaseSpeed()
			else
				wasActive = false
				S.moveOwns = false
				CurrentSpeed = Hum.WalkSpeed
				return
			end
		else
			wasActive = true
		end
		S.moveOwns = true
		local delta = target - CurrentSpeed
		local rate = (delta > 0 and MV.Accel or MV.Decel) * dt
		CurrentSpeed += math.clamp(delta, -rate, rate)
		if math.abs(target - CurrentSpeed) < 0.001 then CurrentSpeed = target end
		Hum.WalkSpeed = CurrentSpeed
	end

	---------------------------------------------------------------- slide
	local function EndSlideTurn()
		if TurnAlign then
			TurnAlign.Enabled = false
			TurnAlign.Responsiveness = 11.5
		end
		if Hum then Hum.AutoRotate = prevAuto end
	end
	local function Slide()
		if not P.Enabled or Sliding or Crawling or not Hum or Hum.Health <= 0 then return end
		local track = Tracks.Slide
		if not track then return end
		local hum = Hum
		slideToken += 1
		local tk = slideToken
		Sliding = true

		local root = hum.RootPart
		local look = root and root.CFrame.LookVector or Vector3.new(0, 0, -1)
		local flat = Vector3.new(look.X, 0, look.Z)
		if flat.Magnitude < 0.01 then flat = Vector3.new(0, 0, -1) end
		SlideDir = flat.Unit
		prevAuto = hum.AutoRotate
		hum.AutoRotate = false
		if TurnAlign then
			TurnAlign.CFrame = CFrame.lookAt(Vector3.zero, SlideDir)
			TurnAlign.Responsiveness = 999
			TurnAlign.Enabled = true
		end
		UpdateCamera()
		track:Play(0.05, 1, MV.SlideAnimStart)

		task.spawn(function()
			local el = 0
			while el < MV.SlideAnimEase and tk == slideToken and track.IsPlaying do
				el += task.wait()
				if tk ~= slideToken then return end
				local a = math.clamp(el / MV.SlideAnimEase, 0, 1)
				local eased = 1 - (1 - a) ^ 3
				track:AdjustSpeed(MV.SlideAnimStart + (MV.SlideAnimNormal - MV.SlideAnimStart) * eased)
			end
			if tk == slideToken and track.IsPlaying then track:AdjustSpeed(MV.SlideAnimNormal) end
		end)

		task.wait(MV.SlideDelay)
		if tk ~= slideToken or hum ~= Hum then return end
		if hum.Health <= 0 then
			Sliding = false
			EndSlideTurn()
			UpdateCamera()
			return
		end
		SlideSpeed = CurrentSpeed + MV.SlideBoost
		SlideBoostOn = true
		CurrentSpeed = SlideSpeed
		S.moveOwns = true
		hum.WalkSpeed = SlideSpeed
		hum:Move(SlideDir, false)

		task.wait(MV.SlideDur - MV.SlideDelay)
		if tk ~= slideToken or hum ~= Hum then return end
		SlideBoostOn = false
		hum:Move(Vector3.zero, false)
		if track.IsPlaying then track:Stop(0.15) end
		Sliding = false
		EndSlideTurn()
		UpdateCamera()
		UpdateBase()
	end
	RunService:BindToRenderStep("BONASlideSteer", Enum.RenderPriority.Input.Value + 1, function()
		if not SlideBoostOn or not Hum or Hum.Health <= 0 then return end
		local cam = workspace.CurrentCamera
		if controls and cam then
			local ok1, mvv = pcall(function() return controls:GetMoveVector() end)
			if ok1 and mvv and mvv.Magnitude > 0.05 then
				local w = cam.CFrame:VectorToWorldSpace(mvv)
				w = Vector3.new(w.X, 0, w.Z)
				if w.Magnitude > 0.05 then SlideDir = w.Unit end
			end
		end
		Hum:Move(SlideDir, false)
		if TurnAlign then TurnAlign.CFrame = CFrame.lookAt(Vector3.zero, SlideDir) end
	end)

	---------------------------------------------------------------- crouch / crawl / run
	local function CancelStance()
		if Crawling then SetCrawling(false) end
		Crouching = false
	end
	SetRun = function(v)
		if v and not P.Enabled then return end
		if v then CancelStance() end
		RunOn = v
		UpdateBase()
		syncUI()
	end
	SetCrouch = function(v)
		if v and not P.Enabled then return end
		Crouching = v
		if v then RunOn = false end
		UpdateBase()
		syncUI()
	end
	SetCrawling = function(v)
		if not Hum or Hum.Health <= 0 or Crawling == v then return end
		if v and (not P.Enabled or Sliding) then return end
		local track = Tracks.Crawl
		if not track then return end
		Crawling = v
		if v then
			RunOn = false
			prevAuto = Hum.AutoRotate
			Hum.AutoRotate = false
			if TurnAlign then
				TurnAlign.Responsiveness = 11.5
				TurnAlign.Enabled = true
			end
			track:Play(0.15, 1, 1)
			CrawlMoving = false
			track:AdjustSpeed(0)
		else
			Hum.AutoRotate = prevAuto
			if TurnAlign then TurnAlign.Enabled = false end
			track:Stop(0.15)
			CrawlMoving = false
		end
		UpdateBase()
		UpdateCamera()
		syncUI()
	end
	local function UpdateCrawl()
		if not Crawling or not Hum or Hum.Health <= 0 then return end
		local md = Hum.MoveDirection
		if TurnAlign and md.Magnitude > 0.05 then
			TurnAlign.CFrame = CFrame.lookAt(Vector3.zero, Vector3.new(md.X, 0, md.Z))
		end
		local track = Tracks.Crawl
		if not track or not track.IsPlaying then return end
		local moving = md.Magnitude > 0.05
		if moving ~= CrawlMoving then
			CrawlMoving = moving
			track:AdjustSpeed(moving and 1 or 0)
		end
	end
	local function ResetAll()
		SetCrawling(false)
		Crouching, RunOn, RunHeld, PeekDir = false, false, false, nil
		UpdateBase()
		UpdatePeek()
		S.moveOwns = false
		syncUI()
	end

	---------------------------------------------------------------- loops + input
	RunService.Heartbeat:Connect(function()
		if not Hum or Hum.Health <= 0 or not P.Enabled then return end
		UpdateBase()
		UpdateCrawl()
	end)
	RunService.PreSimulation:Connect(function(dt)
		StepSpeed(dt)
		if Neck and PeekTrack and PeekTrack.IsPlaying then Neck.Transform = CFrame.identity end
	end)
	RunService:BindToRenderStep("BONAHeadHide", Enum.RenderPriority.Camera.Value + 1, function()
		local cam = workspace.CurrentCamera
		if not P.Enabled or not cam or not Head or not Head.Parent then return end
		local d = (cam.CFrame.Position - Head.Position).Magnitude
		local inFirst = HeadHidden and d < MV.FirstPersonExit or (not HeadHidden and d < MV.FirstPerson)
		if inFirst or HeadHidden then
			local v = inFirst and 1 or 0
			Head.LocalTransparencyModifier = v
			for _, c in ipairs(Chr:GetChildren()) do
				if c:IsA("Accessory") then
					local hd = c:FindFirstChild("Handle")
					if hd and hd:IsA("BasePart") then hd.LocalTransparencyModifier = v end
				end
			end
			HeadHidden = inFirst
		end
	end)
	UIS.InputBegan:Connect(function(input, gp)
		if gp or not P.Enabled or UIS:GetFocusedTextBox() then return end
		local k = input.KeyCode
		if k == Enum.KeyCode.C then SetCrouch(not Crouching)
		elseif k == Enum.KeyCode.X then SetCrawling(not Crawling)
		elseif k == Enum.KeyCode.Q then StartPeek("Left")
		elseif k == Enum.KeyCode.E then StartPeek("Right")
		elseif k == Enum.KeyCode.LeftControl then
			CancelStance()
			RunHeld = true
			UpdateBase()
			syncUI()
		end
	end)
	UIS.InputEnded:Connect(function(input)
		local k = input.KeyCode
		if k == Enum.KeyCode.Q then EndPeek("Left")
		elseif k == Enum.KeyCode.E then EndPeek("Right")
		elseif k == Enum.KeyCode.LeftControl and RunHeld then
			RunHeld = false
			UpdateBase()
			syncUI()
		end
	end)
	lp.CharacterAdded:Connect(function(char)
		Crouching, RunOn, RunHeld, PeekDir, HeadHidden, camOwned = false, false, false, nil, false, false
		SetupCharacter(char)
		syncUI()
	end)

	---------------------------------------------------------------- floating on-screen buttons (BONA style)
	local btnFrame = new("Frame", {AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -12, 1, -120),
		Size = UDim2.new(0, 160, 0, 126), BackgroundTransparency = 1, Visible = false}, gui)
	local wantButtons = UIS.TouchEnabled
	local function refreshButtons() btnFrame.Visible = wantButtons and not holder.Visible end
	holder:GetPropertyChangedSignal("Visible"):Connect(refreshButtons)
	refreshButtons()
	new("UIGridLayout", {CellSize = UDim2.new(0, 76, 0, 34), CellPadding = UDim2.new(0, 8, 0, 8),
		SortOrder = Enum.SortOrder.LayoutOrder}, btnFrame)
	local function fbtn(name, order, onDown, onUp)
		local b = new("TextButton", {LayoutOrder = order, Text = name, Font = Enum.Font.GothamBold, TextSize = 11,
			TextColor3 = WHITE, BackgroundColor3 = INK, BackgroundTransparency = 0.25, AutoButtonColor = false}, btnFrame)
		corner(b, 10)
		stroke(b, 0.55, BLUE)
		if onUp then
			b.MouseButton1Down:Connect(onDown)
			b.MouseButton1Up:Connect(onUp)
			b.MouseLeave:Connect(onUp)
		else
			b.Activated:Connect(onDown)
		end
		fb[name] = b
	end
	fbtn("CROUCH", 1, function() SetCrouch(not Crouching) end)
	fbtn("CRAWL", 2, function() SetCrawling(not Crawling) end)
	fbtn("PEEK L", 3, function() StartPeek("Left") end, function() EndPeek("Left") end)
	fbtn("PEEK R", 4, function() StartPeek("Right") end, function() EndPeek("Right") end)
	fbtn("RUN", 5, function() SetRun(not RunOn) end)
	fbtn("SLIDE", 6, function() task.spawn(Slide) end)

	---------------------------------------------------------------- hub tab
	local pMove = addTab("Movement")
	local mvCard = listCard(pMove, "BONA Movement")
	toggle(mvCard, "Enable BONA Movement", function(v)
		P.Enabled = v
		if not v then ResetAll() end
	end, true)
	tCrouch = toggle(mvCard, "Crouch  (C)", function(v) SetCrouch(v) end)
	tCrawl = toggle(mvCard, "Crawl  (X)", function(v) SetCrawling(v) end)
	tRun = toggle(mvCard, "Run  (hold Ctrl)", function(v) SetRun(v) end)
	tPeekL = toggle(mvCard, "Peek Left  (Q)", function(v) if v then StartPeek("Left") else EndPeek("Left") end end)
	tPeekR = toggle(mvCard, "Peek Right  (E)", function(v) if v then StartPeek("Right") else EndPeek("Right") end end)
	button(mvCard, "Slide", function() task.spawn(Slide) end)
	toggle(mvCard, "Walking mode (slower until Run)", function(v) P.Walking = v UpdateBase() end)
	toggle(mvCard, "On-screen buttons (shown when the hub is closed)", function(v) wantButtons = v refreshButtons() end, UIS.TouchEnabled)

	local function ParseId(raw)
		local t = tostring(raw):gsub("%s+", ""):lower()
		t = t:gsub("^rbxassetid://", ""):gsub("^https?://www%.roblox%.com/asset/%?id=", "")
		if t:match("^%d+$") and #t <= 20 then return t end
		return nil
	end
	local animCard = listCard(pMove, "Animations  (id, Default or None)")
	local function animEditor(title, kind)
		local key = kind .. "Anim"
		local r = row(animCard, 34)
		txt(r, title, UDim2.new(0, 12, 0, 0), UDim2.new(0, 50, 1, 0))
		local box = new("TextBox", {Position = UDim2.new(0, 62, 0.5, -12), Size = UDim2.new(1, -74, 0, 24),
			BackgroundColor3 = INK, BackgroundTransparency = 0.3, BorderSizePixel = 0, TextColor3 = WHITE,
			PlaceholderText = "animation id", PlaceholderColor3 = MUTED, Font = Enum.Font.GothamMedium, TextSize = 12,
			ClearTextOnFocus = false, Text = P[key]}, r)
		corner(box, 8)
		local function commit(id)
			P[key] = id
			box.Text = id
			RebuildLoco(kind)
			UpdateBase()
		end
		box.FocusLost:Connect(function()
			local id = ParseId(box.Text)
			if id then commit(id) else box.Text = P[key] end
		end)
		button(animCard, title .. ": Default", function() commit(MV.Anim[kind]) end)
		button(animCard, title .. ": None (avatar's own)", function() commit("") end)
	end
	animEditor("Run", "Run")
	animEditor("Walk", "Walk")

	syncUI = function()
		if tCrouch then tCrouch(Crouching, true) end
		if tCrawl then tCrawl(Crawling, true) end
		if tRun then tRun(Running(), true) end
		if tPeekL then tPeekL(PeekDir == "Left", true) end
		if tPeekR then tPeekR(PeekDir == "Right", true) end
		local function mark(name, on) fb[name].BackgroundColor3 = on and BLUE2 or INK end
		mark("CROUCH", Crouching)
		mark("CRAWL", Crawling)
		mark("PEEK L", PeekDir == "Left")
		mark("PEEK R", PeekDir == "Right")
		mark("RUN", Running())
	end

	if lp.Character then task.spawn(SetupCharacter, lp.Character) end
end
do
	local ok, err = pcall(BONA_initMovement)
	if not ok then warn("[BONA] Movement failed to load: " .. tostring(err)) end
end

---------------------------------------------------------------- DEATH FX (ported from BONA VFX | stage 1: engine + 8 effects)
local function BONA_initDeathFX()
	local Debris = game:GetService("Debris")
	local Workspace = game:GetService("Workspace")
	local rng = Random.new()
	local RANDOM_ID = "__random__"
	local DFX = {Selected = RANDOM_ID, SkipLocal = false, Enabled = true, MaxActive = 12, DefaultLifetime = 8}

	do
		local old = Workspace:FindFirstChild("BONA_LocalVFX")
		if old then old:Destroy() end
	end
	local EffectsFolder = Instance.new("Folder")
	EffectsFolder.Name = "BONA_LocalVFX"
	EffectsFolder.Parent = Workspace

	------------------------------------------------------------ UTIL
	local Util = {}
	function Util.Rand(a, b) return rng:NextNumber(a, b) end
	function Util.RandInt(a, b) return rng:NextInteger(a, b) end
	function Util.RandomDirection() return rng:NextUnitVector() end
	function Util.RandomHorizontal()
		local a = rng:NextNumber(0, math.pi * 2)
		return Vector3.new(math.cos(a), 0, math.sin(a))
	end
	function Util.Tween(inst, duration, props, style, direction)
		local t = TweenService:Create(inst, TweenInfo.new(duration, style or Enum.EasingStyle.Quad,
			direction or Enum.EasingDirection.Out), props)
		t:Play()
		return t
	end
	function Util.NewPart(parent, props)
		local p = Instance.new("Part")
		p.Anchored = true; p.CanCollide = false; p.CanTouch = false; p.CanQuery = false; p.CastShadow = false
		p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
		p.Material = Enum.Material.SmoothPlastic
		p.Size = Vector3.new(1, 1, 1)
		for k, v in pairs(props or {}) do p[k] = v end
		p.Parent = parent
		return p
	end
	function Util.Move(parts, cfs)
		if #parts == 0 then return end
		if parts[1]:IsDescendantOf(Workspace) then
			local ok1 = pcall(Workspace.BulkMoveTo, Workspace, parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
			if ok1 then return end
		end
		for i, p in ipairs(parts) do p.CFrame = cfs[i] end
	end
	function Util.GetRigType(model)
		local h = model:FindFirstChildOfClass("Humanoid")
		return (h and h.RigType == Enum.HumanoidRigType.R15) and "R15" or "R6"
	end
	function Util.GetBounds(model)
		local ok1, cf, size = pcall(function() return model:GetBoundingBox() end)
		if ok1 and cf then return cf, size end
		local root = model:FindFirstChild("HumanoidRootPart") or model:FindFirstChildWhichIsA("BasePart", true)
		return root and root.CFrame or CFrame.new(), Vector3.new(2, 5, 1)
	end
	function Util.GetGround(origin, ignoreList, maxDistance)
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = ignoreList or {}
		local res = Workspace:Raycast(origin, Vector3.new(0, -(maxDistance or 40), 0), params)
		return res and res.Position or nil
	end
	function Util.PointInPart(part)
		local s = part.Size
		return part.CFrame:PointToWorldSpace(Vector3.new(rng:NextNumber(-0.5, 0.5) * s.X,
			rng:NextNumber(-0.5, 0.5) * s.Y, rng:NextNumber(-0.5, 0.5) * s.Z))
	end
	function Util.Hide(part)
		part.Transparency = 1
		for _, d in ipairs(part:GetChildren()) do
			if d:IsA("Decal") or d:IsA("Texture") then d.Transparency = 1 end
		end
	end
	function Util.FadeOut(part, duration, style, direction)
		Util.Tween(part, duration, {Transparency = 1}, style, direction)
		for _, d in ipairs(part:GetChildren()) do
			if d:IsA("Decal") or d:IsA("Texture") then Util.Tween(d, duration, {Transparency = 1}, style, direction) end
		end
	end
	function Util.StripTextures(model, removeDecals)
		for _, d in ipairs(model:GetDescendants()) do
			if d:IsA("Clothing") or d:IsA("ShirtGraphic") or d:IsA("SurfaceAppearance") then d:Destroy()
			elseif d:IsA("MeshPart") then d.TextureID = ""
			elseif d:IsA("SpecialMesh") then d.TextureId = ""
			elseif removeDecals and (d:IsA("Decal") or d:IsA("Texture")) then d:Destroy() end
		end
	end
	function Util.Recolor(parts, color, material, duration, transparency)
		for _, p in ipairs(parts) do
			if material then p.Material = material end
			local goal = {Color = color}
			if transparency then goal.Transparency = transparency end
			if duration and duration > 0 then Util.Tween(p, duration, goal)
			else for k, v in pairs(goal) do p[k] = v end end
		end
	end
	function Util.Emitter(parent, props)
		local e = Instance.new("ParticleEmitter")
		for k, v in pairs(props or {}) do e[k] = v end
		e.Parent = parent
		return e
	end
	function Util.Emit(parent, count, props)
		local copy = table.clone(props or {})
		copy.Enabled = false; copy.Rate = 0
		local e = Util.Emitter(parent, copy)
		e:Emit(count)
		return e
	end
	function Util.SmokeProps(color, maxSize)
		return {
			Texture = "rbxasset://textures/particles/smoke_main.dds",
			Color = ColorSequence.new(color or Color3.fromRGB(80, 80, 80)),
			Size = NumberSequence.new((maxSize or 6) * 0.4, maxSize or 6),
			Transparency = NumberSequence.new(0.35, 1),
			Lifetime = NumberRange.new(1.2, 2.2), Speed = NumberRange.new(4, 10),
			SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, 4, 0),
		}
	end
	function Util.SparkProps(color, size)
		return {
			Color = ColorSequence.new(color or Color3.new(1, 1, 1)),
			Size = NumberSequence.new(size or 0.5, 0),
			Lifetime = NumberRange.new(0.5, 1.2), Speed = NumberRange.new(8, 22),
			SpreadAngle = Vector2.new(180, 180), LightEmission = 1,
		}
	end
	function Util.Flash(parent, position, color, brightness, range, duration)
		duration = duration or 0.5
		local p = Util.NewPart(parent, {Transparency = 1, CFrame = CFrame.new(position)})
		local light = Instance.new("PointLight")
		light.Color = color; light.Brightness = brightness or 6; light.Range = range or 18
		light.Parent = p
		Util.Tween(light, duration, {Brightness = 0, Range = 0})
		Debris:AddItem(p, duration + 0.2)
		return p
	end
	function Util.Shockwave(parent, position, color, maxDiameter, duration)
		local ring = Util.NewPart(parent, {
			Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 1, 1),
			CFrame = CFrame.new(position) * CFrame.Angles(0, 0, math.rad(90)),
			Color = color, Material = Enum.Material.Neon, Transparency = 0.25,
		})
		Util.Tween(ring, duration or 0.5, {Size = Vector3.new(0.3, maxDiameter, maxDiameter), Transparency = 1})
		return ring
	end
	function Util.Lightning(parent, from, to, color, thickness, segments)
		segments = segments or 10
		local dir = to - from
		local points = {from}
		for i = 1, segments - 1 do
			table.insert(points, from + dir * (i / segments) + Vector3.new(Util.Rand(-1, 1), 0, Util.Rand(-1, 1)) * 3)
		end
		table.insert(points, to)
		local bolts = {}
		for i = 1, #points - 1 do
			local a, b = points[i], points[i + 1]
			local len = (b - a).Magnitude
			if len > 0.01 then
				table.insert(bolts, Util.NewPart(parent, {
					Size = Vector3.new(thickness or 0.6, thickness or 0.6, len),
					CFrame = CFrame.lookAt(a, b, Vector3.new(1, 0, 0)) * CFrame.new(0, 0, -len / 2),
					Color = color, Material = Enum.Material.Neon,
				}))
			end
		end
		return bolts
	end
	function Util.Shake(parts, duration, intensity)
		local base = {}
		for i, p in ipairs(parts) do base[i] = p.CFrame end
		local start = os.clock()
		local conn
		conn = RunService.Heartbeat:Connect(function()
			local done = (os.clock() - start) >= duration
			for i, p in ipairs(parts) do
				if p.Parent then
					p.CFrame = done and base[i] or (base[i] + Vector3.new(Util.Rand(-1, 1), Util.Rand(-1, 1), Util.Rand(-1, 1)) * intensity)
				end
			end
			if done then conn:Disconnect() end
		end)
	end
	function Util.MakeShards(parent, part, count, opts)
		opts = opts or {}
		local items = {}
		local origin = opts.Origin or part.Position
		for _ = 1, count do
			local s = Util.Rand(opts.MinSize or 0.3, opts.MaxSize or 0.8)
			local color = opts.Color or part.Color
			if type(color) == "function" then color = color() end
			local shard = Util.NewPart(parent, {
				Size = Vector3.new(s, s * Util.Rand(0.4, 1), s * Util.Rand(0.5, 1.2)),
				CFrame = CFrame.new(Util.PointInPart(part)) * CFrame.Angles(Util.Rand(0, 6.28), Util.Rand(0, 6.28), Util.Rand(0, 6.28)),
				Color = color, Material = opts.Material or part.Material, Transparency = opts.Transparency or 0,
			})
			local dir = shard.Position - origin
			dir = (dir.Magnitude > 0.1) and dir.Unit or Util.RandomDirection()
			table.insert(items, {
				Part = shard,
				Velocity = dir * Util.Rand(opts.MinSpeed or 15, opts.MaxSpeed or 40)
					+ Vector3.new(0, Util.Rand(opts.MinUp or 10, opts.MaxUp or 30), 0),
				Spin = Util.RandomDirection() * Util.Rand(5, 20),
			})
		end
		return items
	end
	function Util.Ballistic(items, opts)
		opts = opts or {}
		local gravity = opts.Gravity or 90
		local drag = opts.Drag or 0
		local bounce = opts.Bounce or 0.35
		local groundY = opts.GroundY or -math.huge
		local duration = opts.Duration or 4
		local fadeAfter = opts.FadeAfter or (duration - 1)
		local fadeTime = opts.FadeTime or 1
		local start = os.clock()
		local faded = false
		local parts, cfs = {}, {}
		local conn
		conn = RunService.Heartbeat:Connect(function(dt)
			local elapsed = os.clock() - start
			if elapsed > duration then conn:Disconnect() return end
			if not faded and elapsed >= fadeAfter then
				faded = true
				for _, it in ipairs(items) do
					if it.Part.Parent then Util.FadeOut(it.Part, fadeTime) end
				end
			end
			table.clear(parts); table.clear(cfs)
			for _, it in ipairs(items) do
				local p = it.Part
				if p.Parent and not it.Settled then
					local v = it.Velocity
					if drag > 0 then v = v * math.max(0, 1 - drag * dt) end
					v = v - Vector3.new(0, gravity * dt, 0)
					local cf = p.CFrame
					local pos = cf.Position + v * dt
					local spin = it.Spin or Vector3.zero
					local half = it.Radius or (math.max(p.Size.X, p.Size.Y, p.Size.Z) / 2)
					if pos.Y < groundY + half and v.Y < 0 then
						pos = Vector3.new(pos.X, groundY + half, pos.Z)
						if -v.Y < 4 then
							it.Settled = true
							v = Vector3.zero
						else
							v = Vector3.new(v.X * 0.65, -v.Y * bounce, v.Z * 0.65)
							spin = spin * 0.6
							it.Spin = spin
						end
					end
					it.Velocity = v
					table.insert(parts, p)
					table.insert(cfs, CFrame.new(pos) * cf.Rotation * CFrame.Angles(spin.X * dt, spin.Y * dt, spin.Z * dt))
				end
			end
			Util.Move(parts, cfs)
		end)
	end

	------------------------------------------------------------ EFFECT REGISTRY
	local Effects, EffectsByName = {}, {}
	local function AddEffect(name, description, playFunction, lifetime)
		local def = {Name = name, Description = description or "", Play = playFunction, Lifetime = lifetime or DFX.DefaultLifetime}
		local existing = EffectsByName[name]
		if existing then
			local idx = table.find(Effects, existing)
			if idx then table.remove(Effects, idx) end
		end
		table.insert(Effects, def)
		EffectsByName[name] = def
		return def
	end

	------------------------------------------------------------ EFFECTS
	AddEffect("Shatter", "The body breaks into glassy shards.", function(ctx)
		Util.Flash(ctx.Folder, ctx.Center, Color3.fromRGB(200, 235, 255), 5, 18, 0.35)
		local items = {}
		for _, part in ipairs(ctx.Parts) do
			for _, it in ipairs(Util.MakeShards(ctx.Folder, part, 6, {Material = Enum.Material.Glass, Transparency = 0.15, Origin = ctx.Center})) do
				table.insert(items, it)
			end
			Util.Hide(part)
		end
		Util.Ballistic(items, {GroundY = ctx.Ground.Y, Duration = 5, FadeAfter = 3.5, FadeTime = 1.3})
	end, 7)

	AddEffect("Disintegrate", "Turns to dust and blows away in the wind.", function(ctx)
		local wind = Util.RandomHorizontal() * Util.Rand(10, 16)
		for _, part in ipairs(ctx.Parts) do
			local vol = part.Size.X * part.Size.Y * part.Size.Z
			for _ = 1, math.clamp(math.floor(vol * 2.2), 4, 14) do
				local s = Util.Rand(0.2, 0.45)
				local dust = Util.NewPart(ctx.Folder, {
					Size = Vector3.new(s, s, s),
					CFrame = CFrame.new(Util.PointInPart(part)) * CFrame.Angles(Util.Rand(0, 6), Util.Rand(0, 6), Util.Rand(0, 6)),
					Color = part.Color,
				})
				task.delay(Util.Rand(0.1, 1.4), function()
					if not dust.Parent then return end
					local drift = wind + Vector3.new(Util.Rand(-3, 3), Util.Rand(2, 8), Util.Rand(-3, 3))
					Util.Tween(dust, Util.Rand(1.4, 2.4), {
						CFrame = (dust.CFrame + drift) * CFrame.Angles(Util.Rand(-3, 3), Util.Rand(-3, 3), 0),
						Transparency = 1,
					}, Enum.EasingStyle.Sine, Enum.EasingDirection.In)
				end)
			end
			task.delay(Util.Rand(0, 1), function() if part.Parent then Util.FadeOut(part, 0.5) end end)
		end
	end, 6)

	AddEffect("Explosion", "Blows the body apart in a fiery blast.", function(ctx)
		local c = ctx.Center
		local anchor = Util.NewPart(ctx.Folder, {Transparency = 1, CFrame = CFrame.new(c)})
		Util.Flash(ctx.Folder, c, Color3.fromRGB(255, 170, 60), 10, 30, 0.6)
		Util.Shockwave(ctx.Folder, ctx.Ground + Vector3.new(0, 0.2, 0), Color3.fromRGB(255, 200, 120), 28, 0.5)
		Util.Emit(anchor, 45, {
			Texture = "rbxasset://textures/particles/fire_main.dds",
			Color = ColorSequence.new(Color3.fromRGB(255, 200, 80), Color3.fromRGB(255, 60, 20)),
			Size = NumberSequence.new(4, 0), Transparency = NumberSequence.new(0, 1),
			Lifetime = NumberRange.new(0.5, 1), Speed = NumberRange.new(20, 40),
			SpreadAngle = Vector2.new(180, 180), LightEmission = 1,
		})
		Util.Emit(anchor, 25, Util.SmokeProps(Color3.fromRGB(60, 60, 60), 9))
		local items = {}
		for _, part in ipairs(ctx.Parts) do
			local dir = part.Position - c
			dir = (dir.Magnitude > 0.5) and dir.Unit or Util.RandomDirection()
			table.insert(items, {Part = part, Velocity = dir * Util.Rand(35, 60) + Vector3.new(0, Util.Rand(25, 45), 0),
				Spin = Util.RandomDirection() * Util.Rand(8, 18)})
			Util.Tween(part, 0.5, {Color = Color3.fromRGB(35, 30, 28)})
		end
		Util.Ballistic(items, {GroundY = ctx.Ground.Y, Duration = 4.5, FadeAfter = 3, FadeTime = 1.2})
	end, 7)

	AddEffect("Freeze & Shatter", "Frozen solid, then it bursts into ice.", function(ctx)
		local ice = Color3.fromRGB(150, 220, 255)
		Util.StripTextures(ctx.Ghost, true)
		Util.Recolor(ctx.Parts, ice, Enum.Material.Ice, 0.4, 0.1)
		local anchor = Util.NewPart(ctx.Folder, {Transparency = 1, CFrame = CFrame.new(ctx.Center)})
		local frost = Util.SparkProps(Color3.new(1, 1, 1), 0.6)
		frost.Speed = NumberRange.new(3, 9)
		Util.Emit(anchor, 30, frost)
		Util.Shake(ctx.Parts, 1.2, 0.08)
		task.wait(1.4)
		if not ctx.Folder.Parent then return end
		Util.Flash(ctx.Folder, ctx.Center, ice, 6, 20, 0.4)
		Util.Shockwave(ctx.Folder, ctx.Ground + Vector3.new(0, 0.2, 0), ice, 18, 0.5)
		local items = {}
		for _, part in ipairs(ctx.Parts) do
			for _, it in ipairs(Util.MakeShards(ctx.Folder, part, 5, {
				Color = function() return ice:Lerp(Color3.new(1, 1, 1), Util.Rand(0, 0.5)) end,
				Material = Enum.Material.Ice, Transparency = 0.1, Origin = ctx.Center})) do
				table.insert(items, it)
			end
			Util.Hide(part)
		end
		Util.Emit(anchor, 40, frost)
		Util.Ballistic(items, {GroundY = ctx.Ground.Y, Duration = 4, FadeAfter = 2.8, FadeTime = 1.1})
	end, 8)

	AddEffect("Petrify", "Turns to stone, then crumbles to rubble.", function(ctx)
		local stone = Color3.fromRGB(120, 120, 126)
		Util.StripTextures(ctx.Ghost, true)
		Util.Recolor(ctx.Parts, stone, Enum.Material.Slate, 0.9, 0)
		task.wait(1.7)
		if not ctx.Folder.Parent then return end
		local anchor = Util.NewPart(ctx.Folder, {Transparency = 1, CFrame = CFrame.new(ctx.Ground + Vector3.new(0, 1, 0))})
		Util.Emit(anchor, 25, Util.SmokeProps(Color3.fromRGB(140, 140, 140), 6))
		local items = {}
		for _, part in ipairs(ctx.Parts) do
			for _, it in ipairs(Util.MakeShards(ctx.Folder, part, 5, {
				Color = function() return stone:Lerp(Color3.new(0, 0, 0), Util.Rand(0, 0.4)) end,
				Material = Enum.Material.Slate, MinSize = 0.4, MaxSize = 0.9,
				MinSpeed = 2, MaxSpeed = 9, MinUp = 0, MaxUp = 6, Origin = ctx.Center})) do
				table.insert(items, it)
			end
			Util.Hide(part)
		end
		Util.Ballistic(items, {GroundY = ctx.Ground.Y, Duration = 4, FadeAfter = 2.8, FadeTime = 1.1, Bounce = 0.25})
	end, 8)

	AddEffect("Lightning Strike", "A bolt from the sky fries the body.", function(ctx)
		local color = Color3.fromRGB(190, 220, 255)
		local top = ctx.Center + Vector3.new(Util.Rand(-6, 6), 70, Util.Rand(-6, 6))
		Util.StripTextures(ctx.Ghost, true)
		local anchor = Util.NewPart(ctx.Folder, {Transparency = 1, CFrame = CFrame.new(ctx.Center)})
		for i = 1, 3 do
			local bolts = Util.Lightning(ctx.Folder, top, ctx.Center, color, 0.9)
			Util.Flash(ctx.Folder, ctx.Center, color, 12, 40, 0.15)
			if i == 1 then
				Util.Recolor(ctx.Parts, Color3.fromRGB(25, 25, 25), Enum.Material.Slate, 0.08)
				Util.Emit(anchor, 40, Util.SparkProps(color, 0.4))
				Util.Shockwave(ctx.Folder, ctx.Ground + Vector3.new(0, 0.2, 0), color, 20, 0.4)
			end
			task.wait(0.08)
			for _, b in ipairs(bolts) do b:Destroy() end
			task.wait(0.06)
		end
		if not ctx.Folder.Parent then return end
		Util.Shake(ctx.Parts, 0.7, 0.15)
		Util.Emit(anchor, 25, Util.SmokeProps(Color3.fromRGB(50, 50, 50), 5))
		task.wait(0.8)
		for _, p in ipairs(ctx.Parts) do Util.FadeOut(p, 1.2) end
	end, 5)

	AddEffect("Ascend", "Turns into light and rises to the sky.", function(ctx)
		local gold = Color3.fromRGB(255, 244, 200)
		Util.Recolor(ctx.Parts, Color3.new(1, 1, 1), Enum.Material.Neon, 0.4, 0.1)
		local pillar = Util.NewPart(ctx.Folder, {
			Shape = Enum.PartType.Cylinder, Size = Vector3.new(90, 5, 5),
			CFrame = CFrame.new(ctx.Ground + Vector3.new(0, 45, 0)) * CFrame.Angles(0, 0, math.rad(90)),
			Color = gold, Material = Enum.Material.Neon, Transparency = 0.55,
		})
		Util.Tween(pillar, 2.8, {Size = Vector3.new(90, 0.4, 0.4), Transparency = 1}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		Util.Flash(ctx.Folder, ctx.Center, gold, 8, 28, 2.5)
		Util.Shockwave(ctx.Folder, ctx.Ground + Vector3.new(0, 0.2, 0), gold, 16, 0.8)
		local anchor = Util.NewPart(ctx.Folder, {Transparency = 1, CFrame = CFrame.new(ctx.Center)})
		local sparkles = Util.Emitter(anchor, {
			Rate = 70, Color = ColorSequence.new(gold), Size = NumberSequence.new(0.5, 0),
			Lifetime = NumberRange.new(0.8, 1.5), Speed = NumberRange.new(1, 5),
			SpreadAngle = Vector2.new(180, 180), LightEmission = 1,
		})
		task.wait(0.5)
		if not ctx.Folder.Parent then return end
		for _, p in ipairs(ctx.Parts) do
			Util.Tween(p, 2.6, {CFrame = p.CFrame + Vector3.new(0, 30, 0)}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			Util.FadeOut(p, 2.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end
		Util.Tween(anchor, 2.6, {CFrame = anchor.CFrame + Vector3.new(0, 30, 0)}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.wait(2.6)
		sparkles.Enabled = false
	end, 6)

	AddEffect("Ghost Soul", "A translucent soul drifts up and fades.", function(ctx)
		local blue = Color3.fromRGB(180, 225, 255)
		Util.Recolor(ctx.Parts, blue, Enum.Material.Neon, 0.35, 0.45)
		local anchor = Util.NewPart(ctx.Folder, {Transparency = 1, CFrame = CFrame.new(ctx.Center)})
		local wisps = Util.SmokeProps(blue, 3)
		wisps.Rate = 25
		wisps.Acceleration = Vector3.new(0, 2, 0)
		local wispEmitter = Util.Emitter(anchor, wisps)
		task.wait(0.4)
		if not ctx.Folder.Parent then return end
		local duration = 3.4
		for _, p in ipairs(ctx.Parts) do Util.FadeOut(p, duration, Enum.EasingStyle.Quad, Enum.EasingDirection.In) end
		local parts, base, cfs = {}, {}, {}
		for i, p in ipairs(ctx.Parts) do parts[i] = p; base[i] = p.CFrame end
		parts[#parts + 1] = anchor
		base[#base + 1] = anchor.CFrame
		local start = os.clock()
		while ctx.Folder.Parent do
			local t = (os.clock() - start) / duration
			if t >= 1 then break end
			local offset = Vector3.new(math.sin(t * 14) * 1.1 * t, 24 * t * t, math.cos(t * 11) * 1.1 * t)
			for i = 1, #parts do cfs[i] = base[i] + offset end
			Util.Move(parts, cfs)
			RunService.Heartbeat:Wait()
		end
		wispEmitter.Enabled = false
	end, 6)

	-- >>> NEXT STAGES: more effects get added right above this line <<<

	------------------------------------------------------------ ENGINE
	local function trySet(inst, prop, value) pcall(function() inst[prop] = value end) end

	local function makeGhost(model, parent)
		local ghost
		pcall(function()
			local was = model.Archivable
			model.Archivable = true
			ghost = model:Clone()
			model.Archivable = was
		end)
		if not ghost then
			ghost = Instance.new("Model")
			for _, d in ipairs(model:GetDescendants()) do
				if d:IsA("BasePart") then
					pcall(function()
						local was = d.Archivable
						d.Archivable = true
						local copy = d:Clone()
						d.Archivable = was
						if copy then copy.Parent = ghost end
					end)
				end
			end
		end
		ghost.Name = "Ghost"
		for _, d in ipairs(ghost:GetDescendants()) do
			if d:IsA("LuaSourceContainer") or d:IsA("JointInstance") or d:IsA("Constraint") or d:IsA("WeldConstraint")
				or d:IsA("Sound") or d:IsA("ForceField") or d:IsA("BillboardGui") or d:IsA("ParticleEmitter")
				or d:IsA("Fire") or d:IsA("Smoke") or d:IsA("Sparkles") or d:IsA("Trail") or d:IsA("Beam")
				or d:IsA("Highlight") or d:IsA("Animator") or d:IsA("BodyMover") then
				d:Destroy()
			end
		end
		local root = ghost:FindFirstChild("HumanoidRootPart")
		if root then root:Destroy() end
		for _, d in ipairs(ghost:GetDescendants()) do
			if d:IsA("BasePart") then
				d.Anchored = true; d.CanCollide = false; d.CanTouch = false; d.CanQuery = false
			elseif d:IsA("Humanoid") then
				trySet(d, "BreakJointsOnDeath", false)
				trySet(d, "RequiresNeck", false)
				trySet(d, "DisplayDistanceType", Enum.HumanoidDisplayDistanceType.None)
				trySet(d, "HealthDisplayType", Enum.HumanoidHealthDisplayType.AlwaysOff)
				trySet(d, "EvaluateStateMachine", false)
			end
		end
		ghost.Parent = parent
		return ghost
	end

	local hiddenModels = {}
	local function hideModel(model)
		if hiddenModels[model] then return end
		local isLocal = (model == lp.Character)
		local undo = {}
		local function remember(inst, prop, newValue)
			local old = inst[prop]
			inst[prop] = newValue
			table.insert(undo, function() inst[prop] = old end)
		end
		for _, d in ipairs(model:GetDescendants()) do
			if d:IsA("BasePart") then
				remember(d, "Transparency", 1)
				remember(d, "CanCollide", false)
				remember(d, "CanTouch", false)
				remember(d, "CanQuery", false)
				if isLocal then remember(d, "Anchored", true) end
			elseif d:IsA("Decal") or d:IsA("Texture") then remember(d, "Transparency", 1)
			elseif d:IsA("BillboardGui") then remember(d, "Enabled", false)
			elseif d:IsA("Humanoid") then remember(d, "DisplayDistanceType", Enum.HumanoidDisplayDistanceType.None) end
		end
		hiddenModels[model] = function()
			hiddenModels[model] = nil
			for _, f in ipairs(undo) do pcall(f) end
		end
		model.AncestryChanged:Connect(function()
			if not model:IsDescendantOf(game) then hiddenModels[model] = nil end
		end)
	end
	local function restoreModel(model)
		local r = hiddenModels[model]
		if r then r() end
	end

	local function buildContext(model, effect)
		local cf, size = Util.GetBounds(model)
		local center = cf.Position
		local ctx = {IsPreview = false, Model = model, Humanoid = model:FindFirstChildOfClass("Humanoid"),
			Rig = Util.GetRigType(model), Center = center, Size = size, Height = size.Y}
		ctx.Ground = Util.GetGround(center, {model, EffectsFolder}) or (center - Vector3.new(0, size.Y / 2, 0))
		local folder = Instance.new("Folder")
		folder.Name = effect.Name
		folder.Parent = EffectsFolder
		ctx.Folder = folder
		ctx.Ghost = makeGhost(model, folder)
		ctx.Parts = {}
		for _, d in ipairs(ctx.Ghost:GetDescendants()) do
			if d:IsA("BasePart") and d.Transparency < 1 then table.insert(ctx.Parts, d) end
		end
		ctx.Head = ctx.Ghost:FindFirstChild("Head")
		ctx.Torso = ctx.Ghost:FindFirstChild("UpperTorso") or ctx.Ghost:FindFirstChild("Torso")
		ctx.Root = ctx.Torso or ctx.Parts[1]
		return ctx
	end

	local activeEffects = 0
	local function playEffect(model, effect)
		if activeEffects >= DFX.MaxActive then return end
		local ok1, ctx = pcall(buildContext, model, effect)
		if not ok1 then warn("[DeathFX] could not prepare '" .. effect.Name .. "': " .. tostring(ctx)) return end
		activeEffects += 1
		hideModel(model)
		task.delay(effect.Lifetime or DFX.DefaultLifetime, function()
			activeEffects -= 1
			if ctx.Folder then ctx.Folder:Destroy() end
		end)
		task.spawn(function()
			local success, err = pcall(effect.Play, ctx)
			if not success then
				warn("[DeathFX] effect '" .. effect.Name .. "' errored: " .. tostring(err))
				restoreModel(model)
				if ctx.Folder then ctx.Folder:Destroy() end
			end
		end)
	end

	local function pickEffect()
		if #Effects == 0 then return nil end
		if DFX.Selected == RANDOM_ID then return Effects[rng:NextInteger(1, #Effects)] end
		return EffectsByName[DFX.Selected] or Effects[1]
	end

	local tracked = {}
	local function untrack(h)
		local conns = tracked[h]
		if conns then
			for _, c in ipairs(conns) do c:Disconnect() end
			tracked[h] = nil
		end
	end
	local function trackHumanoid(h)
		if tracked[h] or h:IsDescendantOf(EffectsFolder) then return end
		local conns = {}
		tracked[h] = conns
		local handled = h.Health <= 0
		local function died()
			if handled then return end
			handled = true
			if not DFX.Enabled then return end
			local model = h.Parent
			if not model or not model:IsA("Model") then return end
			if DFX.SkipLocal and model == lp.Character then return end
			local effect = pickEffect()
			if effect then playEffect(model, effect) end
		end
		table.insert(conns, h.Died:Connect(died))
		table.insert(conns, h.HealthChanged:Connect(function(health)
			if health <= 0 then died()
			elseif handled then
				handled = false
				if h.Parent then restoreModel(h.Parent) end
			end
		end))
		table.insert(conns, h.AncestryChanged:Connect(function()
			if not h:IsDescendantOf(Workspace) then untrack(h) end
		end))
	end
	Workspace.DescendantAdded:Connect(function(inst) if inst:IsA("Humanoid") then trackHumanoid(inst) end end)
	for _, inst in ipairs(Workspace:GetDescendants()) do
		if inst:IsA("Humanoid") then trackHumanoid(inst) end
	end

	local previewDebounce = false
	local function previewSelected()
		if previewDebounce then return false, "Please wait a moment..." end
		local char = lp.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if not root then return false, "No character to preview on" end
		local effect = pickEffect()
		if not effect then return false, "No effects registered" end
		previewDebounce = true
		task.delay(0.6, function() previewDebounce = false end)
		local dummy = makeGhost(char, EffectsFolder)
		dummy.Name = "PreviewDummy"
		local pivot = dummy:GetPivot()
		local target = root.Position + root.CFrame.LookVector * 10
		dummy:PivotTo(CFrame.new(target) * pivot.Rotation * CFrame.Angles(0, math.pi, 0))
		Debris:AddItem(dummy, (effect.Lifetime or DFX.DefaultLifetime) + 2)
		playEffect(dummy, effect)
		return true, "Previewing: " .. effect.Name
	end

	------------------------------------------------------------ HUB TAB
	local pFx = addTab("Death FX")
	local fxCard = listCard(pFx, "Death Effects")
	local function selName() return DFX.Selected == RANDOM_ID and "Random (every death)" or DFX.Selected end
	local fxStatus = txt(fxCard, "Selected: " .. selName(), UDim2.new(), UDim2.new(1, 0, 0, 18), {color = MUTED, size = 12})
	toggle(fxCard, "Enable death effects", function(v) DFX.Enabled = v end, true)
	toggle(fxCard, "Skip my own character", function(v) DFX.SkipLocal = v end)

	local fxList = listCard(pFx, "Effects (" .. #Effects .. ")")
	local fxRows = {}
	local function refreshSel()
		for id, r in pairs(fxRows) do
			local on = DFX.Selected == id
			r.Color = on and BLUE or WHITE
			r.Transparency = on and 0.1 or 0.82
		end
		fxStatus.Text = "Selected: " .. selName()
	end
	button(fxCard, "Preview in the world", function()
		local _, msg = previewSelected()
		fxStatus.Text = msg
		task.delay(1.6, function() fxStatus.Text = "Selected: " .. selName() end)
	end)
	local function addFxRow(id, title, desc)
		local r = row(fxList, 40)
		fxRows[id] = stroke(r, 0.82)
		txt(r, title, UDim2.new(0, 12, 0, 4), UDim2.new(1, -24, 0, 16), {font = Enum.Font.GothamBold, size = 12})
		txt(r, desc, UDim2.new(0, 12, 0, 21), UDim2.new(1, -24, 0, 14), {color = MUTED, size = 10})
		local b = new("TextButton", {Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = ""}, r)
		b.Activated:Connect(function() DFX.Selected = id refreshSel() end)
	end
	addFxRow(RANDOM_ID, "Random", "A different random effect on every death")
	for _, def in ipairs(Effects) do addFxRow(def.Name, def.Name, def.Description) end
	refreshSel()
end
do
	local ok, err = pcall(BONA_initDeathFX)
	if not ok then warn("[BONA] DeathFX failed to load: " .. tostring(err)) end
end

---------------------------------------------------------------- ANTI LAG (lighter graphics; the executor loop turns it on automatically)
local ANTILAG = {on = false}
do
	local Lighting = game:GetService("Lighting")
	local saved = {}            -- instance -> original Enabled value
	local addedConns = {}
	local savedQuality, savedShadows
	local gen = 0

	local function lighten(inst)
		if inst:IsA("ParticleEmitter") or inst:IsA("Trail") or inst:IsA("Beam") or inst:IsA("Fire") or inst:IsA("Smoke")
			or inst:IsA("Sparkles") or inst:IsA("BloomEffect") or inst:IsA("BlurEffect") or inst:IsA("SunRaysEffect")
			or inst:IsA("DepthOfFieldEffect") or inst:IsA("ColorCorrectionEffect") then
			if inst:FindFirstAncestor("BONA_LocalVFX") then return end   -- keep the hub's own death effects
			if saved[inst] == nil then saved[inst] = inst.Enabled end
			inst.Enabled = false
		end
	end

	-- scan in small slices so turning it on never hitches the game
	local function scan(root, myGen)
		local n = 0
		for _, d in ipairs(root:GetDescendants()) do
			if myGen ~= gen then return end
			lighten(d)
			n += 1
			if n % 600 == 0 then task.wait() end
		end
	end

	function ANTILAG.set(v)
		if v == ANTILAG.on then return end
		ANTILAG.on = v
		gen += 1
		local myGen = gen
		for _, c in ipairs(addedConns) do c:Disconnect() end
		addedConns = {}
		if v then
			pcall(function()
				local rs = settings().Rendering
				savedQuality = rs.QualityLevel
				rs.QualityLevel = Enum.QualityLevel.Level01
			end)
			savedShadows = Lighting.GlobalShadows
			Lighting.GlobalShadows = false
			for _, root in ipairs({workspace, Lighting}) do
				table.insert(addedConns, root.DescendantAdded:Connect(lighten))
				task.spawn(scan, root, myGen)
			end
		else
			pcall(function()
				if savedQuality then settings().Rendering.QualityLevel = savedQuality end
			end)
			if savedShadows ~= nil then Lighting.GlobalShadows = savedShadows end
			for inst, was in pairs(saved) do
				if inst.Parent then pcall(function() inst.Enabled = was end) end
			end
			saved = {}
		end
	end
end

---------------------------------------------------------------- EXECUTOR (code editor with line numbers, New Line button, undo, execute)
local function BONA_initExecutor()
	local RED = Color3.fromRGB(255, 120, 130)
	local GREEN = Color3.fromRGB(120, 230, 165)

	local pExec = addTab("Executor")

	-- EX = Executor, SSPY = SimpleSpy
	local setMode
	local modeRow = new("Frame", {Size = UDim2.new(1, -6, 0, 34), BackgroundTransparency = 1}, pExec)
	new("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8)}, modeRow)
	local modeBtns = {}
	for _, m in ipairs({{"EX", "EX  Executor", TAB_ICON_IMAGES.Executor}, {"SSPY", "SSPY  Spy", ICON_RADAR}, {"LIB", "LIB  Scripts", "114334671982047"}}) do
		local b = new("TextButton", {Text = m[2], Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = WHITE,
			BackgroundColor3 = INK, BackgroundTransparency = 0.25, AutoButtonColor = false, Size = UDim2.new(1 / 3, -6, 1, 0)}, modeRow)
		corner(b, 10); stroke(b, 0.55, BLUE)
		if m[3] then
			new("ImageLabel", {Image = "rbxassetid://" .. m[3], BackgroundTransparency = 1, BorderSizePixel = 0,
				ScaleType = Enum.ScaleType.Fit, Size = UDim2.new(0, 16, 0, 16), Position = UDim2.new(0, 14, 0.5, -8)}, b)
		end
		b.Activated:Connect(function() setMode(m[1]) end)
		modeBtns[m[1]] = b
	end

	local exCard = listCard(pExec, "BONA Executor")

	-- editor frame -----------------------------------------------------
	local ed = new("Frame", {Size = UDim2.new(1, 0, 0, 190), BackgroundColor3 = INK, BackgroundTransparency = 0.25,
		BorderSizePixel = 0, ClipsDescendants = true}, exCard)
	corner(ed, 10); stroke(ed, 0.6, BLUE)

	local scroll = new("ScrollingFrame", {Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0,
		ScrollBarThickness = 3, ScrollBarImageColor3 = BLUE, ScrollingDirection = Enum.ScrollingDirection.XY,
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.XY}, ed)
	new("UIPadding", {PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6), PaddingLeft = UDim.new(0, 4),
		PaddingRight = UDim.new(0, 8)}, scroll)

	local FONT, SIZE = Enum.Font.Code, 13
	local gutter = new("TextLabel", {Size = UDim2.new(0, 34, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1, Font = FONT, TextSize = SIZE, TextColor3 = MUTED, TextXAlignment = Enum.TextXAlignment.Right,
		TextYAlignment = Enum.TextYAlignment.Top, Text = "1"}, scroll)
	new("Frame", {Position = UDim2.new(0, 38, 0, 0), Size = UDim2.new(0, 1, 1, 0), BackgroundColor3 = WHITE,
		BackgroundTransparency = 0.85, BorderSizePixel = 0}, scroll)

	local box = new("TextBox", {Position = UDim2.new(0, 46, 0, 0), Size = UDim2.new(0, 280, 0, 170),
		AutomaticSize = Enum.AutomaticSize.XY, BackgroundTransparency = 1, BorderSizePixel = 0, Font = FONT, TextSize = SIZE,
		TextColor3 = Color3.fromRGB(235, 240, 255), PlaceholderText = "-- write your script here", PlaceholderColor3 = MUTED,
		MultiLine = true, TextWrapped = false, ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top, Text = '-- BONA Executor\nprint("Hello from BONA")'}, scroll)

	-- status line --------------------------------------------------------
	local status = new("TextLabel", {Size = UDim2.new(1, 0, 0, 16), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
		Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = MUTED, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top, Text = "Ready"}, exCard)
	local function setStatus(msg, color)
		status.Text = msg
		status.TextColor3 = color or MUTED
	end

	-- line numbers -------------------------------------------------------
	local function lineCount(text)
		local _, n = text:gsub("\n", "")
		return n + 1
	end
	local function refreshGutter()
		local n = math.min(lineCount(box.Text), 50000)
		local parts = table.create(n)
		for i = 1, n do parts[i] = tostring(i) end
		gutter.Text = table.concat(parts, "\n")
	end

	local gTok = 0
	local function scheduleGutter()
		gTok += 1
		local tk = gTok
		task.delay(0.12, function() if tk == gTok then refreshGutter() end end)
	end

	-- grow the editor so a pasted script is shown in full (up to a tall limit, then it scrolls)
	local function fitEditor()
		local lines = lineCount(box.Text)
		local lh = (box.TextBounds.Y > 0) and (box.TextBounds.Y / lines) or (SIZE + 2)
		ed.Size = UDim2.new(1, 0, 0, math.clamp(math.floor(lines * lh) + 24, 190, 520))
	end
	box:GetPropertyChangedSignal("TextBounds"):Connect(fitEditor)

	-- undo history -------------------------------------------------------
	local hist, suppress, snapTok = {box.Text}, false, 0
	local function snapshot()
		if box.Text ~= hist[#hist] then
			table.insert(hist, box.Text)
			if #hist > 40 then table.remove(hist, 1) end
		end
	end
	local lastLen = #box.Text
	box:GetPropertyChangedSignal("Text"):Connect(function()
		local len = #box.Text
		if math.abs(len - lastLen) > 60 then
			-- looks like a paste or a load: show everything right now (no delay), grow the editor, jump to the top
			gTok += 1
			refreshGutter()
			fitEditor()
			scroll.CanvasPosition = Vector2.new(0, 0)
		else
			scheduleGutter()
		end
		lastLen = len
		if suppress then return end
		snapTok += 1
		local tk = snapTok
		task.delay(0.8, function() if tk == snapTok then snapshot() end end)
	end)
	refreshGutter()

	-- cursor tracking (tapping a button unfocuses the box, so remember the last position) ----
	local lastCursor
	box:GetPropertyChangedSignal("CursorPosition"):Connect(function()
		if box.CursorPosition > 0 then lastCursor = box.CursorPosition end
	end)

	local function scrollToCursor(pos)
		local before = box.Text:sub(1, pos - 1)
		local line = lineCount(before) - 1
		local lines = lineCount(box.Text)
		local lh = (box.TextBounds.Y > 0) and (box.TextBounds.Y / lines) or SIZE
		local y = line * lh
		local view = scroll.AbsoluteWindowSize.Y - 14
		local cp = scroll.CanvasPosition
		if y < cp.Y then
			scroll.CanvasPosition = Vector2.new(cp.X, y)
		elseif y + lh > cp.Y + view then
			scroll.CanvasPosition = Vector2.new(cp.X, y + lh - view)
		end
	end

	-- insert text at the cursor; newline mode keeps (and extends) the indentation ---------
	local function insertAtCursor(ins, newline)
		snapshot()
		local text = box.Text
		local pos = math.clamp(lastCursor or (#text + 1), 1, #text + 1)
		local before, after = text:sub(1, pos - 1), text:sub(pos)
		local add = ins
		if newline then
			local cur = before:match("([^\n]*)$") or ""
			local indent = cur:match("^[ \t]*") or ""
			local t = cur:match("^%s*(.-)%s*$") or ""
			if t:match("then$") or t:match("do$") or t == "else" or t:match("repeat$") or t:match("{$")
				or (t:match("%)$") and t:find("function", 1, true)) then
				indent = indent .. "    "
			end
			add = "\n" .. indent
		end
		box.Text = before .. add .. after
		local newPos = #before + #add + 1
		lastCursor = newPos
		box:CaptureFocus()
		task.wait()
		box.CursorPosition = newPos
		scrollToCursor(newPos)
	end

	-- buttons -------------------------------------------------------------
	local function btnRow(items)
		local r = new("Frame", {Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1}, exCard)
		new("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6)}, r)
		local n = #items
		for _, it in ipairs(items) do
			local b = new("TextButton", {Text = it[1], Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = WHITE,
				BackgroundColor3 = it.accent and BLUE2 or WHITE, BackgroundTransparency = it.accent and 0.15 or 0.9,
				AutoButtonColor = false, Size = UDim2.new(1 / n, -(6 * (n - 1)) / n, 1, 0)}, r)
			corner(b, 10); stroke(b, 0.75, it.accent and BLUE or WHITE)
			b.Activated:Connect(it[2])
		end
	end

	-- animated popup: pops in, holds, then fades up. Failure shakes.
	local toast
	local function popup(ok, msg)
		if toast then toast:Destroy() toast = nil end
		local color = ok and GREEN or RED
		local g = new("CanvasGroup", {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 22),
			Size = UDim2.new(0, 210, 0, 46), BackgroundColor3 = INK, BackgroundTransparency = 0.05, BorderSizePixel = 0,
			ZIndex = 300, GroupTransparency = 1}, gui)
		corner(g, 23); stroke(g, 0.15, color)
		local sc = new("UIScale", {Scale = 0.6}, g)
		local dot = new("TextLabel", {Size = UDim2.new(0, 30, 0, 30), Position = UDim2.new(0, 8, 0.5, -15), BackgroundColor3 = color,
			BorderSizePixel = 0, Text = ok and "OK" or "X", Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = INK}, g)
		corner(dot, 15)
		txt(g, msg, UDim2.new(0, 48, 0, 0), UDim2.new(1, -58, 1, 0), {font = Enum.Font.GothamBold, size = 15, color = color})
		toast = g

		tween(g, 0.25, {GroupTransparency = 0})
		TweenService:Create(sc, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()

		task.spawn(function()
			if not ok then
				for _, dx in ipairs({-8, 8, -6, 6, -3, 3, 0}) do
					if toast ~= g then return end
					tween(g, 0.045, {Position = UDim2.new(0.5, dx, 0, 22)})
					task.wait(0.045)
				end
			end
			task.wait(1.6)
			if toast ~= g then return end
			tween(g, 0.3, {GroupTransparency = 1, Position = UDim2.new(0.5, 0, 0, 6)})
			TweenService:Create(sc, TweenInfo.new(0.3), {Scale = 0.85}):Play()
			task.wait(0.32)
			if toast == g then toast = nil end
			g:Destroy()
		end)
	end

	-- clipboard helpers (tries every common executor function name)
	local function getClip()
		local fn = readclipboard or getclipboard or getclipboardtext or get_clipboard or fromclipboard
			or (Clipboard and Clipboard.get) or (syn and syn.get_clipboard)
		if not fn then return nil, "unavailable" end
		local ok1, clip = pcall(fn)
		if ok1 and type(clip) == "string" and clip ~= "" then return clip end
		return nil, "empty"
	end
	local function setClip(text)
		local fn = setclipboard or toclipboard or set_clipboard or (Clipboard and Clipboard.set) or (syn and syn.write_clipboard)
		if not fn then return false end
		return (pcall(fn, text))
	end

	-- runs ANY source text (no size limit, it never goes through the editor box)
	local function runSource(code)
		if (code:gsub("%s", "")) == "" then setStatus("Nothing to run") return end
		local loader = loadstring or load
		if not loader then setStatus("Not work: loadstring is not available here", RED) popup(false, "Not work") return end
		local fn, err = loader(code)
		if not fn then
			setStatus("Not work: syntax error - " .. tostring(err), RED)
			popup(false, "Not work")
			warn("[BONA Executor] Not work: syntax error - " .. tostring(err))
			return
		end
		setStatus("Running...")
		task.spawn(function()
			local ok1, e = pcall(fn)
			if ok1 then
				setStatus("Successfully", GREEN)
				popup(true, "Successfully")
				print("[BONA Executor] Successfully")
			else
				setStatus("Not work: " .. tostring(e), RED)
				popup(false, "Not work")
				warn("[BONA Executor] Not work: " .. tostring(e))
			end
		end)
	end

	PopupHub.show = popup
	ExecHub.getCode = function() return box.Text end
	ExecHub.setCode = function(t) snapshot() box.Text = t end
	ExecHub.run = runSource
	ExecHub.show = function() setMode("EX") selectTab("Executor") end
	local function runCode() runSource(box.Text) end

	btnRow({
		{"New Line", function() insertAtCursor("", true) end},
		{"Tab", function() insertAtCursor("    ", false) end},
		{"Undo", function()
			snapshot()
			if #hist > 1 then
				table.remove(hist)
				suppress = true
				box.Text = hist[#hist]
				suppress = false
				refreshGutter()
				setStatus("Undone")
			end
		end},
		{"Clear", function()
			snapshot()
			box.Text = ""
			lastCursor = nil
			setStatus("Cleared")
		end},
	})
	btnRow({
		{"Execute", runCode, accent = true},
		{"Copy", function()
			if setClip(box.Text) then setStatus("Copied", GREEN) else setStatus("Clipboard is not available here", RED) end
		end},
		{"Paste", function()
			local clip, why = getClip()
			if clip then
				insertAtCursor(clip, false)
				if #clip > 190000 then
					setStatus("Pasted, but the editor box holds about 200k characters. Use Paste & Run for bigger scripts.", RED)
				else
					setStatus("Pasted", GREEN)
				end
			elseif why == "empty" then
				setStatus("Clipboard is empty", RED)
			else
				box:CaptureFocus()
				setStatus("No clipboard access: long-press the editor, then tap Paste", RED)
			end
		end},
	})

	-- Big scripts: the editor box is limited by Roblox, so these run the source directly (no size limit).
	btnRow({
		{"Paste & Run  (big scripts, no size limit)", function()
			local clip, why = getClip()
			if clip then
				runSource(clip)
			else
				setStatus(why == "empty" and "Clipboard is empty" or "Clipboard is not available here", RED)
				popup(false, "Not work")
			end
		end, accent = true},
	})
	local srcRow = new("Frame", {Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1}, exCard)
	new("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6)}, srcRow)
	local srcBox = new("TextBox", {Size = UDim2.new(0.5, -4, 1, 0), BackgroundColor3 = INK, BackgroundTransparency = 0.3,
		BorderSizePixel = 0, TextColor3 = WHITE, PlaceholderText = "GitHub raw link or file name", PlaceholderColor3 = MUTED,
		Font = Enum.Font.Gotham, TextSize = 12, ClearTextOnFocus = false, Text = "", TextXAlignment = Enum.TextXAlignment.Left}, srcRow)
	corner(srcBox, 10); stroke(srcBox, 0.7, BLUE)
	new("UIPadding", {PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10)}, srcBox)
	local runSrc = new("TextButton", {Text = "Run", Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = WHITE,
		BackgroundColor3 = BLUE2, BackgroundTransparency = 0.15, AutoButtonColor = false, Size = UDim2.new(0.25, -4, 1, 0)}, srcRow)
	corner(runSrc, 10); stroke(runSrc, 0.5, BLUE)
	---------------------------------------------------------------- LINKS (GitHub raw, gist, pastebin, or a whole loadstring line)
	local function normalizeUrl(ref)
		local gh = ref:match("^gh:(.+)$")                       -- shortcut: gh:user/repo/branch/path
		if gh then return "https://raw.githubusercontent.com/" .. gh end
		local url = ref:match("https?://[^%s\"')]+")              -- also works if you paste: loadstring(game:HttpGet("..."))()
		if not url then return nil end
		local u, r, rest = url:match("^https?://github%.com/([^/]+)/([^/]+)/blob/(.+)$")
		if u then return ("https://raw.githubusercontent.com/%s/%s/%s"):format(u, r, rest) end
		u, r, rest = url:match("^https?://github%.com/([^/]+)/([^/]+)/raw/(.+)$")
		if u then return ("https://raw.githubusercontent.com/%s/%s/%s"):format(u, r, rest) end
		u, r = url:match("^https?://gist%.github%.com/([^/]+)/(%w+)")
		if u and not url:find("/raw", 1, true) then return ("https://gist.githubusercontent.com/%s/%s/raw"):format(u, r) end
		r = url:match("^https?://pastebin%.com/(%w+)$")
		if r then return "https://pastebin.com/raw/" .. r end
		return url
	end

	local function httpGet(url)
		local ok1, res = pcall(function() return game:HttpGet(url) end)
		if ok1 and type(res) == "string" and res ~= "" then return res end
		local req = request or http_request or (syn and syn.request) or (http and http.request)
		if req then
			local ok2, r = pcall(req, {Url = url, Method = "GET"})
			if ok2 and type(r) == "table" and type(r.Body) == "string" and r.Body ~= ""
				and (r.StatusCode == nil or r.StatusCode < 400) then
				return r.Body
			end
		end
		return nil
	end

	local function loadSource(ref)
		local url = normalizeUrl(ref)
		if url then
			local code = httpGet(url)
			if code then return code, url end
			return nil, "could not download " .. url
		end
		local ok1, code = pcall(function() return readfile(ref) end)
		if ok1 and type(code) == "string" and code ~= "" then return code, ref end
		return nil, "could not load " .. ref
	end

	local loadBtn = new("TextButton", {Text = "Load", Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = WHITE,
		BackgroundColor3 = WHITE, BackgroundTransparency = 0.9, AutoButtonColor = false, Size = UDim2.new(0.25, -4, 1, 0)}, srcRow)
	corner(loadBtn, 10); stroke(loadBtn, 0.75, WHITE)

	runSrc.Activated:Connect(function()
		local ref = srcBox.Text:match("^%s*(.-)%s*$")
		if ref == "" then setStatus("Type a file name or a link first", RED) return end
		setStatus("Loading...")
		task.spawn(function()
			local code, info = loadSource(ref)
			if code then
				runSource(code)
			else
				setStatus("Not work: " .. info, RED)
				popup(false, "Not work")
				warn("[BONA Executor] Not work: " .. info)
			end
		end)
	end)
	loadBtn.Activated:Connect(function()
		local ref = srcBox.Text:match("^%s*(.-)%s*$")
		if ref == "" then setStatus("Type a file name or a link first", RED) return end
		setStatus("Loading...")
		task.spawn(function()
			local code, info = loadSource(ref)
			if code then
				snapshot()
				box.Text = code          -- the paste handler shows everything instantly
				setStatus("Loaded " .. #code .. " characters" .. (#code > 190000 and " (too big for the box, use Run instead)" or ""), GREEN)
			else
				setStatus("Not work: " .. info, RED)
				popup(false, "Not work")
			end
		end)
	end)

	---------------------------------------------------------------- LOOP (Loop / Unloop, times, speed, anti lag)
	new("TextLabel", {Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 12,
		TextColor3 = BLUE, TextXAlignment = Enum.TextXAlignment.Left, Text = "Loop   (times: 0 = forever)"}, exCard)

	local UNITS = {{"ms", 0.001}, {"sec", 1}, {"min", 60}}
	local unitIdx = 2
	local lrow = new("Frame", {Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1}, exCard)
	new("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6)}, lrow)
	local function numBox(placeholder, w, def)
		local b = new("TextBox", {Size = UDim2.new(w, -4, 1, 0), BackgroundColor3 = INK, BackgroundTransparency = 0.3,
			BorderSizePixel = 0, TextColor3 = WHITE, PlaceholderText = placeholder, PlaceholderColor3 = MUTED,
			Font = Enum.Font.GothamMedium, TextSize = 12, ClearTextOnFocus = false, Text = def,
			TextXAlignment = Enum.TextXAlignment.Center}, lrow)
		corner(b, 10); stroke(b, 0.7, BLUE)
		return b
	end
	local timesBox = numBox("times (0=forever)", 0.36, "0")
	local everyBox = numBox("every", 0.30, "1")
	local unitBtn = new("TextButton", {Text = "sec", Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = WHITE,
		BackgroundColor3 = WHITE, BackgroundTransparency = 0.9, AutoButtonColor = false, Size = UDim2.new(0.34, -4, 1, 0)}, lrow)
	corner(unitBtn, 10); stroke(unitBtn, 0.75, WHITE)
	unitBtn.Activated:Connect(function()
		unitIdx = unitIdx % #UNITS + 1
		unitBtn.Text = UNITS[unitIdx][1]
	end)

	local loop = {running = false, token = 0}
	local autoAnti = false
	local antiSet, loopInfo

	local function releaseAnti()
		if autoAnti then
			autoAnti = false
			ANTILAG.set(false)
			if antiSet then antiSet(false, true) end
		end
	end

	local function stopLoop()
		if not loop.running then setStatus("No loop is running") return end
		loop.token += 1          -- the running loop sees this and stops
		loop.running = false
		releaseAnti()
		if loopInfo then loopInfo.Text = "Unlooped" end
		setStatus("Unlooped", GREEN)
	end

	local function startLoop()
		if loop.running then setStatus("Loop is already running (press Unloop first)", RED) return end
		local code = box.Text
		if (code:gsub("%s", "")) == "" then setStatus("Nothing to loop") return end
		local loader = loadstring or load
		if not loader then
			setStatus("Not work: loadstring is not available here", RED)
			popup(false, "Not work")
			return
		end
		local fn, err = loader(code)
		if not fn then
			setStatus("Not work: syntax error - " .. tostring(err), RED)
			popup(false, "Not work")
			warn("[BONA Executor] Not work: syntax error - " .. tostring(err))
			return
		end

		local times = math.max(0, math.floor(tonumber(timesBox.Text) or 0))
		local every = math.max(0, tonumber(everyBox.Text) or 0) * UNITS[unitIdx][2]

		loop.running = true
		loop.token += 1
		local tk = loop.token

		-- anti lag helps the loop run smoothly, so it switches on by itself
		if not ANTILAG.on then
			ANTILAG.set(true)
			if antiSet then antiSet(true, true) end
			autoAnti = true
		end
		setStatus("Looping...", GREEN)

		task.spawn(function()
			local runs, lastUi = 0, 0
			local failed = false
			while loop.running and tk == loop.token do
				local ok1, e = pcall(fn)
				if tk ~= loop.token then return end
				runs += 1
				if not ok1 then
					failed = true
					setStatus("Not work: " .. tostring(e), RED)
					popup(false, "Not work")
					warn("[BONA Executor] Loop Not work: " .. tostring(e))
					break
				end
				local now = os.clock()
				if now - lastUi > 0.2 then
					lastUi = now
					loopInfo.Text = "Looping...  run " .. runs .. ((times > 0) and (" / " .. times) or "  (forever)")
				end
				if times > 0 and runs >= times then break end
				task.wait(every)     -- even 0 yields one frame, so the game never freezes
			end
			if tk ~= loop.token then return end
			loop.running = false
			releaseAnti()
			if failed then
				loopInfo.Text = "Stopped after " .. runs .. " run(s) because of an error"
			else
				loopInfo.Text = "Loop finished: " .. runs .. " run(s)"
				setStatus("Loop finished", GREEN)
				popup(true, "Successfully")
			end
		end)
	end

	btnRow({
		{"Loop", startLoop, accent = true},
		{"Unloop", stopLoop},
	})
	antiSet = toggle(exCard, "Anti Lag  (turns on by itself while looping)", function(v)
		autoAnti = false
		ANTILAG.set(v)
	end)
	loopInfo = new("TextLabel", {Size = UDim2.new(1, 0, 0, 16), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
		Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = MUTED, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left,
		Text = "Loop is off"}, exCard)

	---------------------------------------------------------------- LUAU HELP (tap a snippet to insert it into the editor)
	local helpCard = listCard(pExec, "Luau Help  (tap to insert)")
	local function tip(text)
		new("TextLabel", {Size = UDim2.new(1, 0, 0, 14), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
			Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = MUTED, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top, Text = text}, helpCard)
	end
	tip("-- starts a comment: the game ignores that line.")
	tip("wait() or task.wait(seconds) pauses the script. task.wait is the newer one.")
	tip("You don't need to write a loop: use the Loop button with times and every.")
	tip("GitHub raw: paste a github.com link in the link box, it is turned into a raw link for you.")

	local SNIPPETS = {
		{"Loop (while wait)", "while wait() do\n    --paste your script you loop here\nend\n"},
		{"Loop (task.wait)", "while task.wait(1) do\n    --your code here\nend\n"},
		{"For loop", "for i = 1, 10 do\n    print(i)\nend\n"},
		{"If / else", "if condition then\n    --code\nelse\n    --other code\nend\n"},
		{"Function", "local function myFunction()\n    --code\nend\n\nmyFunction()\n"},
		{"Safe run (pcall)", "local ok, err = pcall(function()\n    --code that might error\nend)\nif not ok then warn(err) end\n"},
		{"Every frame", "game:GetService(\"RunService\").Heartbeat:Connect(function(dt)\n    --runs every frame\nend)\n"},
		{"My character", "local player = game.Players.LocalPlayer\nlocal char = player.Character or player.CharacterAdded:Wait()\nlocal hum = char:WaitForChild(\"Humanoid\")\n"},
		{"GitHub raw", "loadstring(game:HttpGet(\"https://raw.githubusercontent.com/USER/REPO/main/script.lua\"))()\n"},
	}
	local hg = new("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1}, helpCard)
	new("UIGridLayout", {CellSize = UDim2.new(0.5, -4, 0, 32), CellPadding = UDim2.new(0, 8, 0, 8),
		SortOrder = Enum.SortOrder.LayoutOrder}, hg)
	for i, sn in ipairs(SNIPPETS) do
		local b = new("TextButton", {LayoutOrder = i, Text = sn[1], Font = Enum.Font.GothamMedium, TextSize = 11, TextColor3 = WHITE,
			BackgroundColor3 = WHITE, BackgroundTransparency = 0.9, AutoButtonColor = false}, hg)
		corner(b, 10); stroke(b, 0.75, WHITE)
		b.Activated:Connect(function()
			insertAtCursor(sn[2], false)
			setStatus("Inserted: " .. sn[1], GREEN)
		end)
	end

	---------------------------------------------------------------- BUILT-IN REMOTE SPY (SSPY): no extra window, everything is inside the hub
	local function rowIn(parent, items)
		local r = new("Frame", {Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1}, parent)
		new("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6)}, r)
		local n = #items
		for _, it in ipairs(items) do
			local b = new("TextButton", {Text = it[1], Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = WHITE,
				BackgroundColor3 = it.accent and BLUE2 or WHITE, BackgroundTransparency = it.accent and 0.15 or 0.9,
				AutoButtonColor = false, Size = UDim2.new(1 / n, -(6 * (n - 1)) / n, 1, 0)}, r)
			corner(b, 10); stroke(b, 0.75, it.accent and BLUE or WHITE)
			b.Activated:Connect(it[2])
		end
	end

	local spy = {on = false, hooked = false, logs = {}, queue = {}, selected = nil, excluded = {}, blocked = {}, logOwn = false, seq = 0}
	local MAX_LOGS = 150
	local bspyCard = listCard(pExec, "SSPY  -  Remote Spy  (built in)")
	local spyInfo = new("TextLabel", {Size = UDim2.new(1, 0, 0, 16), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
		Font = Enum.Font.GothamMedium, TextSize = 12, TextColor3 = MUTED, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top, Text = "Spy is off. Turn it on, then use the game: every remote call it sends is logged here."}, bspyCard)
	local function setInfo(msg, color)
		spyInfo.Text = msg
		spyInfo.TextColor3 = color or MUTED
	end

	local installHooks
	local spySet
	spySet = toggle(bspyCard, "Remote Spy ON", function(v)
		if v then
			local ok1, why = installHooks()
			if not ok1 then
				spySet(false, true)
				setInfo("Not work: " .. tostring(why), RED)
				popup(false, "Not work")
				warn("[BONA SSPY] Not work: " .. tostring(why))
				return
			end
			spy.on = true
			setInfo("Spy is ON  -  use the game and its remote calls appear below", GREEN)
		else
			spy.on = false
			spy.queue = {}
			setInfo("Spy is off")
		end
	end)
	toggle(bspyCard, "Include my own calls (Run Code)", function(v) spy.logOwn = v end)

	-- value -> code text ---------------------------------------------------
	local function pathOf(inst)
		if typeof(inst) ~= "Instance" then return "nil" end
		local chain, cur = {}, inst
		while cur and cur ~= game do
			table.insert(chain, 1, cur)
			cur = cur.Parent
		end
		if cur ~= game then return "nil --[[" .. inst.Name .. " is not in the game]]" end
		local out = "game"
		for i, p in ipairs(chain) do
			if i == 1 then
				local ok1, svc = pcall(game.GetService, game, p.ClassName)
				if ok1 and svc == p then
					out = out .. ':GetService("' .. p.ClassName .. '")'
				else
					out = out .. "[" .. string.format("%q", p.Name) .. "]"
				end
			elseif p == lp then
				out = out .. ".LocalPlayer"
			elseif p.Name:match("^[%a_][%w_]*$") then
				out = out .. "." .. p.Name
			else
				out = out .. "[" .. string.format("%q", p.Name) .. "]"
			end
		end
		return out
	end

	local function vstr(v, depth, seen)
		local t = typeof(v)
		if t == "string" then
			return string.format("%q", v)
		elseif t == "number" then
			if v ~= v then return "0/0" end
			if v == math.huge then return "math.huge" end
			if v == -math.huge then return "-math.huge" end
			return tostring(v)
		elseif t == "boolean" or t == "nil" then
			return tostring(v)
		elseif t == "Instance" then
			return pathOf(v)
		elseif t == "Vector3" then
			return ("Vector3.new(%s, %s, %s)"):format(v.X, v.Y, v.Z)
		elseif t == "Vector2" then
			return ("Vector2.new(%s, %s)"):format(v.X, v.Y)
		elseif t == "CFrame" then
			return "CFrame.new(" .. table.concat({v:GetComponents()}, ", ") .. ")"
		elseif t == "Color3" then
			return ("Color3.new(%s, %s, %s)"):format(v.R, v.G, v.B)
		elseif t == "UDim2" then
			return ("UDim2.new(%s, %s, %s, %s)"):format(v.X.Scale, v.X.Offset, v.Y.Scale, v.Y.Offset)
		elseif t == "BrickColor" then
			return ('BrickColor.new("%s")'):format(v.Name)
		elseif t == "EnumItem" then
			return tostring(v)
		elseif t == "table" then
			seen = seen or {}
			if seen[v] or depth > 4 then return "{} --[[too deep or cyclic]]" end
			seen[v] = true
			local parts = {}
			local arrayLen = #v
			for i = 1, arrayLen do parts[#parts + 1] = vstr(v[i], depth + 1, seen) end
			local extra = 0
			for k, val in pairs(v) do
				if not (type(k) == "number" and k >= 1 and k <= arrayLen and math.floor(k) == k) then
					local ks
					if type(k) == "string" and k:match("^[%a_][%w_]*$") then ks = k else ks = "[" .. vstr(k, depth + 1, seen) .. "]" end
					parts[#parts + 1] = ks .. " = " .. vstr(val, depth + 1, seen)
					extra += 1
					if extra > 60 then parts[#parts + 1] = "--[[more...]]" break end
				end
			end
			seen[v] = nil
			return "{" .. table.concat(parts, ", ") .. "}"
		elseif t == "function" then
			return "function() end --[[function]]"
		end
		return "nil --[[" .. t .. "]]"
	end

	local function buildCode(log, argStrs)
		local argLine = table.concat(argStrs, ", ")
		local lines = {"-- BONA SSPY", "local remote = " .. pathOf(log.remote)}
		if log.method:lower() == "invokeserver" then
			lines[#lines + 1] = ("local result = remote:InvokeServer(%s)"):format(argLine)
			lines[#lines + 1] = "print(result)"
		else
			lines[#lines + 1] = ("remote:FireServer(%s)"):format(argLine)
		end
		return table.concat(lines, "\n")
	end

	-- UI: log list + code viewer ---------------------------------------------

	local logScroll = new("ScrollingFrame", {Size = UDim2.new(1, 0, 0, 150), BackgroundColor3 = INK, BackgroundTransparency = 0.35,
		BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = BLUE, CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y}, bspyCard)
	corner(logScroll, 10); stroke(logScroll, 0.7, BLUE)
	new("UIPadding", {PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, 5), PaddingLeft = UDim.new(0, 5), PaddingRight = UDim.new(0, 8)}, logScroll)
	new("UIListLayout", {Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder}, logScroll)

	local codeScroll = new("ScrollingFrame", {Size = UDim2.new(1, 0, 0, 110), BackgroundColor3 = INK, BackgroundTransparency = 0.35,
		BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = BLUE, CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.XY, ScrollingDirection = Enum.ScrollingDirection.XY}, bspyCard)
	corner(codeScroll, 10); stroke(codeScroll, 0.7, BLUE)
	new("UIPadding", {PaddingTop = UDim.new(0, 6), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), PaddingBottom = UDim.new(0, 6)}, codeScroll)
	local codeBox = new("TextBox", {Size = UDim2.new(0, 260, 0, 90), AutomaticSize = Enum.AutomaticSize.XY, BackgroundTransparency = 1,
		BorderSizePixel = 0, Font = Enum.Font.Code, TextSize = 12, TextColor3 = Color3.fromRGB(235, 240, 255), MultiLine = true,
		TextEditable = false, ClearTextOnFocus = false, TextWrapped = false, TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top, Text = "-- tap a log above to see its code"}, codeScroll)

	local rows = {}   -- log -> {frame, stroke, count}

	local function selectLog(log)
		spy.selected = log
		for l, r in pairs(rows) do
			local on = (l == log)
			r.stroke.Color = on and BLUE or WHITE
			r.stroke.Transparency = on and 0.1 or 0.85
		end
		if log then codeBox.Text = log.code end
	end

	local function countText()
		return #spy.logs .. " log(s)"
	end

	local function addLog(item)
		local name = item.remote.Name
		if spy.excluded[name] then return end
		local argStrs = {}
		for i = 1, item.args.n do argStrs[i] = vstr(item.args[i], 0) end
		local sig = item.method .. "|" .. table.concat(argStrs, ",")

		-- the same remote called again with the same arguments just counts up
		local last = spy.logs[#spy.logs]
		if last and last.remote == item.remote and last.sig == sig then
			last.count += 1
			if rows[last] then rows[last].count.Text = "x" .. last.count end
			return
		end

		local log = {remote = item.remote, method = item.method, args = item.args, sig = sig, count = 1}
		log.code = buildCode(log, argStrs)
		spy.seq += 1
		local isInvoke = item.method:lower() == "invokeserver"
		local row = new("TextButton", {LayoutOrder = -spy.seq, Text = "", AutoButtonColor = false, BackgroundColor3 = WHITE,
			BackgroundTransparency = 0.93, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 28)}, logScroll)
		corner(row, 8)
		local st = stroke(row, 0.85)
		new("Frame", {Size = UDim2.new(0, 3, 1, -10), Position = UDim2.new(0, 5, 0, 5),
			BackgroundColor3 = isInvoke and Color3.fromRGB(255, 190, 90) or BLUE, BorderSizePixel = 0}, row)
		txt(row, name, UDim2.new(0, 14, 0, 0), UDim2.new(1, -70, 1, 0), {size = 12})
		local cnt = txt(row, "", UDim2.new(1, -52, 0, 0), UDim2.new(0, 46, 1, 0),
			{color = MUTED, size = 11, align = Enum.TextXAlignment.Right})
		rows[log] = {frame = row, stroke = st, count = cnt}
		row.Activated:Connect(function() selectLog(log) end)

		table.insert(spy.logs, log)
		if #spy.logs > MAX_LOGS then
			local old = table.remove(spy.logs, 1)
			if rows[old] then rows[old].frame:Destroy() rows[old] = nil end
			if spy.selected == old then spy.selected = nil end
		end
		if spy.on then setInfo("Spy is ON  -  " .. countText(), GREEN) end
	end

	-- the hook (installed once; when the spy is off it only passes calls through) ---------
	installHooks = function()
		if spy.hooked then return true end
		local hookmeta, getnc = hookmetamethod, getnamecallmethod
		if not (hookmeta and getnc) then
			return false, "this executor has no hookmetamethod / getnamecallmethod"
		end
		local setnc = setnamecallmethod
		local checkc = checkcaller or function() return false end
		local wrap = newcclosure or function(f) return f end
		local isA = game.IsA

		local old
		local ok1, err = pcall(function()
			old = hookmeta(game, "__namecall", wrap(function(self, ...)
				local method = getnc()
				if (method == "FireServer" or method == "InvokeServer" or method == "fireServer" or method == "invokeServer")
					and typeof(self) == "Instance"
					and (isA(self, "RemoteEvent") or isA(self, "RemoteFunction") or isA(self, "UnreliableRemoteEvent")) then
					if spy.on then
						if spy.logOwn or not checkc() then
							local q = spy.queue
							q[#q + 1] = {remote = self, method = method, args = table.pack(...)}
							if #q > 250 then table.remove(q, 1) end
						end
						if spy.blocked[self.Name] then
							if method == "InvokeServer" or method == "invokeServer" then return nil end
							return
						end
					end
				end
				if setnc then setnc(method) end
				return old(self, ...)
			end))
		end)
		if not ok1 then return false, tostring(err) end
		spy.hooked = true
		return true
	end

	-- process queued calls a few per frame so a spammy remote never lags the game
	RunService.Heartbeat:Connect(function()
		local q = spy.queue
		for _ = 1, math.min(#q, 10) do
			local item = table.remove(q, 1)
			local ok1, e = pcall(addLog, item)
			if not ok1 then warn("[BONA SSPY] " .. tostring(e)) end
		end
	end)

	-- buttons ----------------------------------------------------------------
	local function needLog()
		if not spy.selected then
			setInfo("Tap a log first", RED)
			return false
		end
		return true
	end

	local function removeRowsFor(name)
		for i = #spy.logs, 1, -1 do
			local l = spy.logs[i]
			if l.remote.Name == name then
				if rows[l] then rows[l].frame:Destroy() rows[l] = nil end
				if spy.selected == l then spy.selected = nil end
				table.remove(spy.logs, i)
			end
		end
	end

	rowIn(bspyCard, {
		{"Copy Code", function()
			if needLog() then
				if setClip(spy.selected.code) then setInfo("Code copied", GREEN) else setInfo("Clipboard is not available here (long-press the code box to copy)", RED) end
			end
		end, accent = true},
		{"Run Code", function()
			if not needLog() then return end
			local loader = loadstring or load
			if not loader then setInfo("Not work: loadstring is not available here", RED) popup(false, "Not work") return end
			local fn, err = loader(spy.selected.code)
			if not fn then setInfo("Not work: " .. tostring(err), RED) popup(false, "Not work") return end
			task.spawn(function()
				local ok1, e = pcall(fn)
				if ok1 then setInfo("Successfully", GREEN) popup(true, "Successfully")
				else setInfo("Not work: " .. tostring(e), RED) popup(false, "Not work") end
			end)
		end},
		{"Copy Path", function()
			if needLog() then
				if setClip(pathOf(spy.selected.remote)) then setInfo("Path copied", GREEN) else setInfo("Clipboard is not available here", RED) end
			end
		end},
	})
	rowIn(bspyCard, {
		{"Exclude", function()
			if needLog() then
				local n = spy.selected.remote.Name
				spy.excluded[n] = true
				removeRowsFor(n)
				codeBox.Text = "-- tap a log above to see its code"
				setInfo("Excluded: " .. n .. " (it won't be logged)", GREEN)
			end
		end},
		{"Block", function()
			if needLog() then
				local n = spy.selected.remote.Name
				spy.blocked[n] = true
				setInfo("Blocked: " .. n .. " (calls to it are stopped)", GREEN)
			end
		end},
		{"Clear Logs", function()
			for _, r in pairs(rows) do r.frame:Destroy() end
			rows, spy.logs, spy.selected = {}, {}, nil
			codeBox.Text = "-- tap a log above to see its code"
			setInfo(spy.on and "Spy is ON  -  logs cleared" or "Logs cleared")
		end},
	})
	rowIn(bspyCard, {
		{"Clear Exclude / Block lists", function()
			spy.excluded, spy.blocked = {}, {}
			setInfo("Exclude and Block lists cleared", GREEN)
		end},
	})


	---------------------------------------------------------------- SSPY (SimpleSpy remote spy: loads the official script, then show / hide / shutdown from here)
	local SPY_URL = "https://raw.githubusercontent.com/78n/SimpleSpy/main/SimpleSpyBeta.lua"
	local spyCard = listCard(pExec, "Original SimpleSpy window  (optional)")
	local function spyNote(text)
		new("TextLabel", {Size = UDim2.new(1, 0, 0, 14), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
			Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = MUTED, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top, Text = text}, spyCard)
	end
	spyNote("SimpleSpy is a remote spy: it logs the remote calls (FireServer / InvokeServer) the game sends and turns them into code you can copy.")
	spyNote("Tap Load once. Its own window opens: tap a remote in the left list, then Copy Code or Run Code.")
	spyNote("It needs an executor that supports hookmetamethod. Some mobile executors only support part of it.")

	local spyStatus = new("TextLabel", {Size = UDim2.new(1, 0, 0, 16), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
		Font = Enum.Font.GothamMedium, TextSize = 12, TextColor3 = MUTED, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top, Text = "Not loaded"}, spyCard)
	local function setSpy(msg, color)
		spyStatus.Text = msg
		spyStatus.TextColor3 = color or MUTED
	end

	local spyBox = new("TextBox", {Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = INK, BackgroundTransparency = 0.3, BorderSizePixel = 0,
		TextColor3 = WHITE, PlaceholderText = "SimpleSpy link", PlaceholderColor3 = MUTED, Font = Enum.Font.Gotham, TextSize = 11,
		ClearTextOnFocus = false, Text = SPY_URL, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd}, spyCard)
	corner(spyBox, 10); stroke(spyBox, 0.7, BLUE)
	new("UIPadding", {PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10)}, spyBox)

	local function spyFail(msg)
		setSpy("Not work: " .. msg, RED)
		popup(false, "Not work")
		warn("[BONA SSPY] Not work: " .. msg)
	end

	local function runSpyCode(code)
		local loader = loadstring or load
		if not loader then spyFail("loadstring is not available here") return end
		local fn, err = loader(code)
		if not fn then spyFail("syntax error - " .. tostring(err)) return end
		local ok1, e = pcall(fn)
		if ok1 then
			setSpy("Successfully: SimpleSpy is running", GREEN)
			popup(true, "Successfully")
			print("[BONA SSPY] Successfully")
		else
			spyFail(tostring(e))
		end
	end

	local function loadSpy()
		setSpy("Loading SimpleSpy...")
		task.spawn(function()
			local ref = spyBox.Text:match("^%s*(.-)%s*$")
			if ref == "" then ref = SPY_URL end
			local code, info = loadSource(ref)
			if not code then spyFail(info) return end
			runSpyCode(code)
		end)
	end

	local function spyLoaded()
		return getgenv and getgenv().SimpleSpyExecuted
	end

	-- the SimpleSpy window is a ScreenGui that contains its "Copy Code" button
	local function findSpyGui()
		local roots = {}
		if gethui then
			local ok1, h = pcall(gethui)
			if ok1 and h then table.insert(roots, h) end
		end
		pcall(function() table.insert(roots, game:GetService("CoreGui")) end)
		table.insert(roots, lp.PlayerGui)
		for _, root in ipairs(roots) do
			for _, d in ipairs(root:GetDescendants()) do
				if d:IsA("TextButton") and d.Text == "Copy Code" then
					local g = d:FindFirstAncestorOfClass("ScreenGui")
					if g then return g end
				end
			end
		end
		return nil
	end

	local function toggleSpy()
		if not spyLoaded() then setSpy("Load SimpleSpy first", RED) return end
		local g = findSpyGui()
		if g then
			g.Enabled = not g.Enabled
			setSpy(g.Enabled and "SimpleSpy window shown" or "SimpleSpy window hidden")
		else
			setSpy("Could not find the SimpleSpy window", RED)
		end
	end

	local function stopSpy()
		local shutdown = getgenv and getgenv().SimpleSpyShutdown
		if type(shutdown) == "function" then
			pcall(shutdown)
			setSpy("SimpleSpy shut down", GREEN)
		else
			setSpy("SimpleSpy is not running")
		end
	end

	local function spyFromEditor()
		local code = box.Text
		if (code:gsub("%s", "")) == "" then
			setSpy("The editor is empty: paste the SimpleSpy script in EX first", RED)
			return
		end
		setSpy("Running the editor script...")
		task.spawn(runSpyCode, code)
	end

	rowIn(spyCard, {
		{"Load SimpleSpy", loadSpy, accent = true},
		{"Show / Hide", toggleSpy},
	})
	rowIn(spyCard, {
		{"Run from editor", spyFromEditor},
		{"Shutdown", stopSpy},
	})

	---------------------------------------------------------------- LIB (Script Library: save your own scripts by name, run them any time)
	local HttpService = game:GetService("HttpService")
	local LIB_FILE = "BONA_ScriptLibrary.json"
	local libScripts = {}
	local function libSave()
		local ok1, json = pcall(function() return HttpService:JSONEncode(libScripts) end)
		if not ok1 then return end
		pcall(function() shared.BONA_ScriptLibrary = json end)
		if writefile then pcall(writefile, LIB_FILE, json) end
	end
	do
		local json
		if readfile and isfile then
			local ok1, r = pcall(function() if isfile(LIB_FILE) then return readfile(LIB_FILE) end end)
			if ok1 and type(r) == "string" and r ~= "" then json = r end
		end
		if not json then
			local ok1, r = pcall(function() return shared.BONA_ScriptLibrary end)
			if ok1 and type(r) == "string" then json = r end
		end
		if json then
			local ok1, data = pcall(function() return HttpService:JSONDecode(json) end)
			if ok1 and type(data) == "table" then
				for _, e in ipairs(data) do
					if type(e) == "table" and type(e.name) == "string" and type(e.code) == "string" then
						table.insert(libScripts, {name = e.name, code = e.code})
					end
				end
			end
		end
		if #libScripts == 0 then
			table.insert(libScripts, {name = "Free Gamepass",
				code = "-- Free Gamepass\n-- paste your own script here, then tap Save script\nprint(\"Free Gamepass ready\")\n"})
		end
	end

	local libCard = listCard(pExec, "LIB  -  Script Library")
	new("TextLabel", {Size = UDim2.new(1, 0, 0, 14), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
		Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = MUTED, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		Text = "Save scripts under a name, then Run them any time. Edit opens a script in the EX editor. Saved to a file when your executor allows it."}, libCard)
	local nameBox = new("TextBox", {Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = INK, BackgroundTransparency = 0.3, BorderSizePixel = 0,
		TextColor3 = WHITE, PlaceholderText = "script name", PlaceholderColor3 = MUTED, Font = Enum.Font.GothamMedium, TextSize = 12,
		ClearTextOnFocus = false, Text = "Free Gamepass", TextXAlignment = Enum.TextXAlignment.Left}, libCard)
	corner(nameBox, 10); stroke(nameBox, 0.7, BLUE)
	new("UIPadding", {PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10)}, nameBox)

	local libList
	local renderLib
	rowIn(libCard, {
		{"Save script  (from the EX editor)", function()
			local name = nameBox.Text:match("^%s*(.-)%s*$")
			if name == "" then name = "Untitled" end
			local found = false
			for _, e in ipairs(libScripts) do
				if e.name == name then e.code = box.Text found = true break end
			end
			if not found then table.insert(libScripts, {name = name, code = box.Text}) end
			libSave()
			renderLib()
			popup(true, "Saved")
		end, accent = true},
	})
	libList = new("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1}, libCard)
	new("UIListLayout", {Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder}, libList)

	renderLib = function()
		for _, c in ipairs(libList:GetChildren()) do
			if c:IsA("Frame") then c:Destroy() end
		end
		for i, e in ipairs(libScripts) do
			local r = new("Frame", {LayoutOrder = i, Size = UDim2.new(1, 0, 0, 36), BackgroundColor3 = WHITE,
				BackgroundTransparency = 0.93, BorderSizePixel = 0}, libList)
			corner(r, 10)
			txt(r, e.name, UDim2.new(0, 12, 0, 0), UDim2.new(1, -168, 1, 0), {font = Enum.Font.GothamMedium, size = 12})
			local function mini(text, x, color, cb)
				local b = new("TextButton", {Text = text, Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = WHITE,
					BackgroundColor3 = color, BackgroundTransparency = 0.25, AutoButtonColor = false, AnchorPoint = Vector2.new(1, 0.5),
					Position = UDim2.new(1, x, 0.5, 0), Size = UDim2.new(0, 46, 0, 24)}, r)
				corner(b, 8)
				b.Activated:Connect(cb)
			end
			mini("Del", -6, Color3.fromRGB(190, 60, 80), function()
				table.remove(libScripts, i)
				libSave()
				renderLib()
			end)
			mini("Edit", -58, BLUE2, function()
				snapshot()
				box.Text = e.code
				nameBox.Text = e.name
				setMode("EX")
				setStatus("Opened: " .. e.name, GREEN)
			end)
			mini("Run", -110, Color3.fromRGB(40, 150, 110), function()
				task.spawn(runSource, e.code)
			end)
		end
	end
	renderLib()

	setMode = function(m)
		exCard.Visible = (m == "EX")
		helpCard.Visible = (m == "EX")
		bspyCard.Visible = (m == "SSPY")
		libCard.Visible = (m == "LIB")
		spyCard.Visible = (m == "SSPY")
		for key, b in pairs(modeBtns) do
			b.BackgroundColor3 = (key == m) and BLUE2 or INK
		end
	end
	setMode("EX")
end
do
	local ok, err = pcall(BONA_initExecutor)
	if not ok then warn("[BONA] Executor failed to load: " .. tostring(err)) end
end

local function BONA_initExecutorTest()
	local PURPLE, DIM, REDC = Color3.fromRGB(165, 140, 255), Color3.fromRGB(46, 50, 66), Color3.fromRGB(255, 90, 100)
	local NEVER = math.random() > 2       -- always false, but the compiler can't know (keeps constants in the test functions)
	local TEST_VERSION = "1.0"

	local pT = addTab("Executor Test")

	---------------------------------------------------------------- result card (like the picture)
	local card = baseCard(pT, UDim2.new(1, -6, 0, 296))
	local CX = 65
	local ringBox = new("Frame", {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 14), Size = UDim2.new(0, 130, 0, 130),
		BackgroundTransparency = 1}, card)
	local segs = {}
	for i = 0, 71 do
		local a = math.rad(-90 + i * 5)
		segs[i + 1] = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), BorderSizePixel = 0, BackgroundColor3 = DIM,
			Size = UDim2.new(0, 4, 0, 13), Rotation = -90 + i * 5 + 90,
			Position = UDim2.new(0, CX + 54 * math.cos(a), 0, CX + 54 * math.sin(a))}, ringBox)
		corner(segs[i + 1], 2)
	end
	local percentLbl = txt(ringBox, "0%", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), {font = Enum.Font.GothamBold, size = 28, align = Enum.TextXAlignment.Center})

	local countLbl = new("TextLabel", {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 150), Size = UDim2.new(0, 240, 0, 38),
		BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 30, TextColor3 = WHITE, RichText = true,
		Text = '<b>0</b> <font size="20" color="rgb(150,150,165)">/ 0</font>'}, card)
	local failLbl = new("TextLabel", {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 190), Size = UDim2.new(0, 240, 0, 18),
		BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = MUTED, Text = "Press Run Test"}, card)

	local function infoRow(y, iconId, name, value)
		new("ImageLabel", {Image = "rbxassetid://" .. iconId, ImageColor3 = MUTED, BackgroundTransparency = 1, BorderSizePixel = 0,
			ScaleType = Enum.ScaleType.Fit, Position = UDim2.new(0, 26, 0, y + 2), Size = UDim2.new(0, 14, 0, 14)}, card)
		txt(card, name, UDim2.new(0, 48, 0, y), UDim2.new(0.5, -48, 0, 18), {color = MUTED, size = 12})
		local v = txt(card, value, UDim2.new(0.5, 0, 0, y), UDim2.new(0.5, -26, 0, 18), {font = Enum.Font.GothamBold, size = 12, align = Enum.TextXAlignment.Right})
		return v
	end
	local timeLbl = infoRow(218, "121808839832144", "Time Taken (seconds)", "0.00")
	infoRow(240, "80758916183665", "Test Version", TEST_VERSION)
	local execName = "Unknown"
	if identifyexecutor then
		local ok1, n = pcall(identifyexecutor)
		if ok1 and n then execName = tostring(n) end
	end
	infoRow(262, "72664649203050", "Executor", execName)

	---------------------------------------------------------------- the tests
	local tests = {}
	local function T(name, fn, alias) tests[#tests + 1] = {name = name, fn = fn, alias = alias} end

	local function look(root, path)
		local v = root
		for part in string.gmatch(path, "[^.]+") do
			if v == nil then return nil end
			local ok1, nv = pcall(function() return v[part] end)
			if not ok1 then return nil end
			v = nv
		end
		return v
	end
	local function resolve(path)
		local v = look(getfenv(0), path)
		if v == nil and getgenv then
			local ok1, env = pcall(getgenv)
			if ok1 and env then v = look(env, path) end
		end
		return v
	end

	local lpChar = function() return lp.Character end

	-- closures
	T("checkcaller", function() assert(checkcaller(), "main scope should return true") end)
	T("clonefunction", function()
		local function f() return "success" end
		local c = clonefunction(f)
		assert(f() == c(), "the clone should return the same value")
		assert(f ~= c, "the clone should not equal the original")
	end)
	T("cloneref", function()
		local part = Instance.new("Part")
		local clone = cloneref(part)
		assert(part ~= clone, "the clone should not equal the original")
		clone.Name = "Test"
		assert(part.Name == "Test", "the clone should update the original")
	end)
	T("compareinstances", function()
		local part = Instance.new("Part")
		local clone = cloneref(part)
		assert(part ~= clone, "the clone should not equal the original")
		assert(compareinstances(part, clone), "should be equal when using compareinstances")
	end)
	T("hookfunction", function()
		local function f() return true end
		local ref = hookfunction(f, function() return false end)
		assert(f() == false, "the hooked function should return false")
		assert(ref() == true, "the original should return true")
		assert(f ~= ref, "the original should not be the same as the reference")
	end, {"replaceclosure"})
	T("iscclosure", function()
		assert(iscclosure(print) == true, "print should be a C closure")
		assert(iscclosure(function() end) == false, "an executor function should not be a C closure")
	end)
	T("islclosure", function()
		assert(islclosure(print) == false, "print should not be a Lua closure")
		assert(islclosure(function() end) == true, "an executor function should be a Lua closure")
	end)
	T("isexecutorclosure", function()
		assert(isexecutorclosure(isexecutorclosure) == true, "should be true for an executor global")
		assert(isexecutorclosure(newcclosure(function() end)) == true, "should be true for an executor C closure")
		assert(isexecutorclosure(function() end) == true, "should be true for an executor Luau closure")
		assert(isexecutorclosure(print) == false, "should be false for a Roblox global")
	end, {"checkclosure", "isourclosure"})
	T("loadstring", function()
		assert(assert(loadstring("return ... + 1"))(1) == 2, "failed to do simple math")
		assert(type(select(2, loadstring("f"))) == "string", "should return an error string for a compile error")
	end)
	T("newcclosure", function()
		local function f() return true end
		local c = newcclosure(f)
		assert(f() == c(), "the new C closure should return the same value")
		assert(f ~= c, "the new C closure should not be the same as the original")
		assert(iscclosure(c), "the new C closure should be a C closure")
	end)
	T("getcallingscript")
	T("getscriptclosure", nil, {"getscriptfunction"})

	-- cache
	T("cache.invalidate", function()
		local container = Instance.new("Folder")
		local part = Instance.new("Part", container)
		cache.invalidate(container:FindFirstChild("Part"))
		assert(part ~= container:FindFirstChild("Part"), "the reference could not be invalidated")
	end)
	T("cache.iscached", function()
		local part = Instance.new("Part")
		assert(cache.iscached(part), "the part should be cached")
		cache.invalidate(part)
		assert(not cache.iscached(part), "the part should not be cached")
	end)
	T("cache.replace", function()
		local part = Instance.new("Part")
		local fire = Instance.new("Fire")
		cache.replace(part, fire)
		assert(part ~= fire, "the part was not replaced with the fire")
	end)

	-- crypt
	T("crypt.base64encode", function() assert(crypt.base64encode("test") == "dGVzdA==", "base64 encoding failed") end,
		{"crypt.base64.encode", "crypt.base64_encode", "base64.encode", "base64_encode"})
	T("crypt.base64decode", function() assert(crypt.base64decode("dGVzdA==") == "test", "base64 decoding failed") end,
		{"crypt.base64.decode", "crypt.base64_decode", "base64.decode", "base64_decode"})
	T("crypt.encrypt", function()
		local key = crypt.generatekey()
		local encrypted, iv = crypt.encrypt("test", key, nil, "CBC")
		assert(iv, "should return an IV")
		assert(crypt.decrypt(encrypted, key, iv, "CBC") == "test", "failed to decrypt the encrypted data")
	end)
	T("crypt.decrypt", function()
		local key, iv = crypt.generatekey(), crypt.generatekey()
		local encrypted = crypt.encrypt("test", key, iv, "CBC")
		assert(crypt.decrypt(encrypted, key, iv, "CBC") == "test", "failed to decrypt the encrypted data")
	end)
	T("crypt.generatebytes", function()
		local size = math.random(10, 100)
		local bytes = crypt.generatebytes(size)
		assert(#crypt.base64decode(bytes) == size, "the decoded result should be " .. size .. " bytes long")
	end)
	T("crypt.generatekey", function()
		assert(#crypt.base64decode(crypt.generatekey()) == 32, "the key should be 32 bytes long when decoded")
	end)
	T("crypt.hash", function()
		for _, algorithm in ipairs({"sha1", "sha384", "sha512", "md5", "sha256", "sha3-224", "sha3-256", "sha3-512"}) do
			assert(crypt.hash("test", algorithm), "crypt.hash should return a hash for " .. algorithm)
		end
	end)

	-- debug
	T("debug.getconstant", function()
		local function f() if NEVER then print("Hello, world!") end end
		assert(debug.getconstant(f, 1) == "print", "the first constant must be print")
		assert(debug.getconstant(f, 2) == nil, "the second constant must be nil")
		assert(debug.getconstant(f, 3) == "Hello, world!", "the third constant must be 'Hello, world!'")
	end)
	T("debug.getconstants", function()
		local function f()
			local num = 5000 .. 50000
			if NEVER then print("Hello, world!", num, warn) end
		end
		local c = debug.getconstants(f)
		assert(c[1] == 50000, "the first constant must be 50000")
		assert(c[2] == "print", "the second constant must be print")
		assert(c[3] == nil, "the third constant must be nil")
		assert(c[4] == "Hello, world!", "the fourth constant must be 'Hello, world!'")
		assert(c[5] == "warn", "the fifth constant must be warn")
	end)
	T("debug.getinfo", function()
		local types = {source = "string", short_src = "string", func = "function", what = "string", currentline = "number",
			name = "string", nups = "number", numparams = "number", is_vararg = "number"}
		local function f(...) if NEVER then print(...) end end
		local info = debug.getinfo(f)
		for k, v in pairs(types) do
			assert(info[k] ~= nil, "missing the '" .. k .. "' field")
			assert(type(info[k]) == v, k .. " should be a " .. v .. " (got " .. type(info[k]) .. ")")
		end
	end)
	T("debug.getproto", function()
		local function f() local function proto() return true end end
		local proto = debug.getproto(f, 1, true)[1]
		assert(proto, "failed to get the inner function")
		assert(proto() == true, "the inner function did not return anything")
	end)
	T("debug.getprotos", function()
		local function f()
			local function _1() return true end
			local function _2() return true end
			local function _3() return true end
		end
		for i in ipairs(debug.getprotos(f)) do
			assert(debug.getproto(f, i, true)[1](), "failed to get inner function " .. i)
		end
	end)
	T("debug.getstack", function()
		local _ = "a" .. "b"
		assert(debug.getstack(1, 1) == "ab", "the first item in the stack should be 'ab'")
		assert(debug.getstack(1)[1] == "ab", "the first item in the stack table should be 'ab'")
	end)
	T("debug.getupvalue", function()
		local upvalue = function() end
		local function f() if NEVER then print(upvalue) end end
		assert(debug.getupvalue(f, 1) == upvalue, "unexpected value returned from debug.getupvalue")
	end)
	T("debug.getupvalues", function()
		local upvalue = function() end
		local function f() if NEVER then print(upvalue) end end
		assert(debug.getupvalues(f)[1] == upvalue, "unexpected value returned from debug.getupvalues")
	end)
	T("debug.setconstant", function()
		local function f() return "fail" end
		debug.setconstant(f, 1, "success")
		assert(f() == "success", "debug.setconstant did not set the first constant")
	end)
	T("debug.setstack", function()
		local function f() return "fail", debug.setstack(1, 1, "success") end
		assert(f() == "success", "debug.setstack did not set the first stack item")
	end)
	T("debug.setupvalue", function()
		local function upvalue() return "fail" end
		local function f() return upvalue() end
		debug.setupvalue(f, 1, function() return "success" end)
		assert(f() == "success", "debug.setupvalue did not set the first upvalue")
	end)

	-- filesystem (works inside a ".tests" folder that is created before and deleted after)
	T("readfile", function()
		writefile(".tests/readfile.txt", "success")
		assert(readfile(".tests/readfile.txt") == "success", "did not return the contents of the file")
	end)
	T("listfiles", function()
		makefolder(".tests/listfiles")
		writefile(".tests/listfiles/test_1.txt", "success")
		writefile(".tests/listfiles/test_2.txt", "success")
		local files = listfiles(".tests/listfiles")
		assert(#files == 2, "did not return the correct number of files")
		assert(isfile(files[1]), "did not return a file path")
		assert(readfile(files[1]) == "success", "did not return the correct files")
	end)
	T("writefile", function()
		writefile(".tests/writefile.txt", "success")
		assert(readfile(".tests/writefile.txt") == "success", "did not write the file")
	end)
	T("makefolder", function()
		makefolder(".tests/makefolder")
		assert(isfolder(".tests/makefolder"), "did not create the folder")
	end)
	T("appendfile", function()
		writefile(".tests/appendfile.txt", "su")
		appendfile(".tests/appendfile.txt", "cce")
		appendfile(".tests/appendfile.txt", "ss")
		assert(readfile(".tests/appendfile.txt") == "success", "did not append the file")
	end)
	T("isfile", function()
		writefile(".tests/isfile.txt", "success")
		assert(isfile(".tests/isfile.txt") == true, "did not return true for a file")
		assert(isfile(".tests") == false, "did not return false for a folder")
		assert(isfile(".tests/doesnotexist.exe") == false, "did not return false for a missing path")
	end)
	T("isfolder", function()
		assert(isfolder(".tests") == true, "did not return true for a folder")
		assert(isfolder(".tests/doesnotexist.exe") == false, "did not return false for a missing path")
	end)
	T("delfolder", function()
		makefolder(".tests/delfolder")
		delfolder(".tests/delfolder")
		assert(isfolder(".tests/delfolder") == false, "failed to delete the folder")
	end)
	T("delfile", function()
		writefile(".tests/delfile.txt", "Hello, world!")
		delfile(".tests/delfile.txt")
		assert(isfile(".tests/delfile.txt") == false, "failed to delete the file")
	end)
	T("loadfile", function()
		writefile(".tests/loadfile.txt", "return ... + 1")
		assert(assert(loadfile(".tests/loadfile.txt"))(1) == 2, "failed to load a file with arguments")
		writefile(".tests/loadfile.txt", "f")
		local callback, err = loadfile(".tests/loadfile.txt")
		assert(err and not callback, "did not return an error message for a compiler error")
	end)
	T("dofile")

	-- input
	T("isrbxactive", function() assert(type(isrbxactive()) == "boolean", "did not return a boolean") end, {"isgameactive"})
	for _, n in ipairs({"mouse1click", "mouse1press", "mouse1release", "mouse2click", "mouse2press", "mouse2release",
		"mousemoveabs", "mousemoverel", "mousescroll"}) do
		T(n)
	end

	-- instances
	T("fireclickdetector", function()
		local detector = Instance.new("ClickDetector")
		fireclickdetector(detector, 50, "MouseHoverEnter")
	end)
	T("getcallbackvalue", function()
		local bindable = Instance.new("BindableFunction")
		local function f() end
		bindable.OnInvoke = f
		assert(getcallbackvalue(bindable, "OnInvoke") == f, "did not return the correct value")
	end)
	T("getconnections", function()
		local types = {Enabled = "boolean", ForeignState = "boolean", LuaConnection = "boolean", Function = "function",
			Thread = "thread", Fire = "function", Defer = "function", Disconnect = "function", Disable = "function", Enable = "function"}
		local bindable = Instance.new("BindableEvent")
		bindable.Event:Connect(function() end)
		local c = getconnections(bindable.Event)[1]
		for k, v in pairs(types) do
			assert(c[k] ~= nil, "missing the '" .. k .. "' field")
			assert(type(c[k]) == v, k .. " should be a " .. v .. " (got " .. type(c[k]) .. ")")
		end
	end)
	T("getcustomasset", function()
		writefile(".tests/getcustomasset.txt", "success")
		local id = getcustomasset(".tests/getcustomasset.txt")
		assert(type(id) == "string" and #id > 0, "did not return a string")
		assert(string.match(id, "rbxasset://") == "rbxasset://", "did not return an rbxasset url")
	end)
	T("gethiddenproperty", function()
		local fire = Instance.new("Fire")
		local property, isHidden = gethiddenproperty(fire, "size_xml")
		assert(property == 5, "did not return the correct value")
		assert(isHidden == true, "did not return whether the property was hidden")
	end)
	T("sethiddenproperty", function()
		local fire = Instance.new("Fire")
		assert(sethiddenproperty(fire, "size_xml", 10), "did not return true for the hidden property")
		assert(gethiddenproperty(fire, "size_xml") == 10, "did not set the hidden property")
	end)
	T("gethui", function() assert(typeof(gethui()) == "Instance", "did not return an Instance") end)
	T("getinstances", function() assert(getinstances()[1]:IsA("Instance"), "the first value is not an Instance") end)
	T("getnilinstances", function()
		local list = getnilinstances()
		assert(list[1]:IsA("Instance"), "the first value is not an Instance")
		assert(list[1].Parent == nil, "the first value is not parented to nil")
	end)
	T("isscriptable", function()
		local fire = Instance.new("Fire")
		assert(isscriptable(fire, "size_xml") == false, "should be false for a non-scriptable property")
		assert(isscriptable(fire, "Size") == true, "should be true for a scriptable property")
	end)
	T("setscriptable", function()
		local fire = Instance.new("Fire")
		assert(setscriptable(fire, "size_xml", true) == false, "should return false for a non-scriptable property")
		assert(isscriptable(fire, "size_xml") == true, "did not set the scriptable property")
	end)
	T("setrbxclipboard")

	-- metatable
	T("getrawmetatable", function()
		local mt = {__metatable = "Locked!"}
		assert(getrawmetatable(setmetatable({}, mt)) == mt, "did not return the metatable")
	end)
	T("hookmetamethod", function()
		local object = setmetatable({}, {__index = newcclosure(function() return false end), __metatable = "Locked!"})
		local ref = hookmetamethod(object, "__index", function() return true end)
		assert(object.test == true, "failed to hook a metamethod and change the return value")
		assert(ref() == false, "did not return the original function")
	end)
	T("getnamecallmethod")
	T("isreadonly", function()
		local object = {}
		table.freeze(object)
		assert(isreadonly(object), "did not return true for a read-only table")
	end)
	T("setrawmetatable", function()
		local object = setmetatable({}, {__index = function() return false end, __metatable = "Locked!"})
		setrawmetatable(object, {__index = function() return true end})
		assert(object.test == true, "failed to change the metatable")
	end)
	T("setreadonly", function()
		local object = {success = false}
		table.freeze(object)
		setreadonly(object, false)
		object.success = true
		assert(object.success, "did not allow the table to be modified")
	end)

	-- misc
	T("identifyexecutor", function() assert(type((identifyexecutor())) == "string", "did not return a string for the name") end, {"getexecutorname"})
	T("lz4compress", function()
		local raw = "Hello, world!"
		local c = lz4compress(raw)
		assert(type(c) == "string", "compression did not return a string")
		assert(lz4decompress(c, #raw) == raw, "decompression did not return the original string")
	end)
	T("lz4decompress", function()
		local raw = "Hello, world!"
		assert(lz4decompress(lz4compress(raw), #raw) == raw, "decompression did not return the original string")
	end)
	T("messagebox")
	T("queue_on_teleport", nil, {"queueonteleport"})
	T("request", nil, {"http.request", "http_request"})
	T("setclipboard", nil, {"toclipboard"})
	T("setfpscap")

	-- scripts
	T("getgc", function()
		local gc = getgc()
		assert(type(gc) == "table" and #gc > 0, "did not return a table with any values")
	end)
	T("getgenv", function()
		getgenv().__BONA_TEST_GLOBAL = true
		assert(__BONA_TEST_GLOBAL, "failed to set a global variable")
		getgenv().__BONA_TEST_GLOBAL = nil
	end)
	T("getloadedmodules", function()
		local m = getloadedmodules()
		assert(type(m) == "table" and #m > 0, "did not return a table with any values")
		assert(m[1]:IsA("ModuleScript"), "the first value is not a ModuleScript")
	end)
	T("getrenv", function() assert(_G ~= getrenv()._G, "_G in the executor is identical to _G in the game") end)
	T("getrunningscripts", function()
		local s = getrunningscripts()
		assert(type(s) == "table" and #s > 0, "did not return a table with any values")
		assert(s[1]:IsA("ModuleScript") or s[1]:IsA("LocalScript"), "the first value is not a script")
	end)
	T("getscriptbytecode", function()
		local c = lpChar()
		local animate = c and c:FindFirstChild("Animate")
		if animate then assert(type(getscriptbytecode(animate)) == "string", "did not return a string") end
	end, {"dumpstring"})
	T("getscripthash")
	T("getscripts", function()
		local s = getscripts()
		assert(type(s) == "table" and #s > 0, "did not return a table with any values")
	end)
	T("getsenv", function()
		local c = lpChar()
		local animate = c and c:FindFirstChild("Animate")
		if animate then
			local env = getsenv(animate)
			assert(type(env) == "table" and env.script == animate, "the script global is not the Animate script")
		end
	end)
	T("getthreadidentity", function() assert(type(getthreadidentity()) == "number", "did not return a number") end, {"getidentity", "getthreadcontext"})
	T("setthreadidentity", function()
		setthreadidentity(3)
		assert(getthreadidentity() == 3, "did not set the thread identity")
	end, {"setidentity", "setthreadcontext"})

	-- drawing + websocket
	T("Drawing")
	T("Drawing.new", function()
		local d = Drawing.new("Square")
		d.Visible = false
		assert(pcall(function() d:Destroy() end), "Drawing:Destroy() should not throw an error")
	end)
	T("Drawing.Fonts", function()
		assert(Drawing.Fonts.UI == 0 and Drawing.Fonts.System == 1 and Drawing.Fonts.Plex == 2 and Drawing.Fonts.Monospace == 3, "wrong font ids")
	end)
	T("isrenderobj", function()
		local d = Drawing.new("Image")
		d.Visible = true
		assert(isrenderobj(d) == true, "did not return true for an Image")
		assert(isrenderobj(newproxy()) == false, "did not return false for a blank userdata")
	end)
	T("getrenderproperty", function()
		local d = Drawing.new("Image")
		d.Visible = true
		assert(type(getrenderproperty(d, "Visible")) == "boolean", "did not return a boolean for Image.Visible")
	end)
	T("setrenderproperty", function()
		local d = Drawing.new("Square")
		d.Visible = true
		setrenderproperty(d, "Visible", false)
		assert(d.Visible == false, "did not set Square.Visible")
	end)
	T("cleardrawcache", function() cleardrawcache() end)
	T("WebSocket")
	T("WebSocket.connect")

	local TOTAL = #tests

	-- returns true, or false + the reason
	local function runTest(t)
		local main = resolve(t.name)
		if main == nil then
			for _, a in ipairs(t.alias or {}) do
				if resolve(a) ~= nil then return true end      -- only exists under another name
			end
			return false, "missing"
		end
		if type(main) ~= "function" and type(main) ~= "table" and typeof(main) ~= "userdata" then
			return false, "unexpected type: " .. typeof(main)
		end
		if t.fn then
			local ok1, err = pcall(t.fn)
			if not ok1 then return false, tostring(err) end
		end
		return true
	end

	---------------------------------------------------------------- buttons + failed list
	local runBtn, copyBtn
	local function btn(text, accent, x, w)
		local b = new("TextButton", {Text = text, Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = WHITE, AutoButtonColor = false,
			BackgroundColor3 = accent and BLUE2 or WHITE, BackgroundTransparency = accent and 0.15 or 0.9,
			Position = UDim2.new(x, 0, 0, 0), Size = UDim2.new(w, -4, 1, 0)}, nil)
		corner(b, 10); stroke(b, 0.75, accent and BLUE or WHITE)
		return b
	end
	local btnRow2 = new("Frame", {Size = UDim2.new(1, -6, 0, 36), BackgroundTransparency = 1}, pT)
	runBtn = btn("Run Test", true, 0, 0.6)
	runBtn.Parent = btnRow2
	copyBtn = btn("Copy report", false, 0.6, 0.4)
	copyBtn.Position = UDim2.new(0.6, 4, 0, 0)
	copyBtn.Parent = btnRow2

	local failCard = listCard(pT, "Failed tests")
	failCard.Visible = false
	local failRows = {}
	local lastReport = ""

	local function setRing(pass)
		local lit = math.floor(pass / math.max(TOTAL, 1) * 72 + 0.5)
		for i, f in ipairs(segs) do f.BackgroundColor3 = (i <= lit) and PURPLE or DIM end
	end
	local function setCounts(pass, failed)
		percentLbl.Text = math.floor(pass / math.max(TOTAL, 1) * 100 + 0.5) .. "%"
		countLbl.Text = string.format('<b>%d</b> <font size="20" color="rgb(150,150,165)">/ %d</font>', pass, TOTAL)
		failLbl.Text = failed .. " tests failed"
		failLbl.TextColor3 = (failed > 0) and REDC or Color3.fromRGB(110, 220, 150)
		setRing(pass)
	end
	setCounts(0, 0)
	failLbl.Text = "Press Run Test"
	failLbl.TextColor3 = MUTED

	local running = false
	local function runAll()
		if running then return end
		running = true
		runBtn.Text = "Running..."
		for _, r in ipairs(failRows) do r:Destroy() end
		failRows = {}
		failCard.Visible = false

		local fsReady = isfolder and makefolder and delfolder
		if fsReady then
			pcall(function()
				if isfolder(".tests") then delfolder(".tests") end
				makefolder(".tests")
			end)
		end

		local pass, failed, list = 0, 0, {}
		local t0 = os.clock()
		for i, t in ipairs(tests) do
			local okRun, ok1, why = pcall(runTest, t)
			if not okRun then ok1, why = false, tostring(ok1) end
			if ok1 then
				pass += 1
			else
				failed += 1
				list[#list + 1] = {t.name, why}
			end
			setCounts(pass, failed)
			timeLbl.Text = string.format("%.2f", os.clock() - t0)
			if i % 2 == 0 then task.wait() end
		end
		if fsReady then pcall(function() delfolder(".tests") end) end

		local elapsed = os.clock() - t0
		timeLbl.Text = string.format("%.2f", elapsed)
		local lines = {string.format("BONA Executor Test %s | %s | %d / %d (%d%%) | %.2fs", TEST_VERSION, execName, pass, TOTAL,
			math.floor(pass / math.max(TOTAL, 1) * 100 + 0.5), elapsed)}
		for _, f in ipairs(list) do
			lines[#lines + 1] = "FAIL " .. f[1] .. ": " .. f[2]
			local l = new("TextLabel", {Size = UDim2.new(1, 0, 0, 14), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
				Font = Enum.Font.GothamMedium, TextSize = 11, TextColor3 = REDC, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left,
				TextYAlignment = Enum.TextYAlignment.Top, Text = f[1] .. "  -  " .. f[2]}, failCard)
			failRows[#failRows + 1] = l
		end
		failCard.Visible = (#list > 0)
		lastReport = table.concat(lines, "\n")
		runBtn.Text = "Run Test"
		running = false
		if PopupHub.show then
			PopupHub.show(failed == 0, failed == 0 and "All passed" or (failed .. " failed"))
		end
	end

	runBtn.Activated:Connect(function() task.spawn(runAll) end)
	copyBtn.Activated:Connect(function()
		local fn = setclipboard or toclipboard or set_clipboard or write_clipboard
		if lastReport == "" then failLbl.Text = "Run the test first" return end
		if fn then
			pcall(fn, lastReport)
			if PopupHub.show then PopupHub.show(true, "Copied") end
		else
			failLbl.Text = "Clipboard is not available here"
		end
	end)
end
do
	local ok, err = pcall(BONA_initExecutorTest)
	if not ok then warn("[BONA] Executor Test failed to load: " .. tostring(err)) end
end

local function BONA_initAI()
	local HttpService = game:GetService("HttpService")
	local GREENC, REDC = Color3.fromRGB(120, 230, 165), Color3.fromRGB(255, 120, 130)
	local CFG_FILE = "BONA_Claude.json"
	local cfg = {provider = "claude", key = "", model = "claude-sonnet-5-5", freeUrl = "http://localhost:3001", freeKey = "", freeModel = "auto", allowRun = false}

	pcall(function()
		if readfile and isfile and isfile(CFG_FILE) then
			local d = HttpService:JSONDecode(readfile(CFG_FILE))
			if type(d) == "table" then
				cfg.provider = (d.provider == "free") and "free" or "claude"
				cfg.key = tostring(d.key or "")
				cfg.model = tostring(d.model or cfg.model)
				cfg.freeUrl = tostring(d.freeUrl or cfg.freeUrl)
				cfg.freeKey = tostring(d.freeKey or "")
				cfg.freeModel = tostring(d.freeModel or cfg.freeModel)
			end
		end
	end)
	local function saveCfg()
		if writefile then pcall(writefile, CFG_FILE, HttpService:JSONEncode({provider = cfg.provider, key = cfg.key, model = cfg.model, freeUrl = cfg.freeUrl, freeKey = cfg.freeKey, freeModel = cfg.freeModel})) end
	end
	local function toast(ok, msg)
		if PopupHub.show then PopupHub.show(ok, msg) end
	end

	local pAI = addTab("AI")

	---------------------------------------------------------------- mode switch: Claude AI | Claude Code
	local setMode
	local modeRow = new("Frame", {Size = UDim2.new(1, -6, 0, 34), BackgroundTransparency = 1}, pAI)
	new("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8)}, modeRow)
	local modeBtns = {}
	for _, m in ipairs({{"CHAT", "Claude AI", "83881670383280"}, {"CODE", "Claude Code", "130150477351734"}}) do
		local b = new("TextButton", {Text = m[2], Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = WHITE, BackgroundColor3 = INK,
			BackgroundTransparency = 0.25, AutoButtonColor = false, Size = UDim2.new(0.5, -4, 1, 0)}, modeRow)
		corner(b, 10); stroke(b, 0.55, BLUE)
		new("ImageLabel", {Image = "rbxassetid://" .. m[3], ImageColor3 = WHITE, BackgroundTransparency = 1, BorderSizePixel = 0,
			ScaleType = Enum.ScaleType.Fit, Position = UDim2.new(0, 14, 0.5, -8), Size = UDim2.new(0, 16, 0, 16)}, b)
		b.Activated:Connect(function() setMode(m[1]) end)
		modeBtns[m[1]] = b
	end

	---------------------------------------------------------------- settings (API key, model, permission)
	local setCard = listCard(pAI, "AI provider  -  Claude or FreeLLMAPI")
	local function note(parent, text)
		return new("TextLabel", {Size = UDim2.new(1, 0, 0, 14), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
			Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = MUTED, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top, Text = text}, parent)
	end
	local provNote = note(setCard, "")
	local function box(parent, placeholder, text)
		local b = new("TextBox", {Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = INK, BackgroundTransparency = 0.3, BorderSizePixel = 0,
			TextColor3 = WHITE, PlaceholderText = placeholder, PlaceholderColor3 = MUTED, Font = Enum.Font.GothamMedium, TextSize = 12,
			ClearTextOnFocus = false, Text = text or "", TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd}, parent)
		corner(b, 10); stroke(b, 0.7, BLUE)
		new("UIPadding", {PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10)}, b)
		return b
	end
	-- provider: Claude (Anthropic) or FreeLLMAPI (your own free router, github.com/tashfeenahmed/freellmapi)
	local provBtns = {}
	local provRow = new("Frame", {Size = UDim2.new(1, 0, 0, 32), BackgroundTransparency = 1}, setCard)
	new("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8)}, provRow)
	local urlBox, keyBox, modelBox
	local function loadBoxes()
		local free = (cfg.provider == "free")
		urlBox.Visible = free
		urlBox.Text = cfg.freeUrl
		keyBox.Text = free and cfg.freeKey or cfg.key
		modelBox.Text = free and cfg.freeModel or cfg.model
		keyBox.PlaceholderText = free and "FreeLLMAPI unified key (freellmapi-...)" or "Claude API key (sk-ant-...)"
		provNote.Text = free
			and "FreeLLMAPI is a router you run yourself (Docker or desktop app). Enter its address and the unified key from its Keys page. Use model auto to let it pick. 'localhost' only works if your executor runs on the same device as FreeLLMAPI, otherwise use its LAN address (for example http://192.168.1.20:3001) or a tunnel link."
			or "Paste your own API key from console.anthropic.com. It is saved only on this device (BONA_Claude.json). Claude always answers in English."
		for k, b in pairs(provBtns) do b.BackgroundColor3 = (k == cfg.provider) and BLUE2 or INK end
	end
	for _, pr in ipairs({{"claude", "Claude"}, {"free", "FreeLLMAPI"}}) do
		local b = new("TextButton", {Text = pr[2], Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = WHITE, BackgroundColor3 = INK,
			BackgroundTransparency = 0.25, AutoButtonColor = false, Size = UDim2.new(0.5, -4, 1, 0)}, provRow)
		corner(b, 10); stroke(b, 0.55, BLUE)
		b.Activated:Connect(function()
			cfg.provider = pr[1]
			loadBoxes()
		end)
		provBtns[pr[1]] = b
	end
	urlBox = box(setCard, "FreeLLMAPI address, for example http://localhost:3001", cfg.freeUrl)
	keyBox = box(setCard, "API key", "")
	modelBox = box(setCard, "Model", "")
	loadBoxes()
	toggle(setCard, "Allow Claude to run scripts  (run_luau tool)", function(v) cfg.allowRun = v end)
	local statusLbl = note(setCard, "Not saved yet")
	local function setStatus(msg, color)
		statusLbl.Text = msg
		statusLbl.TextColor3 = color or MUTED
	end
	if (cfg.provider == "free" and cfg.freeKey ~= "") or (cfg.provider ~= "free" and cfg.key ~= "") then setStatus("Key loaded from this device", GREENC) end
	local function rowOf(parent, items)
		local r = new("Frame", {Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1}, parent)
		new("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6)}, r)
		for _, it in ipairs(items) do
			local b = new("TextButton", {Text = it[1], Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = WHITE,
				BackgroundColor3 = it.accent and BLUE2 or WHITE, BackgroundTransparency = it.accent and 0.15 or 0.9, AutoButtonColor = false,
				Size = UDim2.new(1 / #items, -(6 * (#items - 1)) / #items, 1, 0)}, r)
			corner(b, 10); stroke(b, 0.75, it.accent and BLUE or WHITE)
			b.Activated:Connect(it[2])
		end
	end
	rowOf(setCard, {
		{"Save key", function()
			local key = keyBox.Text:match("^%s*(.-)%s*$")
			local model = modelBox.Text:match("^%s*(.-)%s*$")
			if cfg.provider == "free" then
				cfg.freeUrl = urlBox.Text:match("^%s*(.-)%s*$")
				cfg.freeKey = key
				cfg.freeModel = (model ~= "") and model or "auto"
				modelBox.Text = cfg.freeModel
			else
				cfg.key = key
				cfg.model = (model ~= "") and model or "claude-sonnet-5-5"
				modelBox.Text = cfg.model
			end
			saveCfg()
			setStatus(key ~= "" and "Saved" or "Key is empty", key ~= "" and GREENC or REDC)
		end, accent = true},
		{"Remove key", function()
			if cfg.provider == "free" then cfg.freeKey = "" else cfg.key = "" end
			keyBox.Text = ""
			saveCfg()
			setStatus("Key removed")
		end},
	})

	---------------------------------------------------------------- Claude API (Anthropic and OpenAI-compatible FreeLLMAPI, with tool use)
	local function endpoint()
		if cfg.provider == "free" then
			local base = cfg.freeUrl:gsub("%s+", ""):gsub("/+$", "")
			if base == "" then return nil end
			if not base:match("^https?://") then base = "http://" .. base end
			base = base:gsub("/v1$", "")
			return base .. "/v1/chat/completions"
		end
		return "https://api.anthropic.com/v1/messages"
	end
	local function currentModel() return (cfg.provider == "free") and cfg.freeModel or cfg.model end
	local function api(body)
		local free = (cfg.provider == "free")
		local key = free and cfg.freeKey or cfg.key
		if key == "" then return nil, free and "Add your FreeLLMAPI key first" or "Add your Claude API key first" end
		local url = endpoint()
		if not url then return nil, "Add the FreeLLMAPI address first" end
		local req = request or http_request or (syn and syn.request) or (http and http.request)
		if not req then return nil, "this executor has no request function" end
		local headers = { ["content-type"] = "application/json" }
		local payload = body
		if free then
			headers["Authorization"] = "Bearer " .. key
			local messages = {}
			if body.system and body.system ~= "" then messages[#messages + 1] = {role = "system", content = body.system} end
			for _, msg in ipairs(body.messages or {}) do
				if type(msg.content) == "string" then
					messages[#messages + 1] = {role = msg.role, content = msg.content}
				elseif type(msg.content) == "table" then
					if msg.role == "assistant" then
						local textParts, calls = {}, {}
						for _, part in ipairs(msg.content) do
							if part.type == "text" then textParts[#textParts + 1] = part.text or ""
							elseif part.type == "tool_use" then
								calls[#calls + 1] = {id = part.id, type = "function", ['function'] = {name = part.name, arguments = HttpService:JSONEncode(part.input or {})}}
							end
						end
						local entry = {role = "assistant", content = (#textParts > 0 and table.concat(textParts, "\n") or nil)}
						if #calls > 0 then entry.tool_calls = calls end
						messages[#messages + 1] = entry
					else
						for _, part in ipairs(msg.content) do
							if part.type == "tool_result" then
								messages[#messages + 1] = {role = "tool", tool_call_id = part.tool_use_id, content = tostring(part.content or "")}
							elseif part.type == "text" then messages[#messages + 1] = {role = msg.role, content = part.text or ""} end
						end
					end
				end
			end
			local tools
			if body.tools then
				tools = {}
				for _, t in ipairs(body.tools) do tools[#tools + 1] = {type = "function", ['function'] = {name = t.name, description = t.description, parameters = t.input_schema or {type = "object", properties = {}}}} end
			end
			payload = {model = body.model or "auto", messages = messages, max_tokens = body.max_tokens or 1500}
			if tools and #tools > 0 then payload.tools = tools payload.tool_choice = "auto" end
		else
			headers["x-api-key"] = key
			headers["anthropic-version"] = "2023-06-01"
		end
		-- Give slower providers enough time, while keeping the request bounded.
		local ok1, res = pcall(req, {Url = url, Method = "POST", Headers = headers, Body = HttpService:JSONEncode(payload), Timeout = 90})
		if not ok1 then return nil, tostring(res) end
		if type(res) ~= "table" then return nil, "HTTP request returned no response" end
		local status = tonumber(res.StatusCode) or 0
		local okj, data = pcall(function() return HttpService:JSONDecode(res.Body or "") end)
		if not okj or type(data) ~= "table" then return nil, "bad response (status " .. tostring(status) .. "): " .. tostring(res.Body or "") end
		if status >= 400 or data.error then
			local e = data.error
			return nil, (type(e) == "table" and tostring(e.message or e.type or "API error") or tostring(e or ("HTTP " .. status)))
		end
		if free then
			local choice = data.choices and data.choices[1]
			local message = choice and choice.message or {}
			local content = {}
			if type(message.content) == "string" and message.content ~= "" then content[#content + 1] = {type = "text", text = message.content} end
			for _, call in ipairs(message.tool_calls or {}) do
				local args = {}
				pcall(function() args = HttpService:JSONDecode(call['function'].arguments or "{}") end)
				content[#content + 1] = {type = "tool_use", id = call.id, name = call['function'].name, input = args}
			end
			return {content = content, stop_reason = (choice and choice.finish_reason == "tool_calls") and "tool_use" or "end_turn"}
		end
		return data
	end

	---------------------------------------------------------------- tools Claude can use (they control the real hub features)
	local TOOLS = {}
	local function tool(name, desc, props, required, handler)
		local schema = {type = "object"}
		if props and next(props) then schema.properties = props schema.required = required or {} end
		TOOLS[#TOOLS + 1] = {def = {name = name, description = desc, input_schema = schema}, run = handler}
	end
	local function humanoid() local c = lp.Character return c and c:FindFirstChildOfClass("Humanoid") end
	local function rootPart() local c = lp.Character return c and c:FindFirstChild("HumanoidRootPart") end
	local function flag(a) return a.enabled ~= false end

	tool("get_info", "Get info about the game and the player (game, players, position, health, speed).", nil, nil, function()
		local r, h = rootPart(), humanoid()
		local pos = r and string.format("%.0f, %.0f, %.0f", r.Position.X, r.Position.Y, r.Position.Z) or "no character"
		return string.format("PlaceId %s | players %d/%d | position %s | health %s | walk speed %s | gravity %.1f",
			tostring(game.PlaceId), #Players:GetPlayers(), Players.MaxPlayers, pos, h and math.floor(h.Health) or "-", h and h.WalkSpeed or "-", workspace.Gravity)
	end)
	tool("set_walkspeed", "Set the player's walk speed.", {value = {type = "number", description = "WalkSpeed, for example 50"}}, {"value"}, function(a)
		local v = tonumber(a.value)
		if not v then return "value must be a number" end
		S.speed = math.clamp(v, 0, 1000)
		if HubAPI.speed then HubAPI.speed(true) else S.speedOn = true end
		return "Walk speed set to " .. S.speed
	end)
	tool("set_jumppower", "Set the player's jump power.", {value = {type = "number", description = "JumpPower, for example 100"}}, {"value"}, function(a)
		local v = tonumber(a.value)
		if not v then return "value must be a number" end
		S.jump = math.clamp(v, 0, 1000)
		if HubAPI.jump then HubAPI.jump(true) else S.jumpOn = true end
		return "Jump power set to " .. S.jump
	end)
	tool("set_gravity", "Set the world gravity.", {value = {type = "number", description = "Gravity, the default is 196.2"}}, {"value"}, function(a)
		local v = tonumber(a.value)
		if not v then return "value must be a number" end
		workspace.Gravity = v
		return "Gravity set to " .. v
	end)
	tool("teleport", "Teleport the player to coordinates.", {x = {type = "number"}, y = {type = "number"}, z = {type = "number"}}, {"x", "y", "z"}, function(a)
		local r = rootPart()
		if not r then return "no character" end
		r.CFrame = CFrame.new(tonumber(a.x) or 0, tonumber(a.y) or 0, tonumber(a.z) or 0)
		return "Teleported"
	end)
	tool("teleport_to_player", "Teleport next to another player (by name or display name).", {name = {type = "string"}}, {"name"}, function(a)
		local q = tostring(a.name):lower()
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= lp and (p.Name:lower():find(q, 1, true) or p.DisplayName:lower():find(q, 1, true)) then
				local tr, r = p.Character and p.Character:FindFirstChild("HumanoidRootPart"), rootPart()
				if tr and r then r.CFrame = tr.CFrame * CFrame.new(0, 0, 4) return "Teleported to " .. p.DisplayName end
			end
		end
		return "Player not found"
	end)
	tool("toggle_fly", "Turn flying on or off.", {enabled = {type = "boolean"}}, {}, function(a)
		if HubAPI.fly then HubAPI.fly(flag(a)) else S.fly = flag(a) end
		return "Fly " .. (flag(a) and "on" or "off")
	end)
	tool("toggle_noclip", "Turn noclip on or off.", {enabled = {type = "boolean"}}, {}, function(a)
		if HubAPI.noclip then HubAPI.noclip(flag(a)) else S.noclip = flag(a) end
		return "Noclip " .. (flag(a) and "on" or "off")
	end)
	tool("toggle_esp", "Turn the player ESP highlight on or off.", {enabled = {type = "boolean"}}, {}, function(a)
		if HubAPI.esp then HubAPI.esp(flag(a)) else S.esp = flag(a) end
		return "ESP " .. (flag(a) and "on" or "off")
	end)
	tool("run_luau", "Run a Luau script. Only use this when the user explicitly asks you to run a script.", {code = {type = "string", description = "The Luau code"}}, {"code"}, function(a)
		if not cfg.allowRun then
			return "The user has not allowed running scripts. Ask them to turn on 'Allow Claude to run scripts' in the AI tab."
		end
		local loader = loadstring or load
		if not loader then return "loadstring is not available in this executor" end
		local fn, err = loader(tostring(a.code))
		if not fn then return "Syntax error: " .. tostring(err) end
		local ok1, res = pcall(fn)
		if not ok1 then return "Runtime error: " .. tostring(res) end
		return res ~= nil and tostring(res) or "Script ran OK"
	end)

	---------------------------------------------------------------- SCREEN + TOUCH (share screen, let Claude tap)
	local GuiService = game:GetService("GuiService")
	local VIM
	pcall(function() VIM = game:GetService("VirtualInputManager") end)
	cfg.allowTouch, cfg.shareScreen, cfg.abort = false, false, false    -- always off when the script starts

	local function screenSize()
		local cam = workspace.CurrentCamera
		return cam and cam.ViewportSize or Vector2.new(0, 0)
	end
	local function screenPos(d)
		local sg = d:FindFirstAncestorWhichIsA("ScreenGui")
		local inset = (sg and not sg.IgnoreGuiInset) and GuiService:GetGuiInset() or Vector2.zero
		return d.AbsolutePosition + inset + d.AbsoluteSize / 2, d.AbsoluteSize
	end

	-- text description of what is on screen (buttons and text with their screen positions)
	local function snapshotText()
		local size = screenSize()
		local lines = {string.format("Screen size: %d x %d pixels. Coordinates are screen pixels, (0,0) is the top-left.", size.X, size.Y)}
		local r = rootPart()
		if r then lines[#lines + 1] = string.format("Player position: %.0f, %.0f, %.0f", r.Position.X, r.Position.Y, r.Position.Z) end
		local n = 0
		for _, d in ipairs(lp.PlayerGui:GetDescendants()) do
			if n >= 70 then lines[#lines + 1] = "(more elements are not listed)" break end
			if d:IsA("GuiObject") and d.Visible and not d:IsDescendantOf(gui) then
				local text = (d:IsA("TextLabel") or d:IsA("TextButton") or d:IsA("TextBox")) and d.Text or ""
				if (d:IsA("GuiButton") or text ~= "") and d.AbsoluteSize.X > 2 and d.AbsoluteSize.Y > 2 then
					local c, s = screenPos(d)
					n += 1
					lines[#lines + 1] = string.format('%s "%s"%s at (%d,%d) size %dx%d', d.ClassName, d.Name,
						text ~= "" and (' text="' .. text:sub(1, 40) .. '"') or "", c.X, c.Y, s.X, s.Y)
				end
			end
		end
		if n == 0 then lines[#lines + 1] = "No visible UI buttons or text were found (the game may draw everything in 3D)." end
		return table.concat(lines, "\n")
	end

	-- best-effort real screenshot: CaptureService -> EditableImage -> small PNG -> base64
	local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
	local function b64encode(str)
		if crypt and crypt.base64encode then
			local ok1, r = pcall(crypt.base64encode, str)
			if ok1 and type(r) == "string" and r ~= "" then return r end
		end
		local out = {}
		for i = 1, #str, 3 do
			local a, b, c = string.byte(str, i, i + 2)
			local v = a * 65536 + (b or 0) * 256 + (c or 0)
			local c1, c2 = bit32.rshift(v, 18) + 1, bit32.band(bit32.rshift(v, 12), 63) + 1
			local c3, c4 = bit32.band(bit32.rshift(v, 6), 63) + 1, bit32.band(v, 63) + 1
			out[#out + 1] = B64:sub(c1, c1) .. B64:sub(c2, c2) .. (b and B64:sub(c3, c3) or "=") .. (c and B64:sub(c4, c4) or "=")
		end
		return table.concat(out)
	end
	local crcT
	local function crc32(str)
		if not crcT then
			crcT = {}
			for i = 0, 255 do
				local c = i
				for _ = 1, 8 do
					if bit32.band(c, 1) == 1 then c = bit32.bxor(0xEDB88320, bit32.rshift(c, 1)) else c = bit32.rshift(c, 1) end
				end
				crcT[i] = c
			end
		end
		local c = 0xFFFFFFFF
		for i = 1, #str do c = bit32.bxor(crcT[bit32.band(bit32.bxor(c, string.byte(str, i)), 255)], bit32.rshift(c, 8)) end
		return bit32.bxor(c, 0xFFFFFFFF)
	end
	local function be32(n)
		return string.char(bit32.band(bit32.rshift(n, 24), 255), bit32.band(bit32.rshift(n, 16), 255), bit32.band(bit32.rshift(n, 8), 255), bit32.band(n, 255))
	end
	local function pngChunk(kind, data) return be32(#data) .. kind .. data .. be32(crc32(kind .. data)) end
	local function adler32(str)
		local a, b = 1, 0
		for i = 1, #str do
			a = (a + string.byte(str, i)) % 65521
			b = (b + a) % 65521
		end
		return b * 65536 + a
	end
	local function pngRGB(w, h, raw)
		local z, pos, total = {"\120\1"}, 1, #raw
		while pos <= total do
			local len = math.min(65535, total - pos + 1)
			local nlen = bit32.bxor(len, 65535)
			z[#z + 1] = string.char((pos + len > total) and 1 or 0, bit32.band(len, 255), bit32.rshift(len, 8), bit32.band(nlen, 255), bit32.rshift(nlen, 8))
			z[#z + 1] = raw:sub(pos, pos + len - 1)
			pos += len
		end
		z[#z + 1] = be32(adler32(raw))
		return "\137PNG\13\10\26\10" .. pngChunk("IHDR", be32(w) .. be32(h) .. "\8\2\0\0\0") .. pngChunk("IDAT", table.concat(z)) .. pngChunk("IEND", "")
	end
	local function screenshotB64()
		local ok0, CaptureService = pcall(function() return game:GetService("CaptureService") end)
		local AssetService = game:GetService("AssetService")
		if not ok0 or not CaptureService then return nil, "screenshots are not available in this executor" end
		local contentId, done = nil, false
		local hubWasVisible = holder.Visible
		holder.Visible = false            -- hide the hub so Claude sees the game and not the menu
		task.wait(0.12)
		local ok1 = pcall(function() CaptureService:CaptureScreenshot(function(id) contentId = id done = true end) end)
		local t0 = os.clock()
		while ok1 and not done and os.clock() - t0 < 4 do task.wait() end
		holder.Visible = hubWasVisible
		if not ok1 or not contentId then return nil, "screenshots are not available in this executor" end
		local okImg, img = pcall(function() return AssetService:CreateEditableImageAsync(Content.fromUri(contentId)) end)
		if not okImg or not img then okImg, img = pcall(function() return AssetService:CreateEditableImageAsync(contentId) end) end
		if not okImg or not img then return nil, "could not read the screenshot pixels" end
		local size = img.Size
		local W = math.min(384, size.X)
		local scale = size.X / W
		local H = math.max(1, math.floor(size.Y / scale))
		local okPix, buf = pcall(function() return img:ReadPixelsBuffer(Vector2.zero, size) end)
		if not okPix or not buf then pcall(function() img:Destroy() end) return nil, "could not read the pixels" end
		local rowBytes = 1 + W * 3
		local out = buffer.create(rowBytes * H)
		for y = 0, H - 1 do
			local sy = math.min(size.Y - 1, math.floor(y * scale))
			local o = y * rowBytes
			buffer.writeu8(out, o, 0)
			for x = 0, W - 1 do
				local si = (sy * size.X + math.min(size.X - 1, math.floor(x * scale))) * 4
				local d = o + 1 + x * 3
				buffer.writeu8(out, d, buffer.readu8(buf, si))
				buffer.writeu8(out, d + 1, buffer.readu8(buf, si + 1))
				buffer.writeu8(out, d + 2, buffer.readu8(buf, si + 2))
			end
			if y % 40 == 0 then task.wait() end
		end
		pcall(function() img:Destroy() end)
		return b64encode(pngRGB(W, H, buffer.tostring(out))), W .. "x" .. H
	end

	-- touching the screen
	local function tapAt(x, y)
		if cfg.abort then return false, "stopped by the user" end
		x, y = math.floor(x), math.floor(y)
		if VIM and UIS.TouchEnabled and not UIS.MouseEnabled then
			local okT = pcall(function()
				VIM:SendTouchEvent(1, 0, x, y)
				task.wait(0.06)
				VIM:SendTouchEvent(1, 2, x, y)
			end)
			if okT then return true end
		end
		if VIM then
			local okM = pcall(function()
				VIM:SendMouseMoveEvent(x, y, game)
				VIM:SendMouseButtonEvent(x, y, 0, true, game, 0)
				task.wait(0.06)
				VIM:SendMouseButtonEvent(x, y, 0, false, game, 0)
			end)
			if okM then return true end
		end
		if mousemoveabs and mouse1click then
			pcall(mousemoveabs, x, y)
			task.wait(0.05)
			pcall(mouse1click)
			return true
		end
		return false, "no input function is available in this executor"
	end
	local function dragFromTo(x1, y1, x2, y2)
		if cfg.abort then return false, "stopped by the user" end
		if not VIM then return false, "no input function is available in this executor" end
		local ok1 = pcall(function()
			VIM:SendMouseMoveEvent(x1, y1, game)
			VIM:SendMouseButtonEvent(x1, y1, 0, true, game, 0)
			for i = 1, 10 do
				task.wait(0.03)
				VIM:SendMouseMoveEvent(x1 + (x2 - x1) * i / 10, y1 + (y2 - y1) * i / 10, game)
			end
			VIM:SendMouseButtonEvent(x2, y2, 0, false, game, 0)
		end)
		return ok1, ok1 and nil or "the drag did not work in this executor"
	end
	local BLOCKED = {"robux", "purchase", "buy", "pay", "checkout", "subscribe", "premium"}
	local function isBlocked(s)
		s = tostring(s):lower()
		for _, w in ipairs(BLOCKED) do if s:find(w, 1, true) then return true end end
		return false
	end
	local function needTouch()
		if not cfg.allowTouch then return "Touch is not allowed. Ask the user to turn on 'Touch allowed' in the AI tab." end
	end

	tool("get_screen", "Look at the user's screen. Returns a text snapshot of the buttons and text with their screen positions, plus an image when available.", nil, nil, function()
		if not cfg.shareScreen then return "Screen sharing is off. Ask the user to turn on 'Share my screen with Claude'." end
		local text = snapshotText()
		if cfg.provider ~= "free" then
			local b64, info = screenshotB64()
			if b64 then return text .. "\n(A screenshot is attached, " .. info .. " pixels.)", b64 end
			text = text .. "\n(No screenshot: " .. tostring(info) .. ")"
		end
		return text
	end)
	tool("tap_screen", "Tap the screen at pixel coordinates. Needs the user's permission.", {x = {type = "number"}, y = {type = "number"}}, {"x", "y"}, function(a)
		local no = needTouch()
		if no then return no end
		local ok1, why = tapAt(tonumber(a.x) or 0, tonumber(a.y) or 0)
		return ok1 and ("Tapped at " .. math.floor(a.x) .. ", " .. math.floor(a.y)) or ("Tap failed: " .. tostring(why))
	end)
	tool("drag_screen", "Drag from one screen point to another (for example to move a piece). Needs the user's permission.",
		{x1 = {type = "number"}, y1 = {type = "number"}, x2 = {type = "number"}, y2 = {type = "number"}}, {"x1", "y1", "x2", "y2"}, function(a)
		local no = needTouch()
		if no then return no end
		local ok1, why = dragFromTo(tonumber(a.x1) or 0, tonumber(a.y1) or 0, tonumber(a.x2) or 0, tonumber(a.y2) or 0)
		return ok1 and "Dragged" or ("Drag failed: " .. tostring(why))
	end)
	tool("click_ui_button", "Tap a game UI button by its name or text. Needs the user's permission.", {name = {type = "string"}}, {"name"}, function(a)
		local no = needTouch()
		if no then return no end
		local q = tostring(a.name):lower()
		local best
		for _, d in ipairs(lp.PlayerGui:GetDescendants()) do
			if d:IsA("GuiButton") and d.Visible and not d:IsDescendantOf(gui) then
				local label = (d:IsA("TextButton") and d.Text or "")
				if d.Name:lower() == q or label:lower() == q then best = d break end
				if not best and (d.Name:lower():find(q, 1, true) or label:lower():find(q, 1, true)) then best = d end
			end
		end
		if not best then return "No visible button named '" .. tostring(a.name) .. "' was found." end
		if isBlocked(best.Name) or isBlocked(best:IsA("TextButton") and best.Text or "") then return "I will not tap a purchase or payment button." end
		local c = screenPos(best)
		local ok1, why = tapAt(c.X, c.Y)
		return ok1 and ("Tapped '" .. best.Name .. "' at " .. math.floor(c.X) .. ", " .. math.floor(c.Y)) or ("Tap failed: " .. tostring(why))
	end)
	tool("press_key", "Press a keyboard key, for example E or Space. Needs the user's permission.", {key = {type = "string"}}, {"key"}, function(a)
		local no = needTouch()
		if no then return no end
		local kc = Enum.KeyCode[tostring(a.key):sub(1, 1):upper() .. tostring(a.key):sub(2)]
		if not kc then return "Unknown key: " .. tostring(a.key) end
		if not VIM then return "no input function is available in this executor" end
		pcall(function() VIM:SendKeyEvent(true, kc, false, game) task.wait(0.05) VIM:SendKeyEvent(false, kc, false, game) end)
		return "Pressed " .. kc.Name
	end)

	cfg.thinkHard, cfg.autoRunning = true, false

	-- movement tools (they also need "Touch allowed")
	local function human() local c = lp.Character return c and c:FindFirstChildOfClass("Humanoid") end
	tool("walk", "Walk in a direction for a few seconds. direction: forward, back, left or right (relative to the camera). Needs the user's permission.",
		{direction = {type = "string"}, seconds = {type = "number"}}, {"direction"}, function(a)
		local no = needTouch()
		if no then return no end
		local h = human()
		if not h then return "no character" end
		local d = tostring(a.direction):lower()
		local v = ({forward = Vector3.new(0, 0, -1), back = Vector3.new(0, 0, 1), left = Vector3.new(-1, 0, 0), right = Vector3.new(1, 0, 0)})[d]
		if not v then return "direction must be forward, back, left or right" end
		local dur, t0 = math.clamp(tonumber(a.seconds) or 1, 0.1, 6), os.clock()
		while os.clock() - t0 < dur and not cfg.abort do h:Move(v, true) task.wait() end
		h:Move(Vector3.zero, true)
		return "Walked " .. d .. " for " .. dur .. "s"
	end)
	tool("walk_to", "Walk to a world position. Needs the user's permission.", {x = {type = "number"}, y = {type = "number"}, z = {type = "number"}}, {"x", "y", "z"}, function(a)
		local no = needTouch()
		if no then return no end
		local h = human()
		if not h then return "no character" end
		local done = false
		local c = h.MoveToFinished:Connect(function() done = true end)
		h:MoveTo(Vector3.new(tonumber(a.x) or 0, tonumber(a.y) or 0, tonumber(a.z) or 0))
		local t0 = os.clock()
		while not done and os.clock() - t0 < 8 and not cfg.abort do task.wait(0.1) end
		c:Disconnect()
		return done and "Arrived" or "Still walking (stopped waiting after 8s)"
	end)
	tool("jump", "Jump once. Needs the user's permission.", nil, nil, function()
		local no = needTouch()
		if no then return no end
		local h = human()
		if not h then return "no character" end
		h.Jump = true
		return "Jumped"
	end)
	tool("wait", "Wait a moment (up to 5 seconds), for example until the opponent has moved.", {seconds = {type = "number"}}, {"seconds"}, function(a)
		task.wait(math.clamp(tonumber(a.seconds) or 1, 0.1, 5))
		return "Waited"
	end)

	-- BRAIN: notes Claude keeps across chats and sessions (sent with every request)
	local BRAIN_FILE = "BONA_Brain.json"
	local brain = {}
	pcall(function()
		if readfile and isfile and isfile(BRAIN_FILE) then
			local d = HttpService:JSONDecode(readfile(BRAIN_FILE))
			if type(d) == "table" then
				for _, n in ipairs(d) do if type(n) == "string" then brain[#brain + 1] = n end end
			end
		end
	end)
	local renderBrain
	local function brainSave()
		if writefile then pcall(writefile, BRAIN_FILE, HttpService:JSONEncode(brain)) end
		if renderBrain then renderBrain() end
	end
	local function brainAdd(n)
		for _, x in ipairs(brain) do if x:lower() == n:lower() then return end end
		table.insert(brain, n)
		while #brain > 60 do table.remove(brain, 1) end
		brainSave()
	end
	local function brainSystem(base)
		if #brain == 0 then return base end
		return base .. "\n\nYour brain (things you remember from before):\n- " .. table.concat(brain, "\n- ")
	end
	tool("remember", "Save a short useful fact to your brain so you remember it in future chats (the user's name, preferences, game rules, lessons from a game).",
		{note = {type = "string"}}, {"note"}, function(a)
		local n = tostring(a.note or ""):match("^%s*(.-)%s*$"):sub(1, 300)
		if n == "" then return "empty note" end
		brainAdd(n)
		return "Remembered"
	end)
	tool("forget", "Remove saved notes that contain this text.", {contains = {type = "string"}}, {"contains"}, function(a)
		local q, removed = tostring(a.contains or ""):lower(), 0
		for i = #brain, 1, -1 do
			if q ~= "" and brain[i]:lower():find(q, 1, true) then table.remove(brain, i) removed += 1 end
		end
		brainSave()
		return "Forgot " .. removed .. " note(s)"
	end)

	-- keep screenshots only in the newest message so requests stay small
	local function stripImages(messages)
		local function clean(blocks)
			for i, b in ipairs(blocks) do
				if type(b) == "table" then
					if b.type == "image" then blocks[i] = {type = "text", text = "[earlier screenshot removed]"}
					elseif b.type == "tool_result" and type(b.content) == "table" then clean(b.content) end
				end
			end
		end
		for i = 1, #messages - 1 do
			if type(messages[i].content) == "table" then clean(messages[i].content) end
		end
	end

	local function runTool(name, input)
		for _, t in ipairs(TOOLS) do
			if t.def.name == name then
				local ok1, res, img = pcall(t.run, type(input) == "table" and input or {})
				if not ok1 then return "Tool error: " .. tostring(res) end
				if img and cfg.provider ~= "free" then
					return {{type = "image", source = {type = "base64", media_type = "image/png", data = img}}, {type = "text", text = tostring(res)}}
				end
				return tostring(res)
			end
		end
		return "Unknown tool"
	end

	-- Only attach the tool catalogue when the user appears to request a hub/game action.
	-- Ordinary chat (for example "hello") therefore sends a much smaller request.
	local function wantsHubAction(text)
		text = tostring(text or ""):lower()
		local words = {
			"walk speed", "walkspeed", "speed", "jump power", "jumppower", "gravity",
			"teleport", "fly", "noclip", "esp", "player info", "game info",
			"get info", "health", "position", "coordinates"
		}
		for _, word in ipairs(words) do
			if text:find(word, 1, true) then return true end
		end
		return false
	end

	-- one question to Claude (loops while Claude keeps calling tools)
	local function ask(system, messages, useTools, maxTokens)
		local base = #messages
		local toolDefs
		if useTools then
			toolDefs = {}
			for _, t in ipairs(TOOLS) do toolDefs[#toolDefs + 1] = t.def end
		end
		for _ = 1, (useTools and (cfg.allowTouch and 10 or 4) or 1) do
			if cfg.abort then
				for i = #messages, base + 1, -1 do table.remove(messages, i) end
				return nil, "Stopped by you"
			end
			stripImages(messages)
			local body = {model = currentModel(), max_tokens = maxTokens or 1500, system = brainSystem(system), messages = messages}
			if toolDefs then body.tools = toolDefs end
			if cfg.thinkHard and cfg.provider ~= "free" then
				local budget = cfg.autoRunning and 2048 or 1024
				body.thinking = {type = "enabled", budget_tokens = budget}
				body.max_tokens = math.max(body.max_tokens, budget + 800)
			end
			local data, err = api(body)
			if not data then
				for i = #messages, base + 1, -1 do table.remove(messages, i) end
				return nil, err
			end
			local content = data.content or {}
			for _, b in ipairs(content) do
				if b.type == "tool_use" and (type(b.input) ~= "table" or next(b.input) == nil) then b.input = {ok = true} end
			end
			table.insert(messages, {role = "assistant", content = content})
			if data.stop_reason == "tool_use" then
				local results = {}
				for _, b in ipairs(content) do
					if b.type == "tool_use" then
						results[#results + 1] = {type = "tool_result", tool_use_id = b.id, content = runTool(b.name, b.input)}
					end
				end
				table.insert(messages, {role = "user", content = results})
			else
				local parts = {}
				for _, b in ipairs(content) do
					if b.type == "text" then parts[#parts + 1] = b.text end
				end
				local text = table.concat(parts, "\n")
				if text == "" then text = "(no text answer)" end
				return text
			end
		end
		for i = #messages, base + 1, -1 do table.remove(messages, i) end
		return nil, "Stopped after 8 tool steps"
	end

	HubAPI.aiAsk, HubAPI.aiCfg = ask, cfg      -- the Teamer tab uses the same AI connection
	local SYSTEM_CHAT = "You are Claude, the AI assistant built into the BONA Roblox hub. Always answer in English, even if the user writes in another language. "
		.. "Be short and clear. You can control the player with the provided tools (info, speed, jump, gravity, teleport, fly, noclip, ESP). "
		.. "When the user asks for an action, use the matching tool instead of just describing it. Only use run_luau when the user explicitly asks you to run a script. "
		.. "When you show Luau code, put it in a fenced lua code block. "
		.. "If the user allowed it you also have get_screen, tap_screen, drag_screen, click_ui_button and press_key. To play a game such as chess: call get_screen first, work out the position, pick one good move, "
		.. "tap the start square and then the target square (or drag the piece), then call get_screen again to check the move happened. Say what you are doing in one short sentence. "
		.. "Never tap purchase, Robux, subscription or payment buttons. If the user says stop, stop immediately. "
		.. "Use the remember tool to save short useful facts (the user's name, preferences, game rules, lessons from a game) so you remember them next time."
	local SYSTEM_CODE = "You are Claude Code inside the BONA hub for Roblox executors. Always reply in English. "
		.. "When asked to write a script, reply with ONE fenced lua code block that contains the complete Luau script and nothing else. "
		.. "When asked to change or fix a script, reply with ONE fenced lua code block that contains the complete updated script. "
		.. "All code comments must be in English. When asked to explain a script, reply in short plain English without code blocks."

	---------------------------------------------------------------- CLAUDE AI (chat)
	local chatCard = listCard(pAI, "Claude AI  -  chat")
	local log = new("ScrollingFrame", {Size = UDim2.new(1, 0, 0, 190), BackgroundColor3 = INK, BackgroundTransparency = 0.35, BorderSizePixel = 0,
		ScrollBarThickness = 3, ScrollBarImageColor3 = BLUE, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y}, chatCard)
	corner(log, 10); stroke(log, 0.7, BLUE)
	new("UIPadding", {PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 8)}, log)
	new("UIListLayout", {Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder}, log)
	local order = 0
	local function addBubble(role, text)
		order += 1
		local mine = (role == "user")
		local f = new("Frame", {LayoutOrder = order, Size = UDim2.new(0.9, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
			AnchorPoint = Vector2.new(mine and 1 or 0, 0), Position = UDim2.new(mine and 1 or 0, 0, 0, 0),
			BackgroundColor3 = mine and BLUE2 or WHITE, BackgroundTransparency = mine and 0.45 or 0.92, BorderSizePixel = 0}, log)
		corner(f, 10)
		new("UIPadding", {PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6), PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10)}, f)
		local t = new("TextBox", {Size = UDim2.new(1, 0, 0, 14), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
			Font = Enum.Font.Gotham, TextSize = 12, TextColor3 = WHITE, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top, TextEditable = false, ClearTextOnFocus = false, MultiLine = true, Text = text}, f)
		task.spawn(function()
			task.wait()
			log.CanvasPosition = Vector2.new(0, 1e6)
		end)
		return t
	end

	local chat, busy, lastAnswer = {}, false, ""
	local histAdd, autoCommand, newChatHook
	local chatBox = box(chatCard, "Ask Claude anything, or tell it what to do in the game", "")
	local function sendChat()
		local text = chatBox.Text:match("^%s*(.-)%s*$")
		if text == "" or busy then return end
		if text:sub(1, 1) == "/" and autoCommand and autoCommand(text) then chatBox.Text = "" return end
		if cfg.autoRunning then
			addBubble("assistant", "Auto play is running. Type /auto stop or press STOP first.")
			chatBox.Text = ""
			return
		end
		chatBox.Text = ""
		busy = true
		addBubble("user", text)
		local thinking = addBubble("assistant", "Thinking...")
		local needsTools = wantsHubAction(text) or cfg.allowTouch or cfg.shareScreen
		cfg.abort = false
		task.spawn(function()
			local userContent = text
			if cfg.shareScreen then
				thinking.Text = "Looking at your screen..."
				local snap = snapshotText()
				local b64
				if cfg.provider ~= "free" then b64 = screenshotB64() end
				if b64 then
					userContent = {{type = "image", source = {type = "base64", media_type = "image/png", data = b64}},
						{type = "text", text = text .. "\n\n[Screen snapshot]\n" .. snap}}
				else
					userContent = text .. "\n\n[Screen snapshot]\n" .. snap
				end
				thinking.Text = "Thinking..."
			end
			table.insert(chat, {role = "user", content = userContent})
			-- Keep only the latest 8 messages so old chat history does not inflate every request.
			while #chat > 8 do table.remove(chat, 1) end
			while chat[1] and chat[1].role ~= "user" do table.remove(chat, 1) end
			local answer, err = ask(SYSTEM_CHAT, chat, needsTools, cfg.allowTouch and 1200 or 700)
			busy = false
			if answer then
				thinking.Text = answer
				if histAdd then histAdd("user", text) histAdd("assistant", answer) end
				lastAnswer = answer
			else
				table.remove(chat)
				thinking.Text = "Error: " .. tostring(err)
				thinking.TextColor3 = REDC
				toast(false, "Not work")
			end
		end)
	end
	chatBox.FocusLost:Connect(function(enter) if enter then sendChat() end end)
	rowOf(chatCard, {
		{"Send", sendChat, accent = true},
		{"New chat", function()
			chat = {}
			for _, c in ipairs(log:GetChildren()) do if c:IsA("Frame") then c:Destroy() end end
			lastAnswer = ""
			if newChatHook then newChatHook() end
		end},
		{"Copy answer", function()
			local fn = setclipboard or toclipboard or set_clipboard
			if fn and lastAnswer ~= "" then pcall(fn, lastAnswer) toast(true, "Copied") end
		end},
	})

	-- screen sharing + touch controls (both are OFF every time the script starts)
	local shareT = toggle(chatCard, "Share my screen with Claude", function(v) cfg.shareScreen = v end)
	local touchT = toggle(chatCard, "Touch allowed  (Claude may tap my screen)", function(v)
		cfg.allowTouch = v
		if v then cfg.abort = false end
	end)
	rowOf(chatCard, {
		{"Look at my screen", function()
			if busy then return end
			local prev = cfg.shareScreen
			cfg.shareScreen = true
			chatBox.Text = "What do you see on my screen? Describe it briefly."
			sendChat()
			cfg.shareScreen = prev
		end, accent = true},
		{"STOP Claude", function()
			cfg.abort = true
			cfg.allowTouch = false
			cfg.shareScreen = false
			touchT(false, true)
			shareT(false, true)
			toast(false, "Stopped")
		end},
	})
	note(chatCard, "Chess: open the game, turn on both switches, then say: Play chess for me, I am white. Claude looks at the screen, taps the start square and then the target square, and checks the result. STOP turns touch and sharing off at once.")

	---------------------------------------------------------------- AUTO PLAY  (/auto play [time] [goal], time 0 = forever)
	local SYSTEM_AUTO = "You are Claude auto-playing a Roblox game for the user. Always write in English. Each turn you get the current screen and your goal. "
		.. "Decide the next best actions and do them with the tools (walk, walk_to, jump, tap_screen, drag_screen, click_ui_button, press_key, wait). Think carefully, then act quickly: use 1 to 4 tool calls per turn, "
		.. "and finish the turn with ONE short sentence about what you did and what you plan next. For chess, make exactly one legal move on your turn and use wait when it is the opponent's turn. "
		.. "Use the remember tool for useful lessons. Never tap purchase, Robux, subscription or payment buttons. Never run scripts."
	local autoInfo = note(chatCard, "Auto play is off")
	local function setAutoInfo(msg, color)
		autoInfo.Text = msg
		autoInfo.TextColor3 = color or MUTED
	end
	local function parseTime(s)
		s = tostring(s):lower():gsub("%s+", "")
		local num, unit = s:match("^(%d+%.?%d*)([smh]?)")
		return (tonumber(num) or 0) * ((unit == "h" and 3600) or (unit == "m" and 60) or 1)
	end
	local function startAuto(seconds, goal)
		if cfg.autoRunning then setAutoInfo("Auto play is already running. Type /auto stop or press STOP.", REDC) return end
		local free = (cfg.provider == "free")
		if (free and cfg.freeKey == "") or (not free and cfg.key == "") then setAutoInfo("Add your API key first", REDC) return end
		cfg.abort = false
		cfg.autoRunning = true
		shareT(true)
		touchT(true)
		local endAt = (seconds > 0) and (os.clock() + seconds) or math.huge
		task.spawn(function()
			local step, fails, prev = 0, 0, "nothing yet"
			while cfg.autoRunning and not cfg.abort and os.clock() < endAt do
				step += 1
				local text = string.format("Goal: %s\nStep %d. What you did in the previous step: %s\n[Screen]\n%s", goal, step, prev, snapshotText())
				local content = text
				if not free then
					local b64 = screenshotB64()
					if b64 then
						content = {{type = "image", source = {type = "base64", media_type = "image/png", data = b64}}, {type = "text", text = text}}
					end
				end
				local left = (seconds > 0) and (math.max(0, math.floor(endAt - os.clock())) .. "s left") or "forever"
				setAutoInfo("Auto play: step " .. step .. "  |  " .. left .. "  |  thinking...", GREENC)
				local answer, err = ask(SYSTEM_AUTO, {{role = "user", content = content}}, true, 700)
				if answer then
					fails, prev = 0, answer:sub(1, 160)
					setAutoInfo("Step " .. step .. " (" .. left .. "): " .. prev, GREENC)
				else
					if err == "Stopped by you" then break end
					fails += 1
					setAutoInfo("Step " .. step .. " failed: " .. tostring(err), REDC)
					if fails >= 3 then break end
					task.wait(1.5)
				end
				task.wait(0.1)
			end
			local why = cfg.abort and "stopped" or ((os.clock() >= endAt) and "time is up" or "ended")
			cfg.autoRunning = false
			touchT(false, true)
			shareT(false, true)
			cfg.allowTouch, cfg.shareScreen = false, false
			setAutoInfo("Auto play " .. why .. " after " .. step .. " step(s). Touch and screen sharing are off again.")
		end)
	end
	autoCommand = function(text)
		local low = text:lower()
		if low:match("^/auto%s*stop") then
			cfg.abort = true
			setAutoInfo("Stopping auto play...")
			return true
		end
		if not low:match("^/auto%s*play") then return false end
		local rest = text:gsub("^/%a+%s*%a+", ""):match("^%s*(.-)%s*$")
		local num, goal = rest:match("^(%d+[%.%d]*%s*[smhSMH]?)%s*(.*)$")
		local seconds = 0
		if num then seconds = parseTime(num) else goal = rest end
		if goal == nil or goal == "" then goal = "Play this game as well as you can. If you see a chess board, play chess." end
		startAuto(seconds, goal)
		return true
	end
	local autoBox = box(chatCard, "Auto play time: 0 = forever, or 30s, 5m, 1h", "0")
	rowOf(chatCard, {
		{"Auto Play", function()
			local goal = chatBox.Text:match("^%s*(.-)%s*$")
			chatBox.Text = ""
			if goal == "" then goal = "Play this game as well as you can. If you see a chess board, play chess." end
			startAuto(parseTime(autoBox.Text), goal)
		end, accent = true},
	})
	note(chatCard, "You can also type: /auto play 0 chess  (0 = forever)  or  /auto play 5m  and  /auto stop. Claude walks, jumps and taps by itself until the time is up or you press STOP.")

	---------------------------------------------------------------- BRAIN (thinking + memory)
	local brainCard = listCard(pAI, "Brain  -  thinking and memory")
	toggle(brainCard, "Think hard  (Claude reasons before it answers)", function(v) cfg.thinkHard = v end, true)
	note(brainCard, "Claude saves useful facts here by itself, and you can add your own. They are sent with every request, so it remembers across chats and sessions.")
	local brainList = new("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1}, brainCard)
	new("UIListLayout", {Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder}, brainList)
	local noteBox = box(brainCard, "Add something for Claude to remember", "")
	rowOf(brainCard, {
		{"Add to memory", function()
			local n = noteBox.Text:match("^%s*(.-)%s*$")
			if n ~= "" then brainAdd(n:sub(1, 300)) noteBox.Text = "" end
		end, accent = true},
		{"Forget all", function() brain = {} brainSave() end},
	})
	renderBrain = function()
		for _, c in ipairs(brainList:GetChildren()) do if c:IsA("Frame") then c:Destroy() end end
		for i, n in ipairs(brain) do
			local r = new("Frame", {LayoutOrder = i, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = WHITE,
				BackgroundTransparency = 0.93, BorderSizePixel = 0}, brainList)
			corner(r, 8)
			new("UIPadding", {PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, 5), PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 40)}, r)
			new("TextLabel", {Size = UDim2.new(1, 0, 0, 14), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Font = Enum.Font.Gotham,
				TextSize = 11, TextColor3 = WHITE, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Text = n}, r)
			local d = new("TextButton", {Text = "Del", Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = WHITE, BackgroundColor3 = Color3.fromRGB(190, 60, 80),
				BackgroundTransparency = 0.25, AutoButtonColor = false, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 34, 0.5, 0), Size = UDim2.new(0, 34, 0, 22)}, r)
			corner(d, 6)
			d.Activated:Connect(function() table.remove(brain, i) brainSave() end)
		end
	end
	renderBrain()

	---------------------------------------------------------------- CHAT HISTORY (saved on this device)
	local HIST_FILE = "BONA_ChatHistory.json"
	local history = {}
	pcall(function()
		if readfile and isfile and isfile(HIST_FILE) then
			local d = HttpService:JSONDecode(readfile(HIST_FILE))
			if type(d) == "table" then
				for _, h in ipairs(d) do
					if type(h) == "table" and type(h.items) == "table" then history[#history + 1] = h end
				end
			end
		end
	end)
	local current = {id = tostring(os.time()), items = {}}
	local histCard = listCard(pAI, "Chat history")
	local histList = new("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1}, histCard)
	new("UIListLayout", {Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder}, histList)
	local renderHist
	local function histSave()
		if writefile then pcall(writefile, HIST_FILE, HttpService:JSONEncode(history)) end
	end
	local function histStore()
		if #current.items == 0 then return end
		local title = tostring(current.items[1].text):gsub("%s+", " "):sub(1, 30)
		for _, h in ipairs(history) do
			if h.id == current.id then h.items, h.title = current.items, title return end
		end
		table.insert(history, 1, {id = current.id, title = title, time = os.time(), items = current.items})
		while #history > 25 do table.remove(history) end
	end
	histAdd = function(role, text)
		table.insert(current.items, {role = role, text = tostring(text):sub(1, 1500)})
		while #current.items > 60 do table.remove(current.items, 1) end
		histStore()
		histSave()
		renderHist()
	end
	newChatHook = function()
		current = {id = tostring(os.time()) .. tostring(math.random(100, 999)), items = {}}
		renderHist()
	end
	renderHist = function()
		for _, c in ipairs(histList:GetChildren()) do if c:IsA("Frame") then c:Destroy() end end
		if #history == 0 then
			local e = new("Frame", {LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1}, histList)
			txt(e, "No saved chats yet", UDim2.new(0, 4, 0, 0), UDim2.new(1, -8, 1, 0), {color = MUTED, size = 11})
		end
		for i, h in ipairs(history) do
			local r = new("Frame", {LayoutOrder = i, Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = WHITE, BackgroundTransparency = 0.93, BorderSizePixel = 0}, histList)
			corner(r, 8)
			txt(r, (h.title ~= "" and h.title or "Chat") .. "   " .. os.date("%d %b %H:%M", h.time or 0), UDim2.new(0, 10, 0, 0), UDim2.new(1, -112, 1, 0), {size = 11})
			local function mini(text, x, color, cb)
				local b = new("TextButton", {Text = text, Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = WHITE, BackgroundColor3 = color, BackgroundTransparency = 0.25,
					AutoButtonColor = false, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, x, 0.5, 0), Size = UDim2.new(0, 46, 0, 24)}, r)
				corner(b, 8)
				b.Activated:Connect(cb)
			end
			mini("Del", -6, Color3.fromRGB(190, 60, 80), function()
				if current.id == h.id then current = {id = tostring(os.time()) .. tostring(math.random(100, 999)), items = {}} end
				table.remove(history, i)
				histSave()
				renderHist()
			end)
			mini("Open", -58, BLUE2, function()
				if busy then return end
				for _, c in ipairs(log:GetChildren()) do if c:IsA("Frame") then c:Destroy() end end
				chat = {}
				local items = {}
				for _, it in ipairs(h.items) do
					items[#items + 1] = {role = it.role, text = it.text}
					addBubble(it.role, it.text)
				end
				for k = math.max(1, #items - 7), #items do chat[#chat + 1] = {role = items[k].role, content = items[k].text} end
				while chat[1] and chat[1].role ~= "user" do table.remove(chat, 1) end
				current = {id = h.id, items = items}
				lastAnswer = (items[#items] and items[#items].text) or ""
				setMode("CHAT")
			end)
		end
	end
	renderHist()

	---------------------------------------------------------------- CLAUDE CODE (write / change / fix / explain, uses the Executor editor)
	local codeCard = listCard(pAI, "Claude Code  -  write and change scripts")
	note(codeCard, "Write: describe the script you want. Change / Fix / Explain use the script that is in the Executor editor.")
	local instrBox = box(codeCard, "What should the script do? Or what should change?", "")
	local outScroll = new("ScrollingFrame", {Size = UDim2.new(1, 0, 0, 150), BackgroundColor3 = INK, BackgroundTransparency = 0.35, BorderSizePixel = 0,
		ScrollBarThickness = 3, ScrollBarImageColor3 = BLUE, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.XY,
		ScrollingDirection = Enum.ScrollingDirection.XY}, codeCard)
	corner(outScroll, 10); stroke(outScroll, 0.7, BLUE)
	new("UIPadding", {PaddingTop = UDim.new(0, 6), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), PaddingBottom = UDim.new(0, 6)}, outScroll)
	local outBox = new("TextBox", {Size = UDim2.new(0, 260, 0, 130), AutomaticSize = Enum.AutomaticSize.XY, BackgroundTransparency = 1,
		Font = Enum.Font.Code, TextSize = 12, TextColor3 = Color3.fromRGB(235, 240, 255), MultiLine = true, TextEditable = false, ClearTextOnFocus = false,
		TextWrapped = false, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
		Text = "-- Claude's answer appears here"}, outScroll)
	local codeStatus = note(codeCard, "Ready")
	local lastCode = ""

	local function extractCode(text)
		return text:match("```[%w]*\n(.-)```") or text
	end
	local function runCodeJob(kind)
		if busy then return end
		local instr = instrBox.Text:match("^%s*(.-)%s*$")
		local current = ExecHub.getCode and ExecHub.getCode() or ""
		local prompt
		if kind == "write" then
			if instr == "" then codeStatus.Text = "Describe the script first" codeStatus.TextColor3 = REDC return end
			prompt = instr
		elseif current:gsub("%s", "") == "" then
			codeStatus.Text = "The Executor editor is empty. Paste or write a script there first."
			codeStatus.TextColor3 = REDC
			return
		elseif kind == "change" then
			if instr == "" then codeStatus.Text = "Say what should change" codeStatus.TextColor3 = REDC return end
			prompt = "Here is my current script:\n```lua\n" .. current .. "\n```\nChange it like this: " .. instr .. "\nReturn the complete updated script."
		elseif kind == "fix" then
			prompt = "Find and fix the errors in this script:\n```lua\n" .. current .. "\n```\n" .. (instr ~= "" and ("Extra info: " .. instr .. "\n") or "")
				.. "Return the complete fixed script. Put a short English comment above each fix."
		else
			prompt = "Explain what this script does:\n```lua\n" .. current .. "\n```"
		end
		busy = true
		codeStatus.Text = "Claude is working..."
		codeStatus.TextColor3 = MUTED
		task.spawn(function()
			local answer, err = ask(SYSTEM_CODE, {{role = "user", content = prompt}}, false, 4096)
			busy = false
			if not answer then
				codeStatus.Text = "Error: " .. tostring(err)
				codeStatus.TextColor3 = REDC
				toast(false, "Not work")
				return
			end
			if kind == "explain" then
				lastCode = ""
				outBox.Text = answer
			else
				lastCode = extractCode(answer)
				outBox.Text = lastCode
			end
			codeStatus.Text = "Done"
			codeStatus.TextColor3 = GREENC
			toast(true, "Successfully")
		end)
	end
	rowOf(codeCard, {
		{"Write script", function() runCodeJob("write") end, accent = true},
		{"Change editor code", function() runCodeJob("change") end},
	})
	rowOf(codeCard, {
		{"Fix editor code", function() runCodeJob("fix") end},
		{"Explain editor code", function() runCodeJob("explain") end},
	})
	rowOf(codeCard, {
		{"Put in editor", function()
			if lastCode == "" then codeStatus.Text = "No code to insert yet" codeStatus.TextColor3 = REDC return end
			if ExecHub.setCode then ExecHub.setCode(lastCode) ExecHub.show() end
		end, accent = true},
		{"Run", function()
			if lastCode == "" then codeStatus.Text = "No code to run yet" codeStatus.TextColor3 = REDC return end
			if ExecHub.run then task.spawn(ExecHub.run, lastCode) end
		end},
		{"Copy", function()
			local fn = setclipboard or toclipboard or set_clipboard
			if fn and lastCode ~= "" then pcall(fn, lastCode) toast(true, "Copied") end
		end},
	})

	setMode = function(m)
		chatCard.Visible = (m == "CHAT")
		histCard.Visible = (m == "CHAT")
		codeCard.Visible = (m == "CODE")
		for key, b in pairs(modeBtns) do b.BackgroundColor3 = (key == m) and BLUE2 or INK end
	end
	setMode("CHAT")
end
do
	local ok, err = pcall(BONA_initAI)
	if not ok then warn("[BONA] AI failed to load: " .. tostring(err)) end
end

local function BONA_initSummon()
	local Debris = game:GetService("Debris")
	local HttpService = game:GetService("HttpService")
	local ContextActionService = game:GetService("ContextActionService")
	local GREENC, REDC = Color3.fromRGB(120, 230, 165), Color3.fromRGB(255, 120, 130)
	local V, CF, ANG, rad = Vector3.new, CFrame.new, CFrame.Angles, math.rad
	local C = {
		wood = Color3.fromRGB(112, 72, 42), dark = Color3.fromRGB(66, 41, 25), deck = Color3.fromRGB(154, 108, 64),
		sail = Color3.fromRGB(236, 226, 200), red = Color3.fromRGB(140, 28, 28), iron = Color3.fromRGB(44, 44, 52),
		gold = Color3.fromRGB(235, 190, 70), black = Color3.fromRGB(14, 14, 16),
	}
	local WOOD, FABRIC, METAL, NEON = Enum.Material.Wood, Enum.Material.Fabric, Enum.Material.Metal, Enum.Material.Neon

	local rec = nil                     -- the ship that is out right now
	local lastSummon = -100
	local hold = {Throttle = 0, Steer = 0, Rise = 0, Aux = 0}
	local keyRise, keyAux = 0, 0
	local captain, helmWeld = false, nil
	local statusLabels = {}
	local function setStatus(id, text, color)
		local l = statusLabels[id]
		if l then l.Text, l.TextColor3 = text, color or MUTED end
	end
	local function toast(ok, msg) if PopupHub.show then PopupHub.show(ok, msg) end end
	local function humanoid() local c = lp.Character return c and c:FindFirstChildOfClass("Humanoid") end
	local function rootPart() local c = lp.Character return c and c:FindFirstChild("HumanoidRootPart") end

	---------------------------------------------------------------- PIRATE SHIP MODEL (forward = -Z)
	local function buildShip()
		local model = Instance.new("Model")
		model.Name = "BONA_PirateShip"
		local keel = Instance.new("Part")
		keel.Name, keel.Size, keel.CFrame, keel.Color, keel.Material = "Keel", V(7, 2, 58), CF(0, 0, 0), C.dark, WOOD
		keel.TopSurface, keel.BottomSurface, keel.Anchored = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth, false
		keel.Parent = model
		model.PrimaryPart = keel

		-- opts: collide=false (decoration), cyl=true (cylinder, axis X), grip=true (high friction deck)
		local function part(name, size, cf, color, material, opts)
			opts = opts or {}
			local p = Instance.new("Part")
			p.Name, p.Size, p.CFrame, p.Color, p.Material = name, size, cf, color, material or WOOD
			p.Anchored = false
			p.CanCollide = opts.collide ~= false
			p.Massless = opts.collide == false
			p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
			if opts.cyl then p.Shape = Enum.PartType.Cylinder end
			if opts.grip then p.CustomPhysicalProperties = PhysicalProperties.new(0.7, 2, 0, 100, 1) end
			local w = Instance.new("WeldConstraint")
			w.Part0, w.Part1 = keel, p
			w.Parent = p
			p.Parent = model
			return p
		end

		-- hull
		part("HullBottom", V(13, 1.2, 52), CF(0, 0.7, 1), C.wood)
		for _, s in ipairs({-1, 1}) do
			part("HullLower", V(1.2, 5, 52), CF(s * 7.4, 3.3, 1) * ANG(0, 0, -s * rad(16)), C.wood)
			part("HullUpper", V(1.2, 4.5, 58), CF(s * 9.9, 7.6, 1) * ANG(0, 0, -s * rad(6)), C.wood)
			part("HullStripe", V(1.4, 0.7, 58.5), CF(s * 10.1, 9.4, 1) * ANG(0, 0, -s * rad(6)), C.red)
			part("Bow", V(1.4, 8.5, 20), CF(s * 4.9, 5.2, -23) * ANG(0, s * rad(30.7), 0), C.wood)
		end
		part("Stern", V(20, 10, 1.4), CF(0, 5.3, 30), C.wood)
		part("SternWindow", V(12, 3, 0.3), CF(0, 6.3, 30.8), C.gold, METAL, {collide = false})

		-- walkable decks
		part("Deck", V(15.4, 1, 41), CF(0, 4, 5.5), C.deck, WOOD, {grip = true})
		part("BowFloor", V(11, 1, 9), CF(0, 4, -19.5), C.deck, WOOD, {grip = true})
		part("Quarterdeck", V(17.4, 1, 14), CF(0, 8, 21.5), C.deck, WOOD, {grip = true})
		part("QuarterdeckWall", V(17.4, 4, 1), CF(0, 6, 14.5), C.wood)
		part("Forecastle", V(9, 1, 9), CF(0, 7.5, -19), C.deck, WOOD, {grip = true})
		part("ForecastleWall", V(9, 3, 1), CF(0, 5.5, -14.5), C.wood)
		for _, s in ipairs({-1, 1}) do
			part("QuarterdeckRamp", V(5, 0.8, 9.8), CF(s * 5.6, 6.5, 10) * ANG(-rad(24), 0, 0), C.deck, WOOD, {grip = true})
			part("ForecastleRamp", V(4, 0.8, 8.3), CF(s * 3.2, 6, -10.8) * ANG(rad(24), 0, 0), C.deck, WOOD, {grip = true})
		end

		-- railings
		for _, s in ipairs({-1, 1}) do
			part("Rail", V(0.4, 0.4, 28), CF(s * 8.9, 10.4, 3), C.dark)
			for z = -10, 16, 5 do part("RailPost", V(0.4, 2.3, 0.4), CF(s * 8.9, 9.2, z), C.dark, WOOD, {collide = false}) end
			part("QuarterdeckRail", V(0.4, 0.4, 13), CF(s * 8.5, 10.4, 21.5), C.dark)
		end
		part("SternRail", V(17.4, 0.4, 0.4), CF(0, 10.4, 28.6), C.dark)

		-- masts, yards, sails
		local function mast(name, z, h)
			part(name, V(h, 1.3, 1.3), CF(0, 4.5 + h / 2, z) * ANG(0, 0, math.pi / 2), C.dark, WOOD, {cyl = true})
		end
		mast("MainMast", 2, 42)
		mast("ForeMast", -12, 34)
		mast("MizzenMast", 19, 28)
		local function rig(prefix, z, levels)
			for i, L in ipairs(levels) do
				part(prefix .. "Yard" .. i, V(L[2] + 3, 0.7, 0.7), CF(0, L[1], z), C.dark, WOOD, {cyl = true, collide = false})
				part(prefix .. "Sail" .. i, V(L[2], L[3], 0.3), CF(0, L[1] - L[3] / 2 - 0.2, z - 0.9), C.sail, FABRIC, {collide = false})
			end
		end
		rig("Main", 2, {{44, 12, 7}, {36, 20, 10}, {25, 24, 11}})
		rig("Fore", -12, {{36, 10, 6}, {28, 18, 9}, {18.5, 21, 10}})
		rig("Mizzen", 19, {{31, 14, 8}, {21, 18, 9}})
		part("CrowsNest", V(4.5, 0.5, 4.5), CF(0, 34, 2), C.dark, WOOD, {collide = false})
		part("Bowsprit", V(16, 0.9, 0.9), CF(0, 8, -33) * ANG(rad(18), 0, 0) * ANG(0, math.pi / 2, 0), C.dark, WOOD, {cyl = true, collide = false})
		part("Jib", V(0.3, 10, 12), CF(0, 13, -27.5) * ANG(rad(-35), 0, 0), C.sail, FABRIC, {collide = false})

		local flag = part("Flag", V(0.2, 5, 7.5), CF(0, 44, 5.75), C.black, FABRIC, {collide = false})
		for _, face in ipairs({Enum.NormalId.Right, Enum.NormalId.Left}) do
			local sg = Instance.new("SurfaceGui")
			sg.Face, sg.SizingMode, sg.PixelsPerStud = face, Enum.SurfaceGuiSizingMode.PixelsPerStud, 30
			sg.Parent = flag
			local lbl = Instance.new("TextLabel")
			lbl.Size, lbl.BackgroundTransparency, lbl.Text, lbl.TextScaled = UDim2.fromScale(1, 1), 1, "☠", true
			lbl.TextColor3, lbl.Font = Color3.new(1, 1, 1), Enum.Font.GothamBold
			lbl.Parent = sg
		end

		-- steering wheel (turns when you steer)
		local stand = part("HelmStand", V(1.6, 3, 1.6), CF(0, 10, 17), C.dark)
		local hub = Instance.new("Part")
		hub.Name, hub.Size, hub.Color, hub.Material = "HelmHub", V(1.2, 1.2, 1), C.gold, METAL
		hub.CFrame = CF(0, 11.8, 16.4)
		hub.Anchored, hub.CanCollide, hub.Massless = false, false, true
		hub.Parent = model
		local hubWeld = Instance.new("Weld")
		hubWeld.Name, hubWeld.Part0, hubWeld.Part1 = "HelmWeld", stand, hub
		hubWeld.C0, hubWeld.C1 = stand.CFrame:ToObjectSpace(hub.CFrame), CFrame.new()
		hubWeld.Parent = hub
		local hubCF = hub.CFrame
		local function wheelPart(name, size, cf)
			local p = Instance.new("Part")
			p.Name, p.Size, p.CFrame, p.Color, p.Material = name, size, cf, C.dark, WOOD
			p.Anchored, p.CanCollide, p.Massless = false, false, true
			p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
			local w = Instance.new("WeldConstraint")
			w.Part0, w.Part1 = hub, p
			w.Parent = p
			p.Parent = model
		end
		for k = 0, 3 do wheelPart("Spoke" .. k, V(4.8, 0.3, 0.3), hubCF * ANG(0, 0, k * math.pi / 4)) end
		for k = 0, 15 do
			local a = k * math.pi / 8
			wheelPart("Rim" .. k, V(0.5, 0.5, 0.5), hubCF * CF(math.cos(a) * 2.4, math.sin(a) * 2.4, 0) * ANG(0, 0, a))
		end

		-- captain chair + passenger benches (plain parts, so the game never auto-sits you)
		part("CaptainChair", V(3, 0.6, 3), CF(0, 9, 21.5), C.red, FABRIC)
		part("CaptainBack", V(3, 3, 0.5), CF(0, 10.7, 23.2), C.red, FABRIC)
		for i, p in ipairs({{-5.5, 6}, {5.5, 6}, {-5.5, -6}, {5.5, -6}}) do
			part("PassengerSeat" .. i, V(3, 0.6, 3), CF(p[1], 4.9, p[2]), C.dark, WOOD, {collide = false})
			part("PassengerBack" .. i, V(3, 2.2, 0.4), CF(p[1], 6, p[2] + 1.6), C.dark, WOOD, {collide = false})
		end

		-- cannons + lanterns
		for _, s in ipairs({-1, 1}) do
			for i = 0, 2 do
				local z = -8 + i * 8
				part("CannonBase", V(2.2, 1.2, 3), CF(s * 8, 5.1, z), C.dark, WOOD, {collide = false})
				part("CannonBarrel", V(4.5, 1.1, 1.1), CF(s * 9.6, 5.9, z), C.iron, METAL, {cyl = true, collide = false})
			end
			local lamp = part("Lantern", V(0.8, 1, 0.8), CF(s * 8, 10.9, 28), Color3.fromRGB(255, 210, 120), NEON, {collide = false})
			local light = Instance.new("PointLight")
			light.Color, light.Range, light.Brightness = Color3.fromRGB(255, 200, 120), 16, 1.6
			light.Parent = lamp
		end

		-- sparks + glow while it flies in
		local sparks = Instance.new("ParticleEmitter")
		sparks.Name = "StormSparks"
		sparks.Rate, sparks.Lifetime, sparks.Speed = 70, NumberRange.new(0.8, 1.5), NumberRange.new(8, 18)
		sparks.SpreadAngle, sparks.EmissionDirection = Vector2.new(70, 70), Enum.NormalId.Back
		sparks.LightEmission, sparks.Size = 1, NumberSequence.new(1.6, 0)
		sparks.Color = ColorSequence.new(Color3.fromRGB(200, 130, 255), Color3.fromRGB(90, 50, 220))
		sparks.Transparency = NumberSequence.new(0, 1)
		sparks.Enabled = false
		sparks.Parent = keel
		local glow = Instance.new("PointLight")
		glow.Name = "StormLight"
		glow.Color, glow.Range, glow.Brightness, glow.Enabled = Color3.fromRGB(170, 100, 255), 70, 4, false
		glow.Parent = keel

		return model, {
			hover = 6,
			setFx = function(m, on)
				for _, d in ipairs(m:GetDescendants()) do
					if d.Name == "StormSparks" or d.Name == "StormLight" then d.Enabled = on end
				end
			end,
		}
	end

	---------------------------------------------------------------- FLIGHT CONTROLLER
	local ZERO = {throttle = 0, steer = 0, rise = 0}
	local MAX_FWD, MAX_BACK, ACCEL, DECEL, TURN, RISE = 75, 28, 38, 55, 0.85, 30
	local function activateShip(model)
		local primary = model.PrimaryPart
		local att = Instance.new("Attachment")
		att.Parent = primary
		local lv = Instance.new("LinearVelocity")
		lv.Attachment0, lv.RelativeTo, lv.MaxForce, lv.VectorVelocity = att, Enum.ActuatorRelativeTo.World, math.huge, Vector3.zero
		lv.Parent = primary
		local ao = Instance.new("AlignOrientation")
		ao.Mode, ao.Attachment0, ao.RigidityEnabled = Enum.OrientationAlignmentMode.OneAttachment, att, false
		ao.MaxTorque, ao.Responsiveness = math.huge, 18
		ao.CFrame = primary.CFrame.Rotation
		ao.Parent = primary
		local _, yaw = primary.CFrame:ToEulerAnglesYXZ()
		local ctrl = {speed = 0, vert = 0, yaw = yaw}
		local hub = model:FindFirstChild("HelmHub")
		local helm = hub and hub:FindFirstChild("HelmWeld")
		local helmC0 = helm and helm.C0
		function ctrl.Step(dt, input)
			input = input or ZERO
			ctrl.steerV = input.steer
			local target = input.throttle * (input.throttle >= 0 and MAX_FWD or MAX_BACK)
			local rate = ((math.abs(target) > math.abs(ctrl.speed)) and ACCEL or DECEL) * dt
			ctrl.speed += math.clamp(target - ctrl.speed, -rate, rate)
			ctrl.vert += math.clamp(input.rise * RISE - ctrl.vert, -45 * dt, 45 * dt)
			local sf = math.clamp(math.abs(ctrl.speed) / 22, 0.3, 1)
			ctrl.yaw -= input.steer * TURN * sf * dt * (ctrl.speed < -1 and -1 or 1)
			local rot = CFrame.Angles(0, ctrl.yaw, 0)
			ao.CFrame = rot * CFrame.Angles(ctrl.vert / RISE * 0.1, 0, -input.steer * 0.14 * sf)
			lv.VectorVelocity = rot.LookVector * ctrl.speed + Vector3.new(0, ctrl.vert, 0)
			if helm then helm.C0 = helmC0 * CFrame.Angles(0, 0, -input.steer * 1.6) end
		end
		function ctrl.Destroy() lv:Destroy() ao:Destroy() end
		return ctrl
	end

	---------------------------------------------------------------- SHARED PART HELPERS (dragon, car, motorcycle)
	local function axisX(pos, dir)            -- a CFrame whose X axis points along dir (cylinders / rods)
		dir = dir.Unit
		local up = (math.abs(dir.Y) < 0.95) and V(0, 1, 0) or V(0, 0, 1)
		local z = dir:Cross(up).Unit
		local y = z:Cross(dir).Unit
		return CFrame.fromMatrix(pos, dir, y, z)
	end
	local function rigFor(model)
		local R = {}
		function R.add(anchor, name, size, cf, color, mat, kind, extra)
			local p = Instance.new("Part")
			p.Name, p.Size, p.CFrame, p.Color, p.Material = name, size, cf, color, mat or Enum.Material.SmoothPlastic
			p.Anchored, p.CanCollide, p.Massless = false, false, true
			p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
			if kind == "ball" then
				local m = Instance.new("SpecialMesh")
				m.MeshType = Enum.MeshType.Sphere
				m.Parent = p
			elseif kind == "cyl" then
				p.Shape = Enum.PartType.Cylinder
			end
			if extra and extra.trans then p.Transparency = extra.trans end
			if anchor then
				local w = Instance.new("WeldConstraint")
				w.Part0, w.Part1 = anchor, p
				w.Parent = p
			end
			p.Parent = model
			return p
		end
		function R.rod(anchor, name, a, b, d, color, mat, extra)        -- cylinder from point a to point b
			local dir = b - a
			return R.add(anchor, name, V(dir.Magnitude, d, d), axisX((a + b) / 2, dir), color, mat, "cyl", extra)
		end
		function R.ball(anchor, name, size, cf, color, mat, extra)       -- ellipsoid
			return R.add(anchor, name, size, cf, color, mat, "ball", extra)
		end
		function R.hub(anchor, name, cf)                                  -- invisible joint you can animate through its Weld
			local p = R.add(nil, name, V(0.5, 0.5, 0.5), cf, Color3.new(1, 1, 1), nil, nil, {trans = 1})
			local w = Instance.new("Weld")
			w.Part0, w.Part1 = anchor, p
			w.C0, w.C1 = anchor.CFrame:ToObjectSpace(cf), CFrame.new()
			w.Parent = p
			return p, w
		end
		return R
	end
	local function addFx(part)               -- sparks + glow that are on while the vehicle flies in
		local sparks = Instance.new("ParticleEmitter")
		sparks.Name = "StormSparks"
		sparks.Rate, sparks.Lifetime, sparks.Speed = 70, NumberRange.new(0.8, 1.5), NumberRange.new(8, 18)
		sparks.SpreadAngle, sparks.EmissionDirection = Vector2.new(70, 70), Enum.NormalId.Back
		sparks.LightEmission, sparks.Size = 1, NumberSequence.new(1.6, 0)
		sparks.Color = ColorSequence.new(Color3.fromRGB(200, 130, 255), Color3.fromRGB(90, 50, 220))
		sparks.Transparency = NumberSequence.new(0, 1)
		sparks.Enabled = false
		sparks.Parent = part
		local glow = Instance.new("PointLight")
		glow.Name = "StormLight"
		glow.Color, glow.Range, glow.Brightness, glow.Enabled = Color3.fromRGB(170, 100, 255), 70, 4, false
		glow.Parent = part
	end
	local function setFxOn(m, on)
		for _, d in ipairs(m:GetDescendants()) do
			if d.Name == "StormSparks" or d.Name == "StormLight" then d.Enabled = on end
		end
	end
	local SLATE, PLASTIC = Enum.Material.Slate, Enum.Material.SmoothPlastic

	---------------------------------------------------------------- DRAGON  (Eastern dragon like the Blox Fruits one: long serpent body, glowing rings, mane, halo, small legs)
	local DR = {
		body = Color3.fromRGB(26, 74, 80), belly = Color3.fromRGB(46, 108, 106), dark = Color3.fromRGB(14, 44, 52),
		orange = Color3.fromRGB(255, 138, 36), gold = Color3.fromRGB(255, 200, 84), bone = Color3.fromRGB(240, 228, 200),
	}
	local function buildDragon()
		local model = Instance.new("Model")
		model.Name = "BONA_Dragon"
		local R = rigFor(model)
		local N, ROOT, STEP = 32, 6, 3.4            -- segments, index of the root segment (the saddle), length of one segment
		local function diam(i)
			if i <= 8 then return 5.6 + i * 0.32 end
			return math.max(1.1, 8.2 * (1 - (i - 8) / (N - 7)) ^ 0.9 + 0.8)
		end
		local function zOf(i) return (i - ROOT) * STEP end
		local segs, joints = {}, {}

		local function segment(i, parent)
			local d, z = diam(i), zOf(i)
			local seg = R.ball(nil, "Seg" .. i, V(d, d * 0.95, STEP * 1.4), CF(0, 0, z), DR.body, SLATE)
			if parent then
				local w = Instance.new("Weld")
				w.Part0, w.Part1 = parent, seg
				w.C0, w.C1 = parent.CFrame:ToObjectSpace(seg.CFrame), CFrame.new()
				w.Parent = seg
				joints[#joints + 1] = {weld = w, c0 = w.C0, i = i, k = math.abs(i - ROOT)}
			end
			segs[i] = seg
			R.ball(seg, "Belly", V(d * 0.72, d * 0.38, STEP * 1.3), CF(0, -d * 0.36, z), DR.belly, SLATE)
			if i ~= ROOT then
				local sp = d * 0.42 + 0.7
				R.add(seg, "Spike", V(0.45, sp, sp), CF(0, d * 0.5, z) * ANG(rad(45), 0, 0), DR.dark, SLATE)
				R.add(seg, "SpikeTip", V(0.3, sp * 0.45, sp * 0.45), CF(0, d * 0.5 + sp * 0.5, z) * ANG(rad(45), 0, 0), DR.orange, NEON)
			end
			if i % 3 == 0 then
				R.ball(seg, "Band", V(d * 1.12, d * 1.06, 0.5), CF(0, 0, z), DR.orange, NEON)      -- glowing ring around the body
			end
			return seg
		end
		local root = segment(ROOT, nil)
		model.PrimaryPart = root
		for i = ROOT - 1, 0, -1 do segment(i, segs[i + 1]) end
		for i = ROOT + 1, N do segment(i, segs[i - 1]) end

		-- head
		local H = segs[0]
		local hx = zOf(0) - 5
		R.ball(H, "Skull", V(7.2, 6.2, 8.6), CF(0, 0.5, hx), DR.body, SLATE)
		R.ball(H, "Snout", V(4.6, 3.8, 8), CF(0, -0.4, hx - 5.5), DR.body, SLATE)
		R.ball(H, "UpperLip", V(5, 1.2, 7), CF(0, -1.6, hx - 5.2), DR.belly, SLATE)
		R.ball(H, "Jaw", V(4, 1.6, 8), CF(0, -2.7, hx - 5) * ANG(rad(-7), 0, 0), DR.belly, SLATE)
		R.ball(H, "Beard", V(1.8, 3.4, 2.2), CF(0, -4.4, hx - 3.5), DR.orange, PLASTIC)
		for _, s in ipairs({-1, 1}) do
			for k = 0, 3 do
				R.add(H, "Tooth", V(0.4, 1.1, 0.4), CF(s * 1.5, -2, hx - 3.4 - k * 1.5), DR.bone, PLASTIC)
			end
			R.ball(H, "Nostril", V(0.8, 0.8, 0.8), CF(s * 0.9, 0.6, hx - 9.3), DR.dark, PLASTIC)
			local eye = R.ball(H, "Eye", V(1.5, 1.5, 1.5), CF(s * 2.9, 1.9, hx - 3), DR.gold, NEON)
			if s == 1 then
				local l = Instance.new("PointLight")
				l.Color, l.Range, l.Brightness = DR.orange, 14, 1.4
				l.Parent = eye
			end
			R.add(H, "Brow", V(2.8, 0.8, 3), CF(s * 2.7, 3.1, hx - 3) * ANG(0, 0, -s * rad(20)), DR.dark, SLATE)
			-- antlers
			local a0, a1, a2 = V(s * 1.8, 3.6, hx + 1.2), V(s * 3.4, 6.8, hx + 3.6), V(s * 4.8, 9, hx + 6.6)
			R.rod(H, "Horn1", a0, a1, 1.3, DR.gold, PLASTIC)
			R.rod(H, "Horn2", a1, a2, 0.95, DR.gold, PLASTIC)
			R.rod(H, "Horn3", a1, V(s * 7, 7.8, hx + 3), 0.65, DR.gold, PLASTIC)
			R.rod(H, "Horn4", V(s * 3.2, 0.6, hx + 1), V(s * 5.6, -0.6, hx + 3.2), 0.9, DR.gold, PLASTIC)
			-- long whiskers
			local pts = {V(s * 1.6, -0.2, hx - 6), V(s * 5, -1.4, hx - 3.6), V(s * 9, -4, hx + 1.6), V(s * 12, -8, hx + 9), V(s * 13, -13, hx + 18)}
			for k = 1, #pts - 1 do R.rod(H, "Whisker", pts[k], pts[k + 1], 0.38, DR.gold, PLASTIC) end
		end
		-- mane (orange spikes fanned around the back of the head)
		for k = 0, 8 do
			local a = rad(-80 + k * 20)
			local dir = V(math.sin(a), math.cos(a) * 0.85, 0.55).Unit
			local p0 = V(0, 0.6, hx + 3.5) + dir * 3.4
			local p1 = p0 + dir * (7.5 + (k % 2) * 2.2)
			R.rod(H, "Mane" .. k, p0, p1, 0.95, DR.orange, PLASTIC)
			R.ball(H, "ManeTip" .. k, V(1.2, 1.2, 1.2), CF(p1), DR.gold, NEON)
		end
		-- glowing halo ring around the head (turns slowly)
		local rc = V(0, 0.6, hx + 1)
		local ringHub, ringWeld = R.hub(H, "RingHub", CF(rc))
		local ringC0 = ringWeld.C0
		for k = 0, 27 do
			local a = k * math.pi * 2 / 28
			R.add(ringHub, "Ring" .. k, V(2.6, 0.6, 0.6), CF(rc + V(math.cos(a) * 14, math.sin(a) * 14, 0)) * ANG(0, 0, a + math.pi / 2), DR.orange, NEON)
		end
		for k = 0, 3 do
			local a = k * math.pi / 2 + math.pi / 4
			R.ball(ringHub, "Orb" .. k, V(3.2, 3.2, 3.2), CF(rc + V(math.cos(a) * 14, math.sin(a) * 14, 0)), DR.gold, NEON)
		end
		-- fire breath
		local mouth = R.add(H, "Mouth", V(0.5, 0.5, 0.5), CF(0, -1.6, hx - 9.8), DR.dark, PLASTIC, nil, {trans = 1})
		local fire = Instance.new("ParticleEmitter")
		fire.Rate, fire.Lifetime, fire.Speed = 160, NumberRange.new(0.6, 1.1), NumberRange.new(45, 65)
		fire.SpreadAngle, fire.EmissionDirection, fire.LightEmission = Vector2.new(9, 9), Enum.NormalId.Front, 1
		fire.Size, fire.Transparency = NumberSequence.new(3, 7), NumberSequence.new(0.1, 1)
		fire.Color = ColorSequence.new(Color3.fromRGB(255, 220, 90), Color3.fromRGB(255, 70, 20))
		fire.Enabled = false
		fire.Parent = mouth

		-- legs with claws (front pair on segment 10, back pair on segment 24)
		for _, li in ipairs({10, 24}) do
			local seg, d, z = segs[li], diam(li), zOf(li)
			for _, s in ipairs({-1, 1}) do
				local p0 = V(s * d * 0.4, -d * 0.3, z)
				local p1 = V(s * (d * 0.5 + 1.8), -d * 0.5 - 1.2, z + 0.6)
				local p2 = V(s * (d * 0.5 + 2.2), -d * 0.5 - 2.8, z - 0.4)
				R.rod(seg, "Thigh", p0, p1, 1.7, DR.body, SLATE)
				R.rod(seg, "Shin", p1, p2, 1.2, DR.body, SLATE)
				R.ball(seg, "Knee", V(1.8, 1.8, 1.8), CF(p1), DR.dark, SLATE)
				R.ball(seg, "Paw", V(2.4, 1.3, 3), CF(p2 + V(0, -0.4, -0.5)), DR.dark, SLATE)
				for c = -1, 1 do
					local base = p2 + V(c * 0.75, -0.7, -1.6)
					R.rod(seg, "Claw", base, base + V(c * 0.25, -0.9, -1.2), 0.45, DR.orange, PLASTIC)
				end
			end
		end
		-- tail tip fin
		local tipSeg, tz = segs[N], zOf(N)
		R.add(tipSeg, "TailFin1", V(0.3, 4, 4), CF(0, 0, tz + 2.2) * ANG(rad(45), 0, 0), DR.orange, NEON)
		R.add(tipSeg, "TailFin2", V(4, 0.3, 4), CF(0, 0, tz + 2.2) * ANG(rad(45), 0, 0), DR.gold, NEON)

		-- saddle (the rider sits here)
		local rd = diam(ROOT)
		R.add(root, "RiderSeat", V(3.6, 0.8, 4.6), CF(0, rd * 0.5 + 0.5, 0), Color3.fromRGB(70, 36, 24), Enum.Material.Leather)
		R.add(root, "SaddleHorn", V(1, 1.4, 0.8), CF(0, rd * 0.5 + 1.4, -2.1), DR.gold, Enum.Material.Metal)
		R.add(root, "SaddleBack", V(3.4, 1.6, 0.6), CF(0, rd * 0.5 + 1.5, 2.5), Color3.fromRGB(70, 36, 24), Enum.Material.Leather)
		R.add(segs[8], "PassengerSeat1", V(3.4, 0.7, 3.8), CF(0, diam(8) * 0.5 + 0.45, zOf(8) + 1.2), Color3.fromRGB(70, 36, 24), Enum.Material.Leather)
		addFx(root)

		-- swimming motion: a wave that runs down the body, the ring turns
		local function pose(phase, amp)
			for _, j in ipairs(joints) do
				local env = math.min(1, j.k / 9) ^ 1.1
				local yaw = math.sin(phase - j.i * 0.42) * 0.19 * amp * env
				local pitch = math.cos(phase * 0.8 - j.i * 0.36) * 0.075 * amp * env
				j.weld.C0 = j.c0 * ANG(pitch, yaw, 0)
			end
			ringWeld.C0 = ringC0 * ANG(0, 0, phase * 0.7)
		end
		return model, {
			hover = 8.2, front = 36, back = 90, closeAt = 0.55, pose = pose, fire = fire, setFx = setFxOn,
			tick = function(now, amp) pose(now * 3.2, 0.9 * amp) end,
		}
	end

	local D_FWD, D_BACK, D_ACCEL, D_DECEL, D_TURN, D_RISE = 95, 20, 45, 55, 1.5, 40
	local function activateDragon(model, info)
		local primary = model.PrimaryPart
		local att = Instance.new("Attachment")
		att.Parent = primary
		local lv = Instance.new("LinearVelocity")
		lv.Attachment0, lv.RelativeTo, lv.MaxForce, lv.VectorVelocity = att, Enum.ActuatorRelativeTo.World, math.huge, Vector3.zero
		lv.Parent = primary
		local ao = Instance.new("AlignOrientation")
		ao.Mode, ao.Attachment0, ao.RigidityEnabled = Enum.OrientationAlignmentMode.OneAttachment, att, false
		ao.MaxTorque, ao.Responsiveness = math.huge, 14
		ao.CFrame = primary.CFrame.Rotation
		ao.Parent = primary
		local _, yaw = primary.CFrame:ToEulerAnglesYXZ()
		local ctrl = {speed = 0, vert = 0, yaw = yaw, landed = true, landReq = false, phase = 0}
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		local function groundY()
			params.FilterDescendantsInstances = {model, lp.Character}
			local hit = workspace:Raycast(primary.Position, V(0, -400, 0), params)
			return hit and hit.Position.Y
		end
		function ctrl.RequestLand() if not ctrl.landed then ctrl.landReq = true end end
		function ctrl.Step(dt, input)
			input = input or ZERO
			local firing = (input.aux or 0) > 0.5
			ctrl.firing, ctrl.steerV = firing, input.steer
			if info.fire then info.fire.Enabled = firing end
			local g = groundY()
			if ctrl.landed then                                -- resting on the ground: gentle breathing, ASCEND to take off
				ctrl.speed, ctrl.vert = 0, 0
				lv.VectorVelocity = g and V(0, ((g + info.hover) - primary.Position.Y) * 6, 0) or Vector3.zero
				ao.CFrame = CFrame.Angles(0, ctrl.yaw, 0)
				ctrl.phase += dt * 1.4
				ctrl.amp = 0.22
				info.pose(ctrl.phase, ctrl.amp)
				if input.rise > 0.3 or input.throttle > 0.4 then ctrl.landed, ctrl.landReq, ctrl.vert = false, false, 10 end
				return
			end
			local throttle, rise = input.throttle, input.rise
			if ctrl.landReq then throttle, rise = 0, -0.55 end   -- landing: sink slowly
			local target = throttle * (throttle >= 0 and D_FWD or D_BACK)
			local rate = ((math.abs(target) > math.abs(ctrl.speed)) and D_ACCEL or D_DECEL) * dt
			ctrl.speed += math.clamp(target - ctrl.speed, -rate, rate)
			ctrl.vert += math.clamp(rise * D_RISE - ctrl.vert, -50 * dt, 50 * dt)
			local sf = math.clamp(math.abs(ctrl.speed) / 25, 0.35, 1)       -- turning works while hovering too
			ctrl.yaw -= input.steer * D_TURN * sf * dt
			local rot = CFrame.Angles(0, ctrl.yaw, 0)
			ao.CFrame = rot * CFrame.Angles(ctrl.vert / D_RISE * 0.3, 0, -input.steer * 0.45 * sf)
			lv.VectorVelocity = rot.LookVector * ctrl.speed + V(0, ctrl.vert, 0)
			if ctrl.landReq and g and primary.Position.Y - g <= info.hover + 0.7 then
				ctrl.landed, ctrl.landReq, ctrl.speed, ctrl.vert = true, false, 0, 0
			end
			ctrl.phase += dt * (2.2 + math.abs(ctrl.speed) / 28 + math.max(0, ctrl.vert) / 18)
			ctrl.amp = 0.55 + math.abs(ctrl.speed) / D_FWD * 0.7
			info.pose(ctrl.phase, ctrl.amp)
		end
		function ctrl.Destroy() lv:Destroy() ao:Destroy() end
		return ctrl
	end

	---------------------------------------------------------------- SUPERCAR
	local function buildCar()
		local model = Instance.new("Model")
		model.Name = "BONA_Supercar"
		local R = rigFor(model)
		local BODY, DARK, CYAN = Color3.fromRGB(18, 22, 44), Color3.fromRGB(10, 10, 14), Color3.fromRGB(0, 220, 255)
		local chassis = R.add(nil, "Chassis", V(6.8, 0.8, 15), CF(0, 0, 0), DARK, Enum.Material.Metal)
		chassis.Massless = false
		model.PrimaryPart = chassis
		local function B(name, size, cf, color, mat) return R.ball(chassis, name, size, cf, color or BODY, mat or PLASTIC) end
		B("Nose", V(5.6, 1.2, 4.5), CF(0, 0.4, -6.8))
		B("Hood", V(6.6, 1.7, 7.5), CF(0, 0.9, -3.8))
		B("Main", V(7, 2.2, 10), CF(0, 1, 1.4))
		B("Rear", V(6.4, 1.8, 5), CF(0, 1.1, 6.4))
		R.add(chassis, "Windshield", V(5.4, 0.15, 3), CF(0, 2.5, -1.9) * ANG(rad(-38), 0, 0), Color3.fromRGB(150, 220, 255), Enum.Material.Glass, nil, {trans = 0.45})
		R.add(chassis, "Splitter", V(7.2, 0.25, 1.4), CF(0, -0.1, -8.6), DARK, PLASTIC)
		-- seats + steering wheel
		R.add(chassis, "DriverSeat", V(2, 0.5, 2.2), CF(-1.3, 1.5, 2), Color3.fromRGB(30, 30, 38), Enum.Material.Leather)
		R.add(chassis, "SeatBackL", V(2, 1.8, 0.4), CF(-1.3, 2.4, 3.1), Color3.fromRGB(30, 30, 38), Enum.Material.Leather)
		R.add(chassis, "PassengerSeat", V(2, 0.5, 2.2), CF(1.3, 1.5, 2), Color3.fromRGB(30, 30, 38), Enum.Material.Leather)
		R.add(chassis, "SeatBackR", V(2, 1.8, 0.4), CF(1.3, 2.4, 3.1), Color3.fromRGB(30, 30, 38), Enum.Material.Leather)
		R.add(chassis, "SteeringWheel", V(0.2, 1.4, 1.4), CF(-1.3, 2.5, 0.3) * ANG(rad(-30), 0, 0) * ANG(0, rad(90), 0), DARK, PLASTIC, "cyl")
		-- neon, lights, spoiler
		for _, s in ipairs({-1, 1}) do
			R.add(chassis, "SideStrip", V(0.15, 0.25, 9), CF(s * 3.52, 0.5, 0.8), CYAN, NEON)
			R.add(chassis, "Intake", V(0.3, 0.9, 2.4), CF(s * 3.5, 1, 1.9), DARK, PLASTIC)
			R.ball(chassis, "Headlight", V(1.4, 0.5, 0.8), CF(s * 2.1, 0.7, -8.7), Color3.fromRGB(240, 250, 255), NEON)
			R.add(chassis, "SpoilerPost", V(0.4, 1.4, 0.6), CF(s * 2.4, 2.4, 8.2), DARK, PLASTIC)
		end
		R.add(chassis, "Taillights", V(5.2, 0.3, 0.3), CF(0, 1.5, 8.95), Color3.fromRGB(255, 40, 60), NEON)
		R.add(chassis, "Spoiler", V(7.2, 0.25, 1.6), CF(0, 3.1, 8.3), BODY, PLASTIC)
		local glow = Instance.new("PointLight")
		glow.Color, glow.Range, glow.Brightness = CYAN, 16, 2
		glow.Parent = chassis
		-- wheels (they spin; the front ones steer)
		local wheels = {}
		local function wheel(name, x, z, front)
			local hub, w = R.hub(chassis, name .. "Hub", CF(x, -0.25, z))
			local side = (x < 0) and -1 or 1
			R.add(hub, "Tire", V(1.4, 3.2, 3.2), CF(x, -0.25, z), DARK, PLASTIC, "cyl")
			R.add(hub, "Rim", V(1.5, 2.1, 2.1), CF(x + side * 0.05, -0.25, z), Color3.fromRGB(200, 205, 215), Enum.Material.Metal, "cyl")
			R.add(hub, "RimGlow", V(1.55, 1.1, 1.1), CF(x + side * 0.1, -0.25, z), CYAN, NEON, "cyl")
			wheels[#wheels + 1] = {weld = w, c0 = w.C0, front = front}
		end
		wheel("FL", -3.6, -4.8, true)
		wheel("FR", 3.6, -4.8, true)
		wheel("RL", -3.7, 5, false)
		wheel("RR", 3.7, 5, false)
		addFx(chassis)
		return model, {
			hover = 1.9, front = 9.5, back = 9.5, wheels = wheels, setFx = setFxOn,
			drive = {max = 150, rev = 40, accel = 70, brake = 140, coast = 25, turn = 2.1, ride = 1.9, wheelR = 1.6},
		}
	end

	---------------------------------------------------------------- MOTORCYCLE
	local function buildBike()
		local model = Instance.new("Model")
		model.Name = "BONA_Motorcycle"
		local R = rigFor(model)
		local BODY, DARK, CHROME, CYAN = Color3.fromRGB(210, 24, 36), Color3.fromRGB(14, 14, 18), Color3.fromRGB(200, 204, 214), Color3.fromRGB(0, 220, 255)
		local frame = R.add(nil, "Frame", V(0.9, 0.9, 5.2), CF(0, 0, 0), DARK, Enum.Material.Metal)
		frame.Massless = false
		model.PrimaryPart = frame
		local function B(name, size, cf, color, mat) return R.ball(frame, name, size, cf, color or BODY, mat or PLASTIC) end
		B("Tank", V(1.7, 1.5, 3.2), CF(0, 1.2, -0.9))
		B("Fairing", V(1.9, 2, 2.3), CF(0, 1.4, -3))
		B("Tail", V(1.3, 1.1, 2.6), CF(0, 1.3, 3.2))
		B("Headlight", V(1, 1, 0.5), CF(0, 1.5, -4.1), Color3.fromRGB(255, 255, 235), NEON)
		B("Taillight", V(0.9, 0.35, 0.3), CF(0, 1.5, 4.55), Color3.fromRGB(255, 40, 50), NEON)
		R.add(frame, "RiderSeat", V(1.2, 0.5, 2.6), CF(0, 0.95, 1.5), DARK, Enum.Material.Leather)
		R.add(frame, "PassengerSeat1", V(1.1, 0.4, 1.6), CF(0, 1.05, 3.2), DARK, Enum.Material.Leather)
		R.add(frame, "Screen", V(1.3, 0.12, 1.5), CF(0, 2.6, -3) * ANG(rad(-55), 0, 0), Color3.fromRGB(150, 220, 255), Enum.Material.Glass, nil, {trans = 0.4})
		R.add(frame, "Engine", V(1.3, 1.4, 2.2), CF(0, -0.4, 0.1), Color3.fromRGB(60, 64, 72), Enum.Material.Metal)
		R.rod(frame, "Exhaust", V(0.75, -0.6, 1.2), V(0.95, -0.1, 4.7), 0.55, CHROME, Enum.Material.Metal)
		for _, s in ipairs({-1, 1}) do
			R.add(frame, "Strip", V(0.12, 0.2, 3), CF(s * 0.9, 1, -0.9), CYAN, NEON)
			R.rod(frame, "SwingArm", V(s * 0.45, -0.3, 1.8), V(s * 0.45, -0.65, 3.9), 0.3, CHROME, Enum.Material.Metal)
		end
		-- rear wheel
		local wheels = {}
		local function wheelAt(anchor, name, pos)
			local hub, w = R.hub(anchor, name .. "Hub", CF(pos))
			R.add(hub, "Tire", V(0.8, 3, 3), CF(pos), DARK, PLASTIC, "cyl")
			R.add(hub, "Rim", V(0.85, 1.9, 1.9), CF(pos), CHROME, Enum.Material.Metal, "cyl")
			R.add(hub, "RimGlow", V(0.88, 1.2, 1.2), CF(pos), CYAN, NEON, "cyl")
			wheels[#wheels + 1] = {weld = w, c0 = w.C0, front = false}
		end
		wheelAt(frame, "Rear", V(0, -0.65, 3.9))
		-- steering assembly: forks, front wheel, handlebar
		local steerHub, steerWeld = R.hub(frame, "SteerHub", CF(0, 1.1, -2.9))
		for _, s in ipairs({-1, 1}) do
			R.rod(steerHub, "Fork", V(s * 0.35, 1.1, -2.9), V(s * 0.35, -0.65, -3.7), 0.24, CHROME, Enum.Material.Metal)
			R.rod(steerHub, "Grip", V(s * 1.4, 1.8, -2.5), V(s * 1.9, 1.8, -2.5), 0.3, DARK, PLASTIC)
		end
		R.rod(steerHub, "Bar", V(-1.4, 1.8, -2.5), V(1.4, 1.8, -2.5), 0.2, CHROME, Enum.Material.Metal)
		wheelAt(steerHub, "Front", V(0, -0.65, -3.7))
		addFx(frame)
		return model, {
			hover = 2.2, front = 5.5, back = 5.5, wheels = wheels, setFx = setFxOn,
			steerJoint = {weld = steerWeld, c0 = steerWeld.C0},
			drive = {max = 130, rev = 18, accel = 55, brake = 110, coast = 22, turn = 2.6, ride = 2.2, wheelR = 1.5, lean = 0.55},
		}
	end

	-- one controller for car and motorcycle: sticks to the ground, accelerates, brakes, reverses, steers, handbrake drift
	local function activateGround(model, info)
		local P = info.drive
		local primary = model.PrimaryPart
		local att = Instance.new("Attachment")
		att.Parent = primary
		local lv = Instance.new("LinearVelocity")
		lv.Attachment0, lv.RelativeTo, lv.MaxForce, lv.VectorVelocity = att, Enum.ActuatorRelativeTo.World, math.huge, Vector3.zero
		lv.Parent = primary
		local ao = Instance.new("AlignOrientation")
		ao.Mode, ao.Attachment0, ao.RigidityEnabled = Enum.OrientationAlignmentMode.OneAttachment, att, false
		ao.MaxTorque, ao.Responsiveness = math.huge, 30
		ao.CFrame = primary.CFrame.Rotation
		ao.Parent = primary
		local _, yaw = primary.CFrame:ToEulerAnglesYXZ()
		local ctrl = {speed = 0, yaw = yaw, spin = 0}
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		local upVec = V(0, 1, 0)
		function ctrl.Step(dt, input)
			input = input or ZERO
			ctrl.steerV = input.steer
			local aux = (input.aux or 0) > 0.5                       -- handbrake
			local thr = input.throttle
			local target, rate
			if thr < -0.05 and ctrl.speed > 1 then target, rate = 0, P.brake * dt            -- brake
			elseif aux then target, rate = 0, P.brake * 0.55 * dt                              -- handbrake
			elseif thr > 0.05 then target, rate = thr * P.max, P.accel * dt                    -- accelerate
			elseif thr < -0.05 then target, rate = thr * P.rev, P.accel * dt                   -- reverse
			else target, rate = 0, P.coast * dt end
			ctrl.speed += math.clamp(target - ctrl.speed, -rate, rate)
			local sf = math.clamp(math.abs(ctrl.speed) / 16, 0, 1) * (aux and 1.7 or 1)       -- handbrake = sharper drift turn
			ctrl.yaw -= input.steer * P.turn * sf * dt * (ctrl.speed < 0 and -1 or 1)

			params.FilterDescendantsInstances = {model, lp.Character}
			local pos = primary.Position
			local hit = workspace:Raycast(pos + V(0, 4, 0), V(0, -40, 0), params)
			local gy = hit and hit.Position.Y or (pos.Y - P.ride)
			upVec = upVec:Lerp(hit and hit.Normal or V(0, 1, 0), math.min(1, dt * 8))
			local flat = CFrame.Angles(0, ctrl.yaw, 0).LookVector
			local fwd = (flat - upVec * flat:Dot(upVec)).Unit
			local roll = P.lean and (-input.steer * P.lean * math.clamp(math.abs(ctrl.speed) / 50, 0, 1)) or 0
			ao.CFrame = CFrame.lookAt(V(0, 0, 0), fwd, upVec) * CFrame.Angles(0, 0, roll)
			lv.VectorVelocity = fwd * ctrl.speed + V(0, math.clamp(((gy + P.ride) - pos.Y) * 14, -80, 80), 0)

			ctrl.spin -= ctrl.speed / P.wheelR * dt
			local sa = -input.steer * 0.5
			for _, w in ipairs(info.wheels) do
				w.weld.C0 = w.c0 * ANG(0, w.front and sa or 0, 0) * ANG(ctrl.spin, 0, 0)
			end
			if info.steerJoint then info.steerJoint.weld.C0 = info.steerJoint.c0 * ANG(0, sa * 0.9, 0) end
		end
		function ctrl.Destroy() lv:Destroy() ao:Destroy() end
		return ctrl
	end

	---------------------------------------------------------------- CRUISE SHIP  (big liner with pool decks, water slides, a bridge)
	local function buildCruise()
		local model = Instance.new("Model")
		model.Name = "BONA_CruiseShip"
		local R = rigFor(model)
		local HULL, DECKW, GLASS, DARK, FUNNEL = Color3.fromRGB(20, 60, 110), Color3.fromRGB(250, 250, 252), Color3.fromRGB(140, 210, 255),
			Color3.fromRGB(20, 22, 28), Color3.fromRGB(210, 40, 50)
		local hull = R.add(nil, "Hull", V(34, 11, 150), CF(0, 0, 0), HULL, SLATE)
		hull.Massless = false
		model.PrimaryPart = hull
		R.add(hull, "Waterline", V(35, 1.4, 150.4), CF(0, -5.3, 0), Color3.fromRGB(10, 30, 60), SLATE)
		R.add(hull, "Bow", V(28, 11, 14), CF(0, 0, -78) * ANG(0, 0, 0), HULL, SLATE)
		-- deck "steps" rising toward the stern, like a resort pool complex
		local decks = {
			{name = "LidoDeck", size = V(32, 2, 55), pos = V(0, 6, 36)},
			{name = "PoolDeck", size = V(26, 2, 42), pos = V(0, 10, 32)},
			{name = "SunDeck", size = V(18, 2, 26), pos = V(0, 14, 24)},
			{name = "TopDeck", size = V(12, 2, 14), pos = V(0, 18, 18)},
		}
		for _, d in ipairs(decks) do R.add(hull, d.name, d.size, CF(d.pos), DECKW, PLASTIC) end
		-- pools (two, different sizes, glowing blue)
		R.add(hull, "Pool1", V(14, 0.5, 10), CF(0, 11.3, 32), Color3.fromRGB(30, 150, 230), NEON)
		R.add(hull, "Pool2", V(8, 0.5, 6), CF(7, 15.3, 22), Color3.fromRGB(40, 170, 245), NEON)
		-- the main cabin superstructure, with window-stripe decks
		R.add(hull, "Superstructure", V(30, 24, 96), CF(0, 21, -10), DECKW, PLASTIC)
		for i = 0, 4 do
			R.add(hull, "WindowBand" .. i, V(30.2, 0.9, 96), CF(0, 11 + i * 4.6, -10), Color3.fromRGB(40, 60, 90), NEON)
		end
		R.add(hull, "BridgeRoom", V(18, 7, 11), CF(0, 36, -52), GLASS, Enum.Material.Glass, nil, {trans = 0.3})
		R.add(hull, "BridgeRoof", V(20, 1, 13), CF(0, 40, -52), DECKW, PLASTIC)
		R.add(hull, "Bridge", V(3, 0.6, 3), CF(0, 33, -49), DARK, PLASTIC)             -- the seat: name must match DEFS.CruiseShip.seat
		-- funnels
		for _, s in ipairs({-7, 7}) do
			R.rod(hull, "Funnel", V(s, 24, 22), V(s, 37, 22), 3.4, FUNNEL, PLASTIC)
			R.add(hull, "FunnelCap", V(4.2, 1, 4.2), CF(s, 37.6, 22), FUNNEL, NEON)
		end
		-- two rainbow spiral water slides near the stern
		local function slide(cx, cz, turns, h0, hue0)
			local prev
			local steps = 26
			for i = 0, steps do
				local t = i / steps
				local a = t * turns * math.pi * 2
				local p = V(cx + math.cos(a) * 5, h0 + t * 16, cz + math.sin(a) * 5)
				if prev then
					local color = Color3.fromHSV((hue0 + t * 0.6) % 1, 0.8, 1)
					R.rod(hull, "Slide", prev, p, 1.3, color, PLASTIC)
				end
				prev = p
			end
		end
		slide(-9, 30, 2.3, 10, 0.85)
		slide(9, 30, 2.1, 10, 0.12)
		-- deck chairs (passenger seats, for multiplayer riders)
		local chairSpots = {V(-9, 11.6, 38), V(-4, 11.6, 40), V(4, 11.6, 40), V(9, 11.6, 38), V(-6, 15.6, 22), V(6, 15.6, 24)}
		for i, pos in ipairs(chairSpots) do
			R.add(hull, "PassengerSeat" .. i, V(2.2, 0.5, 2.2), CF(pos), Color3.fromRGB(230, 210, 170), Enum.Material.Fabric)
		end
		-- hull name
		local plate = R.add(hull, "NamePlate", V(0.3, 6, 40), CF(-17.2, -1, 10) * ANG(0, math.pi / 2, 0), DECKW, PLASTIC, nil, {trans = 1})
		local sg = Instance.new("SurfaceGui")
		sg.Face, sg.SizingMode, sg.PixelsPerStud = Enum.NormalId.Right, Enum.SurfaceGuiSizingMode.PixelsPerStud, 20
		sg.Parent = plate
		local lbl = Instance.new("TextLabel")
		lbl.Size, lbl.BackgroundTransparency = UDim2.fromScale(1, 1), 1
		lbl.Text, lbl.TextScaled, lbl.TextColor3, lbl.Font, lbl.Rotation = "ICON OF BONA", true, HULL, Enum.Font.GothamBold, 0
		lbl.Parent = sg
		addFx(hull)
		return model, {hover = 11.5, front = 80, back = 80, setFx = setFxOn}
	end

	---------------------------------------------------------------- UFO (Coder mode): a big saucer, the AI team flies it
	local function buildUFO()
		local model = Instance.new("Model")
		model.Name = "BONA_UFO"
		local R = rigFor(model)
		local CYAN, MAG = Color3.fromRGB(0, 230, 255), Color3.fromRGB(255, 80, 200)
		local hull = R.ball(nil, "Hull", V(34, 7, 34), CF(0, 0, 0), Color3.fromRGB(150, 156, 170), Enum.Material.Metal)
		hull.Massless = false
		model.PrimaryPart = hull
		local function B(name, size, pos, color, mat, extra) return R.ball(hull, name, size, CF(pos), color, mat, extra) end
		B("Belly", V(22, 4.5, 22), V(0, -3.2, 0), Color3.fromRGB(60, 64, 76), Enum.Material.Metal)
		B("Dome", V(16, 11, 16), V(0, 4.8, 0), Color3.fromRGB(140, 235, 255), Enum.Material.Glass, {trans = 0.45})
		B("Cap", V(6, 3, 6), V(0, 10, 0), Color3.fromRGB(200, 205, 220), Enum.Material.Metal)
		B("Underglow", V(12, 1.2, 12), V(0, -5.4, 0), CYAN, NEON)
		local glow = Instance.new("PointLight")
		glow.Color, glow.Range, glow.Brightness = CYAN, 40, 3
		glow.Parent = hull
		-- rim lights (they spin)
		local rimHub, rimWeld = R.hub(hull, "RimHub", CF(0, 0, 0))
		local rimC0 = rimWeld.C0
		for k = 0, 19 do
			local a = k * math.pi * 2 / 20
			R.ball(rimHub, "RimLight" .. k, V(2.2, 1.6, 2.2), CF(math.cos(a) * 16.4, 0, math.sin(a) * 16.4), (k % 2 == 0) and CYAN or MAG, NEON)
		end
		-- seats inside the dome
		R.add(hull, "PilotSeat", V(3, 0.6, 3), CF(0, 3.9, 2.5), Color3.fromRGB(30, 30, 38), Enum.Material.Leather)
		R.add(hull, "PilotBack", V(3, 2.4, 0.5), CF(0, 5.2, 4.2), Color3.fromRGB(30, 30, 38), Enum.Material.Leather)
		R.add(hull, "Panel", V(5, 0.4, 1.6), CF(0, 4.6, -1.2) * ANG(rad(-20), 0, 0), CYAN, NEON)
		for i = 1, 3 do
			local a = i * math.pi * 2 / 3 + 0.5
			R.add(hull, "PassengerSeat" .. i, V(2.6, 0.5, 2.6), CF(math.cos(a) * 4.8, 3.2, math.sin(a) * 4.8), Color3.fromRGB(30, 30, 38), Enum.Material.Leather)
		end
		addFx(hull)
		return model, {
			hover = 14, front = 18, back = 18, setFx = setFxOn,
			tick = function(now) rimWeld.C0 = rimC0 * ANG(0, now * 1.6, 0) end,
		}
	end
	local function activateUFO(model, info)
		local ctrl = activateShip(model)
		local base = ctrl.Step
		ctrl.Step = function(dt, input)
			base(dt, input)
			info.tick(os.clock())
		end
		return ctrl
	end

	---------------------------------------------------------------- THE VEHICLES
	local DEFS = {
		PirateShip = {title = "Ship", build = buildShip, activate = activateShip, seat = "CaptainChair", kind = "air",
			board = function(m) return m.PrimaryPart.CFrame * CF(0, 8, 4) end,
			ready = "Ready. Tap BOARD, then TAKE HELM.", seatText = "At the helm: WASD / joystick sail, E up, Q down", boardText = "On deck. Tap TAKE HELM to sail."},
		Dragon = {title = "Dragon", build = buildDragon, activate = activateDragon, seat = "RiderSeat", kind = "air", aux = "FIRE",
			board = function(m) return m.PrimaryPart.CFrame * CF(0, 9, 0) end,
			ready = "Ready. Tap MOUNT, then RIDE. ASCEND to take off.", seatText = "Riding: WASD / joystick fly, E up, Q down, F fire, LAND to rest", boardText = "On the saddle. Tap RIDE."},
		Supercar = {title = "Supercar", build = buildCar, activate = activateGround, seat = "DriverSeat", kind = "ground", aux = "BRAKE",
			board = function(m) return m.PrimaryPart.CFrame * CF(-1.3, 5, 2) end,
			ready = "Ready. Tap GET IN, then DRIVE.", seatText = "Driving: WASD / joystick, Space = handbrake", boardText = "Next to the driver seat. Tap DRIVE."},
		Motorcycle = {title = "Motorcycle", build = buildBike, activate = activateGround, seat = "RiderSeat", kind = "ground", aux = "BRAKE",
			board = function(m) return m.PrimaryPart.CFrame * CF(0, 5, 1.5) end,
			ready = "Ready. Tap GET ON, then RIDE.", seatText = "Riding: WASD / joystick, Space = brake", boardText = "On the bike. Tap RIDE."},
		UFO = {title = "UFO", build = buildUFO, activate = activateUFO, seat = "PilotSeat", kind = "air",
			board = function(m) return m.PrimaryPart.CFrame * CF(0, 8, 0) end,
			ready = "UFO ready. Your AI team can fly it, or tap BOARD and TAKE HELM.", seatText = "Piloting the UFO: WASD / joystick, E up, Q down", boardText = "Inside the UFO. Tap TAKE HELM."},
		CruiseShip = {title = "Cruise Ship", build = buildCruise, activate = activateShip, seat = "Bridge", kind = "air",
			board = function(m) return m.PrimaryPart.CFrame * CF(0, 14, -46) end,
			ready = "Ready. Tap BOARD, then TAKE HELM.", seatText = "At the bridge: WASD / joystick sail, E up, Q down", boardText = "On the deck. Tap TAKE HELM to sail."},
	}

	-- autopilot: the Driver AI flies the vehicle toward a target (a function that returns a position)
	local function wrapAngle(a) return (a + math.pi) % (2 * math.pi) - math.pi end
	HubAPI.autopilotTo = function(getTarget, onArrive)
		local r = rec
		if not r or r.busy or not r.controller or not r.model or not r.model.PrimaryPart then return false end
		local arrived = false
		r.autopilot = function()
			local target = getTarget()
			if not target then r.autopilot = nil return ZERO end
			local d = target - r.model.PrimaryPart.Position
			local flat = V(d.X, 0, d.Z)
			local fd = flat.Magnitude
			local err = wrapAngle(math.atan2(-flat.X, -flat.Z) - (r.controller.yaw or 0))
			local throttle = 0
			if fd > 40 then throttle = (math.abs(err) < 1.2) and 1 or 0.2 elseif fd > 14 then throttle = 0.35 end
			if fd < 30 and not arrived then
				arrived = true
				if onArrive then task.spawn(onArrive) end
			end
			return {throttle = throttle, steer = math.clamp(-err * 2.5, -1, 1), rise = math.clamp(d.Y / 12, -1, 1), aux = 0}
		end
		return true
	end
	HubAPI.autopilotStop = function() if rec then rec.autopilot = nil end end

	---------------------------------------------------------------- BLACK HOLE + ARRIVAL EFFECTS
	local function makeHole(pos, faceDir)
		local holder2 = Instance.new("Model")
		holder2.Name = "BONA_BlackHole"
		local function mk(name, size, shape, color, material, transp)
			local p = Instance.new("Part")
			p.Name, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = name, true, false, false, false, false
			p.Size, p.Shape, p.Color, p.Material, p.Transparency = size, shape, color, material, transp
			p.Parent = holder2
			return p
		end
		local core = mk("Core", V(1, 1, 1), Enum.PartType.Ball, Color3.new(0, 0, 0), Enum.Material.SmoothPlastic, 0)
		core.CFrame = CF(pos)
		local base = CFrame.lookAt(pos, pos + faceDir) * CFrame.Angles(0, math.pi / 2, 0)
		local disc = mk("Disc", V(1, 1, 1), Enum.PartType.Cylinder, Color3.fromRGB(150, 70, 255), NEON, 0.45)
		disc.CFrame = base
		local arms = {}
		for k = 1, 6 do
			arms[k] = mk("Arm" .. k, V(1, 2, 1), Enum.PartType.Block, Color3.fromRGB(210, 150, 255), NEON, 0.25)
			arms[k].CFrame = base
		end
		local light = Instance.new("PointLight")
		light.Color, light.Brightness, light.Range = Color3.fromRGB(170, 90, 255), 5, 90
		light.Parent = core
		local sparks = Instance.new("ParticleEmitter")
		sparks.Rate, sparks.Lifetime, sparks.Speed = 180, NumberRange.new(1.2, 1.9), NumberRange.new(40, 70)
		sparks.SpreadAngle, sparks.LightEmission, sparks.Size = Vector2.new(180, 180), 1, NumberSequence.new(3.5, 0)
		sparks.Color = ColorSequence.new(Color3.fromRGB(200, 120, 255), Color3.fromRGB(90, 40, 200))
		sparks.Transparency = NumberSequence.new(0, 1)
		sparks.Parent = core
		holder2.Parent = workspace

		local size, angle, alive = 0, 0, true
		local spin = RunService.Heartbeat:Connect(function(dt)
			if not alive then return end
			angle += dt * 2.4
			for k, a in ipairs(arms) do
				a.Size = V(0.8, 1.2, size * 1.55)
				a.CFrame = base * CFrame.Angles(angle + (k - 1) * math.pi / 3, 0, 0)
			end
			core.Size = V(size, size, size)
			disc.Size = V(2, size * 1.5, size * 1.5)
		end)
		local hole = {}
		local function tweenSize(target, t, style)
			local val = Instance.new("NumberValue")
			val.Value = size
			val.Changed:Connect(function(v) size = v end)
			local tw = TweenService:Create(val, TweenInfo.new(t, style or Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {Value = target})
			tw:Play()
			tw.Completed:Connect(function() val:Destroy() end)
		end
		function hole.open(t, target) tweenSize(target or 92, t) end
		function hole.setSize(v) size = v end
		function hole.getSize() return size end
		function hole.isAlive() return alive end
		function hole.destroy()
			alive = false
			spin:Disconnect()
			if holder2.Parent then holder2:Destroy() end
		end
		function hole.close(t)
			tweenSize(0, t, Enum.EasingStyle.Quad)
			task.delay(t + 0.2, hole.destroy)
		end
		return hole
	end

	local function arriveEffects(ground)
		local ring = Instance.new("Part")
		ring.Anchored, ring.CanCollide, ring.CanQuery, ring.CanTouch, ring.CastShadow = true, false, false, false, false
		ring.Shape, ring.Size, ring.Material, ring.Color, ring.Transparency = Enum.PartType.Cylinder, V(0.5, 4, 4), NEON, Color3.fromRGB(200, 150, 255), 0.15
		ring.CFrame = CF(ground + V(0, 0.4, 0)) * CFrame.Angles(0, 0, math.pi / 2)
		ring.Parent = workspace
		TweenService:Create(ring, TweenInfo.new(1.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Size = V(0.5, 190, 190), Transparency = 1}):Play()
		Debris:AddItem(ring, 1.6)
		local fx = Instance.new("Part")
		fx.Anchored, fx.CanCollide, fx.CanQuery, fx.CanTouch, fx.Transparency, fx.Size = true, false, false, false, 1, V(6, 1, 6)
		fx.CFrame = CF(ground + V(0, 1, 0))
		fx.Parent = workspace
		local dust = Instance.new("ParticleEmitter")
		dust.Rate, dust.Lifetime, dust.Speed = 0, NumberRange.new(1.2, 2), NumberRange.new(25, 55)
		dust.SpreadAngle, dust.Size, dust.Transparency = Vector2.new(80, 80), NumberSequence.new(6, 12), NumberSequence.new(0.3, 1)
		dust.Color = ColorSequence.new(Color3.fromRGB(190, 180, 200))
		dust.Parent = fx
		dust:Emit(90)
		local flash = Instance.new("PointLight")
		flash.Color, flash.Brightness, flash.Range = Color3.fromRGB(200, 150, 255), 8, 80
		flash.Parent = fx
		TweenService:Create(flash, TweenInfo.new(1.2), {Brightness = 0}):Play()
		Debris:AddItem(fx, 3)
	end

	---------------------------------------------------------------- CINEMATIC CAMERA + LIGHTING
	local camState = {on = false}
	lp.CharacterAdded:Connect(function()                -- if you die or respawn mid-summon, the screen tint must not get stuck on
		if camState.on then cameraEnd() end
	end)
	local cameraEnd
	local function cameraStep(dt)
		local s = camState
		if not s.on then return end
		local cam = workspace.CurrentCamera
		local now = os.clock()
		local cf
		if s.mode == "toSky" then
			local a = math.clamp((now - s.t0) / 1.5, 0, 1)
			a = a * a * (3 - 2 * a)
			cf = s.start:Lerp(s.sky, a)
			cam.FieldOfView = s.fov + (55 - s.fov) * a
			if a >= 1 then s.mode = "hold" end
		elseif s.mode == "hold" then
			cf = s.sky * CF(math.sin(now * 0.8) * 0.25, math.cos(now * 0.6) * 0.2, 0)
		elseif s.mode == "track" then
			cf = (s.model and s.model.Parent) and CFrame.lookAt(s.sky.Position, s.model:GetPivot().Position) or cam.CFrame
		elseif s.mode == "restore" then
			local a = math.clamp((now - s.t1) / 0.9, 0, 1)
			a = a * a * (3 - 2 * a)
			cf = s.from:Lerp(s.to, a)
			cam.FieldOfView = s.fovNow + (s.fov - s.fovNow) * a
			if a >= 1 then cameraEnd() return end
		end
		if cf then
			if s.shake > 0 then
				cf = cf * CF((math.random() - 0.5) * s.shake, (math.random() - 0.5) * s.shake, 0)
				s.shake = math.max(0, s.shake - dt * 2.5)
			end
			cam.CFrame = cf
		end
	end
	local function cameraBegin(holePos)
		local cam = workspace.CurrentCamera
		local root = rootPart()
		if not cam or not root then return false end
		local s = {on = true, mode = "toSky", t0 = os.clock(), start = cam.CFrame, fov = cam.FieldOfView, exposure = Lighting.ExposureCompensation,
			hubWasVisible = holder.Visible, shake = 0}
		s.sky = CFrame.lookAt(root.Position + V(0, 1.5, 0), holePos)
		camState = s
		cam.CameraType = Enum.CameraType.Scriptable
		holder.Visible = false
		s.cc = Instance.new("ColorCorrectionEffect")
		s.cc.Name = "BONA_SummonCC"
		s.cc.Parent = Lighting
		s.bloom = Instance.new("BloomEffect")
		s.bloom.Name, s.bloom.Intensity, s.bloom.Threshold, s.bloom.Size = "BONA_SummonBloom", 0, 0.85, 30
		s.bloom.Parent = Lighting
		TweenService:Create(s.cc, TweenInfo.new(1.6), {TintColor = Color3.fromRGB(205, 175, 255), Contrast = 0.25, Saturation = -0.15}):Play()
		TweenService:Create(s.bloom, TweenInfo.new(1.6), {Intensity = 0.9}):Play()
		TweenService:Create(Lighting, TweenInfo.new(1.6), {ExposureCompensation = s.exposure - 0.5}):Play()
		RunService:BindToRenderStep("BONA_SummonCam", Enum.RenderPriority.Camera.Value + 1, cameraStep)
		return true
	end
	local function cameraRestore()
		local s = camState
		if not s.on or s.mode == "restore" then return end
		local cam = workspace.CurrentCamera
		local root = rootPart()
		local pos = root and root.Position or cam.CFrame.Position
		local back = root and -root.CFrame.LookVector or V(0, 0, 1)
		s.from, s.fovNow, s.t1, s.mode = cam.CFrame, cam.FieldOfView, os.clock(), "restore"
		s.to = CFrame.lookAt(pos + back * 12 + V(0, 6, 0), pos + V(0, 2, 0))
	end
	cameraEnd = function()
		local s = camState
		if not s.on then return end
		RunService:UnbindFromRenderStep("BONA_SummonCam")
		local cam = workspace.CurrentCamera
		if cam then
			cam.CameraType = Enum.CameraType.Custom
			local h = humanoid()
			if h then cam.CameraSubject = h end
			cam.FieldOfView = s.fov
		end
		if s.cc then
			TweenService:Create(s.cc, TweenInfo.new(0.8), {TintColor = Color3.new(1, 1, 1), Contrast = 0, Saturation = 0}):Play()
			Debris:AddItem(s.cc, 1)
		end
		if s.bloom then
			TweenService:Create(s.bloom, TweenInfo.new(0.8), {Intensity = 0}):Play()
			Debris:AddItem(s.bloom, 1)
		end
		TweenService:Create(Lighting, TweenInfo.new(0.8), {ExposureCompensation = s.exposure}):Play()
		holder.Visible = s.hubWasVisible
		camState = {on = false}
	end

	---------------------------------------------------------------- HELM (captain) + CONTROLS
	local pad
	local function readInput()
		local th, st = 0, 0
		if controls then
			local ok1, mv = pcall(function() return controls:GetMoveVector() end)
			if ok1 and mv then th, st = -mv.Z, mv.X end
		end
		return {throttle = math.clamp(th + hold.Throttle, -1, 1), steer = math.clamp(st + hold.Steer, -1, 1), rise = math.clamp(hold.Rise + keyRise, -1, 1), aux = (hold.Aux == 1 or keyAux == 1) and 1 or 0}
	end
	local function bindKeys(on, kind)
		if on then
			local ground = (kind == "ground")
			if not ground then
				ContextActionService:BindActionAtPriority("BONA_ShipUp", function(_, st)
					keyRise = (st == Enum.UserInputState.Begin) and 1 or 0
					return Enum.ContextActionResult.Sink
				end, false, 2000000, Enum.KeyCode.E, Enum.KeyCode.Space)
				ContextActionService:BindActionAtPriority("BONA_ShipDown", function(_, st)
					keyRise = (st == Enum.UserInputState.Begin) and -1 or 0
					return Enum.ContextActionResult.Sink
				end, false, 2000000, Enum.KeyCode.Q, Enum.KeyCode.LeftShift)
			end
			ContextActionService:BindActionAtPriority("BONA_ShipAux", function(_, st)
				keyAux = (st == Enum.UserInputState.Begin) and 1 or 0
				return Enum.ContextActionResult.Sink
			end, false, 2000000, Enum.KeyCode.F, ground and Enum.KeyCode.Space or Enum.KeyCode.G)
		else
			ContextActionService:UnbindAction("BONA_ShipUp")
			ContextActionService:UnbindAction("BONA_ShipDown")
			ContextActionService:UnbindAction("BONA_ShipAux")
			keyRise, keyAux = 0, 0
		end
	end
	local function leaveHelm()
		if helmWeld then helmWeld:Destroy() helmWeld = nil end
		if captain then
			captain = false
			bindKeys(false)
			local h = humanoid()
			if h then h.Sit = false end
		end
		if pad then pad.Visible = false end
		hold.Throttle, hold.Steer, hold.Rise, hold.Aux = 0, 0, 0, 0
	end
	local padUp, padDown, padAux
	local function takeHelm()
		if not rec or rec.busy or not rec.model or not rec.model.Parent then
			setStatus(rec and rec.id or "Dragon", "Not ready yet", REDC)
			return
		end
		local def = DEFS[rec.id]
		local root, h = rootPart(), humanoid()
		local chair = rec.model:FindFirstChild(def.seat)
		if not root or not h or not chair then return end
		leaveHelm()
		root.CFrame = chair.CFrame * CF(0, 2.6, 0)
		helmWeld = Instance.new("WeldConstraint")
		helmWeld.Part0, helmWeld.Part1 = chair, root
		helmWeld.Parent = root
		h.Sit = true
		captain = true
		bindKeys(true, def.kind)
		if pad then
			pad.Visible = UIS.TouchEnabled
			padUp.Visible, padDown.Visible = (def.kind == "air"), (def.kind == "air")
			padAux.Visible = def.aux ~= nil
			if def.aux then padAux.Text = def.aux end
		end
		setStatus(rec.id, def.seatText, GREENC)
	end
	local function boardShip()
		if not rec or rec.busy or not rec.model or not rec.model.Parent then
			setStatus(rec and rec.id or "Dragon", "Not ready yet", REDC)
			return
		end
		leaveHelm()
		local def = DEFS[rec.id]
		local root = rootPart()
		if root then root.CFrame = def.board(rec.model) end
		setStatus(rec.id, def.boardText, GREENC)
	end

	---------------------------------------------------------------- SUMMON / DESPAWN
	local function groundBelow(origin, ignore)
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = ignore
		local r = workspace:Raycast(origin, V(0, -500, 0), params)
		return r and r.Position
	end

	local function runSummon(r)
		local char, root = lp.Character, rootPart()
		if not char or not root then error("no character") end
		local look = root.CFrame.LookVector
		local flat = V(look.X, 0, look.Z)
		flat = (flat.Magnitude > 0.01) and flat.Unit or V(0, 0, -1)

		local def = DEFS[r.id]
		local model, info = def.build()
		r.model = model
		-- a different entry every time: where the hole opens, how high, how the flight bends, how long it takes
		local side = CFrame.Angles(0, math.rad(math.random(-70, 70)), 0) * flat
		local holeDist, holeHeight = math.random(45, 75), math.random(130, 210)
		local wobble, bendOut, bendUp, flightTime, closeFrac, shakeAmt =
			math.random(6, 22) / 100, math.random(15, 55), math.random(30, 80), math.random(60, 100) / 10, math.random(28, 52) / 100, math.random(8, 16) / 10
		local ground = groundBelow(root.Position + flat * 75 + V(0, 80, 0), {char}) or (root.Position + flat * 75 - V(0, 3, 0))
		local hoverPos = ground + V(0, info.hover, 0)
		local holePos = root.Position + side * holeDist + V(0, holeHeight, 0)
		local dir = (hoverPos - holePos).Unit

		-- 1-3: camera looks at the sky and holds, the black hole opens
		cameraBegin(holePos)
		local hole = makeHole(holePos, (root.Position - holePos).Unit)
		r.hole, r.holePos = hole, holePos
		local holeSize = math.max(92, (info.front or 33) + (info.back or 30) + 16)
		hole.open(1.9, holeSize)
		task.wait(2.6)
		if r.cancel then return end

		-- 4-5: the ship is revealed inside the hole and emerges
		local startPos = holePos - dir * (((info.front or 33) - (info.back or 30)) / 2)
		model.PrimaryPart.Anchored = true
		model:PivotTo(CFrame.lookAt(startPos, startPos + dir))
		model.Parent = workspace
		info.setFx(model, true)
		camState.mode, camState.model = "track", model

		-- 6-7: cinematic flight toward the player
		local p0, p1 = startPos, startPos + dir * (120 + bendOut)
		local p2, p3 = hoverPos + V(0, bendUp, 0) - flat * bendOut, hoverPos
		local function bez(t)
			local u = 1 - t
			return p0 * (u * u * u) + p1 * (3 * u * u * t) + p2 * (3 * u * t * t) + p3 * (t * t * t)
		end
		local finalRot = CFrame.lookAt(V(0, 0, 0), flat)
		local TOTAL, t0, closed = flightTime, os.clock(), false
		while true do
			if r.cancel or not model.Parent then return end
			local a = (os.clock() - t0) / TOTAL
			if a >= 1 then break end
			local t = a * a * (3 - 2 * a)
			local pos = bez(t)
			local tangent = bez(math.min(t + 0.02, 1)) - pos
			local cf = CFrame.lookAt(pos, pos + (tangent.Magnitude > 0.01 and tangent or dir))
			cf = cf * CFrame.Angles(0, 0, math.sin(a * math.pi * 2) * wobble)
			if a > 0.7 then
				local k = (a - 0.7) / 0.3
				cf = cf:Lerp(CF(pos) * finalRot, k * k * (3 - 2 * k))
			end
			model:PivotTo(cf)
			if info.tick then info.tick(os.clock(), 1) end
			if a > (info.closeAt or closeFrac) and not closed then closed = true hole.close(1.6) end
			RunService.Heartbeat:Wait()
		end
		model:PivotTo(CF(hoverPos) * finalRot)

		-- 8: dramatic arrival
		arriveEffects(ground)
		camState.shake = shakeAmt
		local ts = os.clock()
		while os.clock() - ts < 1.1 do
			if r.cancel or not model.Parent then return end
			if info.tick then info.tick(os.clock(), 1 - (os.clock() - ts) / 1.1 * 0.6) end
			RunService.Heartbeat:Wait()
		end
		if r.cancel or not model.Parent then return end

		-- the ship becomes a real physics ship you can sail
		model.PrimaryPart.Anchored = false
		info.setFx(model, false)
		r.controller = def.activate(model, info)
		r.conn = RunService.Heartbeat:Connect(function(dt)
			if captain then
				local h = humanoid()
				if h and not h.Sit then h.Sit = true end
			end
			if r.autopilot then
				r.controller.Step(dt, r.autopilot(dt))          -- an AI teammate is flying
			elseif captain then
				r.controller.Step(dt, readInput())
			else
				r.controller.Step(dt, nil)
			end
		end)

		-- 9: restore the camera
		cameraRestore()
		r.busy = false
		setStatus(r.id, def.ready, GREENC)
		toast(true, def.title .. " ready")
	end

	local function cleanup()
		leaveHelm()
		local r = rec
		if r then
			r.cancel = true
			if r.conn then r.conn:Disconnect() end
			if r.controller then r.controller.Destroy() end
			if r.hole then r.hole.destroy() end
			if r.model and r.model.Parent then r.model:Destroy() end
		end
		rec = nil
	end

	local function despawn()
		local r = rec
		if not r or r.despawning then return end
		r.despawning = true
		setStatus(r.id, "Despawning...", MUTED)
		leaveHelm()
		local root = rootPart()
		if r.model and r.model.Parent and not r.busy then
			if root then            -- put the player safely on the ground below the ship
				local g = groundBelow(r.model.PrimaryPart.Position, {lp.Character, r.model})
				if g then root.CFrame = CF(g + V(0, 4, 0)) end
			end
			if r.conn then r.conn:Disconnect() r.conn = nil end
			for _, d in ipairs(r.model:GetDescendants()) do
				if d:IsA("BasePart") then
					d.CanCollide = false
					TweenService:Create(d, TweenInfo.new(1.1), {Transparency = 1}):Play()
				end
			end
			task.wait(1.2)
		end
		cleanup()
		cameraRestore()
		setStatus(r.id, "Idle")
	end

	local function doSummon(id)
		if rec then setStatus(id, "You already have a vehicle. Despawn it first.", REDC) return end
		if FC and FC.active then setStatus(id, "Turn off Freecam first", REDC) return end
		if not rootPart() then return end
		if os.clock() - lastSummon < 4 then return end
		lastSummon = os.clock()
		local r = {busy = true, id = id}
		rec = r
		setStatus(id, "Summoning...", MUTED)
		task.spawn(function()
			local ok1, err = pcall(runSummon, r)
			if not ok1 then
				warn("[BONA Summon] " .. tostring(err))
				cleanup()
				cameraRestore()
				setStatus(id, "Error: try again", REDC)
				toast(false, "Not work")
			end
		end)
	end

	---------------------------------------------------------------- THE SUMMON TAB (hub style)
	local pS = addTab("SUMMON")

	pad = new("Frame", {Name = "BONA_ShipPad", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -16, 1, -130),
		Size = UDim2.new(0, 190, 0, 56), BackgroundTransparency = 1, Visible = false}, gui)
	local function holdButton(parent, text, key, val, round)
		local b = new("TextButton", {Text = text, Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = WHITE, AutoButtonColor = false,
			BackgroundColor3 = round and INK or WHITE, BackgroundTransparency = round and 0.25 or 0.9}, parent)
		corner(b, round and 28 or 8); stroke(b, round and 0.45 or 0.75, round and BLUE or WHITE)
		local function isPress(i) return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch end
		b.InputBegan:Connect(function(i) if isPress(i) then hold[key] = val end end)
		b.InputEnded:Connect(function(i) if isPress(i) and hold[key] == val then hold[key] = 0 end end)
		b.MouseLeave:Connect(function() if hold[key] == val then hold[key] = 0 end end)
		return b
	end
	padUp = holdButton(pad, "UP", "Rise", 1, true)
	padUp.Size, padUp.Position = UDim2.new(0, 56, 0, 56), UDim2.new(0, 0, 0, 0)
	padDown = holdButton(pad, "DOWN", "Rise", -1, true)
	padDown.Size, padDown.Position = UDim2.new(0, 56, 0, 56), UDim2.new(0, 66, 0, 0)
	padAux = holdButton(pad, "FIRE", "Aux", 1, true)
	padAux.Size, padAux.Position, padAux.Visible = UDim2.new(0, 56, 0, 56), UDim2.new(0, 132, 0, 0), false

	local AIR = {{"FORWARD", "Throttle", 1}, {"LEFT", "Steer", -1}, {"RIGHT", "Steer", 1}, {"BACK", "Throttle", -1}, {"ASCEND", "Rise", 1}, {"DESCEND", "Rise", -1}}
	local GROUND = {{"GAS", "Throttle", 1}, {"LEFT", "Steer", -1}, {"RIGHT", "Steer", 1}, {"BRAKE / REVERSE", "Throttle", -1}, {"HANDBRAKE", "Aux", 1}}
	local DRAGON_HOLDS = {AIR[1], AIR[2], AIR[3], AIR[4], AIR[5], AIR[6], {"FIRE", "Aux", 1}}
	local VEHICLES = {
		{id = "Dragon", name = "DRAGON", icon = "98218034436456", labels = {"MOUNT", "RIDE", "DISMOUNT"}, holds = DRAGON_HOLDS, land = true,
			note = "Eastern dragon. Hold the buttons, or WASD / joystick. E up, Q down, F fire. LAND to rest."},
		{id = "UFO", name = "UFO", icon = "87412317685854", labels = {"BOARD", "TAKE HELM", "LEAVE HELM"}, holds = AIR,
			note = "Coder mode summons it. The Driver AI can fly it, or you can."},
		{id = "PirateShip", name = "PIRATE SHIP", icon = "83995100553930", labels = {"BOARD", "TAKE HELM", "LEAVE HELM"}, holds = AIR,
			note = "Hold the buttons, or WASD / joystick. E = up, Q = down."},
		{id = "CruiseShip", name = "CRUISE SHIP", icon = "87110567187540", labels = {"BOARD", "TAKE HELM", "LEAVE HELM"}, holds = AIR,
			note = "A big liner with pools, water slides and deck chairs for your friends. Hold the buttons, or WASD / joystick."},
		{id = "Supercar", name = "SUPERCAR", icon = "121065933462582", labels = {"GET IN", "DRIVE", "GET OUT"}, holds = GROUND,
			note = "WASD / joystick. Space = handbrake."},
		{id = "Motorcycle", name = "MOTORCYCLE", icon = "102930322246035", labels = {"GET ON", "RIDE", "GET OFF"}, holds = GROUND,
			note = "WASD / joystick. Space = brake. It leans in turns."},
	}
	local function btnPair(parent, items)
		local r = new("Frame", {Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1}, parent)
		new("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6)}, r)
		for _, it in ipairs(items) do
			local b = new("TextButton", {Text = it[1], Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = WHITE,
				BackgroundColor3 = it.color or WHITE, BackgroundTransparency = it.color and 0.2 or 0.9, AutoButtonColor = false,
				Size = UDim2.new(1 / #items, -(6 * (#items - 1)) / #items, 1, 0)}, r)
			corner(b, 10); stroke(b, 0.7, it.color and BLUE or WHITE)
			b.Activated:Connect(it[2])
		end
	end
	local function fixOrder(card)
		local l = card:FindFirstChildOfClass("UIListLayout")
		if l then l.SortOrder = Enum.SortOrder.LayoutOrder end
		local n = 0
		for _, c in ipairs(card:GetChildren()) do
			if c:IsA("GuiObject") then
				n += 1
				c.LayoutOrder = n
			end
		end
	end
	for _, v in ipairs(VEHICLES) do
		local card = listCard(pS, v.name)
		local head = row(card, 32)
		new("ImageLabel", {Image = "rbxassetid://" .. v.icon, ImageColor3 = BLUE, BackgroundTransparency = 1, BorderSizePixel = 0,
			ScaleType = Enum.ScaleType.Fit, Position = UDim2.new(0, 8, 0, 4), Size = UDim2.new(0, 24, 0, 24)}, head)
		statusLabels[v.id] = txt(head, "Idle", UDim2.new(0, 42, 0, 0), UDim2.new(1, -50, 1, 0), {color = MUTED, size = 12})
		btnPair(card, {{"SUMMON", function() doSummon(v.id) end, color = BLUE2},
			{"DESPAWN", function() task.spawn(despawn) end, color = Color3.fromRGB(190, 60, 80)}})
		btnPair(card, {{v.labels[1], boardShip}, {v.labels[2], takeHelm}, {v.labels[3], function()
			leaveHelm()
			setStatus(v.id, "Dismounted", MUTED)
		end}})
		if v.land then
			btnPair(card, {{"LAND  (rest on the ground)", function()
				if rec and rec.controller and rec.controller.RequestLand then rec.controller.RequestLand() end
			end}})
		end
		local grid = new("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1}, card)
		new("UIGridLayout", {CellSize = UDim2.new(1 / 3, -6, 0, 30), CellPadding = UDim2.new(0, 8, 0, 6), SortOrder = Enum.SortOrder.LayoutOrder}, grid)
		for i, c in ipairs(v.holds) do
			local b = holdButton(grid, c[1], c[2], c[3], false)
			b.LayoutOrder = i
		end
		txt(card, v.note, UDim2.new(), UDim2.new(1, 0, 0, 14), {color = MUTED, size = 10})
		fixOrder(card)
	end

	---------------------------------------------------------------- MULTIPLAYER  (same room code = see each other's vehicles, invite friends to ride)
	local SAVE = "BONA_Summon.json"
	local net = {on = false, url = "", room = "", name = lp.DisplayName, id = tostring(lp.UserId),
		players = {}, replicas = {}, holes = {}, inbox = {}, outInv = {}, ride = nil, rideWeld = nil, rows = "", gen = 0, known = {}, knownInit = false, banner = nil}
	pcall(function()
		if readfile and isfile and isfile(SAVE) then
			local d = HttpService:JSONDecode(readfile(SAVE))
			if type(d) == "table" then
				net.url, net.room = tostring(d.url or ""), tostring(d.room or "")
				if type(d.name) == "string" and d.name ~= "" then net.name = d.name:sub(1, 24) end
			end
		end
	end)
	local function saveNet()
		if writefile then pcall(writefile, SAVE, HttpService:JSONEncode({url = net.url, room = net.room, name = net.name})) end
	end
	local function num(x) return (type(x) == "number" and x == x and math.abs(x) < 1e6) and x or 0 end
	local function r3(x) return math.floor(num(x) * 1000 + 0.5) / 1000 end
	local function decodeCF(c)                      -- only numbers are accepted from the relay, never code
		if type(c) ~= "table" then return nil end
		local p, l, u = V(num(c[1]), num(c[2]), num(c[3])), V(num(c[4]), num(c[5]), num(c[6])), V(num(c[7]), num(c[8]), num(c[9]))
		if l.Magnitude < 0.5 or u.Magnitude < 0.5 or math.abs(l.Unit:Dot(u.Unit)) > 0.99 then return nil end
		return CFrame.lookAt(p, p + l.Unit, u.Unit)
	end
	local mpStatusLbl, mpList
	local renderMP, leaveRide
	local function mpStatus(text, color)
		if mpStatusLbl then mpStatusLbl.Text, mpStatusLbl.TextColor3 = text, color or MUTED end
	end

	-- what I send: my vehicle (position + animation numbers), my black hole, and which seat I ride in
	local function myState()
		local st = {}
		local r = rec
		if r then
			if r.hole and r.holePos and r.hole.isAlive() then
				st.hole = {r3(r.holePos.X), r3(r.holePos.Y), r3(r.holePos.Z), r3(r.hole.getSize())}
			end
			if r.model and r.model.Parent and r.model.PrimaryPart then
				local cf = r.model.PrimaryPart.CFrame
				local p, l, u = cf.Position, cf.LookVector, cf.UpVector
				st.v = r.id
				st.cf = {r3(p.X), r3(p.Y), r3(p.Z), r3(l.X), r3(l.Y), r3(l.Z), r3(u.X), r3(u.Y), r3(u.Z)}
				local c = r.controller
				if c then
					st.ph, st.sp, st.sn, st.sv = r3(c.phase or 0), r3(c.speed or 0), r3(c.spin or 0), r3(c.steerV or 0)
					st.amp, st.fire = r3(c.amp or 1), c.firing and 1 or 0
				else
					st.ph, st.amp = r3(os.clock() * 3.2), 1          -- still flying in
				end
			end
		end
		if net.ride then st.ride = {h = net.ride.host, s = net.ride.seat} end
		return st
	end

	-- Firebase Realtime Database: one JSON node per room, one child per player, under /rooms/<room>/
	local function fbBase()
		local base = net.url:gsub("%s+", ""):gsub("/+$", "")
		if not base:match("^https?://") then base = "https://" .. base end
		return base
	end
	local function fbReq(method, path, body)
		local req = request or http_request or (syn and syn.request) or (http and http.request)
		if not req then return nil, "this executor has no request function" end
		local url = fbBase() .. "/" .. path .. ".json"
		local ok1, res = pcall(req, {Url = url, Method = method, Headers = {["Content-Type"] = "application/json"},
			Body = body and HttpService:JSONEncode(body) or nil})
		if not ok1 then return nil, tostring(res) end
		if not res.StatusCode or res.StatusCode < 200 or res.StatusCode >= 300 then return nil, "database said " .. tostring(res.StatusCode) end
		if res.Body == nil or res.Body == "" or res.Body == "null\n" then return nil end
		local okj, data = pcall(function() return HttpService:JSONDecode(res.Body) end)
		if not okj then return nil, "bad answer from the database" end
		return data
	end
	local function relay(body)
		-- write my row, then read everyone else's rows in the same room
		local _, werr = fbReq("PUT", "rooms/" .. net.room .. "/players/" .. net.id, {name = body.me.name, state = body.state, t = os.time()})
		if werr then return nil, werr end
		if #body.inv > 0 then
			for _, iv in ipairs(body.inv) do
				fbReq("PUT", "rooms/" .. net.room .. "/invites/" .. iv.to .. "/" .. net.id, {fromName = body.me.name, vid = iv.vid, t = os.time()})
			end
		end
		local room, rerr = fbReq("GET", "rooms/" .. net.room)
		if rerr then return nil, rerr end
		room = room or {}
		local players, invites = {}, {}
		local now = os.time()
		for id, p in pairs(type(room.players) == "table" and room.players or {}) do
			if type(p) == "table" and id ~= net.id and now - (tonumber(p.t) or 0) < 7 then
				players[id] = {name = p.name, state = p.state}
			elseif type(p) == "table" and id ~= net.id then
				fbReq("DELETE", "rooms/" .. net.room .. "/players/" .. id)        -- stale player, over 7s old: clean up
			end
		end
		for fromId, iv in pairs(type(room.invites) == "table" and room.invites[net.id] or {}) do
			if type(iv) == "table" then
				invites[#invites + 1] = {from = fromId, fromName = iv.fromName, vid = iv.vid}
				fbReq("DELETE", "rooms/" .. net.room .. "/invites/" .. net.id .. "/" .. fromId)        -- delivered once
			end
		end
		return {t = now, players = players, invites = invites}
	end
	local function fbLeaveRoom()
		if net.room ~= "" then fbReq("DELETE", "rooms/" .. net.room .. "/players/" .. net.id) end
	end

	-- other players' vehicles: built locally, moved by physics toward the position the relay tells us
	local function removeHoleReplica(id)
		local h = net.holes[id]
		if h then h.destroy() net.holes[id] = nil end
	end
	local function removeReplica(id)
		local rp = net.replicas[id]
		if not rp then return end
		net.replicas[id] = nil
		local wasRiding = net.ride and net.ride.host == id
		if wasRiding then leaveRide(true) end
		if rp.model then rp.model:Destroy() end
		if wasRiding then                         -- the host vehicle is gone: put the passenger safely on the ground
			local root = rootPart()
			if root then
				local g = groundBelow(root.Position, {lp.Character})
				if g then root.CFrame = CF(g + V(0, 4, 0)) end
			end
			toast(false, "The ride ended")
		end
	end
	local function ensureReplica(id, st, cf)
		local rp = net.replicas[id]
		if rp and rp.vid ~= st.v then removeReplica(id) rp = nil end
		if rp then return rp end
		local def = DEFS[st.v]
		local model, info = def.build()
		local primary = model.PrimaryPart
		model:PivotTo(cf)
		model.Parent = workspace
		local att = Instance.new("Attachment")
		att.Parent = primary
		local ap = Instance.new("AlignPosition")
		ap.Mode, ap.Attachment0, ap.MaxForce, ap.MaxVelocity, ap.Responsiveness = Enum.PositionAlignmentMode.OneAttachment, att, math.huge, math.huge, 30
		ap.RigidityEnabled, ap.Position = false, cf.Position
		ap.Parent = primary
		local ao = Instance.new("AlignOrientation")
		ao.Mode, ao.Attachment0, ao.MaxTorque, ao.Responsiveness = Enum.OrientationAlignmentMode.OneAttachment, att, math.huge, 25
		ao.RigidityEnabled, ao.CFrame = false, cf.Rotation
		ao.Parent = primary
		local hubPart = model:FindFirstChild("HelmHub")
		local helm = hubPart and hubPart:FindFirstChild("HelmWeld")
		rp = {vid = st.v, model = model, info = info, ap = ap, ao = ao, helm = helm, helmC0 = helm and helm.C0,
			p1 = cf.Position, p2 = cf.Position, t1 = os.clock(), t2 = os.clock(), rot = cf.Rotation, s = st}
		net.replicas[id] = rp
		arriveEffects(cf.Position - V(0, info.hover, 0))
		return rp
	end
	local function stepReplicas()
		local now = os.clock()
		for id, rp in pairs(net.replicas) do
			if not rp.model.Parent or not rp.model.PrimaryPart then
				removeReplica(id)
			else
				local vel = (rp.t2 > rp.t1) and ((rp.p2 - rp.p1) / (rp.t2 - rp.t1)) or Vector3.zero
				if vel.Magnitude > 400 then vel = Vector3.zero end
				rp.ap.Position = rp.p2 + vel * math.min(now - rp.t2, 0.35)
				rp.ao.CFrame = rp.rot
				local s = rp.s
				if rp.vid == "Dragon" then
					rp.info.pose(num(s.ph), math.clamp(num(s.amp), 0, 2))
					if rp.info.fire then rp.info.fire.Enabled = num(s.fire) > 0.5 end
				elseif rp.info.wheels then
					local sa = -math.clamp(num(s.sv), -1, 1) * 0.5
					for _, w in ipairs(rp.info.wheels) do w.weld.C0 = w.c0 * ANG(0, w.front and sa or 0, 0) * ANG(num(s.sn), 0, 0) end
					if rp.info.steerJoint then rp.info.steerJoint.weld.C0 = rp.info.steerJoint.c0 * ANG(0, sa * 0.9, 0) end
				elseif rp.helm then
					rp.helm.C0 = rp.helmC0 * ANG(0, 0, -math.clamp(num(s.sv), -1, 1) * 1.6)
				end
			end
		end
	end

	-- riding as a passenger in somebody else's vehicle
	local function seatNames(model)
		local names = {}
		for _, c in ipairs(model:GetChildren()) do
			if c.Name:match("^PassengerSeat%d*$") then names[#names + 1] = c.Name end
		end
		table.sort(names)
		return names
	end
	leaveRide = function(silent)
		if net.rideWeld then net.rideWeld:Destroy() net.rideWeld = nil end
		if net.ride then
			net.ride = nil
			local h = humanoid()
			if h then h.Sit = false end
			if not silent then mpStatus("You left the ride", MUTED) end
		end
	end
	local function joinRide(hostId)
		local rp = net.replicas[hostId]
		if not rp then mpStatus("That vehicle is not visible yet. Try again in a moment.", REDC) return end
		local taken = {}
		for _, p in ipairs(net.players) do
			if type(p.ride) == "table" and p.ride.h == hostId then taken[tostring(p.ride.s)] = true end
		end
		local seatPart, seatName
		for _, name in ipairs(seatNames(rp.model)) do
			if not taken[name] then seatPart, seatName = rp.model:FindFirstChild(name), name break end
		end
		local root, h = rootPart(), humanoid()
		if not seatPart or not root or not h then mpStatus("No free seat", REDC) return end
		leaveHelm()
		leaveRide(true)
		root.CFrame = seatPart.CFrame * CF(0, 2.6, 0)
		local w = Instance.new("WeldConstraint")
		w.Part0, w.Part1 = seatPart, root
		w.Parent = root
		h.Sit = true
		net.rideWeld, net.ride = w, {host = hostId, seat = seatName}
		net.inbox[hostId] = nil
		net.rows = ""
		mpStatus("Riding! Tap LEAVE RIDE to get off.", GREENC)
	end

	-- animated pop-ups (they live inside the hub's own ScreenGui)
	local CHECK_ID = "93898873302694"
	local function copyCode()
		local setc = setclipboard or toclipboard or (Clipboard and Clipboard.set)
		if setc and net.room ~= "" then
			pcall(setc, net.room)
			toast(true, "Code copied")
		else
			toast(false, "Copy is not supported. Code: " .. net.room)
		end
	end
	local function popIn(f, y)
		f.Position = UDim2.new(0.5, 0, 0, -150)
		TweenService:Create(f, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Position = UDim2.new(0.5, 0, 0, y)}):Play()
	end
	local function popOut(f)
		local tw = TweenService:Create(f, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {Position = UDim2.new(0.5, 0, 0, -170)})
		tw:Play()
		tw.Completed:Connect(function() if f.Parent then f:Destroy() end end)
	end
	local function popButton(parent, text, color, pos, size, cb)
		local b = new("TextButton", {Text = text, Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = WHITE, BackgroundColor3 = color,
			BackgroundTransparency = 0.1, AutoButtonColor = false, Position = pos, Size = size}, parent)
		corner(b, 10)
		b.Activated:Connect(cb)
		return b
	end
	-- "lobby done" animation: a green check pops in with an expanding ring, the code is shown big
	local function lobbyBanner(title, code)
		local old = gui:FindFirstChild("BONA_LobbyBanner")
		if old then old:Destroy() end
		local f = new("Frame", {Name = "BONA_LobbyBanner", AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.new(0, 310, 0, 92), BackgroundColor3 = INK,
			BackgroundTransparency = 0.05, BorderSizePixel = 0, ZIndex = 60}, gui)
		corner(f, 18)
		new("UIStroke", {Color = GREENC, Thickness = 2, Transparency = 0.15}, f)
		local ring = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 46, 0.5, 0), Size = UDim2.new(0, 46, 0, 46), BackgroundTransparency = 1}, f)
		corner(ring, 60)
		local rs = new("UIStroke", {Color = GREENC, Thickness = 3, Transparency = 0}, ring)
		TweenService:Create(ring, TweenInfo.new(1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Size = UDim2.new(0, 96, 0, 96)}):Play()
		TweenService:Create(rs, TweenInfo.new(1.1), {Transparency = 1}):Play()
		local badge = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 46, 0.5, 0), Size = UDim2.new(0, 0, 0, 0),
			BackgroundColor3 = GREENC, BorderSizePixel = 0}, f)
		corner(badge, 60)
		new("ImageLabel", {Image = "rbxassetid://" .. CHECK_ID, ImageColor3 = INK, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0.62, 0, 0.62, 0)}, badge)
		TweenService:Create(badge, TweenInfo.new(0.55, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Size = UDim2.new(0, 46, 0, 46)}):Play()
		txt(f, title, UDim2.new(0, 84, 0, 8), UDim2.new(1, -96, 0, 18), {font = Enum.Font.GothamBold, size = 13, color = WHITE})
		txt(f, code, UDim2.new(0, 84, 0, 26), UDim2.new(1, -96, 0, 32), {font = Enum.Font.GothamBold, size = 26, color = BLUE})
		popButton(f, "COPY CODE", BLUE2, UDim2.new(0, 84, 1, -26), UDim2.new(0, 110, 0, 20), copyCode)
		popIn(f, 14)
		task.delay(5.5, function() if f.Parent then popOut(f) end end)
	end
	-- invite notification with ACCEPT / CANCEL and a 30 second timer bar
	local function inviteCard(id, iv)
		local key = "BONA_Invite_" .. id
		local old = gui:FindFirstChild(key)
		if old then old:Destroy() end
		local slot = 0
		for _, c in ipairs(gui:GetChildren()) do
			if c.Name:match("^BONA_Invite_") then slot += 1 end
		end
		local f = new("Frame", {Name = key, AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.new(0, 330, 0, 100), BackgroundColor3 = INK,
			BackgroundTransparency = 0.05, BorderSizePixel = 0, ClipsDescendants = true, ZIndex = 70}, gui)
		corner(f, 18)
		new("UIStroke", {Color = BLUE, Thickness = 2, Transparency = 0.2}, f)
		txt(f, iv.name .. " invites you to ride", UDim2.new(0, 14, 0, 8), UDim2.new(1, -28, 0, 18), {font = Enum.Font.GothamBold, size = 13, color = WHITE})
		txt(f, string.upper(iv.vid) .. "  -  sit next to them", UDim2.new(0, 14, 0, 28), UDim2.new(1, -28, 0, 16), {size = 10, color = MUTED})
		local function dismiss() if f.Parent then popOut(f) end end
		popButton(f, "ACCEPT", Color3.fromRGB(46, 160, 100), UDim2.new(0, 14, 1, -44), UDim2.new(0.5, -20, 0, 30), function()
			dismiss()
			joinRide(id)
		end)
		popButton(f, "CANCEL", Color3.fromRGB(190, 60, 80), UDim2.new(0.5, 6, 1, -44), UDim2.new(0.5, -20, 0, 30), function()
			net.inbox[id] = nil
			net.rows = ""
			renderMP()
			dismiss()
		end)
		local bar = new("Frame", {Position = UDim2.new(0, 0, 1, -4), Size = UDim2.new(1, 0, 0, 4), BackgroundColor3 = BLUE, BorderSizePixel = 0}, f)
		TweenService:Create(bar, TweenInfo.new(30, Enum.EasingStyle.Linear), {Size = UDim2.new(0, 0, 0, 4)}):Play()
		popIn(f, 14 + slot * 108)
		task.delay(30, function()
			if f.Parent then
				net.inbox[id] = nil
				dismiss()
			end
		end)
	end

	-- what the relay tells me
	local function applySnapshot(data)
		local seen, list = {}, {}
		for id, p in pairs(type(data.players) == "table" and data.players or {}) do
			if type(id) == "string" and type(p) == "table" and id ~= net.id then
				seen[id] = true
				local st = type(p.state) == "table" and p.state or {}
				local vid = (type(st.v) == "string" and DEFS[st.v]) and st.v or nil
				list[#list + 1] = {id = id, name = tostring(p.name or "?"):sub(1, 24), vid = vid, ride = st.ride}
				local cf = vid and decodeCF(st.cf)
				if cf then
					local rp = ensureReplica(id, st, cf)
					rp.p1, rp.t1 = rp.p2, rp.t2
					rp.p2, rp.t2 = cf.Position, os.clock()
					rp.rot, rp.s = cf.Rotation, st
				else
					removeReplica(id)
				end
				if type(st.hole) == "table" then
					local hp = V(num(st.hole[1]), num(st.hole[2]), num(st.hole[3]))
					local hole = net.holes[id]
					if not hole then
						local root = rootPart()
						local face = root and (root.Position - hp) or V(0.3, -0.2, 0.9)
						hole = makeHole(hp, face.Magnitude > 0.5 and face.Unit or V(0.3, -0.2, 0.9))
						net.holes[id] = hole
					end
					hole.setSize(math.clamp(num(st.hole[4]), 0, 200))
				else
					removeHoleReplica(id)
				end
			end
		end
		for id in pairs(net.replicas) do if not seen[id] then removeReplica(id) end end
		for id in pairs(net.holes) do if not seen[id] then removeHoleReplica(id) end end
		for _, p in ipairs(list) do
			if net.knownInit and not net.known[p.id] then toast(true, p.name .. " joined the lobby") end
			net.known[p.id] = true
		end
		net.knownInit = true
		net.players = list
		for _, iv in ipairs(type(data.invites) == "table" and data.invites or {}) do
			if type(iv) == "table" and type(iv.from) == "string" and type(iv.vid) == "string" and DEFS[iv.vid] then
				net.inbox[iv.from] = {name = tostring(iv.fromName or "?"):sub(1, 24), vid = iv.vid, t = os.clock()}
				inviteCard(iv.from, net.inbox[iv.from])
			end
		end
	end

	local function syncOnce()
		local body = {room = net.room, me = {id = net.id, name = net.name}, state = myState(), inv = net.outInv}
		net.outInv = {}
		local data, err = relay(body)
		if data then
			applySnapshot(data)
			mpStatus("Connected. " .. (#net.players + 1) .. " player(s) in lobby " .. net.room, GREENC)
			renderMP()
			if net.banner then
				local b = net.banner
				net.banner = nil
				lobbyBanner(b == "create" and "LOBBY CREATED" or "JOINED LOBBY", net.room)
			end
		else
			mpStatus("Relay problem: " .. tostring(err), REDC)
		end
	end
	local function disconnect()
		net.on = false
		net.gen += 1
		net.known, net.knownInit = {}, false
		fbLeaveRoom()
		for id in pairs(net.replicas) do removeReplica(id) end
		for id in pairs(net.holes) do removeHoleReplica(id) end
		leaveRide(true)
		net.players, net.inbox, net.rows = {}, {}, ""
		renderMP()
		mpStatus("Not connected")
	end
	local urlBox, roomBox, nameBox
	local function randomCode()
		local chars = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
		local t = {}
		for i = 1, 6 do
			local k = math.random(1, #chars)
			t[i] = chars:sub(k, k)
		end
		return table.concat(t)
	end
	local function connect(code, mode)
		net.url = urlBox.Text:match("^%s*(.-)%s*$")
		net.name = nameBox.Text:match("^%s*(.-)%s*$"):sub(1, 24)
		if net.name == "" then net.name = lp.DisplayName end
		code = tostring(code or ""):upper():gsub("%s+", "")
		if net.url == "" then mpStatus("Type the relay address first", REDC) return end
		if #code < 3 then mpStatus("Type a lobby code (3+ characters)", REDC) return end
		if net.on then disconnect() end
		net.room, net.banner = code, mode
		roomBox.Text = code
		saveNet()
		net.on = true
		local gen = net.gen
		mpStatus("Connecting...")
		task.spawn(function()
			while net.on and net.gen == gen do
				local t0 = os.clock()
				pcall(syncOnce)
				task.wait(math.max(0.03, 0.12 - (os.clock() - t0)))
			end
		end)
	end
	local function inviteOne(id)
		if not rec or rec.busy or not rec.model or not rec.model.Parent then mpStatus("Summon a vehicle first, then invite", REDC) return end
		table.insert(net.outInv, {to = id, vid = rec.id})
		mpStatus("Invite sent", GREENC)
	end
	local function inviteAll()
		for _, p in ipairs(net.players) do inviteOne(p.id) end
	end

	-- the MULTIPLAYER card
	local mpCard = listCard(pS, "MULTIPLAYER  -  LOBBY")
	txt(mpCard, "Create a lobby and share the code, or join a friend's code.", UDim2.new(), UDim2.new(1, 0, 0, 14), {color = MUTED, size = 10})
	local function field(placeholder, text)
		local tb = new("TextBox", {PlaceholderText = placeholder, Text = text or "", Font = Enum.Font.Gotham, TextSize = 12, TextColor3 = WHITE,
			PlaceholderColor3 = MUTED, BackgroundColor3 = INK, BackgroundTransparency = 0.3, ClearTextOnFocus = false,
			TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, 0, 0, 32)}, mpCard)
		corner(tb, 8); stroke(tb, 0.7, BLUE)
		new("UIPadding", {PaddingLeft = UDim.new(0, 10)}, tb)
		return tb
	end
	urlBox = field("Firebase URL (https://xxx.firebasedatabase.app)", net.url)
	HubAPI.firebaseUrl = function() return net.url end
	nameBox = field("Your name", net.name)
	btnPair(mpCard, {{"CREATE LOBBY", function() connect(randomCode(), "create") end, color = BLUE2}, {"LEAVE LOBBY", disconnect}})
	roomBox = field("Lobby code to join", net.room)
	btnPair(mpCard, {{"JOIN LOBBY", function() connect(roomBox.Text, "join") end, color = BLUE2}, {"COPY CODE", copyCode}})
	mpStatusLbl = txt(mpCard, "Not connected", UDim2.new(), UDim2.new(1, 0, 0, 16), {color = MUTED, size = 11})
	mpList = new("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1}, mpCard)
	new("UIListLayout", {Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder}, mpList)
	btnPair(mpCard, {{"INVITE ALL", inviteAll}, {"LEAVE RIDE", function() leaveRide() end}})
	fixOrder(mpCard)

	renderMP = function()
		for id, iv in pairs(net.inbox) do
			if os.clock() - iv.t > 90 then net.inbox[id] = nil end
		end
		local key = {tostring(rec ~= nil and not rec.busy)}
		for _, p in ipairs(net.players) do key[#key + 1] = p.id .. tostring(p.vid) end
		for id in pairs(net.inbox) do key[#key + 1] = "i" .. id end
		local k = table.concat(key, "|")
		if k == net.rows then return end
		net.rows = k
		for _, c in ipairs(mpList:GetChildren()) do if c:IsA("Frame") then c:Destroy() end end
		local order = 0
		local function mkRow(text, buttons)
			order += 1
			local r = new("Frame", {LayoutOrder = order, Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = WHITE, BackgroundTransparency = 0.93, BorderSizePixel = 0}, mpList)
			corner(r, 8)
			txt(r, text, UDim2.new(0, 10, 0, 0), UDim2.new(1, -20 - #buttons * 76, 1, 0), {size = 11})
			for i, b in ipairs(buttons) do
				local btn = new("TextButton", {Text = b[1], Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = WHITE, BackgroundColor3 = b[3] or BLUE2,
					BackgroundTransparency = 0.25, AutoButtonColor = false, AnchorPoint = Vector2.new(1, 0.5),
					Position = UDim2.new(1, -6 - (#buttons - i) * 74, 0.5, 0), Size = UDim2.new(0, 68, 0, 24)}, r)
				corner(btn, 8)
				btn.Activated:Connect(b[2])
			end
		end
		for id, iv in pairs(net.inbox) do
			mkRow(iv.name .. " invites you (" .. iv.vid .. ")", {{"ACCEPT", function() joinRide(id) end},
				{"DECLINE", function() net.inbox[id] = nil net.rows = "" renderMP() end, Color3.fromRGB(190, 60, 80)}})
		end
		for _, p in ipairs(net.players) do
			mkRow(p.name .. (p.vid and ("  -  " .. p.vid) or ""), {{"INVITE", function() inviteOne(p.id) end}})
		end
	end
	renderMP()

	local mpConn = RunService.Heartbeat:Connect(stepReplicas)
	local function mpShutdown()
		mpConn:Disconnect()
		disconnect()
	end

	HubAPI.arriveFx = arriveEffects              -- the Teamer tab reuses the arrival effect
	HubAPI.summon = doSummon                     -- the Phone (Coder mode) summons the UFO
	HubAPI.despawn = function() task.spawn(despawn) end
	HubAPI.vehicle = function() return rec end
	HubAPI.summonPage = pS
	gui.Destroying:Connect(function()
		mpShutdown()
		cleanup()
		if camState.on then cameraEnd() end
	end)
end
do
	local ok, err = pcall(BONA_initSummon)
	if not ok then warn("[BONA] Summon failed to load: " .. tostring(err)) end
end

local function BONA_initTeamer()
	local HttpService = game:GetService("HttpService")
	local GREENC, REDC = Color3.fromRGB(120, 230, 165), Color3.fromRGB(255, 120, 130)
	local V, CF = Vector3.new, CFrame.new
	local SAVE = "BONA_Teamer.json"
	local data = {friends = {}, custom = {}}
	pcall(function()
		if readfile and isfile and isfile(SAVE) then
			local d = HttpService:JSONDecode(readfile(SAVE))
			if type(d) == "table" then
				if type(d.friends) == "table" then data.friends = d.friends end
				if type(d.custom) == "table" then data.custom = d.custom end
			end
		end
	end)
	local function save()
		if writefile then pcall(writefile, SAVE, HttpService:JSONEncode(data)) end
	end
	local function toast(ok, msg) if PopupHub.show then PopupHub.show(ok, msg) end end
	local function myRoot() local c = lp.Character return c and c:FindFirstChild("HumanoidRootPart") end

	---------------------------------------------------------------- the friends and what they remember
	local DEFAULTS = {
		{name = "Nova", persona = "cheerful, encouraging and curious, loves light jokes", color = Color3.fromRGB(255, 120, 200)},
		{name = "Blaze", persona = "a competitive hype-man who talks like a gamer and pushes you to win", color = Color3.fromRGB(255, 140, 40)},
		{name = "Sage", persona = "a calm, wise strategist who gives clear tips", color = Color3.fromRGB(90, 200, 255)},
	}
	local function friendList()
		local list = {}
		for _, f in ipairs(DEFAULTS) do list[#list + 1] = f end
		for _, c in ipairs(data.custom) do
			if type(c) == "table" and type(c.name) == "string" then
				list[#list + 1] = {name = c.name, persona = tostring(c.persona or "friendly"), custom = true,
					color = Color3.fromRGB(tonumber(c.r) or 120, tonumber(c.g) or 220, tonumber(c.b) or 160)}
			end
		end
		return list
	end
	local function findFriend(name)
		for _, f in ipairs(friendList()) do if f.name == name then return f end end
	end
	local function mem(name)
		local m = data.friends[name]
		if type(m) ~= "table" then
			m = {notes = {}, hist = {}}
			data.friends[name] = m
		end
		if type(m.notes) ~= "table" then m.notes = {} end
		if type(m.hist) ~= "table" then m.hist = {} end
		return m
	end
	local state = {connected = false, active = {}, selected = "Nova"}
	local renderFriends, renderPlayers, addLog, reloadLog
	local logBox, chatTitle, connStatus, friendsList, playersList

	local function esc(s) return (tostring(s):gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;")) end
	local function rgbStr(c) return string.format("rgb(%d,%d,%d)", math.floor(c.R * 255), math.floor(c.G * 255), math.floor(c.B * 255)) end
	local function setConn(text, color)
		if connStatus then connStatus.Text, connStatus.TextColor3 = text, color or MUTED end
	end

	---------------------------------------------------------------- the AI connection (uses the key from the AI tab)
	local function aiReady()
		local cfg = HubAPI.aiCfg
		if not HubAPI.aiAsk or not cfg then return false, "The AI tab did not load" end
		local free = (cfg.provider == "free")
		if (free and cfg.freeKey == "") or (not free and cfg.key == "") then return false, "Add your API key in the AI tab first" end
		return true
	end
	local function askQuick(system, messages, maxTokens)          -- plain answer, no tools, no slow thinking
		local cfg = HubAPI.aiCfg
		local old = cfg.thinkHard
		cfg.thinkHard = false
		local reply, err = HubAPI.aiAsk(system, messages, false, maxTokens)
		cfg.thinkHard = old
		return reply, err
	end

	---------------------------------------------------------------- the friend in the game (a local teammate that follows you)
	local ANIM = {idle = 507766666, walk = 507777826, jump = 507765000, wave = 507770239, dance = 507771019, cheer = 507770677}
	local function buildModel(f)
		local model
		pcall(function()
			local d = Instance.new("HumanoidDescription")
			for _, prop in ipairs({"HeadColor", "TorsoColor", "LeftArmColor", "RightArmColor", "LeftLegColor", "RightLegColor"}) do d[prop] = f.color end
			model = Players:CreateHumanoidModelFromDescription(d, Enum.HumanoidRigType.R15)
		end)
		if not model then
			pcall(function()
				local c = lp.Character
				c.Archivable = true
				model = c:Clone()
				for _, d in ipairs(model:GetDescendants()) do
					if d:IsA("LuaSourceContainer") then d:Destroy() end
				end
			end)
		end
		return model
	end
	local function say(rec, text)
		rec.bubble.Text, rec.bubble.Visible = text, true
		rec.token = (rec.token or 0) + 1
		local tok = rec.token
		task.delay(math.clamp(#text / 14, 3, 9), function()
			if rec.token == tok and rec.bubble.Parent then rec.bubble.Visible = false end
		end)
	end
	local function doAction(rec, a)
		local root = myRoot()
		if a == "follow" or a == "stay" then
			rec.mode = a
			if a == "stay" then rec.hum:MoveTo(rec.root.Position) end
		elseif a == "come" and root then
			rec.mode = "follow"
			rec.model:PivotTo(root.CFrame * CF(rec.side * 4, 0, 5))
		elseif a == "jump" then
			rec.hum.Jump = true
		elseif (a == "wave" or a == "dance" or a == "cheer") and rec.anims[a] then
			rec.anims[a]:Play()
			if a == "dance" then task.delay(8, function() if rec.anims.dance then rec.anims.dance:Stop() end end) end
		end
	end
	local function step(rec, dt)
		local mr = myRoot()
		if not mr or not rec.model.Parent then return end
		local pos, mine = rec.root.Position, mr.Position
		local dist = (pos - mine).Magnitude
		if dist > 90 then rec.model:PivotTo(mr.CFrame * CF(rec.side * 4, 0, 5)) return end
		rec.t = (rec.t or 0) + dt
		local moving = false
		if rec.mode == "follow" and dist > 9 then
			moving = true
			if rec.t > 0.25 then
				rec.t = 0
				rec.hum:MoveTo((mr.CFrame * CF(rec.side * 4, 0, 5)).Position)
			end
		elseif rec.mode == "follow" and rec.hum.MoveDirection.Magnitude < 0.1 then      -- standing next to you: look at you
			rec.root.CFrame = rec.root.CFrame:Lerp(CFrame.lookAt(pos, V(mine.X, pos.Y, mine.Z)), math.min(1, dt * 4))
		end
		local speed = (rec.root.AssemblyLinearVelocity * V(1, 0, 1)).Magnitude
		local a = rec.anims
		if a.walk and a.idle then
			if speed > 2 and not a.walk.IsPlaying then a.walk:Play() a.idle:Stop() end
			if speed <= 2 and a.walk.IsPlaying then a.walk:Stop() a.idle:Play() end
		end
		if moving and speed < 1.5 then rec.stuck = (rec.stuck or 0) + dt else rec.stuck = 0 end
		if rec.stuck > 0.8 then
			rec.hum.Jump = true
			rec.stuck = 0
		end
	end
	local function dismiss(name)
		local rec = state.active[name]
		if not rec then return end
		state.active[name] = nil
		if rec.conn then rec.conn:Disconnect() end
		if rec.model then rec.model:Destroy() end
	end
	local function summon(f)
		if not state.connected then toast(false, "Tap CONNECT AI FRIENDS first") return end
		if state.active[f.name] then return end
		local mr = myRoot()
		if not mr then return end
		local model = buildModel(f)
		local hum = model and model:FindFirstChildOfClass("Humanoid")
		local root = model and model:FindFirstChild("HumanoidRootPart")
		local head = model and model:FindFirstChild("Head")
		if not hum or not root or not head then
			if model then model:Destroy() end
			toast(false, "Could not build the friend")
			return
		end
		model.Name = "BONA_Friend_" .. f.name
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		hum.WalkSpeed = 18
		local side = (math.random() < 0.5) and -1 or 1
		model:PivotTo(mr.CFrame * CF(side * 4, 0, 5))
		model.Parent = workspace
		local bb = new("BillboardGui", {Name = "BONA_Tag", Adornee = head, Size = UDim2.new(0, 220, 0, 70), StudsOffset = V(0, 2.6, 0), AlwaysOnTop = true}, head)
		new("TextLabel", {Size = UDim2.new(1, 0, 0, 18), Position = UDim2.new(0, 0, 1, -18), BackgroundTransparency = 1, Font = Enum.Font.GothamBold,
			TextSize = 14, TextColor3 = f.color, TextStrokeTransparency = 0.4, Text = f.name}, bb)
		local bubble = new("TextLabel", {AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -20), Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = INK, BackgroundTransparency = 0.1, Font = Enum.Font.Gotham, TextSize = 12,
			TextColor3 = WHITE, TextWrapped = true, Visible = false, Text = ""}, bb)
		corner(bubble, 8)
		new("UIPadding", {PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6)}, bubble)
		local anims = {}
		local animator = hum:FindFirstChildOfClass("Animator")
		if animator and hum.RigType == Enum.HumanoidRigType.R15 then
			for name, id in pairs(ANIM) do
				local an = Instance.new("Animation")
				an.AnimationId = "rbxassetid://" .. id
				local ok1, track = pcall(function() return animator:LoadAnimation(an) end)
				if ok1 and track then anims[name] = track end
			end
			if anims.idle then anims.idle.Looped = true anims.idle:Play() end
			if anims.walk then anims.walk.Looped = true end
			if anims.dance then anims.dance.Looped = true end
		end
		local rec = {model = model, hum = hum, root = root, f = f, mode = "follow", anims = anims, bubble = bubble, side = side}
		rec.conn = RunService.Heartbeat:Connect(function(dt) step(rec, dt) end)
		state.active[f.name] = rec
		if HubAPI.arriveFx then HubAPI.arriveFx(root.Position - V(0, 3, 0)) end
		say(rec, "Hey! I'm " .. f.name .. ". Let's play!")
		renderFriends()
	end

	---------------------------------------------------------------- talking (memory = recent chat + notes the friend saves itself)
	local function friendSystem(f)
		local m = mem(f.name)
		local names = {}
		for _, p in ipairs(Players:GetPlayers()) do names[#names + 1] = p.DisplayName end
		local s = "You are " .. f.name .. ", an AI friend and teammate who is playing a Roblox game with the user right now. Personality: " .. f.persona .. ". "
			.. "Always reply in English, in character, in 1 to 3 short sentences unless the user asks for a long answer. You can answer any question the user asks. "
			.. "You can act in the game by adding tags at the very end of your reply: [follow] [stay] [come] [jump] [wave] [dance] [cheer]. "
			.. "To save a lasting fact about the user or your friendship add [remember: short fact]. Never explain the tags. "
			.. "Players in this server: " .. table.concat(names, ", ") .. "."
		if #m.notes > 0 then s ..= "\nThings you remember:\n- " .. table.concat(m.notes, "\n- ") end
		return s
	end
	local ACTIONS = {follow = true, stay = true, come = true, jump = true, wave = true, dance = true, cheer = true}
	local function handleTags(f, text)                    -- the only things the AI can do: a fixed list of safe actions
		local m = mem(f.name)
		for fact in text:gmatch("%[remember:%s*(.-)%]") do
			fact = fact:sub(1, 160)
			local dup = false
			for _, n in ipairs(m.notes) do if n:lower() == fact:lower() then dup = true end end
			if not dup and fact ~= "" then
				table.insert(m.notes, fact)
				while #m.notes > 40 do table.remove(m.notes, 1) end
			end
		end
		local rec = state.active[f.name]
		for tag in text:gmatch("%[(%a+)%]") do
			tag = tag:lower()
			if rec and ACTIONS[tag] then doAction(rec, tag) end
		end
		local clean = text:gsub("%[remember:.-%]", ""):gsub("%[%a+%]", "")
		return (clean:match("^%s*(.-)%s*$"))
	end
	local function talk(f, text)
		if not state.connected then addLog("system", "Tap CONNECT AI FRIENDS first.") return end
		local m = mem(f.name)
		table.insert(m.hist, {r = "user", t = text})
		while #m.hist > 16 do table.remove(m.hist, 1) end
		while m.hist[1] and m.hist[1].r ~= "user" do table.remove(m.hist, 1) end
		addLog("you", text)
		local msgs = {}
		for _, h in ipairs(m.hist) do msgs[#msgs + 1] = {role = (h.r == "user") and "user" or "assistant", content = tostring(h.t)} end
		local rec = state.active[f.name]
		if rec then say(rec, "...") end
		task.spawn(function()
			local reply, err = askQuick(friendSystem(f), msgs, 350)
			if reply then
				local clean = handleTags(f, reply)
				if clean == "" then clean = "..." end
				table.insert(m.hist, {r = "assistant", t = clean})
				save()
				if state.selected == f.name then addLog(f.name, clean) end
				local r2 = state.active[f.name]
				if r2 then say(r2, clean) end
			else
				table.remove(m.hist)
				save()
				addLog("system", "Error: " .. tostring(err))
				local r2 = state.active[f.name]
				if r2 then r2.bubble.Visible = false end
			end
		end)
	end

	---------------------------------------------------------------- THE TEAMER TAB
	local pT = addTab("Teamer")
	local function pair(parent, items)
		local r = new("Frame", {Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1}, parent)
		new("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6)}, r)
		for _, it in ipairs(items) do
			local b = new("TextButton", {Text = it[1], Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = WHITE,
				BackgroundColor3 = it.color or WHITE, BackgroundTransparency = it.color and 0.2 or 0.9, AutoButtonColor = false,
				Size = UDim2.new(1 / #items, -(6 * (#items - 1)) / #items, 1, 0)}, r)
			corner(b, 10); stroke(b, 0.7, it.color and BLUE or WHITE)
			b.Activated:Connect(it[2])
		end
		return r
	end
	local function field(parent, placeholder, text)
		local tb = new("TextBox", {PlaceholderText = placeholder, Text = text or "", Font = Enum.Font.Gotham, TextSize = 12, TextColor3 = WHITE,
			PlaceholderColor3 = MUTED, BackgroundColor3 = INK, BackgroundTransparency = 0.3, ClearTextOnFocus = false,
			TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, 0, 0, 32)}, parent)
		corner(tb, 8); stroke(tb, 0.7, BLUE)
		new("UIPadding", {PaddingLeft = UDim.new(0, 10)}, tb)
		return tb
	end
	local function fixOrder(card)
		local l = card:FindFirstChildOfClass("UIListLayout")
		if l then l.SortOrder = Enum.SortOrder.LayoutOrder end
		local n = 0
		for _, c in ipairs(card:GetChildren()) do
			if c:IsA("GuiObject") then
				n += 1
				c.LayoutOrder = n
			end
		end
	end
	local function miniButton(parent, text, color, x, w, cb)
		local b = new("TextButton", {Text = text, Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = WHITE, BackgroundColor3 = color,
			BackgroundTransparency = 0.2, AutoButtonColor = false, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, x, 0.5, 0), Size = UDim2.new(0, w, 0, 26)}, parent)
		corner(b, 8)
		b.Activated:Connect(cb)
		return b
	end

	-- 1) connection
	local connCard = listCard(pT, "AI FRIENDS  -  CONNECTION")
	txt(connCard, "Uses the API key from the AI tab (Claude or FreeLLMAPI).", UDim2.new(), UDim2.new(1, 0, 0, 14), {color = MUTED, size = 10})
	pair(connCard, {{"CONNECT AI FRIENDS", function()
		local ok1, why = aiReady()
		if not ok1 then setConn(why, REDC) toast(false, why) return end
		setConn("Connecting...")
		task.spawn(function()
			local reply, err = askQuick("Reply with a short friendly hello, 6 words at most.", {{role = "user", content = "hello"}}, 60)
			if reply then
				state.connected = true
				setConn("Connected. Your AI friends are online.", GREENC)
				toast(true, "AI friends connected")
				renderFriends()
			else
				setConn("Could not connect: " .. tostring(err), REDC)
				toast(false, "Not work")
			end
		end)
	end, color = BLUE2}, {"DISCONNECT", function()
		state.connected = false
		for name in pairs(state.active) do dismiss(name) end
		setConn("Not connected")
		renderFriends()
	end}})
	connStatus = txt(connCard, "Not connected", UDim2.new(), UDim2.new(1, 0, 0, 16), {color = MUTED, size = 11})
	fixOrder(connCard)

	-- 2) the friends
	local friendsCard = listCard(pT, "YOUR AI FRIENDS")
	friendsList = new("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1}, friendsCard)
	new("UIListLayout", {Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder}, friendsList)
	fixOrder(friendsCard)

	-- 3) talk
	local chatCard = listCard(pT, "TALK")
	chatTitle = chatCard:FindFirstChildOfClass("TextLabel")
	logBox = new("ScrollingFrame", {Size = UDim2.new(1, 0, 0, 190), BackgroundColor3 = INK, BackgroundTransparency = 0.4, BorderSizePixel = 0,
		ScrollBarThickness = 3, CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y}, chatCard)
	corner(logBox, 10)
	new("UIListLayout", {Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder}, logBox)
	new("UIPadding", {PaddingTop = UDim.new(0, 6), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), PaddingBottom = UDim.new(0, 6)}, logBox)
	local chatBox = field(chatCard, "Ask your friend anything...", "")
	local function send()
		local text = chatBox.Text:match("^%s*(.-)%s*$")
		if text == "" then return end
		chatBox.Text = ""
		local f = findFriend(state.selected)
		if f then talk(f, text) end
	end
	chatBox.FocusLost:Connect(function(enter) if enter then send() end end)
	local function quick(action)
		local rec = state.active[state.selected]
		if not rec then toast(false, "Summon " .. state.selected .. " first") return end
		doAction(rec, action)
	end
	pair(chatCard, {{"SEND", send, color = BLUE2}, {"FOLLOW", function() quick("follow") end}, {"STAY", function() quick("stay") end}, {"COME", function() quick("come") end}})
	pair(chatCard, {{"WAVE", function() quick("wave") end}, {"DANCE", function() quick("dance") end}, {"JUMP", function() quick("jump") end},
		{"MEMORY", function()
			local m = mem(state.selected)
			if #m.notes == 0 then addLog("system", state.selected .. " has not saved any notes yet.") return end
			addLog("system", state.selected .. " remembers: " .. table.concat(m.notes, "; "))
		end}})
	pair(chatCard, {{"CLEAR CHAT + MEMORY", function()
		local m = mem(state.selected)
		m.notes, m.hist = {}, {}
		save()
		reloadLog()
		addLog("system", state.selected .. " forgot everything.")
	end}})
	fixOrder(chatCard)

	-- 4) create your own friend
	local newCard = listCard(pT, "CREATE YOUR OWN AI FRIEND")
	local nameBox = field(newCard, "Name (up to 14 characters)", "")
	local personaBox = field(newCard, "Personality, e.g. funny pirate who loves treasure", "")
	pair(newCard, {{"ADD FRIEND", function()
		local name = nameBox.Text:match("^%s*(.-)%s*$"):gsub("[^%w ]", ""):sub(1, 14)
		local persona = personaBox.Text:match("^%s*(.-)%s*$"):sub(1, 120)
		if name == "" then toast(false, "Type a name first") return end
		if findFriend(name) then toast(false, "That name is already used") return end
		if persona == "" then persona = "friendly and helpful" end
		table.insert(data.custom, {name = name, persona = persona, r = math.random(90, 255), g = math.random(90, 255), b = math.random(90, 255)})
		save()
		nameBox.Text, personaBox.Text = "", ""
		renderFriends()
		toast(true, name .. " added")
	end, color = BLUE2}, {"REMOVE SELECTED", function()
		for i, c in ipairs(data.custom) do
			if c.name == state.selected then
				dismiss(c.name)
				table.remove(data.custom, i)
				data.friends[c.name] = nil
				state.selected = "Nova"
				save()
				reloadLog()
				renderFriends()
				return
			end
		end
		toast(false, "Only friends you created can be removed")
	end}})
	fixOrder(newCard)

	-- 5) everybody in the server
	local peopleCard = listCard(pT, "PLAYERS IN THIS SERVER")
	playersList = new("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1}, peopleCard)
	new("UIListLayout", {Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder}, playersList)
	fixOrder(peopleCard)

	---------------------------------------------------------------- drawing the lists
	addLog = function(who, text)
		if not logBox then return end
		local f = findFriend(who)
		local color = (who == "you") and BLUE or (f and f.color) or MUTED
		local label = (who == "you") and "You" or ((who == "system") and "" or who)
		local body = esc(text)
		local lbl = new("TextLabel", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Font = Enum.Font.Gotham,
			TextSize = 12, TextColor3 = (who == "system") and MUTED or WHITE, TextWrapped = true, RichText = true, TextXAlignment = Enum.TextXAlignment.Left,
			LayoutOrder = #logBox:GetChildren()}, logBox)
		lbl.Text = (label ~= "") and ('<font color="' .. rgbStr(color) .. '"><b>' .. esc(label) .. '</b></font>  ' .. body) or body
		task.defer(function() logBox.CanvasPosition = Vector2.new(0, 1e6) end)
	end
	reloadLog = function()
		for _, c in ipairs(logBox:GetChildren()) do if c:IsA("TextLabel") then c:Destroy() end end
		local m = mem(state.selected)
		for _, h in ipairs(m.hist) do addLog((h.r == "user") and "you" or state.selected, h.t) end
		if chatTitle then chatTitle.Text = "TALK TO " .. string.upper(state.selected) end
	end
	renderFriends = function()
		for _, c in ipairs(friendsList:GetChildren()) do if c:IsA("Frame") then c:Destroy() end end
		for i, f in ipairs(friendList()) do
			local r = new("Frame", {LayoutOrder = i, Size = UDim2.new(1, 0, 0, 58), BackgroundColor3 = WHITE, BackgroundTransparency = 0.93, BorderSizePixel = 0}, friendsList)
			corner(r, 10)
			local dot = new("Frame", {Position = UDim2.new(0, 10, 0.5, -14), Size = UDim2.new(0, 28, 0, 28), BackgroundColor3 = f.color, BorderSizePixel = 0}, r)
			corner(dot, 14)
			local on = state.active[f.name] ~= nil
			txt(r, f.name .. ((state.selected == f.name) and "   (talking)" or ""), UDim2.new(0, 48, 0, 6), UDim2.new(1, -170, 0, 16), {font = Enum.Font.GothamBold, size = 13, color = WHITE})
			txt(r, on and "In the game with you" or (state.connected and "Online" or "Offline - tap CONNECT"), UDim2.new(0, 48, 0, 24), UDim2.new(1, -170, 0, 14),
				{size = 10, color = on and GREENC or MUTED})
			txt(r, f.persona:sub(1, 40), UDim2.new(0, 48, 0, 39), UDim2.new(1, -170, 0, 14), {size = 9, color = MUTED})
			miniButton(r, on and "DISMISS" or "SUMMON", on and Color3.fromRGB(190, 60, 80) or BLUE2, -6, 76, function()
				if on then dismiss(f.name) renderFriends() else summon(f) end
			end)
			miniButton(r, "TALK", Color3.fromRGB(60, 110, 170), -88, 54, function()
				state.selected = f.name
				reloadLog()
				renderFriends()
			end)
		end
	end
	renderPlayers = function()
		for _, c in ipairs(playersList:GetChildren()) do if c:IsA("Frame") then c:Destroy() end end
		for i, p in ipairs(Players:GetPlayers()) do
			local r = new("Frame", {LayoutOrder = i, Size = UDim2.new(1, 0, 0, 44), BackgroundColor3 = WHITE, BackgroundTransparency = 0.93, BorderSizePixel = 0}, playersList)
			corner(r, 10)
			local img = new("ImageLabel", {Image = string.format("rbxthumb://type=AvatarHeadShot&id=%d&w=48&h=48", p.UserId), BackgroundColor3 = INK,
				Position = UDim2.new(0, 8, 0.5, -16), Size = UDim2.new(0, 32, 0, 32), BorderSizePixel = 0}, r)
			corner(img, 16)
			txt(r, p.DisplayName .. ((p == lp) and "  (you)" or ""), UDim2.new(0, 50, 0, 6), UDim2.new(1, -140, 0, 16), {font = Enum.Font.GothamBold, size = 12, color = WHITE})
			txt(r, "@" .. p.Name, UDim2.new(0, 50, 0, 23), UDim2.new(1, -140, 0, 14), {size = 10, color = MUTED})
			if p ~= lp then
				miniButton(r, "TELEPORT", BLUE2, -6, 78, function()
					local mine, theirs = myRoot(), p.Character and p.Character:FindFirstChild("HumanoidRootPart")
					if mine and theirs then mine.CFrame = theirs.CFrame * CF(0, 0, 4) else toast(false, "Not work") end
				end)
			end
		end
	end
	Players.PlayerAdded:Connect(function() task.defer(renderPlayers) end)
	Players.PlayerRemoving:Connect(function() task.defer(renderPlayers) end)
	reloadLog()
	renderFriends()
	renderPlayers()

	gui.Destroying:Connect(function()
		for name in pairs(state.active) do dismiss(name) end
	end)
end
do
	local ok, err = pcall(BONA_initTeamer)
	if not ok then warn("[BONA] Teamer failed to load: " .. tostring(err)) end
end

local function BONA_initPhone()
	local HttpService = game:GetService("HttpService")
	local V, CF = Vector3.new, CFrame.new
	local C3 = Color3.fromRGB
	local BG, PILL, SUB, BUBBLE, MBLUE = C3(0, 0, 0), C3(36, 36, 38), C3(150, 152, 156), C3(48, 48, 52), C3(10, 132, 255)
	local GREENC, REDC = C3(120, 230, 165), C3(255, 120, 130)
	local SAVE = "BONA_Phone.json"
	local W, H = 264, 372                       -- the phone window
	local ICON = {
		manager = "96754188164225", coder = "130150477351734", engineer = "112148279212860", driver = "87412317685854", narrator = "118759541854879",
		reporter = "97392696311902", checker = "80009010551347", user = "81589895647169", search = "121018724060431", chats = "127255077587058",
		people = "115398113982385", alerts = "134210267818039", menu = "77021539815611", send = "127751956873796", back = "102531941843733", plus = "111774323017047",
		close = "110786993356448", check = "93898873302694", save = "126116963775616", pin = "84279202219901", eye = "100033680381365", phone = "128804946640049", copy = "78979572434545",
		play = "135609604299893", add = "118514469915884", bot = "80451686744860",
	}

	---------------------------------------------------------------- the team (each member is one AI with its own memory)
	local COMMON = "Always answer in English. Keep replies short (1 to 3 sentences) unless you are writing code or the user asks for details. "
		.. "You are one member of an AI team inside a Roblox game. You can act by adding tags at the very end of your reply, one per line, and you never explain the tags. "
		.. "To save a lasting fact use [remember: short fact]. "
	local ROLES = {
		manager = {title = "Manager", color = C3(255, 170, 60), tokens = 450, chips = {"Find player ", "Status report", "Summon another coder"},
			desc = "Plans the work and gives tasks",
			sys = "You are the Manager. You plan, delegate and report. Teammates: coder (writes Luau scripts), engineer (reviews and fixes code, hard problems), driver (flies the UFO and goes to places), "
				.. "narrator (tells what the team has done), reporter (watches nearby players and their tools), checker (scans the game for tools, remotes and objects). "
				.. "Tags: [task: coder | what to do] gives a task to a teammate (coder, engineer, driver, narrator, reporter, checker); [summon: coder] adds one more teammate of that role (max 10 in total); "
				.. "[find: player name or object] finds a player or an object; [goto: player name] sends the driver to a player or to 'me'. Use [find: ...] whenever the user wants to locate someone or something."},
		coder = {title = "Coder", color = C3(80, 200, 120), tokens = 1500, chips = {"Write a script that ", "Add a button with an icon"},
			desc = "Writes Luau scripts",
			sys = "You are the Coder. You write Roblox Luau scripts for executors (client side) exactly as the user asks. Put the code in ONE ```lua block with a one line explanation before it. "
				.. "If you need an icon use the tag [icon: name]; if you need to know what the game contains (tools, remotes, prompts, objects) use [checker: what to look for]. "
				.. "When you use [icon: ...] or [checker: ...], output ONLY those tags in that reply, you will get the answer and then write your final reply. Never invent asset ids and never use loadstring on web links."},
		engineer = {title = "Engineer", color = C3(90, 170, 255), tokens = 1500, think = true, chips = {"Review the last script", "Fix this error: "},
			desc = "Thinks hard, fixes bugs",
			sys = "You are the Engineer. You think carefully about hard problems, review code for bugs and Luau/Roblox mistakes (200 local limit, nil indexing, missing services, yielding in events), "
				.. "and give the corrected code in ONE ```lua block. Be concise: a short list of what was wrong, then the code. You may use [checker: text] to look something up in the game."},
		driver = {title = "Driver", color = C3(255, 110, 90), tokens = 300, chips = {"Fly to ", "Come back to me", "Orbit me"},
			desc = "Flies the UFO anywhere",
			sys = "You are the Driver. You fly the user's UFO (it exists only while Coder mode is on). Tags: [goto: player name] flies to a player, [goto: me] comes back to the user, [follow: player name] keeps following, "
				.. "[orbit] circles around the user, [stop] or [land] holds position. Confirm what you do in one short sentence. If there is no UFO tell the user to turn on Coder mode."},
		narrator = {title = "Narrator", color = C3(190, 130, 255), tokens = 350, chips = {"What have you done so far?"},
			desc = "Tells what the team did",
			sys = "You are the Narrator. You tell the user what the team has done so far, in a short friendly way, using the event log you are given."},
		reporter = {title = "Reporter", color = C3(255, 90, 120), tokens = 300, chips = {"Who is near me?", "What tools do players hold?"},
			desc = "Warns about nearby players",
			sys = "You are the Reporter. You watch the players around the user and the tools they hold, and you warn the user at once when someone comes close. "
				.. "You are given the list of nearby players with distances. Tag: [find: player name] shows where a player is."},
		checker = {title = "Checker", color = C3(80, 220, 220), tokens = 450, chips = {"Scan the game", "My tools", "Find "},
			desc = "Scans tools and objects",
			sys = "You are the Checker. You know what the game contains (tools, remotes, prompts, objects) from the scan results you are given. Explain what exists and where. "
				.. "Tag: [checker: text] searches the game for something. You never help buy, steal or bypass paid items."},
	}
	local VALID = {task = true, summon = true, find = true, goto = true, follow = true, orbit = true, land = true, stop = true, checker = true, icon = true, remember = true}
	local DEFAULT_IDS = {"manager", "coder", "engineer", "driver", "narrator", "reporter", "checker"}

	local PH = {agents = {}, order = {}, contacts = {}, radius = 60, alertsOn = true, events = {}, conv = nil, open = false, lastCode = nil, custom = 0, uo = 0, reporterBanner = true, banners = true}
	local bannerSet, chatBannerSet
	local post, renderList, renderStories, appendBubble, refreshBadge, saveSoon, openConv, setTyping, renderPeople, renderAlerts, bannerCard

	local function myRoot() local c = lp.Character return c and c:FindFirstChild("HumanoidRootPart") end
	local function myHum() local c = lp.Character return c and c:FindFirstChildOfClass("Humanoid") end
	local function toast(ok, msg) if PopupHub.show then PopupHub.show(ok, msg) end end
	local function newAgent(id, role, name)
		local a = {id = id, role = role, name = name or ROLES[role].title, notes = {}, hist = {}, unread = 0, busy = false, t = 0}
		PH.agents[id] = a
		PH.order[#PH.order + 1] = id
		return a
	end

	---------------------------------------------------------------- saving the whole team
	local function save()
		if not writefile then return false end
		local d = {agents = {}, contacts = {}, radius = PH.radius, alertsOn = PH.alertsOn, custom = PH.custom, reporterBanner = PH.reporterBanner, banners = PH.banners}
		for _, id in ipairs(PH.order) do
			local a = PH.agents[id]
			local h = {}
			for i = math.max(1, #a.hist - 29), #a.hist do h[#h + 1] = {f = a.hist[i].f, t = a.hist[i].t, time = a.hist[i].time} end
			d.agents[#d.agents + 1] = {id = a.id, role = a.role, name = a.name, notes = a.notes, hist = h}
		end
		for _, c in ipairs(PH.contacts) do d.contacts[#d.contacts + 1] = {id = c.id, name = c.name, display = c.display, notes = c.notes, watch = c.watch} end
		return pcall(writefile, SAVE, HttpService:JSONEncode(d))
	end
	saveSoon = function()
		if PH.saving then return end
		PH.saving = true
		task.delay(2, function()
			PH.saving = false
			save()
		end)
	end
	local function load()
		for _, id in ipairs(PH.order) do PH.agents[id] = nil end
		PH.order, PH.contacts = {}, {}
		local d
		pcall(function()
			if readfile and isfile and isfile(SAVE) then d = HttpService:JSONDecode(readfile(SAVE)) end
		end)
		if type(d) == "table" then
			PH.radius = tonumber(d.radius) or 60
			PH.alertsOn = d.alertsOn ~= false
			PH.reporterBanner = d.reporterBanner ~= false
			PH.banners = d.banners ~= false
			PH.custom = tonumber(d.custom) or 0
			for _, x in ipairs(type(d.agents) == "table" and d.agents or {}) do
				if type(x) == "table" and ROLES[x.role] and type(x.id) == "string" and not PH.agents[x.id] then
					local a = newAgent(x.id, x.role, tostring(x.name or ROLES[x.role].title))
					a.notes = type(x.notes) == "table" and x.notes or {}
					for _, h in ipairs(type(x.hist) == "table" and x.hist or {}) do
						if type(h) == "table" and type(h.t) == "string" then a.hist[#a.hist + 1] = {f = tostring(h.f), t = h.t, time = tonumber(h.time) or 0} end
					end
					local last = a.hist[#a.hist]
					a.t = last and last.time or 0
				end
			end
			for _, c in ipairs(type(d.contacts) == "table" and d.contacts or {}) do
				if type(c) == "table" and tonumber(c.id) then
					PH.contacts[#PH.contacts + 1] = {id = tonumber(c.id), name = tostring(c.name), display = tostring(c.display or c.name),
						notes = type(c.notes) == "string" and c.notes or "", watch = c.watch == true}
				end
			end
		end
		for _, id in ipairs(DEFAULT_IDS) do                       -- the seven team members always exist
			if not PH.agents[id] then newAgent(id, id) end
		end
	end
	load()

	---------------------------------------------------------------- icon library (embedded + the full CSV if you put it in the executor workspace)
	local ICONS = {["house"]="98755624629571", ["settings"]="80758916183665", ["user"]="81589895647169", ["users"]="115398113982385", ["user-plus"]="118514469915884", ["search"]="121018724060431", ["bell"]="97392696311902", ["heart"]="116559368303288", ["star"]="136141469398409", ["lock"]="134724289526879", ["key"]="96510194465420", ["map"]="95107167260947", ["map-pin"]="84279202219901", ["compass"]="115123411028382", ["camera"]="79950339943067", ["music"]="113343203848535", ["video"]="107587444636945", ["play"]="135609604299893", ["pause"]="74873705394436", ["stop"]="136670886845998", ["skip-forward"]="124844823753990", ["volume-2"]="89344380902620", ["mic"]="89640799126523", ["sword"]="124448418211665", ["swords"]="81872698913435", ["shield"]="110987169760162", ["shield-alert"]="114995877719925", ["shield-check"]="87354736164608", ["skull"]="137726256442333", ["crown"]="127843403295538", ["gift"]="109855212076373", ["trophy"]="131545003268773", ["medal"]="79016002264450", ["zap"]="130551565616516", ["flame"]="98218034436456", ["droplet"]="100597455015098", ["sun"]="110150589884127", ["moon"]="83380517901735", ["cloud"]="121226497050352", ["snowflake"]="101235206534566", ["wind"]="114551690399915", ["wifi"]="104669375183960", ["battery"]="70765800346189", ["plug"]="99782373064495", ["power"]="96479131758775", ["car"]="121065933462582", ["truck"]="86662707764771", ["bus"]="133798469717463", ["bike"]="102930322246035", ["plane"]="126985561580989", ["ship"]="83995100553930", ["sailboat"]="87110567187540", ["rocket"]="87412317685854", ["anchor"]="92181172123618", ["tent"]="109779587826330", ["tree"]="126020531684949", ["flower"]="86129438272762", ["leaf"]="119951075637174", ["bug"]="83626408925438", ["bird"]="132284145117371", ["cat"]="124252153404931", ["dog"]="71920105558570", ["fish"]="124360663785796", ["rabbit"]="98580518804206", ["turtle"]="118295081560334", ["paw-print"]="112218825427601", ["bone"]="111242153474115", ["egg"]="117851493400222", ["apple"]="104349242902442", ["cherry"]="139519182403183", ["pizza"]="126964453193501", ["coffee"]="106864403231093", ["beer"]="116404978807744", ["wine"]="115743721332829", ["cake"]="103131590503275", ["candy"]="107812129154678", ["cookie"]="73159504540002", ["utensils"]="139952569804235", ["gem"]="112904952151156", ["coins"]="116510979641930", ["wallet"]="132331555762628", ["credit-card"]="99163352872346", ["shopping-cart"]="128420521375441", ["shopping-bag"]="71885477293226", ["store"]="90338129673705", ["tag"]="129104970103940", ["ticket"]="126527071492145", ["gamepad-2"]="92483947987410", ["gamepad"]="121607283959010", ["dices"]="81268120302865", ["puzzle"]="136837798892463", ["joystick"]="99416790224739", ["target"]="87563802520297", ["crosshair"]="134242818164054", ["radar"]="138528222906635", ["scan"]="123104789658180", ["scan-search"]="80009010551347", ["eye"]="100033680381365", ["eye-off"]="135928786788378", ["flag"]="78183383236196", ["bookmark"]="121093149326239", ["book"]="125383279695672", ["book-open"]="129845326810392", ["pencil"]="137986121120732", ["pen"]="72037878096321", ["brush"]="127035535799640", ["palette"]="86350350950064", ["paintbrush"]="125572663700289", ["eraser"]="133957773112410", ["scissors"]="118665510911274", ["ruler"]="81432445547423", ["wrench"]="112148279212860", ["hammer"]="83545120140895", ["screwdriver"]="76132094074352", ["cog"]="116544501716299", ["cpu"]="77549309870247", ["hard-hat"]="128050846767382", ["bot"]="80451686744860", ["brain"]="92424107303177", ["code"]="107380207681249", ["code-xml"]="130150477351734", ["terminal"]="106783148545356", ["file"]="74748492079329", ["file-text"]="90496405707281", ["folder"]="80846616596607", ["folder-open"]="76018996254888", ["download"]="134814648082393", ["upload"]="138212042425501", ["share"]="87340985053299", ["send"]="127751956873796", ["mail"]="103945161245599", ["message-circle"]="127255077587058", ["message-square"]="83881670383280", ["phone"]="128804946640049", ["smartphone"]="96623008834511", ["tablet"]="128403991264386", ["monitor"]="72664649203050", ["laptop"]="111387063244975", ["keyboard"]="121474456068237", ["mouse"]="73096068864710", ["printer"]="76080649734247", ["headphones"]="118833729589183", ["watch"]="130544621618405", ["clock"]="121808839832144", ["timer"]="85473888890506", ["alarm-clock"]="126259032907535", ["hourglass"]="86160434939203", ["calendar"]="114792700814035", ["bell-ring"]="94612128913941", ["siren"]="134210267818039", ["megaphone"]="118759541854879", ["speaker"]="96227183003618", ["radio"]="85611589536956", ["tv"]="135687724791776", ["lightbulb"]="103871245626488", ["flashlight"]="100286985600444", ["battery-charging"]="80139357470047", ["check"]="93898873302694", ["x"]="110786993356448", ["plus"]="111774323017047", ["minus"]="118026365011536", ["circle-check"]="85262178816537", ["circle-x"]="76821953846248", ["circle-alert"]="83898160590116", ["triangle-alert"]="125920361880643", ["info"]="124560466474914", ["arrow-up"]="89282378235317", ["arrow-down"]="98764963621439", ["arrow-left"]="102531941843733", ["arrow-right"]="113692007244654", ["arrow-up-right"]="129280608535523", ["chevron-up"]="122444883127455", ["chevron-down"]="134243273101015", ["chevron-left"]="73780377692148", ["chevron-right"]="92473583511724", ["chevrons-up"]="100467452364672", ["rotate-cw"]="84183336178654", ["rotate-ccw"]="110116685948665", ["refresh-cw"]="138133190015277", ["repeat"]="121886242955173", ["shuffle"]="132382786975101", ["maximize"]="76045941763188", ["minimize"]="121304296213645", ["move"]="116138709011735", ["expand"]="137492887754537", ["grip"]="109058783556768", ["menu"]="77021539815611", ["list"]="113179976918783", ["layout-grid"]="81344910161871", ["layers"]="81973586053257", ["box"]="101768155599700", ["package"]="97261141732706", ["boxes"]="136372617578355", ["container"]="91507237573499", ["archive"]="122180020814574", ["trash"]="106723740584310", ["trash-2"]="109843431391323", ["save"]="126116963775616", ["copy"]="78979572434545", ["clipboard"]="89601995828423", ["link"]="131607023382430", ["unlink"]="139835795227752", ["globe"]="114238209622913", ["earth"]="76231597751076", ["landmark"]="76885079756393", ["castle"]="119275077187784", ["building"]="110616258983082", ["factory"]="102170024318039", ["warehouse"]="78388887451080", ["hospital"]="105868763850707", ["school"]="76351530290068", ["bed"]="97726529032925", ["bath"]="76031400297942", ["armchair"]="105384358373973", ["lamp"]="110730830653382", ["door-open"]="91306356501736", ["door-closed"]="136249099949073", ["sparkles"]="138635884129147", ["wand"]="114580617777835", ["wand-sparkles"]="82546429942392", ["ghost"]="113822048130017", ["smile"]="105880397565283", ["frown"]="124407301067982", ["heart-pulse"]="129352925579546", ["activity"]="94212016861936", ["thermometer"]="106546011492311", ["dumbbell"]="80277236776212", ["footprints"]="139192589041315", ["hand"]="130703864968637", ["hand-metal"]="113619498548713", ["thumbs-up"]="111137070767020", ["thumbs-down"]="87794009914015", ["fingerprint"]="112173305232811", ["scan-face"]="109959345069668", ["glasses"]="87936407455373", ["shirt"]="106579555405966", ["backpack"]="140420225386018", ["briefcase"]="96754188164225", ["graduation-cap"]="93771896340220", ["award"]="132740088158419", ["rainbow"]="132488862841895", ["mountain"]="73269957566415", ["waves"]="96340135183647", ["tornado"]="88358291515768", ["umbrella"]="127502210274589", ["cloud-rain"]="105547081967408", ["cloud-lightning"]="133517088924849", ["sunrise"]="134705665494098", ["sunset"]="75904872203588", ["orbit"]="108926136860562", ["satellite"]="134967053164645", ["telescope"]="91755049143647", ["atom"]="73167696981648", ["magnet"]="135162361226972", ["flask-conical"]="128406680901165", ["test-tube"]="98801015650164", ["pill"]="73280534813448", ["syringe"]="123891270479254", ["bandage"]="129660129590770", ["cross"]="101833377863588", ["axe"]="132405197863294", ["pickaxe"]="105888023317688", ["shovel"]="102465000512056", ["bomb"]="139223800924636", ["dna"]="74007982981741"}
	local full
	local function loadFull()
		if full ~= nil then return full end
		full = false
		pcall(function()
			for _, fname in ipairs({"asset_icon.csv", "roblox_icon_asset_collection.csv"}) do
				if isfile and isfile(fname) then
					local t, n = {}, 0
					for line in readfile(fname):gmatch("[^\r\n]+") do
						local name, id = line:match("^([^,]+),(%d+),")
						if name and id then t[name:lower()] = id n += 1 end
					end
					if n > 0 then full = t return end
				end
			end
		end)
		return full
	end
	local function iconSearchText(q)
		q = tostring(q):lower():gsub("^%s+", ""):gsub("%s+$", ""):gsub("%s+", "-")
		local sets = {ICONS}
		local f = loadFull()
		if f then table.insert(sets, 1, f) end
		for _, set in ipairs(sets) do
			if set[q] then return q .. " = rbxassetid://" .. set[q] .. "  (use as ImageLabel.Image)" end
		end
		local out = {}
		for _, set in ipairs(sets) do
			for name, id in pairs(set) do
				if #out < 6 and name:find(q, 1, true) then out[#out + 1] = name .. " = rbxassetid://" .. id end
			end
			if #out > 0 then break end
		end
		return #out > 0 and table.concat(out, "\n") or ("No icon found for '" .. q .. "'.")
	end

	---------------------------------------------------------------- the Checker: reads what the game contains (everything the client can see)
	local scan
	local function pathOf(i) local ok1, p = pcall(function() return i:GetFullName() end) return ok1 and p or i.Name end
	local function posOf(i)
		local ok1, p = pcall(function()
			if i:IsA("Tool") then local h = i:FindFirstChild("Handle") return h and h.Position end
			if i:IsA("Model") then return i:GetPivot().Position end
			if i:IsA("BasePart") then return i.Position end
			local par = i.Parent
			if par and par:IsA("BasePart") then return par.Position end
			if par and par:IsA("Model") then return par:GetPivot().Position end
		end)
		return ok1 and p or nil
	end
	local function scanGame()
		local s = {t = os.clock(), items = {}, counts = {Tool = 0, RemoteEvent = 0, RemoteFunction = 0, ProximityPrompt = 0, ClickDetector = 0, Model = 0}}
		local roots = {lp:FindFirstChild("Backpack"), lp.Character, game:GetService("StarterPack"), game:GetService("ReplicatedStorage"), workspace, game:GetService("Lighting")}
		local n = 0
		for _, root in ipairs(roots) do
			if root then
				for _, d in ipairs(root:GetDescendants()) do
					n += 1
					if n % 1500 == 0 then task.wait() end
					local c = d.ClassName
					if s.counts[c] ~= nil and (c ~= "Model" or d:FindFirstChildOfClass("Humanoid") or d.Name:len() > 3) then
						s.counts[c] += 1
						if #s.items < 5000 and (c ~= "Model" or #s.items < 3500) then
							local label = d.Name
							if c == "ProximityPrompt" then label = (d.ObjectText ~= "" and d.ObjectText .. " " or "") .. d.ActionText .. " (" .. d.Parent.Name .. ")" end
							s.items[#s.items + 1] = {kind = c, name = label, path = pathOf(d), inst = d}
						end
					end
				end
			end
		end
		scan = s
		return s
	end
	local function checkerSearch(q)
		local s = (scan and os.clock() - scan.t < 90) and scan or scanGame()
		q = tostring(q or ""):lower()
		local out = {}
		for _, it in ipairs(s.items) do
			if q == "" or q == "all" or it.name:lower():find(q, 1, true) or it.path:lower():find(q, 1, true) then
				out[#out + 1] = it
				if #out >= 40 then break end
			end
		end
		return out
	end
	local function checkerSummary()
		local s = (scan and os.clock() - scan.t < 90) and scan or scanGame()
		local c = s.counts
		return string.format("Game scan: %d tools, %d remote events, %d remote functions, %d proximity prompts, %d click detectors, %d models. Players in server: %d.",
			c.Tool, c.RemoteEvent, c.RemoteFunction, c.ProximityPrompt, c.ClickDetector, c.Model, #Players:GetPlayers())
	end
	local function checkerSearchText(q)
		local res = checkerSearch(q)
		if #res == 0 then return "Nothing found for '" .. tostring(q) .. "'. " .. checkerSummary() end
		local r, lines = myRoot(), {}
		for i = 1, math.min(#res, 12) do
			local it = res[i]
			local p = posOf(it.inst)
			local dist = (p and r) and (" (" .. math.floor((p - r.Position).Magnitude) .. " studs away)") or ""
			lines[#lines + 1] = it.kind .. ": " .. it.name .. " at " .. it.path .. dist
		end
		return table.concat(lines, "\n")
	end

	---------------------------------------------------------------- players, finding, nearby
	local function findPlayer(q)
		q = tostring(q or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
		if q == "" then return nil end
		local best
		for _, p in ipairs(Players:GetPlayers()) do
			local dn, n = p.DisplayName:lower(), p.Name:lower()
			if dn == q or n == q then return p end
			if not best and (dn:sub(1, #q) == q or n:sub(1, #q) == q) then best = p end
		end
		if best then return best end
		for _, p in ipairs(Players:GetPlayers()) do
			if p.DisplayName:lower():find(q, 1, true) or p.Name:lower():find(q, 1, true) then return p end
		end
	end
	local function rootOf(p) return p and p.Character and p.Character:FindFirstChild("HumanoidRootPart") end
	local function tpTo(p)
		local mine, theirs = myRoot(), rootOf(p)
		if mine and theirs then mine.CFrame = theirs.CFrame * CF(0, 0, 4) else toast(false, "Not work") end
	end
	local function tpPos(pos)
		local mine = myRoot()
		if mine then mine.CFrame = CF(pos + V(0, 4, 4)) end
	end
	local function nearby(radius)
		local list, mine = {}, myRoot()
		if not mine then return list end
		for _, p in ipairs(Players:GetPlayers()) do
			local r = (p ~= lp) and rootOf(p)
			if r then
				local d = (r.Position - mine.Position).Magnitude
				if d <= radius then
					local tool = p.Character:FindFirstChildOfClass("Tool")
					list[#list + 1] = {p = p, d = d, tool = tool and tool.Name or nil}
				end
			end
		end
		table.sort(list, function(a, b) return a.d < b.d end)
		return list
	end

	---------------------------------------------------------------- what the team has done (the Narrator reads this)
	local function logEvent(text)
		table.insert(PH.events, os.date("%H:%M") .. " " .. text)
		while #PH.events > 30 do table.remove(PH.events, 1) end
	end

	---------------------------------------------------------------- asking an AI team member
	local function aiReady()
		local cfg = HubAPI.aiCfg
		if not HubAPI.aiAsk or not cfg then return false, "The AI tab did not load" end
		local free = (cfg.provider == "free")
		if (free and cfg.freeKey == "") or (not free and cfg.key == "") then return false, "Add your API key in the AI tab first" end
		return true
	end
	local function context(a)
		local lines = {}
		local r, h = myRoot(), myHum()
		if r then lines[#lines + 1] = string.format("User position: %d, %d, %d. Health: %d.", r.Position.X, r.Position.Y, r.Position.Z, h and h.Health or 0) end
		local near = nearby(150)
		if #near > 0 then
			local t = {}
			for i = 1, math.min(#near, 8) do t[#t + 1] = near[i].p.DisplayName .. " " .. math.floor(near[i].d) .. " studs" .. (near[i].tool and (" holding " .. near[i].tool) or "") end
			lines[#lines + 1] = "Players near the user: " .. table.concat(t, "; ") .. "."
		else
			lines[#lines + 1] = "No players near the user."
		end
		local v = HubAPI.vehicle and HubAPI.vehicle()
		lines[#lines + 1] = (v and v.id == "UFO" and not v.busy) and "The UFO is out and ready to fly." or "The UFO is not out (Coder mode is off)."
		if a.role == "narrator" then lines[#lines + 1] = "Event log:\n" .. (#PH.events > 0 and table.concat(PH.events, "\n") or "nothing yet") end
		if a.role == "checker" then lines[#lines + 1] = checkerSummary() end
		if #PH.contacts > 0 then
			local t = {}
			for _, c in ipairs(PH.contacts) do t[#t + 1] = c.display .. (c.watch and " (watched)" or "") end
			lines[#lines + 1] = "Saved people: " .. table.concat(t, ", ") .. "."
		end
		return table.concat(lines, "\n")
	end
	local function systemFor(a)
		local team = {}
		for _, id in ipairs(PH.order) do team[#team + 1] = PH.agents[id].name .. " (" .. PH.agents[id].role .. ")" end
		local s = COMMON .. ROLES[a.role].sys .. "\nYour name: " .. a.name .. ". Team: " .. table.concat(team, ", ") .. ".\n" .. context(a)
		if #a.notes > 0 then s ..= "\nThings you remember:\n- " .. table.concat(a.notes, "\n- ") end
		return s
	end
	local function buildMsgs(a)
		local msgs = {}
		for i = math.max(1, #a.hist - 13), #a.hist do
			local h = a.hist[i]
			local role = (h.f == a.id) and "assistant" or "user"
			local text = (h.f == "system") and ("(note) " .. h.t) or ((h.f ~= "you" and h.f ~= a.id) and (h.f .. ": " .. h.t) or h.t)
			local last = msgs[#msgs]
			if last and last.role == role then last.content = last.content .. "\n" .. text else msgs[#msgs + 1] = {role = role, content = text} end
		end
		while msgs[1] and msgs[1].role ~= "user" do table.remove(msgs, 1) end
		if #msgs == 0 then msgs[1] = {role = "user", content = "hello"} end
		return msgs
	end
	local function splitCode(text)
		local segs, pos = {}, 1
		while true do
			local a1, b1, code = text:find("```[%w]*\n?(.-)```", pos)
			if not a1 then break end
			if a1 > pos then segs[#segs + 1] = {code = false, s = text:sub(pos, a1 - 1)} end
			segs[#segs + 1] = {code = true, s = code}
			pos = b1 + 1
		end
		if pos <= #text then segs[#segs + 1] = {code = false, s = text:sub(pos)} end
		return segs
	end
	local function parseTags(text)                      -- tags are only read outside code blocks
		local tags, parts = {}, {}
		for _, seg in ipairs(splitCode(text)) do
			if seg.code then
				parts[#parts + 1] = "```lua\n" .. seg.s .. "```"
			else
				local s = seg.s:gsub("%[(%a+):%s*([^%]]-)%]", function(key, arg)
					key = key:lower()
					if VALID[key] then tags[#tags + 1] = {key = key, arg = arg} return "" end
				end)
				s = s:gsub("%[(%a+)%]", function(key)
					key = key:lower()
					if VALID[key] then tags[#tags + 1] = {key = key, arg = ""} return "" end
				end)
				parts[#parts + 1] = s
			end
		end
		local clean = table.concat(parts, "")
		return tags, (clean:gsub("\n\n\n+", "\n\n"):match("^%s*(.-)%s*$"))
	end

	-- the Driver: autopilot for the UFO
	local function driveTo(a, query, follow)
		local v = HubAPI.vehicle and HubAPI.vehicle()
		if not v or v.busy or not v.controller or not HubAPI.autopilotTo then post(a, "system", "The UFO is not ready. Turn on Coder mode first.") return end
		local q = tostring(query or ""):lower()
		local target, label
		if q == "me" or q == "" or q == "user" then target, label = lp, "you" else target = findPlayer(query) label = target and target.DisplayName or query end
		if not target then post(a, "system", "I cannot find a player called " .. tostring(query)) return end
		local dr = PH.agents.driver
		HubAPI.autopilotTo(function()
			local r = rootOf(target)
			return r and (r.Position + V(0, 40, 0)) or nil
		end, function()
			logEvent("Driver reached " .. label)
			if not follow and dr then post(dr, "driver", "I'm above " .. label .. " now.") end
		end)
		logEvent("Driver is flying to " .. label)
	end
	local function driveOrbit()
		local v = HubAPI.vehicle and HubAPI.vehicle()
		if not v or v.busy or not v.controller or not HubAPI.autopilotTo then return end
		HubAPI.autopilotTo(function()
			local r = myRoot()
			if not r then return nil end
			local ang = os.clock() * 0.5
			return r.Position + V(math.cos(ang) * 45, 35, math.sin(ang) * 45)
		end, nil)
		logEvent("Driver is orbiting the user")
	end

	-- the Manager: finding things and giving tasks
	local runAgent
	local function findThing(a, query)
		local p = findPlayer(query)
		if p then
			local root = rootOf(p)
			if not root then post(a, "system", p.DisplayName .. " has no character right now.") return end
			local function card()
				local mine = myRoot()
				local d = mine and (mine.Position - root.Position).Magnitude or 0
				post(a, a.id, string.format("Found %s, %d studs away.", p.DisplayName, d), {{"TELEPORT", function() tpTo(p) end}, {"FLY THERE", function() driveTo(a, p.Name, false) end}})
				logEvent("Found " .. p.DisplayName)
			end
			local v = HubAPI.vehicle and HubAPI.vehicle()
			if v and not v.busy and v.controller and HubAPI.autopilotTo then      -- the UFO flies there first and reports when it can see the player
				post(a, "system", "The Driver is flying to " .. p.DisplayName .. "...")
				logEvent("Driver is flying to " .. p.DisplayName)
				HubAPI.autopilotTo(function() local r = rootOf(p) return r and (r.Position + V(0, 45, 0)) or nil end, card)
			else
				card()
			end
			return
		end
		task.spawn(function()
			local res = checkerSearch(query)
			if #res == 0 then post(a, "system", "I could not find '" .. tostring(query) .. "' in the game.") return end
			local buttons, lines, r = {}, {}, myRoot()
			for i = 1, math.min(#res, 5) do
				local it = res[i]
				local pos = posOf(it.inst)
				lines[#lines + 1] = it.kind .. ": " .. it.name .. ((pos and r) and (" - " .. math.floor((pos - r.Position).Magnitude) .. " studs") or "")
				if pos and #buttons < 3 then buttons[#buttons + 1] = {"TP " .. tostring(i), function() tpPos(pos) end} end
			end
			post(a, a.id, "Found " .. #res .. " match(es):\n" .. table.concat(lines, "\n"), buttons)
			logEvent("Checker searched for " .. tostring(query))
		end)
	end
	local function resolveAgent(ref)
		ref = tostring(ref or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
		for _, id in ipairs(PH.order) do
			local a = PH.agents[id]
			if a.id:lower() == ref or a.name:lower() == ref or a.role == ref then return a end
		end
		for _, id in ipairs(PH.order) do
			local a = PH.agents[id]
			if a.name:lower():find(ref, 1, true) then return a end
		end
	end
	local function summonAgent(roleName, by)
		local role = tostring(roleName or ""):lower():gsub("%s+", "")
		if not ROLES[role] then if by then post(by, "system", "I do not know a role called " .. tostring(roleName)) end return end
		if #PH.order >= 10 then if by then post(by, "system", "The team is full (10 members).") end return end
		PH.custom += 1
		local count = 1
		for _, id in ipairs(PH.order) do if PH.agents[id].role == role then count += 1 end end
		local a = newAgent("a" .. PH.custom, role, ROLES[role].title .. " " .. count)
		post(a, a.id, "Hi! I'm " .. a.name .. ", ready to work.")
		logEvent(a.name .. " joined the team")
		renderStories()
		return a
	end
	local function exec(a, t)
		local k, arg = t.key, t.arg
		if k == "remember" then
			arg = arg:sub(1, 160)
			for _, n in ipairs(a.notes) do if n:lower() == arg:lower() then return end end
			if arg ~= "" then
				table.insert(a.notes, arg)
				while #a.notes > 40 do table.remove(a.notes, 1) end
			end
		elseif k == "task" and a.role == "manager" then
			local ref, text = arg:match("^%s*([^|]-)%s*|%s*(.+)$")
			local target = ref and resolveAgent(ref)
			if not target then post(a, "system", "I could not find the teammate '" .. tostring(ref or arg) .. "'.") return end
			post(a, "system", "Task sent to " .. target.name .. ": " .. text)
			logEvent("Manager gave " .. target.name .. " a task")
			local body = "Task from Manager: " .. text
			if target.role == "engineer" and PH.lastCode then body ..= "\nCode to review:\n```lua\n" .. PH.lastCode .. "```" end
			post(target, "manager", body)
			runAgent(target, function(result)
				post(a, "system", target.name .. " finished: " .. result:sub(1, 140))
			end)
		elseif k == "summon" then
			summonAgent(arg, a)
		elseif k == "find" then
			findThing(a, arg)
		elseif k == "goto" then
			driveTo(a, arg, false)
		elseif k == "follow" then
			driveTo(a, arg, true)
		elseif k == "orbit" then
			driveOrbit()
		elseif k == "land" or k == "stop" then
			if HubAPI.autopilotStop then HubAPI.autopilotStop() end
			logEvent("Driver holds position")
		end
	end
	runAgent = function(a, onDone)
		if a.busy then a.pending = onDone or true return end
		local ok1, why = aiReady()
		if not ok1 then post(a, "system", why) return end
		a.busy = true
		setTyping(a, true)
		task.spawn(function()
			local ok2, err = pcall(function()
				local cfg, role = HubAPI.aiCfg, ROLES[a.role]
				local msgs = buildMsgs(a)
				local final
				for round = 1, 3 do
					local old = cfg.thinkHard
					cfg.thinkHard = role.think and true or false
					local reply, e = HubAPI.aiAsk(systemFor(a), msgs, false, role.tokens or 350)
					cfg.thinkHard = old
					if not reply then post(a, "system", "Error: " .. tostring(e)) return end
					local tags, clean = parseTags(reply)
					local feedback = {}
					for _, t in ipairs(tags) do
						if t.key == "checker" then feedback[#feedback + 1] = "Checker result for '" .. t.arg .. "':\n" .. checkerSearchText(t.arg)
						elseif t.key == "icon" then feedback[#feedback + 1] = "Icon search for '" .. t.arg .. "':\n" .. iconSearchText(t.arg) end
					end
					if #feedback > 0 and round < 3 then
						logEvent(a.name .. " asked the " .. (feedback[1]:find("^Icon") and "asset library" or "checker"))
						msgs[#msgs + 1] = {role = "assistant", content = reply}
						msgs[#msgs + 1] = {role = "user", content = table.concat(feedback, "\n")}
					else
						final = {tags = tags, clean = clean}
						break
					end
				end
				if final then
					for _, t in ipairs(final.tags) do exec(a, t) end
					local text = (final.clean ~= "") and final.clean or "Done."
					local code = text:match("```[%w]*\n?(.-)```")
					if code then
						PH.lastCode = code
						logEvent(a.name .. " wrote a script")
					end
					post(a, a.id, text)
					if onDone then onDone(text) end
				end
			end)
			if not ok2 then post(a, "system", "Error: " .. tostring(err)) end
			a.busy = false
			setTyping(a, false)
			local p = a.pending
			a.pending = nil
			if p then runAgent(a, type(p) == "function" and p or nil) end
		end)
	end

	---------------------------------------------------------------- the PHONE (Messenger style, floating, draggable)
	local phone = new("Frame", {Name = "BONA_Phone", Size = UDim2.new(0, W, 0, H), Position = UDim2.new(1, -W - 20, 0, 24), BackgroundColor3 = BG,
		BorderSizePixel = 0, Visible = false, ZIndex = 90}, gui)
	corner(phone, 26)
	new("UIStroke", {Color = C3(70, 72, 78), Thickness = 2}, phone)
	local scaleObj = new("UIScale", {Scale = 1}, phone)
	phone.DescendantAdded:Connect(function(d) if d:IsA("GuiObject") then d.ZIndex = 90 end end)
	local function fitScale()
		local cam = workspace.CurrentCamera
		local vy = cam and cam.ViewportSize.Y or 400
		scaleObj.Scale = math.clamp((vy - 40) / H, 0.55, 1)
	end
	fitScale()
	local function tl(parent, text, x, y, w, h, ts, color, bold, align)
		return new("TextLabel", {Text = text, Position = UDim2.new(0, x, 0, y), Size = UDim2.new(0, w, 0, h), BackgroundTransparency = 1,
			Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham, TextSize = ts, TextColor3 = color or WHITE,
			TextXAlignment = align or Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd}, parent)
	end
	local function circle(parent, size, color, x, y)
		local f = new("Frame", {Size = UDim2.new(0, size, 0, size), Position = UDim2.new(0, x or 0, 0, y or 0), BackgroundColor3 = color, BorderSizePixel = 0}, parent)
		corner(f, size)
		return f
	end
	local function iconImg(parent, id, size, color)
		return new("ImageLabel", {Image = "rbxassetid://" .. id, BackgroundTransparency = 1, ImageColor3 = color or WHITE, AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0, size, 0, size)}, parent)
	end
	local function agentAvatar(parent, a, size, x, y)
		local c = ROLES[a.role].color
		local f = circle(parent, size, c:Lerp(BG, 0.55), x, y)
		iconImg(f, ICON[a.role], math.floor(size * 0.55), c)
		return f
	end
	local function iconButton(parent, id, size, x, y, cb, color)
		local b = new("TextButton", {Text = "", Position = UDim2.new(0, x, 0, y), Size = UDim2.new(0, size, 0, size), BackgroundTransparency = 1, AutoButtonColor = false}, parent)
		iconImg(b, id, math.floor(size * 0.7), color or WHITE)
		b.Activated:Connect(cb)
		return b
	end
	local conns = {}
	local function draggable(handle, target, onTap)
		local dragging, startIn, startPos, moved
		handle.InputBegan:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
				dragging, moved, startIn, startPos = true, false, i.Position, target.Position
				i.Changed:Connect(function()
					if i.UserInputState == Enum.UserInputState.End then
						dragging = false
						if not moved and onTap then onTap() end
					end
				end)
			end
		end)
		conns[#conns + 1] = UIS.InputChanged:Connect(function(i)
			if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
				local d = i.Position - startIn
				if d.Magnitude > 6 then moved = true end
				if moved then target.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y) end
			end
		end)
	end

	-- top bar (drag here)
	local bar = new("Frame", {Size = UDim2.new(1, 0, 0, 36), BackgroundTransparency = 1, Active = true}, phone)
	local titleLbl = tl(bar, "Chats", 14, 6, 150, 26, 20, WHITE, true)
	draggable(bar, phone)
	iconButton(bar, ICON.close, 26, W - 38, 5, function() PH.open = false phone.Visible = false end, SUB)
	iconButton(bar, ICON.save, 26, W - 70, 5, function() toast(save(), "Team saved") end, WHITE)

	-- pages
	local content = new("Frame", {Position = UDim2.new(0, 0, 0, 36), Size = UDim2.new(1, 0, 0, H - 36 - 44), BackgroundTransparency = 1, ClipsDescendants = true}, phone)
	local pages = {}
	for _, name in ipairs({"chats", "people", "alerts", "menu"}) do
		pages[name] = new("Frame", {Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Visible = (name == "chats")}, content)
	end
	-- chats page: search, stories, list
	local searchBox = new("TextBox", {PlaceholderText = "Search", Text = "", Font = Enum.Font.Gotham, TextSize = 13, TextColor3 = WHITE, PlaceholderColor3 = SUB,
		BackgroundColor3 = PILL, ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.new(0, 10, 0, 0), Size = UDim2.new(1, -20, 0, 30)}, pages.chats)
	corner(searchBox, 15)
	new("UIPadding", {PaddingLeft = UDim.new(0, 34)}, searchBox)
	iconImg(pages.chats, ICON.search, 14, SUB).Position = UDim2.new(0, 28, 0, 15)
	local stories = new("ScrollingFrame", {Position = UDim2.new(0, 0, 0, 36), Size = UDim2.new(1, 0, 0, 66), BackgroundTransparency = 1, BorderSizePixel = 0,
		ScrollBarThickness = 0, CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.X, ScrollingDirection = Enum.ScrollingDirection.X}, pages.chats)
	new("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder}, stories)
	new("UIPadding", {PaddingLeft = UDim.new(0, 10)}, stories)
	local list = new("ScrollingFrame", {Position = UDim2.new(0, 0, 0, 104), Size = UDim2.new(1, 0, 1, -104), BackgroundTransparency = 1, BorderSizePixel = 0,
		ScrollBarThickness = 2, CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y}, pages.chats)
	new("UIListLayout", {SortOrder = Enum.SortOrder.LayoutOrder}, list)

	local function fmtTime(t)
		if not t or t == 0 then return "" end
		return os.date("%I:%M %p", t):gsub("^0", "")
	end
	renderStories = function()
		for _, c in ipairs(stories:GetChildren()) do if c:IsA("Frame") then c:Destroy() end end
		for i, id in ipairs(PH.order) do
			local a = PH.agents[id]
			local col = new("Frame", {LayoutOrder = i, Size = UDim2.new(0, 52, 1, 0), BackgroundTransparency = 1}, stories)
			local ring = circle(col, 46, BG, 3, 0)
			new("UIStroke", {Color = a.busy and MBLUE or ROLES[a.role].color, Thickness = 2.5}, ring)
			agentAvatar(ring, a, 38, 4, 4)
			tl(col, a.name, 0, 48, 52, 14, 10, SUB, false, Enum.TextXAlignment.Center)
			local b = new("TextButton", {Text = "", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1}, col)
			b.Activated:Connect(function() openConv(id) end)
		end
	end
	renderList = function()
		for _, c in ipairs(list:GetChildren()) do if c:IsA("Frame") then c:Destroy() end end
		local q = searchBox.Text:lower()
		local items = {}
		for _, id in ipairs(PH.order) do
			local a = PH.agents[id]
			if q == "" or a.name:lower():find(q, 1, true) or a.role:find(q, 1, true) then items[#items + 1] = a end
		end
		table.sort(items, function(x, y) return x.t > y.t end)
		for i, a in ipairs(items) do
			local row = new("Frame", {LayoutOrder = i, Size = UDim2.new(1, 0, 0, 54), BackgroundTransparency = 1}, list)
			agentAvatar(row, a, 42, 10, 6)
			local last = a.hist[#a.hist]
			tl(row, a.name .. (a.busy and "  (typing...)" or ""), 62, 7, W - 140, 20, 14, WHITE, a.unread > 0)
			local prev = last and ((last.f == "you" and "You: " or "") .. last.t:gsub("```.-```", "[code]"):gsub("\n", " ")) or ROLES[a.role].desc
			tl(row, prev, 62, 28, W - 120, 18, 12, a.unread > 0 and WHITE or SUB, a.unread > 0)
			tl(row, last and fmtTime(last.time) or "", W - 78, 8, 66, 16, 11, SUB, false, Enum.TextXAlignment.Right)
			if a.unread > 0 then circle(row, 12, MBLUE, W - 24, 30) end
			local b = new("TextButton", {Text = "", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1}, row)
			b.Activated:Connect(function() openConv(a.id) end)
		end
	end
	searchBox:GetPropertyChangedSignal("Text"):Connect(function() renderList() end)

	-- bottom navigation
	local nav = new("Frame", {Position = UDim2.new(0, 0, 1, -44), Size = UDim2.new(1, 0, 0, 44), BackgroundColor3 = C3(10, 10, 12), BorderSizePixel = 0}, phone)
	corner(nav, 22)
	local navBtns, badge = {}, nil
	local function showPage(name)
		for n, f in pairs(pages) do f.Visible = (n == name) end
		for n, b in pairs(navBtns) do b.ImageColor3 = (n == name) and MBLUE or SUB end
		titleLbl.Text = ({chats = "Chats", people = "People", alerts = "Alerts", menu = "Menu"})[name]
		PH.page = name
		if name == "people" then renderPeople() elseif name == "alerts" then renderAlerts() end
	end
	for i, n in ipairs({"chats", "people", "alerts", "menu"}) do
		local holder2 = new("TextButton", {Text = "", Position = UDim2.new((i - 1) / 4, 0, 0, 0), Size = UDim2.new(0.25, 0, 1, 0), BackgroundTransparency = 1}, nav)
		local img = new("ImageLabel", {Image = "rbxassetid://" .. ICON[n], BackgroundTransparency = 1, ImageColor3 = SUB, AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0, 22, 0, 22)}, holder2)
		navBtns[n] = img
		holder2.Activated:Connect(function() showPage(n) end)
	end
	navBtns.chats.ImageColor3 = MBLUE

	---------------------------------------------------------------- the conversation view
	local conv = new("Frame", {Position = UDim2.new(0, 0, 0, 36), Size = UDim2.new(1, 0, 1, -36), BackgroundColor3 = BG, BorderSizePixel = 0, Visible = false}, phone)
	local convHead = new("Frame", {Size = UDim2.new(1, 0, 0, 44), BackgroundTransparency = 1}, conv)
	local convName = tl(convHead, "", 84, 4, W - 100, 20, 14, WHITE, true)
	local convSub = tl(convHead, "", 84, 24, W - 100, 14, 10, SUB)
	local convAvatarHolder = new("Frame", {Position = UDim2.new(0, 40, 0, 0), Size = UDim2.new(0, 40, 0, 44), BackgroundTransparency = 1}, convHead)
	local msgList = new("ScrollingFrame", {Position = UDim2.new(0, 0, 0, 46), Size = UDim2.new(1, 0, 1, -46 - 30 - 40), BackgroundTransparency = 1, BorderSizePixel = 0,
		ScrollBarThickness = 2, CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y}, conv)
	new("UIListLayout", {Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder}, msgList)
	new("UIPadding", {PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 6)}, msgList)
	local chipRow = new("ScrollingFrame", {Position = UDim2.new(0, 0, 1, -70), Size = UDim2.new(1, 0, 0, 28), BackgroundTransparency = 1, BorderSizePixel = 0,
		ScrollBarThickness = 0, CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.X, ScrollingDirection = Enum.ScrollingDirection.X}, conv)
	new("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder}, chipRow)
	new("UIPadding", {PaddingLeft = UDim.new(0, 8)}, chipRow)
	local inputBox = new("TextBox", {PlaceholderText = "Aa", Text = "", Font = Enum.Font.Gotham, TextSize = 13, TextColor3 = WHITE, PlaceholderColor3 = SUB,
		BackgroundColor3 = PILL, ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.new(0, 8, 1, -38), Size = UDim2.new(1, -52, 0, 32)}, conv)
	corner(inputBox, 16)
	new("UIPadding", {PaddingLeft = UDim.new(0, 12)}, inputBox)
	local typingLbl = tl(conv, "", 12, 0, W - 24, 14, 10, SUB)
	typingLbl.Position = UDim2.new(0, 12, 1, -84)

	local rowOrder = 0
	local function scrollDown() task.defer(function() msgList.CanvasPosition = Vector2.new(0, 1e6) end) end
	local function smallButton(parent, text, color, cb)
		local b = new("TextButton", {Text = text, Font = Enum.Font.GothamBold, TextSize = 10, TextColor3 = WHITE, BackgroundColor3 = color or PILL,
			AutoButtonColor = false, Size = UDim2.new(0, 0, 0, 24), AutomaticSize = Enum.AutomaticSize.X}, parent)
		corner(b, 12)
		new("UIPadding", {PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10)}, b)
		b.Activated:Connect(cb)
		return b
	end
	appendBubble = function(m)
		local mine = (m.f == "you")
		local row = new("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = rowOrder}, msgList)
		rowOrder += 1
		new("UIListLayout", {HorizontalAlignment = mine and Enum.HorizontalAlignment.Right or Enum.HorizontalAlignment.Left, Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder}, row)
		for i, seg in ipairs(splitCode(m.t)) do
			if seg.code then
				local code = seg.s
				local box = new("Frame", {LayoutOrder = i, Size = UDim2.new(0, W - 30, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = C3(22, 24, 28), BorderSizePixel = 0}, row)
				corner(box, 10)
				new("UIPadding", {PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8)}, box)
				new("UIListLayout", {Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder}, box)
				local lines, shown, n = {}, {}, 0
				for ln in (code .. "\n"):gmatch("(.-)\n") do n += 1 if n <= 12 then shown[#shown + 1] = ln end end
				if n > 12 then shown[#shown + 1] = "... (" .. (n - 12) .. " more lines)" end
				new("TextLabel", {LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Font = Enum.Font.Code,
					TextSize = 10, TextColor3 = C3(190, 220, 255), TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, Text = table.concat(shown, "\n")}, box)
				local btns = new("Frame", {LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1}, box)
				new("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 5)}, btns)
				smallButton(btns, "EDITOR", MBLUE, function()
					if ExecHub.setCode then ExecHub.setCode(code) ExecHub.show() toast(true, "Code is in the Executor") end
				end)
				smallButton(btns, "RUN", C3(46, 160, 100), function()
					if ExecHub.run then task.spawn(ExecHub.run, code) toast(true, "Running") end
				end)
				smallButton(btns, "COPY", PILL, function()
					local setc = setclipboard or toclipboard
					if setc then pcall(setc, code) toast(true, "Copied") else toast(false, "Copy is not supported") end
				end)
			elseif seg.s:match("%S") then
				local lbl = new("TextLabel", {LayoutOrder = i, Text = seg.s:match("^%s*(.-)%s*$"), Size = UDim2.new(0, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.XY,
					BackgroundColor3 = mine and MBLUE or ((m.f == "system") and C3(30, 30, 34) or BUBBLE), Font = Enum.Font.Gotham, TextSize = 12,
					TextColor3 = (m.f == "system") and SUB or WHITE, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left}, row)
				corner(lbl, 14)
				new("UIPadding", {PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6), PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10)}, lbl)
				new("UISizeConstraint", {MaxSize = Vector2.new(W - 50, 100000)}, lbl)
			end
		end
		if m.buttons then
			local br = new("Frame", {LayoutOrder = 99, Size = UDim2.new(0, 0, 0, 24), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1}, row)
			new("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 5)}, br)
			for _, b in ipairs(m.buttons) do smallButton(br, b[1], MBLUE, b[2]) end
		end
		scrollDown()
	end
	setTyping = function(a, on)
		if PH.conv == a.id then typingLbl.Text = on and (a.name .. " is typing...") or "" end
		renderList()
		renderStories()
	end
	post = function(a, from, text, buttons)
		local m = {f = from, t = text, time = os.time(), buttons = buttons}
		table.insert(a.hist, m)
		while #a.hist > 40 do table.remove(a.hist, 1) end
		a.t = m.time
		if PH.conv == a.id and PH.open then
			appendBubble(m)
		elseif from ~= "you" and from ~= "system" then
			a.unread += 1
			if from ~= "manager" and PH.open == false and PH.banners then bannerCard(a.name, text, ROLES[a.role].color, a.id) end
		end
		renderList()
		refreshBadge()
		saveSoon()
		return m
	end
	openConv = function(id)
		local a = PH.agents[id]
		if not a then return end
		PH.conv, a.unread = id, 0
		conv.Visible = true
		convName.Text = a.name
		convSub.Text = ROLES[a.role].desc
		for _, c in ipairs(convAvatarHolder:GetChildren()) do c:Destroy() end
		agentAvatar(convAvatarHolder, a, 34, 0, 5)
		for _, c in ipairs(msgList:GetChildren()) do if c:IsA("Frame") then c:Destroy() end end
		rowOrder = 0
		for _, m in ipairs(a.hist) do appendBubble(m) end
		for _, c in ipairs(chipRow:GetChildren()) do if c:IsA("TextButton") then c:Destroy() end end
		for i, chip in ipairs(ROLES[a.role].chips) do
			local b = smallButton(chipRow, chip, PILL, function() inputBox.Text = chip inputBox:CaptureFocus() end)
			b.LayoutOrder = i
		end
		typingLbl.Text = a.busy and (a.name .. " is typing...") or ""
		refreshBadge()
		renderList()
	end
	iconButton(convHead, ICON.back, 30, 6, 7, function() conv.Visible = false PH.conv = nil renderList() end, WHITE)
	local function sendUser()
		local text = inputBox.Text:match("^%s*(.-)%s*$")
		local a = PH.agents[PH.conv]
		if text == "" or not a then return end
		inputBox.Text = ""
		post(a, "you", text)
		runAgent(a)
	end
	iconButton(conv, ICON.send, 34, W - 40, H - 36 - 39, sendUser, MBLUE)
	inputBox.FocusLost:Connect(function(enter) if enter then sendUser() end end)

	---------------------------------------------------------------- people page: add anybody by name, preview first, then save
	local peopleScroll = new("ScrollingFrame", {Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 2,
		CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y}, pages.people)
	new("UIListLayout", {Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder}, peopleScroll)
	new("UIPadding", {PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), PaddingBottom = UDim.new(0, 8)}, peopleScroll)
	local addBox = new("TextBox", {PlaceholderText = "Add a person by Roblox username", Text = "", Font = Enum.Font.Gotham, TextSize = 12, TextColor3 = WHITE,
		PlaceholderColor3 = SUB, BackgroundColor3 = PILL, ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 32)}, peopleScroll)
	corner(addBox, 16)
	new("UIPadding", {PaddingLeft = UDim.new(0, 12)}, addBox)
	local previewBox = new("Frame", {LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1}, peopleScroll)
	new("UIListLayout", {Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder}, previewBox)
	local contactsBox = new("Frame", {LayoutOrder = 3, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1}, peopleScroll)
	new("UIListLayout", {Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder}, contactsBox)
	local function previewPerson()
		local name = addBox.Text:match("^%s*(.-)%s*$")
		for _, c in ipairs(previewBox:GetChildren()) do if c:IsA("Frame") then c:Destroy() end end
		if name == "" then return end
		local card = new("Frame", {Size = UDim2.new(1, 0, 0, 70), BackgroundColor3 = PILL, BorderSizePixel = 0}, previewBox)
		corner(card, 12)
		local info = tl(card, "Looking up " .. name .. "...", 70, 10, W - 110, 18, 12, WHITE, true)
		task.spawn(function()
			local ok1, uid = pcall(function() return Players:GetUserIdFromNameAsync(name) end)
			if not ok1 or not uid then info.Text = "No Roblox user called '" .. name .. "'" return end
			local display = name
			pcall(function()
				local infos = Players:GetUserInfosByUserIdsAsync({uid})
				if infos and infos[1] then display = infos[1].DisplayName end
			end)
			local img = new("ImageLabel", {Image = string.format("rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150", uid), BackgroundColor3 = BG, Position = UDim2.new(0, 10, 0, 10),
				Size = UDim2.new(0, 50, 0, 50), BorderSizePixel = 0}, card)
			corner(img, 25)
			info.Text = display .. "  (@" .. name .. ")"
			tl(card, "Is this the person you want?", 70, 28, W - 110, 14, 10, SUB)
			local row = new("Frame", {Position = UDim2.new(0, 70, 0, 44), Size = UDim2.new(1, -80, 0, 22), BackgroundTransparency = 1}, card)
			new("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6)}, row)
			smallButton(row, "YES, ADD", C3(46, 160, 100), function()
				for _, c in ipairs(PH.contacts) do if c.id == uid then toast(false, "Already added") return end end
				PH.contacts[#PH.contacts + 1] = {id = uid, name = name, display = display, notes = "", watch = false}
				addBox.Text = ""
				card:Destroy()
				renderPeople()
				saveSoon()
				toast(true, display .. " added")
			end)
			smallButton(row, "NO", PILL, function() card:Destroy() end)
		end)
	end
	addBox.FocusLost:Connect(function(enter) if enter then previewPerson() end end)
	renderPeople = function()
		for _, c in ipairs(contactsBox:GetChildren()) do if c:IsA("Frame") then c:Destroy() end end
		for i, c in ipairs(PH.contacts) do
			local card = new("Frame", {LayoutOrder = i, Size = UDim2.new(1, 0, 0, 96), BackgroundColor3 = PILL, BorderSizePixel = 0}, contactsBox)
			corner(card, 12)
			local img = new("ImageLabel", {Image = string.format("rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150", c.id), BackgroundColor3 = BG,
				Position = UDim2.new(0, 8, 0, 8), Size = UDim2.new(0, 36, 0, 36), BorderSizePixel = 0}, card)
			corner(img, 18)
			local player = Players:GetPlayerByUserId(c.id)
			tl(card, c.display .. (c.watch and "  (watched)" or ""), 52, 8, W - 90, 16, 12, WHITE, true)
			local status = "Not in this server"
			if player then
				local r, mine = rootOf(player), myRoot()
				status = (r and mine) and ("In this server, " .. math.floor((r.Position - mine.Position).Magnitude) .. " studs away") or "In this server"
			end
			tl(card, status, 52, 26, W - 90, 14, 10, player and GREENC or SUB)
			local note = new("TextBox", {PlaceholderText = "Notes about this person", Text = c.notes, Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = WHITE,
				PlaceholderColor3 = SUB, BackgroundColor3 = BG, ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.new(0, 8, 0, 48), Size = UDim2.new(1, -16, 0, 20)}, card)
			corner(note, 8)
			new("UIPadding", {PaddingLeft = UDim.new(0, 8)}, note)
			note.FocusLost:Connect(function() c.notes = note.Text:sub(1, 200) saveSoon() end)
			local row = new("Frame", {Position = UDim2.new(0, 8, 0, 70), Size = UDim2.new(1, -16, 0, 22), BackgroundTransparency = 1}, card)
			new("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 5)}, row)
			smallButton(row, "FIND", MBLUE, function()
				local p = Players:GetPlayerByUserId(c.id)
				if p then findThing(PH.agents.manager, p.Name) openConv("manager") else toast(false, c.display .. " is not in this server") end
			end)
			smallButton(row, "TP", C3(46, 160, 100), function()
				local p = Players:GetPlayerByUserId(c.id)
				if p then tpTo(p) else toast(false, c.display .. " is not in this server") end
			end)
			smallButton(row, c.watch and "UNWATCH" or "WATCH", PILL, function() c.watch = not c.watch renderPeople() saveSoon() end)
			smallButton(row, "DEL", C3(190, 60, 80), function() table.remove(PH.contacts, i) renderPeople() saveSoon() end)
		end
	end

	---------------------------------------------------------------- alerts page (Reporter): who came near me
	local alertScroll = new("ScrollingFrame", {Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 2,
		CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y}, pages.alerts)
	new("UIListLayout", {Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder}, alertScroll)
	new("UIPadding", {PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10)}, alertScroll)
	local alertCtl = new("Frame", {LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 88), BackgroundColor3 = PILL, BorderSizePixel = 0}, alertScroll)
	corner(alertCtl, 12)
	local alertState = tl(alertCtl, "", 10, 6, W - 40, 16, 12, WHITE, true)
	local alertRow = new("Frame", {Position = UDim2.new(0, 10, 0, 28), Size = UDim2.new(1, -20, 0, 24), BackgroundTransparency = 1}, alertCtl)
	new("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 5)}, alertRow)
	local alertItems = new("Frame", {LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1}, alertScroll)
	new("UIListLayout", {Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder}, alertItems)
	local alertLog = {}
	renderAlerts = function()
		alertState.Text = (PH.alertsOn and "Alerts ON" or "Alerts OFF") .. "  |  radius " .. PH.radius .. "  |  pop-ups " .. (PH.reporterBanner and "ON" or "OFF")
		for _, c in ipairs(alertItems:GetChildren()) do if c:IsA("TextLabel") then c:Destroy() end end
		if #alertLog == 0 then
			new("TextLabel", {Text = "No one has come near you yet.", BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = SUB, Size = UDim2.new(1, 0, 0, 24)}, alertItems)
		end
		for i = #alertLog, math.max(1, #alertLog - 14), -1 do
			new("TextLabel", {Text = alertLog[i], BackgroundColor3 = C3(30, 14, 18), Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = WHITE, TextWrapped = true,
				TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = #alertLog - i}, alertItems)
		end
	end
	smallButton(alertRow, "ON / OFF", MBLUE, function() PH.alertsOn = not PH.alertsOn renderAlerts() saveSoon() end)
	smallButton(alertRow, "RADIUS -", PILL, function() PH.radius = math.max(20, PH.radius - 20) renderAlerts() saveSoon() end)
	smallButton(alertRow, "RADIUS +", PILL, function() PH.radius = math.min(300, PH.radius + 20) renderAlerts() saveSoon() end)
	local alertRow2 = new("Frame", {Position = UDim2.new(0, 10, 0, 58), Size = UDim2.new(1, -20, 0, 24), BackgroundTransparency = 1}, alertCtl)
	new("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 5)}, alertRow2)
	smallButton(alertRow2, "REPORTER POP-UPS", MBLUE, function()
		PH.reporterBanner = not PH.reporterBanner
		if bannerSet then bannerSet(PH.reporterBanner, true) end
		renderAlerts()
		saveSoon()
	end)
	smallButton(alertRow2, "CHAT POP-UPS", PILL, function()
		PH.banners = not PH.banners
		if chatBannerSet then chatBannerSet(PH.banners, true) end
		toast(true, PH.banners and "Chat pop-ups ON" or "Chat pop-ups OFF")
		saveSoon()
	end)

	local near, lastAlert, acc = {}, {}, 0
	local reporterConn = RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.5 or not PH.alertsOn then return end
		acc = 0
		local watched = {}
		for _, c in ipairs(PH.contacts) do if c.watch then watched[c.id] = c end end
		local seen = {}
		for _, e in ipairs(nearby(PH.radius * 1.5)) do
			local w = watched[e.p.UserId]
			if e.d <= PH.radius or (w and e.d <= PH.radius * 1.5) then
				seen[e.p] = true
				if not near[e.p] and (os.clock() - (lastAlert[e.p] or -100)) > 25 then
					lastAlert[e.p] = os.clock()
					local text = string.format("Careful! %s%s is %d studs away%s.", e.p.DisplayName, w and " (watched)" or "", e.d, e.tool and (", holding " .. e.tool) or "")
					alertLog[#alertLog + 1] = os.date("%H:%M") .. "  " .. text
					local rep = PH.agents.reporter
					if rep then post(rep, "reporter", text) end
					logEvent("Reporter warned: " .. e.p.DisplayName .. " came near")
					if PH.reporterBanner then bannerCard("Reporter", text, ROLES.reporter.color, "reporter") end
					if PH.page == "alerts" then renderAlerts() end
				end
			end
		end
		near = seen
	end)

	---------------------------------------------------------------- menu page: coder mode (UFO), save/load, scan, add AI
	local menuScroll = new("ScrollingFrame", {Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 2,
		CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y}, pages.menu)
	new("UIListLayout", {Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder}, menuScroll)
	new("UIPadding", {PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), PaddingBottom = UDim.new(0, 8)}, menuScroll)
	local menuOrder = 0
	local function menuRow(text, buttons)
		menuOrder += 1
		local card = new("Frame", {LayoutOrder = menuOrder, Size = UDim2.new(1, 0, 0, 60), BackgroundColor3 = PILL, BorderSizePixel = 0}, menuScroll)
		corner(card, 12)
		local lbl = tl(card, text, 10, 6, W - 40, 16, 12, WHITE, true)
		local row = new("Frame", {Position = UDim2.new(0, 10, 0, 28), Size = UDim2.new(1, -20, 0, 24), BackgroundTransparency = 1}, card)
		new("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 5)}, row)
		for _, b in ipairs(buttons) do smallButton(row, b[1], b[3] or PILL, b[2]) end
		return lbl
	end
	local coderModeLbl, coderToggleSet
	local function coderMode(on)
		if coderToggleSet then coderToggleSet(on, true) end
		PH.coderMode = on
		if coderModeLbl then coderModeLbl.Text = on and "Coder mode: ON (UFO)" or "Coder mode: OFF" end
		if on then
			if HubAPI.summon then HubAPI.summon("UFO") else toast(false, "The SUMMON tab did not load") end
			post(PH.agents.manager, "manager", "Coder mode is on. The UFO is coming in with the Coder and the Driver.")
			logEvent("Coder mode ON, UFO summoned")
		else
			if HubAPI.autopilotStop then HubAPI.autopilotStop() end
			if HubAPI.despawn then HubAPI.despawn() end
			logEvent("Coder mode OFF, UFO sent away")
		end
	end
	coderModeLbl = menuRow("Coder mode: OFF", {{"TURN ON (summon UFO)", function() coderMode(true) end, MBLUE}, {"OFF", function() coderMode(false) end}})
	menuRow("Team memory", {{"SAVE TEAM", function() toast(save(), "Team saved") end, C3(46, 160, 100)}, {"LOAD TEAM", function()
		load()
		renderStories() renderList() renderPeople()
		toast(true, "Team loaded")
	end}})
	local scanLbl = menuRow("Checker: read the game", {{"SCAN GAME", function()
		task.spawn(function()
			toast(true, "Scanning...")
			scanGame()
			local ck = PH.agents.checker
			post(ck, "checker", checkerSummary())
			logEvent("Checker scanned the game")
		end)
	end, MBLUE}, {"MY TOOLS", function()
		local ck = PH.agents.checker
		local buttons, names = {}, {}
		local bp = lp:FindFirstChild("Backpack")
		local function add(tool)
			names[#names + 1] = tool.Name
			if #buttons < 3 then buttons[#buttons + 1] = {"REMOVE " .. tool.Name:sub(1, 8), function() tool:Destroy() end} end
		end
		if bp then for _, t in ipairs(bp:GetChildren()) do if t:IsA("Tool") then add(t) end end end
		if lp.Character then for _, t in ipairs(lp.Character:GetChildren()) do if t:IsA("Tool") then add(t) end end end
		post(ck, "checker", #names > 0 and ("You have: " .. table.concat(names, ", ")) or "You have no tools right now.", buttons)
		openConv("checker")
	end}})
	local iconLbl = menuRow("Icons: " .. "embedded" .. " (copy asset_icon.csv to the executor workspace for all)", {{"CHECK FILE", function()
		full = nil
		local f = loadFull()
		toast(f and true or false, f and "Full icon file loaded" or "File not found, using embedded icons")
	end}})
	local roleNames, roleIdx = {"coder", "engineer", "driver", "narrator", "reporter", "checker", "manager"}, 1
	local addRoleBtn
	menuRow("Add another AI to the team", {{"ROLE: coder", function() end}, {"ADD", function()
		summonAgent(roleNames[roleIdx])
		renderList()
		toast(true, "Added")
	end, C3(46, 160, 100)}})
	-- the ROLE button cycles through roles
	for _, d in ipairs(menuScroll:GetDescendants()) do
		if d:IsA("TextButton") and d.Text:find("^ROLE:") then
			addRoleBtn = d
			d.Activated:Connect(function()
				roleIdx = roleIdx % #roleNames + 1
				d.Text = "ROLE: " .. roleNames[roleIdx]
			end)
		end
	end

	---------------------------------------------------------------- floating chat head (toggle it on, drag it anywhere, tap to open)
	local head = new("Frame", {Name = "BONA_PhoneHead", Size = UDim2.new(0, 54, 0, 54), Position = UDim2.new(1, -80, 0.55, 0), BackgroundColor3 = MBLUE, BorderSizePixel = 0,
		Visible = false, ZIndex = 91, Active = true}, gui)
	corner(head, 54)
	new("UIStroke", {Color = WHITE, Thickness = 2, Transparency = 0.3}, head)
	head.DescendantAdded:Connect(function(d) if d:IsA("GuiObject") then d.ZIndex = 92 end end)
	iconImg(head, ICON.chats, 28, WHITE)
	badge = circle(head, 20, C3(255, 48, 64), 36, -4)
	badge.Visible = false
	local badgeLbl = new("TextLabel", {Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = WHITE, Text = "0"}, badge)
	local function openPhone(on)
		PH.open = on
		phone.Visible = on
		if on then
			fitScale()
			if PH.conv then openConv(PH.conv) else renderList() end
		end
		refreshBadge()
	end
	draggable(head, head, function() openPhone(not PH.open) end)
	refreshBadge = function()
		local n = 0
		for _, id in ipairs(PH.order) do n += PH.agents[id].unread end
		badge.Visible = n > 0 and not PH.open
		badgeLbl.Text = tostring(math.min(n, 99))
	end

	-- a banner that slides in when someone writes while the phone is closed
	local bannerN = 0
	bannerCard = function(title, text, color, convId)
		bannerN += 1
		local f = new("TextButton", {Name = "BONA_PhoneBanner", Text = "", AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.new(0, 300, 0, 56), BackgroundColor3 = BG,
			BackgroundTransparency = 0.05, AutoButtonColor = false, BorderSizePixel = 0, ZIndex = 95, Position = UDim2.new(0.5, 0, 0, -80)}, gui)
		corner(f, 16)
		new("UIStroke", {Color = color, Thickness = 2}, f)
		f.DescendantAdded:Connect(function(d) if d:IsA("GuiObject") then d.ZIndex = 96 end end)
		tl(f, title, 14, 6, 270, 16, 12, color, true)
		tl(f, text:gsub("```.-```", "[code]"):gsub("\n", " "), 14, 24, 274, 28, 11, WHITE)
		TweenService:Create(f, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Position = UDim2.new(0.5, 0, 0, 10 + ((bannerN % 3) * 4))}):Play()
		local function close()
			if not f.Parent then return end
			local tw = TweenService:Create(f, TweenInfo.new(0.3), {Position = UDim2.new(0.5, 0, 0, -80)})
			tw:Play()
			tw.Completed:Connect(function() f:Destroy() end)
		end
		f.Activated:Connect(function()
			close()
			openPhone(true)
			if convId then openConv(convId) end
		end)
		task.delay(5, close)
	end

	---------------------------------------------------------------- the hub tab: the toggle
	local pPh = addTab("Phone")
	local card = listCard(pPh, "AI TEAM PHONE")
	local setShow
	setShow = toggle(card, "Floating phone chat (drag it anywhere)", function(v)
		head.Visible = v
		if not v then openPhone(false) end
	end, false)
	txt(card, "Tap the blue bubble to open the phone. Drag the bubble or the top bar to move it.", UDim2.new(), UDim2.new(1, 0, 0, 14), {color = MUTED, size = 10})
	bannerSet = toggle(card, "Reporter pop-up alerts (someone came near)", function(v) PH.reporterBanner = v renderAlerts() saveSoon() end, PH.reporterBanner)
	chatBannerSet = toggle(card, "Chat pop-ups (when a teammate writes)", function(v) PH.banners = v saveSoon() end, PH.banners)
	local function pair(items)
		local r = new("Frame", {Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1}, card)
		new("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6)}, r)
		for _, it in ipairs(items) do
			local b = new("TextButton", {Text = it[1], Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = WHITE, BackgroundColor3 = it.color or WHITE,
				BackgroundTransparency = it.color and 0.2 or 0.9, AutoButtonColor = false, Size = UDim2.new(1 / #items, -(6 * (#items - 1)) / #items, 1, 0)}, r)
			corner(b, 10); stroke(b, 0.7, it.color and BLUE or WHITE)
			b.Activated:Connect(it[2])
		end
	end
	pair({{"OPEN PHONE", function() setShow(true) openPhone(true) end, color = BLUE2}, {"RESET POSITION", function()
		phone.Position = UDim2.new(1, -W - 20, 0, 24)
		head.Position = UDim2.new(1, -80, 0.55, 0)
	end}})
	pair({{"CODER MODE ON (UFO)", function() coderMode(true) end, color = BLUE2}, {"OFF", function() coderMode(false) end}})
	local order = 0
	for _, c in ipairs(card:GetChildren()) do
		if c:IsA("GuiObject") then order += 1 c.LayoutOrder = order end
	end
	local lay = card:FindFirstChildOfClass("UIListLayout")
	if lay then lay.SortOrder = Enum.SortOrder.LayoutOrder end


	-- the same Coder mode switch also lives in the SUMMON tab
	if HubAPI.summonPage then
		local sc = listCard(HubAPI.summonPage, "CODER MODE  -  UFO + AI TEAM")
		coderToggleSet = toggle(sc, "Coder mode: summon the UFO with your AI team", function(v) coderMode(v) end, false)
		txt(sc, "The Driver AI flies the UFO. Open the phone to talk to the team.", UDim2.new(), UDim2.new(1, 0, 0, 14), {color = MUTED, size = 10})
		local r2 = new("Frame", {Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1}, sc)
		local ob = new("TextButton", {Text = "OPEN PHONE", Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = WHITE, BackgroundColor3 = BLUE2,
			BackgroundTransparency = 0.2, AutoButtonColor = false, Size = UDim2.new(1, 0, 1, 0)}, r2)
		corner(ob, 10); stroke(ob, 0.7, BLUE)
		ob.Activated:Connect(function() setShow(true) openPhone(true) end)
		local lay2 = sc:FindFirstChildOfClass("UIListLayout")
		if lay2 then lay2.SortOrder = Enum.SortOrder.LayoutOrder end
		local k = 0
		for _, c in ipairs(sc:GetChildren()) do
			if c:IsA("GuiObject") then k += 1 c.LayoutOrder = k end
		end
	end

	renderStories()
	renderList()
	renderAlerts()
	-- the first time: the Manager says hello
	if #PH.agents.manager.hist == 0 then
		post(PH.agents.manager, "manager", "Hi! I'm your Manager. Ask me to find a player, write a script or turn on Coder mode. Your team is here: Coder, Engineer, Driver, Narrator, Reporter and Checker.")
		PH.agents.manager.unread = 0
	end
	refreshBadge()

	gui.Destroying:Connect(function()
		reporterConn:Disconnect()
		for _, c in ipairs(conns) do c:Disconnect() end
		save()
	end)
end
do
	local ok, err = pcall(BONA_initPhone)
	if not ok then warn("[BONA] Phone failed to load: " .. tostring(err)) end
end

local function BONA_initWings()
	local V, CF, ANG, rad = Vector3.new, CFrame.new, CFrame.Angles, math.rad
	local C3 = Color3.fromRGB
	local PLASTIC, NEONM = Enum.Material.SmoothPlastic, Enum.Material.Neon
	local BASE_K = 0.55                                       -- one unit of the wing drawing = 0.55 stud
	local ST = {kind = "none", size = 1, speed = 1, preset = 1, spread = false}
	local PRESETS = {
		angel = {{name = "WHITE", main = C3(250, 250, 255), edge = C3(255, 214, 120)}, {name = "GOLD", main = C3(255, 232, 160), edge = C3(255, 180, 50)},
			{name = "ICE", main = C3(215, 240, 255), edge = C3(110, 200, 255)}},
		demon = {{name = "BLOOD", main = C3(34, 10, 16), edge = C3(255, 50, 50), membrane = C3(150, 20, 30)},
			{name = "VOID", main = C3(20, 14, 34), edge = C3(190, 90, 255), membrane = C3(70, 30, 120)},
			{name = "FIRE", main = C3(40, 12, 6), edge = C3(255, 150, 30), membrane = C3(170, 50, 10)}},
	}
	local model, joints, st

	---------------------------------------------------------------- building the wings (flat drawing: X = outward, Y = up, Z = thin)
	local function axisX(pos, dir)
		dir = dir.Unit
		local up = (math.abs(dir.Y) < 0.95) and V(0, 1, 0) or V(0, 0, 1)
		local z = dir:Cross(up).Unit
		return CFrame.fromMatrix(pos, dir, z:Cross(dir).Unit, z)
	end
	local function planeCF(pos, dir)                          -- X along dir, thin side = world Z (for feathers and membranes)
		dir = dir.Unit
		return CFrame.fromMatrix(pos, dir, V(-dir.Y, dir.X, 0).Unit)
	end
	local function mk(parent, anchor, name, size, cf, color, mat, kind, trans)
		local p = Instance.new("Part")
		p.Name, p.Size, p.CFrame, p.Color, p.Material = name, size, cf, color, mat or PLASTIC
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Massless, p.CastShadow = false, false, false, false, true, false
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		if kind == "ball" then
			local m = Instance.new("SpecialMesh")
			m.MeshType = Enum.MeshType.Sphere
			m.Parent = p
		elseif kind == "cyl" then
			p.Shape = Enum.PartType.Cylinder
		end
		if trans then p.Transparency = trans end
		if anchor then
			local w = Instance.new("WeldConstraint")
			w.Part0, w.Part1 = anchor, p
			w.Parent = p
		end
		p.Parent = parent
		return p
	end
	local function hub(parent, anchor, name, cf)
		local p = mk(parent, nil, name, V(0.3, 0.3, 0.3), cf, C3(255, 255, 255), nil, nil, 1)
		local w = Instance.new("Weld")
		w.Part0, w.Part1 = anchor, p
		w.C0, w.C1 = anchor.CFrame:ToObjectSpace(cf), CFrame.new()
		w.Parent = p
		return p, w
	end
	local function rod(parent, anchor, name, a, b, d, color, mat)
		return mk(parent, anchor, name, V((b - a).Magnitude, d, d), axisX((a + b) / 2, b - a), color, mat, "cyl")
	end

	local function buildAngel(m, base, k, pr, J)
		for _, s in ipairs({-1, 1}) do
			local S0 = V(s * 1.6 * k, 0, 0)
			local shHub, shW = hub(m, base, "Shoulder", CF(S0))
			local P1 = S0 + V(s * 3.2 * k, 3.8 * k, 0.2 * k)
			local P2 = P1 + V(s * 4.4 * k, 1.6 * k, 0)
			local P3 = P2 + V(s * 4.6 * k, -1.4 * k, 0)
			rod(m, shHub, "ArmUpper", S0, P1, 0.9 * k, pr.edge, Enum.Material.Metal)
			local elHub, elW = hub(m, shHub, "Elbow", CF(P1))
			rod(m, elHub, "ArmMid", P1, P2, 0.75 * k, pr.edge, Enum.Material.Metal)
			rod(m, elHub, "ArmTip", P2, P3, 0.6 * k, pr.edge, Enum.Material.Metal)
			mk(m, elHub, "Knuckle", V(1.1 * k, 1.1 * k, 1.1 * k), CF(P2), pr.edge, NEONM, "ball")
			local function edgePoint(u)
				if u < 0.5 then return P1:Lerp(P2, u * 2) end
				return P2:Lerp(P3, (u - 0.5) * 2)
			end
			local rows = {
				{n = 10, a = 7.0, b = 13.5, w = 1.7, dy = 0, z = 0.00},
				{n = 9, a = 5.0, b = 10.0, w = 1.5, dy = 0.5, z = 0.05},
				{n = 8, a = 3.2, b = 6.5, w = 1.3, dy = 1.0, z = -0.05},
			}
			for ri, row in ipairs(rows) do
				for i = 0, row.n - 1 do
					local u = i / (row.n - 1)
					local b0 = edgePoint(0.03 + u * 0.94) + V(0, -row.dy * k, row.z * k)
					local th = rad(8 + u * 78)
					local dir = V(s * math.sin(th), -math.cos(th), 0)
					local len = (row.a + (row.b - row.a) * u ^ 0.8) * k
					mk(m, elHub, "Feather", V(len, row.w * k, 0.16 * k), planeCF(b0 + dir * (len / 2), dir), (ri == 1 and u > 0.8) and pr.edge or pr.main, PLASTIC, "ball")
				end
			end
			for i = 0, 5 do                                   -- small feathers near the body
				local u = i / 5
				local b0 = S0:Lerp(P1, 0.15 + u * 0.8)
				local th = rad(10 + u * 25)
				local dir = V(s * math.sin(th), -math.cos(th), 0)
				mk(m, shHub, "Covert", V(4.2 * k, 1.3 * k, 0.16 * k), planeCF(b0 + dir * (2.1 * k), dir), pr.main, PLASTIC, "ball")
			end
			J[#J + 1] = {s = s, sh = shW, shC0 = shW.C0, el = elW, elC0 = elW.C0}
		end
	end

	local function buildDemon(m, base, k, pr, J)
		for _, s in ipairs({-1, 1}) do
			local S0 = V(s * 1.6 * k, 0, 0)
			local shHub, shW = hub(m, base, "Shoulder", CF(S0))
			local P1 = S0 + V(s * 3.0 * k, 3.4 * k, 0.2 * k)
			local W = P1 + V(s * 4.6 * k, 1.8 * k, 0)
			rod(m, shHub, "ArmUpper", S0, P1, 1.0 * k, pr.main, PLASTIC)
			mk(m, shHub, "Shoulder", V(1.8 * k, 1.8 * k, 1.8 * k), CF(S0), pr.main, PLASTIC, "ball")
			local elHub, elW = hub(m, shHub, "Elbow", CF(P1))
			rod(m, elHub, "Forearm", P1, W, 0.85 * k, pr.main, PLASTIC)
			mk(m, elHub, "Wrist", V(1.3 * k, 1.3 * k, 1.3 * k), CF(W), pr.edge, NEONM, "ball")
			local claw = W + V(s * 1.5 * k, 1.9 * k, 0)                      -- thumb claw
			rod(m, elHub, "Claw", W, claw, 0.45 * k, pr.edge, NEONM)
			local fingers = {{V(s * 0.95, 0.31, 0), 8.5}, {V(s * 0.82, -0.57, 0), 11}, {V(s * 0.45, -0.89, 0), 11}, {V(s * 0.05, -1.0, 0), 8.5}}
			for i, f in ipairs(fingers) do
				local dir, len = f[1].Unit, f[2] * k
				local tip = W + dir * len
				rod(m, elHub, "Finger" .. i, W, tip, 0.42 * k, pr.main, PLASTIC)
				mk(m, elHub, "Membrane" .. i, V(len, 4.6 * k, 0.08 * k), planeCF(W + dir * (len / 2) + V(0, 0, 0.02 * k * i), dir), pr.membrane, PLASTIC, nil, 0.08)
				mk(m, elHub, "Tip" .. i, V(0.9 * k, 0.9 * k, 0.9 * k), CF(tip), pr.edge, NEONM, "ball")
			end
			local body = S0 + V(s * 0.6 * k, -7.6 * k, 0)                    -- skin between the last finger and the body
			local d5 = body - W
			rod(m, elHub, "Finger5", W, body, 0.34 * k, pr.main, PLASTIC)
			mk(m, elHub, "Membrane5", V(d5.Magnitude, 4.6 * k, 0.08 * k), planeCF(W + d5 / 2, d5), pr.membrane, PLASTIC, nil, 0.08)
			J[#J + 1] = {s = s, sh = shW, shC0 = shW.C0, el = elW, elC0 = elW.C0}
		end
	end

	local function buildWings(kind, presetIdx, k)
		local pr = PRESETS[kind][presetIdx] or PRESETS[kind][1]
		local m = Instance.new("Model")
		m.Name = "BONA_Wings"
		local base = mk(m, nil, "WingRoot", V(0.3, 0.3, 0.3), CF(0, 0, 0), C3(255, 255, 255), nil, nil, 1)
		m.PrimaryPart = base
		local J = {}
		if kind == "angel" then buildAngel(m, base, k, pr, J) else buildDemon(m, base, k, pr, J) end
		return m, J
	end

	---------------------------------------------------------------- putting them on the character
	local function removeWings()
		if model then model:Destroy() end
		model, joints = nil, nil
	end
	local function attach()
		removeWings()
		if ST.kind == "none" then return end
		local c = lp.Character
		local torso = c and (c:FindFirstChild("UpperTorso") or c:FindFirstChild("Torso"))
		if not torso then return end
		local m, J = buildWings(ST.kind, ST.preset, BASE_K * ST.size)
		m.Parent = c
		m:PivotTo(torso.CFrame * CF(0, 0.45, 0.62))
		local base = m.PrimaryPart
		local w = Instance.new("Weld")
		w.Part0, w.Part1, w.C0, w.C1 = torso, base, torso.CFrame:ToObjectSpace(base.CFrame), CFrame.new()
		w.Parent = base
		model, joints = m, J
		st = {amp = 0.1, fold = 0.7, rate = 1.4, base = 0.1, phase = 0}
	end
	lp.CharacterAdded:Connect(function()
		task.wait(0.7)
		attach()
	end)
	RunService.RenderStepped:Connect(function(dt)
		if not joints or not model or not model.Parent then return end
		local h = hum()
		local r = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
		if not h or not r then return end
		local vel = r.AssemblyLinearVelocity
		local speed = (vel * V(1, 0, 1)).Magnitude
		local amp, fold, rate, base
		if ST.spread or S.fly then amp, fold, rate, base = 0.5, 0, 5, 0.3                                    -- flying pose
		elseif h.FloorMaterial == Enum.Material.Air then amp, fold, rate, base = 0.6, 0, 6.5 + math.max(0, vel.Y) / 12, 0.25   -- jumping / falling
		elseif speed > 2 then amp, fold, rate, base = 0.22, 0.45, 3, 0.15                                    -- walking
		else amp, fold, rate, base = 0.07, 0.75, 1.4, 0.1 end                                                 -- standing: folded, breathing
		local a = 1 - math.exp(-dt * 6)
		st.amp, st.fold, st.rate, st.base = st.amp + (amp - st.amp) * a, st.fold + (fold - st.fold) * a, st.rate + (rate - st.rate) * a, st.base + (base - st.base) * a
		st.phase += dt * st.rate * ST.speed
		local flap = st.base + math.sin(st.phase) * st.amp
		local lag = math.sin(st.phase - 0.9) * st.amp * 0.6
		for _, j in ipairs(joints) do
			j.sh.C0 = j.shC0 * ANG(0, -j.s * 1.1 * st.fold, j.s * flap)
			j.el.C0 = j.elC0 * ANG(0, -j.s * 1.6 * st.fold, j.s * lag)
		end
	end)

	---------------------------------------------------------------- the WINGS tab
	local pW = addTab("Wings")
	local card = listCard(pW, "WINGS")
	local btns = {}
	local function restyle()
		for kind, b in pairs(btns) do
			b.BackgroundTransparency = (kind == ST.kind) and 0.1 or 0.85
			b.BackgroundColor3 = (kind == ST.kind) and BLUE2 or WHITE
		end
	end
	local function pair(items)
		local r = new("Frame", {Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1}, card)
		new("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6)}, r)
		for _, it in ipairs(items) do
			local b = new("TextButton", {Text = it[1], Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = WHITE, BackgroundColor3 = WHITE,
				BackgroundTransparency = 0.85, AutoButtonColor = false, Size = UDim2.new(1 / #items, -(6 * (#items - 1)) / #items, 1, 0)}, r)
			corner(b, 10); stroke(b, 0.7, BLUE)
			b.Activated:Connect(it[2])
			if it.kind then btns[it.kind] = b end
		end
	end
	local info = txt(card, "", UDim2.new(), UDim2.new(1, 0, 0, 16), {color = MUTED, size = 11})
	local function refreshInfo()
		local p = PRESETS[ST.kind] and PRESETS[ST.kind][ST.preset]
		info.Text = (ST.kind == "none") and "No wings" or (string.upper(ST.kind) .. " wings  -  color: " .. (p and p.name or ""))
	end
	local function choose(kind)
		ST.kind = kind
		ST.preset = 1
		restyle()
		refreshInfo()
		attach()
	end
	pair({{"NONE", function() choose("none") end, kind = "none"}, {"ANGEL", function() choose("angel") end, kind = "angel"}, {"DEMON", function() choose("demon") end, kind = "demon"}})
	pair({{"CHANGE COLOR", function()
		if ST.kind == "none" then return end
		ST.preset = ST.preset % #PRESETS[ST.kind] + 1
		refreshInfo()
		attach()
	end}})
	local rebuildToken = 0
	slider(card, "Wing size (%)", 50, 250, 100, function(v)
		ST.size = v / 100
		rebuildToken += 1
		local tok = rebuildToken
		task.delay(0.35, function() if tok == rebuildToken then attach() end end)
	end)
	slider(card, "Flap speed (%)", 40, 250, 100, function(v) ST.speed = v / 100 end)
	toggle(card, "Always spread wings (fly pose)", function(v) ST.spread = v end)
	txt(card, "Wings fold when you stand, flap when you walk, jump or fly. Only you see them.", UDim2.new(), UDim2.new(1, 0, 0, 14), {color = MUTED, size = 10})
	local lay = card:FindFirstChildOfClass("UIListLayout")
	if lay then lay.SortOrder = Enum.SortOrder.LayoutOrder end
	local n = 0
	for _, c in ipairs(card:GetChildren()) do
		if c:IsA("GuiObject") then n += 1 c.LayoutOrder = n end
	end
	restyle()
	refreshInfo()
	gui.Destroying:Connect(removeWings)
end
do
	local ok, err = pcall(BONA_initWings)
	if not ok then warn("[BONA] Wings failed to load: " .. tostring(err)) end
end

-- HITBOX: a box that stays exactly on you (no lag). NORMAL = fixed to your body. SMOOTH = exact position, eased turning.
local function BONA_initHitbox()
	local HB = {on = false, mode = "normal", w = 6, h = 8, trans = 0.75}
	local part
	local function clear()
		RunService:UnbindFromRenderStep("BONA_Hitbox")
		if part then part:Destroy() part = nil end
	end
	local function build()
		clear()
		if not HB.on then return end
		local c = lp.Character
		local root = c and c:FindFirstChild("HumanoidRootPart")
		if not root then return end
		local p = Instance.new("Part")
		p.Name, p.Size, p.Color, p.Material, p.Transparency = "BONA_Hitbox", Vector3.new(HB.w, HB.h, HB.w), Color3.fromRGB(64, 214, 255), Enum.Material.Neon, HB.trans
		p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Massless = false, false, false, false, true
		p.CFrame = root.CFrame
		if HB.mode == "normal" then
			p.Anchored = false
			local w = Instance.new("WeldConstraint")           -- joined to your body, so it can never be late
			w.Part0, w.Part1 = root, p
			w.Parent = p
		else
			p.Anchored = true
			local rot = root.CFrame.Rotation
			RunService:BindToRenderStep("BONA_Hitbox", Enum.RenderPriority.Camera.Value + 1, function(dt)
				if not root.Parent then return end
				rot = rot:Lerp(root.CFrame.Rotation, 1 - math.exp(-dt * 18))
				p.CFrame = CFrame.new(root.Position) * rot        -- the position is exact, only the turning is eased
			end)
		end
		local sb = Instance.new("SelectionBox")
		sb.Adornee, sb.Color3, sb.LineThickness, sb.SurfaceTransparency = p, Color3.fromRGB(64, 214, 255), 0.03, 1
		sb.Parent = p
		p.Parent = c
		part = p
	end
	lp.CharacterAdded:Connect(function()
		task.wait(0.6)
		build()
	end)
	local card = listCard(pPlayer, "Hitbox (stays with you)")
	toggle(card, "Show my hitbox", function(v) HB.on = v build() end)
	local mb = {}
	local function restyle()
		for m, b in pairs(mb) do
			b.BackgroundTransparency = (m == HB.mode) and 0.1 or 0.85
			b.BackgroundColor3 = (m == HB.mode) and BLUE2 or WHITE
		end
	end
	local r = new("Frame", {Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1}, card)
	new("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6)}, r)
	for _, m in ipairs({"normal", "smooth"}) do
		local b = new("TextButton", {Text = string.upper(m), Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = WHITE, BackgroundColor3 = WHITE,
			BackgroundTransparency = 0.85, AutoButtonColor = false, Size = UDim2.new(0.5, -3, 1, 0)}, r)
		corner(b, 10); stroke(b, 0.7, BLUE)
		b.Activated:Connect(function() HB.mode = m restyle() build() end)
		mb[m] = b
	end
	restyle()
	slider(card, "Width (studs)", 3, 30, HB.w, function(v) HB.w = v if part then part.Size = Vector3.new(HB.w, HB.h, HB.w) end end)
	slider(card, "Height (studs)", 4, 30, HB.h, function(v) HB.h = v if part then part.Size = Vector3.new(HB.w, HB.h, HB.w) end end)
	slider(card, "See-through (%)", 0, 95, 75, function(v) HB.trans = v / 100 if part then part.Transparency = HB.trans end end)
	local lay = card:FindFirstChildOfClass("UIListLayout")
	if lay then lay.SortOrder = Enum.SortOrder.LayoutOrder end
	local n = 0
	for _, c in ipairs(card:GetChildren()) do
		if c:IsA("GuiObject") then n += 1 c.LayoutOrder = n end
	end
	gui.Destroying:Connect(clear)
end
do
	local ok, err = pcall(BONA_initHitbox)
	if not ok then warn("[BONA] Hitbox failed to load: " .. tostring(err)) end
end

local function BONA_initBattle()
	local HttpService = game:GetService("HttpService")
	local Debris = game:GetService("Debris")
	local GREENC, REDC = Color3.fromRGB(120, 230, 165), Color3.fromRGB(255, 120, 130)
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local ARENA_POS = V(0, 5000, 0)       -- one fixed sky arena every fighter teleports to
	local MAXHP = 100

	local BT = {on = false, hp = MAXHP, dead = false, url = "", code = "ARENA", id = tostring(lp.UserId),
		name = lp.DisplayName, others = {}, prevCF = nil, gen = 0}
	local cds = {kamui = 0, gale = 0, slam = 0}
	local function toast(ok, msg) if PopupHub.show then PopupHub.show(ok, msg) end end
	local function rootPart() local c = lp.Character return c and c:FindFirstChild("HumanoidRootPart") end

	---------------------------------------------------------------- Firebase (its own small arena room, separate from the vehicle lobby)
	local function fbBase()
		local base = BT.url:gsub("%s+", ""):gsub("/+$", "")
		if not base:match("^https?://") then base = "https://" .. base end
		return base
	end
	local function fbReq(method, path, body)
		local req = request or http_request or (syn and syn.request) or (http and http.request)
		if not req then return nil, "this executor has no request function" end
		local url = fbBase() .. "/" .. path .. ".json"
		local ok1, res = pcall(req, {Url = url, Method = method, Headers = {["Content-Type"] = "application/json"},
			Body = body and HttpService:JSONEncode(body) or nil})
		if not ok1 then return nil, tostring(res) end
		if not res.StatusCode or res.StatusCode < 200 or res.StatusCode >= 300 then return nil, "database said " .. tostring(res.StatusCode) end
		if res.Body == nil or res.Body == "" or res.Body == "null\n" then return nil end
		local okj, data = pcall(function() return HttpService:JSONDecode(res.Body) end)
		if not okj then return nil, "bad answer from the database" end
		return data
	end

	local statusLbl, hudSelf, hudList, fightersList, renderFighters
	local function setStatus(text, color)
		if statusLbl then statusLbl.Text, statusLbl.TextColor3 = text, color or MUTED end
	end

	local function pushHit(targetId, dmg)
		fbReq("PUT", "battles/" .. BT.code .. "/hits/" .. targetId .. "/" .. BT.id .. "_" .. os.time() .. "_" .. math.random(1000, 9999),
			{dmg = dmg, fromName = BT.name, t = os.time()})
	end
	local function applyIncomingHits(hitsNode)
		if type(hitsNode) ~= "table" then return end
		for key, h in pairs(hitsNode) do
			if type(h) == "table" and not BT.dead then
				BT.hp = math.max(0, BT.hp - (tonumber(h.dmg) or 0))
				toast(false, tostring(h.fromName or "Someone") .. " hit you for " .. tostring(math.floor(tonumber(h.dmg) or 0)))
				if BT.hp <= 0 then
					BT.dead = true
					toast(false, "You were defeated by " .. tostring(h.fromName or "someone"))
					task.delay(3, function() BT.hp, BT.dead = MAXHP, false end)
				end
			end
			fbReq("DELETE", "battles/" .. BT.code .. "/hits/" .. BT.id .. "/" .. key)
		end
	end
	local function myState() return {name = BT.name, hp = math.floor(BT.hp), dead = BT.dead, t = os.time()} end
	local function syncOnce()
		fbReq("PUT", "battles/" .. BT.code .. "/players/" .. BT.id, myState())
		local room = fbReq("GET", "battles/" .. BT.code) or {}
		local now, list = os.time(), {}
		for id, p in pairs(type(room.players) == "table" and room.players or {}) do
			if type(p) == "table" and id ~= BT.id and now - (tonumber(p.t) or 0) < 7 then
				list[#list + 1] = {id = id, name = tostring(p.name or "?"), hp = tonumber(p.hp) or 0, dead = p.dead == true}
			elseif type(p) == "table" and id ~= BT.id then
				fbReq("DELETE", "battles/" .. BT.code .. "/players/" .. id)        -- stale, left without saying goodbye
			end
		end
		BT.others = list
		applyIncomingHits(type(room.hits) == "table" and room.hits[BT.id] or nil)
	end
	local function disconnectBattle()
		BT.on, BT.gen = false, BT.gen + 1
		fbReq("DELETE", "battles/" .. BT.code .. "/players/" .. BT.id)
	end
	local function connectBattle(urlBox, codeBox)
		BT.url = urlBox.Text:match("^%s*(.-)%s*$")
		BT.code = codeBox.Text:match("^%s*(.-)%s*$"):upper()
		if BT.code == "" then BT.code = "ARENA" end
		if BT.url == "" then setStatus("Type the Firebase URL first", REDC) return end
		BT.on, BT.hp, BT.dead = true, MAXHP, false
		local gen = BT.gen
		setStatus("Connecting...")
		task.spawn(function()
			while BT.on and BT.gen == gen do
				local t0 = os.clock()
				local ok1, err = pcall(syncOnce)
				if ok1 then
					setStatus("In the arena \"" .. BT.code .. "\"  -  " .. #BT.others .. " other fighter(s)", GREENC)
					renderFighters()
				else
					setStatus("Problem: " .. tostring(err), REDC)
				end
				task.wait(math.max(0.08, 0.15 - (os.clock() - t0)))
			end
		end)
	end

	---------------------------------------------------------------- the arena itself (a floating platform everyone can see, client-side)
	local function buildPlatform()
		if workspace:FindFirstChild("BONA_ArenaPlatform") then return end
		local p = Instance.new("Part")
		p.Name, p.Size, p.Anchored, p.CanCollide = "BONA_ArenaPlatform", V(140, 4, 140), true, true
		p.Material, p.Color, p.CFrame = Enum.Material.Metal, Color3.fromRGB(40, 50, 90), CF(ARENA_POS)
		p.Parent = workspace
		local ring = Instance.new("Part")
		ring.Name, ring.Shape, ring.Size = "Ring", Enum.PartType.Cylinder, V(1, 148, 148)
		ring.Anchored, ring.CanCollide, ring.Material, ring.Color, ring.Transparency = true, false, Enum.Material.Neon, Color3.fromRGB(120, 170, 255), 0.35
		ring.CFrame = CF(ARENA_POS) * ANG(0, 0, math.pi / 2)
		ring.Parent = p
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness, light.Parent = Color3.fromRGB(120, 170, 255), 60, 2, p
	end
	local function enterArena(urlBox, codeBox)
		local root = rootPart()
		if not root then return end
		BT.prevCF = root.CFrame
		buildPlatform()
		root.CFrame = CF(ARENA_POS + V(math.random(-25, 25), 6, math.random(-25, 25)))
		connectBattle(urlBox, codeBox)
	end
	local function leaveArena()
		disconnectBattle()
		local root = rootPart()
		if root and BT.prevCF then root.CFrame = BT.prevCF end
	end
	lp.CharacterAdded:Connect(function() BT.hp, BT.dead = MAXHP, false end)

	---------------------------------------------------------------- abilities: real players physically in the arena, damage only applies if they're also in Firebase's fighter list (so only people running the script get hurt)
	local function nearbyTargets(radius)
		local root = rootPart()
		if not root then return {} end
		local hits = {}
		for _, o in ipairs(BT.others) do
			local plr = Players:GetPlayerByUserId(tonumber(o.id) or -1)
			local theirRoot = plr and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
			if theirRoot and (theirRoot.Position - root.Position).Magnitude <= radius then
				hits[#hits + 1] = {id = o.id, name = o.name}
			end
		end
		return hits
	end
	local function flashTransparent(seconds)
		local char = lp.Character
		if not char then return end
		for _, d in ipairs(char:GetDescendants()) do
			if d:IsA("BasePart") or d:IsA("Decal") then d.LocalTransparencyModifier = 0.75 end
		end
		task.delay(seconds, function()
			local c2 = lp.Character
			if c2 then for _, d in ipairs(c2:GetDescendants()) do if d:IsA("BasePart") or d:IsA("Decal") then d.LocalTransparencyModifier = 0 end end end
		end)
	end
	local function ring(pos, color, size)
		local r = Instance.new("Part")
		r.Anchored, r.CanCollide, r.CanQuery, r.CanTouch, r.CastShadow = true, false, false, false, false
		r.Shape, r.Material, r.Color, r.Size = Enum.PartType.Cylinder, Enum.Material.Neon, color, V(0.6, 2, 2)
		r.CFrame = CF(pos) * ANG(0, 0, math.pi / 2)
		r.Parent = workspace
		TweenService:Create(r, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Size = V(0.6, size, size), Transparency = 1}):Play()
		Debris:AddItem(r, 0.6)
	end
	local function abilityKamui()
		if cds.kamui > 0 or not BT.on or BT.dead then return end
		cds.kamui = 6
		local root = rootPart()
		if not root then return end
		flashTransparent(0.25)
		root.CFrame = root.CFrame + root.CFrame.LookVector * 24
		ring(root.Position, Color3.fromRGB(255, 70, 70), 16)
		for _, t in ipairs(nearbyTargets(9)) do pushHit(t.id, 20) end
		toast(true, "Kamui Warp")
	end
	local function abilityGale()
		if cds.gale > 0 or not BT.on or BT.dead then return end
		cds.gale = 8
		local root = rootPart()
		if not root then return end
		local att = Instance.new("Attachment")
		att.Parent = root
		local lv = Instance.new("LinearVelocity")
		lv.Attachment0, lv.RelativeTo, lv.MaxForce = att, Enum.ActuatorRelativeTo.World, math.huge
		lv.VectorVelocity = V(0, 85, 0) + root.CFrame.LookVector * 22
		lv.Parent = root
		Debris:AddItem(lv, 0.35)
		Debris:AddItem(att, 0.4)
		ring(root.Position, Color3.fromRGB(180, 230, 255), 14)
		for _, t in ipairs(nearbyTargets(14)) do pushHit(t.id, 15) end
		toast(true, "Rising Gale! (opponents near you take damage, but only your own jump launches you)")
	end
	local function abilitySlam()
		if cds.slam > 0 or not BT.on or BT.dead then return end
		cds.slam = 10
		local root = rootPart()
		if not root then return end
		ring(root.Position, Color3.fromRGB(255, 50, 60), 40)
		for _, t in ipairs(nearbyTargets(16)) do pushHit(t.id, 25) end
		toast(true, "Mangekyo Slam!")
	end
	RunService.Heartbeat:Connect(function(dt)
		for k, v in pairs(cds) do if v > 0 then cds[k] = math.max(0, v - dt) end end
	end)

	---------------------------------------------------------------- keybinds (1, 2, 3)
	ContextActionService:BindActionAtPriority("BONA_BattleKamui", function(_, st) if st == Enum.UserInputState.Begin then abilityKamui() end return Enum.ContextActionResult.Pass end, false, 2000000, Enum.KeyCode.One)
	ContextActionService:BindActionAtPriority("BONA_BattleGale", function(_, st) if st == Enum.UserInputState.Begin then abilityGale() end return Enum.ContextActionResult.Pass end, false, 2000000, Enum.KeyCode.Two)
	ContextActionService:BindActionAtPriority("BONA_BattleSlam", function(_, st) if st == Enum.UserInputState.Begin then abilitySlam() end return Enum.ContextActionResult.Pass end, false, 2000000, Enum.KeyCode.Three)

	---------------------------------------------------------------- on-screen HUD (visible even with the hub closed)
	local hud = new("Frame", {Name = "BONA_BattleHUD", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 14),
		Size = UDim2.new(0, 260, 0, 20), BackgroundTransparency = 1, Visible = false}, gui)
	local function bar(parent, y, label, color)
		local row = new("Frame", {Position = UDim2.new(0, 0, 0, y), Size = UDim2.new(1, 0, 0, 18), BackgroundColor3 = INK, BackgroundTransparency = 0.25, BorderSizePixel = 0}, parent)
		corner(row, 8)
		local fill = new("Frame", {Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = color, BorderSizePixel = 0}, row)
		corner(fill, 8)
		local text = txt(row, label, UDim2.new(0, 6, 0, 0), UDim2.new(1, -12, 1, 0), {size = 11, bold = true, align = Enum.TextXAlignment.Left})
		return fill, text
	end
	local selfFill, selfText = bar(hud, 0, "You: 100/100", GREENC)
	local hudOthers = new("Frame", {Position = UDim2.new(0, 0, 0, 22), Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1}, hud)
	new("UIListLayout", {Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder}, hudOthers)
	RunService.Heartbeat:Connect(function()
		hud.Visible = BT.on
		if not BT.on then return end
		selfFill.Size = UDim2.new(math.clamp(BT.hp / MAXHP, 0, 1), 0, 1, 0)
		selfFill.BackgroundColor3 = (BT.hp / MAXHP > 0.3) and GREENC or REDC
		selfText.Text = "You: " .. math.floor(BT.hp) .. "/" .. MAXHP .. (BT.dead and "  (defeated)" or "")
		for i, c in ipairs(hudOthers:GetChildren()) do if c:IsA("Frame") then c:Destroy() end end
		for i, o in ipairs(BT.others) do
			if i <= 3 then
				local f = bar(hudOthers, (i - 1) * 22, o.name .. ": " .. o.hp .. "/" .. MAXHP .. (o.dead and " (down)" or ""), (o.hp / MAXHP > 0.3) and Color3.fromRGB(230, 120, 255) or REDC)
				f.Size = UDim2.new(math.clamp(o.hp / MAXHP, 0, 1), 0, 1, 0)
			end
		end
	end)

	---------------------------------------------------------------- THE BATTLE TAB
	local pB = addTab("Battle")
	local function pair(parent, items)
		local r = new("Frame", {Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1}, parent)
		new("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6)}, r)
		for _, it in ipairs(items) do
			local b = new("TextButton", {Text = it[1], Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = WHITE, BackgroundColor3 = it.color or WHITE,
				BackgroundTransparency = it.color and 0.2 or 0.9, AutoButtonColor = false, Size = UDim2.new(1 / #items, -(6 * (#items - 1)) / #items, 1, 0)}, r)
			corner(b, 10); stroke(b, 0.7, it.color and BLUE or WHITE)
			b.Activated:Connect(it[2])
		end
	end
	local function field(parent, placeholder, text)
		local tb = new("TextBox", {PlaceholderText = placeholder, Text = text or "", Font = Enum.Font.Gotham, TextSize = 12, TextColor3 = WHITE,
			PlaceholderColor3 = MUTED, BackgroundColor3 = INK, BackgroundTransparency = 0.3, ClearTextOnFocus = false,
			TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, 0, 0, 32)}, parent)
		corner(tb, 8); stroke(tb, 0.7, BLUE)
		new("UIPadding", {PaddingLeft = UDim.new(0, 10)}, tb)
		return tb
	end
	local function fixOrder(card)
		local lay = card:FindFirstChildOfClass("UIListLayout")
		if lay then lay.SortOrder = Enum.SortOrder.LayoutOrder end
		local n = 0
		for _, c in ipairs(card:GetChildren()) do
			if c:IsA("GuiObject") then n += 1 c.LayoutOrder = n end
		end
	end

	local arenaCard = listCard(pB, "BATTLE ARENA")
	txt(arenaCard, "Everyone who taps ENTER ARENA with the same code and Firebase address meets in one sky arena and can fight. Only people also running this hub take damage.", UDim2.new(), UDim2.new(1, 0, 0, 28), {color = MUTED, size = 10})
	local urlBox = field(arenaCard, "Firebase URL (https://xxx.firebasedatabase.app)", (HubAPI.firebaseUrl and HubAPI.firebaseUrl()) or "")
	local codeBox = field(arenaCard, "Arena code (anyone using this code meets here)", "ARENA")
	pair(arenaCard, {{"ENTER ARENA", function() enterArena(urlBox, codeBox) end, color = BLUE2}, {"LEAVE ARENA", leaveArena}})
	statusLbl = txt(arenaCard, "Not in the arena", UDim2.new(), UDim2.new(1, 0, 0, 16), {color = MUTED, size = 11})
	fixOrder(arenaCard)

	local abCard = listCard(pB, "ABILITIES  -  OBITO")
	local head = new("Frame", {Size = UDim2.new(1, 0, 0, 56), BackgroundTransparency = 1}, abCard)
	local portrait = new("ImageLabel", {Image = "rbxassetid://6994187978", BackgroundColor3 = INK, Size = UDim2.new(0, 50, 0, 50), BorderSizePixel = 0}, head)
	corner(portrait, 12); stroke(portrait, 0.5, BLUE)
	txt(head, "Obito", UDim2.new(0, 60, 0, 6), UDim2.new(1, -60, 0, 18), {font = Enum.Font.GothamBold, size = 14})
	txt(head, "Press 1, 2, 3 or tap the buttons below", UDim2.new(0, 60, 0, 26), UDim2.new(1, -60, 0, 14), {color = MUTED, size = 10})
	local function abilityButton(parent, title, sub, cdKey, cb)
		local b = new("TextButton", {Text = "", Size = UDim2.new(1, 0, 0, 44), BackgroundColor3 = WHITE, BackgroundTransparency = 0.9, AutoButtonColor = false}, parent)
		corner(b, 10); stroke(b, 0.7, BLUE)
		local t1 = txt(b, title, UDim2.new(0, 10, 0, 4), UDim2.new(1, -90, 0, 18), {font = Enum.Font.GothamBold, size = 13})
		txt(b, sub, UDim2.new(0, 10, 0, 22), UDim2.new(1, -90, 0, 18), {color = MUTED, size = 10})
		local cdLbl = txt(b, "", UDim2.new(1, -74, 0, 0), UDim2.new(0, 64, 1, 0), {size = 16, bold = true, color = BLUE, align = Enum.TextXAlignment.Center})
		b.Activated:Connect(cb)
		RunService.Heartbeat:Connect(function() cdLbl.Text = (cds[cdKey] > 0.05) and (string.format("%.1fs", cds[cdKey])) or "READY" end)
		return b
	end
	abilityButton(abCard, "1 - Kamui Warp", "Phase forward and strike; 20 dmg", "kamui", abilityKamui)
	abilityButton(abCard, "2 - Rising Gale", "Blast upward and forward; 15 dmg to those near you", "gale", abilityGale)
	abilityButton(abCard, "3 - Mangekyo Slam", "Shockwave around you; 25 dmg", "slam", abilitySlam)
	fixOrder(abCard)

	local fCard = listCard(pB, "FIGHTERS HERE")
	fightersList = new("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1}, fCard)
	new("UIListLayout", {Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder}, fightersList)
	fixOrder(fCard)
	renderFighters = function()
		for _, c in ipairs(fightersList:GetChildren()) do if c:IsA("Frame") then c:Destroy() end end
		if #BT.others == 0 then
			txt(fightersList, "Nobody else here yet.", UDim2.new(), UDim2.new(1, 0, 0, 18), {color = MUTED, size = 11})
			return
		end
		for i, o in ipairs(BT.others) do
			local r = new("Frame", {LayoutOrder = i, Size = UDim2.new(1, 0, 0, 26), BackgroundColor3 = WHITE, BackgroundTransparency = 0.93, BorderSizePixel = 0}, fightersList)
			corner(r, 8)
			txt(r, o.name .. "  -  " .. o.hp .. "/" .. MAXHP .. (o.dead and "  (defeated)" or ""), UDim2.new(0, 10, 0, 0), UDim2.new(1, -20, 1, 0), {size = 12})
		end
	end
	renderFighters()

	gui.Destroying:Connect(function()
		if BT.on then disconnectBattle() end
	end)
end
do
	local ok, err = pcall(BONA_initBattle)
	if not ok then warn("[BONA] Battle failed to load: " .. tostring(err)) end
end

local pVis = addTab("Visuals")

local toolCard = listCard(pVis, "Player Tools  (see what they hold)")
local GREENC = Color3.fromRGB(120, 230, 165)
local toolInfo = txt(toolCard, "Pick who to watch, then turn it on.", UDim2.new(), UDim2.new(1, 0, 0, 16), {color = MUTED, size = 11})
local watch, tags, toolToggleSet = {}, {}, nil
local function clearTag(p)
	local t = tags[p]
	if t then t:Destroy() tags[p] = nil end
end
local function makeTag(p)
	local c = p.Character
	local head = c and c:FindFirstChild("Head")
	if not head then return end
	clearTag(p)
	local bb = new("BillboardGui", {Name = "BONA_ToolTag", Adornee = head, Size = UDim2.new(0, 160, 0, 36), StudsOffset = Vector3.new(0, 2.6, 0), AlwaysOnTop = true}, head)
	txt(bb, p.DisplayName, UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 0, 16), {color = BLUE, size = 12, bold = true, align = Enum.TextXAlignment.Center})
	local toolLbl = txt(bb, "no tool", UDim2.new(0, 0, 0, 16), UDim2.new(1, 0, 0, 18), {color = WHITE, size = 13, bold = true, align = Enum.TextXAlignment.Center})
	tags[p] = bb
	return toolLbl
end
local function currentTool(p)
	local c = p.Character
	local t = c and c:FindFirstChildOfClass("Tool")
	return t and t.Name or nil
end
local conn
local function setWatching(on)
	if conn then conn:Disconnect() conn = nil end
	if not on then
		for p in pairs(tags) do clearTag(p) end
		return
	end
	local labels = {}
	for p in pairs(watch) do
		if p ~= lp then labels[p] = makeTag(p) end
	end
	conn = RunService.Heartbeat:Connect(function()
		for p in pairs(watch) do
			if p.Parent and p ~= lp then
				local lbl = labels[p]
				if not lbl or not tags[p] or not tags[p].Parent then lbl = makeTag(p) labels[p] = lbl end
				if lbl then
					local name = currentTool(p)
					lbl.Text = name or "no tool"
					lbl.TextColor3 = name and GREENC or MUTED
				end
			end
		end
	end)
end
local function refreshList()
	toolInfo.Text = "Pick who to watch, then turn it on."
end
toolToggleSet = toggle(toolCard, "Show tools for the people I picked", function(v) setWatching(v) end)
local peopleGrid = new("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1}, toolCard)
new("UIListLayout", {Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder}, peopleGrid)
local rows = {}
local function renderPeople()
	for _, c in ipairs(peopleGrid:GetChildren()) do if c:IsA("Frame") then c:Destroy() end end
	rows = {}
	for i, p in ipairs(Players:GetPlayers()) do
		if p ~= lp then
			local r = new("Frame", {LayoutOrder = i, Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = WHITE, BackgroundTransparency = 0.93, BorderSizePixel = 0}, peopleGrid)
			corner(r, 8)
			txt(r, p.DisplayName, UDim2.new(0, 10, 0, 0), UDim2.new(1, -70, 1, 0), {size = 12})
			local b = new("TextButton", {Text = watch[p] and "WATCHING" or "WATCH", Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = WHITE,
				BackgroundColor3 = watch[p] and GREENC or INK, BackgroundTransparency = 0.2, AutoButtonColor = false,
				AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0), Size = UDim2.new(0, 84, 0, 22)}, r)
			corner(b, 8)
			b.Activated:Connect(function()
				watch[p] = not watch[p] or nil
				if watch[p] then watch[p] = true end
				b.Text = watch[p] and "WATCHING" or "WATCH"
				b.BackgroundColor3 = watch[p] and GREENC or INK
				if not watch[p] then clearTag(p) end
				if conn and watch[p] then makeTag(p) end
			end)
		end
	end
end
local function pair(items)
	local r = new("Frame", {Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1}, toolCard)
	new("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6)}, r)
	for _, it in ipairs(items) do
		local b = new("TextButton", {Text = it[1], Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = WHITE, BackgroundColor3 = it.color or WHITE,
			BackgroundTransparency = it.color and 0.2 or 0.9, AutoButtonColor = false, Size = UDim2.new(1 / #items, -(6 * (#items - 1)) / #items, 1, 0)}, r)
		corner(b, 10); stroke(b, 0.7, it.color and BLUE or WHITE)
		b.Activated:Connect(it[2])
	end
	return r
end
local chooseRow = pair({{"WATCH ALL", function()
	for _, p in ipairs(Players:GetPlayers()) do if p ~= lp then watch[p] = true end end
	renderPeople()
end, color = BLUE2}, {"CLEAR", function()
	for p in pairs(watch) do clearTag(p) end
	watch = {}
	renderPeople()
end}})
chooseRow.LayoutOrder = -1
Players.PlayerAdded:Connect(function() task.defer(renderPeople) end)
Players.PlayerRemoving:Connect(function(p) watch[p] = nil clearTag(p) task.defer(renderPeople) end)
do
	local lay = toolCard:FindFirstChildOfClass("UIListLayout")
	if lay then lay.SortOrder = Enum.SortOrder.LayoutOrder end
	local n = 0
	for _, c in ipairs(toolCard:GetChildren()) do
		if c:IsA("GuiObject") then n += 1 c.LayoutOrder = n end
	end
end
renderPeople()
gui.Destroying:Connect(function()
	if conn then conn:Disconnect() end
	for p in pairs(tags) do clearTag(p) end
end)

local vc = listCard(pVis, "World & Players")
HubAPI.esp = toggle(vc, "Player ESP", function(v)
	S.esp = v
	for _, p in ipairs(Players:GetPlayers()) do if v then addESP(p) else clearESP(p) end end
end)
toggle(vc, "Fullbright", function(v) setFullbright(v) end)

-- DAY & NIGHT: only changes what you see. Smooth change, optional lock so the game cannot change it back.
do
	local tc = listCard(pVis, "Day & Night")
	local lockOn, lockTime, freezeUntil = false, Lighting.ClockTime, 0
	local timeInfo = txt(tc, "", UDim2.new(), UDim2.new(1, 0, 0, 16), {color = MUTED, size = 11})
	local function fmt(t) return string.format("%02d:%02d", math.floor(t) % 24, math.floor((t % 1) * 60)) end
	local function refresh() timeInfo.Text = "Time of day: " .. fmt(Lighting.ClockTime) .. (lockOn and "   (locked)" or "") end
	local function goTo(target)
		target = target % 24
		lockTime = target
		freezeUntil = os.clock() + 1.8
		local from = Lighting.ClockTime
		local to = target
		if to < from then to += 24 end                    -- always move forward in time, like a real day
		task.spawn(function()
			local t0 = os.clock()
			while true do
				local a = math.clamp((os.clock() - t0) / 1.6, 0, 1)
				a = a * a * (3 - 2 * a)
				Lighting.ClockTime = (from + (to - from) * a) % 24
				if a >= 1 then break end
				RunService.Heartbeat:Wait()
			end
			Lighting.ClockTime = target
			refresh()
		end)
	end
	local function buttons(items)
		local r = new("Frame", {Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1}, tc)
		new("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6)}, r)
		for _, it in ipairs(items) do
			local b = new("TextButton", {Text = it[1], Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = WHITE, BackgroundColor3 = it[3] or WHITE,
				BackgroundTransparency = it[3] and 0.2 or 0.9, AutoButtonColor = false, Size = UDim2.new(1 / #items, -(6 * (#items - 1)) / #items, 1, 0)}, r)
			corner(b, 10); stroke(b, 0.7, it[3] and BLUE or WHITE)
			b.Activated:Connect(it[2])
		end
	end
	buttons({{"DAY", function() goTo(13) end, Color3.fromRGB(230, 170, 40)}, {"SUNSET", function() goTo(18) end, Color3.fromRGB(220, 100, 60)}})
	buttons({{"NIGHT", function() goTo(0) end, Color3.fromRGB(40, 60, 140)}, {"SUNRISE", function() goTo(6) end, Color3.fromRGB(200, 120, 160)}})
	slider(tc, "Clock time (hour)", 0, 24, math.floor(Lighting.ClockTime), function(v)
		lockTime = v % 24
		freezeUntil = 0
		Lighting.ClockTime = lockTime
		refresh()
	end)
	toggle(tc, "Lock this time (keeps it even if the game changes it)", function(v)
		lockOn = v
		lockTime = Lighting.ClockTime
		refresh()
	end)
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		if lockOn and os.clock() > freezeUntil and math.abs(Lighting.ClockTime - lockTime) > 0.01 then Lighting.ClockTime = lockTime end
		acc += dt
		if acc > 0.5 then acc = 0 refresh() end
	end)
	refresh()
	local lay = tc:FindFirstChildOfClass("UIListLayout")
	if lay then lay.SortOrder = Enum.SortOrder.LayoutOrder end
	local n = 0
	for _, c in ipairs(tc:GetChildren()) do
		if c:IsA("GuiObject") then n += 1 c.LayoutOrder = n end
	end
end

-- INSTANT GRAB: removes the hold time on every ProximityPrompt and restores it when switched off.
-- Works for PC (key) and mobile (tap) because it only changes HoldDuration; new prompts are picked up automatically.
do
	local grabCard = listCard(pVis, "Instant Grab")
	local info = txt(grabCard, "Off", UDim2.new(), UDim2.new(1, 0, 0, 16), {color = MUTED, size = 11})

	local enabled = false
	local original = {}   -- prompt -> original HoldDuration
	local links = {}      -- prompt -> {changed connection, destroying connection}
	local count = 0
	local addedConn

	local function setInfo()
		info.Text = enabled and ("On  -  " .. count .. " prompt(s) instant") or "Off"
	end

	local function forget(prompt)
		local c = links[prompt]
		if c then
			c[1]:Disconnect()
			c[2]:Disconnect()
			links[prompt] = nil
		end
		if original[prompt] ~= nil then
			original[prompt] = nil
			count -= 1
		end
	end

	local function grab(prompt)
		if original[prompt] ~= nil then return end
		original[prompt] = prompt.HoldDuration
		count += 1
		if prompt.HoldDuration ~= 0 then prompt.HoldDuration = 0 end
		links[prompt] = {
			-- if the game sets a hold time again, remember it (for restore) and keep it instant
			prompt:GetPropertyChangedSignal("HoldDuration"):Connect(function()
				local v = prompt.HoldDuration
				if enabled and v ~= 0 then
					original[prompt] = v
					prompt.HoldDuration = 0
				end
			end),
			prompt.Destroying:Connect(function() forget(prompt) end),
		}
	end

	local function release()
		for prompt, hold in pairs(original) do
			if prompt.Parent then prompt.HoldDuration = hold end
		end
		for _, c in pairs(links) do
			c[1]:Disconnect()
			c[2]:Disconnect()
		end
		original, links, count = {}, {}, 0
	end

	-- scan the prompts that already exist (in small slices so the game never hitches)
	local function scan()
		local n = 0
		for _, d in ipairs(workspace:GetDescendants()) do
			if d:IsA("ProximityPrompt") then grab(d) end
			n += 1
			if n % 800 == 0 then
				task.wait()
				if not enabled then return end
			end
		end
		setInfo()
	end

	toggle(grabCard, "Instant Grab", function(v)
		enabled = v
		if addedConn then addedConn:Disconnect() addedConn = nil end
		if v then
			addedConn = workspace.DescendantAdded:Connect(function(d)
				if d:IsA("ProximityPrompt") then
					grab(d)
					setInfo()
				end
			end)
			setInfo()
			task.spawn(scan)
		else
			release()
			setInfo()
		end
	end)
end

---------------------------------------------------------------- MISC PAGE
local pMisc = addTab("Misc")
local mc = listCard(pMisc, "Utilities")
toggle(mc, "Avatar Panel", function(v) avatarPanel.Visible = v end, true)
local loadAvatar
button(mc, "Refresh Avatar", function() if loadAvatar then loadAvatar() end end)
button(mc, "Rejoin Server", function() TeleportService:Teleport(game.PlaceId, lp) end)
button(mc, "Reset Character", function() local h = hum() if h then h.Health = 0 end end)
button(mc, "Destroy UI", function() stopFly() gui:Destroy() end)

-- Fake badge picker (tap a badge to show / hide it next to you)
do

local fpsCard = listCard(pMisc, "FPS Cap")
local fpsInfo = txt(fpsCard, "", UDim2.new(), UDim2.new(1, 0, 0, 16), {color = MUTED, size = 11})
local fpsBox = new("TextBox", {PlaceholderText = "FPS, e.g. 67", Text = "", Font = Enum.Font.Gotham, TextSize = 12, TextColor3 = WHITE,
	PlaceholderColor3 = MUTED, BackgroundColor3 = INK, BackgroundTransparency = 0.3, ClearTextOnFocus = false,
	TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, 0, 0, 32)}, fpsCard)
corner(fpsBox, 8); stroke(fpsBox, 0.7, BLUE)
new("UIPadding", {PaddingLeft = UDim.new(0, 10)}, fpsBox)
local function setFpsCap(n)
	local f = setfpscap or set_fps_cap
	if not f then fpsInfo.Text = "This executor has no FPS cap function" fpsInfo.TextColor3 = Color3.fromRGB(255, 120, 130) return end
	local ok1 = pcall(f, n)
	if ok1 then
		fpsInfo.Text = (n <= 0) and "FPS cap: unlimited" or ("FPS cap: " .. n)
		fpsInfo.TextColor3 = Color3.fromRGB(120, 230, 165)
	else
		fpsInfo.Text = "Could not set the FPS cap"
		fpsInfo.TextColor3 = Color3.fromRGB(255, 120, 130)
	end
end
local function pair(items)
	local r = new("Frame", {Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1}, fpsCard)
	new("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6)}, r)
	for _, it in ipairs(items) do
		local b = new("TextButton", {Text = it[1], Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = WHITE, BackgroundColor3 = it.color or WHITE,
			BackgroundTransparency = it.color and 0.2 or 0.9, AutoButtonColor = false, Size = UDim2.new(1 / #items, -(6 * (#items - 1)) / #items, 1, 0)}, r)
		corner(b, 10); stroke(b, 0.7, it.color and BLUE or WHITE)
		b.Activated:Connect(it[2])
	end
end
pair({{"APPLY", function()
	local n = tonumber(fpsBox.Text)
	if not n then fpsInfo.Text = "Type a number first" fpsInfo.TextColor3 = Color3.fromRGB(255, 120, 130) return end
	setFpsCap(math.clamp(math.floor(n), 1, 999))
end, color = BLUE2}, {"UNLIMITED", function() fpsBox.Text = "" setFpsCap(0) end}})
pair({{"30", function() fpsBox.Text = "30" setFpsCap(30) end}, {"60", function() fpsBox.Text = "60" setFpsCap(60) end}, {"67", function() fpsBox.Text = "67" setFpsCap(67) end}, {"120", function() fpsBox.Text = "120" setFpsCap(120) end}})
txt(fpsCard, "Type any number, like 67, and tap APPLY. The game runs at that frame rate. Lower = smoother on a weak phone, less battery.", UDim2.new(), UDim2.new(1, 0, 0, 28), {color = MUTED, size = 10})
do
	local lay = fpsCard:FindFirstChildOfClass("UIListLayout")
	if lay then lay.SortOrder = Enum.SortOrder.LayoutOrder end
	local n = 0
	for _, c in ipairs(fpsCard:GetChildren()) do
		if c:IsA("GuiObject") then n += 1 c.LayoutOrder = n end
	end
end
fpsInfo.Text = "Not set yet"

	local bcard = listCard(pMisc, "Fake Badges  (only you see them)")
	local tiles = {}
	local function paint()
		for name, t in pairs(tiles) do
			local on = BadgeOn[name] == true
			t.Color = on and BLUE or WHITE
			t.Transparency = on and 0.05 or 0.82
		end
		refreshBadges()
	end
	button(bcard, "All on", function() for _, b in ipairs(BADGES) do BadgeOn[b[1]] = true end paint() end)
	button(bcard, "All off", function() BadgeOn = {} paint() end)
	local grid = new("Frame", {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1}, bcard)
	new("UIGridLayout", {CellSize = UDim2.new(1 / 3, -6, 0, 62), CellPadding = UDim2.new(0, 8, 0, 8),
		SortOrder = Enum.SortOrder.LayoutOrder}, grid)
	for i, b in ipairs(BADGES) do
		local tile = new("TextButton", {LayoutOrder = i, Text = "", AutoButtonColor = false, BackgroundColor3 = WHITE,
			BackgroundTransparency = 0.93, BorderSizePixel = 0}, grid)
		corner(tile, 10)
		tiles[b[1]] = stroke(tile, 0.82)
		new("ImageLabel", {Image = "rbxassetid://" .. b[2], BackgroundTransparency = 1, BorderSizePixel = 0,
			ScaleType = Enum.ScaleType.Fit, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 6),
			Size = UDim2.new(0, 32, 0, 32)}, tile)
		txt(tile, b[1], UDim2.new(0, 2, 0, 42), UDim2.new(1, -4, 0, 16), {size = 9, align = Enum.TextXAlignment.Center})
		tile.Activated:Connect(function()
			BadgeOn[b[1]] = not BadgeOn[b[1]] or nil
			paint()
		end)
	end
	paint()
end

---------------------------------------------------------------- AVATAR PANEL
txt(avatarPanel, "PLAYER INSPECTOR", UDim2.new(0, 14, 0, 10), UDim2.new(1, -90, 0, 14), {font = Enum.Font.GothamBold, size = 10, color = MUTED})
txt(avatarPanel, "Avatar", UDim2.new(0, 14, 0, 22), UDim2.new(1, -90, 0, 26), {font = Enum.Font.GothamBold, size = 18})
new("Frame", {Position = UDim2.new(0, 0, 0, 54), Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = BLUE, BackgroundTransparency = 0.85, BorderSizePixel = 0}, avatarPanel)

local avFrame = new("Frame", {Position = UDim2.new(0, 14, 0, 64), Size = UDim2.new(1, -28, 0, 138), BackgroundColor3 = INK,
	BackgroundTransparency = 0.5, BorderSizePixel = 0}, avatarPanel)
corner(avFrame, 10)
local avatarImg = new("ImageLabel", {Position = UDim2.new(0, 14, 0, 6), Size = UDim2.new(1, -28, 1, -12), BackgroundTransparency = 1,
	BorderSizePixel = 0, ScaleType = Enum.ScaleType.Fit}, avFrame)
for _, c in ipairs({{0, 0}, {1, 0}, {0, 1}, {1, 1}}) do      -- the four corner brackets
	local ox, oy = (c[1] == 0) and 6 or -6, (c[2] == 0) and 6 or -6
	for _, horizontal in ipairs({true, false}) do
		new("Frame", {AnchorPoint = Vector2.new(c[1], c[2]), Position = UDim2.new(c[1], ox, c[2], oy),
			Size = horizontal and UDim2.new(0, 22, 0, 2) or UDim2.new(0, 2, 0, 22), BackgroundColor3 = BLUE, BorderSizePixel = 0}, avFrame)
	end
end

txt(avatarPanel, lp.DisplayName, UDim2.new(0, 14, 0, 208), UDim2.new(1, -28, 0, 24), {font = Enum.Font.GothamBold, size = 18})
txt(avatarPanel, "@" .. lp.Name, UDim2.new(0, 14, 0, 232), UDim2.new(1, -28, 0, 16), {color = MUTED, size = 11})
do
	local strip = new("Frame", {Position = UDim2.new(0, 14, 0, 251), Size = UDim2.new(1, -28, 0, 15), BackgroundTransparency = 1}, avatarPanel)
	addBadgeSlot(strip, 15, 6, false)
end
txt(avatarPanel, "HEALTH:", UDim2.new(0, 14, 0, 270), UDim2.new(0, 70, 0, 14), {font = Enum.Font.GothamBold, size = 10, color = MUTED})
local hpPct = txt(avatarPanel, "100%", UDim2.new(0, 84, 0, 270), UDim2.new(1, -98, 0, 14), {font = Enum.Font.GothamBold, size = 10, align = Enum.TextXAlignment.Right})
local hpTrack = new("Frame", {Position = UDim2.new(0, 14, 0, 286), Size = UDim2.new(1, -28, 0, 8), BackgroundColor3 = INK,
	BackgroundTransparency = 0.3, BorderSizePixel = 0}, avatarPanel)
corner(hpTrack, 4)
local hpFill = new("Frame", {Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = WHITE, BorderSizePixel = 0}, hpTrack)
corner(hpFill, 4)
new("UIGradient", {Color = ColorSequence.new(BLUE2, BLUE)}, hpFill)

local function inspRow(y, iconId, name)
	new("ImageLabel", {Image = "rbxassetid://" .. iconId, ImageColor3 = MUTED, BackgroundTransparency = 1, BorderSizePixel = 0,
		ScaleType = Enum.ScaleType.Fit, Position = UDim2.new(0, 14, 0, y + 1), Size = UDim2.new(0, 14, 0, 14)}, avatarPanel)
	txt(avatarPanel, name, UDim2.new(0, 34, 0, y), UDim2.new(0, 80, 0, 16), {color = MUTED, size = 11})
	return txt(avatarPanel, "-", UDim2.new(0, 100, 0, y), UDim2.new(1, -114, 0, 16), {size = 11, align = Enum.TextXAlignment.Right})
end
inspRow(304, "81589895647169", "User ID").Text = tostring(lp.UserId)
inspRow(324, "114792700814035", "Account Age").Text = lp.AccountAge .. " Days"
local inspPing = inspRow(344, "78424889355261", "Ping")

-- A / C switch: A = avatar preview, C = console (with a Clear button)
do
	local LogService = game:GetService("LogService")

	-- everything created above belongs to the avatar view
	local title
	local items = {}
	for _, o in ipairs(avatarPanel:GetChildren()) do
		if o:IsA("GuiObject") then
			if not title and o:IsA("TextLabel") and o.Text == "Avatar" then title = o else table.insert(items, o) end
		end
	end
	if title then title.Size = UDim2.new(1, -90, 0, 26) end

	local function tabBtn(text, x)
		local b = new("TextButton", {Text = text, Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = WHITE,
			BackgroundColor3 = INK, BackgroundTransparency = 0.3, AutoButtonColor = false,
			AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, x, 0, 8), Size = UDim2.new(0, 24, 0, 24)}, avatarPanel)
		corner(b, 12); stroke(b, 0.6, BLUE)
		return b
	end
	local btnA, btnC = tabBtn("A", -42), tabBtn("C", -12)

	-- console view
	local cons = new("Frame", {Position = UDim2.new(0, 0, 0, 40), Size = UDim2.new(1, 0, 1, -40), BackgroundTransparency = 1,
		Visible = false}, avatarPanel)
	local logScroll = new("ScrollingFrame", {Position = UDim2.new(0, 10, 0, 0), Size = UDim2.new(1, -20, 1, -48),
		BackgroundColor3 = INK, BackgroundTransparency = 0.35, BorderSizePixel = 0, ScrollBarThickness = 3,
		ScrollBarImageColor3 = BLUE, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y}, cons)
	corner(logScroll, 10); stroke(logScroll, 0.7, BLUE)
	new("UIPadding", {PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, 5), PaddingLeft = UDim.new(0, 6),
		PaddingRight = UDim.new(0, 6)}, logScroll)
	new("UIListLayout", {Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder}, logScroll)

	local clearBtn = new("TextButton", {Text = "Clear", Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = WHITE,
		BackgroundColor3 = BLUE2, BackgroundTransparency = 0.2, AutoButtonColor = false, AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 10, 1, -10), Size = UDim2.new(1, -20, 0, 30)}, cons)
	corner(clearBtn, 10); stroke(clearBtn, 0.5, BLUE)

	local LINE_COLORS = {
		[Enum.MessageType.MessageOutput] = WHITE,
		[Enum.MessageType.MessageWarning] = Color3.fromRGB(255, 210, 110),
		[Enum.MessageType.MessageError] = Color3.fromRGB(255, 120, 130),
		[Enum.MessageType.MessageInfo] = BLUE,
	}
	local lines, order, MAX_LINES = {}, 0, 200

	local function addLine(msg, mtype)
		local atBottom = logScroll.CanvasPosition.Y + logScroll.AbsoluteWindowSize.Y >= logScroll.AbsoluteCanvasSize.Y - 8
		order += 1
		local l = new("TextLabel", {LayoutOrder = order, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1, Font = Enum.Font.Code, TextSize = 10, TextColor3 = LINE_COLORS[mtype] or WHITE,
			TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
			Text = tostring(msg)}, logScroll)
		table.insert(lines, l)
		if #lines > MAX_LINES then table.remove(lines, 1):Destroy() end
		if atBottom then
			task.spawn(function()
				task.wait()
				logScroll.CanvasPosition = Vector2.new(0, 1e6)
			end)
		end
	end

	-- show recent output right away, then follow new messages
	local history = LogService:GetLogHistory()
	for i = math.max(1, #history - 39), #history do
		addLine(history[i].message, history[i].messageType)
	end
	LogService.MessageOut:Connect(function(message, mtype) addLine(message, mtype) end)

	clearBtn.Activated:Connect(function()
		for _, l in ipairs(lines) do l:Destroy() end
		lines = {}
	end)

	local function setMode(m)
		for _, o in ipairs(items) do o.Visible = (m == "A") end
		cons.Visible = (m == "C")
		if title then title.Text = (m == "A") and "Avatar" or "Console" end
		btnA.BackgroundColor3 = (m == "A") and BLUE2 or INK
		btnC.BackgroundColor3 = (m == "C") and BLUE2 or INK
		if m == "C" then
			task.spawn(function()
				task.wait()
				logScroll.CanvasPosition = Vector2.new(0, 1e6)
			end)
		end
	end
	btnA.Activated:Connect(function() setMode("A") end)
	btnC.Activated:Connect(function() setMode("C") end)
	setMode("A")
end

loadAvatar = function()
	task.spawn(function()
		local ok1, img = pcall(function()
			return Players:GetUserThumbnailAsync(lp.UserId, Enum.ThumbnailType.AvatarThumbnail, Enum.ThumbnailSize.Size420x420)
		end)
		if ok1 then avatarImg.Image = img end
		local ok2, head = pcall(function()
			return Players:GetUserThumbnailAsync(lp.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
		end)
		if ok2 then headImg.Image = head end
	end)
end
loadAvatar()

---------------------------------------------------------------- LIVE METRICS
local frames, acc, fps = 0, 0, 60
RunService.RenderStepped:Connect(function(dt)
	frames += 1; acc += dt
	if acc >= 0.5 then fps = math.floor(frames / acc + 0.5); frames, acc = 0, 0 end
end)
local function getPing()
	local ok3, v = pcall(function() return Stats.Network.ServerStatsItem["Data Ping"]:GetValue() end)
	if ok3 and v then return math.floor(v) end
	return math.floor(lp:GetNetworkPing() * 1000)
end
task.spawn(function()
	while gui.Parent do
		local ping = getPing()
		if HERO.update then HERO.update(fps, ping) end
		inspPing.Text = ping .. " ms"
		local h = hum()
		if h and h.MaxHealth > 0 then
			local a = math.clamp(h.Health / h.MaxHealth, 0, 1)
			tween(hpFill, 0.3, {Size = UDim2.new(a, 0, 1, 0)})
			hpPct.Text = math.floor(a * 100 + 0.5) .. "%"
		end
		task.wait(0.5)
	end
end)

selectTab("Dashboard")

---------------------------------------------------------------- OPEN / CLOSE
-- BONA image-only floating launcher.
-- No jumpscare code or sound is included.

local fab = new("ImageButton", {
    Name = "BONA_FloatingIcon",
    Image = FLOATING_ICON_IMAGE,
    ImageTransparency = 0,
    ScaleType = Enum.ScaleType.Fit,
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    AutoButtonColor = false,
    Active = true,
    Selectable = true,
    Size = UDim2.new(0, 54, 0, 54),
    Position = UDim2.new(0, 14, 0, 110),
    ZIndex = 50
}, gui)

-- Wings that spin around the floating icon.
-- A separate frame sits behind the icon, follows it when it is dragged and rotates forever.
local wingHolder = new("Frame", {
    Name = "BONA_WingSpin",
    AnchorPoint = Vector2.new(0.5, 0.5),
    Size = UDim2.new(0, WING_RING_SIZE, 0, WING_RING_SIZE),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    Active = false,
    ZIndex = 49
}, gui)

local wingSparkles = {}

local rightWing, leftWing

if WING_USE_IMAGE then
    -- Wings are centered images; the loop below swings them around a hinge hidden behind the icon.
    rightWing = new("ImageLabel", {
        Name = "RightWing",
        Image = WING_RIGHT_IMAGE,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScaleType = Enum.ScaleType.Stretch,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0, WING_RING_SIZE / 2 + WING_INSET + WING_LENGTH / 2, 0, WING_RING_SIZE / 2),
        Size = UDim2.new(0, WING_LENGTH, 0, WING_LENGTH),
        ZIndex = 49
    }, wingHolder)

    -- Left wing: its own image (WING_MIRROR_LEFT flips it if it looks backwards).
    leftWing = new("ImageLabel", {
        Name = "LeftWing",
        Image = WING_LEFT_IMAGE,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScaleType = Enum.ScaleType.Stretch,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0, WING_RING_SIZE / 2 - WING_INSET - WING_LENGTH / 2, 0, WING_RING_SIZE / 2),
        Size = UDim2.new(0, WING_MIRROR_LEFT and -WING_LENGTH or WING_LENGTH, 0, WING_LENGTH),
        ZIndex = 49
    }, wingHolder)
else
    -- Built-in crimson feather wings: two fans of curved feathers that sweep around the icon
    -- (right wing + left wing, rotationally symmetric like the reference picture), plus sparkles.
    local C = WING_RING_SIZE / 2
    local BASE_R = 36

    local function feather(angleDeg, t)
        local rad = math.rad(angleDeg)
        local len = 18 + 34 * math.sin(t * math.pi)          -- short at the ends, long in the middle
        local r = BASE_R + 10 * math.sin(t * math.pi)        -- bulges outward in the middle = crescent
        local f = new("Frame", {
            Name = "Feather",
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.new(0, C + r * math.cos(rad), 0, C + r * math.sin(rad)),
            Size = UDim2.new(0, 8, 0, len),
            Rotation = angleDeg + WING_TILT,
            BackgroundColor3 = Color3.new(1, 1, 1),
            BorderSizePixel = 0,
            ZIndex = 49
        }, wingHolder)
        new("UICorner", {CornerRadius = UDim.new(1, 0)}, f)
        new("UIGradient", {
            Rotation = 90,
            Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 150, 175)),
                ColorSequenceKeypoint.new(0.45, Color3.fromRGB(200, 25, 55)),
                ColorSequenceKeypoint.new(1, Color3.fromRGB(95, 5, 25))
            }),
            Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 0.05),
                NumberSequenceKeypoint.new(1, 0.55)
            })
        }, f)
        new("UIStroke", {Color = Color3.fromRGB(255, 190, 205), Transparency = 0.45, Thickness = 1}, f)
    end

    for i = 1, WING_FEATHERS do
        local t = (i - 1) / math.max(1, WING_FEATHERS - 1)
        feather(-75 + 150 * t, t)      -- right wing
        feather(105 + 150 * t, t)      -- left wing
    end

    local function sparkle(angleDeg, radius, size)
        local rad = math.rad(angleDeg)
        local d = new("Frame", {
            Name = "Sparkle",
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.new(0, C + radius * math.cos(rad), 0, C + radius * math.sin(rad)),
            Size = UDim2.new(0, size, 0, size),
            Rotation = 45,
            BackgroundColor3 = Color3.fromRGB(255, 225, 232),
            BorderSizePixel = 0,
            ZIndex = 49
        }, wingHolder)
        new("UIStroke", {Color = Color3.fromRGB(255, 90, 120), Transparency = 0.3, Thickness = 1.5}, d)
        table.insert(wingSparkles, d)
    end
    sparkle(-38, 64, 6)
    sparkle(35, 62, 5)
    sparkle(8, 72, 4)
    sparkle(142, 64, 6)
    sparkle(215, 62, 5)
    sparkle(188, 72, 4)
end

local wingScale = new("UIScale", {}, wingHolder)

local function syncWings()
    local p = fab.Position
    wingHolder.Position = UDim2.new(
        p.X.Scale, p.X.Offset + fab.AbsoluteSize.X / 2,
        p.Y.Scale, p.Y.Offset + fab.AbsoluteSize.Y / 2
    )
end
syncWings()
fab:GetPropertyChangedSignal("Position"):Connect(syncWings)
fab:GetPropertyChangedSignal("AbsoluteSize"):Connect(syncWings)

local wingConn
wingConn = RunService.RenderStepped:Connect(function()
    if not gui.Parent then
        wingConn:Disconnect()
        return
    end
    local now = os.clock()
    wingHolder.Rotation = (now * WING_SPIN_SPEED) % 360
    wingScale.Scale = 1 + 0.03 * math.sin(now * 2.5)

    if rightWing and leftWing then
        -- Flap: swing each wing up/down around its root, with a little float.
        local phase = now * WING_FLAP_SPEED * math.pi * 2
        local phi = WING_FLAP_REST + WING_FLAP_ANGLE * math.sin(phase)      -- degrees, + = up
        local rad = math.rad(phi)
        local half = WING_LENGTH / 2
        local cx = WING_RING_SIZE / 2
        local cy = WING_RING_SIZE / 2 + math.sin(phase * 0.5 + 1) * 2
        rightWing.Position = UDim2.new(0, cx + WING_INSET + half * math.cos(rad), 0, cy - half * math.sin(rad))
        rightWing.Rotation = -phi
        leftWing.Position = UDim2.new(0, cx - WING_INSET - half * math.cos(rad), 0, cy - half * math.sin(rad))
        leftWing.Rotation = phi
    end
    for i, s in ipairs(wingSparkles) do
        s.BackgroundTransparency = 0.15 + 0.7 * (0.5 + 0.5 * math.sin(now * 4 + i * 1.7))
    end
end)

local open = true
local function setOpen(v)
    open = v
    if v then
        holder.Visible = true
        uiScale.Scale = baseScale * 0.9
        tween(uiScale, 0.25, {Scale = baseScale})
    else
        tween(uiScale, 0.15, {Scale = baseScale * 0.9})
        task.delay(0.16, function()
            if not open then
                holder.Visible = false
            end
        end)
    end
end

minBtn.Activated:Connect(function()
    setOpen(false)
end)

-- Mobile-safe drag handling for the floating icon.
-- Touch movement is handled through UserInputService.TouchMoved so it keeps
-- tracking the finger even when the finger moves outside the ImageButton.
local fabDragging = false
local fabDragMoved = false
local fabStartPointer = nil
local fabLastPointer = nil
local fabStartPosition = nil
local fabActiveTouch = nil
local DRAG_THRESHOLD = 6

local function updateFabPosition(pointerPosition)
    if not fabDragging or not fabStartPointer or not fabStartPosition then
        return
    end

    local delta = pointerPosition - fabStartPointer
    if delta.Magnitude > DRAG_THRESHOLD then
        fabDragMoved = true
    end

    -- Use the actual absolute screen position as the drag origin.
    -- This avoids mixing Scale and Offset values (the old 0.5 Y scale
    -- caused upward movement to clamp at the top and appear stuck).
    local x = fabStartPosition.X + delta.X
    local y = fabStartPosition.Y + delta.Y

    local camera = workspace.CurrentCamera
    local viewport = camera and camera.ViewportSize
    if viewport then
        x = math.clamp(x, 0, math.max(0, viewport.X - fab.AbsoluteSize.X))
        y = math.clamp(y, 0, math.max(0, viewport.Y - fab.AbsoluteSize.Y))
    end

    fab.Position = UDim2.fromOffset(x, y)
end

local function finishFabDrag()
    if not fabDragging then
        return
    end

    local wasDragged = fabDragMoved
    fabDragging = false
    fabActiveTouch = nil
    fabStartPointer = nil
    fabLastPointer = nil
    fabStartPosition = nil

    if not wasDragged then
        setOpen(not open)
    end
end

fab.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then

        fabDragging = true
        fabDragMoved = false
        fabStartPointer = Vector2.new(input.Position.X, input.Position.Y)
        fabLastPointer = fabStartPointer
        fabStartPosition = fab.AbsolutePosition

        if input.UserInputType == Enum.UserInputType.Touch then
            fabActiveTouch = input
        end

        -- This catches release even if the finger/mouse is no longer over the icon.
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                finishFabDrag()
            end
        end)
    end
end)

-- Mouse movement (desktop).
UIS.InputChanged:Connect(function(input)
    if not fabDragging then
        return
    end

    if input.UserInputType == Enum.UserInputType.MouseMovement then
        local pointer = Vector2.new(input.Position.X, input.Position.Y)
        updateFabPosition(pointer)
    end
end)

-- Dedicated touch movement (mobile). This avoids depending on the button's
-- InputChanged event, which may stop firing after the finger leaves the button.
UIS.TouchMoved:Connect(function(input)
    if not fabDragging or not fabActiveTouch then
        return
    end

    local pointer = Vector2.new(input.Position.X, input.Position.Y)
    updateFabPosition(pointer)
end)

UIS.TouchEnded:Connect(function(input)
    if fabDragging and fabActiveTouch and input == fabActiveTouch then
        finishFabDrag()
    end
end)

UIS.InputBegan:Connect(function(input, gp)
    if not gp and input.KeyCode == Enum.KeyCode.RightShift then
        setOpen(not open)
    end
end)

print("[BONA] Universal Hub loaded")
print("[BONA] Floating icon: 11603715677")
print("[BONA] Wings: left 6322037950 / right 6322040181, flapping")
print("[BONA] Menu background: 10110319522")
