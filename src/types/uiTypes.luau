--!strict
--!optimize 2

--[[
	@name uiTypes
	@author driftingAurora, dullflowerr, alias; kioukaii
	@time June 30, 2026
]]

local Types = require("./sharedTypes")

--// types
export type ResultKind = "text" | "table" | "error" | "warn"

export type RenderResult = {
	rows: { { [string]: any } },
	code: string?,
	ok: boolean,

	columns: { string }?,
	hints: { string }?,
	kind: ResultKind,

	message: string,
	title: string,
	width: string,
}

export type ResultOptions = {
	columns: { string }?,
	message: string?,

	title: string?,
	width: string?,

	hints: { string }?,
	kind: ResultKind?,

	rows: { { [string]: any } }?,
}

export type HistoryItemKind = "cmd" | "ok" | "warn" | "err"

export type HistoryItem = {
	kind: HistoryItemKind,
	wide: boolean?,
	text: string,
}

export type DisplayLine = {
	plain: string,
	chars: number,
	width: number,

	rich: string,
}

export type PlacementPreset =
	"br"
	| "tr"
	| "tl"
	| "bl"
	| "bc"
	| "tc"
	| "bottom center"
	| "bottom right"
	| "bottom left"
	| "top center"
	| "top right"
	| "top left"

export type PanelPosition = UDim2 | PlacementPreset

export type FontGroup = {
	title: Enum.Font,
	body: Enum.Font,
	mono: Enum.Font,
}

export type PanelGroup = {
	addChatCollapsedWidth: number,
	historyChunkLines: number,
	addChatHoverWidth: number,

	historyLineHeight: number,
	suggestionHeight: number,
	hintHeight: number?,
	suggestionRadius: number,

	viewportTopInset: number,
	historyMaxHeight: number,
	position: PanelPosition,
	maxSuggestions: number,

	collapsedWidth: number,
	addChatAssetId: string,
	commandHeight: number,

	suggestionGap: number,
	shadowAssetId: string,
	displayOrder: number,

	arrowAssetId: string,
	outputRadius: number,
	outputWidth: number,

	inputHeight: number,
	wideWidth: number,
	stackGap: number,

	maxWidth: number,
	height: number,
	width: number,
}

export type LayoutGroup = {
	suggTextSize: number,
	hintTextSize: number,
	promptSize: number,

	hintOffsetY: number,
	textSize: number,
	paddingX: number,

	paddingY: number,
	itemGap: number,
}

export type MotionGroup = {
	itemSlideSmoothTime: number,
	collapseSmoothTime: number,
	outputSmoothTime: number,

	expandSmoothTime: number,
	openSlideOffset: number,
	textSlideOffset: number,

	openSmoothTime: number,
	listSmoothTime: number,
	hintSlideTime: number,

	textFadeTime: number,
	exitFadeTime: number,
	hintFadeTime: number,
}

export type InputGroup = {
	activationKeys: { Enum.KeyCode },

	activationPriority: number,
	forceclose: boolean,

	command: string,
	alias: string,
}

export type ColorGroup = {
	successText: Color3,
	shadowColor: Color3,
	successRich: string,

	promptText: Color3,
	inputText: Color3,
	mutedText: Color3,

	errorText: Color3,
	hintGhost: Color3,
	suggPanel: Color3,

	mutedRich: string,
	errorRich: string,
	suggMatch: string,

	warnText: Color3,
	suggText: Color3,
	warnRich: string,

	suggSub: string,
	panel: Color3,
}

export type TransparencyGroup = {
	suggPanel: number,
	suggText: number,
	dimText: number,

	shadow: number,
	panel: number,
	arrow: number,

	text: number,
}

export type CommandsGroup = {
	defaultLimit: number,
	aliases: { [string]: string },
}

export type Config = {
	transparency: TransparencyGroup,
	commands: CommandsGroup,
	motion: MotionGroup,

	layout: LayoutGroup,
	panel: PanelGroup,
	color: ColorGroup,

	input: InputGroup,
	font: FontGroup,
}

export type ConfigOverrides = { [string]: { [string]: any } }

export type Schemas = Types.Schemas
export type MouseUnlockGetter = () -> boolean

export type MouseUnlockSetter = (boolean) -> ()
export type Runner = (string) -> unknown

