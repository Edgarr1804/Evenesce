--[[
    EVENESCE UI LIBRARY (Evenesce UI.lua)
    Repository : https://github.com/Edgarr1804/Evenesce
    Runtime    : Pure Lua 5.1 (Roblox Luau Compatible) • No Emoji
]]

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local MarketplaceService = game:GetService("MarketplaceService")
local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService")
local Stats = game:GetService("Stats")

local cloneref = cloneref or function(obj) return obj end
local gethui = gethui
local CoreGui = cloneref(game:GetService("CoreGui"))
local localPlayer = Players.LocalPlayer

local VoiceChatInternal, VoiceChatService = nil, nil
pcall(function() VoiceChatInternal = cloneref(game:GetService("VoiceChatInternal")) end)
pcall(function() VoiceChatService = cloneref(game:GetService("VoiceChatService")) end)

local EvenesceLib = {}
EvenesceLib.__index = EvenesceLib

local THEME = {
	WindowBg = Color3.fromRGB(22, 25, 30),
	HeaderBg = Color3.fromRGB(28, 32, 38),
	SectionBg = Color3.fromRGB(30, 34, 41),
	ControlBg = Color3.fromRGB(40, 45, 54),
	ControlHover = Color3.fromRGB(50, 56, 67),
	PillActive = Color3.fromRGB(244, 246, 250),
	PillInactive = Color3.fromRGB(36, 40, 48),
	Accent = Color3.fromRGB(56, 189, 248),
	AccentDim = Color3.fromRGB(24, 62, 84),
	TextPrimary = Color3.fromRGB(245, 247, 250),
	TextSecondary = Color3.fromRGB(162, 168, 179),
	TextDark = Color3.fromRGB(16, 18, 22),
	Stroke = Color3.fromRGB(255, 255, 255),
}

local function getSafeUiParent()
	if type(gethui) == "function" then
		local ok, hui = pcall(gethui)
		if ok and hui then return hui end
	end
	local okCore = pcall(function()
		local p = Instance.new("Folder")
		p.Parent = CoreGui
		p:Destroy()
	end)
	return okCore and CoreGui or localPlayer:WaitForChild("PlayerGui")
end

local function tween(obj, dur, props, style, dir)
	if not obj or not obj.Parent then return nil end
	local tw = TweenService:Create(obj, TweenInfo.new(dur, style or Enum.EasingStyle.Quint, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

local function addCorner(parent, r)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = parent
	return c
end

local function addStroke(parent, tr, th, col)
	local st = Instance.new("UIStroke")
	st.Color = col or THEME.Stroke
	st.Transparency = tr or 0.88
	st.Thickness = th or 1
	st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	st.Parent = parent
	return st
end

local function copyClipboard(str)
	pcall(function()
		if setclipboard then setclipboard(tostring(str)) end
	end)
end

local function makeDraggable(handle, target)
	local dragging, dragStart, startPos = false, nil, nil
	handle.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = target.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then dragging = false end
			end)
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local d = input.Position - dragStart
			target.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
		end
	end)
end

---------------------------------------------------------------------
-- VOICE CHAT BYPASS ENGINE
---------------------------------------------------------------------
local isMuted, antiSuspendActive, isBypassing = false, false, false
local onVoiceStateLabelUpdate = nil

local function setVoiceStatusText(txt)
	if onVoiceStateLabelUpdate then onVoiceStateLabelUpdate(txt) end
end

pcall(function()
	if VoiceChatInternal and type(VoiceChatInternal.IsPublishPaused) == "function" then
		isMuted = not not VoiceChatInternal:IsPublishPaused()
	end
end)

local function applyMicMute(muted)
	isMuted = muted and true or false
	pcall(function()
		if VoiceChatInternal and type(VoiceChatInternal.PublishPause) == "function" then
			VoiceChatInternal:PublishPause(isMuted)
		end
	end)
	return isMuted
end

local function disconnectVoiceSession()
	pcall(function() if VoiceChatService and VoiceChatService.leaveVoice then VoiceChatService:leaveVoice() end end)
	pcall(function() if VoiceChatInternal and VoiceChatInternal.Leave then VoiceChatInternal:Leave() end end)
end

local function connectVoiceSession()
	pcall(function() if VoiceChatService and VoiceChatService.joinVoice then VoiceChatService:joinVoice() end end)
end

local function executeVoiceBypass(mode, onStep)
	if isBypassing then return end
	isBypassing = true
	antiSuspendActive = (mode == "V2")
	if onStep then onStep("Disconnecting...") end
	setVoiceStatusText(mode == "V2" and "Voice state: Deep disconnect" or "Voice state: Disconnecting")
	disconnectVoiceSession()
	task.wait(mode == "V2" and 1.15 or 0.75)
	if onStep then onStep("Reconnecting...") end
	setVoiceStatusText(mode == "V2" and "Voice state: Rejoining session" or "Voice state: Reconnecting")
	connectVoiceSession()
	task.wait(mode == "V2" and 0.55 or 0.45)
	applyMicMute(false)
	setVoiceStatusText(mode == "V2" and "Voice state: Connected (V2 Guard)" or "Voice state: Connected (V1)")
	isBypassing = false
end

pcall(function()
	if VoiceChatInternal and VoiceChatInternal.StateChanged then
		VoiceChatInternal.StateChanged:Connect(function(_, newState)
			local s = tostring(newState)
			if string.find(s, "Ended") or string.find(s, "Leaving") then
				setVoiceStatusText("Voice state: Disconnected")
				if antiSuspendActive and not isBypassing then
					task.delay(0.6, function()
						if antiSuspendActive and not isBypassing then
							connectVoiceSession()
							task.wait(0.4)
							applyMicMute(false)
						end
					end)
				end
			elseif string.find(s, "Joined") then
				setVoiceStatusText("Voice state: Connected")
			end
		end)
	end
end)

pcall(function()
	if VoiceChatInternal and VoiceChatInternal.LocalPlayerModerated then
		VoiceChatInternal.LocalPlayerModerated:Connect(function()
			setVoiceStatusText("Voice state: Moderated event")
			if antiSuspendActive and not isBypassing then
				task.spawn(function()
					executeVoiceBypass("V2", nil)
				end)
			end
		end)
	end
end)

local function buildDrawnMicIcon(parent, zIdx)
	local cap = Instance.new("Frame")
	cap.AnchorPoint = Vector2.new(0.5, 0.5)
	cap.Position = UDim2.new(0.5, 0, 0.41, 0)
	cap.Size = UDim2.new(0, 8, 0, 12)
	cap.BackgroundColor3 = THEME.TextPrimary
	cap.BorderSizePixel = 0
	cap.ZIndex = zIdx
	cap.Parent = parent
	addCorner(cap, 6)

	local arc = Instance.new("Frame")
	arc.AnchorPoint = Vector2.new(0.5, 0.5)
	arc.Position = UDim2.new(0.5, 0, 0.51, 0)
	arc.Size = UDim2.new(0, 14, 0, 12)
	arc.BackgroundTransparency = 1
	arc.ZIndex = zIdx
	arc.Parent = parent
	addCorner(arc, 8)
	local arcSt = addStroke(arc, 0, 1.6, THEME.TextPrimary)

	local stem = Instance.new("Frame")
	stem.AnchorPoint = Vector2.new(0.5, 0)
	stem.Position = UDim2.new(0.5, 0, 0.72, 0)
	stem.Size = UDim2.new(0, 2, 0, 4)
	stem.BackgroundColor3 = THEME.TextPrimary
	stem.BorderSizePixel = 0
	stem.ZIndex = zIdx
	stem.Parent = parent

	local slash = Instance.new("Frame")
	slash.AnchorPoint = Vector2.new(0.5, 0.5)
	slash.Position = UDim2.new(0.5, 0, 0.51, 0)
	slash.Size = UDim2.new(0, 20, 0, 2)
	slash.Rotation = -42
	slash.BackgroundColor3 = Color3.fromRGB(255, 92, 92)
	slash.BorderSizePixel = 0
	slash.Visible = false
	slash.ZIndex = zIdx + 1
	slash.Parent = parent
	addCorner(slash, 2)

	return function(mutedState)
		local col = mutedState and Color3.fromRGB(255, 110, 115) or THEME.TextPrimary
		tween(cap, 0.18, { BackgroundColor3 = col })
		tween(arcSt, 0.18, { Color = col })
		tween(stem, 0.18, { BackgroundColor3 = col })
		slash.Visible = mutedState
	end
end

