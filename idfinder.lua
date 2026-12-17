-- AssetIdExtractor.lua (PRO v2.0)
-- Universal Roblox Asset ID Extractor (PC & Mobile Executors + Roblox Studio)
-- Features:
--   * Inspect Tab : Point/Tap & Touch extraction, Model/Part toggle, Keep History, Search & Category Filters
--   * Players Tab : One-click player scanner (Accessories, Clothing, HumanoidDescription, Live Emotes & Adornee Nametags)
--   * Sounds Tab  : Live Audio Sniffer with built-in client-side Play/Stop preview
--   * World Tab   : One-click Sky/Lighting, All Nametags, Game UI, All Playing Anims, and Chunked Deep Map Scan
--   * Pro Tools   : Live Image/Sprite thumbnails + Zoom Preview modal, Star Bookmarks, Copy ID/URI/All/Lua, Save File (writefile)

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
	local Lighting = cloneref(game:GetService("Lighting"))
	local SoundService = cloneref(game:GetService("SoundService"))
	local CoreGui = cloneref(game:GetService("CoreGui"))

	local waitFn = (task and task.wait) or wait
	local delayFn = (task and task.delay) or delay
	local spawnFn = (task and task.spawn) or spawn
	local clockFn = (os and os.clock) or tick

	local LocalPlayer = Players.LocalPlayer
	while not LocalPlayer do
		waitFn()
		LocalPlayer = Players.LocalPlayer
	end

	-- ========================================================================
	-- Theme & Static Maps
	-- ========================================================================
	local Theme = {
		Bg = Color3.fromRGB(13, 16, 23),
		Surface = Color3.fromRGB(20, 24, 34),
		Card = Color3.fromRGB(25, 30, 42),
		CardHover = Color3.fromRGB(32, 39, 55),
		Input = Color3.fromRGB(15, 18, 26),
		Stroke = Color3.fromRGB(45, 54, 74),
		Accent = Color3.fromRGB(56, 178, 248),
		AccentDark = Color3.fromRGB(28, 96, 148),
		Purple = Color3.fromRGB(139, 92, 246),
		Green = Color3.fromRGB(52, 211, 153),
		Gold = Color3.fromRGB(245, 185, 55),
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
		Avatar = Color3.fromRGB(180, 96, 195),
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
		Image = true, Sprite = true, ImgAnim = true, Decal = true,
		Texture = true, VFX = true, Shirt = true, Pants = true,
		["T-Shirt"] = true, Sky = true,
	}

	local FILTER_GROUPS = {
		All = nil,
		["★"] = "STARRED",
		Images = { Image = true, Sprite = true, ImgAnim = true, Decal = true, Texture = true, VFX = true, Sky = true },
		Anims = { Anim = true, ImgAnim = true, Sprite = true },
		Meshes = { Mesh = true, PBR = true, Material = true, Avatar = true },
		Audio = { Sound = true, Video = true },
		Clothes = { Shirt = true, Pants = true, ["T-Shirt"] = true, Avatar = true },
	}

	local CLASS_ASSET_PROPS = {
		MeshPart = { { "MeshId", "Mesh" }, { "TextureID", "Texture" } },
		SpecialMesh = { { "MeshId", "Mesh" }, { "TextureId", "Texture" } },
		FileMesh = { { "MeshId", "Mesh" }, { "TextureId", "Texture" } },
		CharacterMesh = { { "MeshId", "Mesh" }, { "BaseTextureId", "Texture" }, { "OverlayTextureId", "Texture" } },
		Decal = { { "Texture", "Decal" } },
		Texture = { { "Texture", "Texture" } },
		SurfaceAppearance = { { "ColorMap", "PBR" }, { "MetalnessMap", "PBR" }, { "NormalMap", "PBR" }, { "RoughnessMap", "PBR" } },
		MaterialVariant = { { "ColorMap", "Material" }, { "MetalnessMap", "Material" }, { "NormalMap", "Material" }, { "RoughnessMap", "Material" } },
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
			{ "SkyboxBk", "Sky" }, { "SkyboxDn", "Sky" }, { "SkyboxFt", "Sky" },
			{ "SkyboxLf", "Sky" }, { "SkyboxRt", "Sky" }, { "SkyboxUp", "Sky" },
			{ "SunTextureId", "Sky" }, { "MoonTextureId", "Sky" },
		},
	}

	-- ========================================================================
	-- Utilities (Zero nil-hole ipairs, universal executor fallbacks)
	-- ========================================================================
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
		pcall(function()
			s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		end)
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

	function Util.writeFileSafe(filename, content)
		local env = Util.getEnv()
		local wf = (typeof(writefile) == "function" and writefile)
			or (env and typeof(env.writefile) == "function" and env.writefile)
			or nil
		if not wf then
			return false
		end
		local ok = pcall(wf, filename, tostring(content))
		return ok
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

	-- Remove existing instance on re-execution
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
	-- State & Connection Tracking
	-- ========================================================================
	local State = {
		PointEnabled = true,
		TouchEnabled = true,
		ScanModel = true,
		KeepHistory = false,
		Minimized = false,
		Running = true,
		ActiveTab = "Inspect",
		ActiveFilter = "All",
		SearchQuery = "",
		TouchCooldowns = {},
		ExtractedList = {}, -- { entry, row, starred }
		ExtractedSet = {},
		StarredSet = {}, -- [dedupeKey] = true
		ToastToken = 0,
		DeepScanning = false,
		PreviewSound = nil,
		PreviewSoundId = nil,
	}

	local Conns = { Main = {}, Touch = {}, Watch = {} }

	local function trackConn(conn)
		if conn then
			table.insert(Conns.Main, conn)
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

	local function stopPreviewAudio()
		if State.PreviewSound then
			pcall(function()
				State.PreviewSound:Stop()
				State.PreviewSound:Destroy()
			end)
			State.PreviewSound = nil
			State.PreviewSoundId = nil
		end
	end

	local function togglePreviewAudio(uri, onStopped)
		if State.PreviewSound and State.PreviewSoundId == uri then
			stopPreviewAudio()
			return false
		end
		stopPreviewAudio()
		local ok, snd = pcall(function()
			local s = Instance.new("Sound")
			s.Name = "AssetExtractor_Preview"
			s.SoundId = uri
			s.Volume = 0.8
			s.Parent = SoundService
			s:Play()
			return s
		end)
		if ok and snd then
			State.PreviewSound = snd
			State.PreviewSoundId = uri
			snd.Ended:Connect(function()
				if State.PreviewSound == snd then
					stopPreviewAudio()
					if onStopped then
						onStopped()
					end
				end
			end)
			return true
		end
		return false
	end

	-- ========================================================================
	-- UI Construction (Multi-Tab Pro Panel)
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
	local panelW = math.clamp(math.floor(vp.X * 0.46), 330, 460)
	local panelH = math.clamp(math.floor(vp.Y * 0.80), 330, 530)

	-- Floating Dock Pill (when minimized)
	local DockPill = Instance.new("TextButton")
	DockPill.Name = "DockPill"
	DockPill.Size = UDim2.fromOffset(140, 36)
	DockPill.Position = UDim2.new(1, -156, 0.5, -18)
	DockPill.BackgroundColor3 = Theme.Surface
	DockPill.BorderSizePixel = 0
	DockPill.AutoButtonColor = false
	DockPill.Font = Enum.Font.GothamBold
	DockPill.Text = "  Asset Pro v2"
	DockPill.TextColor3 = Theme.Text
	DockPill.TextSize = 12
	DockPill.Visible = false
	DockPill.Parent = ScreenGui
	Util.corner(DockPill, 18)
	Util.stroke(DockPill, Theme.Accent, 1.5, 0.2)

	local dockDot = Instance.new("Frame")
	dockDot.Size = UDim2.fromOffset(8, 8)
	dockDot.Position = UDim2.new(0, 12, 0.5, -4)
	dockDot.BackgroundColor3 = Theme.Accent
	dockDot.BorderSizePixel = 0
	dockDot.Parent = DockPill
	Util.corner(dockDot, 4)

	-- Main Panel Frame (starts dead-center)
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
	Header.Size = UDim2.new(1, 0, 0, 38)
	Header.BackgroundColor3 = Theme.Surface
	Header.BorderSizePixel = 0
	Header.Parent = MainFrame

	local accentBar = Instance.new("Frame")
	accentBar.Size = UDim2.new(1, 0, 0, 2)
	accentBar.Position = UDim2.new(0, 0, 1, -2)
	accentBar.BackgroundColor3 = Theme.Accent
	accentBar.BackgroundTransparency = 0.5
	accentBar.BorderSizePixel = 0
	accentBar.Parent = Header

	local logoBadge = Instance.new("Frame")
	logoBadge.Size = UDim2.fromOffset(22, 22)
	logoBadge.Position = UDim2.new(0, 10, 0.5, -11)
	logoBadge.BackgroundColor3 = Theme.AccentDark
	logoBadge.BorderSizePixel = 0
	logoBadge.Parent = Header
	Util.corner(logoBadge, 6)
	Util.stroke(logoBadge, Theme.Accent, 1, 0.3)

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
	titleLabel.Position = UDim2.fromOffset(38, 0)
	titleLabel.BackgroundTransparency = 1
	titleLabel.Font = Enum.Font.GothamBold
	titleLabel.Text = "Asset ID Extractor PRO"
	titleLabel.TextColor3 = Theme.Text
	titleLabel.TextSize = 13
	titleLabel.TextXAlignment = Enum.TextXAlignment.Left
	titleLabel.Parent = Header

	local function makeHeaderBtn(text, offsetX, bgColor, hoverColor)
		local btn = Instance.new("TextButton")
		btn.Size = UDim2.fromOffset(26, 22)
		btn.Position = UDim2.new(1, offsetX, 0.5, -11)
		btn.BackgroundColor3 = bgColor
		btn.BorderSizePixel = 0
		btn.AutoButtonColor = false
		btn.Font = Enum.Font.GothamBold
		btn.Text = text
		btn.TextColor3 = Theme.Text
		btn.TextSize = 12
		btn.Parent = Header
		Util.corner(btn, 6)
		btn.MouseEnter:Connect(function() Util.tween(btn, 0.14, { BackgroundColor3 = hoverColor }) end)
		btn.MouseLeave:Connect(function() Util.tween(btn, 0.14, { BackgroundColor3 = bgColor }) end)
		return btn
	end

	local MinBtn = makeHeaderBtn("-", -62, Theme.Card, Theme.CardHover)
	local CloseBtn = makeHeaderBtn("X", -32, Color3.fromRGB(150, 44, 56), Theme.Danger)

	-- Top Navigation Tabs (Inspect | Players | Sounds | World)
	local TabBar = Instance.new("Frame")
	TabBar.Size = UDim2.new(1, -16, 0, 28)
	TabBar.Position = UDim2.fromOffset(8, 44)
	TabBar.BackgroundColor3 = Theme.Surface
	TabBar.BorderSizePixel = 0
	TabBar.Parent = MainFrame
	Util.corner(TabBar, 8)
	Util.stroke(TabBar, Theme.Stroke, 1, 0.4)

	local TabPages = {}
	local TabButtons = {}

	local function switchTab(tabName)
		State.ActiveTab = tabName
		for name, page in pairs(TabPages) do
			page.Visible = (name == tabName)
		end
		for name, btn in pairs(TabButtons) do
			local active = (name == tabName)
			Util.tween(btn, 0.15, {
				BackgroundColor3 = active and Theme.AccentDark or Theme.Surface,
				TextColor3 = active and Theme.Text or Theme.SubText,
			})
		end
	end

	local tabNames = { "Inspect", "Players", "Sounds", "World" }
	for idx, name in ipairs(tabNames) do
		local btn = Instance.new("TextButton")
		btn.Size = UDim2.new(0.25, -4, 1, -4)
		btn.Position = UDim2.new((idx - 1) * 0.25, 2, 0, 2)
		btn.BackgroundColor3 = (name == "Inspect") and Theme.AccentDark or Theme.Surface
		btn.BorderSizePixel = 0
		btn.AutoButtonColor = false
		btn.Font = Enum.Font.GothamBold
		btn.Text = name
		btn.TextColor3 = (name == "Inspect") and Theme.Text or Theme.SubText
		btn.TextSize = 11
		btn.Parent = TabBar
		Util.corner(btn, 6)
		TabButtons[name] = btn

		local page = Instance.new("Frame")
		page.Name = name .. "Page"
		page.Size = UDim2.new(1, -16, 1, -80)
		page.Position = UDim2.fromOffset(8, 76)
		page.BackgroundTransparency = 1
		page.Visible = (name == "Inspect")
		page.Parent = MainFrame
		TabPages[name] = page

		btn.MouseButton1Click:Connect(function()
			switchTab(name)
		end)
	end

	-- Toast Banner
	local Toast = Instance.new("TextLabel")
	Toast.Size = UDim2.new(1, -32, 0, 26)
	Toast.Position = UDim2.new(0, 16, 1, -68)
	Toast.BackgroundColor3 = Color3.fromRGB(20, 52, 74)
	Toast.BackgroundTransparency = 1
	Toast.TextTransparency = 1
	Toast.BorderSizePixel = 0
	Toast.Font = Enum.Font.GothamMedium
	Toast.Text = ""
	Toast.TextColor3 = Theme.Text
	Toast.TextSize = 11
	Toast.ZIndex = 30
	Toast.Visible = false
	Toast.Parent = MainFrame
	Util.corner(Toast, 7)
	Util.stroke(Toast, Theme.Accent, 1, 0.25)

	local function showToast(msg)
		State.ToastToken = State.ToastToken + 1
		local token = State.ToastToken
		Toast.Text = msg
		Toast.Visible = true
		Util.tween(Toast, 0.14, { BackgroundTransparency = 0.06, TextTransparency = 0 })
		delayFn(1.9, function()
			if State.ToastToken == token and Toast.Parent then
				Util.tween(Toast, 0.24, { BackgroundTransparency = 1, TextTransparency = 1 })
				delayFn(0.25, function()
					if State.ToastToken == token and Toast.Parent then
						Toast.Visible = false
					end
				end)
			end
		end)
	end

	-- ========================================================================
	-- Zoom Image / Asset Detail Modal (overlays MainFrame when clicking a thumbnail)
	-- ========================================================================
	local ModalOverlay = Instance.new("Frame")
	ModalOverlay.Size = UDim2.fromScale(1, 1)
	ModalOverlay.BackgroundColor3 = Color3.fromRGB(5, 7, 12)
	ModalOverlay.BackgroundTransparency = 0.25
	ModalOverlay.BorderSizePixel = 0
	ModalOverlay.ZIndex = 40
	ModalOverlay.Visible = false
	ModalOverlay.Parent = MainFrame

	local ModalCard = Instance.new("Frame")
	ModalCard.Size = UDim2.new(1, -36, 0, 270)
	ModalCard.Position = UDim2.new(0, 18, 0.5, -135)
	ModalCard.BackgroundColor3 = Theme.Surface
	ModalCard.BorderSizePixel = 0
	ModalCard.ZIndex = 41
	ModalCard.Parent = ModalOverlay
	Util.corner(ModalCard, 10)
	Util.stroke(ModalCard, Theme.Accent, 1.2, 0.3)

	local ModalImg = Instance.new("ImageLabel")
	ModalImg.Size = UDim2.fromOffset(128, 128)
	ModalImg.Position = UDim2.new(0.5, -64, 0, 14)
	ModalImg.BackgroundColor3 = Theme.Input
	ModalImg.BorderSizePixel = 0
	ModalImg.ScaleType = Enum.ScaleType.Fit
	ModalImg.ZIndex = 42
	ModalImg.Parent = ModalCard
	Util.corner(ModalImg, 8)

	local ModalTitle = Instance.new("TextLabel")
	ModalTitle.Size = UDim2.new(1, -20, 0, 18)
	ModalTitle.Position = UDim2.fromOffset(10, 148)
	ModalTitle.BackgroundTransparency = 1
	ModalTitle.Font = Enum.Font.GothamBold
	ModalTitle.TextColor3 = Theme.Text
	ModalTitle.TextSize = 12
	ModalTitle.TextTruncate = Enum.TextTruncate.AtEnd
	ModalTitle.ZIndex = 42
	ModalTitle.Parent = ModalCard

	local ModalPath = Instance.new("TextLabel")
	ModalPath.Size = UDim2.new(1, -20, 0, 28)
	ModalPath.Position = UDim2.fromOffset(10, 168)
	ModalPath.BackgroundTransparency = 1
	ModalPath.Font = Enum.Font.Code
	ModalPath.TextColor3 = Theme.SubText
	ModalPath.TextSize = 10
	ModalPath.TextWrapped = true
	ModalPath.ZIndex = 42
	ModalPath.Parent = ModalCard

	local modalEntry = nil
	local function makeModalBtn(text, posScale, sizeScale, bgColor, fn)
		local b = Instance.new("TextButton")
		b.Size = UDim2.new(sizeScale, -6, 0, 28)
		b.Position = UDim2.new(posScale, 3, 1, -38)
		b.BackgroundColor3 = bgColor
		b.BorderSizePixel = 0
		b.Font = Enum.Font.GothamBold
		b.Text = text
		b.TextColor3 = Theme.Text
		b.TextSize = 11
		b.ZIndex = 42
		b.Parent = ModalCard
		Util.corner(b, 6)
		b.MouseButton1Click:Connect(fn)
		return b
	end

	makeModalBtn("Copy ID", 0.03, 0.30, Theme.AccentDark, function()
		if modalEntry and Util.copyToClipboard(modalEntry.Id) then
			showToast("Copied ID: " .. modalEntry.Id)
		end
	end)
	makeModalBtn("Copy URL", 0.35, 0.32, Theme.Purple, function()
		if modalEntry then
			local url = "https://www.roblox.com/library/" .. modalEntry.Id
			if Util.copyToClipboard(url) then
				showToast("Copied Roblox URL")
			end
		end
	end)
	makeModalBtn("Close", 0.69, 0.28, Color3.fromRGB(150, 44, 56), function()
		ModalOverlay.Visible = false
	end)

	local function openPreviewModal(entry)
		modalEntry = entry
		ModalImg.Image = entry.Uri
		if entry.RectSize and (entry.RectSize.X > 0 or entry.RectSize.Y > 0) then
			ModalImg.ImageRectSize = entry.RectSize
		else
			ModalImg.ImageRectSize = Vector2.new(0, 0)
		end
		ModalTitle.Text = string.format("[%s] %s (%s)", entry.Category, entry.Id, entry.Note ~= "" and entry.Note or entry.Property)
		ModalPath.Text = entry.FullPath or (entry.InstanceName .. "." .. entry.Property)
		ModalOverlay.Visible = true
	end

	-- ========================================================================
	-- TAB 1: INSPECT PAGE
	-- ========================================================================
	local InspectPage = TabPages.Inspect

	local ModesRow = Instance.new("Frame")
	ModesRow.Size = UDim2.new(1, 0, 0, 26)
	ModesRow.BackgroundTransparency = 1
	ModesRow.Parent = InspectPage

	local function makeTogglePill(label, posScale, initialOn, onToggle)
		local btn = Instance.new("TextButton")
		btn.Size = UDim2.new(0.25, -4, 1, 0)
		btn.Position = UDim2.new(posScale, 2, 0, 0)
		btn.BorderSizePixel = 0
		btn.AutoButtonColor = false
		btn.Font = Enum.Font.GothamMedium
		btn.TextSize = 10
		btn.Parent = ModesRow
		Util.corner(btn, 6)
		local st = Util.stroke(btn, Theme.Stroke, 1, 0.2)
		local isOn = initialOn
		local function paint(anim)
			local bg = isOn and Theme.AccentDark or Theme.Surface
			local sc = isOn and Theme.Accent or Theme.Stroke
			local tc = isOn and Theme.Text or Theme.SubText
			btn.Text = (isOn and "● " or "○ ") .. label
			if anim then
				Util.tween(btn, 0.14, { BackgroundColor3 = bg, TextColor3 = tc })
				Util.tween(st, 0.14, { Color = sc })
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
	end

	makeTogglePill("Point", 0.00, State.PointEnabled, function(on)
		State.PointEnabled = on
		if not on then HoverBox.Adornee = nil end
	end)
	makeTogglePill("Touch", 0.25, State.TouchEnabled, function(on) State.TouchEnabled = on end)
	makeTogglePill("Model", 0.50, State.ScanModel, function(on) State.ScanModel = on end)
	makeTogglePill("Keep", 0.75, State.KeepHistory, function(on) State.KeepHistory = on end)

	local TargetCard = Instance.new("Frame")
	TargetCard.Size = UDim2.new(1, 0, 0, 36)
	TargetCard.Position = UDim2.fromOffset(0, 32)
	TargetCard.BackgroundColor3 = Theme.Surface
	TargetCard.BorderSizePixel = 0
	TargetCard.Parent = InspectPage
	Util.corner(TargetCard, 7)
	Util.stroke(TargetCard, Theme.Stroke, 1, 0.4)

	local TargetLabel = Instance.new("TextLabel")
	TargetLabel.Size = UDim2.new(1, -12, 0, 17)
	TargetLabel.Position = UDim2.fromOffset(6, 2)
	TargetLabel.BackgroundTransparency = 1
	TargetLabel.Font = Enum.Font.GothamMedium
	TargetLabel.Text = "Ready — Point/tap, touch, or use Players / World tabs"
	TargetLabel.TextColor3 = Theme.Text
	TargetLabel.TextSize = 11
	TargetLabel.TextXAlignment = Enum.TextXAlignment.Left
	TargetLabel.TextTruncate = Enum.TextTruncate.AtEnd
	TargetLabel.Parent = TargetCard

	local StatusLabel = Instance.new("TextLabel")
	StatusLabel.Size = UDim2.new(1, -12, 0, 14)
	StatusLabel.Position = UDim2.fromOffset(6, 19)
	StatusLabel.BackgroundTransparency = 1
	StatusLabel.Font = Enum.Font.Gotham
	StatusLabel.Text = "0 Asset IDs captured"
	StatusLabel.TextColor3 = Theme.SubText
	StatusLabel.TextSize = 10
	StatusLabel.TextXAlignment = Enum.TextXAlignment.Left
	StatusLabel.TextTruncate = Enum.TextTruncate.AtEnd
	StatusLabel.Parent = TargetCard

	local SearchBox = Instance.new("TextBox")
	SearchBox.Size = UDim2.new(1, 0, 0, 24)
	SearchBox.Position = UDim2.fromOffset(0, 74)
	SearchBox.BackgroundColor3 = Theme.Input
	SearchBox.BorderSizePixel = 0
	SearchBox.ClearTextOnFocus = false
	SearchBox.Font = Enum.Font.Gotham
	SearchBox.PlaceholderText = "Search by name, ID, or category..."
	SearchBox.PlaceholderColor3 = Theme.Muted
	SearchBox.Text = ""
	SearchBox.TextColor3 = Theme.Text
	SearchBox.TextSize = 11
	SearchBox.TextXAlignment = Enum.TextXAlignment.Left
	SearchBox.Parent = InspectPage
	Util.corner(SearchBox, 6)
	Util.stroke(SearchBox, Theme.Stroke, 1, 0.35)
	local sp = Instance.new("UIPadding")
	sp.PaddingLeft = UDim.new(0, 8)
	sp.Parent = SearchBox

	local FilterRow = Instance.new("ScrollingFrame")
	FilterRow.Size = UDim2.new(1, 0, 0, 22)
	FilterRow.Position = UDim2.fromOffset(0, 104)
	FilterRow.BackgroundTransparency = 1
	FilterRow.BorderSizePixel = 0
	FilterRow.ScrollBarThickness = 0
	FilterRow.CanvasSize = UDim2.fromOffset(0, 0)
	FilterRow.AutomaticCanvasSize = Enum.AutomaticSize.X
	FilterRow.ScrollingDirection = Enum.ScrollingDirection.X
	FilterRow.Parent = InspectPage

	local fl = Instance.new("UIListLayout")
	fl.FillDirection = Enum.FillDirection.Horizontal
	fl.Padding = UDim.new(0, 4)
	fl.Parent = FilterRow

	local ResultsScroll = Instance.new("ScrollingFrame")
	ResultsScroll.Size = UDim2.new(1, 0, 1, -166)
	ResultsScroll.Position = UDim2.fromOffset(0, 130)
	ResultsScroll.BackgroundColor3 = Theme.Input
	ResultsScroll.BorderSizePixel = 0
	ResultsScroll.ScrollBarThickness = 4
	ResultsScroll.ScrollBarImageColor3 = Theme.Accent
	ResultsScroll.CanvasSize = UDim2.fromOffset(0, 0)
	ResultsScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	ResultsScroll.Parent = InspectPage
	Util.corner(ResultsScroll, 8)
	Util.stroke(ResultsScroll, Theme.Stroke, 1, 0.45)

	local lp = Instance.new("UIPadding")
	lp.PaddingTop = UDim.new(0, 5)
	lp.PaddingBottom = UDim.new(0, 5)
	lp.PaddingLeft = UDim.new(0, 5)
	lp.PaddingRight = UDim.new(0, 5)
	lp.Parent = ResultsScroll

	local rl = Instance.new("UIListLayout")
	rl.Padding = UDim.new(0, 5)
	rl.SortOrder = Enum.SortOrder.LayoutOrder
	rl.Parent = ResultsScroll

	local EmptyHint = Instance.new("TextLabel")
	EmptyHint.Size = UDim2.new(1, 0, 0, 52)
	EmptyHint.BackgroundTransparency = 1
	EmptyHint.Font = Enum.Font.Gotham
	EmptyHint.Text = "Click/tap or touch any object, or switch to\nPlayers, Sounds, or World tabs for quick scans."
	EmptyHint.TextColor3 = Theme.Muted
	EmptyHint.TextSize = 11
	EmptyHint.TextWrapped = true
	EmptyHint.Parent = ResultsScroll

	local function applyFilters()
		local group = FILTER_GROUPS[State.ActiveFilter]
		local q = State.SearchQuery:lower()
		local shown = 0
		for _, item in ipairs(State.ExtractedList) do
			local e = item.entry
			local catOk
			if group == nil then
				catOk = true
			elseif group == "STARRED" then
				catOk = (State.StarredSet[item.key] == true)
			else
				catOk = (group[e.Category] == true)
			end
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

	local filterButtons = {}
	for _, tabName in ipairs({ "All", "★", "Images", "Anims", "Meshes", "Audio", "Clothes" }) do
		local w = (tabName == "★") and 32 or 54
		local btn = Instance.new("TextButton")
		btn.Size = UDim2.fromOffset(w, 20)
		btn.BackgroundColor3 = (tabName == "All") and Theme.AccentDark or Theme.Surface
		btn.BorderSizePixel = 0
		btn.AutoButtonColor = false
		btn.Font = Enum.Font.GothamMedium
		btn.Text = tabName
		btn.TextColor3 = (tabName == "All") and Theme.Text or Theme.SubText
		btn.TextSize = 10
		btn.Parent = FilterRow
		Util.corner(btn, 5)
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

	local function getVisibleEntries()
		local out = {}
		for _, item in ipairs(State.ExtractedList) do
			if item.row and item.row.Visible then
				table.insert(out, item.entry)
			end
		end
		return out
	end

	local function clearResultsUI(preserveStarred)
		clearConnList(Conns.Watch)
		local kept = {}
		local keptSet = {}
		for _, item in ipairs(State.ExtractedList) do
			if preserveStarred and State.StarredSet[item.key] then
				table.insert(kept, item)
				keptSet[item.key] = true
			else
				if item.row and item.row.Parent then
					item.row:Destroy()
				end
			end
		end
		State.ExtractedList = kept
		State.ExtractedSet = keptSet
		EmptyHint.Visible = (#kept == 0)
		StatusLabel.Text = string.format("%d Asset IDs captured", #kept)
	end

	-- Bottom Action Bar on Inspect Tab
	local BottomBar = Instance.new("Frame")
	BottomBar.Size = UDim2.new(1, 0, 0, 28)
	BottomBar.Position = UDim2.new(0, 0, 1, -30)
	BottomBar.BackgroundTransparency = 1
	BottomBar.Parent = InspectPage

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
		btn.TextSize = 10
		btn.Parent = BottomBar
		Util.corner(btn, 6)
		btn.MouseButton1Click:Connect(onClick)
		return btn
	end

	makeActionBtn("Copy All", 0.00, 0.25, Theme.AccentDark, function()
		local list = getVisibleEntries()
		if #list == 0 then showToast("Nothing to copy") return end
		local lines = {}
		for _, e in ipairs(list) do
			table.insert(lines, string.format("[%s] %s.%s = %s", e.Category, e.InstanceName, e.Property, e.Uri))
		end
		local payload = table.concat(lines, "\n")
		if Util.copyToClipboard(payload) then
			showToast("Copied " .. tostring(#lines) .. " asset IDs")
		else
			print("=== Asset ID Extractor ===\n" .. payload)
			showToast("Printed " .. tostring(#lines) .. " IDs to console")
		end
	end)

	makeActionBtn("Copy Lua", 0.25, 0.25, Theme.Purple, function()
		local list = getVisibleEntries()
		if #list == 0 then showToast("Nothing to export") return end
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

	makeActionBtn("Save File", 0.50, 0.26, Theme.CardHover, function()
		local list = getVisibleEntries()
		if #list == 0 then showToast("Nothing to save") return end
		local lines = { "-- Exported by Asset ID Extractor PRO", "local AssetIds = {" }
		for _, e in ipairs(list) do
			table.insert(lines, string.format('\t"%s", -- [%s] %s.%s', e.Uri, e.Category, e.InstanceName, e.Property))
		end
		table.insert(lines, "}")
		local fname = "AssetIds_" .. tostring(game.PlaceId) .. ".lua"
		if Util.writeFileSafe(fname, table.concat(lines, "\n")) then
			showToast("Saved " .. fname .. " to workspace")
		else
			showToast("Executor does not support writefile")
		end
	end)

	makeActionBtn("Clear", 0.76, 0.24, Color3.fromRGB(150, 44, 56), function()
		clearResultsUI(true)
		showToast("Cleared (kept ★ starred)")
	end)

	-- Result Card Builder (with thumbnail zoom, audio preview, star bookmark, copy ID/URI)
	local function addEntryRow(entry, key)
		EmptyHint.Visible = false
		local hasPreview = IMAGE_PREVIEW_CATS[entry.Category] == true
		local isAudio = (entry.Category == "Sound")
		local leftOffset = (hasPreview or isAudio) and 46 or 8

		local row = Instance.new("Frame")
		row.Size = UDim2.new(1, 0, 0, 48)
		row.BackgroundColor3 = Theme.Card
		row.BorderSizePixel = 0
		row.Parent = ResultsScroll
		Util.corner(row, 7)
		Util.stroke(row, Theme.Stroke, 1, 0.55)

		if hasPreview then
			local thumbBtn = Instance.new("ImageButton")
			thumbBtn.Size = UDim2.fromOffset(34, 34)
			thumbBtn.Position = UDim2.fromOffset(6, 7)
			thumbBtn.BackgroundColor3 = Theme.Input
			thumbBtn.BorderSizePixel = 0
			thumbBtn.ScaleType = Enum.ScaleType.Fit
			thumbBtn.Image = entry.Uri
			if entry.RectSize and (entry.RectSize.X > 0 or entry.RectSize.Y > 0) then
				thumbBtn.ImageRectSize = entry.RectSize
			end
			thumbBtn.Parent = row
			Util.corner(thumbBtn, 5)
			thumbBtn.MouseButton1Click:Connect(function()
				openPreviewModal(entry)
			end)
		elseif isAudio then
			local playBtn = Instance.new("TextButton")
			playBtn.Size = UDim2.fromOffset(34, 34)
			playBtn.Position = UDim2.fromOffset(6, 7)
			playBtn.BackgroundColor3 = Color3.fromRGB(58, 36, 26)
			playBtn.BorderSizePixel = 0
			playBtn.Font = Enum.Font.GothamBold
			playBtn.Text = "▶"
			playBtn.TextColor3 = Color3.fromRGB(245, 145, 90)
			playBtn.TextSize = 14
			playBtn.Parent = row
			Util.corner(playBtn, 6)
			playBtn.MouseButton1Click:Connect(function()
				local playing = togglePreviewAudio(entry.Uri, function()
					if playBtn.Parent then playBtn.Text = "▶" end
				end)
				playBtn.Text = playing and "■" or "▶"
				showToast(playing and ("Playing " .. entry.Id) or "Stopped preview")
			end)
		end

		local badge = Instance.new("TextLabel")
		badge.Size = UDim2.fromOffset(52, 16)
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
		metaLabel.Size = UDim2.new(1, -(leftOffset + 82), 0, 16)
		metaLabel.Position = UDim2.fromOffset(leftOffset + 57, 5)
		metaLabel.BackgroundTransparency = 1
		metaLabel.Font = Enum.Font.Gotham
		metaLabel.Text = metaText
		metaLabel.TextColor3 = Theme.SubText
		metaLabel.TextSize = 10
		metaLabel.TextXAlignment = Enum.TextXAlignment.Left
		metaLabel.TextTruncate = Enum.TextTruncate.AtEnd
		metaLabel.Parent = row

		-- Star Bookmark Button
		local starBtn = Instance.new("TextButton")
		starBtn.Size = UDim2.fromOffset(20, 16)
		starBtn.Position = UDim2.new(1, -24, 0, 5)
		starBtn.BackgroundTransparency = 1
		starBtn.Font = Enum.Font.GothamBold
		starBtn.Text = State.StarredSet[key] and "★" or "☆"
		starBtn.TextColor3 = State.StarredSet[key] and Theme.Gold or Theme.Muted
		starBtn.TextSize = 13
		starBtn.Parent = row
		starBtn.MouseButton1Click:Connect(function()
			if State.StarredSet[key] then
				State.StarredSet[key] = nil
				starBtn.Text = "☆"
				starBtn.TextColor3 = Theme.Muted
			else
				State.StarredSet[key] = true
				starBtn.Text = "★"
				starBtn.TextColor3 = Theme.Gold
				showToast("Starred " .. entry.Id)
			end
			if State.ActiveFilter == "★" then
				applyFilters()
			end
		end)

		local idBox = Instance.new("TextBox")
		idBox.Size = UDim2.new(1, -(leftOffset + 96), 0, 19)
		idBox.Position = UDim2.fromOffset(leftOffset, 24)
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
		copyIdBtn.Size = UDim2.fromOffset(40, 19)
		copyIdBtn.Position = UDim2.new(1, -88, 0, 24)
		copyIdBtn.BackgroundColor3 = Theme.AccentDark
		copyIdBtn.BorderSizePixel = 0
		copyIdBtn.Font = Enum.Font.GothamBold
		copyIdBtn.Text = "ID"
		copyIdBtn.TextColor3 = Theme.Text
		copyIdBtn.TextSize = 10
		copyIdBtn.Parent = row
		Util.corner(copyIdBtn, 5)

		local copyUriBtn = Instance.new("TextButton")
		copyUriBtn.Size = UDim2.fromOffset(40, 19)
		copyUriBtn.Position = UDim2.new(1, -44, 0, 24)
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

	-- ========================================================================
	-- Extraction Engine
	-- ========================================================================
	local function recordEntry(entry)
		local key = entry.Id .. "|" .. entry.Category .. "|" .. entry.Property
		if State.ExtractedSet[key] then
			return false
		end
		State.ExtractedSet[key] = true
		local row = addEntryRow(entry, key)
		table.insert(State.ExtractedList, { entry = entry, row = row, key = key })
		applyFilters()
		return true
	end

	local function resolveTargetRoot(part)
		if not part or not part.Parent then return part end
		if not State.ScanModel then return part end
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
			local ok, descendants = pcall(function() return container:GetDescendants() end)
			if ok and type(descendants) == "table" then
				for _, inst in ipairs(descendants) do
					if (inst:IsA("BillboardGui") or inst:IsA("SurfaceGui")) and inst.Name ~= GUI_NAME then
						local okAd, adornee = pcall(function() return inst.Adornee end)
						if okAd and adornee and (adornee == root or adornee:IsDescendantOf(root)) then
							table.insert(matched, inst)
						end
					end
				end
			end
		end
		return matched
	end

	local function inspectSingleInstance(inst, watchedImages)
		local propList = CLASS_ASSET_PROPS[inst.ClassName]
		local fullPath = nil
		local function getPath()
			if not fullPath then
				local okP, fp = pcall(function() return inst:GetFullName() end)
				fullPath = okP and fp or inst.Name
			end
			return fullPath
		end

		if propList then
			for _, spec in ipairs(propList) do
				local propName, category = spec[1], spec[2]
				local ok, val = pcall(function() return inst[propName] end)
				if ok and val ~= nil then
					local id, uri = Util.parseAssetId(val)
					if id then
						local note = ""
						local rectSize = nil
						if inst:IsA("ImageLabel") or inst:IsA("ImageButton") then
							local okRect, rs = pcall(function() return inst.ImageRectSize end)
							if okRect and typeof(rs) == "Vector2" and (rs.X > 0 or rs.Y > 0) then
								category = "Sprite"
								rectSize = rs
								note = string.format("%dx%d", math.floor(rs.X), math.floor(rs.Y))
							end
						end
						recordEntry({
							Id = id, Uri = uri, Category = category,
							Property = propName, InstanceName = inst.Name,
							ClassName = inst.ClassName, Note = note,
							RectSize = rectSize, FullPath = getPath(),
						})
					end
				end
			end
		end

		if (inst:IsA("ImageLabel") or inst:IsA("ImageButton")) and watchedImages and not watchedImages[inst] then
			watchedImages[inst] = true
			local okSig, conn = pcall(function()
				return inst:GetPropertyChangedSignal("Image"):Connect(function()
					if not State.Running then return end
					local ok, val = pcall(function() return inst.Image end)
					if ok and val then
						local id, uri = Util.parseAssetId(val)
						if id then
							recordEntry({
								Id = id, Uri = uri, Category = "ImgAnim",
								Property = "ImageFrame", InstanceName = inst.Name,
								ClassName = inst.ClassName, Note = "live frame",
								FullPath = getPath(),
							})
						end
					end
				end)
			end)
			if okSig and conn then
				table.insert(Conns.Watch, conn)
			end
		end

		if inst:IsA("Animator") then
			local ok, tracks = pcall(function() return inst:GetPlayingAnimationTracks() end)
			if ok and type(tracks) == "table" then
				for _, track in ipairs(tracks) do
					local anim = track and track.Animation
					if anim then
						local id, uri = Util.parseAssetId(anim.AnimationId)
						if id then
							recordEntry({
								Id = id, Uri = uri, Category = "Anim",
								Property = "PlayingTrack", InstanceName = anim.Name,
								ClassName = anim.ClassName, FullPath = getPath(),
							})
						end
					end
				end
			end
			-- Live watch newly triggered emotes/animations on this Animator
			local okAp, conn = pcall(function()
				return inst.AnimationPlayed:Connect(function(track)
					if not State.Running then return end
					local anim = track and track.Animation
					if anim then
						local id, uri = Util.parseAssetId(anim.AnimationId)
						if id then
							recordEntry({
								Id = id, Uri = uri, Category = "Anim",
								Property = "LiveEmote", InstanceName = anim.Name,
								ClassName = anim.ClassName, Note = "played",
								FullPath = getPath(),
							})
						end
					end
				end)
			end)
			if okAp and conn then
				table.insert(Conns.Watch, conn)
			end
		end
	end

	local function inspectRoot(root, sourceTag)
		if not root then return end
		TargetLabel.Text = string.format("[%s] %s (%s)", sourceTag, root.Name, root.ClassName)
		if not State.KeepHistory then
			clearResultsUI(true)
		end

		local watchedImages = {}
		local before = #State.ExtractedList

		inspectSingleInstance(root, watchedImages)
		if State.ScanModel then
			local ok, descs = pcall(function() return root:GetDescendants() end)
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
			local ok, descs = pcall(function() return gui:GetDescendants() end)
			if ok and type(descs) == "table" then
				for _, desc in ipairs(descs) do
					inspectSingleInstance(desc, watchedImages)
				end
			end
		end

		local foundNow = #State.ExtractedList - before
		if foundNow == 0 and #State.ExtractedList == 0 then
			StatusLabel.Text = "No Asset IDs on " .. root.Name
		elseif #Conns.Watch > 0 then
			StatusLabel.Text = string.format("%d IDs — watching live frames/anims", #State.ExtractedList)
		end
	end

	local function inspectPart(part, sourceTag)
		if not part or not part:IsA("BasePart") or part:IsA("Terrain") then return end
		local myChar = LocalPlayer.Character
		if myChar and part:IsDescendantOf(myChar) then return end
		inspectRoot(resolveTargetRoot(part), sourceTag)
	end

	-- ========================================================================
	-- TAB 2: PLAYERS PAGE (One-Click Player Avatar, Emotes & Nametag Scanner)
	-- ========================================================================
	local PlayersPage = TabPages.Players

	local plrTop = Instance.new("Frame")
	plrTop.Size = UDim2.new(1, 0, 0, 26)
	plrTop.BackgroundTransparency = 1
	plrTop.Parent = PlayersPage

	local plrHint = Instance.new("TextLabel")
	plrHint.Size = UDim2.new(1, -80, 1, 0)
	plrHint.BackgroundTransparency = 1
	plrHint.Font = Enum.Font.Gotham
	plrHint.Text = "Inspect any player's outfit, emotes & tags:"
	plrHint.TextColor3 = Theme.SubText
	plrHint.TextSize = 10
	plrHint.TextXAlignment = Enum.TextXAlignment.Left
	plrHint.Parent = plrTop

	local refreshPlrBtn = Instance.new("TextButton")
	refreshPlrBtn.Size = UDim2.fromOffset(72, 24)
	refreshPlrBtn.Position = UDim2.new(1, -72, 0, 1)
	refreshPlrBtn.BackgroundColor3 = Theme.AccentDark
	refreshPlrBtn.BorderSizePixel = 0
	refreshPlrBtn.Font = Enum.Font.GothamBold
	refreshPlrBtn.Text = "Refresh"
	refreshPlrBtn.TextColor3 = Theme.Text
	refreshPlrBtn.TextSize = 10
	refreshPlrBtn.Parent = plrTop
	Util.corner(refreshPlrBtn, 6)

	local PlayersScroll = Instance.new("ScrollingFrame")
	PlayersScroll.Size = UDim2.new(1, 0, 1, -32)
	PlayersScroll.Position = UDim2.fromOffset(0, 30)
	PlayersScroll.BackgroundColor3 = Theme.Input
	PlayersScroll.BorderSizePixel = 0
	PlayersScroll.ScrollBarThickness = 4
	PlayersScroll.ScrollBarImageColor3 = Theme.Accent
	PlayersScroll.CanvasSize = UDim2.fromOffset(0, 0)
	PlayersScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	PlayersScroll.Parent = PlayersPage
	Util.corner(PlayersScroll, 8)
	Util.stroke(PlayersScroll, Theme.Stroke, 1, 0.45)

	local ppad = Instance.new("UIPadding")
	ppad.PaddingTop = UDim.new(0, 5)
	ppad.PaddingBottom = UDim.new(0, 5)
	ppad.PaddingLeft = UDim.new(0, 5)
	ppad.PaddingRight = UDim.new(0, 5)
	ppad.Parent = PlayersScroll
	local playout = Instance.new("UIListLayout")
	playout.Padding = UDim.new(0, 5)
	playout.Parent = PlayersScroll

	local function inspectPlayerFull(plr)
		switchTab("Inspect")
		local prevModel = State.ScanModel
		State.ScanModel = true
		if plr.Character then
			inspectRoot(plr.Character, "Player")
		else
			if not State.KeepHistory then clearResultsUI(true) end
			TargetLabel.Text = "[Player] " .. plr.Name .. " (Description)"
		end
		State.ScanModel = prevModel

		-- Also pull HumanoidDescription IDs (avatar bundles, animations, clothing, accessories)
		spawnFn(function()
			local ok, desc = pcall(function()
				return Players:GetHumanoidDescriptionFromUserId(plr.UserId)
			end)
			if not ok or not desc then return end
			local descProps = {
				{ "Shirt", "Shirt" }, { "Pants", "Pants" }, { "GraphicTShirt", "T-Shirt" },
				{ "Face", "Avatar" }, { "Head", "Avatar" }, { "Torso", "Avatar" },
				{ "LeftArm", "Avatar" }, { "RightArm", "Avatar" }, { "LeftLeg", "Avatar" }, { "RightLeg", "Avatar" },
				{ "IdleAnimation", "Anim" }, { "WalkAnimation", "Anim" }, { "RunAnimation", "Anim" },
				{ "JumpAnimation", "Anim" }, { "FallAnimation", "Anim" }, { "ClimbAnimation", "Anim" }, { "SwimAnimation", "Anim" },
			}
			for _, spec in ipairs(descProps) do
				local okV, val = pcall(function() return desc[spec[1]] end)
				if okV and val and tostring(val) ~= "0" then
					local id, uri = Util.parseAssetId(val)
					if id then
						recordEntry({
							Id = id, Uri = uri, Category = spec[2],
							Property = spec[1], InstanceName = plr.Name,
							ClassName = "HumanoidDescription", Note = "avatar",
						})
					end
				end
			end
			for _, accProp in ipairs({ "HatAccessory", "HairAccessory", "FaceAccessory", "NeckAccessory", "ShouldersAccessory", "FrontAccessory", "BackAccessory", "WaistAccessory" }) do
				local okA, rawList = pcall(function() return desc[accProp] end)
				if okA and type(rawList) == "string" and rawList ~= "" then
					for num in rawList:gmatch("(%d+)") do
						if num ~= "0" then
							recordEntry({
								Id = num, Uri = "rbxassetid://" .. num, Category = "Avatar",
								Property = accProp, InstanceName = plr.Name,
								ClassName = "Accessory", Note = "UGC/Hat",
							})
						end
					end
				end
			end
			pcall(function() desc:Destroy() end)
			showToast("Scanned " .. plr.Name .. " (" .. tostring(#State.ExtractedList) .. " IDs)")
		end)
	end

	local function refreshPlayersList()
		for _, ch in ipairs(PlayersScroll:GetChildren()) do
			if ch:IsA("Frame") then ch:Destroy() end
		end
		for _, plr in ipairs(Players:GetPlayers()) do
			local row = Instance.new("Frame")
			row.Size = UDim2.new(1, 0, 0, 36)
			row.BackgroundColor3 = Theme.Card
			row.BorderSizePixel = 0
			row.Parent = PlayersScroll
			Util.corner(row, 7)

			local lbl = Instance.new("TextLabel")
			lbl.Size = UDim2.new(1, -92, 1, 0)
			lbl.Position = UDim2.fromOffset(10, 0)
			lbl.BackgroundTransparency = 1
			lbl.Font = Enum.Font.GothamMedium
			lbl.Text = (plr == LocalPlayer and "★ " or "") .. plr.DisplayName .. " (@" .. plr.Name .. ")"
			lbl.TextColor3 = Theme.Text
			lbl.TextSize = 11
			lbl.TextXAlignment = Enum.TextXAlignment.Left
			lbl.TextTruncate = Enum.TextTruncate.AtEnd
			lbl.Parent = row

			local btn = Instance.new("TextButton")
			btn.Size = UDim2.fromOffset(74, 24)
			btn.Position = UDim2.new(1, -80, 0.5, -12)
			btn.BackgroundColor3 = Theme.AccentDark
			btn.BorderSizePixel = 0
			btn.Font = Enum.Font.GothamBold
			btn.Text = "Inspect"
			btn.TextColor3 = Theme.Text
			btn.TextSize = 10
			btn.Parent = row
			Util.corner(btn, 6)
			btn.MouseButton1Click:Connect(function()
				inspectPlayerFull(plr)
			end)
		end
	end

	refreshPlrBtn.MouseButton1Click:Connect(refreshPlayersList)
	refreshPlayersList()

	-- ========================================================================
	-- TAB 3: SOUNDS PAGE (Live Audio Sniffer + Client Preview)
	-- ========================================================================
	local SoundsPage = TabPages.Sounds

	local sndTop = Instance.new("Frame")
	sndTop.Size = UDim2.new(1, 0, 0, 26)
	sndTop.BackgroundTransparency = 1
	sndTop.Parent = SoundsPage

	local scanPlaySndBtn = Instance.new("TextButton")
	scanPlaySndBtn.Size = UDim2.new(0.49, -2, 1, 0)
	scanPlaySndBtn.BackgroundColor3 = Theme.AccentDark
	scanPlaySndBtn.BorderSizePixel = 0
	scanPlaySndBtn.Font = Enum.Font.GothamBold
	scanPlaySndBtn.Text = "Playing Sounds"
	scanPlaySndBtn.TextColor3 = Theme.Text
	scanPlaySndBtn.TextSize = 10
	scanPlaySndBtn.Parent = sndTop
	Util.corner(scanPlaySndBtn, 6)

	local scanAllSndBtn = Instance.new("TextButton")
	scanAllSndBtn.Size = UDim2.new(0.49, -2, 1, 0)
	scanAllSndBtn.Position = UDim2.new(0.51, 2, 0, 0)
	scanAllSndBtn.BackgroundColor3 = Theme.CardHover
	scanAllSndBtn.BorderSizePixel = 0
	scanAllSndBtn.Font = Enum.Font.GothamBold
	scanAllSndBtn.Text = "All Map Sounds"
	scanAllSndBtn.TextColor3 = Theme.Text
	scanAllSndBtn.TextSize = 10
	scanAllSndBtn.Parent = sndTop
	Util.corner(scanAllSndBtn, 6)

	local SoundsScroll = Instance.new("ScrollingFrame")
	SoundsScroll.Size = UDim2.new(1, 0, 1, -32)
	SoundsScroll.Position = UDim2.fromOffset(0, 30)
	SoundsScroll.BackgroundColor3 = Theme.Input
	SoundsScroll.BorderSizePixel = 0
	SoundsScroll.ScrollBarThickness = 4
	SoundsScroll.ScrollBarImageColor3 = Theme.Accent
	SoundsScroll.CanvasSize = UDim2.fromOffset(0, 0)
	SoundsScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	SoundsScroll.Parent = SoundsPage
	Util.corner(SoundsScroll, 8)
	Util.stroke(SoundsScroll, Theme.Stroke, 1, 0.45)

	local spad = Instance.new("UIPadding")
	spad.PaddingTop = UDim.new(0, 5)
	spad.PaddingBottom = UDim.new(0, 5)
	spad.PaddingLeft = UDim.new(0, 5)
	spad.PaddingRight = UDim.new(0, 5)
	spad.Parent = SoundsScroll
	local slayout = Instance.new("UIListLayout")
	slayout.Padding = UDim.new(0, 5)
	slayout.Parent = SoundsScroll

	local function populateSounds(onlyPlaying)
		for _, ch in ipairs(SoundsScroll:GetChildren()) do
			if ch:IsA("Frame") then ch:Destroy() end
		end
		local seenIds = {}
		local count = 0
		for _, root in ipairs({ workspace, SoundService }) do
			local ok, descs = pcall(function() return root:GetDescendants() end)
			if ok and type(descs) == "table" then
				for _, inst in ipairs(descs) do
					if inst:IsA("Sound") and inst.Name ~= "AssetExtractor_Preview" then
						local okP, isPlaying = pcall(function() return inst.IsPlaying end)
						if (not onlyPlaying) or (okP and isPlaying) then
							local id, uri = Util.parseAssetId(inst.SoundId)
							if id and not seenIds[id] then
								seenIds[id] = true
								count = count + 1
								local row = Instance.new("Frame")
								row.Size = UDim2.new(1, 0, 0, 40)
								row.BackgroundColor3 = Theme.Card
								row.BorderSizePixel = 0
								row.Parent = SoundsScroll
								Util.corner(row, 7)

								local playBtn = Instance.new("TextButton")
								playBtn.Size = UDim2.fromOffset(28, 28)
								playBtn.Position = UDim2.fromOffset(6, 6)
								playBtn.BackgroundColor3 = Color3.fromRGB(58, 36, 26)
								playBtn.BorderSizePixel = 0
								playBtn.Font = Enum.Font.GothamBold
								playBtn.Text = "▶"
								playBtn.TextColor3 = Color3.fromRGB(245, 145, 90)
								playBtn.TextSize = 12
								playBtn.Parent = row
								Util.corner(playBtn, 6)
								playBtn.MouseButton1Click:Connect(function()
									local playing = togglePreviewAudio(uri, function()
										if playBtn.Parent then playBtn.Text = "▶" end
									end)
									playBtn.Text = playing and "■" or "▶"
								end)

								local nameLbl = Instance.new("TextLabel")
								nameLbl.Size = UDim2.new(1, -130, 0, 16)
								nameLbl.Position = UDim2.fromOffset(40, 4)
								nameLbl.BackgroundTransparency = 1
								nameLbl.Font = Enum.Font.GothamMedium
								nameLbl.Text = (isPlaying and "🔊 " or "") .. inst.Name
								nameLbl.TextColor3 = Theme.Text
								nameLbl.TextSize = 10
								nameLbl.TextXAlignment = Enum.TextXAlignment.Left
								nameLbl.TextTruncate = Enum.TextTruncate.AtEnd
								nameLbl.Parent = row

								local idLbl = Instance.new("TextLabel")
								idLbl.Size = UDim2.new(1, -130, 0, 15)
								idLbl.Position = UDim2.fromOffset(40, 21)
								idLbl.BackgroundTransparency = 1
								idLbl.Font = Enum.Font.Code
								idLbl.Text = id
								idLbl.TextColor3 = Theme.Green
								idLbl.TextSize = 10
								idLbl.TextXAlignment = Enum.TextXAlignment.Left
								idLbl.Parent = row

								local cBtn = Instance.new("TextButton")
								cBtn.Size = UDim2.fromOffset(40, 24)
								cBtn.Position = UDim2.new(1, -86, 0.5, -12)
								cBtn.BackgroundColor3 = Theme.AccentDark
								cBtn.BorderSizePixel = 0
								cBtn.Font = Enum.Font.GothamBold
								cBtn.Text = "ID"
								cBtn.TextColor3 = Theme.Text
								cBtn.TextSize = 10
								cBtn.Parent = row
								Util.corner(cBtn, 5)
								cBtn.MouseButton1Click:Connect(function()
									if Util.copyToClipboard(id) then showToast("Copied Sound ID: " .. id) end
								end)

								local uBtn = Instance.new("TextButton")
								uBtn.Size = UDim2.fromOffset(40, 24)
								uBtn.Position = UDim2.new(1, -43, 0.5, -12)
								uBtn.BackgroundColor3 = Theme.CardHover
								uBtn.BorderSizePixel = 0
								uBtn.Font = Enum.Font.GothamBold
								uBtn.Text = "URI"
								uBtn.TextColor3 = Theme.Text
								uBtn.TextSize = 10
								uBtn.Parent = row
								Util.corner(uBtn, 5)
								uBtn.MouseButton1Click:Connect(function()
									if Util.copyToClipboard(uri) then showToast("Copied Sound URI") end
								end)
							end
						end
					end
				end
			end
		end
		showToast(string.format("Found %d %s sounds", count, onlyPlaying and "playing" or "total"))
	end

	scanPlaySndBtn.MouseButton1Click:Connect(function() populateSounds(true) end)
	scanAllSndBtn.MouseButton1Click:Connect(function() populateSounds(false) end)

	-- ========================================================================
	-- TAB 4: WORLD PAGE (One-Click Environment, Tags, UI, Anims & Deep Map Scan)
	-- ========================================================================
	local WorldPage = TabPages.World

	local wLayout = Instance.new("UIListLayout")
	wLayout.Padding = UDim.new(0, 7)
	wLayout.Parent = WorldPage

	local function makeWorldCard(title, subtitle, accentColor, onClick)
		local btn = Instance.new("TextButton")
		btn.Size = UDim2.new(1, 0, 0, 48)
		btn.BackgroundColor3 = Theme.Card
		btn.BorderSizePixel = 0
		btn.AutoButtonColor = false
		btn.Text = ""
		btn.Parent = WorldPage
		Util.corner(btn, 8)
		Util.stroke(btn, Theme.Stroke, 1, 0.35)

		local strip = Instance.new("Frame")
		strip.Size = UDim2.new(0, 4, 1, -12)
		strip.Position = UDim2.fromOffset(6, 6)
		strip.BackgroundColor3 = accentColor
		strip.BorderSizePixel = 0
		strip.Parent = btn
		Util.corner(strip, 2)

		local t1 = Instance.new("TextLabel")
		t1.Size = UDim2.new(1, -24, 0, 19)
		t1.Position = UDim2.fromOffset(18, 6)
		t1.BackgroundTransparency = 1
		t1.Font = Enum.Font.GothamBold
		t1.Text = title
		t1.TextColor3 = Theme.Text
		t1.TextSize = 12
		t1.TextXAlignment = Enum.TextXAlignment.Left
		t1.Parent = btn

		local t2 = Instance.new("TextLabel")
		t2.Size = UDim2.new(1, -24, 0, 16)
		t2.Position = UDim2.fromOffset(18, 25)
		t2.BackgroundTransparency = 1
		t2.Font = Enum.Font.Gotham
		t2.Text = subtitle
		t2.TextColor3 = Theme.SubText
		t2.TextSize = 10
		t2.TextXAlignment = Enum.TextXAlignment.Left
		t2.TextTruncate = Enum.TextTruncate.AtEnd
		t2.Parent = btn

		btn.MouseEnter:Connect(function() Util.tween(btn, 0.12, { BackgroundColor3 = Theme.CardHover }) end)
		btn.MouseLeave:Connect(function() Util.tween(btn, 0.12, { BackgroundColor3 = Theme.Card }) end)
		btn.MouseButton1Click:Connect(onClick)
	end

	makeWorldCard("Scan All Overhead Nametags", "Grabs BillboardGui sprites & watches live animated frames", Theme.Purple, function()
		switchTab("Inspect")
		if not State.KeepHistory then clearResultsUI(true) end
		TargetLabel.Text = "[World] All Overhead BillboardGuis (watching)"
		local watched = {}
		local roots = Util.getGuiContainers()
		table.insert(roots, workspace)
		for _, container in ipairs(roots) do
			local ok, descs = pcall(function() return container:GetDescendants() end)
			if ok and type(descs) == "table" then
				for _, inst in ipairs(descs) do
					if inst:IsA("BillboardGui") and inst.Name ~= GUI_NAME then
						local okD, gd = pcall(function() return inst:GetDescendants() end)
						if okD and type(gd) == "table" then
							for _, d in ipairs(gd) do
								if d:IsA("ImageLabel") or d:IsA("ImageButton") or d:IsA("VideoFrame") then
									inspectSingleInstance(d, watched)
								end
							end
						end
					end
				end
			end
		end
		showToast("Scanned nametags (" .. tostring(#State.ExtractedList) .. " IDs)")
	end)

	makeWorldCard("Scan Skybox & Lighting", "Extracts Sky textures, Sun/Moon & Lighting assets", Theme.Accent, function()
		switchTab("Inspect")
		if not State.KeepHistory then clearResultsUI(true) end
		TargetLabel.Text = "[World] Sky & Lighting"
		local ok, descs = pcall(function() return Lighting:GetDescendants() end)
		if ok and type(descs) == "table" then
			for _, d in ipairs(descs) do
				inspectSingleInstance(d, nil)
			end
		end
		showToast("Scanned Lighting (" .. tostring(#State.ExtractedList) .. " IDs)")
	end)

	makeWorldCard("Scan All Game UI Icons", "Extracts ImageLabels, Buttons & Sprites in PlayerGui", Theme.Green, function()
		switchTab("Inspect")
		if not State.KeepHistory then clearResultsUI(true) end
		TargetLabel.Text = "[World] Game PlayerGui Images"
		local watched = {}
		local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
		if pg then
			for _, child in ipairs(pg:GetChildren()) do
				if child.Name ~= GUI_NAME then
					for _, d in ipairs(child:GetDescendants()) do
						if d:IsA("ImageLabel") or d:IsA("ImageButton") or d:IsA("VideoFrame") then
							inspectSingleInstance(d, watched)
						end
					end
				end
			end
		end
		showToast("Scanned Game UI (" .. tostring(#State.ExtractedList) .. " IDs)")
	end)

	makeWorldCard("Scan All Playing Animations", "Captures live Animation IDs from every player & NPC", Color3.fromRGB(218, 96, 172), function()
		switchTab("Inspect")
		if not State.KeepHistory then clearResultsUI(true) end
		TargetLabel.Text = "[World] All Live Playing Animations"
		local ok, descs = pcall(function() return workspace:GetDescendants() end)
		if ok and type(descs) == "table" then
			for _, d in ipairs(descs) do
				if d:IsA("Animator") then
					inspectSingleInstance(d, nil)
				end
			end
		end
		showToast("Captured live animations (" .. tostring(#State.ExtractedList) .. " IDs)")
	end)

	makeWorldCard("Deep Workspace Scan (Lag-Free)", "Chunked scan of entire map (Meshes, Decals, Textures, VFX)", Theme.Gold, function()
		if State.DeepScanning then
			showToast("Deep scan already running...")
			return
		end
		State.DeepScanning = true
		switchTab("Inspect")
		if not State.KeepHistory then clearResultsUI(true) end
		TargetLabel.Text = "[World] Deep Workspace Scan (running...)"
		spawnFn(function()
			local ok, descs = pcall(function() return workspace:GetDescendants() end)
			if ok and type(descs) == "table" then
				local total = #descs
				for i, d in ipairs(descs) do
					if not State.Running then break end
					if CLASS_ASSET_PROPS[d.ClassName] then
						inspectSingleInstance(d, nil)
					end
					if i % 300 == 0 then
						StatusLabel.Text = string.format("Scanning %d / %d (%d IDs)...", i, total, #State.ExtractedList)
						waitFn()
					end
				end
			end
			State.DeepScanning = false
			TargetLabel.Text = "[World] Deep Workspace Scan (done)"
			applyFilters()
			showToast("Deep scan complete (" .. tostring(#State.ExtractedList) .. " IDs)")
		end)
	end)

	-- ========================================================================
	-- Raycast Pointer (PC Mouse & Mobile TouchTapInWorld)
	-- ========================================================================
	local function raycastAtPos(screenX, screenY, useViewportCoords)
		local camera = workspace.CurrentCamera
		if not camera then return nil end
		local ray = useViewportCoords
			and camera:ViewportPointToRay(screenX, screenY)
			or camera:ScreenPointToRay(screenX, screenY)
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		local ignoreList = {}
		if LocalPlayer.Character then table.insert(ignoreList, LocalPlayer.Character) end
		params.FilterDescendantsInstances = ignoreList
		params.IgnoreWater = true
		local result = workspace:Raycast(ray.Origin, ray.Direction * 1000, params)
		return result and result.Instance or nil
	end

	trackConn(RunService.RenderStepped:Connect(function()
		if not State.Running or not State.PointEnabled or State.Minimized or State.ActiveTab ~= "Inspect" then
			HoverBox.Adornee = nil
			return
		end
		if UserInputService.TouchEnabled and not UserInputService.MouseEnabled then
			HoverBox.Adornee = nil
			return
		end
		local mousePos = UserInputService:GetMouseLocation()
		local hit = raycastAtPos(mousePos.X, mousePos.Y, true)
		if hit and hit:IsA("BasePart") and not hit:IsA("Terrain") then
			HoverBox.Adornee = State.ScanModel and resolveTargetRoot(hit) or hit
		else
			HoverBox.Adornee = nil
		end
	end))

	trackConn(UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if gameProcessed or not State.Running then return end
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
			if processedByUI or not State.Running or not State.PointEnabled then return end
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
		clearConnList(Conns.Touch)
		if not character then return end
		local function hookPart(part)
			if not part:IsA("BasePart") then return end
			local conn = part.Touched:Connect(function(hitPart)
				if not State.Running or not State.TouchEnabled then return end
				if not hitPart or not hitPart:IsA("BasePart") or hitPart:IsA("Terrain") then return end
				if hitPart:IsDescendantOf(character) then return end
				local root = resolveTargetRoot(hitPart)
				local now = clockFn()
				local last = State.TouchCooldowns[root]
				if last and (now - last) < 1.5 then return end
				State.TouchCooldowns[root] = now
				inspectPart(hitPart, "Touch")
			end)
			table.insert(Conns.Touch, conn)
		end
		for _, desc in ipairs(character:GetDescendants()) do hookPart(desc) end
		table.insert(Conns.Touch, character.DescendantAdded:Connect(hookPart))
	end

	if LocalPlayer.Character then bindCharacterTouch(LocalPlayer.Character) end
	trackConn(LocalPlayer.CharacterAdded:Connect(bindCharacterTouch))

	-- ========================================================================
	-- Smooth Clamped Dragging & Minimize / Close
	-- ========================================================================
	local function makeDraggable(handle, targetFrame)
		local dragging, moved = false, false
		local dragInput, dragStart, startPos
		trackConn(handle.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = true
				moved = false
				dragStart = input.Position
				startPos = targetFrame.Position
				input.Changed:Connect(function()
					if input.UserInputState == Enum.UserInputState.End then dragging = false end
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
				if delta.Magnitude > 5 then moved = true end
				local screen = (workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize) or Vector2.new(1280, 720)
				local absSize = targetFrame.AbsoluteSize
				local newX = math.clamp(startPos.X.Scale * screen.X + startPos.X.Offset + delta.X, 4, math.max(4, screen.X - absSize.X - 4))
				local newY = math.clamp(startPos.Y.Scale * screen.Y + startPos.Y.Offset + delta.Y, 4, math.max(4, screen.Y - absSize.Y - 4))
				targetFrame.Position = UDim2.fromOffset(math.floor(newX), math.floor(newY))
			end
		end))
		return function() return moved end
	end

	makeDraggable(Header, MainFrame)
	local dockWasDragged = makeDraggable(DockPill, DockPill)

	MinBtn.MouseButton1Click:Connect(function()
		State.Minimized = true
		HoverBox.Adornee = nil
		MainFrame.Visible = false
		DockPill.Visible = true
	end)

	DockPill.MouseButton1Click:Connect(function()
		if not dockWasDragged() then
			State.Minimized = false
			DockPill.Visible = false
			MainFrame.Visible = true
		end
	end)

	CloseBtn.MouseButton1Click:Connect(function()
		State.Running = false
		stopPreviewAudio()
		clearConnList(Conns.Touch)
		clearConnList(Conns.Watch)
		clearConnList(Conns.Main)
		pcall(function()
			if HoverBox then HoverBox:Destroy() end
			if ScreenGui then ScreenGui:Destroy() end
		end)
	end)
end)()
