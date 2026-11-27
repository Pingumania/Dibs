local _, ns = ...

ns.ROLL_TYPES = { pass = 0, need = 1, greed = 2 }
ns.ROLL_ORDER = { 'need', 'greed', 'pass' }
ns.ROLL_LABELS = { need = 'Need', greed = 'Greed', pass = 'Pass' }

local rolled = {}

local function OnStartLootRoll(_, rollId)
	local link = GetLootRollItemLink(rollId)
	if not link then
		return
	end

	local _, _, _, quality, bindOnPickUp, canNeed, canGreed = GetLootRollItemInfo(rollId)
	local itemId, _, _, _, _, classId, subclassId = C_Item.GetItemInfoInstant(link)
	local rules = DibsDB.rules
	local action = DibsDB.items[itemId]
		or classId == Enum.ItemClass.Recipe and subclassId ~= Enum.ItemRecipeSubclass.Book and (rules['recipe' .. subclassId] or rules.recipe)
		or ns.CRATES[itemId] and rules.crate
		or ns.WRITS[itemId] and rules.writ
		or rules[(bindOnPickUp and 'bop' or 'boe') .. quality]
	if not action then
		return
	end

	local allowed = action == 'pass'
		or action == 'need' and canNeed
		or action == 'greed' and canGreed
	if not allowed then
		if not canGreed then
			return
		end
		action = 'greed'
	end

	rolled[rollId] = true
	RollOnLoot(rollId, ns.ROLL_TYPES[action])
end

local function OnConfirmRoll(_, rollId, rollType)
	if rolled[rollId] then
		rolled[rollId] = nil
		ConfirmLootRoll(rollId, rollType)
		StaticPopup_Hide('CONFIRM_LOOT_ROLL')
	end
end

function ns:SetEnabled(enabled)
	DibsDB.enabled = enabled
	local registered = ns:IsEventRegistered('START_LOOT_ROLL', OnStartLootRoll)
	if enabled and not registered then
		ns:RegisterEvent('START_LOOT_ROLL', OnStartLootRoll)
		ns:RegisterEvent('CONFIRM_LOOT_ROLL', OnConfirmRoll)
	elseif not enabled and registered then
		ns:UnregisterEvent('START_LOOT_ROLL', OnStartLootRoll)
		ns:UnregisterEvent('CONFIRM_LOOT_ROLL', OnConfirmRoll)
	end
	ns:RefreshConfig()
end

function ns:ParseItem(text)
	local itemId = tonumber(text) or tonumber(text:match('item:(%d+)'))
	return itemId and (C_Item.GetItemInfoInstant(itemId))
end

function ns:AddItem(itemId, action)
	DibsDB.items[itemId] = action or 'greed'
	ns:RefreshConfig()
end

function ns:AddRule(rule)
	DibsDB.rules[rule] = DibsDB.rules[rule] or 'greed'
	ns:RefreshConfig()
end

function ns:OnLoad()
	_G.DibsDB = DibsDB or { enabled = true, items = {} }
	DibsDB.rules = DibsDB.rules or {}
	for itemId, action in next, DibsDB.items do
		if action == 'de' then
			DibsDB.items[itemId] = 'greed'
		end
	end
	if DibsDB.enabled then
		ns:SetEnabled(true)
	end
end

function Dibs_OnAddonCompartmentClick()
	ns:ToggleConfig()
end

function Dibs_OnAddonCompartmentEnter(_, button)
	GameTooltip:SetOwner(button, 'ANCHOR_LEFT')
	GameTooltip:SetText('Dibs')
	GameTooltip:AddLine('Click to configure', 1, 1, 1)
	GameTooltip:Show()
end

function Dibs_OnAddonCompartmentLeave()
	GameTooltip:Hide()
end
