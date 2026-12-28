local addonName, ns = ...
local Core, UI = ns.Core, ns.UI

local function Print(message)
	print("|cff33ccffAltNotes:|r " .. message)
end

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:SetScript("OnEvent", function(self, event, arg1)
	if event == "ADDON_LOADED" then
		if arg1 == addonName then
			AltNotesDB = Core.InitDB(AltNotesDB)
			ns.db = AltNotesDB
			self:UnregisterEvent("ADDON_LOADED")
		end
		return
	end

	self:UnregisterEvent("PLAYER_ENTERING_WORLD")
	ns.playerGuid = UnitGUID("player")
	local _, class = UnitClass("player")
	local char = Core.Register(ns.db, ns.playerGuid, UnitName("player"), GetRealmName(), class)

	local isInitialLogin = arg1
	if isInitialLogin and ns.db.showAtLogin and Core.HasReminder(char) then
		UI.Open()
	end
end)

SLASH_ALTNOTES1 = "/altnotes"
SlashCmdList.ALTNOTES = function(input)
	local command, rest = input:match("^%s*(%S*)%s*(.-)%s*$")
	command = command:lower()
	if command == "" then
		UI.Toggle()
	elseif command == "add" then
		if Core.AddTodo(ns.db.chars[ns.playerGuid], rest) then
			UI.Refresh()
			Print("added \"" .. rest .. "\"")
		else
			Print("usage: /altnotes add <text>")
		end
	else
		Print("/altnotes opens the window, /altnotes add <text> adds a to-do")
	end
end

function AltNotes_OnAddonCompartmentClick()
	UI.Toggle()
end
