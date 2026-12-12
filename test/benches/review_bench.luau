--!nocheck
-- A/B bench, medians: BASE=<directory with another copy of src> vs src. From the repo root:
-- `BASE=<dir> lune run test/benches/review_bench [case filter]`. Instances are fakes, so the shares are those of the Luau side.

local process = require("@lune/process")
local H = require("../harness")
local load = require("../setup")
local task = H.task

local function commands(n)
	local list = {}
	for i = 1, n do
		list[i] = `command{i}`
	end
	return list
end
local function window(src, names)
	local Konsole = load(false, src)
	local c = Konsole.create()
	c:bindRun(function()
		return { ok = true, kind = "text", message = "done" }
	end)
	c:setSuggestions(names)
	c:show()
	H.step(1)
	H.step(1)
	H.step(1)
	c.session:expand()
	H.step(1)
	return c
end
local base, now = { src = process.env.BASE or "src" }, { src = "src" }
load(false, base.src)
load(false, now.src)

H.bench(base, now, {
	{
		"filter 100 mixed commands while typing",
		function(impl)
			local names = {}
			for _, verb in { "give", "set", "clear", "reset", "list", "show", "remove", "spawn", "hide", "toggle" } do
				for _, noun in { "Coins", "Time", "Weather", "Rank", "Items", "Health", "Speed", "Pets", "Stats", "Team" } do
					table.insert(names, verb .. noun)
				end
			end
			return window(impl.src, names).session
		end,
		function(_, session)
			for _ = 1, 10 do
				for _, query in { "s", "se", "set", "sett", "setti", "settim", "settime" } do
					session:resolveSuggestions(query)
				end
			end
		end,
	},
	{
		"type 20 letters, 100 matching commands",
		function(impl)
			return window(impl.src, commands(100))
		end,
		function(_, c)
			for _ = 1, 5 do
				for i = 1, 4 do
					c.session:updateSuggestions(string.sub("comm", 1, i))
				end
			end
		end,
	},
	{
		"hover over 100 suggestions",
		function(impl)
			local c = window(impl.src, commands(100))
			c.session:updateSuggestions("c")
			return c
		end,
		function(_, c)
			for i = 1, 100 do
				c.session.selectedSuggestion = i
				c.session:syncSelection()
			end
		end,
	},
	{
		"100 commands with their results",
		function(impl)
			return window(impl.src, {})
		end,
		function(_, c)
			for i = 1, 100 do
				local pending = c.session:appendPending(`command {i}`, 1)
				c.session:appendResult({ ok = true, message = "done", title = "OK" }, 1, pending)
				H.step(0.02)
			end
		end,
	},
	{
		"define 200 commands with an open window",
		function(impl)
			local Konsole = load(false, impl.src)
			Konsole.show()
			H.step(1)
			H.step(1)
			return Konsole
		end,
		function(_, Konsole)
			for i = 1, 200 do
				Konsole.define({ name = `c{i}`, aliases = { `a{i}` } })
			end
			H.step(0)
		end,
	},
	{
		"execute x5000",
		function(impl)
			local Konsole = load(true, impl.src)
			Konsole.define({ name = "add", args = { { name = "a", type = "number" }, { name = "b", type = "string" } }, run = function() end })
			return Konsole
		end,
		function(_, Konsole)
			for _ = 1, 5000 do
				Konsole.Dispatch.execute('add 5 "some text"', nil)
			end
		end,
	},
}, 7)
