-- BONA PVP | Neon Purple UI
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local lp = Players.LocalPlayer

if getgenv().BonaPvpUnload then pcall(getgenv().BonaPvpUnload) end

local Menu = {flags = {}, onChange = function(_, _) end}
getgenv().BonaPvp = Menu

local C = {
	bg = Color3.fromRGB(8, 5, 12), card = Color3.fromRGB(17, 12, 23), field = Color3.fromRGB(37, 25, 48),
	text = Color3.fromRGB(236, 240, 246), dim = Color3.fromRGB(128, 136, 150), acc = Color3.fromRGB(175, 90, 255),
}
local BOLD = Enum.Font.GothamBold

local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in props do o[k] = v end
	if o:IsA("GuiObject") then o.BorderSizePixel = 0 end
	o.Parent = parent
	return o
end
local function round(o, r) new("UICorner", {CornerRadius = UDim.new(0, r or 4)}, o) return o end
local function label(parent, text, size, pos, color)
	return new("TextLabel", {BackgroundTransparency = 1, Text = text, TextColor3 = color or C.text, Font = BOLD,
		TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, Size = size, Position = pos or UDim2.new()}, parent)
end
local function button(parent, text, size, pos, color)
	return round(new("TextButton", {Text = text, Font = BOLD, TextSize = 12, TextColor3 = C.text, AutoButtonColor = false,
		BackgroundColor3 = color or C.field, Size = size, Position = pos or UDim2.new()}, parent))
end
local function set(flag, value)
	Menu.flags[flag] = value
	task.spawn(Menu.onChange, flag, value)
end

local gui = new("ScreenGui", {Name = "bona_pvp_menu", ResetOnSpawn = false, DisplayOrder = 50})
gui.Parent = (gethui and gethui()) or lp:WaitForChild("PlayerGui")

local win = round(new("Frame", {Size = UDim2.fromOffset(640, 456), Position = UDim2.fromScale(0.5, 0.5),
	AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = C.bg, Active = true}, gui), 6)
local scale = new("UIScale", {}, win)
local view = workspace.CurrentCamera.ViewportSize
scale.Scale = math.min(1, (view.X - 20) / 640, (view.Y - 20) / 456)

local top = new("Frame", {Size = UDim2.new(1, 0, 0, 40), BackgroundColor3 = C.card, Active = true}, win)
new("Frame", {Size = UDim2.new(1, 0, 0, 2), Position = UDim2.new(0, 0, 1, -2), BackgroundColor3 = C.acc}, top)
-- No logo icon; title starts at the left edge.
label(top, "BONA PVP", UDim2.fromOffset(100, 38), UDim2.fromOffset(12, 0), C.acc)

local dragging, startMouse, startPos
top.InputBegan:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
		dragging, startMouse, startPos = i, i.Position, win.Position
	end
end)
UIS.InputChanged:Connect(function(i)
	if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i == dragging) then
		local d = i.Position - startMouse
		win.Position = startPos + UDim2.fromOffset(d.X, d.Y)
	end
end)
UIS.InputEnded:Connect(function(i)
	if i == dragging or i.UserInputType == Enum.UserInputType.MouseButton1 then dragging = nil end
end)

