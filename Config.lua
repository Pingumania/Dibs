local _, ns = ...

local TEXTURE_PATH = 'Interface\\AddOns\\Dibs\\Libs\\Huddle\\'
local DIVIDER_ATLAS = 'UI-LFG-DividerLine'
local DIVIDER_GAP = 6

local frame, scrollBox
local ruleGroups, ruleOrder, ruleLabels = {}, {}, {}

local function DefineRule(group, rule, label, menuLabel)
	table.insert(group, { menuLabel, rule })
	table.insert(ruleOrder, rule)
	ruleLabels[rule] = label
end

do
	local group, qualityName, subclassName
	for _, quality in ipairs({ Enum.ItemQuality.Uncommon, Enum.ItemQuality.Rare, Enum.ItemQuality.Epic }) do
		qualityName = ITEM_QUALITY_COLORS[quality].hex .. _G['ITEM_QUALITY' .. quality .. '_DESC'] .. '|r'
		group = { label = qualityName }
		DefineRule(group, 'boe' .. quality, qualityName .. ' BoE', 'BoE')
		DefineRule(group, 'bop' .. quality, qualityName .. ' BoP', 'BoP')
		table.insert(ruleGroups, group)
	end

	local recipeName = C_Item.GetItemClassInfo(Enum.ItemClass.Recipe)
	group = { label = recipeName }
	DefineRule(group, 'recipe', recipeName, ALL)
	for subclassId = 1, 9 do
		subclassName = C_Item.GetItemSubClassInfo(Enum.ItemClass.Recipe, subclassId)
		DefineRule(group, 'recipe' .. subclassId, recipeName .. ': ' .. subclassName, subclassName)
	end
	table.insert(ruleGroups, group)

	group = {}
	DefineRule(group, 'crate', 'Crates', 'Crates')
	DefineRule(group, 'writ', 'Writs', 'Writs')
	table.insert(ruleGroups, group)
end

local function AddRuleMenu(_, root)
	local parent
	local function AddRule(rule)
		ns:AddRule(rule)
	end
	for _, group in ipairs(ruleGroups) do
		parent = group.label and root:CreateButton(group.label) or root
		for _, entry in ipairs(group) do
			parent:CreateButton(entry[1], AddRule, entry[2])
		end
	end
end

local function AddFromCursor()
	local cursorType, itemId = GetCursorInfo()
	if cursorType == 'item' then
		ClearCursor()
		ns:AddItem(itemId)
	end
end

local function CreateRow(row)
	row:EnableMouse(true)
	row:SetScript('OnEnter', function(self)
		if type(self.data) == 'number' then
			GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
			GameTooltip:SetItemByID(self.data)
			GameTooltip:Show()
		end
	end)
	row:SetScript('OnLeave', GameTooltip_Hide)
	row:SetScript('OnReceiveDrag', AddFromCursor)
	row:SetScript('OnMouseUp', AddFromCursor)

	row.Add = CreateFrame('Button', nil, row)
	row.Add:SetSize(24, 24)
	row.Add:SetPoint('LEFT')
	row.Add:SetNormalTexture(TEXTURE_PATH .. 'redbutton-plus')
	row.Add:SetPushedTexture(TEXTURE_PATH .. 'redbutton-plus-pressed')
	row.Add:SetHighlightTexture(TEXTURE_PATH .. 'redbutton-highlight', 'ADD')
	row.Add:SetScript('OnClick', function(self)
		MenuUtil.CreateContextMenu(self, AddRuleMenu)
	end)

	row.Divider = row:CreateTexture(nil, 'ARTWORK')
	row.Divider:SetAtlas(DIVIDER_ATLAS, true)
	row.Divider:SetPoint('LEFT', -4, 0)
	row.Divider:SetPoint('RIGHT', 4, 0)

	row.Icon = row:CreateTexture(nil, 'ARTWORK')
	row.Icon:SetSize(20, 20)
	row.Icon:SetPoint('LEFT')

	row.Remove = CreateFrame('Button', nil, row)
	row.Remove:SetSize(24, 24)
	row.Remove:SetNormalTexture(TEXTURE_PATH .. 'redbutton-exit')
	row.Remove:SetPushedTexture(TEXTURE_PATH .. 'redbutton-exit-pressed')
	row.Remove:SetHighlightTexture(TEXTURE_PATH .. 'redbutton-highlight', 'ADD')
	row.Remove:SetPoint('RIGHT')
	row.Remove:SetScript('OnClick', function()
		row.list[row.data] = nil
		ns:RefreshConfig()
	end)

	row.Dropdown = CreateFrame('DropdownButton', nil, row, 'WowStyle1DropdownTemplate')
	row.Dropdown:SetWidth(100)
	row.Dropdown:SetPoint('RIGHT', row.Remove, 'LEFT', -2, 0)
	row.Dropdown:SetupMenu(function(_, root)
		local function IsSelected(action)
			return row.list[row.data] == action
		end
		local function SetSelected(action)
			row.list[row.data] = action
		end
		for _, action in ipairs(ns.ROLL_ORDER) do
			root:CreateRadio(ns.ROLL_LABELS[action], IsSelected, SetSelected, action)
		end
	end)

	row.Name = row:CreateFontString(nil, 'ARTWORK', 'GameFontHighlight')
	row.Name:SetPoint('RIGHT', row.Dropdown, 'LEFT', -4, 0)
	row.Name:SetJustifyH('LEFT')
	row.Name:SetWordWrap(false)
