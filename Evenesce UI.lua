--[[
    EVENESCE UI LIBRARY (EvenesceLib.lua)
    Repository : https://github.com/Edgarr1804/Evenesce-UI
    Style      : Modern Dark Glassmorphism & Dynamic Island Pill
    Runtime    : Pure Lua 5.1 (Roblox Luau Compatible) • No Emoji
]]

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local cloneref = cloneref or function(obj)
	return obj
end
local gethui = gethui

local CoreGui = cloneref(game:GetService("CoreGui"))
local localPlayer = Players.LocalPlayer

local EvenesceLib = {}
EvenesceLib.__index = EvenesceLib

---------------------------------------------------------------------
-- KONFIGURASI TEMA WARNA
---------------------------------------------------------------------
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

---------------------------------------------------------------------
-- UTILITAS INTERNAL
---------------------------------------------------------------------
local function getSafeUiParent()
	if type(gethui) == "function" then
		local ok, hui = pcall(gethui)
		if ok and hui then
			return hui
		end
	end
	local okCore = pcall(function()
		local probe = Instance.new("Folder")
		probe.Parent = CoreGui
		probe:Destroy()
	end)
	if okCore then
		return CoreGui
	end
	return localPlayer:WaitForChild("PlayerGui")
end

local function tween(obj, dur, props, style, dir)
	if not obj or not obj.Parent then
		return nil
	end
	local tw = TweenService:Create(
		obj,
		TweenInfo.new(dur, style or Enum.EasingStyle.Quint, dir or Enum.EasingDirection.Out),
		props
	)
	tw:Play()
	return tw
end

local function addCorner(parent, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
	return c
end

local function addStroke(parent, transparency, thickness, color)
	local st = Instance.new("UIStroke")
	st.Color = color or THEME.Stroke
	st.Transparency = transparency or 0.88
	st.Thickness = thickness or 1
	st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	st.Parent = parent
	return st
end

local function makeDraggable(handle, target)
	local dragging = false
	local dragStart = nil
	local startPos = nil

	handle.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = target.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
				end
			end)
		end
	end)

	UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = input.Position - dragStart
			target.Position = UDim2.new(
				startPos.X.Scale, startPos.X.Offset + delta.X,
				startPos.Y.Scale, startPos.Y.Offset + delta.Y
			)
		end
	end)
end

