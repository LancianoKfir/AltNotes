-- Data handling only. Nothing in this file touches the WoW API, so it can be tested outside the game.
local _, ns = ...

local Core = {}
ns.Core = Core

function Core.InitDB(saved)
	local db = type(saved) == "table" and saved or {}
	if db.showAtLogin == nil then
		db.showAtLogin = true
	end
	db.chars = db.chars or {}
	return db
end

-- Characters are keyed by GUID so that notes survive a rename.
function Core.Register(db, guid, name, realm, class)
	local char = db.chars[guid] or { note = "", todos = {} }
	char.name, char.realm, char.class = name, realm, class
	db.chars[guid] = char
	return char
end

function Core.AddTodo(char, text)
	text = (text or ""):match("^%s*(.-)%s*$")
	if text == "" then
		return false
	end
	table.insert(char.todos, { text = text, done = false })
	return true
end

function Core.ToggleTodo(char, index)
	local todo = char.todos[index]
	if todo then
		todo.done = not todo.done
	end
end

function Core.RemoveTodo(char, index)
	if char.todos[index] then
		table.remove(char.todos, index)
	end
end

function Core.CountOpen(char)
	local count = 0
	for _, todo in ipairs(char.todos) do
		if not todo.done then
			count = count + 1
		end
	end
	return count
end

function Core.HasReminder(char)
	return char.note:find("%S") ~= nil or Core.CountOpen(char) > 0
end

-- Returns a list of GUIDs: the current character first, then the rest by name and realm.
function Core.SortedGuids(db, currentGuid)
	local guids = {}
	for guid in pairs(db.chars) do
		table.insert(guids, guid)
	end
	table.sort(guids, function(a, b)
		if a == b then
			return false
		end
		if a == currentGuid or b == currentGuid then
			return a == currentGuid
		end
		local charA, charB = db.chars[a], db.chars[b]
		if charA.name ~= charB.name then
			return charA.name < charB.name
		end
		if charA.realm ~= charB.realm then
			return charA.realm < charB.realm
		end
		return a < b
	end)
	return guids
end