-- ===== preview with clickable hitboxes =====
local side = round(new("Frame", {Size = UDim2.fromOffset(180, 340), Position = UDim2.fromOffset(10, 50), BackgroundColor3 = C.card}, win))
label(side, "Aim point", UDim2.new(1, -20, 0, 26), UDim2.fromOffset(10, 0))
local hitboxes = {}
local function dot(name, x, y)
	local d = button(side, "", UDim2.fromOffset(16, 16), UDim2.fromOffset(x - 8, y - 8))
	round(d, 8)
	new("UIStroke", {Color = C.text, ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, d)
	d.ZIndex = 3
	d.Activated:Connect(function()
		hitboxes[name] = not hitboxes[name] or nil
		d.BackgroundColor3 = hitboxes[name] and C.acc or C.field
		set("hitboxes", table.clone(hitboxes))
	end)
	return d
end
local vp = new("ViewportFrame", {Size = UDim2.fromOffset(180, 300), Position = UDim2.fromOffset(0, 30), BackgroundTransparency = 1}, side)
local cam = new("Camera", {FieldOfView = 30}, vp)
vp.CurrentCamera = cam
local hatParts, hatOn = {}, true
local function addHat(model)
	table.clear(hatParts)
	local head = model:FindFirstChild("Head")
	if not head then return end
	local w, top = head.Size.X, head.CFrame * CFrame.new(0, head.Size.Y / 2, 0)
	local red, white = Color3.fromRGB(200, 30, 36), Color3.fromRGB(245, 245, 245)
	local function part(shape, size, cf, color)
		local x = new("Part", {Shape = shape, Size = size, CFrame = cf, Color = color, Anchored = true,
			Material = Enum.Material.SmoothPlastic, Transparency = hatOn and 0 or 1}, model)
		table.insert(hatParts, x)
	end
	local up = CFrame.Angles(0, 0, math.rad(90))
	part(Enum.PartType.Cylinder, Vector3.new(w * 0.22, w * 1.05, w * 1.05), top * CFrame.new(0, 0, 0) * up, white)
	for i = 1, 5 do -- tapering red cone that leans to one side
		local d = w * (1 - i * 0.14)
		part(Enum.PartType.Cylinder, Vector3.new(w * 0.2, d, d), top * CFrame.new(i * i * w * 0.018, i * w * 0.16, 0) * up, red)
	end
	part(Enum.PartType.Ball, Vector3.one * w * 0.32, top * CFrame.new(w * 0.55, w * 0.88, 0), white)
end
local world = new("WorldModel", {}, vp)
-- our own blocky dummy: the game draws its characters itself, so cloning them gives a broken preview
local ANIMS = {"auto", "idle", "walk", "wave", "attack"}
local pv = {mode = 1, model = nil, parts = {}}
local hatOffsets = {}
local LIMB_NAMES = {HumanoidRootPart = true, Head = true, Torso = true, ["Left Arm"] = true, ["Right Arm"] = true, ["Left Leg"] = true, ["Right Leg"] = true}
-- accessories: remember where each one sits on its limb, then drop every joint so poses are exact
local function prepare(model)
	local extra = {}
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") and not (p.Parent == model and LIMB_NAMES[p.Name]) then
			local weld = p:FindFirstChildWhichIsA("JointInstance") or p:FindFirstChildWhichIsA("WeldConstraint")
			local mine = p:FindFirstChildWhichIsA("Attachment")
			local host, offset
			if mine then
				for _, q in model:GetChildren() do
					local theirs = q ~= p and q:IsA("BasePart") and q:FindFirstChild(mine.Name)
					if theirs then host, offset = q.Name, theirs.CFrame * mine.CFrame:Inverse() break end
				end
			end
			if not host and weld and weld:IsA("JointInstance") and weld.Part0 then
				local other = weld.Part0 == p and weld.Part1 or weld.Part0
				if other then
					host = other.Name
					offset = weld.Part0 == p and weld.C1 * weld.C0:Inverse() or weld.C0 * weld.C1:Inverse()
				end
			end
			extra[#extra + 1] = {p, host or "Head", offset or CFrame.new()}
		end
	end
	for _, d in model:GetDescendants() do
		if d:IsA("JointInstance") or d:IsA("WeldConstraint") then d:Destroy()
		elseif d:IsA("BasePart") then d.Anchored = true
		elseif d:IsA("LuaSourceContainer") then d:Destroy() end
	end
	return extra
end
local function preview()
	for _, o in world:GetChildren() do o:Destroy() end
	table.clear(pv.parts)
	pv.extra, pv.headY = {}, 1.6
	if pv.avatar then
		local copy = pv.avatar:Clone()
		copy.Parent = world
		for name in LIMB_NAMES do pv.parts[name] = copy:FindFirstChild(name) end
		local hum = copy:FindFirstChildOfClass("Humanoid")
		if hum then hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None end
		for _, x in prepare(copy) do pv.extra[#pv.extra + 1] = x end
		pv.headY = 1.5
		pv.parts["HumanoidRootPart"].CFrame = CFrame.new()
		pv.parts["HumanoidRootPart"].Transparency = 1
		pv.parts["Torso"].CFrame = CFrame.new()
		pv.parts["Head"].CFrame = CFrame.new(0, 1.5, 0)
		addHat(copy)
		local head = pv.parts["Head"]
		for i, x in hatParts do hatOffsets[i] = head.CFrame:ToObjectSpace(x.CFrame) end
		cam.CFrame = CFrame.lookAt(Vector3.new(0, -0.3, -14.5), Vector3.new(0, -0.3, 0))
		pv.model = copy
		return
	end
	local model = new("Model", {}, world)
	local skin, shirt, pants = Color3.fromRGB(214, 164, 128), Color3.fromRGB(46, 120, 200), Color3.fromRGB(44, 48, 90)
	local function part(name, size, color, visible)
		local p = new("Part", {Name = name, Size = size, Color = color, Anchored = true, Material = Enum.Material.SmoothPlastic,
			Transparency = visible == false and 1 or 0}, model)
		pv.parts[name] = p
		return p
	end
	part("HumanoidRootPart", Vector3.new(2, 2, 1), shirt, false)
	part("Head", Vector3.new(1.2, 1.2, 1.2), skin)
	part("Torso", Vector3.new(2, 2, 1), shirt)
	part("Left Arm", Vector3.new(1, 2, 1), skin)
	part("Right Arm", Vector3.new(1, 2, 1), skin)
	part("Left Leg", Vector3.new(1, 2, 1), pants)
	part("Right Leg", Vector3.new(1, 2, 1), pants)
	pv.parts["HumanoidRootPart"].CFrame = CFrame.new()
	pv.parts["Torso"].CFrame = CFrame.new()
	pv.parts["Head"].CFrame = CFrame.new(0, 1.6, 0)
	addHat(model)
	local head = pv.parts["Head"]
	for i, x in hatParts do hatOffsets[i] = head.CFrame:ToObjectSpace(x.CFrame) end
	cam.CFrame = CFrame.lookAt(Vector3.new(0, -0.3, -14.5), Vector3.new(0, -0.3, 0))
	pv.model = model
end
-- a limb swings around its joint at the top
local function limb(name, x, y, pitch, roll)
	pv.parts[name].CFrame = CFrame.new(x, y, 0) * CFrame.Angles(pitch, 0, roll) * CFrame.new(0, -1, 0)
end
local function pose()
	local name = ANIMS[pv.mode]
	local t = os.clock()
	if name == "auto" then
		local order = {"idle", "walk", "wave", "attack"}
		name = order[math.floor(t / 3) % #order + 1]
	end
	local bob = math.sin(t * 2) * 0.04
	local la, ra, leg, rollL, rollR = bob, -bob, 0, 0, 0
	if name == "walk" then
		leg = math.sin(t * 6) * 0.7
		la, ra = -leg, leg
	elseif name == "wave" then
		rollR, ra = 2.6 + math.sin(t * 9) * 0.3, 0
	elseif name == "attack" then
		ra = 1.7 - (t * 2.2 % 1) * 1.6
	end
	pv.parts["Head"].CFrame = CFrame.new(0, pv.headY + bob, 0) * CFrame.Angles(0, math.sin(t) * 0.25, 0)
	limb("Left Arm", -1.5, 1 + bob, la, -rollL)
	limb("Right Arm", 1.5, 1 + bob, ra, rollR)
	limb("Left Leg", -0.5, -1, leg, 0)
	limb("Right Leg", 0.5, -1, -leg, 0)
	for _, x in pv.extra or {} do
		local host = pv.parts[x[2]]
		if host then x[1].CFrame = host.CFrame * x[3] end
	end
end

-- the normal Roblox avatar (R6, so the same limb names and poses); the blocky dummy stays if it can't load
task.spawn(function()
	local ok, model = pcall(function()
		local players = game:GetService("Players")
		local look = players:GetHumanoidDescriptionFromUserId(lp.UserId)
		return players:CreateHumanoidModelFromDescription(look, Enum.HumanoidRigType.R6)
	end)
	if not (ok and model and model:FindFirstChild("Torso") and model:FindFirstChild("Head")) then
		warn("[BONA PVP] preview: avatar not loaded: " .. tostring(model))
		return
	end
	pv.avatar = model
	preview()
end)
preview()
local DOTS = {
	{"head", {"Head"}}, {"chest", {"UpperTorso", "Torso"}}, {"legs", {"LeftLowerLeg", "Left Leg"}},
}
local dotButtons = {}
for i, d in DOTS do
	dotButtons[i] = dot(d[1], 90, 60 + i * 30)
end
local animButton = button(side, "anim: auto  ›", UDim2.fromOffset(160, 20), UDim2.fromOffset(10, 315))
animButton.ZIndex = 4
animButton.Activated:Connect(function()
	pv.mode = pv.mode % #ANIMS + 1
	animButton.Text = "anim: " .. ANIMS[pv.mode] .. "  ›"
end)

-- ===== blue accents =====
local DEEP = Color3.fromRGB(92, 35, 150)
local function blend(o, a, b, angle)
	return new("UIGradient", {Color = ColorSequence.new(a, b), Rotation = angle or 0}, o)
end
-- thin blue border around the window
local edge = new("UIStroke", {Color = Color3.new(1, 1, 1), Thickness = 1}, win)
blend(edge, C.acc, DEEP, 45)
-- blue line under the tabs
local line = new("Frame", {Size = UDim2.new(1, 0, 0, 2), Position = UDim2.new(0, 0, 1, -2), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 2}, top)
blend(line, C.acc, DEEP)
-- faint blue haze on the preview panel
side.BackgroundColor3 = Color3.new(1, 1, 1)
blend(side, C.card, Color3.fromRGB(30, 12, 48), 90)
-- small blue sparks behind the model
for i = 1, 6 do
	local size = math.random(3, 7)
	local spark = new("Frame", {Size = UDim2.fromOffset(size, size), Rotation = 45, BackgroundColor3 = DEEP, ZIndex = 0,
		Position = UDim2.fromOffset(math.random(8, 168), math.random(34, 326))}, side)
	game:GetService("TweenService"):Create(spark, TweenInfo.new(math.random(8, 20) / 10, Enum.EasingStyle.Sine,
		Enum.EasingDirection.InOut, -1, true), {BackgroundTransparency = 0.9}):Play()
end

-- ===== pages and controls =====
local pages, tabs, page = {}, {}, nil
local function addTab(name)
	local i = #tabs
	local t = button(top, name, UDim2.fromOffset(68, 26), UDim2.fromOffset(124 + i * 72, 6), C.card)
	local p = new("ScrollingFrame", {Size = UDim2.fromOffset(430, 340), Position = UDim2.fromOffset(200, 50), Visible = false,
		BackgroundColor3 = C.card, ScrollBarThickness = 3, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y}, win)
	round(p)
	new("UIListLayout", {Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder}, p)
	new("UIPadding", {PaddingTop = UDim.new(0, 8), PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12), PaddingBottom = UDim.new(0, 8)}, p)
	tabs[i + 1], pages[i + 1] = t, p
	local function show()
		for j, other in pages do
			other.Visible = other == p
			tabs[j].BackgroundColor3 = other == p and C.field or C.card
			tabs[j].TextColor3 = other == p and C.acc or C.dim
		end
	end
	t.Activated:Connect(show)
	if i == 0 then show() end
	page = p
end
local order = 0
local function row(name)
	order += 1
	local r = new("Frame", {Size = UDim2.new(1, 0, 0, 28), BackgroundTransparency = 1, LayoutOrder = order}, page)
	label(r, name, UDim2.new(1, -170, 1, 0))
	return r
end
local setters = {}
local function toggle(name, default, changed)
	local r, flag = row(name), name
	local b = button(r, "", UDim2.fromOffset(20, 20), UDim2.new(1, -20, 0, 4))
	local function apply(v)
		b.Text = v and "✓" or ""
		b.BackgroundColor3 = v and C.acc or C.field
		b.TextColor3 = C.bg
		set(flag, v)
		if changed then changed(v) end
	end
	b.Activated:Connect(function() apply(not Menu.flags[flag]) end)
	setters[name] = apply
	apply(default == true)
end
local function slider(name, min, max, default, step)
	local r = row(name)
	local bar = button(r, "", UDim2.fromOffset(160, 20), UDim2.new(1, -160, 0, 4))
	local fill = round(new("Frame", {BackgroundColor3 = C.acc, BackgroundTransparency = 0.45}, bar))
	local val = label(bar, "", UDim2.fromScale(1, 1))
	val.TextXAlignment = Enum.TextXAlignment.Center
	local function apply(v)
		v = math.clamp(math.round(v / step) * step, min, max)
		fill.Size = UDim2.fromScale((v - min) / (max - min), 1)
		val.Text = step < 1 and string.format("%.2f", v) or tostring(v)
		set(name, v)
	end
	setters[name] = apply
	local active
	local function from(i) apply(min + (max - min) * math.clamp((i.Position.X - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)) end
	bar.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then active = i from(i) end
	end)
	UIS.InputChanged:Connect(function(i)
		if active and (i == active or i.UserInputType == Enum.UserInputType.MouseMovement) then from(i) end
	end)
	UIS.InputEnded:Connect(function(i)
		if i == active or i.UserInputType == Enum.UserInputType.MouseButton1 then active = nil end
	end)
	apply(default)
end
local function choice(name, options)
	local r, index = row(name), 1
	local b = button(r, "", UDim2.fromOffset(160, 22), UDim2.new(1, -160, 0, 3))
	local function apply() b.Text = options[index] .. "  ›" set(name, options[index]) end
	b.Activated:Connect(function() index = index % #options + 1 apply() end)
	setters[name] = function(v) index = table.find(options, v) or index apply() end
	apply()
end
local function multi(name, options)
	local picked = {}
	set(name, {})
	for _, option in options do
		local r = row(name .. ": " .. option)
		local b = button(r, "", UDim2.fromOffset(20, 20), UDim2.new(1, -20, 0, 4))
		b.Activated:Connect(function()
			picked[option] = not picked[option] or nil
			b.BackgroundColor3 = picked[option] and C.acc or C.field
			set(name, table.clone(picked))
		end)
	end
end

local function action(name, fn)
	local r = row(name)
	local b = button(r, "run", UDim2.fromOffset(80, 22), UDim2.new(1, -80, 0, 3))
	b.Activated:Connect(function() if Menu.actions[fn] then task.spawn(Menu.actions[fn]) end end)
end
Menu.actions = {}

addTab("Combat")
toggle("Kill aura")
choice("Hits", {"only crit", "crit first", "any"})
slider("Charge", 0.85, 1, 0.95, 0.05)
slider("Range", 2.4, 3.4, 3, 0.1)
slider("Fov", 60, 360, 360, 30)
toggle("Don't turn camera")
toggle("Auto sword", true)
toggle("Auto mace", true)
slider("Mace fall", 1.6, 8, 1.6, 0.2)
toggle("Skip friends", true)
toggle("Hit dummies", true)
toggle("Mace silent aim")
toggle("Silent any weapon")
toggle("Silent auto hit", true)
slider("Auto hit fall", 0, 8, 1.6, 0.2)
slider("Silent FOV", 10, 360, 90, 5)
slider("Silent range", 2.4, 6, 3, 0.1)
toggle("Only while falling", true)
toggle("FOV circle", true)
addTab("ESP")
toggle("Box", true) toggle("3D box") toggle("Skeleton") toggle("Name", true) toggle("Health", true) toggle("Chams") toggle("Distance") toggle("Snaplines")
toggle("Santa hat", false, function(v)
	hatOn = v
	for _, x in hatParts do x.Transparency = v and 0 or 1 end
end)
slider("Max distance", 20, 500, 200, 10)
addTab("Visuals")
toggle("Crosshair") toggle("Spin crosshair", true) toggle("Target HUD", true)
choice("HUD style", {"card", "neon", "bar", "hearts", "compact"})
slider("HUD X", 5, 95, 50, 1)
slider("HUD Y", 5, 85, 60, 1)
toggle("Hand visuals")
choice("Hand color", {"off", "blue", "pink", "red", "green", "purple", "gold", "rainbow"})
toggle("Hand chams")
slider("Hand transparency", 0, 0.9, 0, 0.05)
slider("Hand size", 0.6, 1.8, 1, 0.05)
slider("Hand X", -0.4, 0.4, 0, 0.02)
slider("Hand Y", -0.4, 0.4, 0, 0.02)
choice("World color", {"off", "BONA", "sakura", "blood", "mint", "gold", "purple", "gray", "rainbow"})
slider("Saturation", -1, 1, 0, 0.1)
toggle("Custom FOV")
slider("FOV value", 30, 140, 110, 5)
choice("Effect color", {"blue", "pink", "red", "green", "purple", "gold", "white", "rainbow"})
toggle("Hit effect")
toggle("Jump circle")
toggle("Trail")
toggle("Snow")
toggle("Hit marker", true)
toggle("Damage numbers", true)
toggle("Kill effect")
toggle("Target marker")
toggle("Range ring")
toggle("Offscreen arrows")
toggle("Keystrokes")
toggle("Feature list")
addTab("Move")
toggle("Speed hack")
slider("Speed potion level", 1, 20, 6, 1)
toggle("Target strafe")
slider("Strafe radius", 1.4, 3, 2.4, 0.1)
slider("Strafe range", 3, 8, 5, 0.5)
toggle("Strafe jump", true)
toggle("Elytra fly")
slider("Fly speed", 0.3, 3, 1, 0.1)
toggle("Auto open", true)
toggle("Spear no cooldown")
slider("Jab delay", 0.05, 0.5, 0.1, 0.05)
addTab("HvH")
action("HvH config", "hvhconfig")
toggle("Damage speed")
slider("Damage speed boost", 1.2, 3, 1.8, 0.1)
choice("Priority", {"distance", "health", "crosshair"})
toggle("Auto totem")
slider("Totem HP", 1, 20, 20, 1)
toggle("Shield breaker")
toggle("Auto jump crit")
toggle("Auto wind charge")
slider("Wind range", 3, 12, 6, 0.5)
slider("Wind delay", 1, 8, 3, 0.5)
toggle("Wind jump", true)
toggle("Anti knockback")
slider("Knockback kept", 0, 1, 0.4, 0.05)
addTab("Auto")
toggle("Auto apple")
slider("Apple HP", 4, 19, 12, 1)
toggle("Enchanted first", true)
toggle("Auto buff")
addTab("Config")
toggle("Menu watermark", true)
action("Silent: legit", "silentLegit")
action("Silent: semi", "silentSemi")
action("Silent: rage", "silentRage")
action("Silent: save mine", "silentSave")
action("Silent: load mine", "silentLoad")

local open = button(gui, "BONA", UDim2.fromOffset(60, 30), UDim2.fromOffset(12, 80), C.card)
open.TextColor3 = C.acc
open.Activated:Connect(function() win.Visible = not win.Visible end)
UIS.InputBegan:Connect(function(i, typing)
	if not typing and i.KeyCode == Enum.KeyCode.RightShift then win.Visible = not win.Visible end
end)
-- ===== ESP and watermark =====
local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")
local conns, espItems, cleanups = {}, {}, {}
local function connect(signal, fn) table.insert(conns, signal:Connect(fn)) end
local function screen(name, order)
	local g = new("ScreenGui", {Name = name, ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = order})
	g.Parent = (gethui and gethui()) or lp:WaitForChild("PlayerGui")
	return g
end
local espGui, wmGui = screen("BONA_esp", 40), screen("BONA_wm", 45)

local function line(parent)
	return new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Visible = false, BackgroundColor3 = C.acc}, parent)
end
local function draw(f, a, b, color, thick)
	local d = b - a
	f.Position = UDim2.fromOffset((a.X + b.X) / 2, (a.Y + b.Y) / 2)
	f.Size = UDim2.fromOffset(d.Magnitude + thick - 1, thick)
	f.Rotation = math.deg(math.atan2(d.Y, d.X))
	f.BackgroundColor3 = color
	f.Visible = true
end
local function text(parent, anchor)
	local t = new("TextLabel", {AnchorPoint = anchor, Size = UDim2.fromOffset(200, 15), BackgroundTransparency = 1,
		Font = BOLD, TextSize = 13, TextStrokeTransparency = 0.25, Visible = false, ZIndex = 3}, parent)
	return t
end

local function make(plr)
	local folder = new("Folder", {Name = "p"}, espGui)
	local o = {folder = folder, box = {}, cube = {}, bones = {}}
	for i = 1, 8 do o.box[i] = line(folder) end
	for i = 1, 12 do o.cube[i] = line(folder) end
	for i = 1, 14 do o.bones[i] = line(folder) end
	o.snap = line(folder)
	o.title = text(folder, Vector2.new(0.5, 1))
	o.info = text(folder, Vector2.new(0.5, 0))
	espItems[plr] = o
	return o
end
local function hide(o)
	for _, x in o.folder:GetChildren() do x.Visible = false end
	if o.glow then o.glow.Enabled = false end
end
local function drop(plr)
	local o = espItems[plr]
	if not o then return end
	o.folder:Destroy()
	if o.glow then o.glow:Destroy() end
	espItems[plr] = nil
end
connect(Players.PlayerRemoving, drop)

local function project(camera, pos)
	local p = camera:WorldToViewportPoint(pos)
	return Vector2.new(p.X, p.Y), p.Z > 0.1
end

-- pairs of world points for the skeleton, R15 and R6
local R15 = {
	{"Head", "UpperTorso"}, {"UpperTorso", "LowerTorso"},
	{"UpperTorso", "LeftUpperArm"}, {"LeftUpperArm", "LeftLowerArm"}, {"LeftLowerArm", "LeftHand"},
	{"UpperTorso", "RightUpperArm"}, {"RightUpperArm", "RightLowerArm"}, {"RightLowerArm", "RightHand"},
	{"LowerTorso", "LeftUpperLeg"}, {"LeftUpperLeg", "LeftLowerLeg"}, {"LeftLowerLeg", "LeftFoot"},
	{"LowerTorso", "RightUpperLeg"}, {"RightUpperLeg", "RightLowerLeg"}, {"RightLowerLeg", "RightFoot"},
}
local function segments(char)
	local out = {}
	if char:FindFirstChild("UpperTorso") then
		for _, b in R15 do
			local a, c = char:FindFirstChild(b[1]), char:FindFirstChild(b[2])
			if a and c then table.insert(out, {a.Position, c.Position}) end
		end
		return out
	end
	local torso, head = char:FindFirstChild("Torso"), char:FindFirstChild("Head")
	if not (torso and head) then return out end
	local neck, hips = torso.CFrame * Vector3.new(0, 0.8, 0), torso.CFrame * Vector3.new(0, -1, 0)
	table.insert(out, {head.Position, neck})
	table.insert(out, {neck, hips})
	for _, name in {"Left Arm", "Right Arm", "Left Leg", "Right Leg"} do
		local limb = char:FindFirstChild(name)
		if limb then
			local joint = limb.CFrame * Vector3.new(0, 0.7, 0)
			table.insert(out, {if name:find("Arm") then neck else hips, joint})
			table.insert(out, {joint, limb.CFrame * Vector3.new(0, -1, 0)})
		end
	end
	return out
end

local CUBE_EDGES = {{1, 2}, {2, 4}, {4, 3}, {3, 1}, {5, 6}, {6, 8}, {8, 7}, {7, 5}, {1, 5}, {2, 6}, {3, 7}, {4, 8}}

local function update(plr, camera)
	local o = espItems[plr] or make(plr)
	hide(o)
	local f = Menu.flags
	local char = plr.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not (root and hum) or hum.Health <= 0 then return end
	local dist = (root.Position - camera.CFrame.Position).Magnitude
	if dist > f["Max distance"] then return end
	local color = C.acc

	if f["Chams"] then
		if not o.glow then
			o.glow = new("Highlight", {FillTransparency = 0.7, DepthMode = Enum.HighlightDepthMode.AlwaysOnTop}, espGui)
		end
		o.glow.Adornee, o.glow.FillColor, o.glow.OutlineColor, o.glow.Enabled = char, color, color, true
	end

	local ok, box, size = pcall(char.GetBoundingBox, char)
	if not ok then return end
	local high, low = box.Position.Y + size.Y / 2, box.Position.Y - size.Y / 2
	local top, topOn = project(camera, Vector3.new(root.Position.X, high, root.Position.Z))
	local bottom, bottomOn = project(camera, Vector3.new(root.Position.X, low, root.Position.Z))
	if not (topOn and bottomOn) then return end
	local h = math.max(math.abs(bottom.Y - top.Y), 8)
	local w = h * 0.55
	local mx = (top.X + bottom.X) / 2
	local l, t, r, b = mx - w / 2, math.min(top.Y, bottom.Y), mx + w / 2, math.min(top.Y, bottom.Y) + h

	if f["Box"] then
		local cx, cy = w * 0.3, h * 0.22
		local corners = {
			{l, t, l + cx, t}, {l, t, l, t + cy}, {r, t, r - cx, t}, {r, t, r, t + cy},
			{l, b, l + cx, b}, {l, b, l, b - cy}, {r, b, r - cx, b}, {r, b, r, b - cy},
		}
		for i, s in corners do draw(o.box[i], Vector2.new(s[1], s[2]), Vector2.new(s[3], s[4]), color, 2) end
	end

	if f["3D box"] then
		local look = root.CFrame.LookVector
		local base = CFrame.new(root.Position.X, (high + low) / 2, root.Position.Z) * CFrame.Angles(0, math.atan2(-look.X, -look.Z), 0)
		local half = (high - low) / 2
		local pts, on = {}, {}
		local i = 0
		for _, y in {-half, half} do
			for _, z in {-half * 0.45, half * 0.45} do
				for _, x in {-half * 0.65, half * 0.65} do
					i += 1
					pts[i], on[i] = project(camera, base * Vector3.new(x, y, z))
				end
			end
		end
		for k, e in CUBE_EDGES do
			if on[e[1]] and on[e[2]] then draw(o.cube[k], pts[e[1]], pts[e[2]], color, 1) end
		end
	end

	if f["Skeleton"] then
		for i, s in segments(char) do
			local a, aOn = project(camera, s[1])
			local c, cOn = project(camera, s[2])
			if aOn and cOn and o.bones[i] then draw(o.bones[i], a, c, color:Lerp(Color3.new(1, 1, 1), 0.35), 1) end
		end
	end

	if f["Snaplines"] then
		local v = camera.ViewportSize
		draw(o.snap, Vector2.new(v.X / 2, v.Y), Vector2.new(mx, b), color, 1)
	end

	local title = {}
	if f["Name"] then table.insert(title, plr.DisplayName) end
	if f["Health"] then table.insert(title, string.format("%.0f hp", hum.Health)) end
	if #title > 0 then
		o.title.Text, o.title.TextColor3 = table.concat(title, " "), color
		o.title.Position, o.title.Visible = UDim2.fromOffset(mx, t - 3), true
	end
	if f["Distance"] then
		o.info.Text, o.info.TextColor3 = math.floor(dist) .. " studs", C.text
		o.info.Position, o.info.Visible = UDim2.fromOffset(mx, b + 2), true
	end
end

-- ===== preview overlay: the same ESP options drawn on the menu model =====
local overlay = new("Frame", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 2}, side)
local pvBox, pvCube, pvBones = {}, {}, {}
for i = 1, 8 do pvBox[i] = line(overlay) end
for i = 1, 12 do pvCube[i] = line(overlay) end
for i = 1, 14 do pvBones[i] = line(overlay) end
local pvSnap = line(overlay)
local pvTitle, pvInfo = text(overlay, Vector2.new(0.5, 1)), text(overlay, Vector2.new(0.5, 0))
local tinted = {}

local function toSide(p) -- world point of the preview -> pixels on the side panel
	local r = cam.CFrame:PointToObjectSpace(p)
	local k = 150 / math.tan(math.rad(cam.FieldOfView / 2)) / -r.Z
	return Vector2.new(90 + r.X * k, 30 + 150 - r.Y * k)
end

local function updatePreview()
	for _, x in overlay:GetChildren() do x.Visible = false end
	local model = pv.model
	local root = model and model:FindFirstChild("HumanoidRootPart")
	local head = model and model:FindFirstChild("Head")
	if not (root and head) then return end
	pose()
	for i, x in hatParts do
		if hatOffsets[i] then x.CFrame = head.CFrame * hatOffsets[i] end
	end
	for i, d in DOTS do
		local part
		for _, name in d[2] do part = part or model:FindFirstChild(name) end
		dotButtons[i].Visible = part ~= nil
		if part then
			local p = toSide(part.Position)
			dotButtons[i].Position = UDim2.fromOffset(p.X - 8, p.Y - 8)
		end
	end

	local f = Menu.flags
	local color = C.acc
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			if f["Chams"] and not tinted[part] then
				tinted[part] = {part.Color, part.Material}
				part.Material, part.Color = Enum.Material.Neon, color
			elseif f["Chams"] then
				part.Color = color
			elseif tinted[part] then
				part.Color, part.Material = tinted[part][1], tinted[part][2]
				tinted[part] = nil
			end
		end
	end

	local high, low = head.Position.Y + 0.9, root.Position.Y - 3
	local top, bottom = toSide(Vector3.new(0, high, 0)), toSide(Vector3.new(0, low, 0))
	local t, b = top.Y, bottom.Y
	local w = (b - t) * 0.55
	local l, r = 90 - w / 2, 90 + w / 2
	if f["Box"] then
		local cx, cy = w * 0.3, (b - t) * 0.22
		local corners = {
			{l, t, l + cx, t}, {l, t, l, t + cy}, {r, t, r - cx, t}, {r, t, r, t + cy},
			{l, b, l + cx, b}, {l, b, l, b - cy}, {r, b, r - cx, b}, {r, b, r, b - cy},
		}
		for i, c in corners do draw(pvBox[i], Vector2.new(c[1], c[2]), Vector2.new(c[3], c[4]), color, 2) end
	end
	if f["3D box"] then
		local turn = CFrame.new(0, (high + low) / 2, 0) * CFrame.Angles(0, math.rad(25), 0)
		local pts, i = {}, 0
		for _, y in {-(high - low) / 2, (high - low) / 2} do
			for _, z in {-1.2, 1.2} do
				for _, x in {-1.8, 1.8} do i += 1 pts[i] = toSide(turn * Vector3.new(x, y, z)) end
			end
		end
		for k, e in CUBE_EDGES do draw(pvCube[k], pts[e[1]], pts[e[2]], color, 1) end
	end
	if f["Skeleton"] then
		for i, sg in segments(model) do
			if pvBones[i] then draw(pvBones[i], toSide(sg[1]), toSide(sg[2]), Color3.new(1, 1, 1), 1) end
		end
	end
	if f["Snaplines"] then draw(pvSnap, Vector2.new(90, 312), Vector2.new(90, b), color, 1) end
	local title = {}
	if f["Name"] then table.insert(title, lp.DisplayName) end
	if f["Health"] then table.insert(title, "20 hp") end
	if #title > 0 then
		pvTitle.Text, pvTitle.TextColor3 = table.concat(title, " "), color
		pvTitle.Position, pvTitle.Visible = UDim2.fromOffset(90, math.max(t - 2, 40)), true
	end
	if f["Distance"] then
		pvInfo.Text, pvInfo.TextColor3 = "12 studs", C.text
		pvInfo.Position, pvInfo.Visible = UDim2.fromOffset(90, math.min(b + 1, 300)), true
	end
end

-- ===== watermark =====
local wm = round(new("Frame", {AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 12),
	Size = UDim2.fromOffset(0, 34), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = Color3.new(1, 1, 1)}, wmGui), 8)
