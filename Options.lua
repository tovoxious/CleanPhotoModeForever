-- Options panel (Esc > Options > AddOns > Clean Photo Mode)

local ADDON_NAME, ns = ...

local TITLE = "Clean Photo Mode Forever"
-- Shorter name for the entry in Options > AddOns, which has little room.
local CATEGORY_NAME = "Clean Photo Mode"

-- The options canvas is about 665 wide and 600 tall.
local MARGIN = 16
local COLUMN_WIDTH = 304
local COLUMN_GAP = 20
local FULL_WIDTH = COLUMN_WIDTH * 2 + COLUMN_GAP
local DESC_INDENT = 30

-- Entries without a key are section headers.
local LEFT_COLUMN = {
	{ header = "Hide with the UI" },
	{
		key = "nameplates",
		label = "Nameplates",
		desc = "Every nameplate, including the personal resource display, soft-target nameplates and nameplate addons.",
	},
	{
		key = "unitNames",
		label = "Unit names and titles",
		desc = "The floating names, guild names and titles above players, NPCs, pets, minions and totems.",
	},
	{
		key = "chatBubbles",
		label = "Chat bubbles",
		desc = "Say, yell, party and raid speech bubbles, including the ones already on screen.",
	},
	{
		key = "combatText",
		label = "Floating combat text",
		desc = "Damage, healing and threat numbers that pop up in the world.",
	},
	{
		key = "softTargetIcons",
		label = "Soft-target icons",
		desc = "The interact, enemy and friend icons over units and objects. The interact key keeps working.",
	},
}

local RIGHT_COLUMN = {
	{ header = " " }, -- lines the first option up with the left column
	{
		key = "highlights",
		label = "Ground circles and highlights",
		desc = "Quest unit circles, the find-yourself highlight, the obstructed-character silhouette and the motion sickness focal circle.",
	},
	{
		key = "outlines",
		label = "Outlines and loot sparkles",
		desc = "Mouseover and target outlines, and the sparkles on lootable objects.",
	},
	{
		key = "worldFrameAddons",
		label = "Other addon frames in the world",
		desc = "Anything an addon attached to the 3D world instead of the normal UI, such as custom name text or world markers.",
	},
	{ header = "Photo quality" },
	{
		key = "betterScreenshots",
		label = "Better screenshot files",
		desc = "Saves screenshots at the highest JPEG quality while the UI is hidden. The files are larger.",
	},
	{
		key = "graphicsBoost",
		label = "Boost graphics for photos",
		desc = "Raises render scale and any quality setting below its maximum. Works out of combat, with your Toggle User Interface key. Needs a strong graphics card, so expect a lower frame rate until the UI is back.",
	},
}

local INTRO = "Press your |cffffd200Toggle User Interface|r key (|cffffd200Alt-Z|r by default) and everything checked below happens along with it. Press it again and every setting goes back exactly the way you had it."
local FOOTNOTE = "The few settings the game locks during combat catch up when it ends. Anything left over from a crash or reload is restored on your next login. Commands: |cffffd200/cpm|r, |cffffd200/cpm restore|r, |cffffd200/cpm status|r."

function ns.CreateOptionsPanel()
	local db = ns.db
	local panel = CreateFrame("Frame")
	panel.name = CATEGORY_NAME

	local function AddText(font, width, text)
		local fs = panel:CreateFontString(nil, "ARTWORK", font)
		if width then
			fs:SetWidth(width)
		end
		fs:SetJustifyH("LEFT")
		fs:SetText(text)
		return fs
	end

	local title = AddText("GameFontNormalLarge", nil, TITLE)
	title:SetPoint("TOPLEFT", MARGIN, -16)

	local version = AddText("GameFontDisableSmall", nil, "v" .. (C_AddOns.GetAddOnMetadata(ADDON_NAME, "Version") or "?"))
	version:SetPoint("BOTTOMLEFT", title, "BOTTOMRIGHT", 6, 1)

	local intro = AddText("GameFontHighlight", FULL_WIDTH, INTRO)
	intro:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -10)

	local checkboxes = {}

	local function AddCheckbox(opt)
		local cb = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
		cb.Text:SetFontObject("GameFontNormal")
		cb.Text:SetText(opt.label)
		cb:SetScript("OnClick", function(self)
			local checked = self:GetChecked()
			db.options[opt.key] = checked and true or false
			PlaySound(checked and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON or SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_OFF)
		end)
		checkboxes[opt.key] = cb

		local desc = AddText("GameFontHighlightSmall", COLUMN_WIDTH - DESC_INDENT, opt.desc)
		desc:SetPoint("TOPLEFT", cb, "BOTTOMLEFT", DESC_INDENT, 6)
		desc:SetTextColor(0.75, 0.75, 0.75)
		return cb, desc
	end

	-- Each row hangs below the one before it, so wrapped text never overlaps.
	local function AddColumn(rows, x)
		local above, indent = intro, -x
		for _, row in ipairs(rows) do
			if row.header then
				local header = AddText("GameFontNormal", nil, row.header)
				header:SetPoint("TOPLEFT", above, "BOTTOMLEFT", -indent, -14)
				above, indent = header, 0
			else
				local cb, desc = AddCheckbox(row)
				cb:SetPoint("TOPLEFT", above, "BOTTOMLEFT", -indent - 2, -4)
				above, indent = desc, DESC_INDENT - 2
			end
		end
	end
	AddColumn(LEFT_COLUMN, 0)
	AddColumn(RIGHT_COLUMN, COLUMN_WIDTH + COLUMN_GAP)

	local restore = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
	restore:SetSize(200, 24)
	restore:SetPoint("BOTTOMLEFT", panel, "BOTTOMLEFT", MARGIN, 12)
	restore:SetText("Restore held settings now")
	restore:SetScript("OnClick", function()
		ns.ForceRestore()
	end)

	local footnote = AddText("GameFontHighlightSmall", FULL_WIDTH, FOOTNOTE)
	footnote:SetPoint("BOTTOMLEFT", restore, "TOPLEFT", 0, 10)
	footnote:SetTextColor(0.75, 0.75, 0.75)

	local function Refresh()
		for key, cb in pairs(checkboxes) do
			cb:SetChecked(db.options[key])
		end
	end
	panel:SetScript("OnShow", Refresh)
	Refresh()

	-- Called by the Settings panel's "Defaults" button.
	function panel.OnDefault()
		for key, value in pairs(ns.DEFAULTS) do
			db.options[key] = value
		end
		Refresh()
	end

	local category = Settings.RegisterCanvasLayoutCategory(panel, CATEGORY_NAME)
	Settings.RegisterAddOnCategory(category)
	ns.category = category
end

function ns.OpenOptions()
	if InCombatLockdown() then
		ns.Print("the options can't open during combat.")
		return
	end
	if ns.category then
		local id = ns.category.GetID and ns.category:GetID() or ns.category.ID
		Settings.OpenToCategory(id)
	end
end
