local _, ns = ...
local Core = ns.Core

local UI = {}
ns.UI = UI

local LIST_WIDTH = 150
local CONTENT_WIDTH = 330
local ROW_HEIGHT = 22

local frame, selectedGuid
local charButtons, todoRows = {}, {}

local function SelectedChar()
	return ns.db.chars[selectedGuid]
end

local function ClassColor(char)
	return RAID_CLASS_COLORS[char.class] or NORMAL_FONT_COLOR
end

local function CreateScrollArea(parent, name, width, height)
	local scroll = CreateFrame("ScrollFrame", name, parent, "UIPanelScrollFrameTemplate")
	scroll:SetSize(width, height)
	return scroll
end

local function CreateCharButton(index)
	local button = CreateFrame("Button", nil, frame.charList)
	button:SetSize(LIST_WIDTH, ROW_HEIGHT)
	button:SetPoint("TOPLEFT", 0, -(index - 1) * ROW_HEIGHT)
	button:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")

	button.selected = button:CreateTexture(nil, "BACKGROUND")
	button.selected:SetAllPoints()
	button.selected:SetColorTexture(1, 1, 1, 0.15)

	button.text = button:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
	button.text:SetPoint("LEFT", 4, 0)
	button.text:SetPoint("RIGHT", -4, 0)
	button.text:SetJustifyH("LEFT")
	button.text:SetWordWrap(false)

	button:SetScript("OnClick", function(self)
		UI.Select(self.guid)
	end)
	button:SetScript("OnEnter", function(self)
		local char = ns.db.chars[self.guid]
		local color = ClassColor(char)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText(char.name, color.r, color.g, color.b)
		GameTooltip:AddLine(char.realm, 1, 1, 1)
		GameTooltip:Show()
	end)
	button:SetScript("OnLeave", function()
		GameTooltip:Hide()
	end)

	charButtons[index] = button
	return button
end

local function CreateTodoRow(index)
	local row = CreateFrame("Frame", nil, frame.todoList)
	row:SetWidth(CONTENT_WIDTH)

	row.check = CreateFrame("CheckButton", nil, row, "UICheckButtonTemplate")
	row.check:SetSize(ROW_HEIGHT, ROW_HEIGHT)
	row.check:SetPoint("TOPLEFT")
	row.check:SetScript("OnClick", function()
		Core.ToggleTodo(SelectedChar(), index)
		UI.Refresh()
	end)

	row.remove = CreateFrame("Button", nil, row, "UIPanelCloseButton")
	row.remove:SetSize(ROW_HEIGHT, ROW_HEIGHT)
	row.remove:SetPoint("TOPRIGHT")
	row.remove:SetScript("OnClick", function()
		Core.RemoveTodo(SelectedChar(), index)
		UI.Refresh()
	end)

	row.text = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	row.text:SetPoint("TOPLEFT", ROW_HEIGHT + 4, -4)
	row.text:SetWidth(CONTENT_WIDTH - 2 * ROW_HEIGHT - 8)
	row.text:SetJustifyH("LEFT")

	todoRows[index] = row
	return row
end