blend(wm, Color3.fromRGB(10, 6, 16), Color3.fromRGB(42, 18, 65), 0)
local wmEdge = new("UIStroke", {Color = Color3.new(1, 1, 1), Thickness = 1.4}, wm)
local wmShine = blend(wmEdge, C.acc, DEEP, 0)
new("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center,
	SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 10)}, wm)
new("UIPadding", {PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 12)}, wm)

-- Removed the purple N-shaped watermark mark.
local function chunk(order, color)
	return new("TextLabel", {BackgroundTransparency = 1, Font = BOLD, TextSize = 13, TextColor3 = color or C.text,
		Size = UDim2.fromOffset(0, 34), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = order, RichText = true, Text = ""}, wm)
end
local function bar(order)
	new("Frame", {Size = UDim2.fromOffset(1, 16), BackgroundColor3 = DEEP, LayoutOrder = order}, wm)
end
local wmName = chunk(2, Color3.new(1, 1, 1))
wmName.Text, wmName.TextSize = "BONA PVP", 15
local nameShine = blend(wmName, C.acc, C.acc, 0)
nameShine.Color = ColorSequence.new({ColorSequenceKeypoint.new(0, C.acc), ColorSequenceKeypoint.new(0.5, Color3.new(1, 1, 1)),
	ColorSequenceKeypoint.new(1, C.acc)})
bar(3) local wmUser = chunk(4)
bar(5) local wmFps = chunk(6)
bar(7) local wmPing = chunk(8)
bar(9) local wmTime = chunk(10, C.dim)
wmUser.Text = lp.DisplayName

local frames, last = 0, os.clock()
local lastWarn = 0
-- ===== combat =====
local FLAG = {
	aura = "Kill aura", hits = "Hits", silent = "Don't turn camera", range = "Range", charge = "Charge", fov = "Fov",
	sword = "Auto sword", mace = "Auto mace", maceFall = "Mace fall", friends = "Skip friends", dummies = "Hit dummies",
}
local cfg = setmetatable({}, {__index = function(_, key)
	local v = Menu.flags[FLAG[key]]
	if key == "charge" then return math.min(v, 1) end
	return v
end})

---------------------------------------------------------------- game modules
local function module(folder, name, check)
	local ps = lp:FindFirstChild("PlayerScripts")
	local dir = folder and ps and ps:FindFirstChild(folder) or ps
	local m = dir and dir:FindFirstChild(name)
	if m then
		local ok, t = pcall(require, m)
		if ok and type(t) == "table" and check(t) then return t end
	end
	if getgc then -- the executor gave a copy or refused: look for the live table
		for _, t in getgc(true) do
			if type(t) == "table" then
				local ok, good = pcall(check, t)
				if ok and good then return t end
			end
		end
	end
	return nil
end
local State = module(nil, "ClientState", function(t) return rawget(t, "attackTicker") ~= nil and (rawget(t, "tick") or 0) > 0 end)
local Camera = module("input", "CameraController", function(t) return rawget(t, "lookFrom") ~= nil and rawget(t, "yaw") ~= nil end)
local Input = module("input", "InputController", function(t) return rawget(t, "_swapTest") ~= nil and rawget(t, "pickEntity") ~= nil end)
local Move = module("input", "MovementController", function(t) return rawget(t, "critState") ~= nil and rawget(t, "getState") ~= nil end)
local Inv = module("player", "ClientInventory", function(t) return rawget(t, "held") ~= nil and rawget(t, "select") ~= nil end)

