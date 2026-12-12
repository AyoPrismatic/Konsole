--!strict

--[[
	@name text
	@author driftingAurora, dullflowerr, alias; kioukaii
	@time June 12, 2026
]]

--// public api
local Text = {}

local function stringValue(value: any): string
    return tostring(value or "")
end

function Text.callable(value: any): boolean
    if type(value) == "function" then
        return true
    end

    local meta = getmetatable(value :: any)
    return type(meta) == "table" and type((meta :: any).__call) == "function"
end

function Text.trim(value: any): string
    return string.match(stringValue(value), "^%s*(.-)%s*$") or ""
end

function Text.cleanStart(value: any): string
    return (string.gsub(stringValue(value), "^%s+", ""))
end

function Text.richEscape(text: any): string
    local out = stringValue(text)

    out = string.gsub(out, "&", "&amp;")
    out = string.gsub(out, '"', "&quot;")

    out = string.gsub(out, "<", "&lt;")
    out = string.gsub(out, ">", "&gt;")

    return out
end

function Text.stripRich(text: any): string
    return (string.gsub(stringValue(text), "<[^>]->", ""))
end

function Text.linesOf(text: any): { string }
    local lines: { string } = {}
    local source = stringValue(text)

    for line in string.gmatch(source .. "\n", "([^\n]*)\n") do
        table.insert(lines, line)
    end

    return lines
end

function Text.lineCount(text: any): number
    return #Text.linesOf(text)
end

function Text.editDistance(a: any, b: any): number
    local right = string.lower(stringValue(b))
    local left = string.lower(stringValue(a))

    local previous: { number } = {}

    for index = 1, #right + 1 do
        previous[index] = index - 1
    end

    for i = 1, #left do
        local current: { number } = { i }
        local aChar = string.sub(left, i, i)

        for j = 1, #right do
            local cost = aChar == string.sub(right, j, j) and 0 or 1
            current[j + 1] = math.min(previous[j + 1] + 1, current[j] + 1, previous[j] + cost)
        end
        
        previous = current
    end

    return previous[#right + 1] or 0
end

function Text.fuzzyScore(query: any, candidate: any): number
    local q = string.lower(stringValue(query))
    local c = string.lower(stringValue(candidate))

    if q == "" then
        return 0
    end
    
    if string.find(c, q, 1, true) == 1 then
        return 100
    end
    
    if string.find(c, q, 1, true) then
        return 75
    end

    local score = 0

    for queryWord in string.gmatch(q, "%S+") do
        local best = 0
        local maxDistance = if #queryWord >= 5 then 2 else 1

        for candidateWord in string.gmatch(c, "%S+") do
            if queryWord == candidateWord then
                best = 28
                break
                
            elseif string.find(candidateWord, queryWord, 1, true) then
                best = math.max(best, 18)
                
            -- Each edit changes the length by at most one byte.
            elseif best < 16 and math.abs(#queryWord - #candidateWord) <= maxDistance then
                local distance = Text.editDistance(queryWord, candidateWord)
                if distance <= 1 then
                    best = 16
                elseif distance <= maxDistance then
                    best = math.max(best, 10)
                end
            end
        end
        
        score += best
    end

    return score
end

return table.freeze(Text)