end

local function InitRow(row, data)
	local isItem = type(data) == 'number'
	local isEntry = isItem or ruleLabels[data] ~= nil
	row.data = data
	row.list = isItem and DibsDB.items or DibsDB.rules
	if not row.Icon then
		CreateRow(row)
	end

	row.Divider:SetShown(data == 'divider')
	row.Icon:SetShown(isItem)
	row.Add:SetShown(data == 'add')
	row.Name:SetShown(data ~= 'divider')
	row.Name:SetPoint('LEFT', data == 'add' and 28 or isItem and 24 or 0, 0)
	row.Dropdown:SetShown(isEntry)
	row.Remove:SetShown(isEntry)

	if data == 'add' then
		row.Name:SetText(NORMAL_FONT_COLOR:WrapTextInColorCode('Add rule'))
	elseif isItem then
		row.Icon:SetTexture(C_Item.GetItemIconByID(data))
		row.Name:SetText(data)
		local item = Item:CreateFromItemID(data)
		item:ContinueOnItemLoad(function()
			if row.data == data then
				row.Name:SetText(item:GetItemLink())
			end
		end)
	elseif isEntry then
		row.Name:SetText(ruleLabels[data])
	end

	if isEntry then
		row.Dropdown:GenerateMenu()
	end
end

local function CreateConfig()
	frame = CreateFrame('Frame', 'DibsFrame', UIParent, 'ButtonFrameTemplate')
	frame:SetSize(380, 420)
	frame:SetFrameStrata('DIALOG')
	frame:EnableMouse(true)
	frame:Hide()
	frame:SetTitle('Dibs')
	ButtonFrameTemplate_HidePortrait(frame)
	ns:SetFrameMoveable(frame)
	table.insert(UISpecialFrames, 'DibsFrame')

	local point = DibsDB.point
	if point then
		frame:SetPoint(point[1], UIParent, point[2], point[3], point[4])
	else
		frame:SetPoint('CENTER')
	end

	frame:HookScript('OnMouseUp', function(self)
		local p, _, relativePoint, x, y = self:GetPoint()
		DibsDB.point = { p, relativePoint, x, y }
		AddFromCursor()
	end)
	frame:SetScript('OnReceiveDrag', AddFromCursor)
	frame:SetScript('OnShow', function()
		ns:RefreshConfig()
	end)

	frame.Enabled = CreateFrame('CheckButton', nil, frame, 'MinimalCheckboxTemplate')
	frame.Enabled:SetPoint('TOPLEFT', 10, -28)
	frame.Enabled:SetScript('OnClick', function(self)
		ns:SetEnabled(self:GetChecked())
	end)

	local label = frame:CreateFontString(nil, 'ARTWORK', 'GameFontNormalSmall')
	label:SetPoint('LEFT', frame.Enabled, 'RIGHT', 2, 0)
	label:SetText('Enabled')

	local input = CreateFrame('EditBox', nil, frame, 'InputBoxInstructionsTemplate')
	input:SetPoint('LEFT', label, 'RIGHT', 16, 0)
	input:SetPoint('RIGHT', -12, 0)
	input:SetPoint('TOP', frame.Enabled, 'TOP', 0, -4)
	input:SetHeight(22)
	input:SetAutoFocus(false)
	input.Instructions:SetPoint('TOPLEFT')
	input.Instructions:SetText('Item link or ID')
	input:SetScript('OnEnterPressed', function(self)
		local itemId = ns:ParseItem(self:GetText())
		if itemId then
			ns:AddItem(itemId)
			self:SetText('')
		end
		self:ClearFocus()
	end)
	hooksecurefunc(ChatFrameUtil, 'InsertLink', function(link)
		if input:HasFocus() then
			input:SetText(link)
		end
	end)

	local hint = frame:CreateFontString(nil, 'ARTWORK', 'GameFontDisableSmall2')
	hint:SetPoint('TOPLEFT', frame.Inset, 'BOTTOMLEFT', 0, 1)
	hint:SetPoint('BOTTOMRIGHT', -6, 4)
	hint:SetTextColor(0.7, 0.7, 0.7)
	hint:SetText('Drop an item onto this window to add it')

	scrollBox = CreateFrame('Frame', nil, frame.Inset, 'WowScrollBoxList')
	local scrollBar = CreateFrame('EventFrame', nil, frame.Inset, 'MinimalScrollBar')
	scrollBar:SetPoint('TOPRIGHT', -6, -4)
	scrollBar:SetPoint('BOTTOMRIGHT', -6, 4)

	local view = CreateScrollBoxListLinearView(4)
	local dividerExtent = C_Texture.GetAtlasInfo(DIVIDER_ATLAS).height + DIVIDER_GAP * 2
	view:SetElementExtentCalculator(function(_, data)
		return data == 'divider' and dividerExtent or 25
	end)
	view:SetElementInitializer('Frame', InitRow)
	ScrollUtil.InitScrollBoxListWithScrollBar(scrollBox, scrollBar, view)

	local topLeft = CreateAnchor('TOPLEFT', frame.Inset, 'TOPLEFT', 6, -4)
	ScrollUtil.AddManagedScrollBarVisibilityBehavior(scrollBox, scrollBar, {
		topLeft,
		CreateAnchor('BOTTOMRIGHT', frame.Inset, 'BOTTOMRIGHT', -22, 4),
	}, {
		topLeft,
		CreateAnchor('BOTTOMRIGHT', frame.Inset, 'BOTTOMRIGHT', -6, 4),
	})
end

function ns:RefreshConfig()
	if not (frame and frame:IsShown()) then
		return
	end

	frame.Enabled:SetChecked(DibsDB.enabled)

	local itemIds = {}
	for itemId in next, DibsDB.items do
		table.insert(itemIds, itemId)
	end
	table.sort(itemIds)

	local rows = { 'add' }
	for _, rule in ipairs(ruleOrder) do
		if DibsDB.rules[rule] then
			table.insert(rows, rule)
		end
	end
	if #itemIds > 0 then
		table.insert(rows, 'divider')
	end
	for _, itemId in ipairs(itemIds) do
		table.insert(rows, itemId)
	end
	scrollBox:SetDataProvider(CreateDataProvider(rows), ScrollBoxConstants.RetainScrollPosition)
end

function ns:ToggleConfig()
	if not frame then
		CreateConfig()
	end
	frame:SetShown(not frame:IsShown())
end
