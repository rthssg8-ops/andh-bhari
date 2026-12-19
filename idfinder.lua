-- Decal, Video & Animation Effect ID Finder (Tool Edition v3.1 - Fixed)
-- PC & Mobile (Delta Executor + Roblox Studio) compatible
-- Features:
--   * Equippable "Decal Finder" Tool in Backpack (auto-restores on respawn)
--   * Captures Decals, Textures, VideoFrames, Flipbook/SpriteSheet VFX,
--     ParticleEmitters, Beams, Trails, SurfaceGui/BillboardGui Images,
--     Mesh/Clothing textures, AND playing character/NPC Animations.
--   * Live Watch mode records frame-swapping GIF/video loops & live VFX/anims.
--   * Dedicated History tab recording every ID with its type, source object,
--     auto-fetched Roblox asset name, timestamp, and persistent file save.

local function main()
	local Players = game:GetService("Players")
	local UserInputService = game:GetService("UserInputService")
	local StarterGui = game:GetService("StarterGui")
	local Workspace = game:GetService("Workspace")
	local MarketplaceService = game:GetService("MarketplaceService")
	local HttpService = game:GetService("HttpService")

	local LocalPlayer = Players.LocalPlayer
	while not LocalPlayer do
		task.wait(0.1)
		LocalPlayer = Players.LocalPlayer
	end

	-- Clean up any previous instance if re-executed
	local env = (type(getgenv) == "function" and getgenv()) or _G
	if type(env._DecalIdFinderCleanup) == "function" then
		pcall(env._DecalIdFinderCleanup)
	end

	local TOOL_NAME = "Decal Finder"
	local GUI_NAME = "DecalIdFinderGui"
	local HISTORY_FILE = "DecalIdFinder_History.json"

	local connections = {}
	local watchConns = {}

	local foundItems = {}
	local foundSet = {}

	local historyItems = {}
	local historyMap = {}
	local assetNameCache = {}
	local nameSubscribers = {}

	local activeTab = "Scanner"
	local scanMode = "Model"
	local watchEnabled = true
	local isMinimized = false
	local isClosed = false
	local toolEquipped = false
	local lastScanTime = 0
	local watchedRoot = nil

	local selectionBox = nil
	local hoverConn = nil

	local function track(conn)
		if conn then
			table.insert(connections, conn)
		end
		return conn
	end

	local function trackWatch(conn)
		if conn then
			table.insert(watchConns, conn)
		end
		return conn
	end

	local function clearWatchers()
		for _, conn in ipairs(watchConns) do
			pcall(function()
				conn:Disconnect()
			end)
		end
		watchConns = {}
		watchedRoot = nil
	end

	local function notify(title, text)
		pcall(function()
			StarterGui:SetCore("SendNotification", {
				Title = title,
				Text = text,
				Duration = 4,
			})
		end)
	end

	local function addCorner(parent, radius)
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, radius)
		c.Parent = parent
		return c
	end

	local function copyToClipboard(text)
		local fn = (type(setclipboard) == "function" and setclipboard)
			or (type(toclipboard) == "function" and toclipboard)
			or (type(Clipboard) == "table" and type(Clipboard.set) == "function" and Clipboard.set)
		if fn then
			local ok = pcall(fn, tostring(text))
			return ok
		end
		return false
	end

	local function saveHistoryToDisk()
		if type(writefile) ~= "function" then
			return
		end
		pcall(function()
			local encoded = HttpService:JSONEncode(historyItems)
			writefile(HISTORY_FILE, encoded)
		end)
	end

	local function loadHistoryFromDisk()
		if type(readfile) ~= "function" then
			return {}
		end
		local exists = true
		if type(isfile) == "function" then
			local ok, res = pcall(isfile, HISTORY_FILE)
			exists = ok and res == true
		end
		if not exists then
			return {}
		end
		local ok, raw = pcall(readfile, HISTORY_FILE)
		if not ok or type(raw) ~= "string" or raw == "" then
			return {}
		end
		local ok2, decoded = pcall(function()
			return HttpService:JSONDecode(raw)
		end)
		if ok2 and type(decoded) == "table" then
			return decoded
		end
		return {}
	end

	local function extractNumericId(raw)
		if raw == nil then
			return nil
		end
		local s = tostring(raw)
		if s == "" then
			return nil
		end
		local id = string.match(s, "rbxassetid://(%d+)")
			or string.match(s, "[?&]id=(%d+)")
			or string.match(s, "id=(%d+)")
			or string.match(s, "^%s*(%d+)%s*$")
		if id and id ~= "0" then
			return id
		end
		return nil
	end

	local function getTimeStamp()
		local ok, ts = pcall(function()
			return os.date("%H:%M:%S")
		end)
		return (ok and ts) or "00:00:00"
	end

	local function resolveAssetName(id, onResolved)
		if assetNameCache[id] then
			if assetNameCache[id] ~= "" then
				onResolved(assetNameCache[id])
			end
			return
		end
		if nameSubscribers[id] then
			table.insert(nameSubscribers[id], onResolved)
			return
		end
		nameSubscribers[id] = { onResolved }
		task.spawn(function()
			local numId = tonumber(id)
			local resolved = ""
			if numId then
				local ok, info = pcall(function()
					return MarketplaceService:GetProductInfo(numId)
				end)
				if ok and type(info) == "table" and type(info.Name) == "string" and info.Name ~= "" then
					resolved = info.Name
				end
			end
			assetNameCache[id] = resolved
			local subs = nameSubscribers[id]
			nameSubscribers[id] = nil
			if resolved ~= "" and subs then
				for _, cb in ipairs(subs) do
					pcall(cb, resolved)
				end
			end
		end)
	end

	local function mountGui(gui)
		local parented = false
		if type(gethui) == "function" then
			local ok, hui = pcall(gethui)
			if ok and hui then
				local ok2 = pcall(function()
					gui.Parent = hui
				end)
				parented = ok2 and gui.Parent ~= nil
			end
		end
		if not parented then
			local ok = pcall(function()
				gui.Parent = game:GetService("CoreGui")
			end)
			parented = ok and gui.Parent ~= nil
		end
		if not parented then
			local pg = LocalPlayer:WaitForChild("PlayerGui", 10)
			if pg then
				gui.Parent = pg
			end
		end
	end

	local function removeExistingTools()
		local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
		if bp then
			for _, child in ipairs(bp:GetChildren()) do
				if child:IsA("Tool") and child.Name == TOOL_NAME then
					child:Destroy()
				end
			end
		end
		local char = LocalPlayer.Character
		if char then
			for _, child in ipairs(char:GetChildren()) do
				if child:IsA("Tool") and child.Name == TOOL_NAME then
					child:Destroy()
				end
			end
		end
	end

	-- Build UI
	local ScreenGui = Instance.new("ScreenGui")
	ScreenGui.Name = GUI_NAME
	ScreenGui.ResetOnSpawn = false
	ScreenGui.IgnoreGuiInset = true
	ScreenGui.DisplayOrder = 999999
	ScreenGui.Enabled = true
	mountGui(ScreenGui)

	local Main = Instance.new("Frame")
	Main.Name = "Main"
	Main.Size = UDim2.new(0, 336, 0, 405)
	Main.Position = UDim2.new(0.5, -168, 0.5, -202)
	Main.BackgroundColor3 = Color3.fromRGB(18, 20, 26)
	Main.BorderSizePixel = 0
	Main.Active = true
	Main.Parent = ScreenGui
	addCorner(Main, 10)

	pcall(function()
		local stroke = Instance.new("UIStroke")
		stroke.Color = Color3.fromRGB(58, 66, 86)
		stroke.Thickness = 1
		stroke.Parent = Main
	end)

	-- Top Bar (Draggable)
	local TopBar = Instance.new("Frame")
	TopBar.Name = "TopBar"
	TopBar.Size = UDim2.new(1, 0, 0, 34)
	TopBar.BackgroundColor3 = Color3.fromRGB(26, 30, 40)
	TopBar.BorderSizePixel = 0
	TopBar.Parent = Main
	addCorner(TopBar, 10)

	local Title = Instance.new("TextLabel")
	Title.Size = UDim2.new(1, -76, 1, 0)
	Title.Position = UDim2.new(0, 12, 0, 0)
	Title.BackgroundTransparency = 1
	Title.Font = Enum.Font.GothamBold
	Title.Text = "Decal / Video / VFX Finder"
	Title.TextColor3 = Color3.fromRGB(235, 240, 250)
	Title.TextSize = 13
	Title.TextXAlignment = Enum.TextXAlignment.Left
	Title.Parent = TopBar

	local MinBtn = Instance.new("TextButton")
	MinBtn.Size = UDim2.new(0, 26, 0, 24)
	MinBtn.Position = UDim2.new(1, -60, 0, 5)
	MinBtn.BackgroundColor3 = Color3.fromRGB(42, 48, 64)
	MinBtn.BorderSizePixel = 0
	MinBtn.Font = Enum.Font.GothamBold
	MinBtn.Text = "-"
	MinBtn.TextColor3 = Color3.fromRGB(230, 235, 245)
	MinBtn.TextSize = 15
	MinBtn.Parent = TopBar
	addCorner(MinBtn, 6)

	local CloseBtn = Instance.new("TextButton")
	CloseBtn.Size = UDim2.new(0, 26, 0, 24)
	CloseBtn.Position = UDim2.new(1, -30, 0, 5)
	CloseBtn.BackgroundColor3 = Color3.fromRGB(165, 52, 62)
	CloseBtn.BorderSizePixel = 0
	CloseBtn.Font = Enum.Font.GothamBold
	CloseBtn.Text = "X"
	CloseBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	CloseBtn.TextSize = 13
	CloseBtn.Parent = TopBar
	addCorner(CloseBtn, 6)

	-- Content Container
	local Body = Instance.new("Frame")
	Body.Name = "Body"
	Body.Size = UDim2.new(1, 0, 1, -34)
	Body.Position = UDim2.new(0, 0, 0, 34)
	Body.BackgroundTransparency = 1
	Body.Parent = Main

	-- Tab Switcher Bar (Scanner | History)
	local TabBar = Instance.new("Frame")
	TabBar.Size = UDim2.new(1, -16, 0, 26)
	TabBar.Position = UDim2.new(0, 8, 0, 6)
	TabBar.BackgroundColor3 = Color3.fromRGB(13, 15, 20)
	TabBar.BorderSizePixel = 0
	TabBar.Parent = Body
	addCorner(TabBar, 7)

	local ScannerTabBtn = Instance.new("TextButton")
	ScannerTabBtn.Size = UDim2.new(0.5, -3, 1, -4)
	ScannerTabBtn.Position = UDim2.new(0, 2, 0, 2)
	ScannerTabBtn.BackgroundColor3 = Color3.fromRGB(46, 92, 178)
	ScannerTabBtn.BorderSizePixel = 0
	ScannerTabBtn.Font = Enum.Font.GothamBold
	ScannerTabBtn.Text = "Scanner (0)"
	ScannerTabBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	ScannerTabBtn.TextSize = 11
	ScannerTabBtn.Parent = TabBar
	addCorner(ScannerTabBtn, 5)

	local HistoryTabBtn = Instance.new("TextButton")
	HistoryTabBtn.Size = UDim2.new(0.5, -3, 1, -4)
	HistoryTabBtn.Position = UDim2.new(0.5, 1, 0, 2)
	HistoryTabBtn.BackgroundColor3 = Color3.fromRGB(26, 30, 40)
	HistoryTabBtn.BorderSizePixel = 0
	HistoryTabBtn.Font = Enum.Font.Gotham
	HistoryTabBtn.Text = "History (0)"
	HistoryTabBtn.TextColor3 = Color3.fromRGB(175, 185, 205)
	HistoryTabBtn.TextSize = 11
	HistoryTabBtn.Parent = TabBar
	addCorner(HistoryTabBtn, 5)

	-- Control Bar
	local Controls = Instance.new("Frame")
	Controls.Size = UDim2.new(1, -16, 0, 26)
	Controls.Position = UDim2.new(0, 8, 0, 38)
	Controls.BackgroundTransparency = 1
	Controls.Parent = Body

	local function makeBtn(text, xScale, wScale, xOff, wOff, bg)
		local b = Instance.new("TextButton")
		b.Size = UDim2.new(wScale, wOff, 1, 0)
		b.Position = UDim2.new(xScale, xOff, 0, 0)
		b.BackgroundColor3 = bg
		b.BorderSizePixel = 0
		b.Font = Enum.Font.GothamBold
		b.Text = text
		b.TextColor3 = Color3.fromRGB(240, 244, 252)
		b.TextSize = 11
		b.Parent = Controls
		addCorner(b, 6)
		return b
	end

	local ModeBtn = makeBtn("Model", 0, 0.24, 0, -3, Color3.fromRGB(46, 92, 178))
	local WatchBtn = makeBtn("Watch: ON", 0.24, 0.30, 1, -3, Color3.fromRGB(36, 130, 84))
	local CopyAllBtn = makeBtn("Copy All", 0.54, 0.26, 2, -3, Color3.fromRGB(42, 52, 72))
	local ClearBtn = makeBtn("Clear", 0.80, 0.20, 3, -3, Color3.fromRGB(64, 44, 52))

	-- Status Label
	local Status = Instance.new("TextLabel")
	Status.Size = UDim2.new(1, -16, 0, 20)
	Status.Position = UDim2.new(0, 8, 0, 68)
	Status.BackgroundTransparency = 1
	Status.Font = Enum.Font.Gotham
	Status.Text = "Equip 'Decal Finder' & click/tap any object"
	Status.TextColor3 = Color3.fromRGB(165, 178, 202)
	Status.TextSize = 11
	Status.TextXAlignment = Enum.TextXAlignment.Left
	pcall(function()
		Status.TextTruncate = Enum.TextTruncate.AtEnd
	end)
	Status.Parent = Body

	local function makeScrollList(visible)
		local sf = Instance.new("ScrollingFrame")
		sf.Size = UDim2.new(1, -16, 1, -98)
		sf.Position = UDim2.new(0, 8, 0, 90)
		sf.BackgroundColor3 = Color3.fromRGB(13, 15, 20)
		sf.BorderSizePixel = 0
		sf.ScrollBarThickness = 5
		sf.ScrollBarImageColor3 = Color3.fromRGB(80, 96, 128)
		sf.CanvasSize = UDim2.new(0, 0, 0, 0)
		sf.Visible = visible
		sf.Parent = Body
		addCorner(sf, 8)

		local pad = Instance.new("UIPadding")
		pad.PaddingTop = UDim.new(0, 6)
		pad.PaddingBottom = UDim.new(0, 6)
		pad.PaddingLeft = UDim.new(0, 6)
		pad.PaddingRight = UDim.new(0, 6)
		pad.Parent = sf

		local lay = Instance.new("UIListLayout")
		lay.Padding = UDim.new(0, 6)
		lay.SortOrder = Enum.SortOrder.LayoutOrder
		lay.Parent = sf

		track(lay:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
			sf.CanvasSize = UDim2.new(0, 0, 0, lay.AbsoluteContentSize.Y + 12)
		end))

		return sf, lay
	end

	local ListFrame, ListLayout = makeScrollList(true)
	local HistoryFrame, HistoryLayout = makeScrollList(false)

	local function updateTabCounts()
		ScannerTabBtn.Text = "Scanner (" .. #foundItems .. ")"
		HistoryTabBtn.Text = "History (" .. #historyItems .. ")"
	end

	local function switchTab(tabName)
		activeTab = tabName
		local isScanner = (tabName == "Scanner")
		ListFrame.Visible = isScanner
		HistoryFrame.Visible = not isScanner

		ScannerTabBtn.BackgroundColor3 = isScanner and Color3.fromRGB(46, 92, 178) or Color3.fromRGB(26, 30, 40)
		ScannerTabBtn.TextColor3 = isScanner and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(175, 185, 205)
		ScannerTabBtn.Font = isScanner and Enum.Font.GothamBold or Enum.Font.Gotham

		HistoryTabBtn.BackgroundColor3 = (not isScanner) and Color3.fromRGB(46, 92, 178) or Color3.fromRGB(26, 30, 40)
		HistoryTabBtn.TextColor3 = (not isScanner) and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(175, 185, 205)
		HistoryTabBtn.Font = (not isScanner) and Enum.Font.GothamBold or Enum.Font.Gotham

		if isScanner then
			Status.Text = watchedRoot and ("Watching " .. watchedRoot.Name .. " (Total: " .. #foundItems .. ")") or "Equip 'Decal Finder' & click/tap any object"
		else
			Status.Text = "History: " .. #historyItems .. " recorded ID(s) with names & sources"
		end
	end

	track(ScannerTabBtn.MouseButton1Click:Connect(function()
		switchTab("Scanner")
	end))

	track(HistoryTabBtn.MouseButton1Click:Connect(function()
		switchTab("History")
	end))

	-- Dragging (PC + Mobile Touch)
	do
		local dragging = false
		local dragStart, startPos

		track(TopBar.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = true
				dragStart = input.Position
				startPos = Main.Position
				input.Changed:Connect(function()
					if input.UserInputState == Enum.UserInputState.End then
						dragging = false
					end
				end)
			end
		end))

		track(UserInputService.InputChanged:Connect(function(input)
			if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
				local delta = input.Position - dragStart
				Main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
			end
		end))
	end

	local function formatCardHeader(item)
		local label = item.assetName
		if label and label ~= "" then
			return "[" .. item.className .. "] " .. label
		end
		return "[" .. item.className .. "] " .. (item.instName or "Unknown")
	end

	local function formatCardSub(item)
		local src = item.sourceName and item.sourceName ~= "" and ("Source: " .. item.sourceName) or ""
		if item.instName and item.instName ~= "" and item.assetName and item.assetName ~= "" then
			src = item.instName .. (src ~= "" and (" | " .. src) or "")
		end
		if item.timestamp and item.timestamp ~= "" then
			src = (src ~= "" and (src .. " | ") or "") .. item.timestamp
		end
		return src ~= "" and src or item.className
	end

	local function createCard(parentList, parentLayout, item, order)
		local card = Instance.new("Frame")
		card.Size = UDim2.new(1, 0, 0, 68)
		card.BackgroundColor3 = Color3.fromRGB(24, 28, 38)
		card.BorderSizePixel = 0
		card.LayoutOrder = order or 0
		card.Parent = parentList
		addCorner(card, 7)

		if item.isBadge then
			local badge = Instance.new("TextLabel")
			badge.Size = UDim2.new(0, 48, 0, 48)
			badge.Position = UDim2.new(0, 6, 0, 10)
			badge.BackgroundColor3 = Color3.fromRGB(
				item.badgeR or 98,
				item.badgeG or 62,
				item.badgeB or 168
			)
			badge.BorderSizePixel = 0
			badge.Font = Enum.Font.GothamBold
			badge.Text = item.badgeText or "ID"
			badge.TextColor3 = Color3.fromRGB(245, 248, 255)
			badge.TextSize = 11
			badge.Parent = card
			addCorner(badge, 5)
		else
			local thumb = Instance.new("ImageLabel")
			thumb.Size = UDim2.new(0, 48, 0, 48)
			thumb.Position = UDim2.new(0, 6, 0, 10)
			thumb.BackgroundColor3 = Color3.fromRGB(16, 18, 24)
			thumb.BorderSizePixel = 0
			thumb.Image = item.rbxId
			thumb.ScaleType = Enum.ScaleType.Fit
			thumb.Parent = card
			addCorner(thumb, 5)
		end

		local nameLbl = Instance.new("TextLabel")
		nameLbl.Size = UDim2.new(1, -120, 0, 16)
		nameLbl.Position = UDim2.new(0, 60, 0, 6)
		nameLbl.BackgroundTransparency = 1
		nameLbl.Font = Enum.Font.GothamBold
		nameLbl.Text = formatCardHeader(item)
		nameLbl.TextColor3 = Color3.fromRGB(235, 240, 250)
		nameLbl.TextSize = 11
		nameLbl.TextXAlignment = Enum.TextXAlignment.Left
		pcall(function()
			nameLbl.TextTruncate = Enum.TextTruncate.AtEnd
		end)
		nameLbl.Parent = card

		local subLbl = Instance.new("TextLabel")
		subLbl.Size = UDim2.new(1, -120, 0, 14)
		subLbl.Position = UDim2.new(0, 60, 0, 22)
		subLbl.BackgroundTransparency = 1
		subLbl.Font = Enum.Font.Gotham
		subLbl.Text = formatCardSub(item)
		subLbl.TextColor3 = Color3.fromRGB(150, 164, 190)
		subLbl.TextSize = 10
		subLbl.TextXAlignment = Enum.TextXAlignment.Left
		pcall(function()
			subLbl.TextTruncate = Enum.TextTruncate.AtEnd
		end)
		subLbl.Parent = card

		local idBox = Instance.new("TextBox")
		idBox.Size = UDim2.new(1, -120, 0, 22)
		idBox.Position = UDim2.new(0, 60, 0, 40)
		idBox.BackgroundColor3 = Color3.fromRGB(16, 18, 25)
		idBox.BorderSizePixel = 0
		idBox.Font = Enum.Font.Code
		idBox.Text = item.rbxId
		idBox.TextColor3 = Color3.fromRGB(122, 204, 255)
		idBox.TextSize = 11
		idBox.TextXAlignment = Enum.TextXAlignment.Left
		idBox.ClearTextOnFocus = false
		pcall(function()
			idBox.TextEditable = false
		end)
		idBox.Parent = card
		addCorner(idBox, 4)

		local copyBtn = Instance.new("TextButton")
		copyBtn.Size = UDim2.new(0, 48, 0, 30)
		copyBtn.Position = UDim2.new(1, -54, 0.5, -15)
		copyBtn.BackgroundColor3 = Color3.fromRGB(46, 92, 178)
		copyBtn.BorderSizePixel = 0
		copyBtn.Font = Enum.Font.GothamBold
		copyBtn.Text = "Copy"
		copyBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
		copyBtn.TextSize = 11
		copyBtn.Parent = card
		addCorner(copyBtn, 5)

		copyBtn.MouseButton1Click:Connect(function()
			local ok = copyToClipboard(item.rbxId)
			copyBtn.Text = ok and "OK!" or "Box"
			if not ok then
				pcall(function()
					idBox:CaptureFocus()
					idBox.SelectionStart = 1
					idBox.CursorPosition = #idBox.Text + 1
				end)
			end
			task.delay(1.1, function()
				if copyBtn and copyBtn.Parent then
					copyBtn.Text = "Copy"
				end
			end)
		end)

		if parentLayout then
			parentList.CanvasSize = UDim2.new(0, 0, 0, parentLayout.AbsoluteContentSize.Y + 12)
		end

		return nameLbl, subLbl
	end

	local function addToHistory(item)
		local key = (item.isBadge and ((item.badgeText or "ID") .. ":") or "IMG:") .. item.id
		if historyMap[key] then
			return
		end
		local entry = {
			id = item.id,
			rbxId = item.rbxId,
			className = item.className,
			instName = item.instName,
			sourceName = item.sourceName,
			assetName = item.assetName or "",
			timestamp = item.timestamp or getTimeStamp(),
			isBadge = item.isBadge,
			badgeText = item.badgeText,
			badgeR = item.badgeR,
			badgeG = item.badgeG,
			badgeB = item.badgeB,
		}
		table.insert(historyItems, entry)
		historyMap[key] = entry

		local hNameLbl, hSubLbl = createCard(HistoryFrame, HistoryLayout, entry, -#historyItems)
		updateTabCounts()
		saveHistoryToDisk()

		if entry.assetName == "" then
			resolveAssetName(entry.id, function(resolved)
				entry.assetName = resolved
				if hNameLbl and hNameLbl.Parent then
					hNameLbl.Text = formatCardHeader(entry)
				end
				if hSubLbl and hSubLbl.Parent then
					hSubLbl.Text = formatCardSub(entry)
				end
				saveHistoryToDisk()
			end)
		end
	end

	local function recordAsset(rawVal, label, instName, sourceName, isBadge, badgeText, badgeR, badgeG, badgeB, addedList)
		local id = extractNumericId(rawVal)
		if not id then
			return
		end
		local key = (isBadge and ((badgeText or "ID") .. ":") or "IMG:") .. id
		if foundSet[key] then
			return
		end
		foundSet[key] = true

		local item = {
			id = id,
			rbxId = "rbxassetid://" .. id,
			className = label,
			instName = instName or "Unknown",
			sourceName = sourceName or "",
			assetName = assetNameCache[id] or "",
			timestamp = getTimeStamp(),
			isBadge = isBadge == true,
			badgeText = badgeText,
			badgeR = badgeR,
			badgeG = badgeG,
			badgeB = badgeB,
		}
		table.insert(foundItems, item)
		local sNameLbl, sSubLbl = createCard(ListFrame, ListLayout, item, -#foundItems)
		if addedList then
			table.insert(addedList, item)
		end

		addToHistory(item)
		updateTabCounts()

		if item.assetName == "" then
			resolveAssetName(item.id, function(resolved)
				item.assetName = resolved
				if sNameLbl and sNameLbl.Parent then
					sNameLbl.Text = formatCardHeader(item)
				end
				if sSubLbl and sSubLbl.Parent then
					sSubLbl.Text = formatCardSub(item)
				end
			end)
		end

		print(string.format("[DecalFinder] [%s] %s (%s) -> %s (ID: %s)", item.className, item.instName, item.sourceName, item.rbxId, item.id))
	end

	local function clearCurrentTab()
		if activeTab == "Scanner" then
			foundItems = {}
			foundSet = {}
			for _, child in ipairs(ListFrame:GetChildren()) do
				if child:IsA("Frame") then
					child:Destroy()
				end
			end
			ListFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
			updateTabCounts()
			Status.Text = watchedRoot and ("Scanner cleared. Watching " .. watchedRoot.Name .. "...") or "Scanner cleared (History kept)."
		else
			historyItems = {}
			historyMap = {}
			for _, child in ipairs(HistoryFrame:GetChildren()) do
				if child:IsA("Frame") then
					child:Destroy()
				end
			end
			HistoryFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
			saveHistoryToDisk()
			updateTabCounts()
			Status.Text = "History cleared."
		end
	end

	-- Extract Decal / Texture / Video / VFX / Animation IDs from a single instance
	local function inspectInstance(inst, sourceName, added)
		if not inst then
			return
		end
		local src = sourceName or (inst.Parent and inst.Parent.Name) or inst.Name

		if inst:IsA("VideoFrame") then
			local ok, val = pcall(function()
				return inst.Video
			end)
			if ok then
				recordAsset(val, "VideoFrame", inst.Name, src, true, "VIDEO", 168, 52, 96, added)
			end
			return
		end

		if inst:IsA("Animation") then
			local ok, val = pcall(function()
				return inst.AnimationId
			end)
			if ok then
				recordAsset(val, "Animation", inst.Name, src, true, "ANIM", 98, 62, 168, added)
			end
			return
		end

		if inst:IsA("Animator") then
			local ok, tracks = pcall(function()
				return inst:GetPlayingAnimationTracks()
			end)
			if ok and tracks then
				for _, trackObj in ipairs(tracks) do
					local anim = trackObj.Animation
					if anim then
						recordAsset(anim.AnimationId, "PlayingAnim", anim.Name, src, true, "ANIM", 98, 62, 168, added)
					end
				end
			end
			return
		end

		local checks = nil
		if inst:IsA("Decal") or inst:IsA("Texture") then
			checks = { { prop = "Texture", label = inst.ClassName } }
		elseif inst:IsA("ImageLabel") or inst:IsA("ImageButton") then
			local label = inst.ClassName
			pcall(function()
				if inst.ImageRectSize and (inst.ImageRectSize.X > 0 or inst.ImageRectSize.Y > 0) then
					label = "SpriteSheet"
				end
			end)
			checks = { { prop = "Image", label = label } }
		elseif inst:IsA("ParticleEmitter") then
			local label = "Particle"
			pcall(function()
				if inst.FlipbookLayout and inst.FlipbookLayout ~= Enum.ParticleFlipbookLayout.None then
					label = "FlipbookVFX"
				end
			end)
			checks = { { prop = "Texture", label = label } }
		elseif inst:IsA("Beam") or inst:IsA("Trail") then
			checks = { { prop = "Texture", label = inst.ClassName } }
		elseif inst:IsA("MeshPart") then
			checks = { { prop = "TextureID", label = "MeshPart" } }
		elseif inst:IsA("SpecialMesh") then
			checks = { { prop = "TextureId", label = "SpecialMesh" } }
		elseif inst:IsA("SurfaceAppearance") then
			checks = { { prop = "ColorMap", label = "SurfaceApp" } }
		elseif inst:IsA("Shirt") then
			checks = { { prop = "ShirtTemplate", label = "Shirt" } }
		elseif inst:IsA("Pants") then
			checks = { { prop = "PantsTemplate", label = "Pants" } }
		elseif inst:IsA("ShirtGraphic") then
			checks = { { prop = "Graphic", label = "T-Shirt" } }
		end

		if not checks then
			return
		end

		for _, entry in ipairs(checks) do
			local ok, val = pcall(function()
				return inst[entry.prop]
			end)
			if ok then
				recordAsset(val, entry.label, inst.Name, src, false, nil, nil, nil, nil, added)
			end
		end
	end

	-- Attach live property watchers to catch frame-swapping animated decals, videos, VFX, and playing animations
	local function attachInstanceWatcher(inst, sourceName)
		if not inst or not watchEnabled then
			return
		end

		local function onLiveChange()
			local liveAdded = {}
			inspectInstance(inst, sourceName, liveAdded)
			if #liveAdded > 0 and watchedRoot and activeTab == "Scanner" then
				Status.Text = string.format("Live +%d on %s (Total: %d)", #liveAdded, watchedRoot.Name, #foundItems)
			end
		end

		if inst:IsA("Decal") or inst:IsA("Texture") or inst:IsA("ParticleEmitter") or inst:IsA("Beam") or inst:IsA("Trail") then
			pcall(function()
				trackWatch(inst:GetPropertyChangedSignal("Texture"):Connect(onLiveChange))
			end)
		elseif inst:IsA("ImageLabel") or inst:IsA("ImageButton") then
			pcall(function()
				trackWatch(inst:GetPropertyChangedSignal("Image"):Connect(onLiveChange))
			end)
		elseif inst:IsA("VideoFrame") then
			pcall(function()
				trackWatch(inst:GetPropertyChangedSignal("Video"):Connect(onLiveChange))
			end)
		elseif inst:IsA("Animator") then
			pcall(function()
				trackWatch(inst.AnimationPlayed:Connect(function(trackObj)
					if trackObj and trackObj.Animation then
						local liveAdded = {}
						recordAsset(trackObj.Animation.AnimationId, "PlayingAnim", trackObj.Animation.Name, sourceName, true, "ANIM", 98, 62, 168, liveAdded)
						if #liveAdded > 0 and watchedRoot and activeTab == "Scanner" then
							Status.Text = string.format("Live Anim on %s (Total: %d)", watchedRoot.Name, #foundItems)
						end
					end
				end))
			end)
		end
	end

	local function watchRootObject(root)
		clearWatchers()
		if not watchEnabled or not root then
			return
		end
		watchedRoot = root
		local srcName = root.Name
		attachInstanceWatcher(root, srcName)
		for _, desc in ipairs(root:GetDescendants()) do
			attachInstanceWatcher(desc, srcName)
		end
		trackWatch(root.DescendantAdded:Connect(function(desc)
			local liveAdded = {}
			inspectInstance(desc, srcName, liveAdded)
			attachInstanceWatcher(desc, srcName)
			if #liveAdded > 0 and watchedRoot and activeTab == "Scanner" then
				Status.Text = string.format("Live +%d spawned on %s (Total: %d)", #liveAdded, watchedRoot.Name, #foundItems)
			end
		end))
	end

	local function getScanRoot(target)
		if scanMode == "Part" then
			return target
		end
		local topModel = nil
		local cur = target
		while cur and cur ~= Workspace and cur ~= game do
			if cur:IsA("Model") then
				topModel = cur
			end
			cur = cur.Parent
		end
		return topModel or target
	end

	local function scanTarget(target)
		if not target then
			Status.Text = "Nothing hit. Tap directly on an object."
			return
		end
		local now = os.clock()
		if now - lastScanTime < 0.15 then
			return
		end
		lastScanTime = now

		local root = getScanRoot(target)
		local srcName = root.Name
		local added = {}

		inspectInstance(root, srcName, added)
		for _, desc in ipairs(root:GetDescendants()) do
			inspectInstance(desc, srcName, added)
		end

		if watchEnabled then
			watchRootObject(root)
		else
			clearWatchers()
		end

		if activeTab == "Scanner" then
			local watchTag = watchEnabled and " [Watching]" or ""
			if #added > 0 then
				Status.Text = string.format("+%d ID(s) on %s (Total: %d)%s", #added, srcName, #foundItems, watchTag)
			else
				Status.Text = string.format("No new IDs on %s (Total: %d)%s", srcName, #foundItems, watchTag)
			end
		end
	end

	local function raycastFromRay(ray)
		if not ray then
			return nil
		end
		local params = RaycastParams.new()
		local okExclude = pcall(function()
			params.FilterType = Enum.RaycastFilterType.Exclude
		end)
		if not okExclude then
			pcall(function()
				params.FilterType = Enum.RaycastFilterType.Blacklist
			end)
		end
		local ignore = {}
		if LocalPlayer.Character then
			table.insert(ignore, LocalPlayer.Character)
		end
		params.FilterDescendantsInstances = ignore
		local result = Workspace:Raycast(ray.Origin, ray.Direction * 1000, params)
		return result and result.Instance or nil
	end

	local function raycastViewport(pos)
		local cam = Workspace.CurrentCamera
		if not cam then
			return nil
		end
		return raycastFromRay(cam:ViewportPointToRay(pos.X, pos.Y))
	end

	local function raycastScreen(pos)
		local cam = Workspace.CurrentCamera
		if not cam then
			return nil
		end
		return raycastFromRay(cam:ScreenPointToRay(pos.X, pos.Y))
	end

	-- Button Actions
	track(ModeBtn.MouseButton1Click:Connect(function()
		if scanMode == "Model" then
			scanMode = "Part"
			ModeBtn.Text = "Part"
			ModeBtn.BackgroundColor3 = Color3.fromRGB(122, 74, 178)
		else
			scanMode = "Model"
			ModeBtn.Text = "Model"
			ModeBtn.BackgroundColor3 = Color3.fromRGB(46, 92, 178)
		end
	end))

	track(WatchBtn.MouseButton1Click:Connect(function()
		watchEnabled = not watchEnabled
		if watchEnabled then
			WatchBtn.Text = "Watch: ON"
			WatchBtn.BackgroundColor3 = Color3.fromRGB(36, 130, 84)
			Status.Text = "Live Watch ON: click an object to record frames."
		else
			WatchBtn.Text = "Watch: OFF"
			WatchBtn.BackgroundColor3 = Color3.fromRGB(72, 78, 94)
			clearWatchers()
			Status.Text = "Live Watch OFF (static scan only)."
		end
	end))

	track(CopyAllBtn.MouseButton1Click:Connect(function()
		local sourceList = (activeTab == "History") and historyItems or foundItems
		if #sourceList == 0 then
			Status.Text = "Nothing to copy yet."
			return
		end
		local lines = {}
		for _, item in ipairs(sourceList) do
			local displayName = (item.assetName and item.assetName ~= "") and item.assetName or item.instName
			local srcTag = (item.sourceName and item.sourceName ~= "") and (" (" .. item.sourceName .. ")") or ""
			table.insert(lines, string.format("[%s] %s%s -> %s", item.className, displayName, srcTag, item.rbxId))
		end
		local ok = copyToClipboard(table.concat(lines, "\n"))
		Status.Text = ok and ("Copied " .. #lines .. " " .. activeTab .. " entry(s)!") or "Clipboard unavailable; copy from boxes."
	end))

	track(ClearBtn.MouseButton1Click:Connect(clearCurrentTab))

	track(MinBtn.MouseButton1Click:Connect(function()
		isMinimized = not isMinimized
		Body.Visible = not isMinimized
		Main.Size = isMinimized and UDim2.new(0, 336, 0, 34) or UDim2.new(0, 336, 0, 405)
		MinBtn.Text = isMinimized and "+" or "-"
	end))

	-- Selection Highlight Helper
	local function clearHoverHighlight()
		if hoverConn then
			hoverConn:Disconnect()
			hoverConn = nil
		end
		if selectionBox then
			selectionBox:Destroy()
			selectionBox = nil
		end
	end

	-- Give & Wire Up the Tool
	local function giveTool()
		if isClosed then
			return
		end
		removeExistingTools()

		local bp = LocalPlayer:WaitForChild("Backpack", 10)
		if not bp then
			return
		end

		local tool = Instance.new("Tool")
		tool.Name = TOOL_NAME
		tool.ToolTip = "Click or tap any object/player to find Decal, Video, VFX & Animation IDs"
		tool.RequiresHandle = false
		tool.CanBeDropped = false
		tool.Parent = bp

		tool.Equipped:Connect(function()
			toolEquipped = true
			if activeTab == "Scanner" then
				Status.Text = "Tool equipped! Click/tap any object or player."
			end

			clearHoverHighlight()
			pcall(function()
				selectionBox = Instance.new("SelectionBox")
				selectionBox.Name = "DecalFinderHover"
				selectionBox.Color3 = Color3.fromRGB(80, 190, 255)
				selectionBox.LineThickness = 0.04
				selectionBox.SurfaceTransparency = 0.85
				selectionBox.SurfaceColor3 = Color3.fromRGB(80, 190, 255)
				selectionBox.Parent = ScreenGui

				local mouse = LocalPlayer:GetMouse()
				hoverConn = mouse.Move:Connect(function()
					if selectionBox and toolEquipped then
						local target = mouse.Target
						if target and (not LocalPlayer.Character or not target:IsDescendantOf(LocalPlayer.Character)) then
							selectionBox.Adornee = (scanMode == "Model") and getScanRoot(target) or target
						else
							selectionBox.Adornee = nil
						end
					end
				end)
			end)
		end)

		tool.Unequipped:Connect(function()
			toolEquipped = false
			clearHoverHighlight()
		end)

		tool.Activated:Connect(function()
			local mouse = LocalPlayer:GetMouse()
			local target = mouse and mouse.Target or nil
			if not target or (LocalPlayer.Character and target:IsDescendantOf(LocalPlayer.Character)) then
				target = raycastViewport(UserInputService:GetMouseLocation())
			end
			scanTarget(target)
		end)
	end

	-- Mobile tap support while tool is equipped (uses ScreenPointToRay for exact mobile touch coords)
	track(UserInputService.TouchTapInWorld:Connect(function(touchPos, gameProcessed)
		if gameProcessed or not toolEquipped then
			return
		end
		local target = raycastScreen(touchPos)
		scanTarget(target)
	end))

	-- Re-give tool on respawn
	track(LocalPlayer.CharacterAdded:Connect(function()
		task.wait(0.5)
		if not isClosed then
			giveTool()
		end
	end))

	-- Full Cleanup
	local function cleanup()
		isClosed = true
		toolEquipped = false
		clearHoverHighlight()
		clearWatchers()
		for _, conn in ipairs(connections) do
			pcall(function()
				conn:Disconnect()
			end)
		end
		connections = {}
		removeExistingTools()
		if ScreenGui and ScreenGui.Parent then
			ScreenGui:Destroy()
		end
		env._DecalIdFinderCleanup = nil
	end

	env._DecalIdFinderCleanup = cleanup
	track(CloseBtn.MouseButton1Click:Connect(cleanup))

	-- Load any saved history from previous runs
	do
		local saved = loadHistoryFromDisk()
		for _, entry in ipairs(saved) do
			if type(entry) == "table" and entry.id and entry.rbxId then
				local key = (entry.isBadge and ((entry.badgeText or "ID") .. ":") or "IMG:") .. tostring(entry.id)
				if not historyMap[key] then
					table.insert(historyItems, entry)
					historyMap[key] = entry
					createCard(HistoryFrame, HistoryLayout, entry, -#historyItems)
				end
			end
		end
		updateTabCounts()
	end

	-- Start
	giveTool()
	notify("Decal & VFX Finder", "Tool ready! History loaded (" .. #historyItems .. ").")
	print("[DecalFinder] v3.1 Loaded! Equip 'Decal Finder' and tap any object.")
end

local ok, err = pcall(main)
if not ok then
	warn("[DecalFinder] Startup error: " .. tostring(err))
	pcall(function()
		game:GetService("StarterGui"):SetCore("SendNotification", {
			Title = "Decal Finder Error",
			Text = tostring(err),
			Duration = 6,
		})
	end)
end