export type SessionSnapshot = {
	history: { HistoryItem }?,
	secondHistory: { HistoryItem }?,
	commandHistory: { { string } }?,
	hasOutput: boolean?,
	hasSecondOutput: boolean?,
	secondDetached: boolean?,
	hasSecondChat: boolean?,
	activeChannel: number?,
	autoScroll: { boolean }?,
	scroll: { number }?,
	inputText: { string }?,
	width: number?,
	secondPosition: UDim2?,
	position: UDim2?,
}

export type Session = {
	bindSubmit: (Session, (string, number) -> ()) -> (),
	bindCloseRequest: (Session, () -> ()) -> (),

	appendResult: (Session, RenderResult, number, HistoryItem?) -> (),
	restoreSnapshot: (Session, SessionSnapshot?) -> (),
	appendPending: (Session, string, number) -> HistoryItem,

	setSuggestions: (Session, { string }) -> (),
	setSchemas: (Session, Schemas) -> (),

	getCursorTarget: (Session) -> GuiObject?,
	snapshot: (Session) -> SessionSnapshot,

	clear: (Session, number?) -> (),
	closeSecond: (Session) -> (),
	destroy: (Session) -> (),
	focus: (Session) -> (),
}

export type SessionConstructor = (ScreenGui, Config, UDim2?, UDim2?) -> Session?

export type ControllerState = {
	previousMouseBehavior: Enum.MouseBehavior?,
	previousChatWindowEnabled: boolean?,
	previousMouseIconEnabled: boolean?,

	mouseUnlockSet: MouseUnlockSetter?,
	previousChatInputEnabled: boolean?,
	mouseUnlockGet: MouseUnlockGetter?,

	previousMouseUnlocked: boolean?,
	savedSession: SessionSnapshot?,
	session: Session?,

	runner: Runner?,
	gui: ScreenGui?,

	activationKeys: { Enum.KeyCode },
	toggleActionName: string?,

	activationUnlocksMouse: boolean,
	enabled: boolean,
	open: boolean,

	config: Config,

	suggestions: { string },
	schemas: Schemas,
}

export type Controller = ControllerState & {
	writeMouseUnlocked: (Controller, boolean) -> (),
	setChatSuppressed: (Controller, boolean) -> (),

	setMouseUnlocked: (Controller, boolean) -> (),
	readMouseUnlocked: (Controller) -> boolean,

	ensureGui: (Controller) -> ScreenGui?,
	invoke: (Controller, string) -> RenderResult,

	setSuggestions: (Controller, { string }) -> (),
	setSchemas: (Controller, Schemas) -> (),
	bindRun: (Controller, Runner?) -> (),

	toggle: (Controller) -> (),
	focus: (Controller) -> (),
	clear: (Controller) -> (),

	show: (Controller) -> (),
	hide: (Controller) -> (),

	setActivationKeys: (Controller, { Enum.KeyCode }) -> (),
	getCursorTarget: (Controller) -> GuiObject?,
	setEnabled: (Controller, boolean) -> (),

	setMouseUnlockDriver: (Controller, MouseUnlockGetter?, MouseUnlockSetter?) -> (),
	setActivationUnlocksMouse: (Controller, boolean) -> (),
	destroy: (Controller) -> (),
}

export type ViewProperties = { [string]: any }
export type ViewMake = <T>(className: string, props: ViewProperties?, parent: Instance?) -> T

export type TargetChanged = (UDim2) -> ()
export type DragMoved = () -> ()

export type DraggingBinding = {
	setEnabled: (boolean) -> (),
	setPosition: (UDim2) -> (),
}

