--!strict
--!optimize 2

--[[
	@name suggestions
	@author driftingAurora, dullflowerr, alias; kioukaii
	@time June 12, 2026
]]

--// imports
local Types = require("../../../../types/uiTypes")
type LiveSession = Types.LiveSession

local Imports = {
	Suggest = require("../../motion/suggest"),
    Providers = require("./providers"),
    
	Text = require("../misc/text"),
	View = require("../misc/view"),
}

type Ranked = { text: string, key: string, score: number }

--// locals
-- rankList already normalized both strings. The first literal hit also
-- tells us whether the query fits entirely inside the first word.
local function rankSuggestion(query: string, lower: string): number
	local start, finish = string.find(lower, query, 1, true)
	local score: number

	if lower == query then
		score = 1200
	elseif start and finish then
		local firstWord = string.match(lower, "^(%S+)") or lower
		if firstWord == query then
			score = 1100
		elseif start == 1 then
			score = if finish <= #firstWord then 1000 else 900
		else
			score = if finish <= #firstWord then 650 else 420
		end
	else
		score = Imports.Text.fuzzyScore(query, lower)
		if score <= 0 then
			return 0
		end
	end

	if string.find(lower, " ", 1, true) then
		score -= 80
	end

	return score - math.min(#lower, 80) * 0.2
end

local function compareRanked(a: Ranked, b: Ranked)
	if a.score ~= b.score then
		return a.score > b.score
	end

	if #a.text ~= #b.text then
		return #a.text < #b.text
	end

	return a.key < b.key
end

local function rankList(source: { string }, query: string): { string }
	local ranked: { Ranked } = {}
	local ordered = true
	local seen: { [string]: boolean } = {}

	for _, item in source or {} do
		local itemText = tostring(item)
		local key = string.lower(itemText)

		if itemText ~= "" and not seen[key] then
			seen[key] = true
			local score = if query == "" then 1000 - math.min(#key, 80) * 0.2 else rankSuggestion(query, key)
			if score > 0 then
				local entry: Ranked = { text = itemText, key = key, score = score }
				-- setSuggestions sorts names, so equal-score results can already be in order.
				if ordered and #ranked > 0 and compareRanked(entry, ranked[#ranked]) then
					ordered = false
				end
				table.insert(ranked, entry)
			end
		end
	end

	if not ordered then
		table.sort(ranked, compareRanked)
	end

	local matches = table.create(#ranked) :: { string }

	for index, item in ranked do
		matches[index] = item.text
	end

	return matches
end

local function placeList(session: LiveSession)
	local refs = session.refs
	local useSecondRoot = session.activeChannel == 2 and session.hasSecondChat and session.secondDetached
    
    local root = useSecondRoot and refs.secondRoot or refs.root
	if refs.suggList.Parent == root then
		return
	end

    refs.suggShadow.Parent = root
    refs.suggList.Parent = root
end

--// public api
local Suggestions = {}

function Suggestions.attach(Session: Types.SuggestionsMethods)
	function Session.placeSuggestions(self: LiveSession)
		placeList(self)
	end

	function Session.refreshMeasured(self: LiveSession, channel: number)
        self.refreshMeasuredToken[channel] = (self.refreshMeasuredToken[channel] or 0) + 1
        
        local token = self.refreshMeasuredToken[channel]
        
		task.delay(0.04, function()
            if self.refs and self.refreshMeasuredToken[channel] == token then
                
				self:queueWidthRefresh(channel)
			end
		end)
	end

	function Session.suggestionsFor(self: LiveSession, text: string)
        text = string.lower(Imports.Text.cleanStart(text))
        
		if text == "" then
			return {}
		end

		return rankList(self.suggestionSource, text)
	end

	function Session.resolveSuggestions(self: LiveSession, text: string)
		local focusedChip = self.focusedChip
		local chip = if type(focusedChip) == "function" then focusedChip(self) else self.activeChip

		if chip and type(chip.arg) == "table" then
			local source = Imports.Providers.resolve(chip.arg)

			if text == "" then
				return source, text
			end

			local matches = rankList(source, string.lower(tostring(text or "")))

			if #matches == 0 then
				matches = source
			end

			return matches, text
		end

		local query = string.lower(Imports.Text.cleanStart(text))

		if string.find(query, "%s") then
			return {}, query
		end

		return self:suggestionsFor(query), query
	end

	function Session.hideSuggestions(self: LiveSession)
        local suggList = self.refs.suggList
        
		if typeof(suggList) ~= "Instance" or not suggList:IsA("ScrollingFrame") then
			return
		end

		Imports.View.clearSuggestionConnections(self)
		if not suggList.Visible and #self.currentSuggestions == 0 then
            self.suggestionsHiding = false
            
			if
				typeof(self.refs.suggShadow) == "Instance"
				and self.refs.suggShadow:IsA("ImageLabel")
			then
                self.refs.suggShadow.ImageTransparency = 1
                self.refs.suggShadow.Visible = false
			end
			return
		end

        self.currentSuggestions = {}
        
		self.selectedSuggestion = nil
        self.suggestionsHiding = true
        
        self.suggestToken += 1
		
		Imports.Suggest.hide(self)
	end

	function Session.syncSelection(self: LiveSession)
		local suggList = self.refs.suggList
		if typeof(suggList) ~= "Instance" or not suggList:IsA("ScrollingFrame") then
			return
		end

		local config = self.config
		for _, child in suggList:GetChildren() do
			if not child:IsA("TextButton") then
				continue
			end

			local index = tonumber(string.match(child.Name, "^Sugg_(%d+)$")) or 0
            local selected = self.selectedSuggestion == index

			if child:GetAttribute("Selected") == selected then
				continue
			end

			child:SetAttribute("Selected", selected)

            local label = child:FindFirstChild("Label")
            
			if typeof(label) == "Instance" and label:IsA("TextLabel") then
				label.Font = selected and config.font.title or config.font.body
                local suggestion = child:GetAttribute("SuggestionText")
                
				if type(suggestion) == "string" then
					local richText = Imports.View.richSuggestion(suggestion, self.suggestionQuery, config)
					label.Text = selected and ("<b>" .. richText .. "</b>") or richText
				end
            end
            
            child.BackgroundTransparency = selected and 0.72 or 1
            child.BackgroundColor3 = config.color.suggPanel
			
		end
	end

	function Session.moveSelection(self: LiveSession, delta: number)
		local count = #self.currentSuggestions
		if count == 0 then
			return false
		end

        local current = self.selectedSuggestion or 1
        
		local selected = ((current - 1 + delta) % count) + 1
		self.selectedSuggestion = selected
        self:syncSelection()

		local suggList = self.refs.suggList
		if suggList:IsA("ScrollingFrame") then
			local rowHeight = self.config.panel.suggestionHeight
			local top = 2 + ((selected - 1) * rowHeight)

			local position = suggList.CanvasPosition.Y
			local bottom = top + rowHeight

			if top < position then
				position = top

			elseif bottom > position + suggList.AbsoluteWindowSize.Y then
				position = bottom - suggList.AbsoluteWindowSize.Y
			end

			suggList.CanvasPosition = Vector2.new(0, math.max(0, position))
		end
        
		return true
	end

	function Session.updateSuggestions(self: LiveSession, text: string)
		if not self.isExpanded then
			return
		end

        local suggList = self.refs.suggList
        local config = self.config
        local panel = config.panel
        
		if typeof(suggList) ~= "Instance" or not suggList:IsA("ScrollingFrame") then
			return
		end

		local showing = suggList.Visible and not self.suggestionsHiding
		local list, query = self:resolveSuggestions(text)
		local limit = math.max(0, math.floor(tonumber(panel.maxSuggestions) or 5))
		local count = #list
		local visibleCount = math.min(count, limit)

		if visibleCount == 0 then
			self:hideSuggestions()
			return
		end

        self.suggestionQuery = query
        self.currentSuggestions = table.clone(list)
        
        self.suggestionsHiding = false

        self.selectedSuggestion = 1
        self.suggestToken += 1
        
		-- rows that are shown are used again
		local rows: { TextButton } = {}

		if not showing then
			Imports.View.clearSuggestionConnections(self)
		end

        self:placeSuggestions()

		suggList.CanvasPosition = Vector2.zero
		suggList.CanvasSize = UDim2.fromOffset(0, (count * panel.suggestionHeight) + 4)
        
		for _, child in suggList:GetChildren() do
			if child:IsA("TextButton") then
				if showing and child.LayoutOrder <= count then
					rows[child.LayoutOrder] = child
				else
					child:Destroy()
				end
			end
		end

		local slide = showing and 0 or (config.motion.textSlideOffset or 10)

		for index = 1, count do
			local suggestion = list[index]
			local row = rows[index]

			if row then
				row:SetAttribute("SuggestionText", suggestion)
				row:SetAttribute("Selected", nil)

				continue
			end

			local button = Imports.View.make("TextButton", {
                LayoutOrder = index,
                
				Size = UDim2.new(1, 0, 0, panel.suggestionHeight),
                BackgroundColor3 = config.color.suggPanel,
                
                BackgroundTransparency = 1,
				BorderSizePixel = 0,
                ZIndex = 32,
                
                AutoButtonColor = false,
                
                Name = "Sugg_" .. tostring(index),
                Text = "",
            }, suggList) :: TextButton
            
			Imports.View.corner(button, panel.suggestionRadius or 10)
			button:SetAttribute("SuggestionText", suggestion)

			local label = Imports.View.make("TextLabel", {
                Name = "Label",
                
                Position = UDim2.new(0, config.layout.paddingX, 0, 1 + slide),
                Size = UDim2.new(1, -(config.layout.paddingX * 2), 1, -2),
                
                TextYAlignment = Enum.TextYAlignment.Center,
                TextXAlignment = Enum.TextXAlignment.Left,
                
                TextSize = config.layout.suggTextSize,
                TextColor3 = config.color.suggText,
                Font = config.font.body,
                
                BackgroundTransparency = 1,
                TextTransparency = showing and config.transparency.suggText or 1,
                ZIndex = 33,
				
                Text = Imports.View.richSuggestion(suggestion, query, config),
                RichText = true,
			}, button) :: TextLabel

			table.insert(
                self.suggestionConnections,
                
				button.Activated:Connect(function()
					self:applySuggestion(button:GetAttribute("SuggestionText"))
				end)
			)
			table.insert(
                self.suggestionConnections,
                
				button.MouseEnter:Connect(function()
					self.selectedSuggestion = index
					self:syncSelection()
				end)
			)

			if not showing then
				Imports.Suggest.item(self, label)
			end
		end

		self:syncSelection()
        Imports.Suggest.reveal(self, visibleCount)
        
		task.defer(function()
			self:updateShadows()
		end)
	end

	function Session.applySuggestion(self: LiveSession, rawSuggestion: unknown)
		if type(rawSuggestion) ~= "string" then
			return false
		end
		local suggestion: string = rawSuggestion

		local chip = self:focusedChip()
		if chip and typeof(chip.box) == "Instance" and chip.box:IsA("TextBox") then
            
            chip.box.CursorPosition = #suggestion + 1
            chip.box.Text = suggestion

			local chips = self.channelChips[chip.channel] or {}
            if chip.index < #chips then
				self:focusChip(chip.channel, chip.index + 1)
			else
                self:hideSuggestions()
                
                 chip.box.CursorPosition = #suggestion + 1
                 chip.box:CaptureFocus()
                
			end
			return true
		end

		local channel = self.activeChannel
		local input = self:activeInput()
		if typeof(input) ~= "Instance" or not input:IsA("TextBox") then
			return false
		end

        local newText = suggestion
        
		local schema = type(self.argSchemas) == "table" and self.argSchemas[string.lower(suggestion)]
		local hasArguments = type(schema) == "table" and #schema > 0 and not string.find(suggestion, " ", 1, true)

		if hasArguments then
			self:enterStructured(channel, self:commandContext(newText))

			return true
		end

		input.Text = newText
		input:CaptureFocus()
		input.CursorPosition = #newText + 1

		task.defer(function()
			if typeof(input) == "Instance" and input:IsA("TextBox") and input:IsFocused() then
                input.CursorPosition = #newText + 1
                input.Text = newText
			end
		end)

		return true
	end

	function Session.acceptSuggestion(self: LiveSession)
		local input = self:activeInput()
		if typeof(input) ~= "Instance" or not input:IsA("TextBox") then
			return false
        end
        
		if self.acceptGuard then
			return true
        end
        
		self.acceptGuard = true
		task.defer(function()
			self.acceptGuard = false
		end)

		local suggestion = self.currentSuggestions[self.selectedSuggestion or 1]
		if not suggestion then
			suggestion = (self:resolveSuggestions(input.Text))[1]
        end
        
		if not suggestion then
			return false
		end

		return self:applySuggestion(suggestion)
	end
end

return Suggestions
