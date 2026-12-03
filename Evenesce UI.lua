--[[
    EVENESCE LOADER
    Library URL : https://raw.githubusercontent.com/Edgarr1804/Evenesce/refs/heads/main/Evenesce%20UI.lua
    Structure   :
      - Tab Home : 4-Card Bento Dashboard (Profile, Game, This Server, Friends Online)
      - Tab Misc > Voice Bypasser > Execute : Dedicated Floating VC Bypasser UI
    Pure Lua 5.1 • No Emoji
]]

local env = (type(getgenv) == "function" and getgenv()) or _G
if env._EvenesceLoaderRunning then
	warn("[Evenesce] Loader sedang berjalan.")
	return
end
env._EvenesceLoaderRunning = true
task.delay(2, function()
	env._EvenesceLoaderRunning = nil
end)

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local MarketplaceService = game:GetService("MarketplaceService")
local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService")
local Stats = game:GetService("Stats")

local cloneref = cloneref or function(obj)
	return obj
end
local gethui = gethui

local CoreGui = cloneref(game:GetService("CoreGui"))
local VoiceChatInternal = nil
local VoiceChatService = nil
pcall(function()
	VoiceChatInternal = cloneref(game:GetService("VoiceChatInternal"))
end)
pcall(function()
	VoiceChatService = cloneref(game:GetService("VoiceChatService"))
end)

local localPlayer = Players.LocalPlayer

---------------------------------------------------------------------
-- KONFIGURASI UKURAN 4 KARTU DI TAB HOME (SESUAIKAN DI SINI)
---------------------------------------------------------------------
local HOME_CONFIG = {
	Scale = 0.78,          -- Skala keseluruhan 4 kartu agar pas di dalam frame Home
	ContainerHeight = 290, -- Tinggi area kontainer di dalam tab Home
	OffsetX = 0,           -- Geser posisi horizontal (px)
	OffsetY = 4,           -- Geser posisi vertikal (px)
	CardGap = 12,          -- Jarak antar kartu
	LeftWidth = 224,       -- Lebar kartu profil kiri
	MiddleWidth = 234,     -- Lebar kartu game tengah
	RightWidth = 256,      -- Lebar kartu kanan (This server & Friends online)
}

---------------------------------------------------------------------
-- HELPER UMUM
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

local uiParent = getSafeUiParent()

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

local function copyClipboard(str)
	pcall(function()
		if setclipboard then
			setclipboard(tostring(str))
		end
	end)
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
-- VOICE CHAT BYPASS ENGINE (DISCONNECT -> RECONNECT)
---------------------------------------------------------------------
local isMuted = false
local antiSuspendActive = false
local isBypassing = false
local onVoiceStateLabelUpdate = nil

local function setVoiceStatusText(txt)
	if onVoiceStateLabelUpdate then
		onVoiceStateLabelUpdate(txt)
	end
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
	pcall(function()
		if VoiceChatService and type(VoiceChatService.leaveVoice) == "function" then
			VoiceChatService:leaveVoice()
		end
	end)
	pcall(function()
		if VoiceChatInternal and type(VoiceChatInternal.Leave) == "function" then
			VoiceChatInternal:Leave()
		end
	end)
end

local function connectVoiceSession()
	pcall(function()
		if VoiceChatService and type(VoiceChatService.joinVoice) == "function" then
			VoiceChatService:joinVoice()
		end
	end)
end

local function executeVoiceBypass(mode, onStep)
	if isBypassing then
		return
	end
	isBypassing = true

	if mode == "V1" then
		antiSuspendActive = false
		if onStep then
			onStep("Disconnecting...")
		end
		setVoiceStatusText("Voice state: Disconnecting")
		disconnectVoiceSession()

		task.wait(0.75)

		if onStep then
			onStep("Reconnecting...")
		end
		setVoiceStatusText("Voice state: Reconnecting")
		connectVoiceSession()

		task.wait(0.45)
		applyMicMute(false)
		setVoiceStatusText("Voice state: Connected (V1)")
	else
		antiSuspendActive = true
		if onStep then
			onStep("Disconnecting...")
		end
		setVoiceStatusText("Voice state: Deep disconnect")
		disconnectVoiceSession()

		task.wait(1.15)

		if onStep then
			onStep("Reconnecting...")
		end
		setVoiceStatusText("Voice state: Rejoining session")
		connectVoiceSession()

		task.wait(0.55)
		applyMicMute(false)
		setVoiceStatusText("Voice state: Connected (V2 Guard)")
	end

	isBypassing = false
end

