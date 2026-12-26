--!strict
--!optimize 2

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

-- Inputs are already lowercase. Fuzzy matches only need distances up to the
-- cutoff, so keep one row and visit only cells within that many edits.
@native
local function distance(left: string, right: string, limit: number): number
    if #right > #left then
        left, right = right, left
    end
    local width = #right
    if width == 0 then
        return #left
    end

    local outside = limit + 1
    local row = table.create(width + 1, outside)
    for j = 0, math.min(width, limit) do
        row[j + 1] = j
    end

    for i = 1, #left do
        local first = math.max(1, i - limit)
        local diagonal = row[first]
        local current = if first == 1 then i else outside
        row[first] = current
        local best = current
        local byte = string.byte(left, i)

        for j = first, math.min(width, i + limit) do
            local above = row[j + 1]
            local cost = if byte == string.byte(right, j) then 0 else 1
            current = math.min(above + 1, current + 1, diagonal + cost)
            diagonal = above
            row[j + 1] = current
            best = math.min(best, current)
        end

        if best > limit then
            return outside
        end
    end

    return row[width + 1]
end

function Text.editDistance(a: any, b: any): number
    local right = string.lower(stringValue(b))
    local left = string.lower(stringValue(a))
    return distance(left, right, math.max(#left, #right))
end

function Text.fuzzyScore(query: any, candidate: any): number
    local q = string.lower(stringValue(query))
    local c = string.lower(stringValue(candidate))

    if q == "" then
        return 0
    end
    
    local match = string.find(c, q, 1, true)
    if match then
        return if match == 1 then 100 else 75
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
                local edits = distance(queryWord, candidateWord, maxDistance)
                if edits <= 1 then
                    best = 16
                elseif edits <= maxDistance then
                    best = math.max(best, 10)
                end
            end
        end
        
        score += best
    end

    return score
end

return table.freeze(Text)
