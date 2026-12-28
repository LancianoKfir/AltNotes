-- Loads the addon against a fake WoW API and clicks through it. Run from the repo root:
--   lua5.1 tests/run.lua
-- This does not replace trying it in game: layout and templates are not simulated.

local passed = 0
local function check(name, condition)
	if not condition then
		error("FAILED: " .. name, 2)
	end
	passed = passed + 1
end

-- Fake widgets ---------------------------------------------------------------

usedMethods = {} -- "Type:Method", also read by external API checks
local widgetMethods = {}
local function stub(kind, name)
	return function(self)
		usedMethods[kind .. ":" .. name] = true
	end
end

local function newWidget(kind)
	local widget = { kind = kind, scripts = {}, shown = true, text = "" }
	return setmetatable(widget, {
		__index = function(_, key)
			if not key:match("^[A-Z]") then
				return nil
			end
			usedMethods[kind .. ":" .. key] = true
			return widgetMethods[key] or stub(kind, key)
		end,
	})
end

function widgetMethods:SetScript(name, handler) self.scripts[name] = handler end
function widgetMethods:Show() self.shown = true end
function widgetMethods:Hide() self.shown = false end
function widgetMethods:SetShown(shown) self.shown = shown and true or false end
function widgetMethods:IsShown() return self.shown end
function widgetMethods:SetText(text) self.text = text end
function widgetMethods:GetText() return self.text end
function widgetMethods:SetChecked(checked) self.checked = checked end
function widgetMethods:GetChecked() return self.checked end
function widgetMethods:GetStringHeight() return 12 end
function widgetMethods:GetHeight() return 100 end
function widgetMethods:GetVerticalScroll() return self.scroll or 0 end
function widgetMethods:SetVerticalScroll(value) self.scroll = value end
function widgetMethods:GetPoint() return "CENTER", nil, "CENTER", 10, 20 end
function widgetMethods:CreateTexture() return newWidget("Texture") end
function widgetMethods:CreateFontString() return newWidget("FontString") end

-- Fake globals ---------------------------------------------------------------

local created, output = {}, {}
function CreateFrame(kind, name, parent, template)
	local widget = newWidget(kind)
	widget.template, widget.parent = template, parent
	table.insert(created, widget)
	if name then
		_G[name] = widget
	end
	return widget
end
UIParent, GameTooltip = newWidget("Frame"), newWidget("GameTooltip")
RAID_CLASS_COLORS = { MAGE = { r = 0, g = 1, b = 1 } }
NORMAL_FONT_COLOR = { r = 1, g = 1, b = 0 }
UISpecialFrames, StaticPopupDialogs, SlashCmdList = {}, {}, {}
YES, NO, ADD, tinsert = "Yes", "No", "Add", table.insert
function UnitGUID() return "Player-1" end
function UnitName() return "Jaina" end
function UnitClass() return "Mage", "MAGE" end
function GetRealmName() return "Proudmoore" end
function StaticPopup_Show(which, _, _, data) StaticPopupDialogs[which].OnAccept(nil, data) end
local realPrint = print
function print(message) table.insert(output, message) end

-- Load like the game does, in .toc order -------------------------------------

local ns = {}
for line in io.lines("AltNotes.toc") do
	local file = line:match("^(%w+%.lua)%s*$")
	if file then
		assert(loadfile(file))("AltNotes", ns)
	end
end
local Core, events = ns.Core, created[1]
local function fire(...) events.scripts.OnEvent(events, ...) end

-- Core -----------------------------------------------------------------------

