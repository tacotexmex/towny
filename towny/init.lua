-- A township system for Minetest servers.
-- The MIT License - 2019  Evert "Diamond" Prants <evert@lunasqu.ee>

-- TODO: Economy
-- TODO: Refactor towns, settings, and mapsblocks
-- TODO: plots

-- `towny` namespace
towny = {
	modpath = minetest.get_modpath(minetest.get_current_modname()),

	-- settings

	-- min distance in mapblocks from town center (16x16x16 nodes)
	setting_town_distance =
		tonumber(minetest.settings:get('towny_distance')) or 4,
	-- prevent protectors from other mods being placed in a town
	setting_prevent_protector = minetest.settings:get_bool(
		'towny_prevent_protector', true),
	-- must be invited to towns / nations
	setting_invite = minetest.settings:get_bool('towny_invite', true),
	setting_vertical_towns = 
		minetest.settings:get_bool('towny_vertical_towns', false),
	setting_autosave_interval = 
		tonumber(minetest.settings:get(
		'towny_autosave_interval')) or 900,
	setting_economy = false,

	-- block permission bit flags
	-- groups are who can do things in a towny block,
	-- perms are what they can do
	
	-- trusted group, trusted players for a town or block
	PERM_TRUSTED_PLACE = 1, -- place nodes
	PERM_TRUSTED_DIG = 2, -- remove nodes
	-- = 4, -- open formspecs, use chests,
	-- = 8, -- open doors, flip switches,
	-- = 16, -- place boats, minecarts, use tools	
	-- resident, members of the town
	PERM_RESIDENT_PLACE = 32,
	PERM_RESIDENT_DIG = 64,
	-- 128,
	-- 256,
	-- 512,
	-- 1024,
	-- TODO: nations
	-- nation
	-- ally
	-- outsider -- everyone else
	
	-- resident bit flags
	RESIDENT_MAYOR = 1,

	-- claimblock class, always owned by a town. blocks
	-- can only belong to 1 town. they can be unowned, but can only have 1
	-- owner
	block = {
		perms = 0, -- stores perms for each group
		index = 0, -- index in town's `block_array`
		name = "",
		town = nil, -- town, pointer to owner town
		is_town_center = false,
		blockpos = {}, -- vector, block position
		pos_min = {}, -- vector, min pos
		owner = "", -- player who owns the block. all blocks start unowned
		trusted = {}, -- key = resident name, value = resident
	},

	-- TODO: plots
	
	-- Town class, can be nationless, can only belong to 1 nation
	town = {
		-- [1] [2] [3]... block array, towns keep track of blocks
		index = 0, -- index in `towny.town_array`
		--center_block = nil, -- block, town center block
		name = "",
		members = {}, -- resident table, key = name
		pos = {}, -- vector, for spawning (teleporting)
		trusted = {}, -- key = resident name, value = resident
		perms = 0, -- default perms for new blocks
		invites = {}, -- resident, invites to towns
	},

	-- resident class, can be townless, residents can only belong to 1
	-- town and only 1 nation, but can own multiple blocks
	resident = {
		nickname = "", -- changeable name
		name = "", -- minetest name ex. 'singleplayer'
		town = nil, -- town, resident town
		flags = 0, -- resident flags, ex: mayor
	},

	-- array of all current towns
	town_array = {},
	-- key = resident name, value = data
	residents = {},
	
	storage = minetest.get_mod_storage(),

	-- economy
	--eco     = {},
	
	--chat    = {
	--	chatmod = minetest.settings:get_bool('towny_chat', true),
	--	invite  = minetest.settings:get_bool('towny_invite', true),
	--	invites = {},
	--},
	
	--town_levels = {
	--	{
	--		members = 0,
	--		name_tag = 'Ruins',
	--		mayor_tag = 'Spirit',
	--		claimblocks = 1,
	--	}, {
	--		members = 1,
	--		name_tag = 'Settlement',
	--		mayor_tag = 'Hermit',
	--		claimblocks = 16,
	--	}, {
	--		members = 2,
	--		name_tag = 'Hamlet',
	--		mayor_tag = 'Chief',
	--		claimblocks = 32,
	--	}, {
	--		members = 6,
	--		name_tag = 'Village',
	--		mayor_tag = 'Baron Von',
	--		claimblocks = 96,
	--	}, {
	--		members = 10,
	--		name_tag = 'Town',
	--		mayor_tag = 'Viscount',
	--		claimblocks = 160,
	--	}, {
	--		members = 14,
	--		name_tag = 'Large Town',
	--		mayor_tag = 'Count Von',
	--		claimblocks = 224,
	--	}, {
	--		members = 20,
	--		name_tag = 'City',
	--		mayor_tag = 'Earl',
	--		claimblocks = 320,
	--	}, {
	--		members = 24,
	--		name_tag = 'Large City',
	--		mayor_tag = 'Duke',
	--		claimblocks = 384,
	--	}, {
	--		members = 28,
	--		name_tag = 'Metropolis',
	--		mayor_tag = 'Lord',
	--		claimblocks = 448,
	--	}
	--},

	-- TODO: refactor or remove flags
	--
	--flags = {
	--	town = {
	--		['town_build'] =        {"boolean", "lets everyone build in unplotted town claims"},
	--		['plot_build'] =        {"boolean", "lets everyone build in unowned town plots"},
	--		['plot_member_build'] = {"boolean", "if false, plot members don't have build rights to plots by default"},
	--		['teleport'] =          {"vector",  "town teleport point"},
	--		['pvp'] =               {"boolean", "players can fight in the town if true, ignores server pvp settings"},
	--		['plot_pvp'] =          {"boolean", "default plot pvp setting. defaults to false"},
	--		['joinable'] =          {"boolean", "if true, anyone can join this town. defaults to false"},
	--		['greeting'] =          {"string",  "town's greeting message"},
	--		['tax'] =               {"number",  "how much each member has to pay each day to stay in town"},
	--		['mayor'] =             {"member",  "town's mayor"},
	--		['bank'] =              {"number",  "town's treasury", false},
	--		['claim_blocks'] =      {"number",  "town's bonus claim blocks", false},
	--		['origin'] =            {"vector",  "town's center position, set at town creation", false},
	--	},
	--	town_member = {
	--		['town_build'] =   {"boolean", "member can build in unplotted town claims"},
	--		['claim_create'] = {"boolean", "member can claim land for the town"},
	--		['claim_delete'] = {"boolean", "member can abandon claim blocks"},
	--		['plot_create'] =  {"boolean", "member can create plots"},
	--		['plot_delete'] =  {"boolean", "member can delete plots"},
	--	},
	--	plot = {
	--		['teleport'] =  {"vector",   "plot's teleport point"},
	--		['pvp'] =       {"boolean",  "players can fight here if true, ignores server pvp settings"},
	--		['cost'] =      {"number",   "plot cost (only with economy)"},
	--		['claimable'] = {"boolean",  "is this plot available for claiming. if cost is more than 0, require payment"},
	--		['greeting'] =  {"string",   "plot's greeting message (defaults to \"{owner}'s Plot\"/\"Unclaimed Plot\")"},
	--	},
	--	plot_member = {
	--		['plot_build'] = {"boolean", "member can build on plot. defaults to 'plot_member_build' town flag"},
	--		['build']      = "plot_build",
	--	},
	--},
}

towny.default_perms =
	towny.PERM_TRUSTED_PLACE + towny.PERM_TRUSTED_DIG +
	towny.PERM_RESIDENT_PLACE + towny.PERM_RESIDENT_DIG

towny.block.__index = towny.block
towny.town.__index = towny.town
towny.resident.__index = towny.resident

function towny.array_remove(array, index)
	table.remove(array, index)
	local i
	for i = index, #array do
		array[i].index = array[i].index - 1
	end
end

-- use the players head, not their feet.
function towny.get_player_pos(player)
	local minetest_pos = player:get_pos()
	local pos = minetest_pos:copy()
        pos.y = pos.y + 1.5
        return pos
end

dofile(towny.modpath .. "/resident.lua")
dofile(towny.modpath .. "/block.lua")
dofile(towny.modpath .. "/town.lua")
dofile(towny.modpath .. "/storage.lua")
dofile(towny.modpath .. "/commands.lua")
