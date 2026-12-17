-- AssetIdExtractor.lua (PRO v2.2 - Delta Mobile & Universal Executor Verified)
;(function()
	local function notify(title, text)
		pcall(function()
			game:GetService("StarterGui"):SetCore("SendNotification", {
				Title = title,
				Text = text,
				Duration = 4,
			})
		end)
	end

	local okMain, errMain = xpcall(function()
		if not game:IsLoaded() then
			pcall(function() game.Loaded:Wait() end)
		end

		local Players = game:GetService("Players")
		local RunService = game:GetService("RunService")
		local UIS = game:GetService("UserInputService")
		local Lighting = game:GetService("Lighting")
		local SoundService = game:GetService("SoundService")
		local CoreGui = nil
		pcall(function() CoreGui = game:GetService("CoreGui") end)

		local waitFn = (task and task.wait) or wait
		local delayFn = (task and task.delay) or delay
		local spawnFn = (task and task.spawn) or spawn
		local clockFn = (os and os.clock) or tick

		local LP = Players.LocalPlayer
		while not LP do
			waitFn()
			LP = Players.LocalPlayer
		end
		local PG = LP:FindFirstChildOfClass("PlayerGui") or LP:WaitForChild("PlayerGui", 10)

		local GUI_NAME = "AssetIdExtractor_UI"

		local function getGuiParent()
			local okH, hui = pcall(function()
				if type(gethui) == "function" then
					return gethui()
				end
				return nil
			end)
			if okH and typeof(hui) == "Instance" then
				return hui
			end
			if CoreGui then
				local okC = pcall(function()
					local t = Instance.new("Folder")
					t.Parent = CoreGui
					t:Destroy()
				end)
				if okC then
					return CoreGui
				end
			end
			return PG
		end

		local guiParent = getGuiParent()
		for _, cont in ipairs({ guiParent, CoreGui, PG }) do
			if typeof(cont) == "Instance" then
				pcall(function()
					local old = cont:FindFirstChild(GUI_NAME)
					if old then old:Destroy() end
				end)
			end
		end

		local T = {
			Bg = Color3.fromRGB(14, 17, 24),
			Sur = Color3.fromRGB(22, 26, 37),
			Card = Color3.fromRGB(28, 33, 46),
			Hov = Color3.fromRGB(36, 44, 62),
			Inp = Color3.fromRGB(16, 19, 28),
			Str = Color3.fromRGB(50, 60, 82),
			Acc = Color3.fromRGB(56, 178, 248),
			AccD = Color3.fromRGB(28, 96, 148),
			Pur = Color3.fromRGB(139, 92, 246),
			Grn = Color3.fromRGB(52, 211, 153),
			Gld = Color3.fromRGB(245, 185, 55),
			Red = Color3.fromRGB(190, 54, 66),
			Txt = Color3.fromRGB(238, 243, 252),
			Sub = Color3.fromRGB(150, 165, 190),
		}

		local CAT_COL = {
			Mesh = Color3.fromRGB(52, 128, 224),
			Texture = Color3.fromRGB(38, 160, 138),
			Decal = Color3.fromRGB(186, 122, 46),
			PBR = Color3.fromRGB(122, 92, 206),
			Shirt = Color3.fromRGB(196, 82, 138),
			Pants = Color3.fromRGB(196, 82, 138),
			TShirt = Color3.fromRGB(196, 82, 138),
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

		local IMG_CATS = {
			Image = true, Sprite = true, ImgAnim = true, Decal = true,
			Texture = true, VFX = true, Shirt = true, Pants = true,
			TShirt = true, Sky = true,
		}

		local FILTERS = {
			All = nil,
			Star = "STAR",
			Img = { Image = true, Sprite = true, ImgAnim = true, Decal = true, Texture = true, VFX = true, Sky = true },
			Anim = { Anim = true, ImgAnim = true, Sprite = true },
			Mesh = { Mesh = true, PBR = true, Avatar = true },
			Snd = { Sound = true, Video = true },
		}

		local PROPS = {
			MeshPart = { { "MeshId", "Mesh" }, { "TextureID", "Texture" } },
			SpecialMesh = { { "MeshId", "Mesh" }, { "TextureId", "Texture" } },
			FileMesh = { { "MeshId", "Mesh" }, { "TextureId", "Texture" } },
			CharacterMesh = { { "MeshId", "Mesh" }, { "BaseTextureId", "Texture" }, { "OverlayTextureId", "Texture" } },
			Decal = { { "Texture", "Decal" } },
			Texture = { { "Texture", "Texture" } },
			SurfaceAppearance = { { "ColorMap", "PBR" }, { "MetalnessMap", "PBR" }, { "NormalMap", "PBR" }, { "RoughnessMap", "PBR" } },
			Shirt = { { "ShirtTemplate", "Shirt" } },
			Pants = { { "PantsTemplate", "Pants" } },
			ShirtGraphic = { { "Graphic", "TShirt" } },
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

		local S = {
			Point = true,
			Touch = true,
			Model = true,
			Keep = false,
			Min = false,
			Run = true,
			Tab = "Inspect",
			Filter = "All",
			Query = "",
			Deep = false,
			ToastId = 0,
			List = {},
			Set = {},
			Star = {},
			Cooldown = {},
			Conns = {},
			TConns = {},
			WConns = {},
			Snd = nil,
			SndUri = nil,
		}

		local function addC(t, c)
			if c then table.insert(t, c) end
			return c
		end

		local function clrC(t)
			for i = 1, #t do
				pcall(function()
					if t[i] and t[i].Connected then
						t[i]:Disconnect()
					end
				end)
				t[i] = nil
			end
		end

		local function mkCorner(p, r)
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(0, r or 7)
			c.Parent = p
			return c
		end

		local function mkStroke(p, col)
			pcall(function()
				local s = Instance.new("UIStroke")
				s.Color = col or T.Str
				s.Thickness = 1
				s.Parent = p
			end)
		end

		local function mkBtn(par, txt, sz, pos, bg, ts)
			local b = Instance.new("TextButton")
			b.Size = sz
			b.Position = pos
			b.BackgroundColor3 = bg
			b.BorderSizePixel = 0
			b.Font = Enum.Font.GothamBold
			b.Text = txt
			b.TextColor3 = T.Txt
			b.TextSize = ts or 11
			b.Parent = par
			mkCorner(b, 6)
			return b
		end

		local function copyClip(txt)
			local function try(f)
				return type(f) == "function" and pcall(f, tostring(txt))
			end
			if try(setclipboard) or try(toclipboard) or try(set_clipboard) or try(writeclipboard) then
				return true
			end
			local ok, env = pcall(function()
				return type(getgenv) == "function" and getgenv() or nil
			end)
			if ok and type(env) == "table" then
				if try(env.setclipboard) or try(env.toclipboard) or try(env.set_clipboard) or try(env.writeclipboard) then
					return true
				end
				if env.Clipboard and try(env.Clipboard.set) then
					return true
				end
			end
			return false
		end

		local function saveFile(name, data)
			local ok, env = pcall(function()
				return type(getgenv) == "function" and getgenv() or nil
			end)
			local wf = (type(writefile) == "function" and writefile)
				or (ok and env and type(env.writefile) == "function" and env.writefile)
			if wf then
				return pcall(wf, name, tostring(data))
			end
			return false
		end

		local function parseId(raw)
			if raw == nil then return nil, nil end
			local s = tostring(raw):gsub("^%s+", ""):gsub("%s+$", "")
			if s == "" or s == "0" then return nil, nil end
			local id = s:match("rbxassetid://(%d+)")
				or s:match("[?&]id=(%d+)")
				or s:match("asset/(%d+)")
				or s:match("^(%d+)$")
			if not id or id == "0" then return nil, nil end
			return id, "rbxassetid://" .. id
		end

		local function stopAudio()
			if S.Snd then
				pcall(function()
					S.Snd:Stop()
					S.Snd:Destroy()
				end)
				S.Snd = nil
				S.SndUri = nil
			end
		end

		local function playAudio(uri, onEnd)
			if S.Snd and S.SndUri == uri then
				stopAudio()
				return false
			end
			stopAudio()
			local ok, snd = pcall(function()
				local a = Instance.new("Sound")
				a.Name = "AE_Prev"
				a.SoundId = uri
				a.Volume = 0.8
				a.Parent = SoundService
				a:Play()
				return a
			end)
			if ok and snd then
				S.Snd = snd
				S.SndUri = uri
				snd.Ended:Connect(function()
					if S.Snd == snd then
						stopAudio()
						if onEnd then onEnd() end
					end
				end)
				return true
			end
			return false
		end

		-- Mount ScreenGui safely (gethui -> CoreGui -> PlayerGui)
		local SG = Instance.new("ScreenGui")
		SG.Name = GUI_NAME
		SG.ResetOnSpawn = false
		SG.IgnoreGuiInset = true
		SG.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		SG.DisplayOrder = 999999
		SG.Enabled = true
		SG.Parent = guiParent
		if not SG.Parent and PG then
			SG.Parent = PG
		end

		local HoverBox = Instance.new("SelectionBox")
		HoverBox.Color3 = T.Acc
		HoverBox.SurfaceColor3 = T.Acc
		HoverBox.SurfaceTransparency = 0.85
		HoverBox.LineThickness = 0.04
		pcall(function() HoverBox.Parent = guiParent or PG end)

		local cam = workspace.CurrentCamera
		local vp = (cam and cam.ViewportSize) or Vector2.new(840, 400)
		local pW = math.clamp(math.floor(vp.X * 0.46), 290, 420)
		local pH = math.clamp(math.floor(vp.Y * 0.80), 260, 470)

		-- Floating Minimized Dock Pill
		local Dock = mkBtn(SG, "Asset Pro", UDim2.fromOffset(116, 32), UDim2.new(1, -130, 0.5, -16), T.Sur, 12)
		Dock.Visible = false
		mkCorner(Dock, 16)
		mkStroke(Dock, T.Acc)

		-- Main Panel
		local Main = Instance.new("Frame")
		Main.Size = UDim2.fromOffset(pW, pH)
		Main.Position = UDim2.new(0.5, -math.floor(pW / 2), 0.5, -math.floor(pH / 2))
		Main.BackgroundColor3 = T.Bg
		Main.BorderSizePixel = 0
		Main.ClipsDescendants = true
		Main.Parent = SG
		mkCorner(Main, 10)
		mkStroke(Main, T.Str)

		-- Header
		local Header = Instance.new("Frame")
		Header.Size = UDim2.new(1, 0, 0, 34)
		Header.BackgroundColor3 = T.Sur
		Header.BorderSizePixel = 0
		Header.Parent = Main

		local HTitle = Instance.new("TextLabel")
		HTitle.Size = UDim2.new(1, -72, 1, 0)
		HTitle.Position = UDim2.fromOffset(10, 0)
		HTitle.BackgroundTransparency = 1
		HTitle.Font = Enum.Font.GothamBold
		HTitle.Text = "Asset ID Extractor PRO"
		HTitle.TextColor3 = T.Txt
		HTitle.TextSize = 13
		HTitle.TextXAlignment = Enum.TextXAlignment.Left
		HTitle.Parent = Header

		local MinBtn = mkBtn(Header, "-", UDim2.fromOffset(26, 22), UDim2.new(1, -60, 0.5, -11), T.Card, 12)
		local CloseBtn = mkBtn(Header, "X", UDim2.fromOffset(26, 22), UDim2.new(1, -30, 0.5, -11), T.Red, 12)

		-- Toast Banner
		local Toast = Instance.new("TextLabel")
		Toast.Size = UDim2.new(1, -24, 0, 24)
		Toast.Position = UDim2.new(0, 12, 1, -60)
		Toast.BackgroundColor3 = T.AccD
		Toast.BorderSizePixel = 0
		Toast.Font = Enum.Font.GothamBold
		Toast.TextColor3 = T.Txt
		Toast.TextSize = 11
		Toast.ZIndex = 25
		Toast.Visible = false
		Toast.Parent = Main
		mkCorner(Toast, 6)
		mkStroke(Toast, T.Acc)

		local function toast(msg)
			S.ToastId = S.ToastId + 1
			local id = S.ToastId
			Toast.Text = msg
			Toast.Visible = true
			delayFn(1.8, function()
				if S.ToastId == id and Toast.Parent then
					Toast.Visible = false
				end
			end)
		end

		-- Zoom Preview Modal
		local Modal = Instance.new("Frame")
		Modal.Size = UDim2.fromScale(1, 1)
		Modal.BackgroundColor3 = Color3.new(0, 0, 0)
		Modal.BackgroundTransparency = 0.3
		Modal.BorderSizePixel = 0
		Modal.ZIndex = 35
		Modal.Visible = false
		Modal.Parent = Main

		local MCard = Instance.new("Frame")
		MCard.Size = UDim2.new(1, -24, 0, 228)
		MCard.Position = UDim2.new(0, 12, 0.5, -114)
		MCard.BackgroundColor3 = T.Sur
		MCard.BorderSizePixel = 0
		MCard.ZIndex = 36
		MCard.Parent = Modal
		mkCorner(MCard, 9)
		mkStroke(MCard, T.Acc)

		local MImg = Instance.new("ImageLabel")
		MImg.Size = UDim2.fromOffset(108, 108)
		MImg.Position = UDim2.new(0.5, -54, 0, 10)
		MImg.BackgroundColor3 = T.Inp
		MImg.BorderSizePixel = 0
		MImg.ScaleType = Enum.ScaleType.Fit
		MImg.ZIndex = 37
		MImg.Parent = MCard
		mkCorner(MImg, 6)

		local MLbl = Instance.new("TextLabel")
		MLbl.Size = UDim2.new(1, -16, 0, 56)
		MLbl.Position = UDim2.fromOffset(8, 122)
		MLbl.BackgroundTransparency = 1
		MLbl.Font = Enum.Font.Code
		MLbl.TextColor3 = T.Sub
		MLbl.TextSize = 10
		MLbl.TextWrapped = true
		MLbl.ZIndex = 37
		MLbl.Parent = MCard

		local modalEntry = nil
		local mB1 = mkBtn(MCard, "Copy ID", UDim2.new(0.30, 0, 0, 26), UDim2.new(0.03, 0, 1, -34), T.AccD, 10)
		local mB2 = mkBtn(MCard, "Copy URL", UDim2.new(0.32, 0, 0, 26), UDim2.new(0.35, 0, 1, -34), T.Pur, 10)
		local mB3 = mkBtn(MCard, "Close", UDim2.new(0.28, 0, 0, 26), UDim2.new(0.69, 0, 1, -34), T.Red, 10)
		mB1.ZIndex = 37
		mB2.ZIndex = 37
		mB3.ZIndex = 37
		mB1.MouseButton1Click:Connect(function()
			if modalEntry and copyClip(modalEntry.Id) then
				toast("Copied ID: " .. modalEntry.Id)
			end
		end)
		mB2.MouseButton1Click:Connect(function()
			if modalEntry and copyClip("https://www.roblox.com/library/" .. modalEntry.Id) then
				toast("Copied URL")
			end
		end)
		mB3.MouseButton1Click:Connect(function()
			Modal.Visible = false
		end)

		-- Tab Bar
		local TabBar = Instance.new("Frame")
		TabBar.Size = UDim2.new(1, -12, 0, 26)
		TabBar.Position = UDim2.fromOffset(6, 38)
		TabBar.BackgroundColor3 = T.Sur
		TabBar.BorderSizePixel = 0
		TabBar.Parent = Main
		mkCorner(TabBar, 7)

		local Pages = {}
		local TabBtns = {}
		local function setTab(name)
			S.Tab = name
			for k, pg in pairs(Pages) do
				pg.Visible = (k == name)
			end
			for k, b in pairs(TabBtns) do
				b.BackgroundColor3 = (k == name) and T.AccD or T.Sur
				b.TextColor3 = (k == name) and T.Txt or T.Sub
			end
		end

		for i, name in ipairs({ "Inspect", "Players", "Sounds", "World" }) do
			local b = mkBtn(
				TabBar, name,
				UDim2.new(0.25, -4, 1, -4),
				UDim2.new((i - 1) * 0.25, 2, 0, 2),
				name == "Inspect" and T.AccD or T.Sur, 10
			)
			b.TextColor3 = name == "Inspect" and T.Txt or T.Sub
			TabBtns[name] = b
			local pg = Instance.new("Frame")
			pg.Size = UDim2.new(1, -12, 1, -70)
			pg.Position = UDim2.fromOffset(6, 66)
			pg.BackgroundTransparency = 1
			pg.Visible = (name == "Inspect")
			pg.Parent = Main
			Pages[name] = pg
			b.MouseButton1Click:Connect(function() setTab(name) end)
		end

		-- INSPECT TAB
		local IP = Pages.Inspect
		local ModeRow = Instance.new("Frame")
		ModeRow.Size = UDim2.new(1, 0, 0, 24)
		ModeRow.BackgroundTransparency = 1
		ModeRow.Parent = IP

		local function mkToggle(lbl, posS, init, cb)
			local on = init
			local b = mkBtn(ModeRow, "", UDim2.new(0.25, -4, 1, 0), UDim2.new(posS, 2, 0, 0), on and T.AccD or T.Sur, 10)
			local function paint()
				b.Text = lbl .. (on and ":ON" or ":OFF")
				b.BackgroundColor3 = on and T.AccD or T.Sur
			end
			paint()
			b.MouseButton1Click:Connect(function()
				on = not on
				paint()
				cb(on)
			end)
		end

		mkToggle("Point", 0.00, S.Point, function(v)
			S.Point = v
			if not v then HoverBox.Adornee = nil end
		end)
		mkToggle("Touch", 0.25, S.Touch, function(v) S.Touch = v end)
		mkToggle("Model", 0.50, S.Model, function(v) S.Model = v end)
		mkToggle("Keep", 0.75, S.Keep, function(v) S.Keep = v end)

		local Info = Instance.new("Frame")
		Info.Size = UDim2.new(1, 0, 0, 30)
		Info.Position = UDim2.fromOffset(0, 28)
		Info.BackgroundColor3 = T.Sur
		Info.BorderSizePixel = 0
		Info.Parent = IP
		mkCorner(Info, 6)

		local TargetLbl = Instance.new("TextLabel")
		TargetLbl.Size = UDim2.new(1, -10, 0, 15)
		TargetLbl.Position = UDim2.fromOffset(5, 1)
		TargetLbl.BackgroundTransparency = 1
		TargetLbl.Font = Enum.Font.GothamBold
		TargetLbl.Text = "Ready - Tap/click, touch, or use tabs"
		TargetLbl.TextColor3 = T.Txt
		TargetLbl.TextSize = 10
		TargetLbl.TextXAlignment = Enum.TextXAlignment.Left
		TargetLbl.Parent = Info
		pcall(function() TargetLbl.TextTruncate = Enum.TextTruncate.AtEnd end)

		local StatLbl = Instance.new("TextLabel")
		StatLbl.Size = UDim2.new(1, -10, 0, 14)
		StatLbl.Position = UDim2.fromOffset(5, 16)
		StatLbl.BackgroundTransparency = 1
		StatLbl.Font = Enum.Font.Gotham
		StatLbl.Text = "0 Asset IDs"
		StatLbl.TextColor3 = T.Sub
		StatLbl.TextSize = 10
		StatLbl.TextXAlignment = Enum.TextXAlignment.Left
		StatLbl.Parent = Info

		local Search = Instance.new("TextBox")
		Search.Size = UDim2.new(1, 0, 0, 22)
		Search.Position = UDim2.fromOffset(0, 62)
		Search.BackgroundColor3 = T.Inp
		Search.BorderSizePixel = 0
		Search.ClearTextOnFocus = false
		Search.Font = Enum.Font.Gotham
		Search.PlaceholderText = "Search ID, name, or type..."
		Search.Text = ""
		Search.TextColor3 = T.Txt
		Search.TextSize = 10
		Search.TextXAlignment = Enum.TextXAlignment.Left
		Search.Parent = IP
		mkCorner(Search, 6)
		mkStroke(Search, T.Str)

		local FRow = Instance.new("ScrollingFrame")
		FRow.Size = UDim2.new(1, 0, 0, 20)
		FRow.Position = UDim2.fromOffset(0, 88)
		FRow.BackgroundTransparency = 1
		FRow.BorderSizePixel = 0
		FRow.ScrollBarThickness = 0
		FRow.CanvasSize = UDim2.fromOffset(0, 0)
		FRow.ScrollingDirection = Enum.ScrollingDirection.X
		FRow.Parent = IP
		pcall(function() FRow.AutomaticCanvasSize = Enum.AutomaticSize.X end)

		local fLay = Instance.new("UIListLayout")
		fLay.FillDirection = Enum.FillDirection.Horizontal
		fLay.Padding = UDim.new(0, 4)
		fLay.Parent = FRow

		local Scroll = Instance.new("ScrollingFrame")
		Scroll.Size = UDim2.new(1, 0, 1, -142)
		Scroll.Position = UDim2.fromOffset(0, 112)
		Scroll.BackgroundColor3 = T.Inp
		Scroll.BorderSizePixel = 0
		Scroll.ScrollBarThickness = 4
		Scroll.ScrollBarImageColor3 = T.Acc
		Scroll.CanvasSize = UDim2.fromOffset(0, 0)
		Scroll.Parent = IP
		pcall(function() Scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y end)
		mkCorner(Scroll, 7)
		mkStroke(Scroll, T.Str)

		local sPad = Instance.new("UIPadding")
		sPad.PaddingTop = UDim.new(0, 4)
		sPad.PaddingBottom = UDim.new(0, 4)
		sPad.PaddingLeft = UDim.new(0, 4)
		sPad.PaddingRight = UDim.new(0, 4)
		sPad.Parent = Scroll

		local sLay = Instance.new("UIListLayout")
		sLay.Padding = UDim.new(0, 4)
		sLay.Parent = Scroll

		local function applyFilter()
			local grp = FILTERS[S.Filter]
			local q = S.Query:lower()
			local shown = 0
			for _, it in ipairs(S.List) do
				local e = it.e
				local okCat = (grp == nil)
					or (grp == "STAR" and S.Star[it.k])
					or (type(grp) == "table" and grp[e.Cat])
				local okQ = (q == "")
					or e.Id:lower():find(q, 1, true)
					or e.Name:lower():find(q, 1, true)
					or e.Cat:lower():find(q, 1, true)
				local vis = (okCat == true) and (okQ ~= nil and okQ ~= false)
				if it.row and it.row.Parent then
					it.row.Visible = vis
				end
				if vis then
					shown = shown + 1
				end
			end
			StatLbl.Text = string.format("Showing %d / %d IDs", shown, #S.List)
		end

		local fBtns = {}
		for _, fn in ipairs({ "All", "Star", "Img", "Anim", "Mesh", "Snd" }) do
			local b = mkBtn(FRow, fn == "Star" and "*" or fn, UDim2.fromOffset(fn == "Star" and 28 or 46, 19), UDim2.new(), fn == "All" and T.AccD or T.Sur, 9)
			fBtns[fn] = b
			b.MouseButton1Click:Connect(function()
				S.Filter = fn
				for k, ob in pairs(fBtns) do
					ob.BackgroundColor3 = (k == fn) and T.AccD or T.Sur
				end
				applyFilter()
			end)
		end

		Search:GetPropertyChangedSignal("Text"):Connect(function()
			S.Query = Search.Text or ""
			applyFilter()
		end)

		local function clearList(keepStar)
			clrC(S.WConns)
			local nl, ns = {}, {}
			for _, it in ipairs(S.List) do
				if keepStar and S.Star[it.k] then
					table.insert(nl, it)
					ns[it.k] = true
				elseif it.row and it.row.Parent then
					it.row:Destroy()
				end
			end
			S.List = nl
			S.Set = ns
			StatLbl.Text = tostring(#nl) .. " Asset IDs"
		end

		local function visEntries()
			local r = {}
			for _, it in ipairs(S.List) do
				if it.row and it.row.Visible then
					table.insert(r, it.e)
				end
			end
			return r
		end

		local BBar = Instance.new("Frame")
		BBar.Size = UDim2.new(1, 0, 0, 26)
		BBar.Position = UDim2.new(0, 0, 1, -26)
		BBar.BackgroundTransparency = 1
		BBar.Parent = IP

		mkBtn(BBar, "Copy All", UDim2.new(0.25, -3, 1, 0), UDim2.new(0, 1, 0, 0), T.AccD, 10).MouseButton1Click:Connect(function()
			local ls = visEntries()
			if #ls == 0 then toast("Nothing to copy") return end
			local out = {}
			for _, e in ipairs(ls) do
				table.insert(out, string.format("[%s] %s.%s = %s", e.Cat, e.Name, e.Prop, e.Uri))
			end
			if copyClip(table.concat(out, "\n")) then
				toast("Copied " .. #out .. " IDs")
			else
				print(table.concat(out, "\n"))
				toast("Printed to console")
			end
		end)

		mkBtn(BBar, "Copy Lua", UDim2.new(0.25, -3, 1, 0), UDim2.new(0.25, 1, 0, 0), T.Pur, 10).MouseButton1Click:Connect(function()
			local ls = visEntries()
			if #ls == 0 then toast("Nothing to export") return end
			local out = { "local AssetIds = {" }
			for _, e in ipairs(ls) do
				table.insert(out, string.format('\t"%s", -- %s (%s)', e.Uri, e.Cat, e.Name))
			end
			table.insert(out, "}")
			if copyClip(table.concat(out, "\n")) then
				toast("Copied Lua table")
			else
				print(table.concat(out, "\n"))
				toast("Printed Lua table")
			end
		end)

		mkBtn(BBar, "Save", UDim2.new(0.25, -3, 1, 0), UDim2.new(0.50, 1, 0, 0), T.Hov, 10).MouseButton1Click:Connect(function()
			local ls = visEntries()
			if #ls == 0 then toast("Nothing to save") return end
			local out = { "local AssetIds = {" }
			for _, e in ipairs(ls) do
				table.insert(out, string.format('\t"%s", -- %s', e.Uri, e.Cat))
			end
			table.insert(out, "}")
			local fn = "AssetIds_" .. tostring(game.PlaceId) .. ".lua"
			toast(saveFile(fn, table.concat(out, "\n")) and ("Saved " .. fn) or "No writefile support")
		end)

		mkBtn(BBar, "Clear", UDim2.new(0.25, -3, 1, 0), UDim2.new(0.75, 1, 0, 0), T.Red, 10).MouseButton1Click:Connect(function()
			clearList(true)
			toast("Cleared (kept starred)")
		end)

		local function addRow(e, key)
			local isImg = IMG_CATS[e.Cat] == true
			local isSnd = e.Cat == "Sound"
			local lx = (isImg or isSnd) and 42 or 6

			local row = Instance.new("Frame")
			row.Size = UDim2.new(1, 0, 0, 44)
			row.BackgroundColor3 = T.Card
			row.BorderSizePixel = 0
			row.Parent = Scroll
			mkCorner(row, 6)

			if isImg then
				local th = Instance.new("ImageButton")
				th.Size = UDim2.fromOffset(32, 32)
				th.Position = UDim2.fromOffset(5, 6)
				th.BackgroundColor3 = T.Inp
				th.BorderSizePixel = 0
				th.ScaleType = Enum.ScaleType.Fit
				th.Image = e.Uri
				if e.Rect and (e.Rect.X > 0 or e.Rect.Y > 0) then
					th.ImageRectSize = e.Rect
				end
				th.Parent = row
				mkCorner(th, 5)
				th.MouseButton1Click:Connect(function()
					modalEntry = e
					MImg.Image = e.Uri
					MImg.ImageRectSize = e.Rect or Vector2.new(0, 0)
					MLbl.Text = string.format("[%s] %s\n%s", e.Cat, e.Id, e.Path or (e.Name .. "." .. e.Prop))
					Modal.Visible = true
				end)
			elseif isSnd then
				local pb = mkBtn(row, ">", UDim2.fromOffset(32, 32), UDim2.fromOffset(5, 6), Color3.fromRGB(58, 36, 26), 12)
				pb.MouseButton1Click:Connect(function()
					local p = playAudio(e.Uri, function()
						if pb.Parent then pb.Text = ">" end
					end)
					pb.Text = p and "[]" or ">"
				end)
			end

			local bd = Instance.new("TextLabel")
			bd.Size = UDim2.fromOffset(48, 15)
			bd.Position = UDim2.fromOffset(lx, 4)
			bd.BackgroundColor3 = CAT_COL[e.Cat] or T.Hov
			bd.BorderSizePixel = 0
			bd.Font = Enum.Font.GothamBold
			bd.Text = e.Cat
			bd.TextColor3 = Color3.new(1, 1, 1)
			bd.TextSize = 9
			bd.Parent = row
			mkCorner(bd, 4)

			local ml = Instance.new("TextLabel")
			ml.Size = UDim2.new(1, -(lx + 76), 0, 15)
			ml.Position = UDim2.fromOffset(lx + 52, 4)
			ml.BackgroundTransparency = 1
			ml.Font = Enum.Font.Gotham
			ml.Text = e.Name .. "." .. e.Prop .. (e.Note ~= "" and (" (" .. e.Note .. ")") or "")
			ml.TextColor3 = T.Sub
			ml.TextSize = 9
			ml.TextXAlignment = Enum.TextXAlignment.Left
			ml.Parent = row
			pcall(function() ml.TextTruncate = Enum.TextTruncate.AtEnd end)

			local sb = mkBtn(row, S.Star[key] and "*" or "+", UDim2.fromOffset(18, 15), UDim2.new(1, -22, 0, 4), T.Sur, 11)
			sb.TextColor3 = S.Star[key] and T.Gld or T.Sub
			sb.MouseButton1Click:Connect(function()
				if S.Star[key] then
					S.Star[key] = nil
					sb.Text = "+"
					sb.TextColor3 = T.Sub
				else
					S.Star[key] = true
					sb.Text = "*"
					sb.TextColor3 = T.Gld
				end
				if S.Filter == "Star" then applyFilter() end
			end)

			local box = Instance.new("TextBox")
			box.Size = UDim2.new(1, -(lx + 86), 0, 18)
			box.Position = UDim2.fromOffset(lx, 22)
			box.BackgroundColor3 = T.Inp
			box.BorderSizePixel = 0
			box.ClearTextOnFocus = false
			box.Font = Enum.Font.Code
			box.Text = e.Id
			box.TextColor3 = T.Grn
			box.TextSize = 10
			box.TextXAlignment = Enum.TextXAlignment.Left
			box.Parent = row
			pcall(function() box.TextEditable = false end)
			mkCorner(box, 4)

			local b1 = mkBtn(row, "ID", UDim2.fromOffset(36, 18), UDim2.new(1, -78, 0, 22), T.AccD, 9)
			local b2 = mkBtn(row, "URI", UDim2.fromOffset(36, 18), UDim2.new(1, -39, 0, 22), T.Hov, 9)
			b1.MouseButton1Click:Connect(function()
				if copyClip(e.Id) then
					toast("Copied " .. e.Id)
				else
					box.Text = e.Id
					box:CaptureFocus()
				end
			end)
			b2.MouseButton1Click:Connect(function()
				if copyClip(e.Uri) then
					toast("Copied URI")
				else
					box.Text = e.Uri
					box:CaptureFocus()
				end
			end)
			return row
		end

		local function addEntry(e)
			local k = e.Id .. "|" .. e.Cat .. "|" .. e.Prop
			if S.Set[k] then return end
			S.Set[k] = true
			local row = addRow(e, k)
			table.insert(S.List, { e = e, row = row, k = k })
			applyFilter()
		end

		local function scanInst(inst, watched)
			local pl = PROPS[inst.ClassName]
			local fp = nil
			local function gp()
				if not fp then
					local ok, v = pcall(function() return inst:GetFullName() end)
					fp = ok and v or inst.Name
				end
				return fp
			end

			if pl then
				for _, sp in ipairs(pl) do
					local ok, v = pcall(function() return inst[sp[1]] end)
					if ok and v ~= nil then
						local id, uri = parseId(v)
						if id then
							local cat, note, rect = sp[2], "", nil
							if inst:IsA("ImageLabel") or inst:IsA("ImageButton") then
								local okR, rs = pcall(function() return inst.ImageRectSize end)
								if okR and typeof(rs) == "Vector2" and (rs.X > 0 or rs.Y > 0) then
									cat = "Sprite"
									rect = rs
									note = math.floor(rs.X) .. "x" .. math.floor(rs.Y)
								end
							end
							addEntry({
								Id = id, Uri = uri, Cat = cat, Prop = sp[1],
								Name = inst.Name, Note = note, Rect = rect, Path = gp(),
							})
						end
					end
				end
			end

			if (inst:IsA("ImageLabel") or inst:IsA("ImageButton")) and watched and not watched[inst] then
				watched[inst] = true
				pcall(function()
					addC(S.WConns, inst:GetPropertyChangedSignal("Image"):Connect(function()
						if not S.Run then return end
						local ok, v = pcall(function() return inst.Image end)
						if ok and v then
							local id, uri = parseId(v)
							if id then
								addEntry({
									Id = id, Uri = uri, Cat = "ImgAnim", Prop = "Frame",
									Name = inst.Name, Note = "live", Path = gp(),
								})
							end
						end
					end))
				end)
			end

			if inst:IsA("Animator") then
				local ok, trs = pcall(function() return inst:GetPlayingAnimationTracks() end)
				if ok and type(trs) == "table" then
					for _, tr in ipairs(trs) do
						local a = tr and tr.Animation
						if a then
							local id, uri = parseId(a.AnimationId)
							if id then
								addEntry({ Id = id, Uri = uri, Cat = "Anim", Prop = "Playing", Name = a.Name, Note = "", Path = gp() })
							end
						end
					end
				end
				pcall(function()
					addC(S.WConns, inst.AnimationPlayed:Connect(function(tr)
						if not S.Run then return end
						local a = tr and tr.Animation
						if a then
							local id, uri = parseId(a.AnimationId)
							if id then
								addEntry({ Id = id, Uri = uri, Cat = "Anim", Prop = "LiveEmote", Name = a.Name, Note = "live", Path = gp() })
							end
						end
					end))
				end)
			end
		end

		local function getRoot(part)
			if not S.Model then return part end
			local c, best = part, part
			while c and c ~= workspace and c ~= game do
				if c:IsA("Model") or c:IsA("Accessory") or c:IsA("Tool") then
					best = c
					if c:FindFirstChildOfClass("Humanoid") then
						return c
					end
				end
				c = c.Parent
			end
			return best
		end

		local function getGuiContainers()
			local res = {}
			if PG then table.insert(res, PG) end
			if CoreGui then table.insert(res, CoreGui) end
			return res
		end

		local function inspectRoot(root, tag)
			if not root then return end
			TargetLbl.Text = "[" .. tag .. "] " .. root.Name .. " (" .. root.ClassName .. ")"
			if not S.Keep then clearList(true) end
			local w = {}
			scanInst(root, w)
			local ok, ds = pcall(function()
				return S.Model and root:GetDescendants() or root:GetChildren()
			end)
			if ok and type(ds) == "table" then
				for _, d in ipairs(ds) do
					scanInst(d, w)
				end
			end
			for _, cont in ipairs(getGuiContainers()) do
				local okG, gd = pcall(function() return cont:GetDescendants() end)
				if okG and type(gd) == "table" then
					for _, g in ipairs(gd) do
						if (g:IsA("BillboardGui") or g:IsA("SurfaceGui")) and g.Name ~= GUI_NAME then
							local okA, ad = pcall(function() return g.Adornee end)
							if okA and ad and (ad == root or ad:IsDescendantOf(root)) then
								for _, d in ipairs(g:GetDescendants()) do
									scanInst(d, w)
								end
							end
						end
					end
				end
			end
		end

		local function inspectPart(part, tag)
			if not part or not part:IsA("BasePart") or part:IsA("Terrain") then return end
			if LP.Character and part:IsDescendantOf(LP.Character) then return end
			inspectRoot(getRoot(part), tag)
		end

		-- PLAYERS TAB
		local PP = Pages.Players
		local pRef = mkBtn(PP, "Refresh Players", UDim2.new(1, 0, 0, 24), UDim2.new(), T.AccD, 10)
		local PScr = Instance.new("ScrollingFrame")
		PScr.Size = UDim2.new(1, 0, 1, -28)
		PScr.Position = UDim2.fromOffset(0, 28)
		PScr.BackgroundColor3 = T.Inp
		PScr.BorderSizePixel = 0
		PScr.ScrollBarThickness = 4
		PScr.CanvasSize = UDim2.fromOffset(0, 0)
		PScr.Parent = PP
		pcall(function() PScr.AutomaticCanvasSize = Enum.AutomaticSize.Y end)
		mkCorner(PScr, 7)

		local pLay = Instance.new("UIListLayout")
		pLay.Padding = UDim.new(0, 4)
		pLay.Parent = PScr

		local function loadPlayers()
			for _, c in ipairs(PScr:GetChildren()) do
				if c:IsA("Frame") then c:Destroy() end
			end
			for _, plr in ipairs(Players:GetPlayers()) do
				local r = Instance.new("Frame")
				r.Size = UDim2.new(1, -6, 0, 32)
				r.BackgroundColor3 = T.Card
				r.BorderSizePixel = 0
				r.Parent = PScr
				mkCorner(r, 6)

				local l = Instance.new("TextLabel")
				l.Size = UDim2.new(1, -76, 1, 0)
				l.Position = UDim2.fromOffset(8, 0)
				l.BackgroundTransparency = 1
				l.Font = Enum.Font.GothamBold
				l.Text = plr.DisplayName .. " (@" .. plr.Name .. ")"
				l.TextColor3 = T.Txt
				l.TextSize = 10
				l.TextXAlignment = Enum.TextXAlignment.Left
				l.Parent = r
				pcall(function() l.TextTruncate = Enum.TextTruncate.AtEnd end)

				mkBtn(r, "Inspect", UDim2.fromOffset(64, 22), UDim2.new(1, -68, 0.5, -11), T.AccD, 10).MouseButton1Click:Connect(function()
					setTab("Inspect")
					local pm = S.Model
					S.Model = true
					if plr.Character then
						inspectRoot(plr.Character, "Player")
					else
						if not S.Keep then clearList(true) end
						TargetLbl.Text = "[Player] " .. plr.Name
					end
					S.Model = pm
					spawnFn(function()
						local ok, d = pcall(function() return Players:GetHumanoidDescriptionFromUserId(plr.UserId) end)
						if not ok or not d then return end
						for _, sp in ipairs({
							{ "Shirt", "Shirt" }, { "Pants", "Pants" }, { "GraphicTShirt", "TShirt" }, { "Face", "Avatar" },
							{ "IdleAnimation", "Anim" }, { "WalkAnimation", "Anim" }, { "RunAnimation", "Anim" }, { "JumpAnimation", "Anim" },
						}) do
							local okV, v = pcall(function() return d[sp[1]] end)
							if okV and v then
								local id, uri = parseId(v)
								if id then
									addEntry({ Id = id, Uri = uri, Cat = sp[2], Prop = sp[1], Name = plr.Name, Note = "avatar" })
								end
							end
						end
						for _, ap in ipairs({ "HatAccessory", "HairAccessory", "FaceAccessory", "NeckAccessory", "BackAccessory", "WaistAccessory" }) do
							local okA, v = pcall(function() return d[ap] end)
							if okA and type(v) == "string" then
								for num in v:gmatch("(%d+)") do
									if num ~= "0" then
										addEntry({ Id = num, Uri = "rbxassetid://" .. num, Cat = "Avatar", Prop = ap, Name = plr.Name, Note = "UGC" })
									end
								end
							end
						end
						pcall(function() d:Destroy() end)
						toast("Scanned " .. plr.Name)
					end)
				end)
			end
		end
		pRef.MouseButton1Click:Connect(loadPlayers)

		-- SOUNDS TAB
		local SP = Pages.Sounds
		local sB1 = mkBtn(SP, "Playing Sounds", UDim2.new(0.5, -2, 0, 24), UDim2.new(), T.AccD, 10)
		local sB2 = mkBtn(SP, "All Sounds", UDim2.new(0.5, -2, 0, 24), UDim2.new(0.5, 2, 0, 0), T.Hov, 10)
		local SScr = Instance.new("ScrollingFrame")
		SScr.Size = UDim2.new(1, 0, 1, -28)
		SScr.Position = UDim2.fromOffset(0, 28)
		SScr.BackgroundColor3 = T.Inp
		SScr.BorderSizePixel = 0
		SScr.ScrollBarThickness = 4
		SScr.CanvasSize = UDim2.fromOffset(0, 0)
		SScr.Parent = SP
		pcall(function() SScr.AutomaticCanvasSize = Enum.AutomaticSize.Y end)
		mkCorner(SScr, 7)

		local sL2 = Instance.new("UIListLayout")
		sL2.Padding = UDim.new(0, 4)
		sL2.Parent = SScr

		local function loadSounds(onlyPlay)
			for _, c in ipairs(SScr:GetChildren()) do
				if c:IsA("Frame") then c:Destroy() end
			end
			local seen, cnt = {}, 0
			for _, rt in ipairs({ workspace, SoundService }) do
				local ok, ds = pcall(function() return rt:GetDescendants() end)
				if ok and type(ds) == "table" then
					for _, d in ipairs(ds) do
						if d:IsA("Sound") and d.Name ~= "AE_Prev" then
							local okP, isp = pcall(function() return d.IsPlaying end)
							if (not onlyPlay) or (okP and isp) then
								local id, uri = parseId(d.SoundId)
								if id and not seen[id] then
									seen[id] = true
									cnt = cnt + 1
									local r = Instance.new("Frame")
									r.Size = UDim2.new(1, -6, 0, 34)
									r.BackgroundColor3 = T.Card
									r.BorderSizePixel = 0
									r.Parent = SScr
									mkCorner(r, 6)

									local pb = mkBtn(r, ">", UDim2.fromOffset(24, 24), UDim2.fromOffset(5, 5), Color3.fromRGB(58, 36, 26), 11)
									pb.MouseButton1Click:Connect(function()
										local p = playAudio(uri, function()
											if pb.Parent then pb.Text = ">" end
										end)
										pb.Text = p and "[]" or ">"
									end)

									local lb = Instance.new("TextLabel")
									lb.Size = UDim2.new(1, -118, 1, 0)
									lb.Position = UDim2.fromOffset(34, 0)
									lb.BackgroundTransparency = 1
									lb.Font = Enum.Font.Code
									lb.Text = d.Name .. " | " .. id
									lb.TextColor3 = T.Txt
									lb.TextSize = 10
									lb.TextXAlignment = Enum.TextXAlignment.Left
									lb.Parent = r
									pcall(function() lb.TextTruncate = Enum.TextTruncate.AtEnd end)

									mkBtn(r, "ID", UDim2.fromOffset(36, 22), UDim2.new(1, -78, 0.5, -11), T.AccD, 9).MouseButton1Click:Connect(function()
										if copyClip(id) then toast("Copied " .. id) end
									end)
									mkBtn(r, "URI", UDim2.fromOffset(36, 22), UDim2.new(1, -39, 0.5, -11), T.Hov, 9).MouseButton1Click:Connect(function()
										if copyClip(uri) then toast("Copied URI") end
									end)
								end
							end
						end
					end
				end
			end
			toast("Found " .. cnt .. " sounds")
		end
		sB1.MouseButton1Click:Connect(function() loadSounds(true) end)
		sB2.MouseButton1Click:Connect(function() loadSounds(false) end)

		-- WORLD TAB
		local WP = Pages.World
		local wL = Instance.new("UIListLayout")
		wL.Padding = UDim.new(0, 6)
		wL.Parent = WP

		local function mkWBtn(title, col, fn)
			local b = mkBtn(WP, title, UDim2.new(1, 0, 0, 34), UDim2.new(), T.Card, 11)
			mkStroke(b, col)
			b.MouseButton1Click:Connect(fn)
		end

		mkWBtn("Scan All Overhead Nametags (Live)", T.Pur, function()
			setTab("Inspect")
			if not S.Keep then clearList(true) end
			TargetLbl.Text = "[World] Overhead BillboardGuis"
			local w = {}
			local roots = getGuiContainers()
			table.insert(roots, workspace)
			for _, cont in ipairs(roots) do
				local ok, ds = pcall(function() return cont:GetDescendants() end)
				if ok and type(ds) == "table" then
					for _, g in ipairs(ds) do
						if g:IsA("BillboardGui") and g.Name ~= GUI_NAME then
							for _, d in ipairs(g:GetDescendants()) do
								if d:IsA("ImageLabel") or d:IsA("ImageButton") or d:IsA("VideoFrame") then
									scanInst(d, w)
								end
							end
						end
					end
				end
			end
			toast("Scanned nametags (" .. #S.List .. " IDs)")
		end)

		mkWBtn("Scan Skybox & Lighting", T.Acc, function()
			setTab("Inspect")
			if not S.Keep then clearList(true) end
			TargetLbl.Text = "[World] Sky & Lighting"
			for _, d in ipairs(Lighting:GetDescendants()) do
				scanInst(d, nil)
			end
			toast("Scanned Lighting (" .. #S.List .. " IDs)")
		end)

		mkWBtn("Scan All Game UI Icons", T.Grn, function()
			setTab("Inspect")
			if not S.Keep then clearList(true) end
			TargetLbl.Text = "[World] Game PlayerGui"
			local w = {}
			if PG then
				for _, ch in ipairs(PG:GetChildren()) do
					if ch.Name ~= GUI_NAME then
						for _, d in ipairs(ch:GetDescendants()) do
							if d:IsA("ImageLabel") or d:IsA("ImageButton") then
								scanInst(d, w)
							end
						end
					end
				end
			end
			toast("Scanned Game UI (" .. #S.List .. " IDs)")
		end)

		mkWBtn("Scan All Playing Animations", Color3.fromRGB(218, 96, 172), function()
			setTab("Inspect")
			if not S.Keep then clearList(true) end
			TargetLbl.Text = "[World] Live Animations"
			for _, d in ipairs(workspace:GetDescendants()) do
				if d:IsA("Animator") then
					scanInst(d, nil)
				end
			end
			toast("Scanned Animations (" .. #S.List .. " IDs)")
		end)

		mkWBtn("Deep Workspace Scan (Lag-Free)", T.Gld, function()
			if S.Deep then toast("Already scanning...") return end
			S.Deep = true
			setTab("Inspect")
			if not S.Keep then clearList(true) end
			TargetLbl.Text = "[World] Deep Scan..."
			spawnFn(function()
				local ds = workspace:GetDescendants()
				for i, d in ipairs(ds) do
					if not S.Run then break end
					if PROPS[d.ClassName] then
						scanInst(d, nil)
					end
					if i % 300 == 0 then
						StatLbl.Text = "Scanning " .. i .. "/" .. #ds
						waitFn()
					end
				end
				S.Deep = false
				TargetLbl.Text = "[World] Deep Scan Done"
				applyFilter()
				toast("Done (" .. #S.List .. " IDs)")
			end)
		end)

		-- Raycast (PC Click + Mobile Tap) & Character Touch
		local function rayPos(x, y, vpMode)
			local c = workspace.CurrentCamera
			if not c then return nil end
			local r = vpMode and c:ViewportPointToRay(x, y) or c:ScreenPointToRay(x, y)
			local p = RaycastParams.new()
			p.FilterType = Enum.RaycastFilterType.Exclude
			p.IgnoreWater = true
			p.FilterDescendantsInstances = LP.Character and { LP.Character } or {}
			local res = workspace:Raycast(r.Origin, r.Direction * 1000, p)
			return res and res.Instance or nil
		end

		addC(S.Conns, RunService.RenderStepped:Connect(function()
			if not S.Run or not S.Point or S.Min or S.Tab ~= "Inspect" or (UIS.TouchEnabled and not UIS.MouseEnabled) then
				HoverBox.Adornee = nil
				return
			end
			local m = UIS:GetMouseLocation()
			local h = rayPos(m.X, m.Y, true)
			HoverBox.Adornee = (h and h:IsA("BasePart") and not h:IsA("Terrain")) and getRoot(h) or nil
		end))

		addC(S.Conns, UIS.InputBegan:Connect(function(inp, gp)
			if gp or not S.Run then return end
			if inp.KeyCode == Enum.KeyCode.RightShift then
				S.Min = not S.Min
				Main.Visible = not S.Min
				Dock.Visible = S.Min
				return
			end
			if S.Point and inp.UserInputType == Enum.UserInputType.MouseButton1 then
				local h = rayPos(inp.Position.X, inp.Position.Y, false)
				if h then inspectPart(h, "Point") end
			end
		end))

		pcall(function()
			addC(S.Conns, UIS.TouchTapInWorld:Connect(function(pos, ui)
				if ui or not S.Run or not S.Point then return end
				local h = rayPos(pos.X, pos.Y, false)
				if h then inspectPart(h, "Tap") end
			end))
		end)

		local function bindChar(ch)
			clrC(S.TConns)
			if not ch then return end
			local function hook(pt)
				if not pt:IsA("BasePart") then return end
				addC(S.TConns, pt.Touched:Connect(function(hit)
					if not S.Run or not S.Touch or not hit or not hit:IsA("BasePart") or hit:IsA("Terrain") or hit:IsDescendantOf(ch) then
						return
					end
					local rt = getRoot(hit)
					local now = clockFn()
					if S.Cooldown[rt] and (now - S.Cooldown[rt]) < 1.5 then return end
					S.Cooldown[rt] = now
					inspectPart(hit, "Touch")
				end))
			end
			for _, d in ipairs(ch:GetDescendants()) do
				hook(d)
			end
			addC(S.TConns, ch.DescendantAdded:Connect(hook))
		end

		if LP.Character then bindChar(LP.Character) end
		addC(S.Conns, LP.CharacterAdded:Connect(bindChar))

		-- Dragging, Minimize & Close
		local function mkDrag(hdl, frm)
			local drg, mov, dInp, dStart, sPos = false, false, nil, nil, nil
			addC(S.Conns, hdl.InputBegan:Connect(function(i)
				if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
					drg = true
					mov = false
					dStart = i.Position
					sPos = frm.Position
					i.Changed:Connect(function()
						if i.UserInputState == Enum.UserInputState.End then
							drg = false
						end
					end)
				end
			end))
			addC(S.Conns, hdl.InputChanged:Connect(function(i)
				if i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch then
					dInp = i
				end
			end))
			addC(S.Conns, UIS.InputChanged:Connect(function(i)
				if drg and (i == dInp or i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
					local d = i.Position - dStart
					if d.Magnitude > 5 then mov = true end
					local sc = (workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize) or Vector2.new(840, 400)
					local sz = frm.AbsoluteSize
					local nx = math.clamp(sPos.X.Scale * sc.X + sPos.X.Offset + d.X, 4, math.max(4, sc.X - sz.X - 4))
					local ny = math.clamp(sPos.Y.Scale * sc.Y + sPos.Y.Offset + d.Y, 4, math.max(4, sc.Y - sz.Y - 4))
					frm.Position = UDim2.fromOffset(math.floor(nx), math.floor(ny))
				end
			end))
			return function() return mov end
		end

		mkDrag(Header, Main)
		local dockDrag = mkDrag(Dock, Dock)

		MinBtn.MouseButton1Click:Connect(function()
			S.Min = true
			HoverBox.Adornee = nil
			Main.Visible = false
			Dock.Visible = true
		end)

		Dock.MouseButton1Click:Connect(function()
			if not dockDrag() then
				S.Min = false
				Dock.Visible = false
				Main.Visible = true
			end
		end)

		CloseBtn.MouseButton1Click:Connect(function()
			S.Run = false
			stopAudio()
			clrC(S.TConns)
			clrC(S.WConns)
			clrC(S.Conns)
			pcall(function() HoverBox:Destroy() end)
			pcall(function() SG:Destroy() end)
		end)

		pcall(loadPlayers)
		notify("Asset ID Extractor PRO", "Loaded! Tap objects or use tabs.")
	end, function(e)
		return tostring(e)
	end)

	if not okMain then
		warn("[AssetIdExtractor] Startup Error:", errMain)
		notify("AssetIdExtractor Error", tostring(errMain))
	end
end)()