export type SessionRefs = {
	[string]: any,

	secondCommandRow: ScrollingFrame,
	secondDragging: DraggingBinding,
	mainDragging: DraggingBinding,

	secondCommandText: TextLabel,
	SecondPlaceholder: TextLabel,

	secondHistoryContent: Frame?,
	SecondArrowIcon: ImageLabel,
	secondPillCorner: UICorner,

	commandRow: ScrollingFrame,
	suggList: ScrollingFrame,
	secondShadow: ImageLabel,

	addChatPill: TextButton,
	addChatIcon: ImageLabel,
	stackShadow: ImageLabel,

	SecondInputBox: TextBox,
	SecondPrompt: TextLabel,
	addChatText: TextLabel,

	pillShadow: ImageLabel,
	suggShadow: ImageLabel,
	commandText: TextLabel,

	Placeholder: TextLabel,
	historyContent: Frame?,
	ArrowIcon: ImageLabel,

	pillCorner: UICorner,
	SecondHintRow: Frame,
	pillBtn: TextButton,

	pillPad: UIPadding,
	secondRoot: Frame,

	secondPill: Frame,
	InputBox: TextBox,
	Prompt: TextLabel,

	HintRow: Frame,
	root: Frame,

	pill: Frame,
}

export type HintChip = {
	arg: Types.Argument,
	name: TextLabel,

	frame: Frame,
	box: TextBox,
}

export type ActiveHintChip = {
	arg: Types.Argument,
	channel: number,

	index: number,
	box: TextBox,
}

export type FormatterColors = { [string]: string }
export type FormatterRows = { { [string]: any } }

export type EaseGroup = {
	direction: Enum.EasingDirection,
	style: Enum.EasingStyle,
	soft: Enum.EasingStyle,
}

export type ScrollState = {
	target: number,
	tween: Tween?,
}

export type Client = Controller

-- Internal state shared by the session and its UI mixins.
export type Argument = Types.Argument
export type CommandContext = {
	trailingSpace: boolean,
	hasArgs: boolean,
	tokens: { string },
	activeIndex: number,
	argMode: boolean,
	command: string?,
	glued: string?,
	word: string,
	args: { Argument },
}

export type SessionState = {
	refs: SessionRefs,
	config: Config,
	connections: { RBXScriptConnection },
	onCloseRequest: (() -> ())?,
	onSubmit: ((string, number) -> ())?,

	activeChannel: number,
	isDestroying: boolean,
	isExpanded: boolean,
	isClosing: boolean,
	hasOutput: boolean,
	hasSecondOutput: boolean,
	hasSecondChat: boolean,
	secondClosingToAdd: boolean,
	secondDetached: boolean,
	addChatHover: boolean,
	placeholderVisible: { boolean? },

	argSchemas: Schemas,
	activeChip: ActiveHintChip?,
	clearedArgument: TextBox?,
	hintToken: number,
	hintKey: { string? },
	hintConnections: { { RBXScriptConnection } },
	channelChips: { { HintChip } },
	commandWord: { string? },
	structured: { boolean },

	history: { HistoryItem },
	secondHistory: { HistoryItem },
	historyDirty: { boolean },
	historyVersion: { number },
	renderedVersion: { number },
	lineCache: { { DisplayLine } },
	measuredLineHeight: number?,
	commandHistory: { { string } },
	commandHistoryIndex: { number? },
	recallingCommand: { boolean? },
	commandDraft: { string? },

	suggestionSource: { string },
	suggestionConnections: { RBXScriptConnection },
	currentSuggestions: { string },
	selectedSuggestion: number?,
	suggestionsHiding: boolean,
	suggestionQuery: string,
	suggestToken: number,
	acceptGuard: boolean?,

	autoScroll: { boolean },
	savedScroll: { number },
	scrollSyncToken: { number },
	syncingScroll: { boolean? },
	refreshMeasuredToken: { number },
	rootPosition: UDim2?,
	secondRootPosition: UDim2?,
	layoutTargetWidth: number?,
	secondLayoutTargetWidth: number?,
	secondShadowHiding: boolean,
	stackShadowHiding: boolean,
	widthRefreshToken: number,
	secondWidthRefreshToken: number,
	restoredWidth: number?,
	queuedWidth: number?,
	secondQueuedWidth: number?,
	layoutSeq: number,
}

