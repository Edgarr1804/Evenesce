local library = loadstring(game:HttpGet("https://raw.githubusercontent.com/Edgarr1804/Evenesce/refs/heads/main/Evenesce%20UI.lua"))()
local ui = library:CreateWindow({
	Title = "Evenesce Hub",
	SubTitle = "Universal",
})

-- Tab 1: Home (Otomatis menampilkan 4-Card Bento Dashboard)
local home = ui:AddTab("Home")
home:AddDashboard()

-- Tab 2: Fitur Game (Tinggal ubah bagian ini sesuai game yang dibuat)
local main = ui:AddTab("Main")
local section1 = main:AddSection("Section 1")
local section2 = main:AddSection("Section 2")

section1:AddToggle("Toggle", false, function(value)
	print("Toggled", value)
end)

section1:AddButton("Button", function()
	print("Clicked")
end)

section1:AddTextbox("Notification", "Default", function(value, focusLost)
	if focusLost then
		ui:Notify("Title", value)
	end
end)

section2:AddKeybind("Toggle Keybind", Enum.KeyCode.RightShift, function()
	ui:Toggle()
end)

section2:AddSlider("WalkSpeed", 16, 150, 16, function(value)
	local char = game.Players.LocalPlayer.Character
	if char and char:FindFirstChild("Humanoid") then
		char.Humanoid.WalkSpeed = value
	end
end)

section2:AddDropdown("Dropdown", { "Option 1", "Option 2", "Option 3" }, "Option 1", function(text)
	print("Selected", text)
end)

-- Tab 3: Misc (Voice Bypasser bawaan)
local misc = ui:AddTab("Misc")
local vcSection = misc:AddSection("Voice Bypasser")

vcSection:AddButton("Execute", function()
	ui:OpenVoiceBypasser()
end)

-- Pilih tab pertama saat startup
ui:SelectTab(1)
