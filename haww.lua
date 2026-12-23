-- Delta Emote ID Finder (Compact & Smooth Edition)
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")

local player = Players.LocalPlayer
local GUI_NAME = "DeltaAnimFinder"

-- Cleanup any previous instance cleanly
local function destroyExisting(container)
	if not container then return end
	local old = container:FindFirstChild(GUI_NAME)
	if old then
		old:Destroy()
	end
end

local targetParent = nil
local okHui, hui = pcall(function()
	return (gethui and gethui()) or (get_hidden_gui and get_hidden_gui())
end)
if okHui and typeof(hui) == "Instance" then
	destroyExisting(hui)
	targetParent = hui
end
pcall(function() destroyExisting(CoreGui) end)
local playerGui = player:WaitForChild("PlayerGui")
destroyExisting(playerGui)

if not targetParent then
	local okCore = pcall(function()
		local probe = Instance.new("Folder")
		probe.Parent = CoreGui
		probe:Destroy()
	end)
	targetParent = okCore and CoreGui or playerGui
end

-- Helper: Safe clipboard copy across executors (Delta, Arceus, Codex, etc.)
local function copyToClipboard(text)
	local fn = setclipboard or toclipboard or (Clipboard and Clipboard.set)
	if typeof(fn) == "function" then
		local ok = pcall(fn, text)
		return ok
	end
	return false
end

-- Helper: Extract numeric ID from rbxassetid:// or url
local function extractNumericId(animId)
	if typeof(animId) ~= "string" then return "" end
	return animId:match("%d+") or animId
end

-- Helper: Smooth tween utility
local function tween(obj, info, props)
	local t = TweenService:Create(obj, info, props)
	t:Play()
	return t
end

local TWEEN_FAST = TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local TWEEN_SMOOTH = TweenInfo.new(0.24, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
local TWEEN_DRAG = TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

-- Theme palette (Compact Obsidian Glass)
local THEME = {
	Bg = Color3.fromRGB(16, 17, 22),
	Header = Color3.fromRGB(22, 24, 31),
	Surface = Color3.fromRGB(27, 30, 38),
	SurfaceHover = Color3.fromRGB(36, 40, 52),
	Stroke = Color3.fromRGB(52, 58, 74),
	Accent = Color3.fromRGB(0, 230, 145),
	AccentDim = Color3.fromRGB(18, 56, 44),
	Warn = Color3.fromRGB(255, 190, 75),
	Danger = Color3.fromRGB(240, 82, 96),
	Text = Color3.fromRGB(240, 243, 248),
	SubText = Color3.fromRGB(145, 152, 170),
}

-- Compact dimensions
local WIN_WIDTH = 236
local HEADER_HEIGHT = 28
local BODY_HEIGHT = 96
local HISTORY_EXTRA = 94

-- State
local connections = {}
local animConnection = nil
local isMinimized = false
local isHistoryOpen = false
local isLocked = false
local smartFilter = true
local currentFullId = ""
local currentNumId = ""
local historyList = {}
local MAX_HISTORY = 12

local IGNORED_ANIMATE_FOLDERS = {
	idle = true,
	walk = true,
	run = true,
	jump = true,
	fall = true,
	climb = true,
	swim = true,
	swimidle = true,
	sit = true,
	toolnone = true,
}

local function trackConn(conn)
	table.insert(connections, conn)
	return conn
end

local function isDefaultLocomotion(track)
	if not track or not track.Animation then return false end
	local anim = track.Animation
	local parent = anim.Parent
	if parent and IGNORED_ANIMATE_FOLDERS[string.lower(parent.Name)] then
		local grandParent = parent.Parent
		if grandParent and grandParent.Name == "Animate" then
			return true
		end
	end
	return false
end

-- Build ScreenGui
local screenGui = Instance.new("ScreenGui")
screenGui.Name = GUI_NAME
screenGui.ResetOnSpawn = false
screenGui.IgnoreGuiInset = true
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = targetParent

-- Main compact container
local frame = Instance.new("Frame")
frame.Name = "MainFrame"
frame.Size = UDim2.new(0, WIN_WIDTH, 0, HEADER_HEIGHT + BODY_HEIGHT)
frame.Position = UDim2.new(0.5, -math.floor(WIN_WIDTH / 2), 0.14, 0)
frame.BackgroundColor3 = THEME.Bg
frame.BackgroundTransparency = 0.06
frame.BorderSizePixel = 0
frame.ClipsDescendants = true
frame.Parent = screenGui

local mainCorner = Instance.new("UICorner")
mainCorner.CornerRadius = UDim.new(0, 10)
mainCorner.Parent = frame

local mainStroke = Instance.new("UIStroke")
mainStroke.Color = THEME.Stroke
mainStroke.Thickness = 1
mainStroke.Transparency = 0.35
mainStroke.Parent = frame

-- Subtle scale for open/close pop animation
local uiScale = Instance.new("UIScale")
uiScale.Scale = 0.92
uiScale.Parent = frame

-- Header (Drag handle)
local header = Instance.new("Frame")
header.Name = "Header"
header.Size = UDim2.new(1, 0, 0, HEADER_HEIGHT)
header.BackgroundColor3 = THEME.Header
header.BorderSizePixel = 0
header.Active = true
header.Parent = frame

local headerCorner = Instance.new("UICorner")
headerCorner.CornerRadius = UDim.new(0, 10)
headerCorner.Parent = header

-- Square off bottom corners of header when expanded
local headerFix = Instance.new("Frame")
headerFix.Size = UDim2.new(1, 0, 0, 8)
headerFix.Position = UDim2.new(0, 0, 1, -8)
headerFix.BackgroundColor3 = THEME.Header
headerFix.BorderSizePixel = 0
headerFix.Parent = header

local statusDot = Instance.new("Frame")
statusDot.Size = UDim2.new(0, 7, 0, 7)
statusDot.Position = UDim2.new(0, 10, 0.5, -3)
statusDot.BackgroundColor3 = THEME.Accent
statusDot.BorderSizePixel = 0
statusDot.Parent = header

local dotCorner = Instance.new("UICorner")
dotCorner.CornerRadius = UDim.new(1, 0)
dotCorner.Parent = statusDot

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -66, 1, 0)
title.Position = UDim2.new(0, 23, 0, 0)
title.BackgroundTransparency = 1
title.Text = "Emote ID Finder"
title.TextColor3 = THEME.Text
title.TextSize = 12
title.Font = Enum.Font.GothamBold
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = header

