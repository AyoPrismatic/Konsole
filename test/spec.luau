--!strict
--!optimize 2

-- Konsole spec. Run from the repo root: `lune run test/spec` (optional arg: id filter). There is no upstream suite. The
-- window runs on fake instances (test/setup.luau), real layout and input need Studio. Results: test/tests.json.

local H = require("./harness")
local load = require("./setup")
local test, eq, deepEq = H.test, H.eq, H.deepEq
local task = H.task
local Players = H.services.Players

load(true) -- reads the files, which can't be done inside a test

local function player(name: string, id: number, display: string?)
	local old = Players:FindFirstChild(name)
	if old then
		return old
	end
	local p = H.player(name, id)
	p.DisplayName = display or name
	return p
end
local function client()
	local Konsole = load(false)
	return Konsole, assert(H.localPlayer).PlayerGui
end
local function gui(playerGui)
	return playerGui:FindFirstChild("Konsole")
end
local function history(session)
	local out = {}
	for _, item in session.history do
		table.insert(out, `{item.kind}:{item.text}`)
	end
	return table.concat(out, " | ")
end

-- Shared ---------------------------------------------------------------------------------------------------

local Text = require("../src/core/ui/elements/misc/text")
test("suggestions/fuzzy-score", function()
	eq(Text.fuzzyScore("abcd", "abc"), 16)
	eq(Text.fuzzyScore("abcd", "ab"), 0)
	eq(Text.fuzzyScore("abcde", "abc"), 10)
	eq(Text.fuzzyScore("abcde", "ab"), 0)
	eq(Text.fuzzyScore("abcde", "abc abcd"), 16)
	eq(Text.fuzzyScore("abcde z", "abcd abcdefgh z"), 18 + 28)
	eq(Text.fuzzyScore("abcde z", "abcd zzz ABCDE"), 28 + 18)
end)

test("suggestions/edit-distance", function()
	-- The public distance remains exact even when the fuzzy result is below its cutoff.
	eq(Text.editDistance(nil, "ABC"), 3)
	eq(Text.editDistance("KiTTeN", "sitting"), 3)
	eq(Text.editDistance("sitting", "kitten"), 3)
	eq(Text.editDistance("a\0b", "a\0c"), 1)
	eq(Text.editDistance("\195\169", "e"), 2)
	eq(Text.fuzzyScore("abcde", "acbde"), 10)
	eq(Text.fuzzyScore("abcde", "abXYZ"), 0)
	eq(Text.fuzzyScore("abcde", "abxcde"), 16)
	eq(Text.fuzzyScore("abcde", "axbcdyE"), 10)
	eq(Text.fuzzyScore("abcde", "xbcde abcde"), 75)
	local stem = string.rep("a", 128)
	eq(Text.fuzzyScore(stem .. "bc", stem .. "xy"), 10)
	eq(Text.fuzzyScore(stem .. "bc", "x" .. stem .. "xy"), 0)
end)

test("suggestions/registry", function()
	local registry = load(true).Kommand
	registry.define({ name = "Zone", aliases = { "Z", "z" }, args = {
		{ suggestions = { "Summer", "SUMMER", "Blue Sky" } },
	} })
	registry.define({ name = "Area", aliases = { "Z" }, args = {
		{ suggestions = { "spring" } },
	} })
	registry.define({ name = "Time", aliases = { "t" } })
	deepEq(registry.suggestions(), {
		"area", "area spring", "t", "time", "z", 'z "Blue Sky"', "z spring", "z Summer",
		"zone", 'zone "Blue Sky"', "zone Summer",
	})
end)

test("arguments/tokenize", function()
	local A = load(true).Arguments
	deepEq(A.tokenize('kick "Some One"  \'a b\' c'), { "kick", "Some One", "a b", "c" })
	deepEq(A.tokenize('say "not closed'), { "say", "not closed" })
	deepEq({ A.split("") }, { nil, {} })
	local name, rest = A.split("tp me")
	eq(name, "tp")
	deepEq(rest, { "me" })
end)