local char = { note = "", todos = {} }
check("blank to-do rejected", not Core.AddTodo(char, "   "))
check("to-do trimmed", Core.AddTodo(char, "  farm  ") and char.todos[1].text == "farm")
check("open to-do is a reminder", Core.HasReminder(char))
Core.ToggleTodo(char, 1)
check("finished to-do is not", Core.CountOpen(char) == 0 and not Core.HasReminder(char))
char.note = " \n "
check("blank note is not a reminder", not Core.HasReminder(char))
Core.RemoveTodo(char, 5)
Core.RemoveTodo(char, 1)
check("to-do removed", #char.todos == 0)
check("saved setting kept", Core.InitDB({ showAtLogin = false }).showAtLogin == false)

-- First login ----------------------------------------------------------------

fire("ADDON_LOADED", "SomethingElse")
check("ignores other addons", ns.db == nil)
fire("ADDON_LOADED", "AltNotes")
fire("PLAYER_ENTERING_WORLD", true)
check("character registered", AltNotesDB.chars["Player-1"].name == "Jaina")
check("stays closed with nothing to show", AltNotesFrame == nil)

SlashCmdList.ALTNOTES("ADD  Do the weekly quest ")
check("slash add", AltNotesDB.chars["Player-1"].todos[1].text == "Do the weekly quest")
SlashCmdList.ALTNOTES("add")
check("slash add usage", output[#output]:find("usage"))

-- Window ---------------------------------------------------------------------

Core.Register(AltNotesDB, "Player-3", "Thrall", "Durotan", "SHAMAN") -- class without a color
Core.Register(AltNotesDB, "Player-2", "Anduin", "Stormrage", "MAGE")
AltNotesDB.chars["Player-2"].note = "In the bank"
local order = table.concat(Core.SortedGuids(AltNotesDB, "Player-1"), " ")
check("current first, then by name", order == "Player-1 Player-2 Player-3")

SlashCmdList.ALTNOTES("")
local frame = AltNotesFrame
check("window opens", frame:IsShown())

local note = frame.note
note:SetText("Buy flasks")
note.scripts.OnTextChanged(note, true)
check("typing saves the note", AltNotesDB.chars["Player-1"].note == "Buy flasks")
note.scripts.OnCursorChanged(note, 0, -300, 1, 14)
check("scrolls to cursor", frame.noteScroll.scroll == 214)

local function findButton(guid)
	for _, widget in ipairs(created) do
		if widget.guid == guid then
			return widget
		end
	end
end
local anduin = findButton("Player-2")
anduin.scripts.OnEnter(anduin)
anduin.scripts.OnLeave(anduin)
anduin.scripts.OnClick(anduin)
check("switching shows the other note", note:GetText() == "In the bank" and frame.forget:IsShown())
note.scripts.OnTextChanged(note, false)
check("switching keeps the first note", AltNotesDB.chars["Player-1"].note == "Buy flasks")

frame.forget.scripts.OnClick(frame.forget)
check("forget removes the character", AltNotesDB.chars["Player-2"] == nil)
check("forget returns to current", note:GetText() == "Buy flasks" and not frame.forget:IsShown())

local row
for _, widget in ipairs(created) do
	if widget.check then
		row = widget
	end
end
row.check.scripts.OnClick(row.check)
check("ticking a to-do", AltNotesDB.chars["Player-1"].todos[1].done)
row.remove.scripts.OnClick(row.remove)
check("removing a to-do", #AltNotesDB.chars["Player-1"].todos == 0 and not row:IsShown())

frame.loginCheck:SetChecked(false)
frame.loginCheck.scripts.OnClick(frame.loginCheck)
check("login setting saved", AltNotesDB.showAtLogin == false)
frame.scripts.OnDragStop(frame)
check("position saved", AltNotesDB.position.x == 10)

AltNotes_OnAddonCompartmentClick()
check("toggle closes", not frame:IsShown())

-- Next login -----------------------------------------------------------------

fire("PLAYER_ENTERING_WORLD", true)
check("setting off keeps it closed", not frame:IsShown())
AltNotesDB.showAtLogin = true
fire("PLAYER_ENTERING_WORLD", false)
check("no popup on reload or zoning", not frame:IsShown())
fire("PLAYER_ENTERING_WORLD", true)
check("reminder shown at login", frame:IsShown())

print = realPrint
print(passed .. " checks passed")