local function makeHeaderBtn(text, offsetX, hoverColor)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(0, 20, 0, 20)
	btn.Position = UDim2.new(1, offsetX, 0.5, -10)
	btn.BackgroundColor3 = THEME.Surface
	btn.BackgroundTransparency = 0.35
	btn.Text = text
	btn.TextColor3 = THEME.SubText
	btn.TextSize = 13
	btn.Font = Enum.Font.GothamBold
	btn.AutoButtonColor = false
	btn.Parent = header

	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 6)
	c.Parent = btn

	trackConn(btn.MouseEnter:Connect(function()
		tween(btn, TWEEN_FAST, { BackgroundColor3 = hoverColor or THEME.SurfaceHover, BackgroundTransparency = 0.1, TextColor3 = THEME.Text })
	end))
	trackConn(btn.MouseLeave:Connect(function()
		tween(btn, TWEEN_FAST, { BackgroundColor3 = THEME.Surface, BackgroundTransparency = 0.35, TextColor3 = THEME.SubText })
	end))
	return btn
end

local minBtn = makeHeaderBtn("-", -46, THEME.SurfaceHover)
local closeBtn = makeHeaderBtn("x", -23, THEME.Danger)

-- Body Container
local body = Instance.new("Frame")
body.Name = "Body"
body.Size = UDim2.new(1, 0, 1, -HEADER_HEIGHT)
body.Position = UDim2.new(0, 0, 0, HEADER_HEIGHT)
body.BackgroundTransparency = 1
body.Parent = frame

-- Subtle info label (shows animation name + numeric ID)
local infoLabel = Instance.new("TextLabel")
infoLabel.Size = UDim2.new(1, -16, 0, 14)
infoLabel.Position = UDim2.new(0, 8, 0, 5)
infoLabel.BackgroundTransparency = 1
infoLabel.Text = "Waiting for emote..."
infoLabel.TextColor3 = THEME.SubText
infoLabel.TextSize = 10
infoLabel.Font = Enum.Font.GothamMedium
infoLabel.TextXAlignment = Enum.TextXAlignment.Left
infoLabel.TextTruncate = Enum.TextTruncate.AtEnd
infoLabel.Parent = body

