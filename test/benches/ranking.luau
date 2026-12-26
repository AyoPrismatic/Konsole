--!strict
--!optimize 2

-- A/B bench of suggestion ranking, medians: BASE=<directory with another copy of src> vs src.
-- From the repo root: `BASE=<dir> lune run test/benches/ranking [case filter]`.
-- Before timing, it checks that both copies rank every query the same way.

local process = require("@lune/process")
local H = require("../harness")
local load = require("../setup")

local function session(src, names)
	local c = load(false, src).create()
	c:setSuggestions(names)
	c:show()
	H.step(1)
	H.step(1)
	H.step(1)
	c.session:expand()
	H.step(1)
	return c.session
end

-- Same-length names tie on score, so the sort falls through to the alphabetical tiebreak.
local tied = {}
for i = 1, 1000 do
	tied[i] = string.format("Cmd%04d", (i * 7919) % 1000)
end

local mixed = {}
for _, verb in { "Give", "set", "CLEAR", "reset", "List", "show", "Remove", "spawn", "hide", "Toggle" } do
	for _, noun in { "Coins", "time", "Weather", "RANK", "items", "Health", "speed", "Pets", "stats", "Team" } do
		table.insert(mixed, verb .. noun)
		table.insert(mixed, verb .. " " .. noun)
	end
end
local typing = { "s", "se", "set", "sett", "setti", "settim", "settime", "e", "te", "tme", "zz" }

if not process.env.BASE then
	print("BASE is unset. Both sides use src, so this run measures timing noise only.")
end
local base, now = { src = process.env.BASE or "src" }, { src = "src" }
for _, case in { { tied, { "c", "cmd", "cmd0", "d0", "9" } }, { mixed, typing } } do
	local a, b = session(base.src, case[1]), session(now.src, case[1])
	for _, query in case[2] do
		H.deepEq(b:suggestionsFor(query), a:suggestionsFor(query), `ranking of "{query}"`)
	end
end

H.bench(base, now, {
	{
		"rank 1000 tied names x5",
		function(impl)
			return session(impl.src, tied)
		end,
		function(_, s)
			for _ = 1, 5 do
				s:suggestionsFor("c")
			end
		end,
	},
	{
		"type into 200 mixed-case commands x20",
		function(impl)
			return session(impl.src, mixed)
		end,
		function(_, s)
			for _ = 1, 20 do
				for _, query in typing do
					s:suggestionsFor(query)
				end
			end
		end,
	},
}, 15)
