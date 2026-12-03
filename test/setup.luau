--!nocheck
-- A fake client or server for Konsole: instances with Lune's reflection database, tweens that end at once.

local H = require("./harness")
local roblox = H.reflect()
local task = H.task
local Enum = roblox.Enum

for _, name in { "UDim2", "UDim", "Vector2", "Vector3", "Color3", "CFrame", "ColorSequence", "ColorSequenceKeypoint", "NumberSequence", "NumberSequenceKeypoint", "Rect" } do
	H.globals[name] = roblox[name]
end
H.globals.Enum = Enum
H.globals.TweenInfo = {
	new = function(time)
		return { Time = time or 1 }
	end,
}

local UserInputService = H.service("UserInputService", { "InputBegan", "InputChanged", "InputEnded", "TextBoxFocused", "TextBoxFocusReleased" }, {
	GetStringForKeyCode = function(_, key)
		return key.Name
	end,
	GetFocusedTextBox = function()
		return nil
	end,
	GetMouseLocation = function()
		return roblox.Vector2.new(0, 0)
	end,
	IsKeyDown = function()
		return false
	end,
}, { MouseBehavior = Enum.MouseBehavior.Default, MouseIconEnabled = true, TouchEnabled = false, KeyboardEnabled = true })
local actions = {}
H.service("ContextActionService", nil, {
	BindActionAtPriority = function(_, name, fn)
		actions[name] = fn
	end,
	UnbindAction = function(_, name)
		actions[name] = nil
	end,
})
H.measured = 0
H.service("TextService", nil, {
	GetTextSize = function(_, text, size)
		H.measured += 1
		local lines = string.split(text, "\n")
		local width = 0
		for _, line in lines do
			width = math.max(width, #line)
		end
		return roblox.Vector2.new(width * 7, #lines * size)
	end,
})
H.tweens = {}
H.service("TweenService", nil, {
	Create = function(_, inst, info, goal)
		local completed = H.signal()
		local tween = { Completed = completed, inst = inst }
		function tween.Play()
			tween.playing = true
			task.delay(info.Time, function()
				if tween.playing then
					tween.playing = false
					for key, value in goal do
						if H.data[inst] and not H.data[inst].destroyed then
							inst[key] = value
						end
					end
					H.fire(completed, Enum.PlaybackState.Completed)
				end
			end)
		end
		function tween.Cancel()
			if tween.playing then
				tween.playing = false
				H.fire(completed, Enum.PlaybackState.Cancelled)
			end
		end
		return tween
	end,
})
local TextChatService = H.service("TextChatService")
for _, name in { "AbsoluteSize", "AbsolutePosition" } do
	H.classes.GuiObject.props[name] = roblox.Vector2.new(if name == "AbsoluteSize" then 300 else 10, 40)
end
H.classes.ScreenGui = { super = "LayerCollector", events = {}, props = { AbsoluteSize = roblox.Vector2.new(1280, 720), AbsolutePosition = roblox.Vector2.new(0, 0) } }
H.classes.ScrollingFrame = { super = "GuiObject", events = {}, props = { AbsoluteWindowSize = roblox.Vector2.new(300, 100) } }
H.classes.TextChatCommand = { super = "Instance", events = { "Triggered" }, props = {} }
local windows = {}
for _, name in { "ChatWindowConfiguration", "ChatInputBarConfiguration" } do
	local window = H.instance("Folder", name, TextChatService)
	H.data[window].props.Enabled = true
	windows[name] = window
end
H.windows = windows

H.classes.RemoteFunction = { super = "Instance", events = {}, props = { OnServerInvoke = false } }
local focused
function H.methods:CaptureFocus()
	focused = self
	H.emit(self, "Focused")
end
function H.methods:ReleaseFocus()
	if focused == self then
		focused = nil
		H.emit(self, "FocusLost", false)
	end
end
function H.methods:IsFocused()
	return focused == self
end

local count = 0
local loads = {}
-- a new Konsole, as the server or a client sees it
return function(is_server, src)
	src = src or "src"
	loads[src] = loads[src] or H.load(src)
	count += 1
	H.env.server, H.env.client, H.env.studio = is_server, not is_server, false
	if not is_server then
		H.localPlayer = H.services.Players:FindFirstChild("Me") or H.player("Me")
		H.localPlayer.DisplayName = "Me"
		H.services.Players.LocalPlayer = H.localPlayer
		if not H.localPlayer:FindFirstChild("PlayerGui") then
			H.instance("PlayerGui", "PlayerGui", H.localPlayer)
		end
	end
	return H.require(H.build(loads[src], `Konsole{count}`, H.services.ReplicatedStorage))
end