-- Compact ID TextBox
local box = Instance.new("TextBox")
box.Size = UDim2.new(1, -16, 0, 30)
box.Position = UDim2.new(0, 8, 0, 22)
box.BackgroundColor3 = THEME.Surface
box.TextColor3 = THEME.Accent
box.PlaceholderText = "Play an emote..."
box.PlaceholderColor3 = THEME.SubText
box.TextSize = 12
box.Font = Enum.Font.Code
box.Text = ""
box.ClearTextOnFocus = false
box.TextEditable = false
box.TextTruncate = Enum.TextTruncate.AtEnd
box.Parent = body

local boxCorner = Instance.new("UICorner")
boxCorner.CornerRadius = UDim.new(0, 7)
boxCorner.Parent = box

local boxStroke = Instance.new("UIStroke")
boxStroke.Color = THEME.Stroke
boxStroke.Thickness = 1
boxStroke.Transparency = 0.55
boxStroke.Parent = box

-- Action Bar (Copy ID | Smart | Live/Lock | Log)
local actionBar = Instance.new("Frame")
actionBar.Size = UDim2.new(1, -16, 0, 26)
actionBar.Position = UDim2.new(0, 8, 0, 60)
actionBar.BackgroundTransparency = 1
actionBar.Parent = body

local actionLayout = Instance.new("UIListLayout")
actionLayout.FillDirection = Enum.FillDirection.Horizontal
actionLayout.Padding = UDim.new(0, 5)
actionLayout.VerticalAlignment = Enum.VerticalAlignment.Center
actionLayout.Parent = actionBar

local function makePillBtn(text, widthScale, widthOffset, primary)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(widthScale, widthOffset, 1, 0)
	btn.BackgroundColor3 = primary and THEME.AccentDim or THEME.Surface
	btn.Text = text
	btn.TextColor3 = primary and THEME.Accent or THEME.Text
	btn.TextSize = 11
	btn.Font = Enum.Font.GothamSemibold
	btn.AutoButtonColor = false
	btn.Parent = actionBar

	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 6)
	c.Parent = btn

	local s = Instance.new("UIStroke")
	s.Color = primary and THEME.Accent or THEME.Stroke
	s.Thickness = 1
	s.Transparency = primary and 0.55 or 0.65
	s.Parent = btn

	return btn, s
end

local copyBtn, copyStroke = makePillBtn("Copy ID", 0.34, -3, true)
local filterBtn, filterStroke = makePillBtn("Smart", 0.23, -3, false)
local lockBtn, lockStroke = makePillBtn("Live", 0.20, -3, false)
local histBtn, histStroke = makePillBtn("Log", 0.23, -6, false)

-- History Drawer (hidden until Log is clicked)
local historyFrame = Instance.new("ScrollingFrame")
historyFrame.Name = "HistoryFrame"
historyFrame.Size = UDim2.new(1, -16, 0, HISTORY_EXTRA - 10)
historyFrame.Position = UDim2.new(0, 8, 0, BODY_HEIGHT + 2)
historyFrame.BackgroundColor3 = THEME.Surface
historyFrame.BackgroundTransparency = 0.25
historyFrame.BorderSizePixel = 0
historyFrame.ScrollBarThickness = 3
historyFrame.ScrollBarImageColor3 = THEME.Accent
historyFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
historyFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
historyFrame.Visible = false
historyFrame.Parent = body

local histCorner = Instance.new("UICorner")
histCorner.CornerRadius = UDim.new(0, 7)
histCorner.Parent = historyFrame

local histPad = Instance.new("UIPadding")
histPad.PaddingTop = UDim.new(0, 4)
histPad.PaddingBottom = UDim.new(0, 4)
histPad.PaddingLeft = UDim.new(0, 4)
histPad.PaddingRight = UDim.new(0, 4)
histPad.Parent = historyFrame

local histLayout = Instance.new("UIListLayout")
histLayout.Padding = UDim.new(0, 3)
histLayout.SortOrder = Enum.SortOrder.LayoutOrder
histLayout.Parent = historyFrame