pcall(function()
	if VoiceChatInternal and VoiceChatInternal.StateChanged then
		VoiceChatInternal.StateChanged:Connect(function(_, newState)
			local stateName = tostring(newState)
			if string.find(stateName, "Ended") or string.find(stateName, "Leaving") then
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
			elseif string.find(stateName, "Joined") then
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

---------------------------------------------------------------------
-- UI KHUSUS VOICE BYPASSER (DIBUKA DARI MISC > VOICE BYPASSER > EXECUTE)
---------------------------------------------------------------------
local vcGui = nil
local vcCard = nil
local vcVisible = false

local function buildDrawnMicIcon(parent, zIdx)
	local cap = Instance.new("Frame")
	cap.AnchorPoint = Vector2.new(0.5, 0.5)
	cap.Position = UDim2.new(0.5, 0, 0.41, 0)
	cap.Size = UDim2.new(0, 8, 0, 12)
	cap.BackgroundColor3 = Color3.fromRGB(244, 245, 248)
	cap.BorderSizePixel = 0
	cap.ZIndex = zIdx
	cap.Parent = parent
	local cc = Instance.new("UICorner")
	cc.CornerRadius = UDim.new(1, 0)
	cc.Parent = cap

	local arc = Instance.new("Frame")
	arc.AnchorPoint = Vector2.new(0.5, 0.5)
	arc.Position = UDim2.new(0.5, 0, 0.51, 0)
	arc.Size = UDim2.new(0, 14, 0, 12)
	arc.BackgroundTransparency = 1
	arc.ZIndex = zIdx
	arc.Parent = parent
	local ac = Instance.new("UICorner")
	ac.CornerRadius = UDim.new(1, 0)
	ac.Parent = arc
	local arcSt = Instance.new("UIStroke")
	arcSt.Color = Color3.fromRGB(244, 245, 248)
	arcSt.Thickness = 1.6
	arcSt.Parent = arc

	local stem = Instance.new("Frame")
	stem.AnchorPoint = Vector2.new(0.5, 0)
	stem.Position = UDim2.new(0.5, 0, 0.72, 0)
	stem.Size = UDim2.new(0, 2, 0, 4)
	stem.BackgroundColor3 = Color3.fromRGB(244, 245, 248)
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
	local sc = Instance.new("UICorner")
	sc.CornerRadius = UDim.new(1, 0)
	sc.Parent = slash

	return function(mutedState)
		local col = mutedState and Color3.fromRGB(255, 110, 115) or Color3.fromRGB(244, 245, 248)
		tween(cap, 0.18, { BackgroundColor3 = col })
		tween(arcSt, 0.18, { Color = col })
		tween(stem, 0.18, { BackgroundColor3 = col })
		slash.Visible = mutedState
	end
end

local function openVoiceBypasserUI()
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

	local vcCollapsed = false
	local vcMode = "V1"
	vcVisible = true

	vcCard = Instance.new("CanvasGroup")
	vcCard.Name = "VCBypasserCard"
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

	local cardCorner = Instance.new("UICorner")
	cardCorner.CornerRadius = UDim.new(0, 26)
	cardCorner.Parent = vcCard

	local cardStroke = Instance.new("UIStroke")
	cardStroke.Color = Color3.fromRGB(255, 255, 255)
	cardStroke.Transparency = 0.84
	cardStroke.Thickness = 1
	cardStroke.Parent = vcCard

	local cardScale = Instance.new("UIScale")
	cardScale.Scale = 0.92
	cardScale.Parent = vcCard

	makeDraggable(vcCard, vcCard)

	local vcTitle = Instance.new("TextLabel")
	vcTitle.Text = "VC bypasser"
	vcTitle.Font = Enum.Font.GothamBold
	vcTitle.TextSize = 15
	vcTitle.TextColor3 = Color3.fromRGB(246, 247, 250)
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
	vcClose.TextColor3 = Color3.fromRGB(18, 20, 24)
	vcClose.AutoButtonColor = false
	vcClose.ZIndex = 53
	vcClose.Parent = vcCard

	local vcCloseC = Instance.new("UICorner")
	vcCloseC.CornerRadius = UDim.new(1, 0)
	vcCloseC.Parent = vcClose

	vcClose.MouseButton1Click:Connect(function()
		vcVisible = false
		tween(cardScale, 0.2, { Scale = 0.92 })
		local tw = tween(vcCard, 0.2, { GroupTransparency = 1 })
		if tw then
			tw.Completed:Connect(function()
				if not vcVisible and vcCard then
					vcCard.Visible = false
				end
			end)
		end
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

	local sbC = Instance.new("UICorner")
	sbC.CornerRadius = UDim.new(1, 0)
	sbC.Parent = segBar

	local sbSt = Instance.new("UIStroke")
	sbSt.Color = Color3.fromRGB(255, 255, 255)
	sbSt.Transparency = 0.85
	sbSt.Thickness = 1
	sbSt.Parent = segBar

	local activeSeg = Instance.new("Frame")
	activeSeg.Size = UDim2.new(0.5, -4, 1, -6)
	activeSeg.Position = UDim2.new(0, 3, 0, 3)
	activeSeg.BackgroundColor3 = Color3.fromRGB(246, 247, 250)
	activeSeg.BorderSizePixel = 0
	activeSeg.ZIndex = 53
	activeSeg.Parent = segBar

	local asC = Instance.new("UICorner")
	asC.CornerRadius = UDim.new(1, 0)
	asC.Parent = activeSeg

	local btnV1 = Instance.new("TextButton")
	btnV1.Size = UDim2.new(0.5, 0, 1, 0)
	btnV1.BackgroundTransparency = 1
	btnV1.Text = "Bypass V1"
	btnV1.Font = Enum.Font.GothamBold
	btnV1.TextSize = 12
	btnV1.TextColor3 = Color3.fromRGB(16, 18, 22)
	btnV1.ZIndex = 54
	btnV1.Parent = segBar

	local btnV2 = Instance.new("TextButton")
	btnV2.Size = UDim2.new(0.5, 0, 1, 0)
	btnV2.Position = UDim2.new(0.5, 0, 0, 0)
	btnV2.BackgroundTransparency = 1
	btnV2.Text = "Bypass V2"
	btnV2.Font = Enum.Font.GothamBold
	btnV2.TextSize = 12
	btnV2.TextColor3 = Color3.fromRGB(235, 236, 242)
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
	bypassBtn.TextColor3 = Color3.fromRGB(242, 244, 248)
	bypassBtn.AutoButtonColor = false
	bypassBtn.ZIndex = 53
	bypassBtn.Parent = vcBody

	local byScale = Instance.new("UIScale")
	byScale.Scale = 1
	byScale.Parent = bypassBtn

	local byC = Instance.new("UICorner")
	byC.CornerRadius = UDim.new(1, 0)
	byC.Parent = bypassBtn

	local bySt = Instance.new("UIStroke")
	bySt.Color = Color3.fromRGB(255, 255, 255)
	bySt.Transparency = 0.85
	bySt.Thickness = 1
	bySt.Parent = bypassBtn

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

	local micScale = Instance.new("UIScale")
	micScale.Scale = 1
	micScale.Parent = micBtn

	local micC = Instance.new("UICorner")
	micC.CornerRadius = UDim.new(1, 0)
	micC.Parent = micBtn

	local micSt = Instance.new("UIStroke")
	micSt.Color = Color3.fromRGB(255, 255, 255)
	micSt.Transparency = 0.84
	micSt.Thickness = 1
	micSt.Parent = micBtn

	local setDrawnMicMuted = buildDrawnMicIcon(micBtn, 55)

	local vcNote = Instance.new("TextLabel")
	vcNote.Text = "Not supported on Xeno or Solara"
	vcNote.Font = Enum.Font.Gotham
	vcNote.TextSize = 10
	vcNote.TextColor3 = Color3.fromRGB(185, 188, 196)
	vcNote.BackgroundTransparency = 1
	vcNote.Position = UDim2.new(0, 22, 0, 106)
	vcNote.Size = UDim2.new(1, -44, 0, 16)
	vcNote.TextXAlignment = Enum.TextXAlignment.Left
	vcNote.ZIndex = 53
	vcNote.Parent = vcBody

	onVoiceStateLabelUpdate = function(txt)
		if vcNote and vcNote.Parent then
			vcNote.Text = txt
		end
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
		tween(btnV1, 0.2, { TextColor3 = Color3.fromRGB(16, 18, 22) })
		tween(btnV2, 0.2, { TextColor3 = Color3.fromRGB(235, 236, 242) })
	end)

	btnV2.MouseButton1Click:Connect(function()
		vcMode = "V2"
		tween(activeSeg, 0.28, { Position = UDim2.new(0.5, 1, 0, 3) }, Enum.EasingStyle.Back)
		tween(btnV1, 0.2, { TextColor3 = Color3.fromRGB(235, 236, 242) })
		tween(btnV2, 0.2, { TextColor3 = Color3.fromRGB(16, 18, 22) })
	end)

	bypassBtn.MouseButton1Click:Connect(function()
		if isBypassing then
			return
		end
		byScale.Scale = 0.94
		tween(byScale, 0.26, { Scale = 1.0 }, Enum.EasingStyle.Back)

		tween(bypassBtn, 0.2, {
			BackgroundColor3 = Color3.fromRGB(58, 42, 24),
			BackgroundTransparency = 0.2,
			TextColor3 = Color3.fromRGB(245, 175, 75),
		})
		tween(bySt, 0.2, { Color = Color3.fromRGB(245, 175, 75), Transparency = 0.65 })

		task.spawn(function()
			executeVoiceBypass(vcMode, function(stepLabel)
				bypassBtn.Text = stepLabel
			end)
			syncMicVisuals()
			bypassBtn.Text = "Bypassed"
			tween(bypassBtn, 0.28, {
				BackgroundColor3 = Color3.fromRGB(22, 48, 39),
				BackgroundTransparency = 0.14,
				TextColor3 = Color3.fromRGB(48, 235, 188),
			})
			tween(bySt, 0.28, { Color = Color3.fromRGB(48, 235, 188), Transparency = 0.72 })
		end)
	end)

	micBtn.MouseButton1Click:Connect(function()
		micScale.Scale = 0.88
		tween(micScale, 0.26, { Scale = 1.0 }, Enum.EasingStyle.Back)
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
			task.delay(0.08, function()
				if not vcCollapsed then
					tween(vcBody, 0.22, { GroupTransparency = 0 })
				end
			end)
		end
	end)

	tween(cardScale, 0.32, { Scale = 1.0 }, Enum.EasingStyle.Back)
	tween(vcCard, 0.25, { GroupTransparency = 0 })
end

---------------------------------------------------------------------
-- LOAD EVENESCE UI LIBRARY DARI REPO Edgarr1804/Evenesce
---------------------------------------------------------------------
local LIB_URL = "https://raw.githubusercontent.com/Edgarr1804/Evenesce/refs/heads/main/Evenesce%20UI.lua"
local okHttp, rawLib = pcall(function()
	return game:HttpGet(LIB_URL)
end)

if not okHttp or type(rawLib) ~= "string" or #rawLib < 20 then
	warn("[Evenesce] Gagal mengunduh Evenesce UI.lua dari GitHub:", tostring(rawLib))
	return
end

local compiledLib, compileErr = loadstring(rawLib, "@EvenesceUI")
if not compiledLib then
	warn("[Evenesce] Syntax error pada Evenesce UI.lua:", tostring(compileErr))
	return
end

local okExec, EvenesceLib = pcall(compiledLib)
if not okExec or type(EvenesceLib) ~= "table" then
	warn("[Evenesce] Evenesce UI.lua gagal dijalankan atau tidak mengembalikan table:", tostring(EvenesceLib))
	return
end

local Window = EvenesceLib:CreateWindow({
	Title = "Evenesce Hub",
	SubTitle = "Universal",
})

local HomeTab = Window:AddTab("Home")
local homeContainer = HomeTab.Container

---------------------------------------------------------------------
-- 4-CARD BENTO DASHBOARD KHUSUS DI HALAMAN UTAMA (TAB HOME)
---------------------------------------------------------------------
if homeContainer then
	local totalW = HOME_CONFIG.LeftWidth + HOME_CONFIG.CardGap + HOME_CONFIG.MiddleWidth + HOME_CONFIG.CardGap + HOME_CONFIG.RightWidth
	local fullH = 360

	local homeHolder = Instance.new("Frame")
	homeHolder.Name = "HomeBentoDashboard"
	homeHolder.Size = UDim2.new(1, 0, 0, HOME_CONFIG.ContainerHeight)
	homeHolder.BackgroundTransparency = 1
	homeHolder.BorderSizePixel = 0
	homeHolder.LayoutOrder = 1
	homeHolder.Parent = homeContainer

	local bentoBoard = Instance.new("Frame")
	bentoBoard.Name = "BentoBoard"
	bentoBoard.AnchorPoint = Vector2.new(0.5, 0)
	bentoBoard.Position = UDim2.new(0.5, HOME_CONFIG.OffsetX, 0, HOME_CONFIG.OffsetY)
	bentoBoard.Size = UDim2.new(0, totalW, 0, fullH)
	bentoBoard.BackgroundTransparency = 1
	bentoBoard.Parent = homeHolder

	local boardScale = Instance.new("UIScale")
	boardScale.Scale = HOME_CONFIG.Scale
	boardScale.Parent = bentoBoard

	local function makeBentoCard(pos, size)
		local f = Instance.new("Frame")
		f.Position = pos
		f.Size = size
		f.BackgroundColor3 = Color3.fromRGB(34, 38, 43)
		f.BackgroundTransparency = 0.08
		f.BorderSizePixel = 0
		f.ClipsDescendants = true
		f.Parent = bentoBoard

		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, 26)
		c.Parent = f

		local st = Instance.new("UIStroke")
		st.Color = Color3.fromRGB(255, 255, 255)
		st.Transparency = 0.88
		st.Thickness = 1
		st.Parent = f

		return f
	end

	local function makeBentoPill(parent, pos, size, text)
		local b = Instance.new("TextButton")
		b.Position = pos
		b.Size = size
		b.BackgroundColor3 = Color3.fromRGB(54, 59, 66)
		b.BackgroundTransparency = 0.15
		b.BorderSizePixel = 0
		b.Text = text
		b.Font = Enum.Font.GothamBold
		b.TextSize = 12
		b.TextColor3 = Color3.fromRGB(244, 245, 248)
		b.AutoButtonColor = false
		b.ZIndex = 5
		b.Parent = parent

		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(1, 0)
		c.Parent = b

		return b
	end

	-- 1. KARTU PROFIL (KIRI)
	local profCard = makeBentoCard(UDim2.new(0, 0, 0, 0), UDim2.new(0, HOME_CONFIG.LeftWidth, 1, 0))

	local pAvWrap = Instance.new("Frame")
	pAvWrap.Size = UDim2.new(0, 82, 0, 82)
	pAvWrap.Position = UDim2.new(0, 22, 0, 52)
	pAvWrap.BackgroundColor3 = Color3.fromRGB(24, 27, 32)
	pAvWrap.BorderSizePixel = 0
	pAvWrap.Parent = profCard

	local pAvC = Instance.new("UICorner")
	pAvC.CornerRadius = UDim.new(1, 0)
	pAvC.Parent = pAvWrap

	local pAvImg = Instance.new("ImageLabel")
	pAvImg.Size = UDim2.new(1, 0, 1, 0)
	pAvImg.BackgroundTransparency = 1
	pAvImg.Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(localPlayer.UserId) .. "&w=150&h=150"
	pAvImg.Parent = pAvWrap

	local pAvImgC = Instance.new("UICorner")
	pAvImgC.CornerRadius = UDim.new(1, 0)
	pAvImgC.Parent = pAvImg

	local pNameRow = Instance.new("Frame")
	pNameRow.Size = UDim2.new(1, -44, 0, 24)
	pNameRow.Position = UDim2.new(0, 22, 0, 148)
	pNameRow.BackgroundTransparency = 1
	pNameRow.Parent = profCard

	local pNameLayout = Instance.new("UIListLayout")
	pNameLayout.FillDirection = Enum.FillDirection.Horizontal
	pNameLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	pNameLayout.Padding = UDim.new(0, 6)
	pNameLayout.SortOrder = Enum.SortOrder.LayoutOrder
	pNameLayout.Parent = pNameRow

	local badge = Instance.new("Frame")
	badge.Size = UDim2.new(0, 16, 0, 16)
	badge.BackgroundColor3 = Color3.fromRGB(24, 119, 242)
	badge.BorderSizePixel = 0
	badge.LayoutOrder = 1
	badge.Parent = pNameRow

	local badgeC = Instance.new("UICorner")
	badgeC.CornerRadius = UDim.new(0, 4)
	badgeC.Parent = badge

	local badgeDot = Instance.new("Frame")
	badgeDot.AnchorPoint = Vector2.new(0.5, 0.5)
	badgeDot.Position = UDim2.new(0.5, 0, 0.5, 0)
	badgeDot.Size = UDim2.new(0, 6, 0, 6)
	badgeDot.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	badgeDot.BorderSizePixel = 0
	badgeDot.Parent = badge

	local badgeDotC = Instance.new("UICorner")
	badgeDotC.CornerRadius = UDim.new(1, 0)
	badgeDotC.Parent = badgeDot

	local pDispLbl = Instance.new("TextLabel")
	pDispLbl.Text = localPlayer.DisplayName
	pDispLbl.Font = Enum.Font.GothamBold
	pDispLbl.TextSize = 18
	pDispLbl.TextColor3 = Color3.fromRGB(246, 247, 250)
	pDispLbl.BackgroundTransparency = 1
	pDispLbl.Size = UDim2.new(0, 0, 1, 0)
	pDispLbl.AutomaticSize = Enum.AutomaticSize.X
	pDispLbl.LayoutOrder = 2
	pDispLbl.Parent = pNameRow

	local pUserLbl = Instance.new("TextLabel")
	pUserLbl.Text = "@" .. localPlayer.Name
	pUserLbl.Font = Enum.Font.Gotham
	pUserLbl.TextSize = 12
	pUserLbl.TextColor3 = Color3.fromRGB(165, 168, 178)
	pUserLbl.BackgroundTransparency = 1
	pUserLbl.Position = UDim2.new(0, 22, 0, 174)
	pUserLbl.Size = UDim2.new(1, -44, 0, 16)
	pUserLbl.TextXAlignment = Enum.TextXAlignment.Left
	pUserLbl.Parent = profCard

	local function addProfStat(xScale, initVal, subText)
		local v = Instance.new("TextLabel")
		v.Text = initVal
		v.Font = Enum.Font.GothamBold
		v.TextSize = 15
		v.TextColor3 = Color3.fromRGB(246, 247, 250)
		v.BackgroundTransparency = 1
		v.Position = UDim2.new(xScale, 22, 0, 218)
		v.Size = UDim2.new(0.3, 0, 0, 20)
		v.TextXAlignment = Enum.TextXAlignment.Left
		v.Parent = profCard

		local s = Instance.new("TextLabel")
		s.Text = subText
		s.Font = Enum.Font.Gotham
		s.TextSize = 11
		s.TextColor3 = Color3.fromRGB(160, 164, 174)
		s.BackgroundTransparency = 1
		s.Position = UDim2.new(xScale, 22, 0, 239)
		s.Size = UDim2.new(0.3, 0, 0, 16)
		s.TextXAlignment = Enum.TextXAlignment.Left
		s.Parent = profCard
		return v
	end

	local accYears = math.floor(localPlayer.AccountAge / 365.25)
	local pFriendsVal = addProfStat(0.00, "...", "Friends")
	addProfStat(0.31, tostring(accYears) .. "y", "Account")
	local pOnlineVal = addProfStat(0.62, "...", "Online")

	local pDiv = Instance.new("Frame")
	pDiv.Size = UDim2.new(1, -44, 0, 1)
	pDiv.Position = UDim2.new(0, 22, 0, 278)
	pDiv.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	pDiv.BackgroundTransparency = 0.90
	pDiv.BorderSizePixel = 0
	pDiv.Parent = profCard

	local joinTs = os.time() - (localPlayer.AccountAge * 86400)
	local pJoinLbl = Instance.new("TextLabel")
	pJoinLbl.Text = os.date("Joined Roblox in %B %Y", joinTs)
	pJoinLbl.Font = Enum.Font.Gotham
	pJoinLbl.TextSize = 11
	pJoinLbl.TextColor3 = Color3.fromRGB(185, 188, 196)
	pJoinLbl.BackgroundTransparency = 1
	pJoinLbl.Position = UDim2.new(0, 22, 0, 292)
	pJoinLbl.Size = UDim2.new(1, -44, 0, 16)
	pJoinLbl.TextXAlignment = Enum.TextXAlignment.Left
	pJoinLbl.Parent = profCard

	local pAgeLbl = Instance.new("TextLabel")
	pAgeLbl.Text = "Account " .. tostring(accYears) .. " years old"
	pAgeLbl.Font = Enum.Font.Gotham
	pAgeLbl.TextSize = 11
	pAgeLbl.TextColor3 = Color3.fromRGB(165, 168, 178)
	pAgeLbl.BackgroundTransparency = 1
	pAgeLbl.Position = UDim2.new(0, 22, 0, 312)
	pAgeLbl.Size = UDim2.new(1, -44, 0, 16)
	pAgeLbl.TextXAlignment = Enum.TextXAlignment.Left
	pAgeLbl.Parent = profCard

	-- 2. KARTU GAME (TENGAH)
	local midX = HOME_CONFIG.LeftWidth + HOME_CONFIG.CardGap
	local gameCard = makeBentoCard(UDim2.new(0, midX, 0, 0), UDim2.new(0, HOME_CONFIG.MiddleWidth, 1, 0))

	local bannerImg = Instance.new("ImageLabel")
	bannerImg.Size = UDim2.new(1, 0, 0, 175)
	bannerImg.BackgroundColor3 = Color3.fromRGB(24, 26, 32)
	bannerImg.BorderSizePixel = 0
	bannerImg.ScaleType = Enum.ScaleType.Crop
	bannerImg.Image = "rbxthumb://type=GameThumbnail&id=" .. tostring(game.PlaceId) .. "&w=768&h=432"
	bannerImg.Parent = gameCard

	local bannerFade = Instance.new("Frame")
	bannerFade.Size = UDim2.new(1, 0, 0, 110)
	bannerFade.Position = UDim2.new(0, 0, 0, 68)
	bannerFade.BackgroundColor3 = Color3.fromRGB(34, 38, 43)
	bannerFade.BorderSizePixel = 0
	bannerFade.ZIndex = 2
	bannerFade.Parent = gameCard

	local bFadeGrad = Instance.new("UIGradient")
	bFadeGrad.Rotation = 90
	bFadeGrad.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0.0, 1.0),
		NumberSequenceKeypoint.new(0.65, 0.25),
		NumberSequenceKeypoint.new(1.0, 0.0),
	})
	bFadeGrad.Parent = bannerFade

	local gIcon = Instance.new("ImageLabel")
	gIcon.Size = UDim2.new(0, 52, 0, 52)
	gIcon.Position = UDim2.new(0, 18, 0, 108)
	gIcon.BackgroundColor3 = Color3.fromRGB(24, 27, 32)
	gIcon.BorderSizePixel = 0
	gIcon.Image = "rbxthumb://type=GameIcon&id=" .. tostring(game.PlaceId) .. "&w=150&h=150"
	gIcon.ZIndex = 3
	gIcon.Parent = gameCard

	local gIconC = Instance.new("UICorner")
	gIconC.CornerRadius = UDim.new(0, 14)
	gIconC.Parent = gIcon

	local gTitleLbl = Instance.new("TextLabel")
	gTitleLbl.Text = "Loading game..."
	gTitleLbl.Font = Enum.Font.GothamBold
	gTitleLbl.TextSize = 15
	gTitleLbl.TextColor3 = Color3.fromRGB(246, 247, 250)
	gTitleLbl.BackgroundTransparency = 1
	gTitleLbl.Position = UDim2.new(0, 18, 0, 174)
	gTitleLbl.Size = UDim2.new(1, -36, 0, 20)
	gTitleLbl.TextXAlignment = Enum.TextXAlignment.Left
	gTitleLbl.TextTruncate = Enum.TextTruncate.AtEnd
	gTitleLbl.ZIndex = 3
	gTitleLbl.Parent = gameCard

	local gCreatorLbl = Instance.new("TextLabel")
	gCreatorLbl.Text = "By Creator"
	gCreatorLbl.Font = Enum.Font.Gotham
	gCreatorLbl.TextSize = 12
	gCreatorLbl.TextColor3 = Color3.fromRGB(165, 168, 178)
	gCreatorLbl.BackgroundTransparency = 1
	gCreatorLbl.Position = UDim2.new(0, 18, 0, 196)
	gCreatorLbl.Size = UDim2.new(1, -36, 0, 16)
	gCreatorLbl.TextXAlignment = Enum.TextXAlignment.Left
	gCreatorLbl.ZIndex = 3
	gCreatorLbl.Parent = gameCard

	local gPlaceLbl = Instance.new("TextLabel")
	gPlaceLbl.Text = "Place " .. tostring(game.PlaceId)
	gPlaceLbl.Font = Enum.Font.Gotham
	gPlaceLbl.TextSize = 11
	gPlaceLbl.TextColor3 = Color3.fromRGB(145, 148, 158)
	gPlaceLbl.BackgroundTransparency = 1
	gPlaceLbl.Position = UDim2.new(0, 18, 0, 228)
	gPlaceLbl.Size = UDim2.new(1, -36, 0, 16)
	gPlaceLbl.TextXAlignment = Enum.TextXAlignment.Left
	gPlaceLbl.ZIndex = 3
	gPlaceLbl.Parent = gameCard

	local copyLinkBtn = makeBentoPill(gameCard, UDim2.new(0, 16, 1, -54), UDim2.new(0.5, -20, 0, 38), "Copy link")
	local copyJobBtn = makeBentoPill(gameCard, UDim2.new(0.5, 4, 1, -54), UDim2.new(0.5, -20, 0, 38), "Job ID")

	copyLinkBtn.MouseButton1Click:Connect(function()
		copyClipboard("https://www.roblox.com/games/" .. tostring(game.PlaceId))
		copyLinkBtn.Text = "Copied"
		task.delay(1.5, function()
			if copyLinkBtn and copyLinkBtn.Parent then
				copyLinkBtn.Text = "Copy link"
			end
		end)
	end)

	copyJobBtn.MouseButton1Click:Connect(function()
		copyClipboard(game.JobId)
		copyJobBtn.Text = "Copied"
		task.delay(1.5, function()
			if copyJobBtn and copyJobBtn.Parent then
				copyJobBtn.Text = "Job ID"
			end
		end)
	end)

	-- 3. KARTU THIS SERVER (KANAN ATAS)
	local rightX = midX + HOME_CONFIG.MiddleWidth + HOME_CONFIG.CardGap
	local srvCard = makeBentoCard(UDim2.new(0, rightX, 0, 0), UDim2.new(0, HOME_CONFIG.RightWidth, 0, 174))

	local srvTitle = Instance.new("TextLabel")
	srvTitle.Text = "This server"
	srvTitle.Font = Enum.Font.GothamBold
	srvTitle.TextSize = 14
	srvTitle.TextColor3 = Color3.fromRGB(246, 247, 250)
	srvTitle.BackgroundTransparency = 1
	srvTitle.Position = UDim2.new(0, 20, 0, 18)
	srvTitle.Size = UDim2.new(1, -40, 0, 20)
	srvTitle.TextXAlignment = Enum.TextXAlignment.Left
	srvTitle.Parent = srvCard

	local function addSrvCol(xScale, initVal, subText)
		local v = Instance.new("TextLabel")
		v.Text = initVal
		v.Font = Enum.Font.GothamBold
		v.TextSize = 16
		v.TextColor3 = Color3.fromRGB(246, 247, 250)
		v.BackgroundTransparency = 1
		v.Position = UDim2.new(xScale, 20, 0, 52)
		v.Size = UDim2.new(0.3, 0, 0, 22)
		v.TextXAlignment = Enum.TextXAlignment.Left
		v.Parent = srvCard

		local s = Instance.new("TextLabel")
		s.Text = subText
		s.Font = Enum.Font.Gotham
		s.TextSize = 11
		s.TextColor3 = Color3.fromRGB(160, 164, 174)
		s.BackgroundTransparency = 1
		s.Position = UDim2.new(xScale, 20, 0, 75)
		s.Size = UDim2.new(0.3, 0, 0, 16)
		s.TextXAlignment = Enum.TextXAlignment.Left
		s.Parent = srvCard
		return v
	end

	local srvPlrsVal = addSrvCol(0.00, tostring(#Players:GetPlayers()) .. "/" .. tostring(Players.MaxPlayers), "Players")
	local srvPingVal = addSrvCol(0.32, "32ms", "Ping")
	local srvUptimeVal = addSrvCol(0.64, "1m", "Uptime")

	local rejoinBtn = makeBentoPill(srvCard, UDim2.new(0, 18, 1, -54), UDim2.new(0.5, -23, 0, 38), "Rejoin")
	local hopBtn = makeBentoPill(srvCard, UDim2.new(0.5, 5, 1, -54), UDim2.new(0.5, -23, 0, 38), "Server hop")

	rejoinBtn.MouseButton1Click:Connect(function()
		rejoinBtn.Text = "Rejoining..."
		pcall(function()
			TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, localPlayer)
		end)
	end)

	hopBtn.MouseButton1Click:Connect(function()
		hopBtn.Text = "Searching..."
		task.spawn(function()
			local url = "https://games.roblox.com/v1/games/" .. tostring(game.PlaceId) .. "/servers/Public?sortOrder=Asc&limit=100"
			local ok, raw = pcall(function()
				return game:HttpGet(url)
			end)
			if ok and raw then
				local decoded = HttpService:JSONDecode(raw)
				if decoded and decoded.data then
					local list = {}
					for _, srv in ipairs(decoded.data) do
						if srv.id ~= game.JobId and srv.playing < srv.maxPlayers then
							table.insert(list, srv.id)
						end
					end
					if #list > 0 then
						hopBtn.Text = "Hopping..."
						TeleportService:TeleportToPlaceInstance(game.PlaceId, list[math.random(1, #list)], localPlayer)
						return
					end
				end
			end
			hopBtn.Text = "No server"
			task.delay(1.8, function()
				if hopBtn and hopBtn.Parent then
					hopBtn.Text = "Server hop"
				end
			end)
		end)
	end)

	-- 4. KARTU FRIENDS ONLINE (KANAN BAWAH)
	local frCard = makeBentoCard(UDim2.new(0, rightX, 0, 184), UDim2.new(0, HOME_CONFIG.RightWidth, 1, -184))

	local frTitle = Instance.new("TextLabel")
	frTitle.Text = "Friends online"
	frTitle.Font = Enum.Font.GothamBold
	frTitle.TextSize = 14
	frTitle.TextColor3 = Color3.fromRGB(246, 247, 250)
	frTitle.BackgroundTransparency = 1
	frTitle.Position = UDim2.new(0, 20, 0, 18)
	frTitle.Size = UDim2.new(1, -60, 0, 20)
	frTitle.TextXAlignment = Enum.TextXAlignment.Left
	frTitle.Parent = frCard

	local frCountLbl = Instance.new("TextLabel")
	frCountLbl.Text = "0"
	frCountLbl.Font = Enum.Font.GothamMedium
	frCountLbl.TextSize = 13
	frCountLbl.TextColor3 = Color3.fromRGB(165, 168, 178)
	frCountLbl.BackgroundTransparency = 1
	frCountLbl.Position = UDim2.new(1, -48, 0, 18)
	frCountLbl.Size = UDim2.new(0, 28, 0, 20)
	frCountLbl.TextXAlignment = Enum.TextXAlignment.Right
	frCountLbl.Parent = frCard

	local frStack = Instance.new("Frame")
	frStack.Size = UDim2.new(1, -40, 0, 42)
	frStack.Position = UDim2.new(0, 20, 0, 52)
	frStack.BackgroundTransparency = 1
	frStack.Parent = frCard

	local frNoteLbl = Instance.new("TextLabel")
	frNoteLbl.Text = "None of them are in this game"
	frNoteLbl.Font = Enum.Font.Gotham
	frNoteLbl.TextSize = 12
	frNoteLbl.TextColor3 = Color3.fromRGB(165, 168, 178)
	frNoteLbl.BackgroundTransparency = 1
	frNoteLbl.Position = UDim2.new(0, 20, 0, 114)
	frNoteLbl.Size = UDim2.new(1, -40, 0, 18)
	frNoteLbl.TextXAlignment = Enum.TextXAlignment.Left
	frNoteLbl.Parent = frCard

	task.spawn(function()
		local okInfo, info = pcall(function()
			return MarketplaceService:GetProductInfo(game.PlaceId)
		end)
		if okInfo and info then
			gTitleLbl.Text = tostring(info.Name)
			if info.Creator and info.Creator.Name then
				gCreatorLbl.Text = "By " .. tostring(info.Creator.Name)
			end
		end

		local okFr, pages = pcall(function()
			return Players:GetFriendsAsync(localPlayer.UserId)
		end)
		if okFr and pages then
			local total = 0
			while true do
				total = total + #pages:GetCurrentPage()
				if pages.IsFinished then
					break
				end
				pages:AdvanceToNextPageAsync()
			end
			pFriendsVal.Text = tostring(total)
		end

		local okOn, onList = pcall(function()
			return localPlayer:GetFriendsOnline(200)
		end)
		if okOn and onList then
			pOnlineVal.Text = tostring(#onList)
			frCountLbl.Text = tostring(#onList)

			local maxAv = math.min(#onList, 6)
			local sameGame = {}
			for i = 1, maxAv do
				local f = onList[i]
				local af = Instance.new("Frame")
				af.Size = UDim2.new(0, 38, 0, 38)
				af.Position = UDim2.new(0, (i - 1) * 28, 0, 2)
				af.BackgroundColor3 = Color3.fromRGB(24, 26, 32)
				af.BorderSizePixel = 0
				af.ZIndex = 2 + i
				af.Parent = frStack

				local afc2 = Instance.new("UICorner")
				afc2.CornerRadius = UDim.new(1, 0)
				afc2.Parent = af

				local img = Instance.new("ImageLabel")
				img.Size = UDim2.new(1, 0, 1, 0)
				img.BackgroundTransparency = 1
				img.Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(f.VisitorId) .. "&w=150&h=150"
				img.ZIndex = 3 + i
				img.Parent = af

				local imgc = Instance.new("UICorner")
				imgc.CornerRadius = UDim.new(1, 0)
				imgc.Parent = img
			end

			for _, f in ipairs(onList) do
				if f.PlaceId == game.PlaceId then
					table.insert(sameGame, f.DisplayName or f.UserName)
				end
			end

			if #onList > 6 then
				local ex = Instance.new("TextLabel")
				ex.Text = "+" .. tostring(#onList - 6)
				ex.Font = Enum.Font.GothamBold
				ex.TextSize = 12
				ex.TextColor3 = Color3.fromRGB(185, 188, 196)
				ex.BackgroundTransparency = 1
				ex.Position = UDim2.new(0, (6 * 28) + 16, 0, 0)
				ex.Size = UDim2.new(0, 36, 1, 0)
				ex.TextXAlignment = Enum.TextXAlignment.Left
				ex.ZIndex = 12
				ex.Parent = frStack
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
			local okPing, ping = pcall(function()
				return Stats.Network.ServerStatsItem["Data Ping"]:GetValue()
			end)
			if okPing then
				srvPingVal.Text = tostring(math.floor(ping + 0.5)) .. "ms"
			end

			local sec = math.floor(workspace.DistributedGameTime)
			if sec < 60 then
				srvUptimeVal.Text = tostring(sec) .. "s"
			elseif sec < 3600 then
				srvUptimeVal.Text = tostring(math.floor(sec / 60)) .. "m"
			else
				srvUptimeVal.Text = tostring(math.floor(sec / 3600)) .. "h"
			end

			task.wait(0.5)
		end
	end)
end

---------------------------------------------------------------------
-- TAB MISC > VOICE BYPASSER > TOMBOL EXECUTE
---------------------------------------------------------------------
local MiscTab = Window:AddTab("Misc")
local VoiceSection = MiscTab:AddSection("Voice Bypasser")

VoiceSection:AddButton("Execute", function()
	openVoiceBypasserUI()
end)
