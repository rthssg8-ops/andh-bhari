-- AssetIdExtractor.lua
-- Universal Roblox Asset ID Extractor with Polished Responsive Panel
-- Compatible with PC & Mobile Executors + Roblox Studio.
-- Features: Point/Tap & Touch extraction, Adornee BillboardGui & live Image Animation capture,
-- live image/sprite thumbnails, category filters, search, Copy ID/URI/All/Lua, and smooth Tween UI.

;(function()
	if not game:IsLoaded() then
		pcall(function()
			game.Loaded:Wait()
		end)
	end

	local _rawCloneref = (typeof(cloneref) == "function" and cloneref) or nil
	local function cloneref(obj)
		if _rawCloneref then
			local ok, res = pcall(_rawCloneref, obj)
			if ok and typeof(res) == "Instance" then
				return res
			end
		end
		return obj
	end

	local Players = cloneref(game:GetService("Players"))
	local RunService = cloneref(game:GetService("RunService"))
	local UserInputService = cloneref(game:GetService("UserInputService"))
	local TweenService = cloneref(game:GetService("TweenService"))
	local CoreGui = cloneref(game:GetService("CoreGui"))

	local waitFn = (task and task.wait) or wait
	local delayFn = (task and task.delay) or delay
	local clockFn = (os and os.clock) or tick

	local LocalPlayer = Players.LocalPlayer
	while not LocalPlayer do
		waitFn()
		LocalPlayer = Players.LocalPlayer
	end

	-- ========================================================================
	-- Theme & Utilities
	-- ========================================================================
	local Theme = {
		Bg = Color3.fromRGB(13, 16, 23),
		Surface = Color3.fromRGB(20, 24, 34),
		Card = Color3.fromRGB(25, 30, 42),
		CardHover = Color3.fromRGB(31, 38, 54),
		Input = Color3.fromRGB(15, 18, 26),
		Stroke = Color3.fromRGB(45, 54, 74),
		Accent = Color3.fromRGB(56, 178, 248),
		AccentDark = Color3.fromRGB(28, 96, 148),
		Purple = Color3.fromRGB(139, 92, 246),
		Green = Color3.fromRGB(52, 211, 153),
		Danger = Color3.fromRGB(220, 72, 86),
		Text = Color3.fromRGB(238, 243, 252),
		SubText = Color3.fromRGB(148, 163, 188),
		Muted = Color3.fromRGB(96, 110, 136),
	}

	local CATEGORY_COLORS = {
		Mesh = Color3.fromRGB(52, 128, 224),
		Texture = Color3.fromRGB(38, 160, 138),
		Decal = Color3.fromRGB(186, 122, 46),
		PBR = Color3.fromRGB(122, 92, 206),
		Material = Color3.fromRGB(122, 92, 206),
		Shirt = Color3.fromRGB(196, 82, 138),
		Pants = Color3.fromRGB(196, 82, 138),
		["T-Shirt"] = Color3.fromRGB(196, 82, 138),
		Sound = Color3.fromRGB(210, 104, 58),
		Anim = Color3.fromRGB(156, 78, 214),
		VFX = Color3.fromRGB(56, 164, 210),
		Image = Color3.fromRGB(68, 162, 110),
		Sprite = Color3.fromRGB(218, 96, 172),
		ImgAnim = Color3.fromRGB(232, 132, 54),
		Sky = Color3.fromRGB(72, 116, 192),
		Video = Color3.fromRGB(190, 68, 96),
	}

	local IMAGE_PREVIEW_CATS = {
		Image = true,
		Sprite = true,
		ImgAnim = true,
		Decal = true,
		Texture = true,
		VFX = true,
		Shirt = true,
		Pants = true,
		["T-Shirt"] = true,
		Sky = true,
	}

	local FILTER_GROUPS = {
		All = nil,
		Images = { Image = true, Sprite = true, ImgAnim = true, Decal = true, Texture = true, VFX = true, Sky = true },
		Anims = { Anim = true, ImgAnim = true, Sprite = true },
		Meshes = { Mesh = true, PBR = true, Material = true },
		Audio = { Sound = true, Video = true },
		Clothes = { Shirt = true, Pants = true, ["T-Shirt"] = true },
	}

	local Util = {}

	function Util.safeClear(t)
		if table and table.clear then
			table.clear(t)
		else
			for k in pairs(t) do
				t[k] = nil
			end
		end
	end

	function Util.tween(obj, duration, props)
		local ok, tw = pcall(function()
			local t = TweenService:Create(obj, TweenInfo.new(duration, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), props)
			t:Play()
			return t
		end)
		return ok and tw or nil
	end

	function Util.corner(parent, radius)
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, radius or 8)
		c.Parent = parent
		return c
	end

	function Util.stroke(parent, color, thickness, transparency)
		local s = Instance.new("UIStroke")
		s.Color = color or Theme.Stroke
		s.Thickness = thickness or 1
		s.Transparency = transparency or 0
		pcall(function() s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border end)
		s.Parent = parent
		return s
	end

	function Util.getEnv()
		local ok, env = pcall(function()
			return (typeof(getgenv) == "function" and getgenv()) or nil
		end)
		return (ok and type(env) == "table") and env or nil
	end

	function Util.copyToClipboard(text)
		local env = Util.getEnv()
		local function tryCopy(fn)
			if typeof(fn) == "function" then
				local ok = pcall(fn, tostring(text))
				if ok then
					return true
				end
			end
			return false
		end
		if tryCopy(setclipboard) or tryCopy(toclipboard) or tryCopy(set_clipboard) or tryCopy(writeclipboard) then
			return true
		end
		if env and (tryCopy(env.setclipboard) or tryCopy(env.toclipboard) or tryCopy(env.set_clipboard) or tryCopy(env.writeclipboard)) then
			return true
		end
		if Clipboard and tryCopy(Clipboard.set) then return true end
		if env and env.Clipboard and tryCopy(env.Clipboard.set) then return true end
		if syn and tryCopy(syn.write_clipboard) then return true end
		if env and env.syn and tryCopy(env.syn.write_clipboard) then return true end
		return false
	end

	function Util.getGuiContainers()
		local containers = {}
		local seen = {}
		local function push(inst)
			if inst and typeof(inst) == "Instance" and not seen[inst] then
				seen[inst] = true
				table.insert(containers, inst)
			end
		end

		local env = Util.getEnv()
		local function tryGetter(getter)
			if typeof(getter) == "function" then
				local ok, res = pcall(getter)
				if ok and typeof(res) == "Instance" then
					push(res)
				end
			end
		end
		tryGetter(gethui)
		tryGetter(get_hidden_gui)
		if env then
			tryGetter(env.gethui)
			tryGetter(env.get_hidden_gui)
		end

		push(CoreGui)

		local okPg, pg = pcall(function()
			return LocalPlayer:FindFirstChildOfClass("PlayerGui") or LocalPlayer:WaitForChild("PlayerGui", 5)
		end)
		if okPg and pg then
			push(pg)
		end

		return containers
	end

	function Util.parseAssetId(raw)
		if raw == nil then
			return nil, nil
		end
		local str = tostring(raw):gsub("^%s+", ""):gsub("%s+$", "")
		if str == "" or str == "0" then
			return nil, nil
		end
		local id = str:match("rbxassetid://(%d+)")
			or str:match("[?&]id=(%d+)")
			or str:match("asset/(%d+)")
			or str:match("^(%d+)$")
		if not id or id == "0" then
			return nil, nil
		end
		return id, "rbxassetid://" .. id
	end

	-- Remove existing instance if re-executed
	local GUI_NAME = "AssetIdExtractor_UI"
	for _, container in ipairs(Util.getGuiContainers()) do
		pcall(function()
			local old = container:FindFirstChild(GUI_NAME)
			if old then
				old:Destroy()
			end
		end)
	end

	local function mountScreenGui(gui)
		local env = Util.getEnv()
		local protectFn = (syn and syn.protect_gui)
			or (env and env.syn and env.syn.protect_gui)
			or protectgui
			or (env and env.protectgui)
		if typeof(protectFn) == "function" then
			pcall(protectFn, gui)
		end
		gui.Enabled = true
		for _, container in ipairs(Util.getGuiContainers()) do
			local ok = pcall(function()
				gui.Parent = container
			end)
			if ok and gui.Parent ~= nil then
				return gui.Parent
			end
		end
		local pg = LocalPlayer:WaitForChild("PlayerGui")
		gui.Parent = pg
		return pg
	end

	-- ========================================================================
	-- State & Connection Management
	-- ========================================================================
	local State = {
		PointEnabled = true,
		TouchEnabled = true,
		ScanModel = true,
		KeepHistory = false,
		Minimized = false,
		Running = true,
		ActiveFilter = "All",
		SearchQuery = "",
		CurrentTarget = nil,
		TouchCooldowns = {},
		ExtractedList = {}, -- { entry, rowFrame }
		ExtractedSet = {},
		ToastToken = 0,
	}

	local Connections = {}
	local TouchConnections = {}
	local WatchConnections = {}

	local function trackConn(conn)
		if conn then
			table.insert(Connections, conn)
		end
		return conn
	end

	local function clearConnList(list)
		for _, conn in ipairs(list) do
			pcall(function()
				if conn and conn.Connected then
					conn:Disconnect()
				end
			end)
		end
		Util.safeClear(list)
	end

	local CLASS_ASSET_PROPS = {
		MeshPart = { { "MeshId", "Mesh" }, { "TextureID", "Texture" } },
		SpecialMesh = { { "MeshId", "Mesh" }, { "TextureId", "Texture" } },
		FileMesh = { { "MeshId", "Mesh" }, { "TextureId", "Texture" } },
		CharacterMesh = {
			{ "MeshId", "Mesh" },
			{ "BaseTextureId", "Texture" },
			{ "OverlayTextureId", "Texture" },
		},
		Decal = { { "Texture", "Decal" } },
		Texture = { { "Texture", "Texture" } },
		SurfaceAppearance = {
			{ "ColorMap", "PBR" },
			{ "MetalnessMap", "PBR" },
			{ "NormalMap", "PBR" },
			{ "RoughnessMap", "PBR" },
		},
		MaterialVariant = {
			{ "ColorMap", "Material" },
			{ "MetalnessMap", "Material" },
			{ "NormalMap", "Material" },
			{ "RoughnessMap", "Material" },
		},
		Shirt = { { "ShirtTemplate", "Shirt" } },
		Pants = { { "PantsTemplate", "Pants" } },
		ShirtGraphic = { { "Graphic", "T-Shirt" } },
		Sound = { { "SoundId", "Sound" } },
		Animation = { { "AnimationId", "Anim" } },
		ParticleEmitter = { { "Texture", "VFX" } },
		Beam = { { "Texture", "VFX" } },
		Trail = { { "Texture", "VFX" } },
		ImageLabel = { { "Image", "Image" } },
		ImageButton = { { "Image", "Image" } },
		VideoFrame = { { "Video", "Video" } },
		WrapLayer = { { "CageMeshId", "Mesh" }, { "ReferenceMeshId", "Mesh" } },
		WrapTarget = { { "CageMeshId", "Mesh" } },
		Sky = {
			{ "SkyboxBk", "Sky" },
			{ "SkyboxDn", "Sky" },
			{ "SkyboxFt", "Sky" },
			{ "SkyboxLf", "Sky" },
			{ "SkyboxRt", "Sky" },
			{ "SkyboxUp", "Sky" },
			{ "SunTextureId", "Sky" },
			{ "MoonTextureId", "Sky" },
		},
	}

	local function resolveTargetRoot(part)
		if not part or not part.Parent then
			return part
		end
		if not State.ScanModel then
			return part
		end
		local current = part
		local best = part
		while current and current ~= workspace and current ~= game do
			if current:IsA("Model") or current:IsA("Accessory") or current:IsA("Tool") then
				best = current
				if current:FindFirstChildOfClass("Humanoid") then
					return current
				end
			end
			current = current.Parent
		end
		return best
	end

	local function findAdorneeGuisForRoot(root)
		local matched = {}
		for _, container in ipairs(Util.getGuiContainers()) do
			local ok, descendants = pcall(function()
				return container:GetDescendants()
			end)
			if ok and type(descendants) == "table" then
				for _, inst in ipairs(descendants) do
					if (inst:IsA("BillboardGui") or inst:IsA("SurfaceGui")) and inst.Name ~= GUI_NAME then
						local okAd, adornee = pcall(function()
							return inst.Adornee
						end)
						if okAd and adornee and (adornee == root or adornee:IsDescendantOf(root)) then
							table.insert(matched, inst)
						end
					end
				end
			end
		end
		return matched
	end

	-- ========================================================================
	-- Polished Panel UI Construction
	-- ========================================================================
	local UI = {}

	local ScreenGui = Instance.new("ScreenGui")
	ScreenGui.Name = GUI_NAME
	ScreenGui.ResetOnSpawn = false
	ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	ScreenGui.DisplayOrder = 999
	mountScreenGui(ScreenGui)
	UI.ScreenGui = ScreenGui

	local HoverBox = Instance.new("SelectionBox")
	HoverBox.Name = "AssetExtractor_HoverBox"
	HoverBox.Color3 = Theme.Accent
	HoverBox.SurfaceColor3 = Theme.Accent
	HoverBox.SurfaceTransparency = 0.86
	HoverBox.LineThickness = 0.035
	HoverBox.Adornee = nil
	local okHb = pcall(function()
		HoverBox.Parent = LocalPlayer:FindFirstChildOfClass("PlayerGui") or CoreGui
	end)
	if not okHb then
		HoverBox.Parent = ScreenGui
	end
	UI.HoverBox = HoverBox

	local cam = workspace.CurrentCamera
	local vp = (cam and cam.ViewportSize) or Vector2.new(1280, 720)
	local panelW = math.clamp(math.floor(vp.X * 0.44), 320, 440)
	local panelH = math.clamp(math.floor(vp.Y * 0.78), 310, 500)

	-- Floating Dock Pill (shown when minimized)
	local DockPill = Instance.new("TextButton")
	DockPill.Name = "DockPill"
	DockPill.Size = UDim2.fromOffset(132, 36)
	DockPill.Position = UDim2.new(1, -148, 0.5, -18)
	DockPill.BackgroundColor3 = Theme.Surface
	DockPill.BorderSizePixel = 0
	DockPill.AutoButtonColor = false
	DockPill.Font = Enum.Font.GothamBold
	DockPill.Text = "  Asset Extractor"
	DockPill.TextColor3 = Theme.Text
	DockPill.TextSize = 12
	DockPill.Visible = false
	DockPill.Parent = ScreenGui
	Util.corner(DockPill, 18)
	Util.stroke(DockPill, Theme.Accent, 1.5, 0.25)

	local dockDot = Instance.new("Frame")
	dockDot.Size = UDim2.fromOffset(8, 8)
	dockDot.Position = UDim2.new(0, 12, 0.5, -4)
	dockDot.BackgroundColor3 = Theme.Accent
	dockDot.BorderSizePixel = 0
	dockDot.Parent = DockPill
	Util.corner(dockDot, 4)

	-- Main Panel Frame
	local MainFrame = Instance.new("Frame")
	MainFrame.Name = "MainFrame"
	MainFrame.Size = UDim2.fromOffset(panelW, panelH)
	MainFrame.Position = UDim2.new(0.5, -math.floor(panelW / 2), 0.5, -math.floor(panelH / 2))
	MainFrame.BackgroundColor3 = Theme.Bg
	MainFrame.BackgroundTransparency = 0.04
	MainFrame.BorderSizePixel = 0
	MainFrame.ClipsDescendants = true
	MainFrame.Parent = ScreenGui
	Util.corner(MainFrame, 12)
	Util.stroke(MainFrame, Theme.Stroke, 1.2, 0.1)
	UI.MainFrame = MainFrame

	-- Header Bar
	local Header = Instance.new("Frame")
	Header.Name = "Header"
	Header.Size = UDim2.new(1, 0, 0, 40)
	Header.BackgroundColor3 = Theme.Surface
	Header.BorderSizePixel = 0
	Header.Parent = MainFrame

	local accentBar = Instance.new("Frame")
	accentBar.Size = UDim2.new(1, 0, 0, 2)
	accentBar.Position = UDim2.new(0, 0, 1, -2)
	accentBar.BackgroundColor3 = Theme.Accent
	accentBar.BackgroundTransparency = 0.55
	accentBar.BorderSizePixel = 0
	accentBar.Parent = Header

	local logoBadge = Instance.new("Frame")
	logoBadge.Size = UDim2.fromOffset(22, 22)
	logoBadge.Position = UDim2.new(0, 10, 0.5, -11)
	logoBadge.BackgroundColor3 = Theme.AccentDark
	logoBadge.BorderSizePixel = 0
	logoBadge.Parent = Header
	Util.corner(logoBadge, 6)
	Util.stroke(logoBadge, Theme.Accent, 1, 0.35)

	local logoText = Instance.new("TextLabel")
	logoText.Size = UDim2.fromScale(1, 1)
	logoText.BackgroundTransparency = 1
	logoText.Font = Enum.Font.GothamBlack
	logoText.Text = "ID"
	logoText.TextColor3 = Theme.Text
	logoText.TextSize = 10
	logoText.Parent = logoBadge

	local titleLabel = Instance.new("TextLabel")
	titleLabel.Size = UDim2.new(1, -120, 1, 0)
	titleLabel.Position = UDim2.fromOffset(40, 0)
	titleLabel.BackgroundTransparency = 1
	titleLabel.Font = Enum.Font.GothamBold
	titleLabel.Text = "Asset ID Extractor"
	titleLabel.TextColor3 = Theme.Text
	titleLabel.TextSize = 14
	titleLabel.TextXAlignment = Enum.TextXAlignment.Left
	titleLabel.Parent = Header

	local function makeHeaderBtn(text, offsetX, bgColor, hoverColor)
		local btn = Instance.new("TextButton")
		btn.Size = UDim2.fromOffset(28, 24)
		btn.Position = UDim2.new(1, offsetX, 0.5, -12)
		btn.BackgroundColor3 = bgColor
		btn.BorderSizePixel = 0
		btn.AutoButtonColor = false
		btn.Font = Enum.Font.GothamBold
		btn.Text = text
		btn.TextColor3 = Theme.Text
		btn.TextSize = 12
		btn.Parent = Header
		Util.corner(btn, 6)
		btn.MouseEnter:Connect(function()
			Util.tween(btn, 0.14, { BackgroundColor3 = hoverColor })
		end)
		btn.MouseLeave:Connect(function()
			Util.tween(btn, 0.14, { BackgroundColor3 = bgColor })
		end)
		return btn
	end

	local MinBtn = makeHeaderBtn("-", -66, Theme.Card, Theme.CardHover)
	local CloseBtn = makeHeaderBtn("X", -34, Color3.fromRGB(150, 44, 56), Theme.Danger)

	-- Mode Toggles Row
	local ModesRow = Instance.new("Frame")
	ModesRow.Size = UDim2.new(1, -16, 0, 28)
	ModesRow.Position = UDim2.fromOffset(8, 48)
	ModesRow.BackgroundTransparency = 1
	ModesRow.Parent = MainFrame

	local function makeTogglePill(label, posScale, initialOn, onToggle)
		local btn = Instance.new("TextButton")
		btn.Size = UDim2.new(0.25, -4, 1, 0)
		btn.Position = UDim2.new(posScale, 2, 0, 0)
		btn.BorderSizePixel = 0
		btn.AutoButtonColor = false
		btn.Font = Enum.Font.GothamMedium
		btn.TextSize = 11
		btn.Parent = ModesRow
		Util.corner(btn, 7)
		local st = Util.stroke(btn, Theme.Stroke, 1, 0.2)

		local isOn = initialOn
		local function paint(animate)
			local bg = isOn and Theme.AccentDark or Theme.Surface
			local sc = isOn and Theme.Accent or Theme.Stroke
			local tc = isOn and Theme.Text or Theme.SubText
			btn.Text = (isOn and "● " or "○ ") .. label
			if animate then
				Util.tween(btn, 0.16, { BackgroundColor3 = bg, TextColor3 = tc })
				Util.tween(st, 0.16, { Color = sc })
			else
				btn.BackgroundColor3 = bg
				btn.TextColor3 = tc
				st.Color = sc
			end
		end
		paint(false)

		btn.MouseButton1Click:Connect(function()
			isOn = not isOn
			paint(true)
			onToggle(isOn)
		end)
		return btn
	end

	makeTogglePill("Point", 0.00, State.PointEnabled, function(on)
		State.PointEnabled = on
		if not on then
			HoverBox.Adornee = nil
		end
	end)
	makeTogglePill("Touch", 0.25, State.TouchEnabled, function(on)
		State.TouchEnabled = on
	end)
	makeTogglePill("Model", 0.50, State.ScanModel, function(on)
		State.ScanModel = on
	end)
	makeTogglePill("Keep", 0.75, State.KeepHistory, function(on)
		State.KeepHistory = on
	end)

	-- Target Banner
	local TargetCard = Instance.new("Frame")
	TargetCard.Size = UDim2.new(1, -16, 0, 40)
	TargetCard.Position = UDim2.fromOffset(8, 82)
	TargetCard.BackgroundColor3 = Theme.Surface
	TargetCard.BorderSizePixel = 0
	TargetCard.Parent = MainFrame
	Util.corner(TargetCard, 8)
	Util.stroke(TargetCard, Theme.Stroke, 1, 0.4)

	local TargetLabel = Instance.new("TextLabel")
	TargetLabel.Size = UDim2.new(1, -16, 0, 18)
	TargetLabel.Position = UDim2.fromOffset(8, 3)
	TargetLabel.BackgroundTransparency = 1
	TargetLabel.Font = Enum.Font.GothamMedium
	TargetLabel.Text = "Ready — Point/tap, touch, or Scan Tags"
	TargetLabel.TextColor3 = Theme.Text
	TargetLabel.TextSize = 11
	TargetLabel.TextXAlignment = Enum.TextXAlignment.Left
	TargetLabel.TextTruncate = Enum.TextTruncate.AtEnd
	TargetLabel.Parent = TargetCard

	local StatusLabel = Instance.new("TextLabel")
	StatusLabel.Size = UDim2.new(1, -16, 0, 15)
	StatusLabel.Position = UDim2.fromOffset(8, 21)
	StatusLabel.BackgroundTransparency = 1
	StatusLabel.Font = Enum.Font.Gotham
	StatusLabel.Text = "0 Asset IDs captured"
	StatusLabel.TextColor3 = Theme.SubText
	StatusLabel.TextSize = 10
	StatusLabel.TextXAlignment = Enum.TextXAlignment.Left
	StatusLabel.TextTruncate = Enum.TextTruncate.AtEnd
	StatusLabel.Parent = TargetCard

	-- Search Box + Category Filter Pills
	local SearchBox = Instance.new("TextBox")
	SearchBox.Size = UDim2.new(1, -16, 0, 26)
	SearchBox.Position = UDim2.fromOffset(8, 128)
	SearchBox.BackgroundColor3 = Theme.Input
	SearchBox.BorderSizePixel = 0
	SearchBox.ClearTextOnFocus = false
	SearchBox.Font = Enum.Font.Gotham
	SearchBox.PlaceholderText = "Search by name, ID, or property..."
	SearchBox.PlaceholderColor3 = Theme.Muted
	SearchBox.Text = ""
	SearchBox.TextColor3 = Theme.Text
	SearchBox.TextSize = 11
	SearchBox.TextXAlignment = Enum.TextXAlignment.Left
	SearchBox.Parent = MainFrame
	Util.corner(SearchBox, 7)
	Util.stroke(SearchBox, Theme.Stroke, 1, 0.35)
	local searchPad = Instance.new("UIPadding")
	searchPad.PaddingLeft = UDim.new(0, 8)
	searchPad.PaddingRight = UDim.new(0, 8)
	searchPad.Parent = SearchBox

	local FilterRow = Instance.new("ScrollingFrame")
	FilterRow.Size = UDim2.new(1, -16, 0, 24)
	FilterRow.Position = UDim2.fromOffset(8, 160)
	FilterRow.BackgroundTransparency = 1
	FilterRow.BorderSizePixel = 0
	FilterRow.ScrollBarThickness = 0
	FilterRow.CanvasSize = UDim2.fromOffset(0, 0)
	FilterRow.AutomaticCanvasSize = Enum.AutomaticSize.X
	FilterRow.ScrollingDirection = Enum.ScrollingDirection.X
	FilterRow.Parent = MainFrame

	local filterLayout = Instance.new("UIListLayout")
	filterLayout.FillDirection = Enum.FillDirection.Horizontal
	filterLayout.Padding = UDim.new(0, 5)
	filterLayout.SortOrder = Enum.SortOrder.LayoutOrder
	filterLayout.Parent = FilterRow

	local filterButtons = {}
	local function applyFilters()
		local group = FILTER_GROUPS[State.ActiveFilter]
		local q = State.SearchQuery:lower()
		local shown = 0
		for _, item in ipairs(State.ExtractedList) do
			local e = item.entry
			local catOk = (group == nil) or (group[e.Category] == true)
			local searchOk = (q == "")
				or e.Id:lower():find(q, 1, true)
				or e.InstanceName:lower():find(q, 1, true)
				or e.Property:lower():find(q, 1, true)
				or e.Category:lower():find(q, 1, true)
			local visible = catOk and (searchOk ~= nil and searchOk ~= false)
			if item.row and item.row.Parent then
				item.row.Visible = visible
			end
			if visible then
				shown = shown + 1
			end
		end
		if #State.ExtractedList > 0 then
			StatusLabel.Text = string.format("Showing %d of %d captured IDs", shown, #State.ExtractedList)
		end
	end

	for _, tabName in ipairs({ "All", "Images", "Anims", "Meshes", "Audio", "Clothes" }) do
		local btn = Instance.new("TextButton")
		btn.Size = UDim2.fromOffset(58, 22)
		btn.BackgroundColor3 = (tabName == "All") and Theme.AccentDark or Theme.Surface
		btn.BorderSizePixel = 0
		btn.AutoButtonColor = false
		btn.Font = Enum.Font.GothamMedium
		btn.Text = tabName
		btn.TextColor3 = (tabName == "All") and Theme.Text or Theme.SubText
		btn.TextSize = 10
		btn.Parent = FilterRow
		Util.corner(btn, 6)
		local st = Util.stroke(btn, (tabName == "All") and Theme.Accent or Theme.Stroke, 1, 0.3)
		filterButtons[tabName] = { btn = btn, stroke = st }

		btn.MouseButton1Click:Connect(function()
			State.ActiveFilter = tabName
			for name, pair in pairs(filterButtons) do
				local active = (name == tabName)
				Util.tween(pair.btn, 0.14, {
					BackgroundColor3 = active and Theme.AccentDark or Theme.Surface,
					TextColor3 = active and Theme.Text or Theme.SubText,
				})
				Util.tween(pair.stroke, 0.14, { Color = active and Theme.Accent or Theme.Stroke })
			end
			applyFilters()
		end)
	end

	SearchBox:GetPropertyChangedSignal("Text"):Connect(function()
		State.SearchQuery = SearchBox.Text or ""
		applyFilters()
	end)

	-- Results List
	local ResultsScroll = Instance.new("ScrollingFrame")
	ResultsScroll.Size = UDim2.new(1, -16, 1, -234)
	ResultsScroll.Position = UDim2.fromOffset(8, 190)
	ResultsScroll.BackgroundColor3 = Theme.Input
	ResultsScroll.BorderSizePixel = 0
	ResultsScroll.ScrollBarThickness = 4
	ResultsScroll.ScrollBarImageColor3 = Theme.Accent
	ResultsScroll.CanvasSize = UDim2.fromOffset(0, 0)
	ResultsScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	ResultsScroll.Parent = MainFrame
	Util.corner(ResultsScroll, 8)
	Util.stroke(ResultsScroll, Theme.Stroke, 1, 0.45)

	local listPad = Instance.new("UIPadding")
	listPad.PaddingTop = UDim.new(0, 6)
	listPad.PaddingBottom = UDim.new(0, 6)
	listPad.PaddingLeft = UDim.new(0, 6)
	listPad.PaddingRight = UDim.new(0, 6)
	listPad.Parent = ResultsScroll

	local resultsLayout = Instance.new("UIListLayout")
	resultsLayout.Padding = UDim.new(0, 6)
	resultsLayout.SortOrder = Enum.SortOrder.LayoutOrder
	resultsLayout.Parent = ResultsScroll

	local EmptyHint = Instance.new("TextLabel")
	EmptyHint.Size = UDim2.new(1, 0, 0, 54)
	EmptyHint.BackgroundTransparency = 1
	EmptyHint.Font = Enum.Font.Gotham
	EmptyHint.Text = "Point & click any object, walk into it,\nor tap Scan Tags for overhead nametags."
	EmptyHint.TextColor3 = Theme.Muted
	EmptyHint.TextSize = 11
	EmptyHint.TextWrapped = true
	EmptyHint.Parent = ResultsScroll

	-- Toast Banner (floating confirmation pill inside panel)
	local Toast = Instance.new("TextLabel")
	Toast.Size = UDim2.new(1, -32, 0, 26)
	Toast.Position = UDim2.new(0, 16, 1, -70)
	Toast.BackgroundColor3 = Color3.fromRGB(20, 52, 74)
	Toast.BackgroundTransparency = 1
	Toast.TextTransparency = 1
	Toast.BorderSizePixel = 0
	Toast.Font = Enum.Font.GothamMedium
	Toast.Text = ""
	Toast.TextColor3 = Theme.Text
	Toast.TextSize = 11
	Toast.ZIndex = 20
	Toast.Visible = false
	Toast.Parent = MainFrame
	Util.corner(Toast, 7)
	Util.stroke(Toast, Theme.Accent, 1, 0.25)

	local function showToast(msg)
		State.ToastToken = State.ToastToken + 1
		local myToken = State.ToastToken
		Toast.Text = msg
		Toast.Visible = true
		Util.tween(Toast, 0.16, { BackgroundTransparency = 0.08, TextTransparency = 0 })
		delayFn(1.9, function()
			if State.ToastToken == myToken and Toast.Parent then
				Util.tween(Toast, 0.25, { BackgroundTransparency = 1, TextTransparency = 1 })
				delayFn(0.26, function()
					if State.ToastToken == myToken and Toast.Parent then
						Toast.Visible = false
					end
				end)
			end
		end)
	end

	-- Bottom Action Bar
	local BottomBar = Instance.new("Frame")
	BottomBar.Size = UDim2.new(1, -16, 0, 30)
	BottomBar.Position = UDim2.new(0, 8, 1, -38)
	BottomBar.BackgroundTransparency = 1
	BottomBar.Parent = MainFrame

	local function makeActionBtn(text, posScale, sizeScale, bgColor, onClick)
		local btn = Instance.new("TextButton")
		btn.Size = UDim2.new(sizeScale, -4, 1, 0)
		btn.Position = UDim2.new(posScale, 2, 0, 0)
		btn.BackgroundColor3 = bgColor
		btn.BorderSizePixel = 0
		btn.AutoButtonColor = false
		btn.Font = Enum.Font.GothamMedium
		btn.Text = text
		btn.TextColor3 = Theme.Text
		btn.TextSize = 11
		btn.Parent = BottomBar
		Util.corner(btn, 7)
		btn.MouseEnter:Connect(function()
			Util.tween(btn, 0.12, { BackgroundTransparency = 0.15 })
		end)
		btn.MouseLeave:Connect(function()
			Util.tween(btn, 0.12, { BackgroundTransparency = 0 })
		end)
		btn.MouseButton1Click:Connect(onClick)
		return btn
	end

	local function clearResultsUI()
		clearConnList(WatchConnections)
		for _, item in ipairs(State.ExtractedList) do
			if item.row and item.row.Parent then
				item.row:Destroy()
			end
		end
		Util.safeClear(State.ExtractedList)
		Util.safeClear(State.ExtractedSet)
		EmptyHint.Visible = true
		StatusLabel.Text = "0 Asset IDs captured"
	end

	local function addEntryRow(entry)
		EmptyHint.Visible = false
		local hasPreview = IMAGE_PREVIEW_CATS[entry.Category] == true
		local leftOffset = hasPreview and 48 or 8

		local row = Instance.new("Frame")
		row.Size = UDim2.new(1, 0, 0, 48)
		row.BackgroundColor3 = Theme.Card
		row.BorderSizePixel = 0
		row.Parent = ResultsScroll
		Util.corner(row, 7)
		Util.stroke(row, Theme.Stroke, 1, 0.55)

		if hasPreview then
			local thumb = Instance.new("ImageLabel")
			thumb.Size = UDim2.fromOffset(36, 36)
			thumb.Position = UDim2.fromOffset(6, 6)
			thumb.BackgroundColor3 = Theme.Input
			thumb.BorderSizePixel = 0
			thumb.ScaleType = Enum.ScaleType.Fit
			thumb.Image = entry.Uri
			if entry.RectSize and (entry.RectSize.X > 0 or entry.RectSize.Y > 0) then
				thumb.ImageRectSize = entry.RectSize
			end
			thumb.Parent = row
			Util.corner(thumb, 5)
		end

		local badge = Instance.new("TextLabel")
		badge.Size = UDim2.fromOffset(54, 16)
		badge.Position = UDim2.fromOffset(leftOffset, 5)
		badge.BackgroundColor3 = CATEGORY_COLORS[entry.Category] or Color3.fromRGB(70, 80, 100)
		badge.BorderSizePixel = 0
		badge.Font = Enum.Font.GothamBold
		badge.Text = entry.Category
		badge.TextColor3 = Color3.fromRGB(255, 255, 255)
		badge.TextSize = 9
		badge.Parent = row
		Util.corner(badge, 4)

		local metaText = string.format("%s.%s", entry.InstanceName, entry.Property)
		if entry.Note and entry.Note ~= "" then
			metaText = metaText .. " (" .. entry.Note .. ")"
		end

		local metaLabel = Instance.new("TextLabel")
		metaLabel.Size = UDim2.new(1, -(leftOffset + 62), 0, 16)
		metaLabel.Position = UDim2.fromOffset(leftOffset + 59, 5)
		metaLabel.BackgroundTransparency = 1
		metaLabel.Font = Enum.Font.Gotham
		metaLabel.Text = metaText
		metaLabel.TextColor3 = Theme.SubText
		metaLabel.TextSize = 10
		metaLabel.TextXAlignment = Enum.TextXAlignment.Left
		metaLabel.TextTruncate = Enum.TextTruncate.AtEnd
		metaLabel.Parent = row

		local idBox = Instance.new("TextBox")
		idBox.Size = UDim2.new(1, -(leftOffset + 102), 0, 20)
		idBox.Position = UDim2.fromOffset(leftOffset, 23)
		idBox.BackgroundColor3 = Theme.Input
		idBox.BorderSizePixel = 0
		idBox.ClearTextOnFocus = false
		idBox.TextEditable = false
		idBox.Font = Enum.Font.Code
		idBox.Text = entry.Id
		idBox.TextColor3 = Theme.Green
		idBox.TextSize = 11
		idBox.TextXAlignment = Enum.TextXAlignment.Left
		idBox.Parent = row
		Util.corner(idBox, 5)
		local idPad = Instance.new("UIPadding")
		idPad.PaddingLeft = UDim.new(0, 6)
		idPad.Parent = idBox

		local copyIdBtn = Instance.new("TextButton")
		copyIdBtn.Size = UDim2.fromOffset(44, 20)
		copyIdBtn.Position = UDim2.new(1, -94, 0, 23)
		copyIdBtn.BackgroundColor3 = Theme.AccentDark
		copyIdBtn.BorderSizePixel = 0
		copyIdBtn.Font = Enum.Font.GothamBold
		copyIdBtn.Text = "ID"
		copyIdBtn.TextColor3 = Theme.Text
		copyIdBtn.TextSize = 10
		copyIdBtn.Parent = row
		Util.corner(copyIdBtn, 5)

		local copyUriBtn = Instance.new("TextButton")
		copyUriBtn.Size = UDim2.fromOffset(44, 20)
		copyUriBtn.Position = UDim2.new(1, -47, 0, 23)
		copyUriBtn.BackgroundColor3 = Theme.CardHover
		copyUriBtn.BorderSizePixel = 0
		copyUriBtn.Font = Enum.Font.GothamBold
		copyUriBtn.Text = "URI"
		copyUriBtn.TextColor3 = Theme.Text
		copyUriBtn.TextSize = 10
		copyUriBtn.Parent = row
		Util.corner(copyUriBtn, 5)

		copyIdBtn.MouseButton1Click:Connect(function()
			if Util.copyToClipboard(entry.Id) then
				showToast("Copied ID: " .. entry.Id)
			else
				idBox.Text = entry.Id
				idBox:CaptureFocus()
				idBox.SelectionStart = 1
				idBox.CursorPosition = #idBox.Text + 1
				showToast("Selected ID (press Ctrl+C)")
			end
		end)

		copyUriBtn.MouseButton1Click:Connect(function()
			if Util.copyToClipboard(entry.Uri) then
				showToast("Copied URI: " .. entry.Uri)
			else
				idBox.Text = entry.Uri
				idBox:CaptureFocus()
				idBox.SelectionStart = 1
				idBox.CursorPosition = #idBox.Text + 1
				showToast("Selected URI (press Ctrl+C)")
			end
		end)

		return row
	end

	local function recordEntry(entry)
		local key = entry.Id .. "|" .. entry.Category .. "|" .. entry.Property
		if State.ExtractedSet[key] then
			return false
		end
		State.ExtractedSet[key] = true
		local row = addEntryRow(entry)
		table.insert(State.ExtractedList, { entry = entry, row = row })
		applyFilters()
		return true
	end

	local function inspectSingleInstance(inst, watchedImages)
		local propList = CLASS_ASSET_PROPS[inst.ClassName]
		if propList then
			for _, spec in ipairs(propList) do
				local propName, category = spec[1], spec[2]
				local ok, val = pcall(function()
					return inst[propName]
				end)
				if ok and val ~= nil then
					local id, uri = Util.parseAssetId(val)
					if id then
						local note = ""
						local rectSize = nil
						if inst:IsA("ImageLabel") or inst:IsA("ImageButton") then
							local okRect, rs = pcall(function()
								return inst.ImageRectSize
							end)
							if okRect and typeof(rs) == "Vector2" and (rs.X > 0 or rs.Y > 0) then
								category = "Sprite"
								rectSize = rs
								note = string.format("%dx%d", math.floor(rs.X), math.floor(rs.Y))
							end
						end
						recordEntry({
							Id = id,
							Uri = uri,
							Category = category,
							Property = propName,
							InstanceName = inst.Name,
							ClassName = inst.ClassName,
							Note = note,
							RectSize = rectSize,
						})
					end
				end
			end
		end

		if (inst:IsA("ImageLabel") or inst:IsA("ImageButton")) and watchedImages and not watchedImages[inst] then
			watchedImages[inst] = true
			local okSig, conn = pcall(function()
				return inst:GetPropertyChangedSignal("Image"):Connect(function()
					if not State.Running then
						return
					end
					local ok, val = pcall(function()
						return inst.Image
					end)
					if ok and val then
						local id, uri = Util.parseAssetId(val)
						if id then
							recordEntry({
								Id = id,
								Uri = uri,
								Category = "ImgAnim",
								Property = "ImageFrame",
								InstanceName = inst.Name,
								ClassName = inst.ClassName,
								Note = "live frame",
							})
						end
					end
				end)
			end)
			if okSig and conn then
				table.insert(WatchConnections, conn)
			end
		end

		if inst:IsA("Animator") then
			local ok, tracks = pcall(function()
				return inst:GetPlayingAnimationTracks()
			end)
			if ok and type(tracks) == "table" then
				for _, track in ipairs(tracks) do
					local anim = track and track.Animation
					if anim then
						local id, uri = Util.parseAssetId(anim.AnimationId)
						if id then
							recordEntry({
								Id = id,
								Uri = uri,
								Category = "Anim",
								Property = "PlayingTrack",
								InstanceName = anim.Name,
								ClassName = anim.ClassName,
							})
						end
					end
				end
			end
		end
	end

	local function getVisibleEntries()
		local out = {}
		for _, item in ipairs(State.ExtractedList) do
			if item.row and item.row.Visible then
				table.insert(out, item.entry)
			end
		end
		return out
	end

	local function scanAllNametags()
		if not State.KeepHistory then
			clearResultsUI()
		end
		TargetLabel.Text = "[Tags] Overhead BillboardGuis (live watching)"
		local watchedImages = {}
		local before = #State.ExtractedList

		local roots = Util.getGuiContainers()
		table.insert(roots, workspace)

		for _, container in ipairs(roots) do
			local ok, descendants = pcall(function()
				return container:GetDescendants()
			end)
			if ok and type(descendants) == "table" then
				for _, inst in ipairs(descendants) do
					if inst:IsA("BillboardGui") and inst.Name ~= GUI_NAME then
						local okD, guiDesc = pcall(function()
							return inst:GetDescendants()
						end)
						if okD and type(guiDesc) == "table" then
							for _, desc in ipairs(guiDesc) do
								if desc:IsA("ImageLabel") or desc:IsA("ImageButton") or desc:IsA("VideoFrame") then
									inspectSingleInstance(desc, watchedImages)
								end
							end
						end
					end
				end
			end
		end

		local added = #State.ExtractedList - before
		showToast(string.format("Found %d tag assets — watching live frames", added))
	end

	makeActionBtn("Scan Tags", 0.00, 0.27, Theme.Purple, scanAllNametags)

	makeActionBtn("Copy All", 0.27, 0.25, Theme.AccentDark, function()
		local list = getVisibleEntries()
		if #list == 0 then
			showToast("Nothing to copy")
			return
		end
		local lines = {}
		for _, e in ipairs(list) do
			local extra = (e.Note and e.Note ~= "") and (" [" .. e.Note .. "]") or ""
			table.insert(lines, string.format("[%s] %s.%s%s = %s", e.Category, e.InstanceName, e.Property, extra, e.Uri))
		end
		local payload = table.concat(lines, "\n")
		if Util.copyToClipboard(payload) then
			showToast("Copied " .. tostring(#lines) .. " asset IDs")
		else
			print("=== Asset ID Extractor ===\n" .. payload)
			showToast("Printed " .. tostring(#lines) .. " IDs to console")
		end
	end)

	makeActionBtn("Copy Lua", 0.52, 0.25, Theme.CardHover, function()
		local list = getVisibleEntries()
		if #list == 0 then
			showToast("Nothing to export")
			return
		end
		local lines = { "local AssetIds = {" }
		for _, e in ipairs(list) do
			table.insert(lines, string.format('\t"%s", -- %s (%s.%s)', e.Uri, e.Category, e.InstanceName, e.Property))
		end
		table.insert(lines, "}")
		local payload = table.concat(lines, "\n")
		if Util.copyToClipboard(payload) then
			showToast("Copied Luau table (" .. tostring(#list) .. " IDs)")
		else
			print(payload)
			showToast("Printed Luau table to console")
		end
	end)

	makeActionBtn("Clear", 0.77, 0.23, Color3.fromRGB(150, 44, 56), function()
		clearResultsUI()
		showToast("Cleared list")
	end)

	-- ========================================================================
	-- Inspection Pipeline
	-- ========================================================================
	local function inspectPart(part, sourceTag)
		if not part or not part:IsA("BasePart") or part:IsA("Terrain") then
			return
		end
		local myChar = LocalPlayer.Character
		if myChar and part:IsDescendantOf(myChar) then
			return
		end

		local root = resolveTargetRoot(part)
		if not root then
			return
		end

		State.CurrentTarget = root
		TargetLabel.Text = string.format("[%s] %s (%s)", sourceTag, root.Name, root.ClassName)

		if not State.KeepHistory then
			clearResultsUI()
		end

		local watchedImages = {}
		local before = #State.ExtractedList

		inspectSingleInstance(root, watchedImages)
		if State.ScanModel then
			local ok, descs = pcall(function()
				return root:GetDescendants()
			end)
			if ok and type(descs) == "table" then
				for _, desc in ipairs(descs) do
					inspectSingleInstance(desc, watchedImages)
				end
			end
		else
			for _, child in ipairs(root:GetChildren()) do
				inspectSingleInstance(child, watchedImages)
			end
		end

		for _, gui in ipairs(findAdorneeGuisForRoot(root)) do
			inspectSingleInstance(gui, watchedImages)
			local ok, descs = pcall(function()
				return gui:GetDescendants()
			end)
			if ok and type(descs) == "table" then
				for _, desc in ipairs(descs) do
					inspectSingleInstance(desc, watchedImages)
				end
			end
		end

		local foundNow = #State.ExtractedList - before
		if foundNow == 0 and #State.ExtractedList == 0 then
			StatusLabel.Text = "No Asset IDs on " .. root.Name
		elseif #WatchConnections > 0 then
			StatusLabel.Text = string.format("%d IDs — watching %d live images", #State.ExtractedList, #WatchConnections)
		end
	end

	-- ========================================================================
	-- Raycast Pointer (PC Mouse & Mobile TouchTapInWorld)
	-- ========================================================================
	local function raycastAtPos(screenX, screenY, useViewportCoords)
		local camera = workspace.CurrentCamera
		if not camera then
			return nil
		end
		local ray = useViewportCoords
			and camera:ViewportPointToRay(screenX, screenY)
			or camera:ScreenPointToRay(screenX, screenY)
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		local ignoreList = {}
		if LocalPlayer.Character then
			table.insert(ignoreList, LocalPlayer.Character)
		end
		params.FilterDescendantsInstances = ignoreList
		params.IgnoreWater = true

		local result = workspace:Raycast(ray.Origin, ray.Direction * 1000, params)
		return result and result.Instance or nil
	end

	trackConn(RunService.RenderStepped:Connect(function()
		if not State.Running or not State.PointEnabled or State.Minimized then
			HoverBox.Adornee = nil
			return
		end
		if UserInputService.TouchEnabled and not UserInputService.MouseEnabled then
			HoverBox.Adornee = nil
			return
		end
		local mousePos = UserInputService:GetMouseLocation()
		local hit = raycastAtPos(mousePos.X, mousePos.Y, true)
		if hit and hit:IsA("BasePart") then
			HoverBox.Adornee = State.ScanModel and resolveTargetRoot(hit) or hit
		else
			HoverBox.Adornee = nil
		end
	end))

	trackConn(UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if gameProcessed or not State.Running then
			return
		end
		if input.KeyCode == Enum.KeyCode.RightShift then
			State.Minimized = not State.Minimized
			MainFrame.Visible = not State.Minimized
			DockPill.Visible = State.Minimized
			return
		end
		if State.PointEnabled and input.UserInputType == Enum.UserInputType.MouseButton1 then
			local pos = input.Position
			local hit = raycastAtPos(pos.X, pos.Y, false)
			if hit then
				inspectPart(hit, "Point")
			end
		end
	end))

	pcall(function()
		trackConn(UserInputService.TouchTapInWorld:Connect(function(touchPos, processedByUI)
			if processedByUI or not State.Running or not State.PointEnabled then
				return
			end
			local hit = raycastAtPos(touchPos.X, touchPos.Y, false)
			if hit then
				inspectPart(hit, "Tap")
			end
		end))
	end)

	-- ========================================================================
	-- Character Touch Detection
	-- ========================================================================
	local function bindCharacterTouch(character)
		clearConnList(TouchConnections)
		if not character then
			return
		end
		local function hookPart(part)
			if not part:IsA("BasePart") then
				return
			end
			local conn = part.Touched:Connect(function(hitPart)
				if not State.Running or not State.TouchEnabled then
					return
				end
				if not hitPart or not hitPart:IsA("BasePart") then
					return
				end
				if hitPart:IsDescendantOf(character) then
					return
				end
				local root = resolveTargetRoot(hitPart)
				local now = clockFn()
				local last = State.TouchCooldowns[root]
				if last and (now - last) < 1.5 then
					return
				end
				State.TouchCooldowns[root] = now
				inspectPart(hitPart, "Touch")
			end)
			table.insert(TouchConnections, conn)
		end

		for _, desc in ipairs(character:GetDescendants()) do
			hookPart(desc)
		end
		table.insert(TouchConnections, character.DescendantAdded:Connect(hookPart))
	end

	if LocalPlayer.Character then
		bindCharacterTouch(LocalPlayer.Character)
	end
	trackConn(LocalPlayer.CharacterAdded:Connect(bindCharacterTouch))

	-- ========================================================================
	-- Smooth Clamped Dragging (Panel + Dock Pill) & Minimize / Close
	-- ========================================================================
	local function makeDraggable(handle, targetFrame)
		local dragging = false
		local moved = false
		local dragInput = nil
		local dragStart = nil
		local startPos = nil

		trackConn(handle.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = true
				moved = false
				dragStart = input.Position
				startPos = targetFrame.Position
				input.Changed:Connect(function()
					if input.UserInputState == Enum.UserInputState.End then
						dragging = false
					end
				end)
			end
		end))

		trackConn(handle.InputChanged:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
				dragInput = input
			end
		end))

		trackConn(UserInputService.InputChanged:Connect(function(input)
			if dragging and (input == dragInput or input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
				local delta = input.Position - dragStart
				if delta.Magnitude > 5 then
					moved = true
				end
				local currentCam = workspace.CurrentCamera
				local screen = (currentCam and currentCam.ViewportSize) or Vector2.new(1280, 720)
				local absSize = targetFrame.AbsoluteSize
				local newX = math.clamp(startPos.X.Scale * screen.X + startPos.X.Offset + delta.X, 4, math.max(4, screen.X - absSize.X - 4))
				local newY = math.clamp(startPos.Y.Scale * screen.Y + startPos.Y.Offset + delta.Y, 4, math.max(4, screen.Y - absSize.Y - 4))
				targetFrame.Position = UDim2.fromOffset(math.floor(newX), math.floor(newY))
			end
		end))

		return function()
			return moved
		end
	end

	makeDraggable(Header, MainFrame)
	local dockWasDragged = makeDraggable(DockPill, DockPill)

	local function setMinimized(minimized)
		State.Minimized = minimized
		if minimized then
			HoverBox.Adornee = nil
			MainFrame.Visible = false
			DockPill.Visible = true
		else
			DockPill.Visible = false
			MainFrame.Visible = true
		end
	end

	MinBtn.MouseButton1Click:Connect(function()
		setMinimized(true)
	end)

	DockPill.MouseButton1Click:Connect(function()
		if not dockWasDragged() then
			setMinimized(false)
		end
	end)

	CloseBtn.MouseButton1Click:Connect(function()
		State.Running = false
		clearConnList(TouchConnections)
		clearConnList(WatchConnections)
		clearConnList(Connections)
		pcall(function()
			if HoverBox then
				HoverBox:Destroy()
			end
			if ScreenGui then
				ScreenGui:Destroy()
			end
		end)
	end)
end)()