-- Window sizing helper
local function updateWindowSize()
	local targetHeight = HEADER_HEIGHT
	if not isMinimized then
		targetHeight = HEADER_HEIGHT + BODY_HEIGHT + (isHistoryOpen and HISTORY_EXTRA or 0)
	end
	headerFix.Visible = not isMinimized
	historyFrame.Visible = (not isMinimized) and isHistoryOpen
	tween(frame, TWEEN_SMOOTH, { Size = UDim2.new(0, WIN_WIDTH, 0, targetHeight) })
end

-- Button visual flash helper
local function flashButton(btn, tempText, origText, tempColor, origColor)
	btn.Text = tempText
	tween(btn, TWEEN_FAST, { TextColor3 = tempColor })
	task.delay(0.9, function()
		if btn and btn.Parent then
			btn.Text = origText
			tween(btn, TWEEN_FAST, { TextColor3 = origColor })
		end
	end)
end

-- Pulse status dot on new detection
local function pulseStatus()
	statusDot.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	tween(statusDot, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		BackgroundColor3 = isLocked and THEME.Warn or THEME.Accent,
	})
end

-- Rebuild history list rows
local function refreshHistoryUI()
	for _, child in ipairs(historyFrame:GetChildren()) do
		if child:IsA("TextButton") then
			child:Destroy()
		end
	end

	for i, entry in ipairs(historyList) do
		local row = Instance.new("TextButton")
		row.Size = UDim2.new(1, 0, 0, 22)
		row.LayoutOrder = i
		row.BackgroundColor3 = THEME.Header
		row.BackgroundTransparency = 0.2
		row.Text = string.format("  %s  (%s)", entry.numId, entry.name)
		row.TextColor3 = THEME.Text
		row.TextSize = 11
		row.Font = Enum.Font.Code
		row.TextXAlignment = Enum.TextXAlignment.Left
		row.TextTruncate = Enum.TextTruncate.AtEnd
		row.AutoButtonColor = false
		row.Parent = historyFrame

		local rc = Instance.new("UICorner")
		rc.CornerRadius = UDim.new(0, 5)
		rc.Parent = row

		row.MouseButton1Click:Connect(function()
			currentFullId = entry.fullId
			currentNumId = entry.numId
			box.Text = entry.fullId
			infoLabel.Text = "Selected: " .. entry.name
			local copied = copyToClipboard(entry.numId)
			local orig = row.Text
			row.Text = copied and ("  Copied " .. entry.numId) or ("  Selected " .. entry.numId)
			tween(row, TWEEN_FAST, { TextColor3 = THEME.Accent })
			task.delay(0.8, function()
				if row and row.Parent then
					row.Text = orig
					tween(row, TWEEN_FAST, { TextColor3 = THEME.Text })
				end
			end)
		end)
	end

	histBtn.Text = #historyList > 0 and ("Log(" .. #historyList .. ")") or "Log"
end

-- Record a captured animation
local function recordAnimation(track)
	if isLocked then return end
	if not track or not track.Animation then return end
	if smartFilter and isDefaultLocomotion(track) then return end

	local fullId = track.Animation.AnimationId
	if not fullId or fullId == "" then return end

	local numId = extractNumericId(fullId)
	local animName = (track.Animation.Name ~= "" and track.Animation.Name) or track.Name or "Emote"

	currentFullId = fullId
	currentNumId = numId
	box.Text = fullId
	infoLabel.Text = animName .. "  |  ID: " .. numId
	pulseStatus()

	-- Avoid duplicating the top entry consecutively
	if not historyList[1] or historyList[1].numId ~= numId then
		table.insert(historyList, 1, {
			fullId = fullId,
			numId = numId,
			name = animName,
		})
		if #historyList > MAX_HISTORY then
			table.remove(historyList)
		end
		refreshHistoryUI()
	end

	print("[Delta ID Found]:", fullId, "(" .. animName .. ")")
end

-- Button actions
trackConn(copyBtn.MouseButton1Click:Connect(function()
	if currentNumId == "" then
		flashButton(copyBtn, "None", "Copy ID", THEME.SubText, THEME.Accent)
		return
	end
	if copyToClipboard(currentNumId) then
		flashButton(copyBtn, "Copied!", "Copy ID", Color3.fromRGB(255, 255, 255), THEME.Accent)
	else
		box:CaptureFocus()
		flashButton(copyBtn, "Select", "Copy ID", THEME.Warn, THEME.Accent)
	end
end))

