--!strict
--!optimize 2

--[[
	@name table
	@author driftingAurora, dullflowerr, alias; kioukaii
	@time June 13, 2026
]]

--// public api
local Table = {}

function Table.callable(value: any): boolean
	if type(value) == "function" then
		return true
	end

    local meta = getmetatable(value :: any)
    
	return type(meta) == "table" and type((meta :: any).__call) == "function"
end

--- Writes a value so that the tokenizer reads it as one
function Table.quote(value: any): string
	local text = tostring(value or "")
	if string.find(text, "%s") or string.find(text, "^[\"']") then
		return '"' .. string.gsub(text, '"', '""') .. '"'
	end

	return text
end

function Table.copyList<T>(items: { T }?): { T }
    local out: { T } = {}
    
	for _, item in items or {} :: { T } do
		local value = (if type(item) == "table" then table.clone(item :: any) else item) :: T
        
        table.insert(out, value)
	end

	return out
end

return table.freeze(Table)