local function RefreshCharList()
	local guids = Core.SortedGuids(ns.db, ns.playerGuid)
	for index, guid in ipairs(guids) do
		local button = charButtons[index] or CreateCharButton(index)
		local char = ns.db.chars[guid]
		local color = ClassColor(char)
		local open = Core.CountOpen(char)
		button.guid = guid
		button.text:SetText(open > 0 and ("%s (%d)"):format(char.name, open) or char.name)
		button.text:SetTextColor(color.r, color.g, color.b)
		button.selected:SetShown(guid == selectedGuid)
		button:Show()
	end
	for index = #guids + 1, #charButtons do
		charButtons[index]:Hide()
	end
	frame.charList:SetHeight(math.max(1, #guids * ROW_HEIGHT))
end

local function RefreshTodos()
	local todos = SelectedChar().todos
	local offset = 0
	for index, todo in ipairs(todos) do
		local row = todoRows[index] or CreateTodoRow(index)
		row.check:SetChecked(todo.done)
		row.text:SetText(todo.text)
		row.text:SetFontObject(todo.done and "GameFontDisable" or "GameFontHighlight")

		local height = math.max(ROW_HEIGHT, row.text:GetStringHeight() + 8)
		row:SetHeight(height)
		row:ClearAllPoints()
		row:SetPoint("TOPLEFT", 0, -offset)
		row:Show()
		offset = offset + height
	end
	for index = #todos + 1, #todoRows do
		todoRows[index]:Hide()
	end
	frame.todoList:SetHeight(math.max(1, offset))
end

function UI.Refresh()
	if not frame then
		return
	end
	local char = SelectedChar()
	local color = ClassColor(char)
	frame.charName:SetText(("%s - %s"):format(char.name, char.realm))
	frame.charName:SetTextColor(color.r, color.g, color.b)
	-- You can only forget other characters, the current one would be added again right away.
	frame.forget:SetShown(selectedGuid ~= ns.playerGuid)
	frame.loginCheck:SetChecked(ns.db.showAtLogin)
	RefreshCharList()
	RefreshTodos()
end

function UI.Select(guid)
	selectedGuid = guid
	frame.note:ClearFocus()
	frame.note:SetText(SelectedChar().note)
	UI.Refresh()
end

StaticPopupDialogs["ALTNOTES_FORGET"] = {
	text = "Delete the note and to-do list for %s?",
	button1 = YES,
	button2 = NO,
	OnAccept = function(_, guid)
		ns.db.chars[guid] = nil
		if guid == selectedGuid then
			UI.Select(ns.playerGuid)
		else
			UI.Refresh()
		end
	end,
	timeout = 0,
	whileDead = true,
	hideOnEscape = true,
	preferredIndex = 3,
}

local function CreateNoteBox()
	local scroll = CreateScrollArea(frame, "AltNotesNoteScroll", CONTENT_WIDTH, 120)
	scroll:SetPoint("TOPLEFT", frame.charName, "BOTTOMLEFT", 0, -8)

	local background = scroll:CreateTexture(nil, "BACKGROUND")
	background:SetPoint("TOPLEFT", -4, 4)
	background:SetPoint("BOTTOMRIGHT", 4, -4)
	background:SetColorTexture(0, 0, 0, 0.4)

	local note = CreateFrame("EditBox", nil, scroll)
	note:SetMultiLine(true)
	note:SetAutoFocus(false)
	note:SetFontObject("ChatFontNormal")
	note:SetWidth(CONTENT_WIDTH)
	note:SetMaxLetters(4000)
	scroll:SetScrollChild(note)

	note:SetScript("OnTextChanged", function(self, userInput)
		if userInput then
			SelectedChar().note = self:GetText()
		end
	end)
	note:SetScript("OnEscapePressed", note.ClearFocus)
	-- Keep the line being typed in view.
	note:SetScript("OnCursorChanged", function(_, _, y, _, height)
		local top, bottom = -y, -y + height
		local view = scroll:GetVerticalScroll()
		if top < view then
			scroll:SetVerticalScroll(top)
		elseif bottom > view + scroll:GetHeight() then
			scroll:SetVerticalScroll(bottom - scroll:GetHeight())
		end
	end)
	-- The edit box is only as tall as its text, so clicks below it should focus it too.
	scroll:EnableMouse(true)
	scroll:SetScript("OnMouseDown", function()
		note:SetFocus()
	end)

	frame.noteScroll, frame.note = scroll, note
end

local function CreateTodoArea()
	local input = CreateFrame("EditBox", nil, frame, "InputBoxTemplate")
	input:SetSize(CONTENT_WIDTH - 70, 20)
	input:SetPoint("TOPLEFT", frame.noteScroll, "BOTTOMLEFT", 5, -14)
	input:SetAutoFocus(false)
	input:SetMaxLetters(200)

	local function Add()
		if Core.AddTodo(SelectedChar(), input:GetText()) then
			input:SetText("")
			UI.Refresh()
		end
	end
	input:SetScript("OnEnterPressed", Add)
	input:SetScript("OnEscapePressed", input.ClearFocus)

	local add = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
	add:SetSize(60, 22)
	add:SetPoint("LEFT", input, "RIGHT", 6, 0)
	add:SetText(ADD)
	add:SetScript("OnClick", Add)

	local scroll = CreateScrollArea(frame, "AltNotesTodoScroll", CONTENT_WIDTH, 130)
	scroll:SetPoint("TOPLEFT", input, "BOTTOMLEFT", -5, -8)
	frame.todoList = CreateFrame("Frame", nil, scroll)
	frame.todoList:SetSize(CONTENT_WIDTH, 1)
	scroll:SetScrollChild(frame.todoList)
end

local function CreateFooter()
	local check = CreateFrame("CheckButton", nil, frame, "UICheckButtonTemplate")
	check:SetSize(24, 24)
	check:SetPoint("BOTTOMLEFT", 12, 8)
	check:SetScript("OnClick", function(self)
		ns.db.showAtLogin = self:GetChecked() and true or false
	end)
	local label = check:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
	label:SetPoint("LEFT", check, "RIGHT", 2, 0)
	label:SetText("Show at login")
	frame.loginCheck = check

	local forget = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
	forget:SetSize(130, 22)
	forget:SetPoint("BOTTOMRIGHT", -12, 9)
	forget:SetText("Forget character")
	forget:SetScript("OnClick", function()
		StaticPopup_Show("ALTNOTES_FORGET", SelectedChar().name, nil, selectedGuid)
	end)
	frame.forget = forget
end

local function CreateWindow()
	frame = CreateFrame("Frame", "AltNotesFrame", UIParent, "BasicFrameTemplateWithInset")
	frame:Hide()
	frame:SetSize(570, 400)
	frame:SetFrameStrata("HIGH")
	frame:SetClampedToScreen(true)
	tinsert(UISpecialFrames, "AltNotesFrame") -- close with Escape

	local position = ns.db.position
	if position then
		frame:SetPoint(position.point, UIParent, position.relativePoint, position.x, position.y)
	else
		frame:SetPoint("CENTER")
	end
	frame:EnableMouse(true)
	frame:SetMovable(true)
	frame:RegisterForDrag("LeftButton")
	frame:SetScript("OnDragStart", frame.StartMoving)
	frame:SetScript("OnDragStop", function(self)
		self:StopMovingOrSizing()
		local point, _, relativePoint, x, y = self:GetPoint()
		ns.db.position = { point = point, relativePoint = relativePoint, x = x, y = y }
	end)

	local title = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	title:SetPoint("TOP", 0, -6)
	title:SetText("AltNotes")

	local charScroll = CreateScrollArea(frame, "AltNotesCharScroll", LIST_WIDTH, 320)
	charScroll:SetPoint("TOPLEFT", 14, -34)
	frame.charList = CreateFrame("Frame", nil, charScroll)
	frame.charList:SetSize(LIST_WIDTH, 1)
	charScroll:SetScrollChild(frame.charList)

	frame.charName = frame:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
	frame.charName:SetPoint("TOPLEFT", charScroll, "TOPRIGHT", 34, 0)

	CreateNoteBox()
	CreateTodoArea()
	CreateFooter()
end

function UI.Open()
	if not frame then
		CreateWindow()
	end
	UI.Select(ns.playerGuid)
	frame:Show()
end

function UI.Toggle()
	if frame and frame:IsShown() then
		frame:Hide()
	else
		UI.Open()
	end
end