---------------------------------------------------------------------
-- WINDOW UTAMA
---------------------------------------------------------------------
function EvenesceLib:CreateWindow(options, subOpt)
	local opts = type(options) == "table" and options or { Title = options, SubTitle = subOpt }
	local titleText = tostring(opts.Title or "Evenesce Hub")
	local subTitleText = tostring(opts.SubTitle or opts.Subtitle or "Universal")
	local toggleKey = opts.ToggleKey or Enum.KeyCode.RightShift
	local winWidth = opts.Width or 620
	local winHeight = opts.Height or 405

	local uiParent = getSafeUiParent()
	if uiParent:FindFirstChild("EvenesceLibScreenGui") then
		uiParent.EvenesceLibScreenGui:Destroy()
	end

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "EvenesceLibScreenGui"
	screenGui.ResetOnSpawn = false
	screenGui.IgnoreGuiInset = true
	screenGui.DisplayOrder = 999900
	screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screenGui.Parent = uiParent

	local reopenPill = Instance.new("TextButton")
	reopenPill.AnchorPoint = Vector2.new(0.5, 0)
	reopenPill.Position = UDim2.new(0.5, 0, 0, 14)
	reopenPill.Size = UDim2.new(0, 154, 0, 34)
	reopenPill.BackgroundColor3 = THEME.WindowBg
	reopenPill.BackgroundTransparency = 0.08
	reopenPill.BorderSizePixel = 0
	reopenPill.Text = titleText
	reopenPill.Font = Enum.Font.GothamBold
	reopenPill.TextSize = 12
	reopenPill.TextColor3 = THEME.TextPrimary
	reopenPill.AutoButtonColor = false
	reopenPill.Visible = false
	reopenPill.ZIndex = 100
	reopenPill.Parent = screenGui
	addCorner(reopenPill, 17)
	addStroke(reopenPill, 0.82, 1)
	makeDraggable(reopenPill, reopenPill)

	local mainFrame = Instance.new("CanvasGroup")
	mainFrame.Name = "MainWindow"
	mainFrame.AnchorPoint = Vector2.new(0.5, 0.5)
	mainFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
	mainFrame.Size = UDim2.new(0, winWidth, 0, winHeight)
	mainFrame.BackgroundColor3 = THEME.WindowBg
	mainFrame.BackgroundTransparency = 0.05
	mainFrame.BorderSizePixel = 0
	mainFrame.GroupTransparency = 1
	mainFrame.Active = true
	mainFrame.ZIndex = 10
	mainFrame.Parent = screenGui
	addCorner(mainFrame, 24)
	addStroke(mainFrame, 0.84, 1)

	local winScale = Instance.new("UIScale")
	winScale.Scale = 0.94
	winScale.Parent = mainFrame
	tween(winScale, 0.32, { Scale = 1 }, Enum.EasingStyle.Back)
	tween(mainFrame, 0.25, { GroupTransparency = 0 })

	local header = Instance.new("Frame")
	header.Size = UDim2.new(1, -20, 0, 46)
	header.Position = UDim2.new(0, 10, 0, 10)
	header.BackgroundColor3 = THEME.HeaderBg
	header.BackgroundTransparency = 0.15
	header.BorderSizePixel = 0
	header.ZIndex = 12
	header.Parent = mainFrame
	addCorner(header, 16)
	addStroke(header, 0.88, 1)
	makeDraggable(header, mainFrame)

	local titleLabel = Instance.new("TextLabel")
	titleLabel.Text = titleText
	titleLabel.Font = Enum.Font.GothamBold
	titleLabel.TextSize = 14
	titleLabel.TextColor3 = THEME.TextPrimary
	titleLabel.BackgroundTransparency = 1
	titleLabel.Position = UDim2.new(0, 16, 0, 0)
	titleLabel.Size = UDim2.new(0, 0, 1, 0)
	titleLabel.AutomaticSize = Enum.AutomaticSize.X
	titleLabel.TextXAlignment = Enum.TextXAlignment.Left
	titleLabel.ZIndex = 14
	titleLabel.Parent = header

	local subBadge = Instance.new("TextLabel")
	subBadge.Text = subTitleText
	subBadge.Font = Enum.Font.GothamMedium
	subBadge.TextSize = 10
	subBadge.TextColor3 = THEME.Accent
	subBadge.BackgroundColor3 = THEME.AccentDim
	subBadge.BackgroundTransparency = 0.35
	subBadge.BorderSizePixel = 0
	subBadge.AutomaticSize = Enum.AutomaticSize.X
	subBadge.Size = UDim2.new(0, 0, 0, 20)
	subBadge.AnchorPoint = Vector2.new(0, 0.5)
	subBadge.Position = UDim2.new(0, 128, 0.5, 0)
	subBadge.ZIndex = 14
	subBadge.Parent = header
	addCorner(subBadge, 10)
	local subPad = Instance.new("UIPadding")
	subPad.PaddingLeft = UDim.new(0, 8)
	subPad.PaddingRight = UDim.new(0, 8)
	subPad.Parent = subBadge

	local function syncHeader()
		subBadge.Position = UDim2.new(0, 16 + titleLabel.TextBounds.X + 8, 0.5, 0)
	end
	syncHeader()
	titleLabel:GetPropertyChangedSignal("TextBounds"):Connect(syncHeader)

	local tabScroll = Instance.new("ScrollingFrame")
	tabScroll.AnchorPoint = Vector2.new(1, 0.5)
	tabScroll.Position = UDim2.new(1, -76, 0.5, 0)
	tabScroll.Size = UDim2.new(0, 280, 0, 32)
	tabScroll.BackgroundTransparency = 1
	tabScroll.BorderSizePixel = 0
	tabScroll.ScrollBarThickness = 0
	tabScroll.ScrollingDirection = Enum.ScrollingDirection.X
	tabScroll.AutomaticCanvasSize = Enum.AutomaticSize.X
	tabScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	tabScroll.ZIndex = 14
	tabScroll.Parent = header

	local tabLayout = Instance.new("UIListLayout")
	tabLayout.FillDirection = Enum.FillDirection.Horizontal
	tabLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
	tabLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	tabLayout.Padding = UDim.new(0, 6)
	tabLayout.SortOrder = Enum.SortOrder.LayoutOrder
	tabLayout.Parent = tabScroll

	local minBtn = Instance.new("TextButton")
	minBtn.AnchorPoint = Vector2.new(1, 0.5)
	minBtn.Position = UDim2.new(1, -40, 0.5, 0)
	minBtn.Size = UDim2.new(0, 24, 0, 24)
	minBtn.BackgroundColor3 = THEME.ControlBg
	minBtn.BackgroundTransparency = 0.2
	minBtn.BorderSizePixel = 0
	minBtn.Text = "-"
	minBtn.Font = Enum.Font.GothamBold
	minBtn.TextSize = 14
	minBtn.TextColor3 = THEME.TextPrimary
	minBtn.AutoButtonColor = false
	minBtn.ZIndex = 15
	minBtn.Parent = header
	addCorner(minBtn, 12)

	local hideBtn = Instance.new("TextButton")
	hideBtn.AnchorPoint = Vector2.new(1, 0.5)
	hideBtn.Position = UDim2.new(1, -10, 0.5, 0)
	hideBtn.Size = UDim2.new(0, 24, 0, 24)
	hideBtn.BackgroundColor3 = THEME.ControlBg
	hideBtn.BackgroundTransparency = 0.2
	hideBtn.BorderSizePixel = 0
	hideBtn.Text = "X"
	hideBtn.Font = Enum.Font.GothamBold
	hideBtn.TextSize = 11
	hideBtn.TextColor3 = THEME.TextPrimary
	hideBtn.AutoButtonColor = false
	hideBtn.ZIndex = 15
	hideBtn.Parent = header
	addCorner(hideBtn, 12)

	local pagesHolder = Instance.new("Frame")
	pagesHolder.Position = UDim2.new(0, 10, 0, 64)
	pagesHolder.Size = UDim2.new(1, -20, 1, -74)
	pagesHolder.BackgroundTransparency = 1
	pagesHolder.BorderSizePixel = 0
	pagesHolder.ClipsDescendants = true
	pagesHolder.ZIndex = 11
	pagesHolder.Parent = mainFrame

	local notifHolder = Instance.new("Frame")
	notifHolder.AnchorPoint = Vector2.new(1, 1)
	notifHolder.Position = UDim2.new(1, -18, 1, -18)
	notifHolder.Size = UDim2.new(0, 280, 0, 320)
	notifHolder.BackgroundTransparency = 1
	notifHolder.ZIndex = 200
	notifHolder.Parent = screenGui

	local notifLayout = Instance.new("UIListLayout")
	notifLayout.VerticalAlignment = Enum.VerticalAlignment.Bottom
	notifLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
	notifLayout.Padding = UDim.new(0, 8)
	notifLayout.Parent = notifHolder

	local isMinimized, isHidden = false, false
	local function setWindowHidden(hidden)
		isHidden = hidden
		if hidden then
			tween(winScale, 0.2, { Scale = 0.94 })
			local tw = tween(mainFrame, 0.2, { GroupTransparency = 1 })
			if tw then
				tw.Completed:Connect(function()
					if isHidden then
						mainFrame.Visible = false
						reopenPill.Visible = true
					end
				end)
			end
		else
			reopenPill.Visible = false
			mainFrame.Visible = true
			tween(winScale, 0.28, { Scale = 1 }, Enum.EasingStyle.Back)
			tween(mainFrame, 0.22, { GroupTransparency = 0 })
		end
	end

	minBtn.MouseButton1Click:Connect(function()
		isMinimized = not isMinimized
		if isMinimized then
			minBtn.Text = "+"
			pagesHolder.Visible = false
			tween(mainFrame, 0.28, { Size = UDim2.new(0, winWidth, 0, 66) })
		else
			minBtn.Text = "-"
			tween(mainFrame, 0.3, { Size = UDim2.new(0, winWidth, 0, winHeight) }, Enum.EasingStyle.Back)
			task.delay(0.08, function() if not isMinimized then pagesHolder.Visible = true end end)
		end
	end)
	hideBtn.MouseButton1Click:Connect(function() setWindowHidden(true) end)
	reopenPill.MouseButton1Click:Connect(function() setWindowHidden(false) end)

	UserInputService.InputBegan:Connect(function(input, gp)
		if not gp and input.KeyCode == toggleKey then
			setWindowHidden(not isHidden)
		end
	end)

	local WindowObj = {
		ScreenGui = screenGui,
		MainFrame = mainFrame,
		PagesHolder = pagesHolder,
		Tabs = {},
		ActiveTab = nil,
	}

	function WindowObj:Toggle()
		setWindowHidden(not isHidden)
	end
	WindowObj.toggle = WindowObj.Toggle

	function WindowObj:SetTheme(key, color3)
		if THEME[key] and typeof(color3) == "Color3" then
			THEME[key] = color3
			if key == "WindowBg" then mainFrame.BackgroundColor3 = color3; reopenPill.BackgroundColor3 = color3 end
			if key == "HeaderBg" then header.BackgroundColor3 = color3 end
			if key == "Accent" then subBadge.TextColor3 = color3 end
		end
	end
	WindowObj.setTheme = WindowObj.SetTheme

	function WindowObj:Notify(a, b, c)
		local nTitle, nContent, nDur
		if type(a) == "table" then
			nTitle = tostring(a.Title or "Notification")
			nContent = tostring(a.Content or a.Text or "")
			nDur = tonumber(a.Duration) or 3.5
		else
			nTitle = tostring(a or "Notification")
			nContent = tostring(b or "")
			nDur = tonumber(c) or 3.5
		end

		local card = Instance.new("CanvasGroup")
		card.Size = UDim2.new(1, 0, 0, 64)
		card.BackgroundColor3 = THEME.WindowBg
		card.BackgroundTransparency = 0.06
		card.BorderSizePixel = 0
		card.GroupTransparency = 1
		card.ZIndex = 205
		card.Parent = notifHolder
		addCorner(card, 18)
		addStroke(card, 0.82, 1)

		local tLbl = Instance.new("TextLabel")
		tLbl.Text = nTitle
		tLbl.Font = Enum.Font.GothamBold
		tLbl.TextSize = 13
		tLbl.TextColor3 = THEME.TextPrimary
		tLbl.BackgroundTransparency = 1
		tLbl.Position = UDim2.new(0, 14, 0, 10)
		tLbl.Size = UDim2.new(1, -28, 0, 18)
		tLbl.TextXAlignment = Enum.TextXAlignment.Left
		tLbl.ZIndex = 206
		tLbl.Parent = card

		local cLbl = Instance.new("TextLabel")
		cLbl.Text = nContent
		cLbl.Font = Enum.Font.Gotham
		cLbl.TextSize = 11
		cLbl.TextColor3 = THEME.TextSecondary
		cLbl.BackgroundTransparency = 1
		cLbl.Position = UDim2.new(0, 14, 0, 30)
		cLbl.Size = UDim2.new(1, -28, 0, 24)
		cLbl.TextXAlignment = Enum.TextXAlignment.Left
		cLbl.TextWrapped = true
		cLbl.ZIndex = 206
		cLbl.Parent = card

		tween(card, 0.25, { GroupTransparency = 0 })
		task.delay(nDur, function()
			if card and card.Parent then
				local out = tween(card, 0.25, { GroupTransparency = 1 })
				if out then out.Completed:Connect(function() if card then card:Destroy() end end) end
			end
		end)
	end

	-----------------------------------------------------------------
	-- FLOATING VOICE BYPASSER UI
	-----------------------------------------------------------------
	local vcGui, vcCard, vcVisible = nil, nil, false

	function WindowObj:OpenVoiceBypasser()
		if vcGui and vcGui.Parent and vcCard then
			vcVisible = true
			vcCard.Visible = true
			tween(vcCard, 0.25, { GroupTransparency = 0 })
			return
		end

		if uiParent:FindFirstChild("EvenesceVCBypasserStandalone") then
			uiParent.EvenesceVCBypasserStandalone:Destroy()
		end

		vcGui = Instance.new("ScreenGui")
		vcGui.Name = "EvenesceVCBypasserStandalone"
		vcGui.ResetOnSpawn = false
		vcGui.IgnoreGuiInset = true
		vcGui.DisplayOrder = 999995
		vcGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		vcGui.Parent = uiParent

		local vcCollapsed, vcMode = false, "V1"
		vcVisible = true

		vcCard = Instance.new("CanvasGroup")
		vcCard.AnchorPoint = Vector2.new(0.5, 0.5)
		vcCard.Size = UDim2.new(0, 316, 0, 184)
		vcCard.Position = UDim2.new(0.5, 0, 0.5, 0)
		vcCard.BackgroundColor3 = Color3.fromRGB(24, 27, 31)
		vcCard.BackgroundTransparency = 0.08
		vcCard.BorderSizePixel = 0
		vcCard.GroupTransparency = 1
		vcCard.Active = true
		vcCard.ZIndex = 50
		vcCard.Parent = vcGui
		addCorner(vcCard, 26)
		addStroke(vcCard, 0.84, 1)

		local cardScale = Instance.new("UIScale")
		cardScale.Scale = 0.92
		cardScale.Parent = vcCard
		makeDraggable(vcCard, vcCard)

		local vcTitle = Instance.new("TextLabel")
		vcTitle.Text = "VC bypasser"
		vcTitle.Font = Enum.Font.GothamBold
		vcTitle.TextSize = 15
		vcTitle.TextColor3 = THEME.TextPrimary
		vcTitle.BackgroundTransparency = 1
		vcTitle.Position = UDim2.new(0, 22, 0, 14)
		vcTitle.Size = UDim2.new(0, 170, 0, 22)
		vcTitle.TextXAlignment = Enum.TextXAlignment.Left
		vcTitle.ZIndex = 52
		vcTitle.Parent = vcCard

		local vcChevron = Instance.new("TextButton")
		vcChevron.Size = UDim2.new(0, 26, 0, 26)
		vcChevron.Position = UDim2.new(1, -72, 0, 12)
		vcChevron.BackgroundTransparency = 1
		vcChevron.Text = "v"
		vcChevron.Font = Enum.Font.GothamBold
		vcChevron.TextSize = 14
		vcChevron.TextColor3 = Color3.fromRGB(220, 222, 228)
		vcChevron.ZIndex = 53
		vcChevron.Parent = vcCard

		local vcClose = Instance.new("TextButton")
		vcClose.Size = UDim2.new(0, 20, 0, 20)
		vcClose.Position = UDim2.new(1, -38, 0, 15)
		vcClose.BackgroundColor3 = Color3.fromRGB(205, 208, 214)
		vcClose.BackgroundTransparency = 0.18
		vcClose.BorderSizePixel = 0
		vcClose.Text = "X"
		vcClose.Font = Enum.Font.GothamBold
		vcClose.TextSize = 11
		vcClose.TextColor3 = THEME.TextDark
		vcClose.AutoButtonColor = false
		vcClose.ZIndex = 53
		vcClose.Parent = vcCard
		addCorner(vcClose, 10)

		vcClose.MouseButton1Click:Connect(function()
			vcVisible = false
			tween(cardScale, 0.2, { Scale = 0.92 })
			local tw = tween(vcCard, 0.2, { GroupTransparency = 1 })
			if tw then tw.Completed:Connect(function() if not vcVisible and vcCard then vcCard.Visible = false end end) end
		end)

		local vcBody = Instance.new("CanvasGroup")
		vcBody.Size = UDim2.new(1, 0, 1, -48)
		vcBody.Position = UDim2.new(0, 0, 0, 48)
		vcBody.BackgroundTransparency = 1
		vcBody.ZIndex = 51
		vcBody.Parent = vcCard

		local segBar = Instance.new("Frame")
		segBar.Size = UDim2.new(1, -40, 0, 38)
		segBar.Position = UDim2.new(0, 20, 0, 4)
		segBar.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		segBar.BackgroundTransparency = 0.94
		segBar.BorderSizePixel = 0
		segBar.ZIndex = 52
		segBar.Parent = vcBody
		addCorner(segBar, 19)
		addStroke(segBar, 0.85, 1)

		local activeSeg = Instance.new("Frame")
		activeSeg.Size = UDim2.new(0.5, -4, 1, -6)
		activeSeg.Position = UDim2.new(0, 3, 0, 3)
		activeSeg.BackgroundColor3 = THEME.PillActive
		activeSeg.BorderSizePixel = 0
		activeSeg.ZIndex = 53
		activeSeg.Parent = segBar
		addCorner(activeSeg, 16)

		local btnV1 = Instance.new("TextButton")
		btnV1.Size = UDim2.new(0.5, 0, 1, 0)
		btnV1.BackgroundTransparency = 1
		btnV1.Text = "Bypass V1"
		btnV1.Font = Enum.Font.GothamBold
		btnV1.TextSize = 12
		btnV1.TextColor3 = THEME.TextDark
		btnV1.ZIndex = 54
		btnV1.Parent = segBar

		local btnV2 = Instance.new("TextButton")
		btnV2.Size = UDim2.new(0.5, 0, 1, 0)
		btnV2.Position = UDim2.new(0.5, 0, 0, 0)
		btnV2.BackgroundTransparency = 1
		btnV2.Text = "Bypass V2"
		btnV2.Font = Enum.Font.GothamBold
		btnV2.TextSize = 12
		btnV2.TextColor3 = THEME.TextPrimary
		btnV2.ZIndex = 54
		btnV2.Parent = segBar

		local bypassBtn = Instance.new("TextButton")
		bypassBtn.Size = UDim2.new(1, -92, 0, 44)
		bypassBtn.Position = UDim2.new(0, 20, 0, 52)
		bypassBtn.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		bypassBtn.BackgroundTransparency = 0.90
		bypassBtn.BorderSizePixel = 0
		bypassBtn.Text = "Bypass"
		bypassBtn.Font = Enum.Font.GothamBold
		bypassBtn.TextSize = 13
		bypassBtn.TextColor3 = THEME.TextPrimary
		bypassBtn.AutoButtonColor = false
		bypassBtn.ZIndex = 53
		bypassBtn.Parent = vcBody
		addCorner(bypassBtn, 22)
		local bySt = addStroke(bypassBtn, 0.85, 1)
		local byScale = Instance.new("UIScale")
		byScale.Scale = 1
		byScale.Parent = bypassBtn

		local micBtn = Instance.new("TextButton")
		micBtn.Size = UDim2.new(0, 44, 0, 44)
		micBtn.Position = UDim2.new(1, -64, 0, 52)
		micBtn.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		micBtn.BackgroundTransparency = 0.92
		micBtn.BorderSizePixel = 0
		micBtn.Text = ""
		micBtn.AutoButtonColor = false
		micBtn.ZIndex = 53
		micBtn.Parent = vcBody
		addCorner(micBtn, 22)
		local micSt = addStroke(micBtn, 0.84, 1)
		local micScale = Instance.new("UIScale")
		micScale.Scale = 1
		micScale.Parent = micBtn

		local setDrawnMicMuted = buildDrawnMicIcon(micBtn, 55)

		local vcNote = Instance.new("TextLabel")
		vcNote.Text = "Not supported on Xeno or Solara"
		vcNote.Font = Enum.Font.Gotham
		vcNote.TextSize = 10
		vcNote.TextColor3 = THEME.TextSecondary
		vcNote.BackgroundTransparency = 1
		vcNote.Position = UDim2.new(0, 22, 0, 106)
		vcNote.Size = UDim2.new(1, -44, 0, 16)
		vcNote.TextXAlignment = Enum.TextXAlignment.Left
		vcNote.ZIndex = 53
		vcNote.Parent = vcBody

		onVoiceStateLabelUpdate = function(txt)
			if vcNote and vcNote.Parent then vcNote.Text = txt end
		end

		local function syncMicVisuals()
			setDrawnMicMuted(isMuted)
			if isMuted then
				tween(micBtn, 0.22, { BackgroundColor3 = Color3.fromRGB(180, 55, 65), BackgroundTransparency = 0.35 })
				tween(micSt, 0.22, { Color = Color3.fromRGB(255, 105, 115), Transparency = 0.5 })
			else
				tween(micBtn, 0.22, { BackgroundColor3 = Color3.fromRGB(255, 255, 255), BackgroundTransparency = 0.92 })
				tween(micSt, 0.22, { Color = Color3.fromRGB(255, 255, 255), Transparency = 0.84 })
			end
		end
		syncMicVisuals()

		btnV1.MouseButton1Click:Connect(function()
			vcMode = "V1"
			tween(activeSeg, 0.28, { Position = UDim2.new(0, 3, 0, 3) }, Enum.EasingStyle.Back)
			tween(btnV1, 0.2, { TextColor3 = THEME.TextDark })
			tween(btnV2, 0.2, { TextColor3 = THEME.TextPrimary })
		end)
		btnV2.MouseButton1Click:Connect(function()
			vcMode = "V2"
			tween(activeSeg, 0.28, { Position = UDim2.new(0.5, 1, 0, 3) }, Enum.EasingStyle.Back)
			tween(btnV1, 0.2, { TextColor3 = THEME.TextPrimary })
			tween(btnV2, 0.2, { TextColor3 = THEME.TextDark })
		end)

		bypassBtn.MouseButton1Click:Connect(function()
			if isBypassing then return end
			byScale.Scale = 0.94
			tween(byScale, 0.26, { Scale = 1 }, Enum.EasingStyle.Back)
			tween(bypassBtn, 0.2, { BackgroundColor3 = Color3.fromRGB(58, 42, 24), BackgroundTransparency = 0.2, TextColor3 = Color3.fromRGB(245, 175, 75) })
			tween(bySt, 0.2, { Color = Color3.fromRGB(245, 175, 75), Transparency = 0.65 })
			task.spawn(function()
				executeVoiceBypass(vcMode, function(stepLabel) bypassBtn.Text = stepLabel end)
				syncMicVisuals()
				bypassBtn.Text = "Bypassed"
				tween(bypassBtn, 0.28, { BackgroundColor3 = Color3.fromRGB(22, 48, 39), BackgroundTransparency = 0.14, TextColor3 = Color3.fromRGB(48, 235, 188) })
				tween(bySt, 0.28, { Color = Color3.fromRGB(48, 235, 188), Transparency = 0.72 })
			end)
		end)

		micBtn.MouseButton1Click:Connect(function()
			micScale.Scale = 0.88
			tween(micScale, 0.26, { Scale = 1 }, Enum.EasingStyle.Back)
			applyMicMute(not isMuted)
			syncMicVisuals()
		end)

		vcChevron.MouseButton1Click:Connect(function()
			vcCollapsed = not vcCollapsed
			if vcCollapsed then
				tween(vcChevron, 0.25, { Rotation = 180 })
				tween(vcBody, 0.18, { GroupTransparency = 1 })
				tween(vcCard, 0.3, { Size = UDim2.new(0, 316, 0, 50) })
			else
				tween(vcChevron, 0.25, { Rotation = 0 })
				tween(vcCard, 0.32, { Size = UDim2.new(0, 316, 0, 184) }, Enum.EasingStyle.Back)
				task.delay(0.08, function() if not vcCollapsed then tween(vcBody, 0.22, { GroupTransparency = 0 }) end end)
			end
		end)

		tween(cardScale, 0.32, { Scale = 1 }, Enum.EasingStyle.Back)
		tween(vcCard, 0.25, { GroupTransparency = 0 })
	end

	-----------------------------------------------------------------
	-- TAB & PAGE BUILDER
	-----------------------------------------------------------------
	function WindowObj:AddTab(tabName)
		local nameStr = tostring(tabName or "Tab")
		local tabOrder = #self.Tabs + 1

		local tabBtn = Instance.new("TextButton")
		tabBtn.Size = UDim2.new(0, 0, 0, 28)
		tabBtn.AutomaticSize = Enum.AutomaticSize.X
		tabBtn.BackgroundColor3 = THEME.PillInactive
		tabBtn.BackgroundTransparency = 0.2
		tabBtn.BorderSizePixel = 0
		tabBtn.Text = nameStr
		tabBtn.Font = Enum.Font.GothamBold
		tabBtn.TextSize = 12
		tabBtn.TextColor3 = THEME.TextSecondary
		tabBtn.AutoButtonColor = false
		tabBtn.LayoutOrder = tabOrder
		tabBtn.ZIndex = 15
		tabBtn.Parent = tabScroll
		addCorner(tabBtn, 14)
		local btnPad = Instance.new("UIPadding")
		btnPad.PaddingLeft = UDim.new(0, 14)
		btnPad.PaddingRight = UDim.new(0, 14)
		btnPad.Parent = tabBtn

		local pageScroll = Instance.new("ScrollingFrame")
		pageScroll.Size = UDim2.new(1, 0, 1, 0)
		pageScroll.BackgroundTransparency = 1
		pageScroll.BorderSizePixel = 0
		pageScroll.ScrollBarThickness = 3
		pageScroll.ScrollBarImageColor3 = THEME.TextSecondary
		pageScroll.ScrollBarImageTransparency = 0.5
		pageScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
		pageScroll.Visible = false
		pageScroll.ZIndex = 12
		pageScroll.Parent = pagesHolder

		local pageLayout = Instance.new("UIListLayout")
		pageLayout.FillDirection = Enum.FillDirection.Vertical
		pageLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
		pageLayout.Padding = UDim.new(0, 10)
		pageLayout.SortOrder = Enum.SortOrder.LayoutOrder
		pageLayout.Parent = pageScroll

		local pagePad = Instance.new("UIPadding")
		pagePad.PaddingTop = UDim.new(0, 4)
		pagePad.PaddingBottom = UDim.new(0, 10)
		pagePad.PaddingLeft = UDim.new(0, 2)
		pagePad.PaddingRight = UDim.new(0, 2)
		pagePad.Parent = pageScroll

		pageLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
			pageScroll.CanvasSize = UDim2.new(0, 0, 0, pageLayout.AbsoluteContentSize.Y + 16)
		end)

		local TabObj = { Name = nameStr, Button = tabBtn, Container = pageScroll, Page = pageScroll, SectionCount = 0 }

		local function activateTab()
			for _, other in ipairs(self.Tabs) do
				other.Page.Visible = false
				tween(other.Button, 0.2, { BackgroundColor3 = THEME.PillInactive, BackgroundTransparency = 0.2, TextColor3 = THEME.TextSecondary })
			end
			pageScroll.Visible = true
			self.ActiveTab = TabObj
			tween(tabBtn, 0.22, { BackgroundColor3 = THEME.PillActive, BackgroundTransparency = 0, TextColor3 = THEME.TextDark })
		end

		TabObj.Activate = activateTab
		tabBtn.MouseButton1Click:Connect(activateTab)
		table.insert(self.Tabs, TabObj)
		if tabOrder == 1 then activateTab() end

		-------------------------------------------------------------
		-- 4-CARD BENTO DASHBOARD
		-------------------------------------------------------------
		function TabObj:AddDashboard(customCfg)
			local cfg = { Scale = 0.78, ContainerHeight = 290, OffsetX = 0, OffsetY = 4, CardGap = 12, LeftWidth = 224, MiddleWidth = 234, RightWidth = 256 }
			if type(customCfg) == "table" then
				for k, v in pairs(customCfg) do cfg[k] = v end
			end

			local totalW = cfg.LeftWidth + cfg.CardGap + cfg.MiddleWidth + cfg.CardGap + cfg.RightWidth
			local homeHolder = Instance.new("Frame")
			homeHolder.Size = UDim2.new(1, 0, 0, cfg.ContainerHeight)
			homeHolder.BackgroundTransparency = 1
			homeHolder.LayoutOrder = 1
			homeHolder.ZIndex = 13
			homeHolder.Parent = pageScroll

			local board = Instance.new("Frame")
			board.AnchorPoint = Vector2.new(0.5, 0)
			board.Position = UDim2.new(0.5, cfg.OffsetX, 0, cfg.OffsetY)
			board.Size = UDim2.new(0, totalW, 0, 360)
			board.BackgroundTransparency = 1
			board.ZIndex = 13
			board.Parent = homeHolder
			local sc = Instance.new("UIScale")
			sc.Scale = cfg.Scale
			sc.Parent = board

			local function makeCard(pos, size)
				local f = Instance.new("Frame")
				f.Position = pos
				f.Size = size
				f.BackgroundColor3 = Color3.fromRGB(34, 38, 43)
				f.BackgroundTransparency = 0.08
				f.BorderSizePixel = 0
				f.ClipsDescendants = true
				f.ZIndex = 14
				f.Parent = board
				addCorner(f, 26)
				addStroke(f, 0.88, 1)
				return f
			end

			local function makePill(parent, pos, size, text)
				local b = Instance.new("TextButton")
				b.Position = pos
				b.Size = size
				b.BackgroundColor3 = Color3.fromRGB(54, 59, 66)
				b.BackgroundTransparency = 0.15
				b.BorderSizePixel = 0
				b.Text = text
				b.Font = Enum.Font.GothamBold
				b.TextSize = 12
				b.TextColor3 = THEME.TextPrimary
				b.AutoButtonColor = false
				b.ZIndex = 18
				b.Parent = parent
				addCorner(b, 19)
				return b
			end

			local function makeLbl(parent, text, font, size, col, pos, sz, align, z)
				local l = Instance.new("TextLabel")
				l.Text = text
				l.Font = font
				l.TextSize = size
				l.TextColor3 = col
				l.BackgroundTransparency = 1
				l.Position = pos
				l.Size = sz
				l.TextXAlignment = align or Enum.TextXAlignment.Left
				l.ZIndex = z or 15
				l.Parent = parent
				return l
			end

			-- 1. Kartu Profil
			local profCard = makeCard(UDim2.new(0, 0, 0, 0), UDim2.new(0, cfg.LeftWidth, 1, 0))
			local avWrap = Instance.new("Frame")
			avWrap.Size = UDim2.new(0, 82, 0, 82)
			avWrap.Position = UDim2.new(0, 22, 0, 52)
			avWrap.BackgroundColor3 = Color3.fromRGB(24, 27, 32)
			avWrap.ZIndex = 15
			avWrap.Parent = profCard
			addCorner(avWrap, 41)

			local avImg = Instance.new("ImageLabel")
			avImg.Size = UDim2.new(1, 0, 1, 0)
			avImg.BackgroundTransparency = 1
			avImg.Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(localPlayer.UserId) .. "&w=150&h=150"
			avImg.ZIndex = 16
			avImg.Parent = avWrap
			addCorner(avImg, 41)

			local nameRow = Instance.new("Frame")
			nameRow.Size = UDim2.new(1, -44, 0, 24)
			nameRow.Position = UDim2.new(0, 22, 0, 148)
			nameRow.BackgroundTransparency = 1
			nameRow.ZIndex = 15
			nameRow.Parent = profCard
			local nLay = Instance.new("UIListLayout")
			nLay.FillDirection = Enum.FillDirection.Horizontal
			nLay.VerticalAlignment = Enum.VerticalAlignment.Center
			nLay.Padding = UDim.new(0, 6)
			nLay.Parent = nameRow

			local badge = Instance.new("Frame")
			badge.Size = UDim2.new(0, 16, 0, 16)
			badge.BackgroundColor3 = Color3.fromRGB(24, 119, 242)
			badge.ZIndex = 16
			badge.Parent = nameRow
			addCorner(badge, 4)
			local bDot = Instance.new("Frame")
			bDot.AnchorPoint = Vector2.new(0.5, 0.5)
			bDot.Position = UDim2.new(0.5, 0, 0.5, 0)
			bDot.Size = UDim2.new(0, 6, 0, 6)
			bDot.BackgroundColor3 = Color3.new(1, 1, 1)
			bDot.ZIndex = 17
			bDot.Parent = badge
			addCorner(bDot, 3)

			local dispLbl = makeLbl(nameRow, localPlayer.DisplayName, Enum.Font.GothamBold, 18, THEME.TextPrimary, UDim2.new(), UDim2.new(0, 0, 1, 0), Enum.TextXAlignment.Left, 16)
			dispLbl.AutomaticSize = Enum.AutomaticSize.X
			makeLbl(profCard, "@" .. localPlayer.Name, Enum.Font.Gotham, 12, THEME.TextSecondary, UDim2.new(0, 22, 0, 174), UDim2.new(1, -44, 0, 16))

			local accYears = math.floor(localPlayer.AccountAge / 365.25)
			local function addStat(xs, val, sub)
				local v = makeLbl(profCard, val, Enum.Font.GothamBold, 15, THEME.TextPrimary, UDim2.new(xs, 22, 0, 218), UDim2.new(0.3, 0, 0, 20))
				makeLbl(profCard, sub, Enum.Font.Gotham, 11, THEME.TextSecondary, UDim2.new(xs, 22, 0, 239), UDim2.new(0.3, 0, 0, 16))
				return v
			end
			local pFriendsVal = addStat(0.00, "...", "Friends")
			addStat(0.31, tostring(accYears) .. "y", "Account")
			local pOnlineVal = addStat(0.62, "...", "Online")

			local div = Instance.new("Frame")
			div.Size = UDim2.new(1, -44, 0, 1)
			div.Position = UDim2.new(0, 22, 0, 278)
			div.BackgroundColor3 = Color3.new(1, 1, 1)
			div.BackgroundTransparency = 0.9
			div.BorderSizePixel = 0
			div.ZIndex = 15
			div.Parent = profCard

			makeLbl(profCard, os.date("Joined Roblox in %B %Y", os.time() - (localPlayer.AccountAge * 86400)), Enum.Font.Gotham, 11, Color3.fromRGB(185, 188, 196), UDim2.new(0, 22, 0, 292), UDim2.new(1, -44, 0, 16))
			makeLbl(profCard, "Account " .. tostring(accYears) .. " years old", Enum.Font.Gotham, 11, THEME.TextSecondary, UDim2.new(0, 22, 0, 312), UDim2.new(1, -44, 0, 16))

			-- 2. Kartu Game
			local midX = cfg.LeftWidth + cfg.CardGap
			local gameCard = makeCard(UDim2.new(0, midX, 0, 0), UDim2.new(0, cfg.MiddleWidth, 1, 0))
			local banner = Instance.new("ImageLabel")
			banner.Size = UDim2.new(1, 0, 0, 175)
			banner.BackgroundColor3 = Color3.fromRGB(24, 26, 32)
			banner.BorderSizePixel = 0
			banner.ScaleType = Enum.ScaleType.Crop
			banner.Image = "rbxthumb://type=GameThumbnail&id=" .. tostring(game.PlaceId) .. "&w=768&h=432"
			banner.ZIndex = 15
			banner.Parent = gameCard

			local fade = Instance.new("Frame")
			fade.Size = UDim2.new(1, 0, 0, 110)
			fade.Position = UDim2.new(0, 0, 0, 68)
			fade.BackgroundColor3 = Color3.fromRGB(34, 38, 43)
			fade.BorderSizePixel = 0
			fade.ZIndex = 16
			fade.Parent = gameCard
			local grad = Instance.new("UIGradient")
			grad.Rotation = 90
			grad.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.65, 0.25), NumberSequenceKeypoint.new(1, 0) })
			grad.Parent = fade

			local gIcon = Instance.new("ImageLabel")
			gIcon.Size = UDim2.new(0, 52, 0, 52)
			gIcon.Position = UDim2.new(0, 18, 0, 108)
			gIcon.BackgroundColor3 = Color3.fromRGB(24, 27, 32)
			gIcon.Image = "rbxthumb://type=GameIcon&id=" .. tostring(game.PlaceId) .. "&w=150&h=150"
			gIcon.ZIndex = 17
			gIcon.Parent = gameCard
			addCorner(gIcon, 14)

			local gTitleLbl = makeLbl(gameCard, "Loading game...", Enum.Font.GothamBold, 15, THEME.TextPrimary, UDim2.new(0, 18, 0, 174), UDim2.new(1, -36, 0, 20), Enum.TextXAlignment.Left, 17)
			gTitleLbl.TextTruncate = Enum.TextTruncate.AtEnd
			local gCreatorLbl = makeLbl(gameCard, "By Creator", Enum.Font.Gotham, 12, THEME.TextSecondary, UDim2.new(0, 18, 0, 196), UDim2.new(1, -36, 0, 16), Enum.TextXAlignment.Left, 17)
			makeLbl(gameCard, "Place " .. tostring(game.PlaceId), Enum.Font.Gotham, 11, Color3.fromRGB(145, 148, 158), UDim2.new(0, 18, 0, 228), UDim2.new(1, -36, 0, 16), Enum.TextXAlignment.Left, 17)

			local copyLinkBtn = makePill(gameCard, UDim2.new(0, 16, 1, -54), UDim2.new(0.5, -20, 0, 38), "Copy link")
			local copyJobBtn = makePill(gameCard, UDim2.new(0.5, 4, 1, -54), UDim2.new(0.5, -20, 0, 38), "Job ID")
			copyLinkBtn.MouseButton1Click:Connect(function()
				copyClipboard("https://www.roblox.com/games/" .. tostring(game.PlaceId))
				copyLinkBtn.Text = "Copied"
				task.delay(1.5, function() if copyLinkBtn.Parent then copyLinkBtn.Text = "Copy link" end end)
			end)
			copyJobBtn.MouseButton1Click:Connect(function()
				copyClipboard(game.JobId)
				copyJobBtn.Text = "Copied"
				task.delay(1.5, function() if copyJobBtn.Parent then copyJobBtn.Text = "Job ID" end end)
			end)

			-- 3. Kartu This Server
			local rightX = midX + cfg.MiddleWidth + cfg.CardGap
			local srvCard = makeCard(UDim2.new(0, rightX, 0, 0), UDim2.new(0, cfg.RightWidth, 0, 174))
			makeLbl(srvCard, "This server", Enum.Font.GothamBold, 14, THEME.TextPrimary, UDim2.new(0, 20, 0, 18), UDim2.new(1, -40, 0, 20))
			local function addSrvCol(xs, val, sub)
				local v = makeLbl(srvCard, val, Enum.Font.GothamBold, 16, THEME.TextPrimary, UDim2.new(xs, 20, 0, 52), UDim2.new(0.3, 0, 0, 22))
				makeLbl(srvCard, sub, Enum.Font.Gotham, 11, THEME.TextSecondary, UDim2.new(xs, 20, 0, 75), UDim2.new(0.3, 0, 0, 16))
				return v
			end
			local srvPlrsVal = addSrvCol(0.00, tostring(#Players:GetPlayers()) .. "/" .. tostring(Players.MaxPlayers), "Players")
			local srvPingVal = addSrvCol(0.32, "32ms", "Ping")
			local srvUptimeVal = addSrvCol(0.64, "1m", "Uptime")

			local rejoinBtn = makePill(srvCard, UDim2.new(0, 18, 1, -54), UDim2.new(0.5, -23, 0, 38), "Rejoin")
			local hopBtn = makePill(srvCard, UDim2.new(0.5, 5, 1, -54), UDim2.new(0.5, -23, 0, 38), "Server hop")
			rejoinBtn.MouseButton1Click:Connect(function()
				rejoinBtn.Text = "Rejoining..."
				pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, localPlayer) end)
			end)
			hopBtn.MouseButton1Click:Connect(function()
				hopBtn.Text = "Searching..."
				task.spawn(function()
					local ok, raw = pcall(function()
						return game:HttpGet("https://games.roblox.com/v1/games/" .. tostring(game.PlaceId) .. "/servers/Public?sortOrder=Asc&limit=100")
					end)
					if ok and raw then
						local dec = HttpService:JSONDecode(raw)
						if dec and dec.data then
							local list = {}
							for _, s in ipairs(dec.data) do
								if s.id ~= game.JobId and s.playing < s.maxPlayers then table.insert(list, s.id) end
							end
							if #list > 0 then
								hopBtn.Text = "Hopping..."
								TeleportService:TeleportToPlaceInstance(game.PlaceId, list[math.random(1, #list)], localPlayer)
								return
							end
						end
					end
					hopBtn.Text = "No server"
					task.delay(1.8, function() if hopBtn.Parent then hopBtn.Text = "Server hop" end end)
				end)
			end)

			-- 4. Kartu Friends Online
			local frCard = makeCard(UDim2.new(0, rightX, 0, 184), UDim2.new(0, cfg.RightWidth, 1, -184))
			makeLbl(frCard, "Friends online", Enum.Font.GothamBold, 14, THEME.TextPrimary, UDim2.new(0, 20, 0, 18), UDim2.new(1, -60, 0, 20))
			local frCountLbl = makeLbl(frCard, "0", Enum.Font.GothamMedium, 13, THEME.TextSecondary, UDim2.new(1, -48, 0, 18), UDim2.new(0, 28, 0, 20), Enum.TextXAlignment.Right)
			local frStack = Instance.new("Frame")
			frStack.Size = UDim2.new(1, -40, 0, 42)
			frStack.Position = UDim2.new(0, 20, 0, 52)
			frStack.BackgroundTransparency = 1
			frStack.ZIndex = 15
			frStack.Parent = frCard
			local frNoteLbl = makeLbl(frCard, "None of them are in this game", Enum.Font.Gotham, 12, THEME.TextSecondary, UDim2.new(0, 20, 0, 114), UDim2.new(1, -40, 0, 18))

			task.spawn(function()
				local okInfo, info = pcall(function() return MarketplaceService:GetProductInfo(game.PlaceId) end)
				if okInfo and info then
					gTitleLbl.Text = tostring(info.Name)
					if info.Creator and info.Creator.Name then gCreatorLbl.Text = "By " .. tostring(info.Creator.Name) end
				end
				local okFr, pages = pcall(function() return Players:GetFriendsAsync(localPlayer.UserId) end)
				if okFr and pages then
					local total = 0
					while true do
						total = total + #pages:GetCurrentPage()
						if pages.IsFinished then break end
						pages:AdvanceToNextPageAsync()
					end
					pFriendsVal.Text = tostring(total)
				end
				local okOn, onList = pcall(function() return localPlayer:GetFriendsOnline(200) end)
				if okOn and onList then
					pOnlineVal.Text = tostring(#onList)
					frCountLbl.Text = tostring(#onList)
					local sameGame = {}
					for i = 1, math.min(#onList, 6) do
						local f = onList[i]
						local af = Instance.new("Frame")
						af.Size = UDim2.new(0, 38, 0, 38)
						af.Position = UDim2.new(0, (i - 1) * 28, 0, 2)
						af.BackgroundColor3 = Color3.fromRGB(24, 26, 32)
						af.ZIndex = 15 + i
						af.Parent = frStack
						addCorner(af, 19)
						local img = Instance.new("ImageLabel")
						img.Size = UDim2.new(1, 0, 1, 0)
						img.BackgroundTransparency = 1
						img.Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(f.VisitorId) .. "&w=150&h=150"
						img.ZIndex = 16 + i
						img.Parent = af
						addCorner(img, 19)
					end
					for _, f in ipairs(onList) do
						if f.PlaceId == game.PlaceId then table.insert(sameGame, f.DisplayName or f.UserName) end
					end
					if #onList > 6 then
						makeLbl(frStack, "+" .. tostring(#onList - 6), Enum.Font.GothamBold, 12, Color3.fromRGB(185, 188, 196), UDim2.new(0, 184, 0, 0), UDim2.new(0, 36, 1, 0), Enum.TextXAlignment.Left, 24)
					end
					if #sameGame > 0 then
						frNoteLbl.Text = tostring(#sameGame) .. " friend(s) in this game: " .. sameGame[1]
						frNoteLbl.TextColor3 = Color3.fromRGB(72, 228, 165)
					end
				end
			end)

			task.spawn(function()
				while homeHolder and homeHolder.Parent do
					srvPlrsVal.Text = tostring(#Players:GetPlayers()) .. "/" .. tostring(Players.MaxPlayers)
					local okP, ping = pcall(function() return Stats.Network.ServerStatsItem["Data Ping"]:GetValue() end)
					if okP then srvPingVal.Text = tostring(math.floor(ping + 0.5)) .. "ms" end
					local sec = math.floor(workspace.DistributedGameTime)
					srvUptimeVal.Text = sec < 60 and (sec .. "s") or (sec < 3600 and (math.floor(sec / 60) .. "m") or (math.floor(sec / 3600) .. "h"))
					task.wait(0.5)
				end
			end)
			return homeHolder
		end

		-------------------------------------------------------------
		-- CONTROL BUILDERS
		-------------------------------------------------------------
		local function attachControls(targetObj, parentFrame)
			local itemOrder = 1

			function targetObj:AddLabel(txt)
				itemOrder = itemOrder + 1
				local lbl = Instance.new("TextLabel")
				lbl.Text = tostring(txt or "")
				lbl.Font = Enum.Font.Gotham
				lbl.TextSize = 12
				lbl.TextColor3 = THEME.TextSecondary
				lbl.BackgroundTransparency = 1
				lbl.Size = UDim2.new(1, 0, 0, 20)
				lbl.TextXAlignment = Enum.TextXAlignment.Left
				lbl.LayoutOrder = itemOrder
				lbl.ZIndex = 14
				lbl.Parent = parentFrame
				return { Set = function(_, v) lbl.Text = tostring(v or "") end }
			end
			targetObj.addLabel = targetObj.AddLabel

			function targetObj:AddButton(txt, cb)
				itemOrder = itemOrder + 1
				local btn = Instance.new("TextButton")
				btn.Size = UDim2.new(1, 0, 0, 38)
				btn.BackgroundColor3 = THEME.ControlBg
				btn.BackgroundTransparency = 0.1
				btn.BorderSizePixel = 0
				btn.Text = ""
				btn.AutoButtonColor = false
				btn.LayoutOrder = itemOrder
				btn.ZIndex = 14
				btn.Parent = parentFrame
				addCorner(btn, 12)
				addStroke(btn, 0.88, 1)

				local bScale = Instance.new("UIScale")
				bScale.Scale = 1
				bScale.Parent = btn

				local lbl = Instance.new("TextLabel")
				lbl.Text = tostring(txt or "Button")
				lbl.Font = Enum.Font.GothamBold
				lbl.TextSize = 13
				lbl.TextColor3 = THEME.TextPrimary
				lbl.BackgroundTransparency = 1
				lbl.Position = UDim2.new(0, 14, 0, 0)
				lbl.Size = UDim2.new(1, -50, 1, 0)
				lbl.TextXAlignment = Enum.TextXAlignment.Left
				lbl.ZIndex = 15
				lbl.Parent = btn

				local arrow = Instance.new("TextLabel")
				arrow.Text = ">"
				arrow.Font = Enum.Font.GothamBold
				arrow.TextSize = 13
				arrow.TextColor3 = THEME.TextSecondary
				arrow.BackgroundTransparency = 1
				arrow.AnchorPoint = Vector2.new(1, 0.5)
				arrow.Position = UDim2.new(1, -14, 0.5, 0)
				arrow.Size = UDim2.new(0, 20, 0, 20)
				arrow.ZIndex = 15
				arrow.Parent = btn

				btn.MouseEnter:Connect(function() tween(btn, 0.16, { BackgroundColor3 = THEME.ControlHover }) end)
				btn.MouseLeave:Connect(function() tween(btn, 0.16, { BackgroundColor3 = THEME.ControlBg }) end)
				btn.MouseButton1Click:Connect(function()
					bScale.Scale = 0.97
					tween(bScale, 0.22, { Scale = 1 }, Enum.EasingStyle.Back)
					if type(cb) == "function" then task.spawn(cb) end
				end)
				return btn
			end
			targetObj.addButton = targetObj.AddButton

			function targetObj:AddToggle(txt, defaultVal, cb)
				itemOrder = itemOrder + 1
				local state = defaultVal and true or false
				local row = Instance.new("TextButton")
				row.Size = UDim2.new(1, 0, 0, 38)
				row.BackgroundColor3 = THEME.ControlBg
				row.BackgroundTransparency = 0.1
				row.BorderSizePixel = 0
				row.Text = ""
				row.AutoButtonColor = false
				row.LayoutOrder = itemOrder
				row.ZIndex = 14
				row.Parent = parentFrame
				addCorner(row, 12)
				addStroke(row, 0.88, 1)

				local lbl = Instance.new("TextLabel")
				lbl.Text = tostring(txt or "Toggle")
				lbl.Font = Enum.Font.GothamMedium
				lbl.TextSize = 13
				lbl.TextColor3 = THEME.TextPrimary
				lbl.BackgroundTransparency = 1
				lbl.Position = UDim2.new(0, 14, 0, 0)
				lbl.Size = UDim2.new(1, -68, 1, 0)
				lbl.TextXAlignment = Enum.TextXAlignment.Left
				lbl.ZIndex = 15
				lbl.Parent = row

				local track = Instance.new("Frame")
				track.AnchorPoint = Vector2.new(1, 0.5)
				track.Position = UDim2.new(1, -12, 0.5, 0)
				track.Size = UDim2.new(0, 42, 0, 22)
				track.BackgroundColor3 = state and THEME.Accent or Color3.fromRGB(26, 29, 35)
				track.BorderSizePixel = 0
				track.ZIndex = 15
				track.Parent = row
				addCorner(track, 11)

				local knob = Instance.new("Frame")
				knob.AnchorPoint = Vector2.new(0, 0.5)
				knob.Position = state and UDim2.new(1, -19, 0.5, 0) or UDim2.new(0, 3, 0.5, 0)
				knob.Size = UDim2.new(0, 16, 0, 16)
				knob.BackgroundColor3 = THEME.TextPrimary
				knob.BorderSizePixel = 0
				knob.ZIndex = 16
				knob.Parent = track
				addCorner(knob, 8)

				local function setState(v, fire)
					state = v and true or false
					tween(track, 0.2, { BackgroundColor3 = state and THEME.Accent or Color3.fromRGB(26, 29, 35) })
					tween(knob, 0.22, { Position = state and UDim2.new(1, -19, 0.5, 0) or UDim2.new(0, 3, 0.5, 0) }, Enum.EasingStyle.Back)
					if fire and type(cb) == "function" then task.spawn(cb, state) end
				end
				row.MouseButton1Click:Connect(function() setState(not state, true) end)
				return { Set = function(_, v) setState(v, true) end, Get = function() return state end }
			end
			targetObj.addToggle = targetObj.AddToggle

			function targetObj:AddTextbox(txt, defaultText, cb)
				itemOrder = itemOrder + 1
				local row = Instance.new("Frame")
				row.Size = UDim2.new(1, 0, 0, 38)
				row.BackgroundColor3 = THEME.ControlBg
				row.BackgroundTransparency = 0.1
				row.BorderSizePixel = 0
				row.LayoutOrder = itemOrder
				row.ZIndex = 14
				row.Parent = parentFrame
				addCorner(row, 12)
				addStroke(row, 0.88, 1)

				local lbl = Instance.new("TextLabel")
				lbl.Text = tostring(txt or "Textbox")
				lbl.Font = Enum.Font.GothamMedium
				lbl.TextSize = 13
				lbl.TextColor3 = THEME.TextPrimary
				lbl.BackgroundTransparency = 1
				lbl.Position = UDim2.new(0, 14, 0, 0)
				lbl.Size = UDim2.new(0.45, 0, 1, 0)
				lbl.TextXAlignment = Enum.TextXAlignment.Left
				lbl.ZIndex = 15
				lbl.Parent = row

				local box = Instance.new("TextBox")
				box.AnchorPoint = Vector2.new(1, 0.5)
				box.Position = UDim2.new(1, -10, 0.5, 0)
				box.Size = UDim2.new(0.48, 0, 0, 26)
				box.BackgroundColor3 = THEME.HeaderBg
				box.BorderSizePixel = 0
				box.Text = tostring(defaultText or "")
				box.PlaceholderText = "Type here..."
				box.Font = Enum.Font.Gotham
				box.TextSize = 12
				box.TextColor3 = THEME.TextPrimary
				box.ClearTextOnFocus = false
				box.ZIndex = 15
				box.Parent = row
				addCorner(box, 8)

				box.FocusLost:Connect(function(enterPressed)
					if type(cb) == "function" then task.spawn(cb, box.Text, enterPressed) end
				end)
				return { Set = function(_, v) box.Text = tostring(v or "") end, Get = function() return box.Text end }
			end
			targetObj.addTextbox = targetObj.AddTextbox

			function targetObj:AddSlider(txt, minVal, maxVal, defaultVal, cb)
				itemOrder = itemOrder + 1
				local minN, maxN = tonumber(minVal) or 0, tonumber(maxVal) or 100
				local curVal = math.clamp(tonumber(defaultVal) or minN, minN, maxN)

				local box = Instance.new("Frame")
				box.Size = UDim2.new(1, 0, 0, 50)
				box.BackgroundColor3 = THEME.ControlBg
				box.BackgroundTransparency = 0.1
				box.BorderSizePixel = 0
				box.LayoutOrder = itemOrder
				box.ZIndex = 14
				box.Parent = parentFrame
				addCorner(box, 12)
				addStroke(box, 0.88, 1)

				local lbl = Instance.new("TextLabel")
				lbl.Text = tostring(txt or "Slider")
				lbl.Font = Enum.Font.GothamMedium
				lbl.TextSize = 12
				lbl.TextColor3 = THEME.TextPrimary
				lbl.BackgroundTransparency = 1
				lbl.Position = UDim2.new(0, 14, 0, 6)
				lbl.Size = UDim2.new(1, -70, 0, 18)
				lbl.TextXAlignment = Enum.TextXAlignment.Left
				lbl.ZIndex = 15
				lbl.Parent = box

				local valLbl = Instance.new("TextLabel")
				valLbl.Text = tostring(curVal)
				valLbl.Font = Enum.Font.GothamBold
				valLbl.TextSize = 12
				valLbl.TextColor3 = THEME.Accent
				valLbl.BackgroundTransparency = 1
				valLbl.Position = UDim2.new(1, -64, 0, 6)
				valLbl.Size = UDim2.new(0, 50, 0, 18)
				valLbl.TextXAlignment = Enum.TextXAlignment.Right
				valLbl.ZIndex = 15
				valLbl.Parent = box

				local barBg = Instance.new("TextButton")
				barBg.Text = ""
				barBg.AutoButtonColor = false
				barBg.Position = UDim2.new(0, 14, 0, 32)
				barBg.Size = UDim2.new(1, -28, 0, 6)
				barBg.BackgroundColor3 = Color3.fromRGB(24, 27, 33)
				barBg.BorderSizePixel = 0
				barBg.ZIndex = 15
				barBg.Parent = box
				addCorner(barBg, 3)

				local fill = Instance.new("Frame")
				fill.Size = UDim2.new((maxN > minN) and ((curVal - minN) / (maxN - minN)) or 0, 0, 1, 0)
				fill.BackgroundColor3 = THEME.Accent
				fill.BorderSizePixel = 0
				fill.ZIndex = 16
				fill.Parent = barBg
				addCorner(fill, 3)

				local sliding = false
				local function updateX(ix)
					local rel = math.clamp((ix - barBg.AbsolutePosition.X) / math.max(barBg.AbsoluteSize.X, 1), 0, 1)
					curVal = math.floor(minN + (maxN - minN) * rel + 0.5)
					valLbl.Text = tostring(curVal)
					fill.Size = UDim2.new(rel, 0, 1, 0)
					if type(cb) == "function" then task.spawn(cb, curVal) end
				end

				barBg.InputBegan:Connect(function(i)
					if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
						sliding = true
						updateX(i.Position.X)
					end
				end)
				UserInputService.InputEnded:Connect(function(i)
					if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then sliding = false end
				end)
				UserInputService.InputChanged:Connect(function(i)
					if sliding and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
						updateX(i.Position.X)
					end
				end)
				return {
					Set = function(_, v)
						curVal = math.clamp(tonumber(v) or minN, minN, maxN)
						valLbl.Text = tostring(curVal)
						fill.Size = UDim2.new((maxN > minN) and ((curVal - minN) / (maxN - minN)) or 0, 0, 1, 0)
					end
				}
			end
			targetObj.addSlider = targetObj.AddSlider

			function targetObj:AddDropdown(titleOrOpts, values, default, callback, isMulti)
				itemOrder = itemOrder + 1
				if type(default) == "function" and callback == nil then
					callback = default
					default = nil
				end

				local opts = type(titleOrOpts) == "table" and titleOrOpts or {
					Title = titleOrOpts,
					Values = values,
					Default = default,
					Callback = callback,
					Multi = isMulti,
				}

				local dropTitle = tostring(opts.Title or opts.Name or "Dropdown")
				local items = opts.Values or opts.Options or opts.List or {}
				local multi = opts.Multi == true
				local cb = opts.Callback or function() end

				local isOpen = false
				local selectedSingle = not multi and (opts.Default or items[1]) or nil
				local selectedMap = {}

				if multi and type(opts.Default) == "table" then
					for k, v in pairs(opts.Default) do
						if type(k) == "number" then
							selectedMap[v] = true
						elseif v == true then
							selectedMap[k] = true
						end
					end
				end

				local holder = Instance.new("Frame")
				holder.Size = UDim2.new(1, 0, 0, 36)
				holder.BackgroundColor3 = THEME.ControlBg
				holder.BackgroundTransparency = 0.25
				holder.BorderSizePixel = 0
				holder.ClipsDescendants = true
				holder.LayoutOrder = itemOrder
				holder.ZIndex = 14
				holder.Parent = parentFrame
				addCorner(holder, 10)
				addStroke(holder, 0.88, 1)

				local headerBtn = Instance.new("TextButton")
				headerBtn.Size = UDim2.new(1, 0, 0, 36)
				headerBtn.BackgroundTransparency = 1
				headerBtn.Text = ""
				headerBtn.ZIndex = 15
				headerBtn.Parent = holder

				local leftLabel = Instance.new("TextLabel")
				leftLabel.Position = UDim2.new(0, 12, 0, 0)
				leftLabel.Size = UDim2.new(0.55, 0, 1, 0)
				leftLabel.BackgroundTransparency = 1
				leftLabel.Text = dropTitle
				leftLabel.Font = Enum.Font.GothamMedium
				leftLabel.TextSize = 12
				leftLabel.TextColor3 = THEME.TextPrimary
				leftLabel.TextXAlignment = Enum.TextXAlignment.Left
				leftLabel.ZIndex = 16
				leftLabel.Parent = headerBtn

				local rightLabel = Instance.new("TextLabel")
				rightLabel.AnchorPoint = Vector2.new(1, 0)
				rightLabel.Position = UDim2.new(1, -12, 0, 0)
				rightLabel.Size = UDim2.new(0.45, 0, 1, 0)
				rightLabel.BackgroundTransparency = 1
				rightLabel.Font = Enum.Font.GothamBold
				rightLabel.TextSize = 12
				rightLabel.TextColor3 = THEME.Accent
				rightLabel.TextXAlignment = Enum.TextXAlignment.Right
				rightLabel.ZIndex = 16
				rightLabel.Parent = headerBtn

				local listFrame = Instance.new("Frame")
				listFrame.Position = UDim2.new(0, 8, 0, 38)
				listFrame.Size = UDim2.new(1, -16, 0, 0)
				listFrame.BackgroundTransparency = 1
				listFrame.ZIndex = 15
				listFrame.Parent = holder

				local listLayout = Instance.new("UIListLayout")
				listLayout.Padding = UDim.new(0, 4)
				listLayout.SortOrder = Enum.SortOrder.LayoutOrder
				listLayout.Parent = listFrame

				local itemButtons = {}

				local function getSummaryText()
					local arrow = isOpen and " ^" or " v"
					if not multi then
						return tostring(selectedSingle or "None") .. arrow
					end
					local active = {}
					for _, v in ipairs(items) do
						if selectedMap[v] then
							table.insert(active, tostring(v))
						end
					end
					if #active == 0 then
						return "None" .. arrow
					elseif #active == 1 then
						return active[1] .. arrow
					else
						return tostring(#active) .. " selected" .. arrow
					end
				end

				local function refreshVisuals()
					rightLabel.Text = getSummaryText()
					for optVal, btn in pairs(itemButtons) do
						local active = multi and (selectedMap[optVal] == true) or (selectedSingle == optVal)
						btn.BackgroundColor3 = active and THEME.AccentDim or Color3.fromRGB(24, 27, 32)
						btn.TextColor3 = active and THEME.Accent or THEME.TextPrimary
						btn.Font = active and Enum.Font.GothamBold or Enum.Font.Gotham
					end
				end

				local function setOpen(state)
					isOpen = state
					local contentH = isOpen and (44 + (#items * 30) + (math.max(0, #items - 1) * 4)) or 36
					tween(holder, 0.2, { Size = UDim2.new(1, 0, 0, contentH) })
					rightLabel.Text = getSummaryText()
				end

				local function rebuildOptions(newItems)
					items = newItems or {}
					for _, btn in pairs(itemButtons) do
						btn:Destroy()
					end
					table.clear(itemButtons)

					for i, optVal in ipairs(items) do
						local btn = Instance.new("TextButton")
						btn.LayoutOrder = i
						btn.Size = UDim2.new(1, 0, 0, 26)
						btn.BackgroundColor3 = Color3.fromRGB(24, 27, 32)
						btn.BorderSizePixel = 0
						btn.Text = tostring(optVal)
						btn.Font = Enum.Font.Gotham
						btn.TextSize = 11
						btn.TextColor3 = THEME.TextPrimary
						btn.AutoButtonColor = false
						btn.ZIndex = 16
						btn.Parent = listFrame
						addCorner(btn, 7)

						btn.MouseButton1Click:Connect(function()
							if multi then
								selectedMap[optVal] = not selectedMap[optVal] or nil
								refreshVisuals()
								local copy = {}
								for k, v in pairs(selectedMap) do copy[k] = v end
								task.spawn(cb, copy)
							else
								selectedSingle = optVal
								refreshVisuals()
								setOpen(false)
								task.spawn(cb, selectedSingle)
							end
						end)

						itemButtons[optVal] = btn
					end

					refreshVisuals()
					if isOpen then setOpen(true) end
				end

				headerBtn.MouseButton1Click:Connect(function()
					setOpen(not isOpen)
				end)

				rebuildOptions(items)

				return {
					SetValues = function(_, newList)
						rebuildOptions(newList)
					end,
					SetValue = function(_, val)
						if multi and type(val) == "table" then
							table.clear(selectedMap)
							for k, v in pairs(val) do
								if type(k) == "number" then selectedMap[v] = true
								elseif v == true then selectedMap[k] = true end
							end
						else
							selectedSingle = val
						end
						refreshVisuals()
					end,
					Set = function(selfRef, val)
						selfRef:SetValue(val)
					end,
				}
			end
			targetObj.addDropdown = targetObj.AddDropdown

			function targetObj:AddKeybind(txt, defaultKey, cb, onChanged)
				itemOrder = itemOrder + 1
				local boundKey = defaultKey or Enum.KeyCode.F
				local listening = false

				local row = Instance.new("TextButton")
				row.Size = UDim2.new(1, 0, 0, 38)
				row.BackgroundColor3 = THEME.ControlBg
				row.BackgroundTransparency = 0.1
				row.BorderSizePixel = 0
				row.Text = ""
				row.AutoButtonColor = false
				row.LayoutOrder = itemOrder
				row.ZIndex = 14
				row.Parent = parentFrame
				addCorner(row, 12)
				addStroke(row, 0.88, 1)

				local lbl = Instance.new("TextLabel")
				lbl.Text = tostring(txt or "Keybind")
				lbl.Font = Enum.Font.GothamMedium
				lbl.TextSize = 13
				lbl.TextColor3 = THEME.TextPrimary
				lbl.BackgroundTransparency = 1
				lbl.Position = UDim2.new(0, 14, 0, 0)
				lbl.Size = UDim2.new(1, -90, 1, 0)
				lbl.TextXAlignment = Enum.TextXAlignment.Left
				lbl.ZIndex = 15
				lbl.Parent = row

				local keyBadge = Instance.new("TextLabel")
				keyBadge.Text = boundKey.Name
				keyBadge.Font = Enum.Font.GothamBold
				keyBadge.TextSize = 11
				keyBadge.TextColor3 = THEME.TextPrimary
				keyBadge.BackgroundColor3 = THEME.HeaderBg
				keyBadge.BorderSizePixel = 0
				keyBadge.AnchorPoint = Vector2.new(1, 0.5)
				keyBadge.Position = UDim2.new(1, -12, 0.5, 0)
				keyBadge.Size = UDim2.new(0, 68, 0, 24)
				keyBadge.ZIndex = 15
				keyBadge.Parent = row
				addCorner(keyBadge, 8)

				row.MouseButton1Click:Connect(function()
					listening = true
					keyBadge.Text = "..."
				end)

				UserInputService.InputBegan:Connect(function(input, gp)
					if listening and input.UserInputType == Enum.UserInputType.Keyboard then
						listening = false
						boundKey = input.KeyCode
						keyBadge.Text = boundKey.Name
						if type(onChanged) == "function" then task.spawn(onChanged, boundKey) end
					elseif not gp and input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode == boundKey then
						if type(cb) == "function" then task.spawn(cb, boundKey) end
					end
				end)
			end
			targetObj.addKeybind = targetObj.AddKeybind
		end

		attachControls(TabObj, pageScroll)

		function TabObj:AddSection(sectionTitle)
			self.SectionCount = self.SectionCount + 1
			local secFrame = Instance.new("Frame")
			secFrame.Size = UDim2.new(1, -6, 0, 0)
			secFrame.AutomaticSize = Enum.AutomaticSize.Y
			secFrame.BackgroundColor3 = THEME.SectionBg
			secFrame.BackgroundTransparency = 0.14
			secFrame.BorderSizePixel = 0
			secFrame.LayoutOrder = self.SectionCount + 10
			secFrame.ZIndex = 13
			secFrame.Parent = pageScroll
			addCorner(secFrame, 18)
			addStroke(secFrame, 0.88, 1)

			local secLayout = Instance.new("UIListLayout")
			secLayout.FillDirection = Enum.FillDirection.Vertical
			secLayout.Padding = UDim.new(0, 8)
			secLayout.SortOrder = Enum.SortOrder.LayoutOrder
			secLayout.Parent = secFrame

			local secPad = Instance.new("UIPadding")
			secPad.PaddingTop = UDim.new(0, 12)
			secPad.PaddingBottom = UDim.new(0, 12)
			secPad.PaddingLeft = UDim.new(0, 12)
			secPad.PaddingRight = UDim.new(0, 12)
			secPad.Parent = secFrame

			local headerLbl = Instance.new("TextLabel")
			headerLbl.Text = tostring(sectionTitle or "Section")
			headerLbl.Font = Enum.Font.GothamBold
			headerLbl.TextSize = 13
			headerLbl.TextColor3 = THEME.TextPrimary
			headerLbl.BackgroundTransparency = 1
			headerLbl.Size = UDim2.new(1, 0, 0, 18)
			headerLbl.TextXAlignment = Enum.TextXAlignment.Left
			headerLbl.LayoutOrder = 1
			headerLbl.ZIndex = 14
			headerLbl.Parent = secFrame

			local SectionObj = { Frame = secFrame }
			attachControls(SectionObj, secFrame)
			return SectionObj
		end
		TabObj.addSection = TabObj.AddSection

		return TabObj
	end
	WindowObj.addPage = WindowObj.AddTab

	function WindowObj:SelectTab(tabOrIndex)
		local target = type(tabOrIndex) == "number" and self.Tabs[tabOrIndex] or tabOrIndex
		if target and target.Activate then target.Activate() end
	end
	WindowObj.SelectPage = WindowObj.SelectTab

	return WindowObj
end

EvenesceLib.new = EvenesceLib.CreateWindow
return EvenesceLib
