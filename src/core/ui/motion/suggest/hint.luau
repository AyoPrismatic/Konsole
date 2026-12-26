--!strict
--!optimize 2

--[[
	@name hint
	@author driftingAurora, dullflowerr, alias; kioukaii
	@time June 13, 2026
]]

--// imports
local Types = require("../../../../types/uiTypes")
type LiveSession = Types.LiveSession

local Imports = {
	Math = require("../math"),
}

local Tween = Imports.Math.tween

--// locals
local function rowPosition(offset: number)
	return UDim2.new(0, offset, 0.5, 0)
end

--// public api
local Hint = {}

function Hint.snap(_session: LiveSession, row: Frame?, offset: number)
	if typeof(row) == "Instance" and row:IsA("GuiObject") then
		row.Position = rowPosition(offset)
	end
end

function Hint.move(session: LiveSession, row: Frame?, offset: number)
	Tween.to(row, { Position = rowPosition(offset) }, session.config.motion.hintSlideTime)
end

function Hint.text(session: LiveSession, label: GuiObject, transparency: number)
	Tween.to(label, { TextTransparency = transparency }, session.config.motion.hintFadeTime)
end

function Hint.tint(session: LiveSession, label: GuiObject, color: Color3)
	Tween.to(label, { TextColor3 = color }, session.config.motion.hintFadeTime)
end

return Hint