trackConn(filterBtn.MouseButton1Click:Connect(function()
	smartFilter = not smartFilter
	filterBtn.Text = smartFilter and "Smart" or "All"
	tween(filterBtn, TWEEN_FAST, {
		TextColor3 = smartFilter and THEME.Accent or THEME.Text,
	})
	filterStroke.Color = smartFilter and THEME.Accent or THEME.Stroke
	infoLabel.Text = smartFilter and "Filter: Emotes & Actions only" or "Filter: Capturing all animations"
end))
filterBtn.TextColor3 = THEME.Accent
filterStroke.Color = THEME.Accent

trackConn(lockBtn.MouseButton1Click:Connect(function()
	isLocked = not isLocked
	lockBtn.Text = isLocked and "Lock" or "Live"
	tween(lockBtn, TWEEN_FAST, {
		TextColor3 = isLocked and THEME.Warn or THEME.Text,
	})
	lockStroke.Color = isLocked and THEME.Warn or THEME.Stroke
	tween(statusDot, TWEEN_FAST, {
		BackgroundColor3 = isLocked and THEME.Warn or THEME.Accent,
	})
end))

trackConn(histBtn.MouseButton1Click:Connect(function()
	isHistoryOpen = not isHistoryOpen
	histStroke.Color = isHistoryOpen and THEME.Accent or THEME.Stroke
	updateWindowSize()
end))

trackConn(minBtn.MouseButton1Click:Connect(function()
	isMinimized = not isMinimized
	minBtn.Text = isMinimized and "+" or "-"
	updateWindowSize()
end))

-- Smooth Dragging (PC Mouse + Mobile Touch, viewport clamped)
local dragging = false
local dragInput = nil
local dragStart = nil
local startPos = nil

local function clampPosition(x, y)
	local cam = workspace.CurrentCamera
	if not cam then return x, y end
	local vp = cam.ViewportSize
	local w = frame.AbsoluteSize.X
	local h = frame.AbsoluteSize.Y
	local clampedX = math.clamp(x, 6, math.max(6, vp.X - w - 6))
	local clampedY = math.clamp(y, 6, math.max(6, vp.Y - h - 6))
	return clampedX, clampedY
end

trackConn(header.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		dragging = true
		dragStart = input.Position
		startPos = Vector2.new(frame.AbsolutePosition.X, frame.AbsolutePosition.Y)
		if input.UserInputType == Enum.UserInputType.Touch then
			dragInput = input
		end

		input.Changed:Connect(function()
			if input.UserInputState == Enum.UserInputState.End then
				dragging = false
				if dragInput == input then
					dragInput = nil
				end
			end
		end)
	end
end))

trackConn(header.InputChanged:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
		dragInput = input
	end
end))

trackConn(UserInputService.InputChanged:Connect(function(input)
	if dragging and (input == dragInput or input.UserInputType == Enum.UserInputType.MouseMovement) then
		local delta = input.Position - dragStart
		local nx, ny = clampPosition(startPos.X + delta.X, startPos.Y + delta.Y)
		tween(frame, TWEEN_DRAG, { Position = UDim2.fromOffset(nx, ny) })
	end
end))

-- Monitor character Animator cleanly (no duplicate connections)
local function disconnectAnim()
	if animConnection then
		animConnection:Disconnect()
		animConnection = nil
	end
end

local function monitor(char)
	disconnectAnim()
	char = char or player.Character
	if not char then return end

	local hum = char:WaitForChild("Humanoid", 10)
	if not hum then return end
	local animator = hum:WaitForChild("Animator", 10)
	if not animator then return end

	animConnection = animator.AnimationPlayed:Connect(recordAnimation)
end

trackConn(player.CharacterAdded:Connect(function(char)
	monitor(char)
end))

-- Close & full cleanup
trackConn(closeBtn.MouseButton1Click:Connect(function()
	disconnectAnim()
	for _, conn in ipairs(connections) do
		if conn and conn.Connected then
			conn:Disconnect()
		end
	end
	table.clear(connections)

	local t = tween(uiScale, TWEEN_FAST, { Scale = 0.85 })
	tween(frame, TWEEN_FAST, { BackgroundTransparency = 1 })
	t.Completed:Wait()
	if screenGui and screenGui.Parent then
		screenGui:Destroy()
	end
end))

-- Smooth entrance animation
tween(uiScale, TWEEN_SMOOTH, { Scale = 1 })

-- Start monitoring immediately
task.spawn(monitor, player.Character)
