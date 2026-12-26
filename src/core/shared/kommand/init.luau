--!strict
--!optimize 2

--[[
	@name kommand
	@author driftingAurora, dullflowerr, alias; kioukaii
	@time June 13, 2026
]]

--// imports
local Imports = {
	Ranks = require("./dispatch/ranks"),
	Table = require("@self/table"),
}

local Types = require("../../types/sharedTypes")

--// types
export type Definition = Types.Definition
export type Argument = Types.Argument

export type Command = Types.Command
export type Watcher = Types.Watcher

--// locals
local definitions: { [string]: Command } = {}
local watchers: { Watcher } = {}
local order: { string } = {}

local function normalize(value: any): string
	return string.lower(tostring(value or ""))
end

local function notify()
	for _, watcher in watchers do
		task.spawn(watcher)
	end
end

-- Sort the normalized keys directly and keep the first spelling for display.
local function pushUnique(keys: { string }, spellings: { [string]: string }, value: any)
	local text = tostring(value or "")
	if text == "" then
		return
	end

	local key = string.lower(text)
	if not spellings[key] then
		spellings[key] = text
		table.insert(keys, key)
	end
end

--// public api
local Kommand = {}

--[[
	@description normalizes + registers a cmd, overwrites if name exists, notifies
	watchers after (thats how the console ui refreshes suggestions while ur playing)
	@time June 30, 2026 8:33 PM
]]
function Kommand.define(definition: Definition): Command
	assert(type(definition) == "table", "command definition must be a table")
	assert(type(definition.name) == "string" and definition.name ~= "", "command name must be a string")

	local rank = Imports.Ranks.resolve(definition.rank or 0)
	assert(type(rank) == "number", `command "{definition.name}" has an unresolvable rank`)

	local normalized: Command = {

		cooldown = math.max(0, tonumber(definition.cooldown) or 0),
		description = tostring(definition.description or ""),

		args = type(definition.args) == "table" and Imports.Table.copyList(definition.args) or {},
		server = type(definition.server) == "string" and definition.server or nil,

		run = Imports.Table.callable(definition.run) and definition.run or nil,
		name = normalize(definition.name),
		rank = rank,

		aliases = {},
	}

	for _, alias in definition.aliases or {} :: { string } do
		table.insert(normalized.aliases, normalize(alias))
	end

	local existing = definitions[normalized.name]

	if not existing then
		table.insert(order, normalized.name)
	end

	if existing and normalized.run == nil and normalized.server == nil then
		normalized.run = existing.run
	end

	definitions[normalized.name] = normalized

	notify()

	return normalized
end

function Kommand.find(name: any): Command?
	name = normalize(name)

	local direct = definitions[name]

	if direct then
		return direct
	end

	for _, key in order do
		local definition = definitions[key]

		if definition and table.find(definition.aliases, name) then
			return definition
		end
	end

	return nil
end

function Kommand.list(): { Command }
	local out: { Command } = {}

	for _, key in order do
		table.insert(out, definitions[key])
	end

	return out
end

function Kommand.schemas(): { [string]: { Argument } }
	local schemas: { [string]: { Argument } } = {}
	for _, key in order do
		local definition = definitions[key]

		if definition then
			schemas[definition.name] = definition.args

			for _, alias in definition.aliases do
				schemas[alias] = definition.args
			end
		end
	end

	return schemas
end

function Kommand.watch(fn: Watcher?): () -> ()
	if not Imports.Table.callable(fn) then
		return function() end
	end

	-- its own function, one can be added twice
	local function watcher()
		(fn :: Watcher)()
	end

	table.insert(watchers, watcher)

	return function()
		local index = table.find(watchers, watcher)

		if index then
			watchers = table.clone(watchers)
			table.remove(watchers, index)
		end
	end
end

function Kommand.suggestions(): { string }
	local spellings: { [string]: string } = {}
	local keys: { string } = {}

	for _, key in order do
		local definition = definitions[key]
		if not definition then
			continue
		end

		pushUnique(keys, spellings, definition.name)
		for _, alias in definition.aliases do
			pushUnique(keys, spellings, alias)
		end

		local firstArg = definition.args[1]
		local argSuggestions = type(firstArg) == "table" and firstArg.suggestions or nil
		if type(argSuggestions) == "table" then
			-- Even when two commands share an alias, each contributes its own argument choices.
			local names: { string } = {}
			local localSpellings: { [string]: string } = {}
			pushUnique(names, localSpellings, definition.name)
			for _, alias in definition.aliases do
				pushUnique(names, localSpellings, alias)
			end

			for _, name in names do
				local prefix = localSpellings[name] .. " "
				for _, suggestion in argSuggestions do
					pushUnique(keys, spellings, prefix .. Imports.Table.quote(suggestion))
				end
			end
		end
	end

	table.sort(keys)
	for index, key in keys do
		keys[index] = spellings[key]
	end
	return keys
end

return table.freeze(Kommand)