export type HintsMethods = {
	setSchemas: (LiveSession, Schemas) -> (),
	commandContext: (LiveSession, string) -> CommandContext,
	clearHintChips: (LiveSession, number) -> (),
	hideHints: (LiveSession, number?) -> (),
	styleChips: (LiveSession, number) -> (),
	renderHints: (LiveSession, number, { Argument }) -> (),
	focusedChip: (LiveSession) -> ActiveHintChip?,
	revealHints: (LiveSession, number) -> (),
	showHints: (LiveSession, number, CommandContext) -> (),
	focusChip: (LiveSession, number, number) -> (),
	moveArgument: (LiveSession, number, boolean?) -> boolean,
	ensureStructured: (LiveSession, number) -> (),
	enterStructured: (LiveSession, number, CommandContext) -> (),
	releaseActiveChip: (LiveSession, number) -> (),
	exitStructured: (LiveSession, number) -> (),
	assembleCommand: (LiveSession, number) -> string,
	markCommandValidity: (LiveSession, number, string) -> (),
	onCommandText: (LiveSession, number, string) -> (),
}

export type PanelMethods = {
	channelState: (LiveSession, number) -> ({ HistoryItem }, ScrollingFrame?, TextLabel?),
	markHistoryDirty: (LiveSession, number) -> (),
	saveScroll: (LiveSession) -> (),
	historyLines: (LiveSession, number) -> { DisplayLine },
	lineHeight: (LiveSession) -> number,
	rawHistoryHeight: (LiveSession, number) -> number,
	historyLimit: (LiveSession, number) -> number,
	historyHeight: (LiveSession, number) -> number,
	visibleLineRange: (LiveSession, number, number?) -> (number, number),
	renderHistory: (LiveSession, number) -> (),
	syncScroll: (LiveSession, number) -> (),
	syncScrollSoon: (LiveSession, number, number?) -> (),
	historyWidth: (LiveSession, number) -> number,
	contentWidth: (LiveSession, number) -> number,
	activeWidth: (LiveSession, number?) -> number,
	syncWidths: (LiveSession, number) -> (),
	syncSecondWidth: (LiveSession, number) -> (),
	queueWidthRefresh: (LiveSession, number?) -> (),
	queueVisibleWidthRefresh: (LiveSession, number?) -> (),
	mainHeight: (LiveSession) -> number,
	secondHeight: (LiveSession) -> number,
	stackExtra: (LiveSession) -> number,
	addChatWidth: (LiveSession, number?) -> number,
	setAddChatHover: (LiveSession, boolean) -> (),
	updateShadows: (LiveSession) -> (),
	layoutStack: (LiveSession, number?, number?) -> (),
}

export type SuggestionsMethods = {
	placeSuggestions: (LiveSession) -> (),
	refreshMeasured: (LiveSession, number) -> (),
	suggestionsFor: (LiveSession, string) -> { string },
	resolveSuggestions: (LiveSession, string) -> ({ string }, string),
	hideSuggestions: (LiveSession) -> (),
	syncSelection: (LiveSession) -> (),
	moveSelection: (LiveSession, number) -> boolean,
	updateSuggestions: (LiveSession, string) -> (),
	applySuggestion: (LiveSession, unknown) -> boolean,
	acceptSuggestion: (LiveSession) -> boolean,
}

export type SessionMethods = {
	activeInput: (LiveSession) -> TextBox?,
	bindSubmit: (LiveSession, (string, number) -> ()) -> (),
	bindCloseRequest: (LiveSession, () -> ()) -> (),
	setSuggestions: (LiveSession, { string }) -> (),
	setPlaceholder: (LiveSession, number, boolean) -> (),
	pushCommandHistory: (LiveSession, number, string) -> (),
	recallCommand: (LiveSession, number) -> boolean,
	submit: (LiveSession, number?) -> (),
	expand: (LiveSession) -> (),
	collapse: (LiveSession) -> (),
	focus: (LiveSession) -> (),
	getCursorTarget: (LiveSession) -> GuiObject?,
	clear: (LiveSession, number?) -> (),
	closeSecond: (LiveSession) -> (),
	snapshot: (LiveSession) -> SessionSnapshot,
	restoreSnapshot: (LiveSession, SessionSnapshot?) -> (),
	appendPending: (LiveSession, string, number) -> HistoryItem,
	appendResult: (LiveSession, RenderResult, number, HistoryItem?) -> (),
	destroy: (LiveSession) -> (),
}

export type SessionClass = HintsMethods & PanelMethods & SuggestionsMethods & SessionMethods & {
	__index: SessionClass,
	new: (ScreenGui, Config, UDim2?, UDim2?) -> LiveSession?,
}
export type LiveSession = SessionState & SessionClass

return {}
