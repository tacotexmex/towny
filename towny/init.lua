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

	-- permission bit flags
	-- groups are who can do things in a towny block,
	-- perms are what they can do
	-- bit flags are assigned later

	-- [group id, ex: `1`] = group name, ex: `"trusted"`
	registered_groups = {},
	-- [perm id, ex: `1`] = perm name, ex: `"place"`
	registered_perms = {},
	-- 2 dimensional array that stores perms.
	-- perm_array[group id][perm id] = permission bit flag
	perm_array = {},

	-- resident bit flags
	RESIDENT_MAYOR = 1,
	RESIDENT_COMAYOR = 2,

	-- town bit flags
	TOWN_OPEN = 1, -- if residents can join a town without invites, off by default

	-- claimblock class, always owned by a town. blocks
	-- can only belong to 1 town. they can be unowned, but can only have 1
	-- owner
	block = {
		perms = 0, -- stores perm bit flags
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
		flags = 0, -- flags bit mask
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
}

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

local perm_def = {NAME = "", name = ""}
local rps = towny.registered_perms
local rgs = towny.registered_groups

function towny.register_perm(name)
	rps[#rps + 1] = name
end
function towny.register_group(name)
	rgs[#rgs + 1] = name
end

towny.register_group("trusted")
towny.register_group("resident")
-- these do nothing right now
towny.register_group("nation")
towny.register_group("ally")

towny.register_group("outsider")

towny.register_perm("place")
towny.register_perm("dig")
towny.register_perm("switch")
towny.register_perm("use")

local bit_flag = 1
local perm_array = towny.perm_array
local i
local j
for i = 1, #rgs do
	perm_array[i] = {}
	towny["GROUP_" .. rgs[i]:upper()] = i

	for j = 1, #rps do
		towny["PERM_" .. rps[j]:upper()] = j

		perm_array[i][j] = bit_flag

		bit_flag = bit.lshift(bit_flag, 1)
	end
end

towny.default_perms =
	perm_array[towny.GROUP_TRUSTED][towny.PERM_PLACE] +
	perm_array[towny.GROUP_TRUSTED][towny.PERM_DIG] +
	perm_array[towny.GROUP_TRUSTED][towny.PERM_SWITCH] +
	perm_array[towny.GROUP_TRUSTED][towny.PERM_USE] +
	perm_array[towny.GROUP_RESIDENT][towny.PERM_PLACE] +
	perm_array[towny.GROUP_RESIDENT][towny.PERM_DIG] +
	perm_array[towny.GROUP_RESIDENT][towny.PERM_SWITCH] +
	perm_array[towny.GROUP_RESIDENT][towny.PERM_USE]

dofile(towny.modpath .. "/resident.lua")
dofile(towny.modpath .. "/block.lua")
dofile(towny.modpath .. "/town.lua")
dofile(towny.modpath .. "/storage.lua")
dofile(towny.modpath .. "/commands.lua")