---------------------------------------------------------------------
-- PEMBUATAN WINDOW UTAMA
---------------------------------------------------------------------
function EvenesceLib:CreateWindow(options)
	local opts = {}
	if type(options) == "string" then
		opts.Title = options
	elseif type(options) == "table" then
		opts = options
	end

	local titleText = tostring(opts.Title or "Evenesce Hub")
	local subTitleText = tostring(opts.SubTitle or opts.Subtitle or "Universal")
	local toggleKey = opts.ToggleKey or Enum.KeyCode.RightShift
	local winWidth = opts.Width or 620
	local winHeight = opts.Height or 405

	local uiParent = getSafeUiParent()
	local existing = uiParent:FindFirstChild("EvenesceLibScreenGui")
	if existing then
		existing:Destroy()
	end

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "EvenesceLibScreenGui"
	screenGui.ResetOnSpawn = false
	screenGui.IgnoreGuiInset = true
	screenGui.DisplayOrder = 999900
	screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screenGui.Parent = uiParent

	-- Floating Reopen Pill (muncul saat window disembunyikan)
	local reopenPill = Instance.new("TextButton")
	reopenPill.Name = "EvenesceReopenPill"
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

	-- Main Window Container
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

	-- Top Header & Tab Bar
	local header = Instance.new("Frame")
	header.Name = "TopHeader"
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

	-- Brand Title & Subtitle Badge
	local titleLabel = Instance.new("TextLabel")
	titleLabel.Name = "Title"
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
	subBadge.Name = "SubTitle"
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

	-- Update posisi subBadge dinamis mengikuti panjang title
	local function syncHeaderPositions()
		local titleW = titleLabel.TextBounds.X
		subBadge.Position = UDim2.new(0, 16 + titleW + 8, 0.5, 0)
	end
	syncHeaderPositions()
	titleLabel:GetPropertyChangedSignal("TextBounds"):Connect(syncHeaderPositions)

	-- Horizontal Tab Strip
	local tabScroll = Instance.new("ScrollingFrame")
	tabScroll.Name = "TabStrip"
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

	-- Window Action Buttons (Minimize & Hide)
	local minBtn = Instance.new("TextButton")
	minBtn.Name = "MinimizeBtn"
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
	hideBtn.Name = "HideBtn"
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

	-- Pages Container (Area Konten Utama Tiap Tab)
	local pagesHolder = Instance.new("Frame")
	pagesHolder.Name = "PagesHolder"
	pagesHolder.Position = UDim2.new(0, 10, 0, 64)
	pagesHolder.Size = UDim2.new(1, -20, 1, -74)
	pagesHolder.BackgroundTransparency = 1
	pagesHolder.BorderSizePixel = 0
	pagesHolder.ClipsDescendants = true
	pagesHolder.ZIndex = 11
	pagesHolder.Parent = mainFrame

	-- Notification Container (Pojok Kanan Bawah)
	local notifHolder = Instance.new("Frame")
	notifHolder.Name = "Notifications"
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
	notifLayout.SortOrder = Enum.SortOrder.LayoutOrder
	notifLayout.Parent = notifHolder

	-- State Window
	local isMinimized = false
	local isHidden = false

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
			task.delay(0.08, function()
				if not isMinimized then
					pagesHolder.Visible = true
				end
			end)
		end
	end)

	hideBtn.MouseButton1Click:Connect(function()
		setWindowHidden(true)
	end)

	reopenPill.MouseButton1Click:Connect(function()
		setWindowHidden(false)
	end)

	UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if not gameProcessed and input.KeyCode == toggleKey then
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

	-----------------------------------------------------------------
	-- NOTIFIKASI MELAYANG
	-----------------------------------------------------------------
	function WindowObj:Notify(nOpts)
		local info = nOpts or {}
		local nTitle = tostring(info.Title or "Notification")
		local nContent = tostring(info.Content or info.Text or "")
		local nDur = tonumber(info.Duration) or 3.5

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
				if out then
					out.Completed:Connect(function()
						if card then
							card:Destroy()
						end
					end)
				end
			end
		end)
	end

	-----------------------------------------------------------------
	-- PENAMBAHAN TAB
	-----------------------------------------------------------------
	function WindowObj:AddTab(tabName)
		local nameStr = tostring(tabName or "Tab")
		local tabOrder = #self.Tabs + 1

		-- Tombol Tab di Top Header
		local tabBtn = Instance.new("TextButton")
		tabBtn.Name = nameStr .. "_TabBtn"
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

		-- Kontainer Halaman Tab (ScrollingFrame)
		local pageScroll = Instance.new("ScrollingFrame")
		pageScroll.Name = nameStr .. "_Page"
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

		local TabObj = {
			Name = nameStr,
			Button = tabBtn,
			Container = pageScroll,
			Page = pageScroll,
			SectionCount = 0,
		}

		local function activateTab()
			for _, other in ipairs(self.Tabs) do
				other.Page.Visible = false
				tween(other.Button, 0.2, {
					BackgroundColor3 = THEME.PillInactive,
					BackgroundTransparency = 0.2,
					TextColor3 = THEME.TextSecondary,
				})
			end
			pageScroll.Visible = true
			self.ActiveTab = TabObj
			tween(tabBtn, 0.22, {
				BackgroundColor3 = THEME.PillActive,
				BackgroundTransparency = 0,
				TextColor3 = THEME.TextDark,
			})
		end

		tabBtn.MouseButton1Click:Connect(activateTab)
		table.insert(self.Tabs, TabObj)

		if tabOrder == 1 then
			activateTab()
		end

		-------------------------------------------------------------
		-- HELPER PEMBUAT KONTROL DI DALAM SECTION ATAU TAB
		-------------------------------------------------------------
		local function attachControlBuilders(targetObj, parentFrame)
			local itemOrder = 1

			function targetObj:AddLabel(labelText)
				itemOrder = itemOrder + 1
				local lbl = Instance.new("TextLabel")
				lbl.Text = tostring(labelText or "")
				lbl.Font = Enum.Font.Gotham
				lbl.TextSize = 12
				lbl.TextColor3 = THEME.TextSecondary
				lbl.BackgroundTransparency = 1
				lbl.Size = UDim2.new(1, 0, 0, 20)
				lbl.TextXAlignment = Enum.TextXAlignment.Left
				lbl.LayoutOrder = itemOrder
				lbl.ZIndex = 14
				lbl.Parent = parentFrame

				local api = {}
				function api:Set(newText)
					lbl.Text = tostring(newText or "")
				end
				return api
			end

			function targetObj:AddButton(btnText, callback)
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
				lbl.Text = tostring(btnText or "Button")
				lbl.Font = Enum.Font.GothamBold
				lbl.TextSize = 13
				lbl.TextColor3 = THEME.TextPrimary
				lbl.BackgroundTransparency = 1
				lbl.Position = UDim2.new(0, 14, 0, 0)
				lbl.Size = UDim2.new(1, -50, 1, 0)
				lbl.TextXAlignment = Enum.TextXAlignment.Left
				lbl.ZIndex = 15
				lbl.Parent = btn

				local badge = Instance.new("TextLabel")
				badge.Text = ">"
				badge.Font = Enum.Font.GothamBold
				badge.TextSize = 13
				badge.TextColor3 = THEME.TextSecondary
				badge.BackgroundTransparency = 1
				badge.AnchorPoint = Vector2.new(1, 0.5)
				badge.Position = UDim2.new(1, -14, 0.5, 0)
				badge.Size = UDim2.new(0, 20, 0, 20)
				badge.ZIndex = 15
				badge.Parent = btn

				btn.MouseEnter:Connect(function()
					tween(btn, 0.16, { BackgroundColor3 = THEME.ControlHover })
				end)
				btn.MouseLeave:Connect(function()
					tween(btn, 0.16, { BackgroundColor3 = THEME.ControlBg })
				end)

				btn.MouseButton1Click:Connect(function()
					bScale.Scale = 0.97
					tween(bScale, 0.22, { Scale = 1 }, Enum.EasingStyle.Back)
					if type(callback) == "function" then
						task.spawn(callback)
					end
				end)

				return btn
			end

			function targetObj:AddToggle(toggleText, defaultState, callback)
				itemOrder = itemOrder + 1
				local state = defaultState and true or false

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
				lbl.Text = tostring(toggleText or "Toggle")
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

				local function setState(val, fire)
					state = val and true or false
					tween(track, 0.2, {
						BackgroundColor3 = state and THEME.Accent or Color3.fromRGB(26, 29, 35),
					})
					tween(knob, 0.22, {
						Position = state and UDim2.new(1, -19, 0.5, 0) or UDim2.new(0, 3, 0.5, 0),
					}, Enum.EasingStyle.Back)
					if fire and type(callback) == "function" then
						task.spawn(callback, state)
					end
				end

				row.MouseButton1Click:Connect(function()
					setState(not state, true)
				end)

				local api = {}
				function api:Set(val)
					setState(val, true)
				end
				function api:Get()
					return state
				end
				return api
			end

			function targetObj:AddSlider(sliderText, minVal, maxVal, defaultVal, callback)
				itemOrder = itemOrder + 1
				local minN = tonumber(minVal) or 0
				local maxN = tonumber(maxVal) or 100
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
				lbl.Text = tostring(sliderText or "Slider")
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

				local initPct = (maxN > minN) and ((curVal - minN) / (maxN - minN)) or 0
				local fill = Instance.new("Frame")
				fill.Size = UDim2.new(initPct, 0, 1, 0)
				fill.BackgroundColor3 = THEME.Accent
				fill.BorderSizePixel = 0
				fill.ZIndex = 16
				fill.Parent = barBg
				addCorner(fill, 3)

				local sliding = false
				local function updateFromX(inputX)
					local rel = math.clamp((inputX - barBg.AbsolutePosition.X) / math.max(barBg.AbsoluteSize.X, 1), 0, 1)
					local raw = minN + (maxN - minN) * rel
					local rounded = math.floor(raw + 0.5)
					curVal = rounded
					valLbl.Text = tostring(curVal)
					fill.Size = UDim2.new(rel, 0, 1, 0)
					if type(callback) == "function" then
						task.spawn(callback, curVal)
					end
				end

				barBg.InputBegan:Connect(function(input)
					if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
						sliding = true
						updateFromX(input.Position.X)
					end
				end)

				UserInputService.InputEnded:Connect(function(input)
					if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
						sliding = false
					end
				end)

				UserInputService.InputChanged:Connect(function(input)
					if sliding and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
						updateFromX(input.Position.X)
					end
				end)

				local api = {}
				function api:Set(v)
					curVal = math.clamp(tonumber(v) or minN, minN, maxN)
					local pct = (maxN > minN) and ((curVal - minN) / (maxN - minN)) or 0
					valLbl.Text = tostring(curVal)
					fill.Size = UDim2.new(pct, 0, 1, 0)
				end
				return api
			end

			function targetObj:AddDropdown(dropText, items, defaultItem, callback)
				itemOrder = itemOrder + 1
				local list = type(items) == "table" and items or {}
				local selected = defaultItem or list[1] or "Select"
				local open = false

				local wrap = Instance.new("Frame")
				wrap.Size = UDim2.new(1, 0, 0, 38)
				wrap.BackgroundColor3 = THEME.ControlBg
				wrap.BackgroundTransparency = 0.1
				wrap.BorderSizePixel = 0
				wrap.ClipsDescendants = true
				wrap.LayoutOrder = itemOrder
				wrap.ZIndex = 14
				wrap.Parent = parentFrame
				addCorner(wrap, 12)
				addStroke(wrap, 0.88, 1)

				local topBtn = Instance.new("TextButton")
				topBtn.Size = UDim2.new(1, 0, 0, 38)
				topBtn.BackgroundTransparency = 1
				topBtn.Text = ""
				topBtn.ZIndex = 15
				topBtn.Parent = wrap

				local lbl = Instance.new("TextLabel")
				lbl.Text = tostring(dropText or "Dropdown")
				lbl.Font = Enum.Font.GothamMedium
				lbl.TextSize = 13
				lbl.TextColor3 = THEME.TextPrimary
				lbl.BackgroundTransparency = 1
				lbl.Position = UDim2.new(0, 14, 0, 0)
				lbl.Size = UDim2.new(0.55, 0, 1, 0)
				lbl.TextXAlignment = Enum.TextXAlignment.Left
				lbl.ZIndex = 16
				lbl.Parent = topBtn

				local curLbl = Instance.new("TextLabel")
				curLbl.Text = tostring(selected) .. "  v"
				curLbl.Font = Enum.Font.GothamBold
				curLbl.TextSize = 12
				curLbl.TextColor3 = THEME.Accent
				curLbl.BackgroundTransparency = 1
				curLbl.Position = UDim2.new(0.55, 0, 0, 0)
				curLbl.Size = UDim2.new(0.45, -14, 1, 0)
				curLbl.TextXAlignment = Enum.TextXAlignment.Right
				curLbl.ZIndex = 16
				curLbl.Parent = topBtn

				local optHolder = Instance.new("Frame")
				optHolder.Position = UDim2.new(0, 8, 0, 40)
				optHolder.Size = UDim2.new(1, -16, 0, #list * 30)
				optHolder.BackgroundTransparency = 1
				optHolder.ZIndex = 15
				optHolder.Parent = wrap

				local optLayout = Instance.new("UIListLayout")
				optLayout.Padding = UDim.new(0, 4)
				optLayout.Parent = optHolder

				for _, optVal in ipairs(list) do
					local oBtn = Instance.new("TextButton")
					oBtn.Size = UDim2.new(1, 0, 0, 26)
					oBtn.BackgroundColor3 = THEME.HeaderBg
					oBtn.BorderSizePixel = 0
					oBtn.Text = tostring(optVal)
					oBtn.Font = Enum.Font.Gotham
					oBtn.TextSize = 12
					oBtn.TextColor3 = THEME.TextPrimary
					oBtn.ZIndex = 16
					oBtn.Parent = optHolder
					addCorner(oBtn, 8)

					oBtn.MouseButton1Click:Connect(function()
						selected = optVal
						curLbl.Text = tostring(selected) .. "  v"
						open = false
						tween(wrap, 0.2, { Size = UDim2.new(1, 0, 0, 38) })
						if type(callback) == "function" then
							task.spawn(callback, selected)
						end
					end)
				end

				topBtn.MouseButton1Click:Connect(function()
					open = not open
					local targetH = open and (46 + (#list * 30)) or 38
					tween(wrap, 0.22, { Size = UDim2.new(1, 0, 0, targetH) })
				end)

				local api = {}
				function api:Set(val)
					selected = val
					curLbl.Text = tostring(selected) .. "  v"
				end
				return api
			end

			function targetObj:AddKeybind(bindText, defaultKey, callback)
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
				lbl.Text = tostring(bindText or "Keybind")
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
					elseif not gp and input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode == boundKey then
						if type(callback) == "function" then
							task.spawn(callback, boundKey)
						end
					end
				end)
			end
		end

		attachControlBuilders(TabObj, pageScroll)

		-------------------------------------------------------------
		-- PENAMBAHAN SECTION DI DALAM TAB
		-------------------------------------------------------------
		function TabObj:AddSection(sectionTitle)
			self.SectionCount = self.SectionCount + 1
			local secName = tostring(sectionTitle or "Section")

			local secFrame = Instance.new("Frame")
			secFrame.Name = secName .. "_Section"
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
			headerLbl.Name = "SectionHeader"
			headerLbl.Text = secName
			headerLbl.Font = Enum.Font.GothamBold
			headerLbl.TextSize = 13
			headerLbl.TextColor3 = THEME.TextPrimary
			headerLbl.BackgroundTransparency = 1
			headerLbl.Size = UDim2.new(1, 0, 0, 18)
			headerLbl.TextXAlignment = Enum.TextXAlignment.Left
			headerLbl.LayoutOrder = 1
			headerLbl.ZIndex = 14
			headerLbl.Parent = secFrame

			local SectionObj = {
				Frame = secFrame,
			}

			attachControlBuilders(SectionObj, secFrame)
			return SectionObj
		end

		return TabObj
	end

	return WindowObj
end

return EvenesceLib