test("arguments/parse", function()
	local A = load(true).Arguments
	local function parse(defs, tokens)
		local ok, values = A.parse(defs, tokens, nil)
		return ok, values
	end
	local ok, values = parse({ { name = "n", type = "number" }, { name = "b", type = "boolean" } }, { "5", "off" })
	deepEq({ ok, values[1], values[2] }, { true, 5, false })
	ok, values = parse({ { name = "n", type = "number" } }, { "x" })
	deepEq({ ok, values }, { false, 'argument "n": expected a number, got "x"' })
	ok, values = parse({ { name = "n", type = "number" } }, {})
	deepEq({ ok, values }, { false, 'missing argument "n"' })
	ok, values = parse({ { name = "n", type = "number", default = 3 }, { name = "s" } }, { "word" })
	deepEq({ ok, values[1], values[2] }, { true, 3, "word" })
end)

test("arguments/players", function()
	local A = load(true).Arguments
	local ann, bob = player("Ann", 11), player("Bobby", 12, "Robert")
	local function find(type, token, caller)
		local ok, value = A.types[type](token, caller)
		return if ok then value else `error {value}`
	end
	eq(find("player", "me", ann), ann)
	eq(find("player", "rob", ann), bob)
	eq(#find("players", "all", ann), 2)
	deepEq(find("players", "others", ann), { bob })
	eq(find("player", "zed", ann), 'error no player matching "zed"')
	for _, p in { ann, bob } do
		p:Destroy()
	end
end)

test("ranks", function()
	local R = load(true).Ranks
	eq(R.resolve("mod"), 50)
	eq(R.resolve("75"), 75)
	eq(R.label(100), "admin")
	R.set(5, "admin")
	eq(R.get(5), 100)
	eq(R.allows(5, 100), true)
	eq(R.allows(6, 100), false)
	eq(R.allows(6, 0), true)
	R.bind(function(entity)
		return if entity == 6 then 1000 else nil
	end)
	eq(R.get(6), 1000)
	eq(R.get(5), 100)
end)

test("server/commands", function()
	local Konsole = load(true)
	local admin, guest = player("Admin", 21), player("Guest", 22)
	Konsole.setRank(21, "admin")
	local log = {}
	Konsole.define({ name = "Give", rank = 100, server = "give", aliases = { "g" }, args = { { name = "amount", type = "number" } } })
	local bridge = Konsole.host({
		give = function(context, amount)
			table.insert(log, { context.entity.Name, amount })
			return context.reply(`gave {amount}`)
		end,
	})
	local invoke = bridge.OnServerInvoke
	deepEq(invoke(admin, "give 5"), { ok = true, message = "gave 5" })
	eq(invoke(admin, "G 6").ok, true)
	eq(invoke(guest, "give 5").code, "not-authorized")
	eq(invoke(admin, "give five").code, "bad-argument")
	eq(invoke(admin, "nothing").code, "unknown-command")
	eq(invoke(admin, "").code, "empty")
	deepEq(log, { { "Admin", 5 }, { "Admin", 6 } })
	Konsole.define({ name = "slow", cooldown = 5, run = function() end })
	eq(Konsole.run("slow").ok, true)
	eq(Konsole.run("slow").code, "cooldown")
	Konsole.define({ name = "fails", run = function()
		error("boom")
	end })
	eq(Konsole.run("fails").code, "command-error")
	eq(invoke(admin, "kick guest Bye").message, "kicked Guest")
	admin:Destroy()
	guest:Destroy()
end)

test("result-and-formatter", function()
	local Result = load(true).Result
	eq(Result.from(nil).message, "Command completed.")
	eq(Result.from({ ok = false, code = "x", message = "m" }).code, "x")
	local t = Result.table("T", { "A", "B" }, { { A = 1, b = "two" } })
	eq(t.kind, "table")
end)

-- Window ----------------------------------------------------------------------------------------------------

local function open(Konsole, playerGui)
	Konsole.show()
	task.wait(1)
	return gui(playerGui)
end

test("window/show-hide-toggle", function()
	local Konsole, playerGui = client()
	local window = open(Konsole, playerGui)
	eq(window ~= nil, true)
	eq(H.data[H.windows.ChatInputBarConfiguration].props.Enabled, false)
	Konsole.toggle()
	task.wait(2)
	eq(gui(playerGui), nil)
	eq(H.data[H.windows.ChatInputBarConfiguration].props.Enabled, true)
	Konsole.setEnabled(false)
	Konsole.show()
	eq(gui(playerGui), nil)
	Konsole.destroy()
end)

local function controller(Konsole: { [string]: any }, _playerGui, run: ((string) -> any)?)
	local c = Konsole.create()
	c:bindRun(run or function(text)
		return { ok = true, message = `ran {text}` }
	end)
	c:show()
	task.wait(1)
	return c
end

test("window/submit-and-history", function()
	local Konsole, playerGui = client()
	local c = controller(Konsole, playerGui)
	c.session.onSubmit("hello there", 1)
	task.wait(1)
	eq(history(c.session), "cmd:hello there | ok:OK\nran hello there")
	local content = c.session.refs.historyContent
	eq(string.find(content.Chunk_0001.Text, "ran hello there", 1, true) ~= nil, true)
	c.session.onSubmit("clear", 1)
	task.wait(1)
	eq(history(c.session), "")
	c.session.onSubmit("one", 1)
	task.wait(1)
	c:hide()
	task.wait(2)
	c:show()
	task.wait(1)
	eq(history(c.session), "cmd:one | ok:OK\nran one")
	c:destroy()
end)

test("window/suggestions", function()
	local Konsole, playerGui = client()
	local c = controller(Konsole, playerGui)
	c:setSuggestions({ "kick", "kill", "ban", "bring", "unban" })
	local session = c.session
	local function rows()
		local out = {}
		for _, row in session.refs.suggList:GetChildren() do
			if row:IsA("TextButton") then
				out[row.LayoutOrder] = row:GetAttribute("SuggestionText")
			end
		end
		return table.concat(out, " ")
	end
	session:expand()
	task.wait(1)
	for _, case in { { "k", "kick kill" }, { "ki", "kick kill" }, { "b", "ban bring unban" }, { "kil", "kill" } } do
		session:updateSuggestions(case[1])
		eq(rows(), case[2], case[1])
		eq(session.selectedSuggestion, 1)
	end
	session:updateSuggestions("b")
	session:moveSelection(1)
	eq(session.selectedSuggestion, 2)
	eq(session.refs.suggList.Sugg_2.Label.Font, c.config.font.title)
	eq(session.refs.suggList.Sugg_1.Label.Font, c.config.font.body)
	H.fire(session.refs.suggList.Sugg_3.MouseEnter)
	eq(session.selectedSuggestion, 3)
	H.fire(session.refs.suggList.Sugg_1.Activated)
	eq(session.refs.InputBox.Text, "ban")
	session:updateSuggestions("zzzz")
	task.wait(1)
	eq(#session.currentSuggestions, 0)
	session:updateSuggestions("ki")
	task.wait(1)
	eq(rows(), "kick kill")
	H.fire(session.refs.suggList.Sugg_2.Activated)
	eq(session.refs.InputBox.Text, "kill")
	c:destroy()
end)

test("window/suggestion-ranking", function()
	local Konsole, playerGui = client()
	local c = controller(Konsole, playerGui)
	local session = c.session
	local function ranks(list, query, expected)
		c:setSuggestions(list)
		deepEq(session:suggestionsFor(query), expected, query)
	end
	-- every tier; ties go by length (scores stop counting it at 80), then lowercase; setSuggestions sorts "BAN" first
	local short, long = "ban" .. string.rep("z", 80), "ban" .. string.rep("a", 90)
	ranks(
		{ "unban", "zzz", "tp ban", "bam", "bank vault", long, short, "banB", "bana", "bank", "ban all", "bAn", "Ban", "BAN" },
		"  BaN",
		{ "BAN", "ban all", "bana", "banB", "bank", short, long, "bank vault", "unban", "tp ban", "bam" }
	)
	-- The last entry can break an otherwise sorted run, including a case-insensitive tie.
	ranks({ "cmdC", "cmdB", "cmdA" }, "cmd", { "cmdA", "cmdB", "cmdC" })
	ranks({ "CmdB", "CmdC", "cmda" }, "cmd", { "cmda", "CmdB", "CmdC" })
	ranks({ "tp", "atp me", "TP Mom", "tp max", "tp me" }, "tp m", { "tp me", "tp max", "TP Mom", "atp me", "tp" })
	ranks({ "players", "layer", "kick player", "player", "flyer", "xplyerx" }, "plyer", { "xplyerx", "flyer", "player", "layer", "players" })

	-- an argument's own list: the first spelling wins, and nothing matching shows all of it in its order
	local source
	session.focusedChip = function()
		return { arg = { suggestions = source } }
	end
	source = { "kib", "Kia", "KIA", "kia", "KIB" }
	deepEq(session:resolveSuggestions("KI"), { "Kia", "kib" })
	deepEq(session:resolveSuggestions("qqqq"), { "kib", "Kia" })
	deepEq(session:resolveSuggestions(""), { "kib", "Kia" })
	source = { "set team color", "set the team colors", "set the team color" }
	deepEq(session:resolveSuggestions("set the team colr"), { "set the team color", "set the team colors" })
	c:destroy()
end)

-- Bugs ------------------------------------------------------------------------------------------------------

test("bug/exact-player-names", function()
	local A = load(true).Arguments
	local first, real = player("Zoe", 31, "Max"), player("Max", 32, "Somebody")
	local twin, other = player("TwinA", 33, "Twin"), player("TwinB", 34, "twin")
	local ok, found = A.types.player("max", nil)
	eq(ok and found, real)
	ok, found = A.types.player("Twin", nil)
	deepEq({ ok, found }, { false, '"Twin" matches more than one player' })
	ok, found = A.types.players("Twin", nil)
	eq(#found, 2)
	ok, found = A.types.player("twina", nil)
	eq(found, twin)
	for _, p in { first, real, twin, other } do
		p:Destroy()
	end
end)

test("bug/quotes-survive", function()
	local Konsole = load(true)
	Konsole.define({ name = "say", args = { { name = "text", suggestions = { 'a "b" c', "it's me", 'x "y', "plain" } } } })
	local found = {}
	for _, suggestion in Konsole.Kommand.suggestions() do
		local name, rest = Konsole.Arguments.split(suggestion)
		if name == "say" and rest[1] then
			eq(#rest, 1, suggestion)
			found[rest[1]] = true
		end
	end
	deepEq(found, { ['a "b" c'] = true, ["it's me"] = true, ['x "y'] = true, plain = true })
	deepEq(Konsole.Arguments.tokenize('"" "a""b" x'), { "", 'a"b', "x" })
end)

test("bug/watchers-of-destroyed-clients", function()
	local Konsole = client()
	local weak = setmetatable({} :: { [any]: boolean }, { __mode = "k" })
	for _ = 1, 10 do
		Konsole.setEnabled(true)
		weak[Konsole.Kommand.watch(function() end) or {}] = nil
		Konsole.destroy()
	end
	local count = 0
	local stop = Konsole.Kommand.watch(function()
		count += 1
	end)
	Konsole.define({ name = "a" })
	task.wait()
	eq(count, 1)
	stop()
	stop()
	Konsole.define({ name = "b" })
	task.wait()
	eq(count, 1)
end)

test("bug/two-clients", function()
	local Konsole, playerGui = client()
	local unrelated = H.instance("Folder", "Konsole", playerGui)
	local one = controller(Konsole, playerGui)
	eq(unrelated.Parent, playerGui)
	local two = controller(Konsole, playerGui)
	eq(one.open, false)
	eq(two.open, true)
	two:hide()
	task.wait(2)
	eq(H.data[H.windows.ChatInputBarConfiguration].props.Enabled, true)
	one:show()
	eq(one.open, true)
	one:destroy()
	two:destroy()
	unrelated:Destroy()
end)

test("bug/mouse-driver-switch", function()
	local Konsole, playerGui = client()
	local c = controller(Konsole, playerGui)
	local log = {}
	local function driver(name, unlocked)
		return function()
			return unlocked
		end, function(value)
			table.insert(log, `{name} {value}`)
		end
	end
	c:setMouseUnlockDriver(driver("A", false))
	c:setActivationUnlocksMouse(true)
	table.clear(log)
	c:setMouseUnlockDriver(driver("B", false))
	deepEq(log, { "A false", "B true" })
	c:hide()
	eq(log[3], "B false")
	c:destroy()
end)

test("bug/results-belong-to-their-command", function()
	local Konsole, playerGui = client()
	local c = controller(Konsole, playerGui, function(text)
		task.wait(tonumber(text))
		return { ok = true, message = text, kind = "text" }
	end)
	c.session.onSubmit("0.5", 1)
	c.session.onSubmit("0.1", 1)
	task.wait(1)
	eq(history(c.session), "cmd:0.5 | ok:0.5 | cmd:0.1 | ok:0.1")
	c:destroy()
end)

test("bug/scrolling-goes-on-from-where-it-is", function()
	local Konsole, playerGui = client()
	local c = controller(Konsole, playerGui)
	local Scroll = H.require(H.services.ReplicatedStorage:GetChildren()[#H.services.ReplicatedStorage:GetChildren()].core.ui.motion.math.scroll)
	local frame = H.instance("ScrollingFrame", "S")
	Scroll.wheel(frame, 60, 1000)
	eq(Scroll.animating(frame), true)
	local _, target = Scroll.wheel(frame, 30, 1000)
	eq(target, 90)
	task.wait(1)
	eq(Scroll.animating(frame), false)
	frame.CanvasPosition = H.globals.Vector2.new(0, 200)
	_, target = Scroll.wheel(frame, 30, 1000)
	eq(target, 230)
	c:destroy()
end)

test("bug/redefined-ranks", function()
	local R = load(true).Ranks
	R.define(60, "builder", { "build" })
	R.define(60, "architect")
	eq(R.resolve("build"), nil)
	eq(R.resolve("builder"), nil)
	eq(R.resolve("architect"), 60)
	R.define(61, "architect")
	R.define(60, "other")
	eq(R.resolve("architect"), 61)
end)

test("bug/host-twice", function()
	local Konsole = load(true)
	local guest = player("Guest", 41)
	local old = H.services.ReplicatedStorage:FindFirstChild("KonsoleDefinitions") -- of another test
	if old then
		old:Destroy()
	end
	Konsole.host()
	Konsole.host({ extra = function()
		return "x"
	end })
	local event = H.services.ReplicatedStorage.KonsoleDefinitions
	local sent = 0
	H.data[event].methods = H.data[event].methods or {}
	H.data[event].methods.FireClient = function()
		sent += 1
	end
	H.data[event].methods.FireAllClients = function()
		sent += 100
	end
	H.fire(event.OnServerEvent, guest)
	H.fire(event.OnServerEvent, guest)
	eq(sent, 1, "one answer, and not for each request in a row")
	for i = 1, 5 do
		Konsole.define({ name = `c{i}` })
	end
	task.wait()
	eq(sent, 101, "one update for all")
	H.data[event].methods.FireClient, H.data[event].methods.FireAllClients = nil, nil
	guest:Destroy()
end)

test("bug/bad-requests", function()
	local Konsole = load(true)
	local guest = player("Guest", 42)
	local invoke = Konsole.host().OnServerInvoke
	eq(invoke(guest, { 1 }).code, "bad-request")
	eq(invoke(guest, string.rep("x ", 100000)).code, "bad-request")
	guest:Destroy()
end)

test("bug/resolver-that-throws", function()
	local Konsole = load(true)
	Konsole.setRank(43, 100)
	Konsole.bindRanks(function()
		error("service down")
	end)
	eq(Konsole.getRank(43), 0)
	Konsole.bindRanks(function()
		return nil
	end)
	eq(Konsole.getRank(43), 100)
	table.clear(H.scheduler.warnings)
end)

test("bug/a-late-host", function()
	local old = H.services.ReplicatedStorage:FindFirstChild("KonsoleDefinitions")
	if old then
		old:Destroy()
	end
	local Konsole = client()
	task.wait(20)
	local event = H.instance("RemoteEvent", "KonsoleDefinitions", H.services.ReplicatedStorage)
	task.wait(10)
	H.fire(event.OnClientEvent, { { name = "late", server = "late" } })
	task.wait()
	eq(Konsole.Kommand.find("late") ~= nil, true)
end)

test("bug/false-in-tables", function()
	local Konsole, playerGui = client()
	local c = controller(Konsole, playerGui, function()
		return { ok = true, kind = "table", columns = { "Name", "On" }, rows = { { Name = "x", On = false, on = "other" } } }
	end)
	c.session.onSubmit("t", 1)
	task.wait(1)
	eq(string.find(history(c.session), "x     |  false", 1, true) ~= nil, true, history(c.session))
	c:destroy()
end)

test("bug/old-chat-binding", function()
	local Konsole = client()
	local log = {}
	local one = Konsole.Chat.bindKonsoleOpen(function()
		table.insert(log, 1)
	end)
	Konsole.Chat.bindKonsoleOpen(function()
		table.insert(log, 2)
	end)
	one()
	H.fire(H.services.TextChatService.KonsoleOpenCommand.Triggered)
	deepEq(log, { 2 })
	Konsole.Chat.unbindKonsoleOpen()
	H.fire(H.services.TextChatService.KonsoleOpenCommand.Triggered)
	deepEq(log, { 2 })
end)

H.finish("test/tests.json")
