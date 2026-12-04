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