local missing = {}
for name, m in { ClientState = State, CameraController = Camera, InputController = Input, MovementController = Move, ClientInventory = Inv } do
	if not m then missing[#missing + 1] = name end
end

local function try(f, ...)
	if type(f) ~= "function" then return nil end
	local ok, a = pcall(f, ...)
	if ok then return a end
	return nil
end

---------------------------------------------------------------- aim maths
-- yaw/pitch are in degrees like in Minecraft; verified against the game's own lookFrom when possible
local function mcLook(yaw, pitch)
	local y, p = math.rad(yaw), math.rad(pitch)
	return Vector3.new(-math.sin(y) * math.cos(p), -math.sin(p), math.cos(y) * math.cos(p))
end
local function anglesTo(dir)
	return math.deg(math.atan2(-dir.X, dir.Z)), math.deg(-math.asin(math.clamp(dir.Y, -1, 1)))
end
local aimChecked = "not checked"
if Camera then
	local got = try(Camera.lookFrom, 90, 30)
	if typeof(got) == "Vector3" then aimChecked = (got - mcLook(90, 30)).Magnitude < 0.01 and "ok" or "differs" end
end

---------------------------------------------------------------- targets
local friendCache = {}
local function isFriend(p)
	if friendCache[p] == nil then
		friendCache[p] = false
		task.spawn(function()
			local ok, v = pcall(lp.IsFriendsWith, lp, p.UserId)
			friendCache[p] = ok and v == true
		end)
	end
	return friendCache[p]
end

local function eyePosition()
	local eye = Camera and Camera.entityEye
	if typeof(eye) == "Vector3" and eye.Magnitude > 0 then return eye end
	return workspace.CurrentCamera.CFrame.Position
end

local function candidates()
	local list = {}
	local function add(model, name, player)
		local hum = model:FindFirstChildOfClass("Humanoid")
		local root = model:FindFirstChild("HumanoidRootPart")
		if not (root and hum) or hum.Health <= 0 then return end
		local ok, cf, size = pcall(model.GetBoundingBox, model)
		list[#list + 1] = { model = model, name = name, player = player, hum = hum,
			center = ok and cf.Position or root.Position, half = ok and size.Y / 2 or 0.9 }
	end
	for _, p in Players:GetPlayers() do
		if p ~= lp and p.Character and p:GetAttribute("MCTabGameMode") ~= "Spectator" and not (cfg.friends and isFriend(p)) then
			add(p.Character, p.DisplayName, p)
		end
	end
	local dummies = cfg.dummies and workspace:FindFirstChild("MCDummies")
	if dummies then
		for _, m in dummies:GetChildren() do add(m, m.Name) end
	end
	return list
end

local function nearest(reach)
	local eye = eyePosition()
	local look = workspace.CurrentCamera.CFrame.LookVector
	local best, bestD
	for _, c in candidates() do
		-- distance to the hitbox (0.6 wide), not to its middle
		local d = c.center - eye
		local flat = math.max(math.sqrt(d.X * d.X + d.Z * d.Z) - 0.3, 0)
		local up = math.max(math.abs(d.Y) - c.half, 0)
		local dist = math.sqrt(flat * flat + up * up)
		local score = dist
		local by = Menu.flags["Priority"]
		if by == "health" then score = c.hum.Health + dist / 100
		elseif by == "crosshair" and d.Magnitude > 0 then score = math.deg(math.acos(math.clamp(look:Dot(d.Unit), -1, 1))) end
		if dist <= reach and (not bestD or score < bestD) then
			if cfg.fov >= 360 or math.deg(math.acos(math.clamp(look:Dot(d.Unit), -1, 1))) <= cfg.fov / 2 then
				best, bestD = c, score
			end
		end
	end
	return best, bestD
end

---------------------------------------------------------------- state
local function moveState()
	local s = Move and try(Move.getState)
	return type(s) == "table" and s or {}
end
local fallFrom
local function fallDistance()
	local crit = Move and try(Move.critState)
	if type(crit) == "table" and type(crit.fallDistance) == "number" then return crit.fallDistance end
	local d = Move and try(Move.serverFall)
	if type(d) == "number" then return d end
	return fallFrom and math.max(fallFrom - eyePosition().Y, 0) or 0
end
local function canCrit()
	local s = moveState()
	local crit = Move and try(Move.critState)
	local water = type(crit) == "table" and crit.inWater
	local sprint = Move and try(Move.serverSprinting)
	if sprint == nil then sprint = s.sprinting end
	return s.onGround == false and (s.vy or 0) < 0 and fallDistance() > 0 and not water and not sprint
end

local lastSwing = 0
local function strength()
	local v = Inv and try(Inv.attackStrength)
	if type(v) == "number" then return v end
	return math.clamp((os.clock() - lastSwing) / 0.65, 0, 1)
end

---------------------------------------------------------------- hotbar
local function slotWith(word)
	if not Inv then return nil end
	for i = 0, 8 do
		local stack = try(Inv.get, i)
		if type(stack) == "table" and type(stack.id) == "string" and stack.id:find(word) then return i end
	end
	return nil
end
local function selectSlot(i)
	if Input and Input._swapTest and Input._swapTest.select then
		try(Input._swapTest.select, i)
	elseif Inv then
		try(Inv.select, i)
	end
end
local function heldId()
	local s = Inv and try(Inv.held)
	return type(s) == "table" and tostring(s.id) or ""
end

---------------------------------------------------------------- attack
local stats = { sent = 0, reset = 0, last = "-" }
local method, fails = "attack", 0
local onHit
local function strike(target, quiet)
	local swap = Input and Input._swapTest
	if not (swap and Camera) then return false end
	local eye = eyePosition()
	-- aim point comes from the dots on the preview (none picked = chest)
	local pick = Menu.flags["hitboxes"] or {}
	local lift = pick.head and target.half - 0.25 or (pick.legs and 0.4 - target.half) or 0
	local yaw, pitch = anglesTo((target.center + Vector3.new(0, lift, 0) - eye).Unit)
	local oldYaw, oldPitch, oldLook = Camera.yaw, Camera.pitch, Camera.look
	Camera.yaw, Camera.pitch, Camera.look = yaw, pitch, mcLook(yaw, pitch)
	-- ask the game whether the crosshair is on someone, so we never waste the cooldown on air
	local ok, picked = pcall(Input.pickEntity)
	local hit = not ok or picked ~= nil
	if hit then
		local before = State and State.attackTicker
		try(swap[quiet and "attack" or method])
		stats.sent += 1
		if onHit then pcall(onHit, target) end
		lastSwing = os.clock()
		if before and State.attackTicker < before then
			stats.reset += 1
			fails = 0
		elseif before and before > 2 and not quiet then
			fails += 1
			if fails >= 3 then method, fails = method == "attack" and "click" or "attack", 0 end
		end
		stats.last = target.name
	end
	-- "click" may be handled on the next tick, so only the direct call is restored at once
	if quiet or (cfg.silent and method == "attack") then
		Camera.yaw, Camera.pitch, Camera.look = oldYaw, oldPitch, oldLook
	elseif not hit then
		Camera.yaw, Camera.pitch, Camera.look = oldYaw, oldPitch, oldLook
	end
	return hit
end

local nextTry, back, busy = 0, nil, false
local beforeAxe
local function step()
	local s = moveState()
	local y = eyePosition().Y
	if s.onGround == false then fallFrom = math.max(fallFrom or y, y) else fallFrom = nil end

	if back and os.clock() >= back.at then
		selectSlot(back.slot)
		back = nil
	end
	if busy or not cfg.aura or os.clock() < nextTry then return end
	if State and (State.dead or State.uiOpen or State.frozen or State.gameMode == "Spectator") then return end
	local target = nearest(cfg.range)
	if not target then return end

	if Menu.flags["Shield breaker"] then
		local up = target.model:GetAttribute("Blocking") == true or (target.player and target.player:GetAttribute("Blocking") == true)
		if up and not heldId():find("_axe") then
			local slot = slotWith("_axe")
			if slot then
				beforeAxe = beforeAxe or Inv.selected
				selectSlot(slot)
				nextTry = os.clock() + 0.1
				return
			end
		elseif not up and beforeAxe then
			selectSlot(beforeAxe)
			beforeAxe = nil
			nextTry = os.clock() + 0.1
			return
		end
	end

	-- mace: falling far enough for a smash, swap in, hit, swap back
	if cfg.mace and s.onGround == false and (s.vy or 0) < 0 and fallDistance() > cfg.maceFall then
		local slot = heldId():find("mace") and Inv.selected or slotWith("mace")
		if slot then
			local was = Inv.selected
			if was ~= slot then selectSlot(slot) end
			if strike(target) then nextTry = os.clock() + 0.3 end
			if was ~= slot then back = { slot = was, at = os.clock() + 0.12 } end
			return
		end
	end

	if not cfg.aura then return end
	if cfg.sword and not (heldId():find("sword") or heldId():find("_axe") or heldId():find("mace")) then
		local slot = slotWith("sword") or slotWith("_axe")
		if slot then
			selectSlot(slot)
			nextTry = os.clock() + 0.1
			return
		end
	end
	if strength() < cfg.charge then return end
	-- "only crit": swing only while falling; "crit first": also swing on the ground, but never on the way up
	if cfg.hits == "only crit" and not canCrit() then return end
	if cfg.hits == "crit first" and s.onGround == false and not canCrit() then return end
	if strike(target) then nextTry = os.clock() + 0.1 end
end


-- how much faster we should move right now: the normal multiplier, or the bigger one just after a hit
local seenHurt, hurtAt = State and State.hurtTick, -100
local function speedK()
	if State and State.hurtTick ~= seenHurt then
		seenHurt, hurtAt = State.hurtTick, os.clock()
	end
	local k = 1
	if Menu.flags["Speed hack"] then
		-- a speed potion adds 20% per level
		k = 1 + 0.2 * Menu.flags["Speed potion level"]
	end
	if Menu.flags["Damage speed"] and os.clock() - hurtAt < 1.2 then k = math.max(k, Menu.flags["Damage speed boost"]) end
	return k
end

do
-- ===== speed, target strafe =====
local function writable(t)
	if setreadonly and table.isfrozen(t) then setreadonly(t, false) end
	return t
end

-- speed: the game moves its own body table (the Roblox character is only a picture of it),
-- so after every game tick we push that body a bit further the way it has just gone
local function isBody(t)
	return type(t) == "table" and type(rawget(t, "x")) == "number" and type(rawget(t, "z")) == "number"
		and type(rawget(t, "vx")) == "number" and type(rawget(t, "vz")) == "number"
end
local function isMine(t) -- other entities have the same fields, so it has to stand where we stand
	if not isBody(t) then return false end
	local feet = Move and try(Move.feetPosition)
	if typeof(feet) ~= "Vector3" then return rawget(t, "onGround") ~= nil and rawget(t, "sprinting") ~= nil end
	return math.abs(feet.X - t.x) < 1.5 and math.abs(feet.Z - t.z) < 1.5
end
local upvalues = (debug and debug.getupvalues) or getupvalues
local bodies, seen = {}, setmetatable({}, {__mode = "k"})
local nextSearch, searches, lastPush = 0, 0, 0
-- the direction the player wants to go in the air: held keys, or (phone, target strafe) the way we already fly
local function airDirection(t, strafingNow)
	local x, z = t.vx, t.vz
	if UIS.KeyboardEnabled and not strafingNow then
		local f = (UIS:IsKeyDown(Enum.KeyCode.W) and 1 or 0) - (UIS:IsKeyDown(Enum.KeyCode.S) and 1 or 0)
		local r = (UIS:IsKeyDown(Enum.KeyCode.D) and 1 or 0) - (UIS:IsKeyDown(Enum.KeyCode.A) and 1 or 0)
		if (f == 0 and r == 0) or not Camera then return nil end
		local forward, right = mcLook(Camera.yaw or 0, 0), mcLook((Camera.yaw or 0) + 90, 0)
		x, z = forward.X * f + right.X * r, forward.Z * f + right.Z * r
	end
	local len = math.sqrt(x * x + z * z)
	if len < 0.02 then return nil end
	return x / len, z / len
end

local speedState = "off"
local strafing, side, lastFlip = false, 1, 0
local lastHurt, pushed = State and State.hurtTick, 0
local function near(t, feet)
	return math.abs(feet.X - t.x) + math.abs(feet.Z - t.z) < 1.5
end
local function refresh(feet)
	if os.clock() < nextSearch then return end
	searches += 1
	nextSearch = os.clock() + math.min(2 * searches, 10) -- the full search is heavy, so back off
	table.clear(bodies)
	local function take(t)
		if isBody(t) and rawget(t, "onGround") ~= nil and near(t, feet) and not table.find(bodies, t) then
			bodies[#bodies + 1] = t
		end
	end
	if upvalues and Move then
		for _, name in { "getState", "velocity", "feetPosition", "critState", "isGrounded", "absSnapTo" } do
			local ok, list = pcall(upvalues, Move[name])
			if ok and type(list) == "table" then
				for _, v in list do
					take(v)
					if type(v) == "table" then
						for _, inner in v do take(inner) end
					end
				end
			end
		end
	end
	if getgc then
		for _, t in getgc(true) do take(t) end
	end
	lastPush = os.clock()
end
-- after death or respawn the game builds a new body, so look for it from scratch
local function forgetBody()
	table.clear(bodies)
	table.clear(seen)
	searches, nextSearch = 0, os.clock() + 1
end
connect(lp.CharacterAdded, forgetBody)
local wasDead = false
local function speedStep()
	local k = speedK()
	local antiKb = Menu.flags["Anti knockback"]
	if k <= 1 and not antiKb then speedState = "off" return end
	local dead = State and State.dead == true
	if dead ~= wasDead then
		wasDead = dead
		forgetBody()
	end
	if dead or (State and (State.uiOpen or State.frozen)) then lastPush = os.clock() return end
	local feet = Move and try(Move.feetPosition)
	if typeof(feet) ~= "Vector3" then speedState = "no feet position" return end

	local s = moveState()
	local walking = math.abs(s.vx or 0) + math.abs(s.vz or 0) > 0.05
	local close = false
	for _, t in bodies do
		if near(t, feet) then close = true break end
	end
	-- nothing where we stand, or we walk and nothing has moved for a while: search again
	if not close or (walking and os.clock() - lastPush > 1.5) then refresh(feet) end
	if not walking then lastPush = os.clock() end

	if State and State.hurtTick ~= lastHurt then
		lastHurt, pushed = State.hurtTick, 3
	end
	local moved = false
	for _, t in bodies do
		local was = seen[t]
		if not was then
			seen[t] = {t.x, t.z}
		elseif (t.x ~= was[1] or t.z ~= was[2]) and near(t, feet) then
			-- the game has just made a tick with this table
			moved = true
			if antiKb and pushed > 0 then
				t.vx *= Menu.flags["Knockback kept"]
				t.vz *= Menu.flags["Knockback kept"]
			end
			local dx = type(t.xo) == "number" and t.x - t.xo or t.vx
			local dz = type(t.zo) == "number" and t.z - t.zo or t.vz
			-- not into walls, and not on a teleport
			local push = 0
			if k > 1 then
				-- only add what the fake effect did not: compare with how fast a real potion would carry us
				local len = math.sqrt(dx * dx + dz * dz)
				local want = (s.sprinting and 0.28 or 0.216) * k
				if len > 0.05 and len < want * 0.9 then push = math.min(want / len, k) - 1 end
			end
			if push > 0 and not s.horizontalCollision and math.abs(dx) < 1 and math.abs(dz) < 1 then
				t.x += dx * push
				t.z += dz * push
			end
			if k > 1 and t.onGround == false and pushed <= 0 and not s.horizontalCollision and not (State and State.gliding) then
				local ax, az = airDirection(t, strafing)
				if ax then
					local want = (s.sprinting and 0.28 or 0.216) * k
					t.vx, t.vz = ax * want, az * want
				end
			end
			was[1], was[2] = t.x, t.z
		end
	end
	if moved then
		lastPush, searches = os.clock(), 0
		if pushed > 0 then pushed -= 1 end
	end
	speedState = #bodies == 0 and "body not found" or string.format("x%.2f (%d)", k, #bodies)
end

-- target strafe: we hold the movement keys for the player and keep facing the enemy
local function strafeStep()
	if not (Move and Move.setDebugKeys and Camera) then return end
	local target = Menu.flags["Target strafe"] and not (State and (State.dead or State.uiOpen or State.frozen))
		and nearest(Menu.flags["Strafe range"])
	if not target then
		if strafing then
			strafing = false
			try(Move.setDebugKeys, nil)
		end
		return
	end
	local d = target.center - eyePosition()
	local flat = math.sqrt(d.X * d.X + d.Z * d.Z)
	if moveState().horizontalCollision and os.clock() - lastFlip > 0.4 then
		side, lastFlip = -side, os.clock()
	end
	local yaw = anglesTo(d.Unit)
	Camera.yaw, Camera.look = yaw, mcLook(yaw, Camera.pitch or 0)
	local radius = Menu.flags["Strafe radius"]
	strafing = true
	try(Move.setDebugKeys, {forward = flat > radius + 0.2, backward = flat < radius - 0.4, left = side == 1, right = side == -1,
		jump = Menu.flags["Strafe jump"] == true, shift = false})
end

local moveWarn = 0
connect(RunService.Heartbeat, function()
	for _, f in {speedStep, strafeStep} do
		local ok, err = pcall(f)
		if not ok and os.clock() - moveWarn > 3 then moveWarn = os.clock() warn("[BONA PVP] " .. tostring(err)) end
	end
end)
table.insert(cleanups, function()
	if strafing and Move then try(Move.setDebugKeys, nil) end
end)


end

-- ===== auto apple and auto buff (hotbar only) =====
do
	local Keys = module("input", "KeyBindings", function(t) return rawget(t, "setVirtual") ~= nil and rawget(t, "isDown") ~= nil end)
	local BUFFS = {
		{ name = "strength", words = { "strength" } },
		{ name = "speed", words = { "swiftness", "speed" } },
		{ name = "fire_resistance", words = { "fire_resistance" } },
	}
	local use, nextUse, lastApple, tried = nil, 0, -100, {}

	local function getSlot(i)
		local s = try(Inv.get, i)
		return type(s) == "table" and s or nil
	end
	-- every string inside the stack, so it does not matter where the game keeps the potion type
	local function textOf(v, depth, out)
		if type(v) == "string" then
			out[#out + 1] = v:lower()
		elseif type(v) == "table" and depth < 4 then
			for _, x in v do textOf(x, depth + 1, out) end
		end
		return out
	end
	local function hasEffect(name)
		if try(State.hasEffect, name) then return true end
		if type(State.effects) ~= "table" then return false end
		for k, v in State.effects do
			local id = type(k) == "string" and k or (type(v) == "table" and tostring(v.id or v.effect or v.type or v.name)) or tostring(v)
			id = id:lower():gsub("^minecraft:", "")
			if id == name then return true end
		end
		return false
	end
	local function press()
		local swap = Input._swapTest
		if Keys then try(Keys.setVirtual, "use", true) end
		if type(swap.useClick) == "function" then
			try(swap.useClick)
		else
			try(Input.touch and Input.touch.usePress)
		end
	end
	local function release()
		if Keys then try(Keys.setVirtual, "use", false) end
		if Input.touch and type(Input.touch.useRelease) == "function" then
			try(Input.touch.useRelease)
		else
			try(Input._swapTest.release, "use")
		end
	end
	local function finish()
		if use.pressed then release() end
		if use.pitch then
			Camera.pitch, Camera.look = use.pitch, mcLook(Camera.yaw, use.pitch)
		end
		if Inv.selected == use.slot and use.was ~= use.slot then selectSlot(use.was) end
		use, busy, nextUse = nil, false, os.clock() + 0.4
	end
	local function start(slot, stack, throw)
		use = { slot = slot, was = Inv.selected, id = stack.id, count = stack.count, throw = throw, at = os.clock() + 0.15 }
		busy = true
		if use.was ~= slot then selectSlot(slot) end
		if throw and Camera then -- splash goes under our own feet
			use.pitch = Camera.pitch
			Camera.pitch, Camera.look = 89, mcLook(Camera.yaw, 89)
		end
	end

	local function findApple()
		local order = Menu.flags["Enchanted first"] and { "enchanted_golden_apple", "golden_apple" } or { "golden_apple", "enchanted_golden_apple" }
		for _, want in order do
			for i = 0, 8 do
				local s = getSlot(i)
				if s and tostring(s.id):gsub("^minecraft:", "") == want then return i, s end
			end
		end
		return nil
	end
	local function findBuff()
		for i = 0, 8 do
			local s = getSlot(i)
			local id = s and tostring(s.id) or ""
			if id:find("potion") and not id:find("lingering") then
				local text = table.concat(textOf(s, 0, {}), " ")
				for _, buff in BUFFS do
					-- 20 s pause per effect, so a missed detection can't empty the whole hotbar
					if os.clock() - (tried[buff.name] or -100) > 20 and not hasEffect(buff.name) then
						for _, word in buff.words do
							if text:find(word, 1, true) then return i, s, text:find("splash_potion", 1, true) ~= nil, buff.name end
						end
					end
				end
			end
		end
		return nil
	end

	local function tick()
		if not (Inv and Input and Input._swapTest and State) then return end
		local now = os.clock()
		if use then
			if State.dead or State.uiOpen or State.frozen or Inv.selected ~= use.slot then return finish() end
			if not use.pressed then
				if now >= use.at then
					use.pressed, use.stop = true, now + (use.throw and 0.2 or 2.4)
					press()
				end
				return
			end
			local s = getSlot(use.slot)
			local used = not s or s.id ~= use.id or (use.count and s.count and s.count < use.count)
			if now >= use.stop or (used and not use.throw) then finish() end
			return
		end
		if State.dead or State.uiOpen or State.frozen or State.gameMode == "Spectator" or now < nextUse then return end
		local hp = tonumber(State.health) or 20
		if Menu.flags["Auto apple"] and hp <= Menu.flags["Apple HP"] and now - lastApple > 4 then
			local slot, stack = findApple()
			if slot then
				lastApple = now
				return start(slot, stack, false)
			end
		end
		if Menu.flags["Auto buff"] then
			local slot, stack, throw, name = findBuff()
			if slot then
				tried[name] = now
				start(slot, stack, throw)
			end
		end
	end

	local warned = 0
	connect(RunService.Heartbeat, function()
		local ok, err = pcall(tick)
		if not ok and os.clock() - warned > 3 then warned = os.clock() warn("[BONA PVP] auto use: " .. tostring(err)) end
	end)
	table.insert(cleanups, function() if use then finish() end end)
end

-- ===== mace silent aim: your own click hits the target inside the FOV, the camera stays =====
do
	local UserInput = game:GetService("UserInputService")
	local last, nextAuto = 0, 0
	local Attributes
	do
		local shared = game:GetService("ReplicatedStorage"):FindFirstChild("Shared")
		local dir = shared and shared:FindFirstChild("combat")
		local m = dir and dir:FindFirstChild("AttributeRegistry")
		local ok, t = pcall(function() return m and require(m) end)
		if ok and type(t) == "table" and type(t.entityRangeLocal) == "function" then Attributes = t end
	end
	local function writable(t)
		if setreadonly and table.isfrozen(t) then setreadonly(t, false) end
		return t
	end
	local function ready()
		return Menu.flags["Mace silent aim"] and not busy and (Menu.flags["Silent any weapon"] or heldId():find("mace"))
			and not (State and (State.dead or State.uiOpen or State.frozen or State.gameMode == "Spectator"))
	end
	local function pickTarget()
		if Menu.flags["Only while falling"] then
			local s = moveState()
			if not (s.onGround == false and (s.vy or 0) < 0) then return nil end
		end
		local eye, look = eyePosition(), workspace.CurrentCamera.CFrame.LookVector
		local reach, half = Menu.flags["Silent range"], Menu.flags["Silent FOV"] / 2
		local best, bestAngle
		for _, c in candidates() do
			local d = c.center - eye
			local flat = math.max(math.sqrt(d.X * d.X + d.Z * d.Z) - 0.3, 0)
			local up = math.max(math.abs(d.Y) - c.half, 0)
			if math.sqrt(flat * flat + up * up) <= reach then
				-- the one closest to the crosshair wins
				local angle = math.deg(math.acos(math.clamp(look:Dot(d.Unit), -1, 1)))
				if angle <= half and (not bestAngle or angle < bestAngle) then best, bestAngle = c, angle end
			end
		end
		return best
	end
	-- above 3 blocks the client's own reach has to be raised for this one hit; the server may still refuse it
	local function hit(target)
		local range = Menu.flags["Silent range"]
		local original = Attributes and range > 3 and Attributes.entityRangeLocal
		if original then writable(Attributes).entityRangeLocal = function() return range end end
		local ok, done = pcall(strike, target, true)
		if original then Attributes.entityRangeLocal = original end
		if not ok then warn("[BONA PVP] silent aim: " .. tostring(done)) end
		return ok and done
	end
	local function fire()
		if not ready() or os.clock() - last < 0.05 then return end
		local target = pickTarget()
		if target then
			last = os.clock()
			hit(target)
		end
	end
	-- in the air with the mace: swing by itself once the fall is long enough and someone is in the FOV
	connect(RunService.Heartbeat, function()
		if not Menu.flags["Silent auto hit"] or os.clock() < nextAuto or not ready() then return end
		local s = moveState()
		if s.onGround ~= false or (s.vy or 0) >= 0 or fallDistance() < Menu.flags["Auto hit fall"] then return end
		local ok, target = pcall(pickTarget)
		if ok and target and hit(target) then
			last, nextAuto = os.clock(), os.clock() + 0.5
		end
	end)
	connect(UserInput.InputBegan, function(input, processed)
		if processed or input.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
		local ok, err = pcall(fire)
		if not ok then warn("[BONA PVP] silent aim: " .. tostring(err)) end
	end)
	-- phones: the game's attack button goes through this function
	local touch = Input and Input.touch
	local original = touch and touch.attackPress
	if type(original) == "function" then
		writable(touch).attackPress = function(...)
			pcall(fire)
			return original(...)
		end
		table.insert(cleanups, function() writable(touch).attackPress = original end)
	end

	local circle = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		BackgroundTransparency = 1, Visible = false}, screen("BONA_fov", 41))
	new("UICorner", {CornerRadius = UDim.new(1, 0)}, circle)
	new("UIStroke", {Color = C.acc, Thickness = 1.5, Transparency = 0.2}, circle)
	table.insert(cleanups, function() circle.Parent:Destroy() end)
	connect(RunService.RenderStepped, function()
		local camera, fov = workspace.CurrentCamera, Menu.flags["Silent FOV"]
		circle.Visible = camera ~= nil and fov < 150 and Menu.flags["FOV circle"] == true and (ready() and true or false)
		if circle.Visible then
			local radius = math.tan(math.rad(fov / 2)) / math.tan(math.rad(camera.FieldOfView / 2)) * camera.ViewportSize.Y / 2
			circle.Size = UDim2.fromOffset(radius * 2, radius * 2)
		end
	end)
end

-- ===== visuals: hand, world, effects =====
do
	local Lighting = game:GetService("Lighting")
	local function flag(name) return Menu.flags[name] end
	local function rainbow(speed) return Color3.fromHSV((os.clock() * (speed or 0.25)) % 1, 0.65, 1) end
	local COLORS = {
		blue = Color3.fromRGB(175, 90, 255), pink = Color3.fromRGB(255, 120, 190), red = Color3.fromRGB(255, 70, 70),
		green = Color3.fromRGB(90, 255, 140), purple = Color3.fromRGB(175, 110, 255), gold = Color3.fromRGB(255, 200, 70),
		white = Color3.fromRGB(255, 255, 255),
	}
	local function pick(name)
		local v = flag(name)
		if v == "rainbow" then return rainbow() end
		return COLORS[v] or COLORS.blue
	end

	-- hand: the game draws it in its own viewport, so the viewport is what we change
	local hand, handSaved, painted = nil, nil, {}
	local function restoreParts()
		for part, was in painted do
			if part.Parent then part.Material, part.Color = was[1], was[2] end
		end
		table.clear(painted)
	end
	local function restoreHand()
		restoreParts()
		if hand and handSaved then
			for key, value in handSaved do hand[key] = value end
		end
		hand, handSaved = nil, nil
	end
	local function findHand()
		local pg = lp:FindFirstChild("PlayerGui")
		local g = pg and pg:FindFirstChild("ViewModelGui")
		return g and g:FindFirstChild("ViewModelViewport")
	end
	local function handStep()
		local found = findHand()
		if found ~= hand then
			restoreHand()
			if found then
				hand = found
				handSaved = {ImageColor3 = found.ImageColor3, ImageTransparency = found.ImageTransparency,
					Size = found.Size, Position = found.Position}
			end
		end
		if not hand then return end
		if not flag("Hand visuals") then
			restoreParts()
			for key, value in handSaved do hand[key] = value end
			return
		end
		hand.ImageColor3 = flag("Hand color") == "off" and handSaved.ImageColor3 or pick("Hand color")
		hand.ImageTransparency = flag("Hand transparency")
		local k = flag("Hand size")
		local base, size = handSaved.Position, handSaved.Size
		hand.Size = UDim2.new(size.X.Scale * k, size.X.Offset * k, size.Y.Scale * k, size.Y.Offset * k)
		-- grow from the bottom right corner, where the hand is
		hand.Position = UDim2.new(base.X.Scale - size.X.Scale * (k - 1) + flag("Hand X"), base.X.Offset,
			base.Y.Scale - size.Y.Scale * (k - 1) + flag("Hand Y"), base.Y.Offset)
		if flag("Hand chams") then
			local color = flag("Hand color") == "off" and rainbow() or pick("Hand color")
			for _, part in hand:GetDescendants() do
				if part:IsA("BasePart") and part.Transparency < 1 then
					painted[part] = painted[part] or {part.Material, part.Color}
					part.Material, part.Color = Enum.Material.ForceField, color
				end
			end
		else
			restoreParts()
		end
	end

	-- world: our own colour correction on top of the game's picture
	local grade
	local WORLDS = {
		BONA = {Color3.fromRGB(130, 150, 230), -0.08, 0.1, 0},
		sakura = {Color3.fromRGB(255, 200, 225), 0.02, 0.05, 0.1},
		blood = {Color3.fromRGB(255, 130, 130), -0.04, 0.2, 0},
		mint = {Color3.fromRGB(180, 255, 220), 0, 0.05, 0.1},
		gold = {Color3.fromRGB(255, 220, 160), 0.02, 0.1, 0.15},
		purple = {Color3.fromRGB(200, 160, 255), -0.02, 0.1, 0.1},
		gray = {Color3.fromRGB(235, 235, 235), 0, 0.15, -1},
		rainbow = {nil, 0, 0.05, 0.15},
	}
	local function worldStep()
		local preset = WORLDS[flag("World color")]
		local saturation = flag("Saturation")
		if not (preset or saturation ~= 0) then
			if grade then grade:Destroy() grade = nil end
			return
		end
		if not (grade and grade.Parent) then grade = new("ColorCorrectionEffect", {Name = "BONA_grade"}, Lighting) end
		local tint = preset and (preset[1] or rainbow(0.08):Lerp(COLORS.white, 0.55)) or COLORS.white
		grade.TintColor = tint
		grade.Brightness = preset and preset[2] or 0
		grade.Contrast = preset and preset[3] or 0
		grade.Saturation = math.clamp((preset and preset[4] or 0) + saturation, -1, 1)
	end

	local fovSaved
	local function fovStep()
		local options = Camera and Camera.options
		if not (options and options.fov) then return end
		if flag("Custom FOV") then
			fovSaved = fovSaved or options.fov
			options.fov = flag("FOV value")
		elseif fovSaved then
			options.fov, fovSaved = fovSaved, nil
		end
	end

	-- effects made of small local parts
	local folder = new("Folder", {Name = "BONA_effects"}, workspace)
	local live = {}
	local function spark(props, life, update)
		props.Anchored, props.CanCollide, props.CanQuery, props.CanTouch, props.CastShadow = true, false, false, false, false
		props.Material = props.Material or Enum.Material.Neon
		local part = new("Part", props, folder)
		live[#live + 1] = {part = part, born = os.clock(), life = life, update = update, origin = part.Position}
	end
	local function root()
		local c = lp.Character
		return c and c:FindFirstChild("HumanoidRootPart")
	end
	onHit = function(target)
		if not flag("Hit effect") then return end
		local color = pick("Effect color")
		for i = 1, 14 do
			local dir = Vector3.new(math.random() - 0.5, math.random() - 0.3, math.random() - 0.5) * 3
			spark({Shape = Enum.PartType.Ball, Size = Vector3.one * 0.16, Position = target.center, Color = color}, 0.6,
				function(e, t)
					e.part.Position = e.origin + dir * t + Vector3.new(0, -1.5 * t * t, 0)
					e.part.Transparency = t
				end)
		end
	end
	local function ring(position)
		local color = pick("Effect color")
		for i = 1, 24 do
			local a = i / 24 * math.pi * 2
			local out = Vector3.new(math.cos(a), 0, math.sin(a))
			spark({Size = Vector3.one * 0.12, Position = position + out * 0.3, Color = color}, 0.5, function(e, t)
				e.part.Position = position + out * (0.3 + t * 1.4)
				e.part.Transparency = t
			end)
		end
	end
	local wasGround, nextSnow, nextTrail = true, 0, 0
	local function effectStep()
		local now, me = os.clock(), root()
		if me then
			local ground = moveState().onGround ~= false
			if flag("Jump circle") and ground ~= wasGround then ring(me.Position - Vector3.new(0, 0.85, 0)) end
			wasGround = ground
			local s = moveState()
			if flag("Trail") and now >= nextTrail and math.abs(s.vx or 0) + math.abs(s.vz or 0) > 0.02 then
				nextTrail = now + 0.05
				spark({Shape = Enum.PartType.Ball, Size = Vector3.one * 0.18, Position = me.Position - Vector3.new(0, 0.6, 0),
					Color = pick("Effect color")}, 0.7, function(e, t)
					e.part.Transparency = 0.2 + t * 0.8
				end)
			end
			if flag("Snow") and now >= nextSnow then
				nextSnow = now + 0.06
				local from = me.Position + Vector3.new(math.random(-14, 14), 6 + math.random() * 3, math.random(-14, 14))
				spark({Shape = Enum.PartType.Ball, Size = Vector3.one * 0.07, Position = from, Color = COLORS.white}, 4, function(e, t)
					e.part.Position = e.origin + Vector3.new(math.sin(t * 9) * 0.3, -10 * t, 0)
				end)
			end
		end
		for i = #live, 1, -1 do
			local e = live[i]
			local t = (now - e.born) / e.life
			if t >= 1 then
				e.part:Destroy()
				table.remove(live, i)
			else
				e.update(e, t)
			end
		end
	end

	-- ===== overlay: hit marker, damage numbers, arrows, keys, feature list, target marker =====
	local UserInput = game:GetService("UserInputService")
	local over = screen("BONA_overlay", 43)
	local function text(props)
		props.BackgroundTransparency, props.Font = 1, Enum.Font.GothamBold
		props.TextStrokeTransparency = 0.4
		return new("TextLabel", props, over)
	end
	local marker = text({AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(40, 40),
		Text = "X", TextSize = 22, Visible = false, TextColor3 = COLORS.white})
	local list = text({AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 60), Size = UDim2.fromOffset(220, 500),
		Text = "", TextSize = 14, TextXAlignment = Enum.TextXAlignment.Right, TextYAlignment = Enum.TextYAlignment.Top,
		TextColor3 = COLORS.white, Visible = false})
	local keys = {}
	for _, k in { {"W", Enum.KeyCode.W, 1, 0}, {"A", Enum.KeyCode.A, 0, 1}, {"S", Enum.KeyCode.S, 1, 1}, {"D", Enum.KeyCode.D, 2, 1}, {"SPACE", Enum.KeyCode.Space, 0, 2} } do
		local wide = k[1] == "SPACE"
		local b = round(new("TextLabel", {Position = UDim2.new(0, 14 + k[3] * 36, 0.6, k[4] * 36), Size = UDim2.fromOffset(wide and 104 or 32, 32),
			BackgroundColor3 = C.bg, BackgroundTransparency = 0.3, Text = k[1], Font = Enum.Font.GothamBold, TextSize = 13,
			TextColor3 = COLORS.white, Visible = false}, over), 6)
		keys[#keys + 1] = {b, k[2]}
	end
	local arrows, numbers, watched = {}, {}, {}
	local markerUntil = 0
	local previous = onHit
	onHit = function(target)
		if previous then previous(target) end
		if not target.hum then return end
		local w = watched[target.model]
		if w then w.stop = os.clock() + 1.5
		else watched[target.model] = {hp = target.hum.Health, hum = target.hum, at = target.center, stop = os.clock() + 1.5} end
	end
	local function burst(position, color)
		for i = 1, 30 do
			local a = i / 30 * math.pi * 2
			local out = Vector3.new(math.cos(a), 0, math.sin(a))
			spark({Size = Vector3.one * 0.18, Position = position, Color = color}, 1.1, function(e, t)
				e.part.Position = position + out * (t * 2) + Vector3.new(0, t * 3 - t * t * 2 + (i % 5) * 0.15, 0)
				e.part.Transparency = t
			end)
		end
	end
	local function damageStep()
		local now = os.clock()
		for model, w in watched do
			local hp = model.Parent and w.hum.Health or 0
			if hp < w.hp then
				if flag("Hit marker") then markerUntil = now + 0.25 end
				if flag("Damage numbers") then
					local label = text({AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(80, 24), TextSize = 18,
						Text = string.format("-%.1f", w.hp - hp), TextColor3 = pick("Effect color")})
					numbers[#numbers + 1] = {label = label, at = w.at + Vector3.new(math.random() - 0.5, 0.6, math.random() - 0.5), born = now}
				end
				if hp <= 0 and flag("Kill effect") then burst(w.at, pick("Effect color")) end
				w.hp = hp
			end
			local r = model.Parent and model:FindFirstChild("HumanoidRootPart")
			if r then w.at = r.Position end
			if hp <= 0 or now > w.stop then watched[model] = nil end
		end
		marker.Visible = now < markerUntil
		local camera = workspace.CurrentCamera
		for i = #numbers, 1, -1 do
			local n = numbers[i]
			local t = now - n.born
			if t > 0.9 or not camera then
				n.label:Destroy()
				table.remove(numbers, i)
			else
				local p, visible = camera:WorldToViewportPoint(n.at + Vector3.new(0, t, 0))
				n.label.Visible = visible
				n.label.Position = UDim2.fromOffset(p.X, p.Y)
				n.label.TextTransparency = math.max(t - 0.5, 0) * 2
			end
		end
	end
	local function arrowStep()
		local camera, used = workspace.CurrentCamera, 0
		if flag("Offscreen arrows") and camera then
			local view = camera.ViewportSize
			for _, c in candidates() do
				local _, visible = camera:WorldToViewportPoint(c.center)
				if not visible then
					used += 1
					local a = arrows[used]
					if not a then
						a = text({AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(24, 24), Text = "▲", TextSize = 20})
						arrows[used] = a
					end
					local rel = camera.CFrame:PointToObjectSpace(c.center)
					local angle = math.atan2(rel.X, -rel.Z)
					a.Position = UDim2.fromOffset(view.X / 2 + math.sin(angle) * 150, view.Y / 2 - math.cos(angle) * 150)
					a.Rotation, a.TextColor3, a.Visible = math.deg(angle), pick("Effect color"), true
				end
			end
		end
		for i = used + 1, #arrows do arrows[i].Visible = false end
	end
	local function hudStep()
		local show = flag("Keystrokes") == true
		for _, k in keys do
			k[1].Visible = show
			if show then k[1].BackgroundColor3 = UserInput:IsKeyDown(k[2]) and C.acc or C.bg end
		end
		list.Visible = flag("Feature list") == true
		if list.Visible then
			local on = {}
			for name, value in Menu.flags do
				if value == true and name ~= "Feature list" and name ~= "Menu watermark" then on[#on + 1] = name end
			end
			table.sort(on, function(a, b) if #a == #b then return a < b end return #a > #b end)
			list.Text = table.concat(on, "\n")
			list.TextColor3 = pick("Effect color")
		end
	end
	local orbit, rim = {}, {}
	local function dots(store, count, size)
		for i = #store + 1, count do
			store[i] = new("Part", {Shape = Enum.PartType.Ball, Size = Vector3.one * size, Anchored = true, CanCollide = false,
				CanQuery = false, CanTouch = false, CastShadow = false, Material = Enum.Material.Neon}, folder)
		end
	end
	local function hide(store)
		for i, p in store do p:Destroy() store[i] = nil end
	end
	local function markerStep()
		local now = os.clock()
		local target = flag("Target marker") and nearest(8)
		if target then
			dots(orbit, 12, 0.14)
			local height = math.sin(now * 3) * target.half
			for i, p in orbit do
				local a = now * 2.5 + i / 12 * math.pi * 2
				p.Position = target.center + Vector3.new(math.cos(a) * 0.65, height, math.sin(a) * 0.65)
				p.Color = pick("Effect color")
			end
		else
			hide(orbit)
		end
		local me = root()
		if flag("Range ring") and me then
			dots(rim, 40, 0.08)
			local radius, color = Menu.flags["Range"], pick("Effect color")
			for i, p in rim do
				local a = i / 40 * math.pi * 2
				p.Position = me.Position + Vector3.new(math.cos(a) * radius, -0.8, math.sin(a) * radius)
				p.Color = color
			end
		else
			hide(rim)
		end
	end
	table.insert(cleanups, function() over:Destroy() end)

	local warned = 0
	connect(RunService.RenderStepped, function()
		for _, f in {handStep, worldStep, fovStep, effectStep, damageStep, arrowStep, hudStep, markerStep} do
			local ok, err = pcall(f)
			if not ok and os.clock() - warned > 3 then warned = os.clock() warn("[BONA PVP] visuals: " .. tostring(err)) end
		end
	end)
	table.insert(cleanups, function()
		pcall(restoreHand)
		if grade then grade:Destroy() end
		if fovSaved and Camera and Camera.options then Camera.options.fov = fovSaved end
		folder:Destroy()
		onHit = nil
	end)
end

-- ===== hvh: auto totem, shield breaker, jump for crits =====
do
	local Keys = module("input", "KeyBindings", function(t) return rawget(t, "setVirtual") ~= nil and rawget(t, "isDown") ~= nil end)
	local function flag(name) return Menu.flags[name] end
	local function alive() return not (State and (State.dead or State.uiOpen or State.frozen or State.gameMode == "Spectator")) end

	local totem, nextTotem = nil, 0
	local function totemStep()
		local now = os.clock()
		if totem then
			if not alive() then
				busy, totem = false, nil
			elseif now >= totem.at then
				if totem.phase == 1 then
					if Inv.selected == totem.slot then try(Input._swapTest.offhand) end
					totem.phase, totem.at = 2, now + 0.1
				else
					selectSlot(totem.was)
					busy, totem, nextTotem = false, nil, now + 0.6
				end
			end
			return
		end
		if not flag("Auto totem") or busy or now < nextTotem or not alive() then return end
		if not (Inv and Input and Input._swapTest and Input._swapTest.offhand) then return end
		if (tonumber(State and State.health) or 20) > flag("Totem HP") then return end
		local off = try(Inv.offhand)
		if type(off) == "table" and tostring(off.id):find("totem_of_undying") then return end
		local slot = slotWith("totem_of_undying")
		if not slot then return end
		totem = {slot = slot, was = Inv.selected, phase = 1, at = now + 0.1}
		busy = true
		selectSlot(slot)
	end

	local jumping
	local function jumpStep()
		local now = os.clock()
		if jumping then
			if now >= jumping then
				jumping = nil
				try(Keys.setVirtual, "jump", false)
			end
			return
		end
		if not (Keys and flag("Auto jump crit") and cfg.aura and alive()) then return end
		if moveState().onGround == true and nearest(cfg.range + 0.3) then
			jumping = now + 0.12
			try(Keys.setVirtual, "jump", true)
		end
	end

	-- wind charge under our own feet: fly up, take the mace out, the silent aim does the smash
	local wind, nextWind = nil, 0
	local function windEnd()
		if wind.pressed then
			try(Keys and Keys.setVirtual, "use", false)
			try(Input.touch and Input.touch.useRelease)
		end
		try(Keys and Keys.setVirtual, "jump", false)
		if wind.pitch and Camera then Camera.pitch, Camera.look = wind.pitch, mcLook(Camera.yaw, wind.pitch) end
		local mace = slotWith("mace")
		if wind.slot == Inv.selected then selectSlot(mace or wind.was) end
		wind, busy = nil, false
	end
	local function windStep()
		local now = os.clock()
		if wind then
			if not alive() or Inv.selected ~= wind.slot then return windEnd() end
			Camera.pitch, Camera.look = 89, mcLook(Camera.yaw, 89)
			if not wind.pressed and now >= wind.at then
				wind.pressed, wind.stop = true, now + 0.15
				if flag("Wind jump") then try(Keys and Keys.setVirtual, "jump", true) end
				try(Keys and Keys.setVirtual, "use", true)
				try(Input._swapTest.useClick)
			elseif wind.pressed and now >= wind.stop then
				windEnd()
			end
			return
		end
		if not flag("Auto wind charge") or busy or now < nextWind or not alive() then return end
		if not (Inv and Input and Input._swapTest and Camera) or moveState().onGround ~= true then return end
		if not nearest(flag("Wind range")) then return end
		local slot = slotWith("wind_charge")
		if not slot or not slotWith("mace") then return end
		nextWind = now + flag("Wind delay")
		wind = {slot = slot, was = Inv.selected, pitch = Camera.pitch, at = now + 0.15}
		busy = true
		selectSlot(slot)
	end

	local warned = 0
	connect(RunService.Heartbeat, function()
		for _, f in {totemStep, jumpStep, windStep} do
			local ok, err = pcall(f)
			if not ok and os.clock() - warned > 3 then warned = os.clock() warn("[BONA PVP] hvh: " .. tostring(err)) end
		end
	end)
	table.insert(cleanups, function()
		if jumping and Keys then try(Keys.setVirtual, "jump", false) end
		if wind then pcall(windEnd) end
		busy = false
	end)
end

-- ===== potion speed, elytra fly, spear =====
do
	local Keys = module("input", "KeyBindings", function(t) return rawget(t, "setVirtual") ~= nil and rawget(t, "isDown") ~= nil end)
	local Elytra = module("input", "ElytraController", function(t) return rawget(t, "updateMovement") ~= nil and rawget(t, "tryStart") ~= nil end)
	local Spear = module("input", "SpearClient", function(t) return rawget(t, "canAttack") ~= nil and rawget(t, "piercingAttack") ~= nil end)
	local UserInput = game:GetService("UserInputService")
	local function flag(name) return Menu.flags[name] end
	local function shared(folder, name, key)
		local root = game:GetService("ReplicatedStorage"):FindFirstChild("Shared")
		local dir = root and root:FindFirstChild(folder)
		local m = dir and dir:FindFirstChild(name)
		local ok, t = pcall(function() return m and require(m) end)
		return ok and type(t) == "table" and rawget(t, key) ~= nil and t or nil
	end
	local Attributes = shared("combat", "AttributeRegistry", "stackLocal")

	-- hook a game function once per game session; on unload it just passes through again
	local function hook(key, tbl, name, handler)
		local target = tbl and tbl[name]
		if type(target) ~= "function" then return false end
		local env = getgenv()
		local slot = env["__BONA_" .. key]
		if slot and (slot.target == target or slot.wrapper == target) then
			slot.handler = handler
		else
			slot = {target = target, handler = handler}
			env["__BONA_" .. key] = slot
			local function wrapper(...)
				local now = getgenv()["__BONA_" .. key]
				return now.handler(now.original, ...)
			end
			local ok, old = false, nil
			if hookfunction then ok, old = pcall(hookfunction, target, wrapper) end
			if ok and type(old) == "function" then
				slot.original = old
			else
				if setreadonly and table.isfrozen(tbl) then setreadonly(tbl, false) end
				slot.original, slot.wrapper = target, wrapper
				tbl[name] = wrapper
			end
		end
		table.insert(cleanups, function() slot.handler = function(original, ...) return original(...) end end)
		return true
	end

	hook("attr", Attributes, "stackLocal", function(original, id, ...)
		local out = table.pack(original(id, ...))
		if tostring(id):find("movement_speed") then
			if type(out[1]) == "number" then
				out[1] *= speedK()
			end
		end
		return table.unpack(out, 1, out.n)
	end)

	-- the fake potion: tell the game we have speed of the chosen level
	local function potion(...)
		if not flag("Speed hack") then return false end
		for _, v in { ... } do
			if type(v) == "string" and v:lower():gsub("^minecraft:", "") == "speed" then return true end
		end
		return false
	end
	hook("effectLevel", State, "effectLevel", function(original, ...)
		local level = original(...)
		if potion(...) then return math.max(tonumber(level) or 0, flag("Speed potion level")) end
		return level
	end)
	hook("hasEffect", State, "hasEffect", function(original, ...)
		if potion(...) then return true end
		return original(...)
	end)

	-- elytra fly: while gliding, the speed is whatever we look at
	local function flyVelocity()
		local speed = flag("Fly speed")
		if UserInput:IsKeyDown(Enum.KeyCode.LeftShift) then return 0, 0.04, 0 end
		local look = mcLook(Camera.yaw or 0, Camera.pitch or 0)
		local lift = UserInput:IsKeyDown(Enum.KeyCode.Space) and speed * 0.6 or 0
		return look.X * speed, look.Y * speed + lift, look.Z * speed
	end
	hook("elytra", Elytra, "updateMovement", function(original, ...)
		local args = table.pack(...)
		local out = table.pack(original(...))
		if not (flag("Elytra fly") and Camera) then return table.unpack(out, 1, out.n) end
		local vx, vy, vz = flyVelocity()
		for i = 1, args.n do
			local t = args[i]
			if type(t) == "table" and type(rawget(t, "vx")) == "number" then
				t.vx, t.vy, t.vz = vx, vy, vz
				return table.unpack(out, 1, out.n)
			end
		end
		if type(out[1]) == "number" and type(out[2]) == "number" and type(out[3]) == "number" then
			return vx, vy, vz
		end
		if type(out[1]) == "table" and type(out[1].vx) == "number" then
			out[1].vx, out[1].vy, out[1].vz = vx, vy, vz
		end
		return table.unpack(out, 1, out.n)
	end)

	-- open the wings by itself once we fall with an elytra on
	local jumpUntil, nextOpen = nil, 0
	local function openStep()
		local now = os.clock()
		if jumpUntil then
			if now >= jumpUntil then
				jumpUntil = nil
				try(Keys.setVirtual, "jump", false)
			end
			return
		end
		if not (Keys and flag("Elytra fly") and flag("Auto open") and now >= nextOpen) then return end
		if not State or State.gliding or State.dead or State.uiOpen or State.frozen then return end
		local c = lp.Character
		if not (c and tostring(c:GetAttribute("Chest")):find("elytra")) then return end
		local s = moveState()
		if s.onGround == false and (s.vy or 0) < -0.2 then
			jumpUntil, nextOpen = now + 0.1, now + 0.6
			try(Keys.setVirtual, "jump", true)
		end
	end

	-- spear: drop the client's own wait and keep jabbing while the button is held
	local function spearHeld() return flag("Spear no cooldown") and heldId():find("spear") ~= nil end
	hook("canAttack", Spear, "canAttack", function(original, ...)
		if spearHeld() then return true end
		return original(...)
	end)
	hook("attackSpeed", Inv, "attackSpeedOf", function(original, ...)
		local speed = original(...)
		if spearHeld() and type(speed) == "number" then return math.max(speed, 40) end
		return speed
	end)
	local pressing, nextJab = nil, 0
	connect(UserInput.InputBegan, function(input, processed)
		if not processed and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
			pressing = input
		end
	end)
	connect(UserInput.InputEnded, function(input)
		if input == pressing or input.UserInputType == Enum.UserInputType.MouseButton1 then pressing = nil end
	end)
	local function spearStep()
		if not (pressing and spearHeld()) or os.clock() < nextJab then return end
		if State and (State.dead or State.uiOpen or State.frozen) then return end
		nextJab = os.clock() + flag("Jab delay")
		try(Input and Input._swapTest and Input._swapTest.attack)
	end

	local warned = 0
	connect(RunService.Heartbeat, function()
		for _, f in {openStep, spearStep} do
			local ok, err = pcall(f)
			if not ok and os.clock() - warned > 3 then warned = os.clock() warn("[BONA PVP] extra: " .. tostring(err)) end
		end
	end)
	table.insert(cleanups, function()
		if jumpUntil and Keys then try(Keys.setVirtual, "jump", false) end
	end)
end

-- ===== one button hvh config =====
do
	local PRESET = {
		{"Kill aura", true}, {"Hits", "crit first"}, {"Charge", 0.9}, {"Range", 3}, {"Fov", 360}, {"Don't turn camera", true},
		{"Auto sword", true}, {"Auto mace", true}, {"Mace fall", 1.6}, {"Skip friends", true},
		{"Mace silent aim", true}, {"Silent any weapon", false}, {"Silent auto hit", true}, {"Auto hit fall", 1.6},
		{"Silent FOV", 360}, {"Silent range", 3}, {"Only while falling", true},
		{"Priority", "health"}, {"Auto jump crit", true}, {"Shield breaker", true},
		{"Auto totem", true}, {"Totem HP", 20}, {"Auto apple", true}, {"Apple HP", 14}, {"Enchanted first", true}, {"Auto buff", true},
		{"Auto wind charge", true}, {"Wind range", 6}, {"Wind delay", 3}, {"Wind jump", true},
		{"Anti knockback", true}, {"Knockback kept", 0},
		{"Speed hack", true}, {"Speed potion level", 6}, {"Damage speed", true}, {"Damage speed boost", 1.8},
		{"Target strafe", true}, {"Strafe radius", 2.4}, {"Strafe range", 6}, {"Strafe jump", true},
		{"Elytra fly", true}, {"Fly speed", 2}, {"Auto open", true}, {"Spear no cooldown", true}, {"Jab delay", 0.1},
		{"Box", true}, {"Name", true}, {"Health", true}, {"Distance", true}, {"Max distance", 500},
		{"Target HUD", true}, {"Target marker", true}, {"Hit marker", true}, {"Damage numbers", true}, {"Feature list", true},
	}
	Menu.actions.hvhconfig = function()
		for _, entry in PRESET do
			if setters[entry[1]] then setters[entry[1]](entry[2]) else warn("[BONA PVP] config: no setting " .. entry[1]) end
		end
	end
end

-- silent aim configs (Config tab)
do
	local KEYS = {"Mace silent aim", "Silent any weapon", "Silent auto hit", "Auto hit fall", "Silent FOV", "Silent range", "Only while falling", "FOV circle"}
	local FILE = "BONA_silent.json"
	local Http = game:GetService("HttpService")
	local function put(list)
		for name, value in list do
			if setters[name] ~= nil then setters[name](value) end
		end
	end
	local function preset(any, auto, fall, fov, range, falling)
		return function()
			put({["Mace silent aim"] = true, ["Silent any weapon"] = any, ["Silent auto hit"] = auto, ["Auto hit fall"] = fall,
				["Silent FOV"] = fov, ["Silent range"] = range, ["Only while falling"] = falling, ["FOV circle"] = true})
		end
	end
	Menu.actions.silentLegit = preset(false, false, 1.6, 40, 2.8, true)
	Menu.actions.silentSemi = preset(false, true, 1.6, 90, 3, true)
	Menu.actions.silentRage = preset(true, true, 0, 360, 3.4, false)
	Menu.actions.silentSave = function()
		if not writefile then warn("[BONA PVP] no writefile in this executor") return end
		local out = {}
		for _, name in KEYS do out[name] = Menu.flags[name] end
		writefile(FILE, Http:JSONEncode(out))
		print("[BONA PVP] silent config saved to " .. FILE)
	end
	Menu.actions.silentLoad = function()
		local ok, data = pcall(function() return Http:JSONDecode(readfile(FILE)) end)
		if ok and type(data) == "table" then put(data) else warn("[BONA PVP] no saved silent config yet") end
	end
end

-- ===== crosshair, target hud, status =====
local fx = screen("BONA_fx", 42)
local cross = new("Frame", {Size = UDim2.fromOffset(0, 0), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, Visible = false}, fx)
for i = 1, 4 do
	local holder = new("Frame", {Size = UDim2.fromOffset(0, 0), Rotation = (i - 1) * 90, BackgroundTransparency = 1}, cross)
	new("Frame", {Position = UDim2.fromOffset(-1, -14), Size = UDim2.fromOffset(2, 9), BackgroundColor3 = C.acc}, holder)
end
-- target hud: several looks, rebuilt when the style is switched
local hudRoot = new("Frame", {AnchorPoint = Vector2.new(0.5, 0), BackgroundTransparency = 1, Size = UDim2.fromOffset(240, 70), Visible = false}, fx)
local hudStyle, ui, shownModel, lag = nil, {}, nil, 1
local function hpColor(k)
	return Color3.fromRGB(255, 70, 80):Lerp(Color3.fromRGB(90, 230, 130), k)
end
local function plate(w, h, transparency)
	hudRoot.Size = UDim2.fromOffset(w, h)
	return round(new("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.bg, BackgroundTransparency = transparency}, hudRoot), 10)
end
local function bar(parent, pos, size)
	local back = round(new("Frame", {Position = pos, Size = size, BackgroundColor3 = C.field, BorderSizePixel = 0}, parent), 4)
	-- the pale strip shrinks slower than the real one, so a hit is visible
	ui.lag = round(new("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(255, 240, 240), BackgroundTransparency = 0.35, BorderSizePixel = 0}, back), 4)
	ui.fill = round(new("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.acc, BorderSizePixel = 0}, back), 4)
end
local function face(parent, pos, size, radius)
	ui.face = round(new("ImageLabel", {Position = pos, Size = size, BackgroundColor3 = C.field, BorderSizePixel = 0}, parent), radius)
end
local function middle(t)
	t.TextXAlignment = Enum.TextXAlignment.Center
	return t
end
local STYLES = {
	compact = function()
		local p = plate(200, 40, 0.2)
		ui.name = label(p, "", UDim2.new(1, -20, 0, 22), UDim2.fromOffset(10, 2))
		bar(p, UDim2.fromOffset(10, 28), UDim2.fromOffset(180, 5))
	end,
	card = function()
		local p = plate(240, 72, 0.12)
		face(p, UDim2.fromOffset(8, 8), UDim2.fromOffset(56, 56), 8)
		ui.name = label(p, "", UDim2.fromOffset(160, 18), UDim2.fromOffset(74, 8))
		ui.info = label(p, "", UDim2.fromOffset(160, 16), UDim2.fromOffset(74, 30), C.dim)
		bar(p, UDim2.fromOffset(74, 54), UDim2.fromOffset(154, 8))
	end,
	neon = function()
		local p = plate(230, 64, 0.05)
		ui.stroke = new("UIStroke", {Thickness = 2, Color = Color3.new(1, 1, 1)}, p)
		ui.grad = new("UIGradient", {Color = ColorSequence.new(C.acc, Color3.fromRGB(205, 90, 255))}, ui.stroke)
		face(p, UDim2.fromOffset(8, 8), UDim2.fromOffset(48, 48), 24)
		ui.name = label(p, "", UDim2.fromOffset(110, 18), UDim2.fromOffset(64, 10))
		ui.big = label(p, "", UDim2.fromOffset(52, 30), UDim2.fromOffset(170, 8))
		ui.big.TextSize = 24
		bar(p, UDim2.fromOffset(64, 44), UDim2.fromOffset(154, 7))
	end,
	bar = function()
		local p = plate(300, 26, 0.25)
		bar(p, UDim2.fromOffset(4, 4), UDim2.fromOffset(292, 18))
		ui.name = middle(label(p, "", UDim2.fromScale(1, 1), UDim2.new()))
		ui.name.ZIndex, ui.name.TextStrokeTransparency = 3, 0.3
	end,
	hearts = function()
		local p = plate(220, 58, 0.2)
		ui.name = middle(label(p, "", UDim2.new(1, 0, 0, 18), UDim2.fromOffset(0, 5)))
		ui.hearts = middle(label(p, "", UDim2.new(1, 0, 0, 22), UDim2.fromOffset(0, 27), Color3.fromRGB(255, 70, 90)))
		ui.hearts.TextSize = 17
	end,
}
local function targetHud(target, dt)
	local style = Menu.flags["HUD style"]
	if style ~= hudStyle then
		for _, x in hudRoot:GetChildren() do x:Destroy() end
		hudStyle, ui, shownModel = style, {}, nil
		STYLES[style]()
	end
	hudRoot.Position = UDim2.fromScale(Menu.flags["HUD X"] / 100, Menu.flags["HUD Y"] / 100)
	local max = math.max(target.hum.MaxHealth or 20, 1)
	local hp = target.hum.Health
	local k = math.clamp(hp / max, 0, 1)
	local distance = (target.center - eyePosition()).Magnitude
	if shownModel ~= target.model then
		shownModel, lag = target.model, k
		if ui.face then
			ui.face.Image = target.player and string.format("rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150", target.player.UserId) or ""
		end
	end
	lag = lag > k and math.max(k, lag - (dt or 0.016) * 0.6) or k
	if ui.fill then
		ui.fill.Size = UDim2.fromScale(k, 1)
		ui.lag.Size = UDim2.fromScale(lag, 1)
		ui.fill.BackgroundColor3 = style == "compact" and C.acc or hpColor(k)
	end
	if style == "card" then
		ui.name.Text = target.name
		ui.info.Text = string.format("%.1f hp  |  %.1f blocks", hp, distance)
	elseif style == "neon" then
		ui.name.Text, ui.big.Text = target.name, string.format("%.0f", hp)
		ui.big.TextColor3 = hpColor(k)
		ui.grad.Rotation = (os.clock() * 90) % 360
	elseif style == "hearts" then
		ui.name.Text = string.format("%s  [%.1f]", target.name, distance)
		local full = math.clamp(math.ceil(k * 10), 0, 10)
		ui.hearts.Text = string.rep("♥", full) .. string.rep("♡", 10 - full)
	else
		ui.name.Text = string.format("%s   %.0f hp", target.name, hp)
	end
end
local status = label(win, "", UDim2.fromOffset(620, 16), UDim2.fromOffset(12, 402), C.dim)
status.TextSize, status.TextStrokeTransparency = 12, 0.3

connect(RunService.Heartbeat, function()
	local ok, err = pcall(step)
	if not ok and os.clock() - lastWarn > 3 then lastWarn = os.clock() warn("[BONA PVP] " .. tostring(err)) end
end)
connect(RunService.RenderStepped, function(dt)
	cross.Visible = Menu.flags["Crosshair"] == true
	cross.Rotation = Menu.flags["Spin crosshair"] and (os.clock() * 120) % 360 or 0
	local target = Menu.flags["Target HUD"] and nearest(8)
	hudRoot.Visible = target and true or false
	if target then targetHud(target, dt) end
	if win.Visible then
		status.Text = #missing > 0 and ("NOT FOUND: " .. table.concat(missing, ", "))
			or string.format("aim %s | %s | hits %d/%d | %s | charge %.2f | fall %.1f | crit %s", aimChecked, method,
				stats.reset, stats.sent, stats.last, strength(), fallDistance(), canCrit() and "yes" or "no")
	end
end)
if #missing > 0 then warn("[BONA PVP] game modules not found: " .. table.concat(missing, ", ")) end

connect(RunService.RenderStepped, function()
	local camera = workspace.CurrentCamera
	if not camera then return end
	for _, plr in Players:GetPlayers() do
		if plr ~= lp then
			local ok, err = pcall(update, plr, camera)
			if not ok and os.clock() - lastWarn > 3 then
				lastWarn = os.clock()
				warn("[BONA PVP] esp: " .. tostring(err))
			end
		end
	end

	wm.Visible = Menu.flags["Menu watermark"] == true
	if win.Visible then
		local ok, err = pcall(updatePreview)
		if not ok and os.clock() - lastWarn > 3 then lastWarn = os.clock() warn("[BONA PVP] preview: " .. tostring(err)) end
	end
	nameShine.Offset = Vector2.new((os.clock() * 0.7) % 2 - 1, 0)
	wmShine.Rotation = (os.clock() * 60) % 360
	frames += 1
	local now = os.clock()
	if now - last >= 0.5 then
		wmFps.Text = string.format('<font color="#af5aff">%d</font> fps', math.floor(frames / (now - last) + 0.5))
		local ok, ping = pcall(function() return Stats.Network.ServerStatsItem["Data Ping"]:GetValue() end)
		wmPing.Text = string.format('<font color="#af5aff">%d</font> ms', ok and math.floor(ping) or 0)
		wmTime.Text = os.date("%H:%M")
		frames, last = 0, now
	end
end)

getgenv().BonaPvpUnload = function()
	for _, f in cleanups do pcall(f) end
	for _, c in conns do c:Disconnect() end
	for plr in espItems do drop(plr) end
	espGui:Destroy()
	wmGui:Destroy()
	fx:Destroy()
	gui:Destroy()
end

return Menu
