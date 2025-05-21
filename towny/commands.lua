-- A township system for Minetest servers.
-- The MIT License - 2019  Evert "Diamond" Prants <evert@lunasqu.ee>
-- The MIT License - 2024  Olivia May <olivia.may@tuta.io>

-- Privileges

minetest.register_privilege("towny", {
	description = "Has access to towny mod features.",
})

minetest.register_privilege("townyadmin", {
	description = "Can administrate other people's towns",
	give_to_singleplayer = false
})

local has_flag = towny.has_flag
local has_any_flags = towny.has_any_flags

-- get parameter count `paramc`, and array of parameter strings `paramv`
local function get_paramc_and_paramv(str)
	local paramc = 0
	local paramv = {}
	local index
	local i = 1

	while true do
		-- find index of ' ' space character, stop when no match
		index = string.find(str, ' ', i, true)
		paramc = paramc + 1
		if index then
			paramv[paramc] = string.sub(str, i, index - 1)
			i = index + 1
		else 
			paramv[paramc] = string.sub(str, i)
			break
		end
	end

	return paramc, paramv
end

local function process_group(group_id, paramv, obj)
	local group = towny.perm_array[group_id]
	local rps = towny.registered_perms
	local all_group_perms = towny.all_group_perms_array[group_id]

	if paramv[4] == "on" then
		obj:add_perms(all_group_perms)
		return true
	end
	if paramv[4] == "off" then
		obj:remove_perms(all_group_perms)
		return true
	end

	for i = 1, #rps do
		if paramv[4] == rps[i] then
			if paramv[5] == "on" then
				obj:add_perms(group[i])
				return true
			end
			if paramv[5] == "off" then
				obj:remove_perms(group[i])
				return true
			end
		end
	end

	return false
end

local function process_perm(perm_id, paramv, obj)
	local pa = towny.perm_array
	local rgs = towny.registered_groups
	local all_perm_perms = towny.all_perm_perms_array[perm_id]

	if paramv[4] == "on" then
		obj:add_perms(all_perm_perms)
		return true
	end
	if paramv[4] == "off" then
		obj:remove_perms(all_perm_perms)
		return true
	end

	for i = 1, #rgs do
		if paramv[4] == rgs[i] then
			if paramv[5] == "on" then
				obj:add_perms(pa[i][perm_id])
				return true
			end
			if paramv[5] == "off" then
				obj:remove_perms(pa[i][perm_id])
				return true
			end
		end
	end

	return false
end

local function process_perm_command(paramv, obj)
	local rg = towny.registered_groups
	local rp = towny.registered_perms

	if paramv[3] == "on" then
		obj:add_perms(towny.ALL_PERMS)
		return true
	end
	if paramv[3] == "off" then
		obj:remove_perms(towny.ALL_PERMS)
		return true
	end

	local i
	for i = 1, #rg do
		if paramv[3] == rg[i] then
			if process_group(i, paramv, obj) then
				return true
			end
		end
	end
	for i = 1, #rp do
		if paramv[3] == rp[i] then
			if process_perm(i, paramv, obj) then
				return true
			end
		end
	end

	return false
end

local function first_to_upper(str)
    return (str:gsub("^%l", string.upper))
end

local function create_perms_str(perms)
	local str = {}

	for i = 1, #towny.registered_groups do
		str[#str + 1] = first_to_upper(towny.registered_groups[i])
		str[#str + 1] = "\n"
		for j = 1, #towny.registered_perms do
			if has_flag(perms, towny.perm_array[i][j]) then
				str[#str + 1] = towny.registered_perms[j]:sub(1, 1)
			else
				str[#str + 1] = "-"
			end
		end
		str[#str + 1] = "\n"
	end
	return table.concat(str)
end

local function create_town_info_str(town)
	local str = {}

	local mayor_str = ""
	local comayors_str = {}
	local members_str = {}
	local trusted_str = {}

	str[#str + 1] = town.name
	str[#str + 1] = "\n"

	for fname, fvalue in pairs(towny.registered_town_flags) do
		str[#str + 1] = first_to_upper(fname) 
		str[#str + 1] = ": "
		if has_flag(town.flags, fvalue) then
			str[#str + 1] = "true"
		else
			str[#str + 1] = "false"
		end
		str[#str + 1] = ", "
	end
	str[#str + 1] = "\n"

	for _, res in pairs(town.members) do
		local display_name = res:get_display_name()
		members_str[#members_str + 1] = display_name

		if has_flag(res.flags, towny.RESIDENT_MAYOR) then
			mayor_str = display_name
		end
		if has_flag(res.flags, towny.RESIDENT_COMAYOR) then
			comayors_str[#comayors_str + 1] = display_name
		end
	end

	for name, _ in pairs(town.trusted) do
		trusted_str[#trusted_str + 1] = name
	end

	str[#str + 1] = "Mayor: "
	str[#str + 1] = mayor_str
	str[#str + 1] = "\n"
	str[#str + 1] = "Comayor(s): ["
	str[#str + 1] = table.concat(comayors_str, " ")
	str[#str + 1] = "]\n"
	str[#str + 1] = "Location: "
	str[#str + 1] = town.pos:to_string()
	str[#str + 1] = "\n"
	str[#str + 1] = "Members: ["
	str[#str + 1] = table.concat(members_str, " ")
	str[#str + 1] = "]\n"
	str[#str + 1] = "Trusted: ["
	str[#str + 1] = table.concat(trusted_str, " ")
	str[#str + 1] = "]\n"
	str[#str + 1] = "Claimblocks: "
	str[#str + 1] = #town
	str[#str + 1] = "\n"

	str[#str + 1] = "Town Permissions:\n"
	str[#str + 1] = create_perms_str(town.perms)

	return table.concat(str)
end

-- Commands

minetest.register_chatcommand("townyadmin", {
	params = "[delete]",
	description = "Advanced settings for towny admins. (WIP)",
	privs = {townyadmin = true},
	func =

function (player_name, params)

	local player = minetest.get_player_by_name(player_name)
	if not player then return false, "Can't run command on behalf of offline player." end

	local paramc, paramv = get_paramc_and_paramv(params)

	if paramv[1]:len() == 0 then
		-- TODO: towny info
		return true, "townyadmin"
	end

	if paramv[1] == "delete" then

		-- 'delete I WANT TO DELETE ALL TOWNY DATA' is 8 words
		if paramc > 7 then
			if paramv[2] == "I" and
				paramv[3] == "WANT" and
				paramv[4] == "TO" and
				paramv[5] == "DELETE" and
				paramv[6] == "ALL" and
				paramv[7] == "TOWNY" and
				paramv[8] == "DATA" then

				towny.delete_all_data()
				return true, "Deleted all towny data..."
			end
		end

		return false, "WARNING: This will PERMANENTLY DELETE ALL TOWNY DATA for this server! The data would be wiped and the server would shut down. Please run this command again with 'I WANT TO DELETE ALL TOWNY DATA' without the ' quotes in all caps typed after it."
	end

	return false
end})

minetest.register_chatcommand("towny", {
	params = "",
	description = "View and manage your towny settings. (WIP)",
	privs = {towny = true},
	func =

function (player_name, params)

	local player = minetest.get_player_by_name(player_name)
	if not player then return false, "Can't run command on behalf of offline player." end

	local paramc, paramv = get_paramc_and_paramv(params)

	if paramv[1]:len() == 0 then
		-- TODO: towny info
		return true, "towny"
	end

	return false
end})

local function get_registered_names_params_str(registered_names)
	local str = {}
	local i
	for i = 1, #registered_names do
		str[#str + 1] = registered_names[i]
	end

	return table.concat(str, " | ")
end

local function get_perm_params_str()
	local perms_params_str = get_registered_names_params_str(towny.registered_perms)
	local groups_params_str = get_registered_names_params_str(towny.registered_groups)

	return table.concat({"(on | off) | ((",
		perms_params_str,
		" (on | off) | (",
		groups_params_str,
		" on | off)) | ((",
		groups_params_str,
		" (on | off) | (",
		perms_params_str,
		" on | off))"})
end

local function get_registered_flags_params_str(registered_names)
	local str = {}
	local name
	for name, _ in pairs(registered_names) do
		str[#str + 1] = name
	end

	return table.concat(str, " | ")
end

minetest.register_chatcommand("town", {
	params = table.concat({"[<town> | (show [<town>]) | here | spawn | claim | unclaim | (new <town name>) | delete | (set (perm ",
		get_perm_params_str(),
		") | (mayor <name>) | spawn | homeblock | (name <town name>)) | (toggle ",
		get_registered_flags_params_str(towny.registered_town_flags),
		") | (invite <name> | sent | (revoke <name>)) | leave | (kick <name>) | (trust add | remove <name>)]"}),
	description = "Town commands. View other's towns, manage your town, or make your own town.",
	privs = {towny = true},
	func =

function (player_name, params)

	local player = minetest.get_player_by_name(player_name)
	if not player then
		return false, "Can't run command on behalf of offline player."
	end

	local player_pos = towny.get_player_pos(player)

	local paramc, paramv = get_paramc_and_paramv(params)
	local resident = towny.residents[player_name]

	if paramv[1]:len() == 0 then
		local town = resident.town
		if not town then
			return false, "You are not currently in a town."
		end

		return true, create_town_info_str(town)
	end


	if paramv[1] == "help" then
		-- TODO: help
		return true, "help" --print_help(pr2)
	end

	if paramv[1] == "show" then
		local town
		if paramv[2] then
			town = towny.get_town_by_name(paramv[2])
			if town then
				town:visualize(resident.name)
				return true
			else
				return true, table.concat({"There is no town named '", paramv[2], "'."})
			end
		end

		if not resident.town then
			return false, "You have no town to show."
		end
		resident.town:visualize(resident.name)
		return true
	end

	if paramv[1] == "claim" then
		local town = resident.town
		if not town then
			return false, "You don't have a town!"
		end

		if towny.get_block_by_pos(player_pos) then

			return false, "This area is already claimed!"
		end

		if not towny.settings.vertical_towns then
		local block = towny.exists_block_at_x_z(player_pos)
		if block then
			if town ~= block.town then
				return false, "There is already a town above or below here."
			end
		end
		end

		-- check if the new block would border the town
		if not towny.pos_borders_townblock(player_pos, town) then
			return false, "You are too far away from your town."
		end

		local block = towny.block.new(player_pos, town)

		block:visualize(player_name)

		return true, table.concat({"Successfully claimed block ", block.blockpos:to_string(), "."})
	end

	if paramv[1] == "unclaim" then
		if not resident.town then
			return false, "You don't have a town!"
		end

		local block = towny.get_block_by_pos(player_pos)

		if not block then
			return false, "This area is not claimed."
		end

		if block.town ~= resident.town then
			return false, "You cannot unclaim another town's block!"
		end

		if has_flag(block.flags, towny.BLOCK_HOMEBLOCK) then
			return false, "You can not unclaim your homeblock! Try /town delete or move your homeblock."
		end

		local str = table.concat({"Unclaimed block ", block.blockpos:to_string(), "."})

		block:delete()

		return true, str 
	end

	if paramc > 1 then
		if paramv[1] == "new" then

			if resident.town then
				return false, "You're already in a town!" 
			end

			if towny.get_block_by_pos(player_pos) then

				return false, "There's already a town here!"
			end

			if towny.get_town_by_name(paramv[2]) then
				return false, table.concat({"There's already a town named '", paramv[2], "'."})
			end

			local ta = towny.town_array
			for i = 1, #ta do
				local homeblock_pos = ta[i].homeblock.blockpos
				if towny.get_distance(homeblock_pos, towny.get_blockpos(player_pos)) <= towny.settings.town_distance then
					return false, "You are too close to another town's homeblock."
				end
			end

			if not towny.settings.vertical_towns then
			local block = towny.exists_block_at_x_z(player_pos)
			if block then
				if resident.town ~= block.town then
					return false, "There is already a town above or below here."
				end
			end
			end

			local town = towny.town.new(player, paramv[2])
			town:visualize(player_name)

			minetest.chat_send_all(("%s has started a new town called '%s'!"):format(player_name,
				town.name))

			return true, "Your town has successfully been founded!"
		end
	end

	if paramv[1] == "delete" then

		local town = resident.town
		if not town then
			return false, "You don't have a town!"
		end

		if not has_flag(resident.flags, towny.RESIDENT_MAYOR) then
			return false, "Only mayors can delete their town."
		end

		if paramv[2] == "yes" then
			minetest.chat_send_all(("The town of %s has fallen!"):format(town.name))
			resident.town:delete()

			return true, "You have successfully deleted your town."
		end

		return false, "Warning: this will permanently delete your town. Everything protected will be wilderness. Please run again with 'yes' after the command to confirm."
	end

	if paramv[1] == "set" then
		local town = resident.town
		if not town then
			return false, "You don't have a town!"
		end

		if not (town.members[player_name] and has_any_flags(resident.flags, towny.RESIDENT_MAYOR + towny.RESIDENT_COMAYOR)) then
			return false, "You don't own this town."
		end

		if paramv[2] == "perm" then
			if process_perm_command(paramv, town) then
				return true
			end
		end
		if paramv[2] == "mayor" then
			if has_flag(resident.flags, towny.RESIDENT_COMAYOR) then
				return false, "You can't change the mayor as a comayor!"
			end
			if paramv[3] then
				local new_mayor = towny.residents[paramv[3]]
				if new_mayor then
					if not resident.town.members[paramv[3]] then
						return false, paramv[3] .. " is not a member of your town."
					end
					resident:remove_flag(towny.RESIDENT_MAYOR)
					new_mayor:add_flag(towny.RESIDENT_MAYOR)
					return true
				else
					return false, table.concat({"There is no player named '", paramv[3], "'."})
				end
			else
				return true
			end
		end
		if paramv[2] == "spawn" then
			local pos = player:get_pos():copy()
			local block = towny.get_block_by_pos(pos)
			if not block or not has_flag(block.flags, towny.BLOCK_HOMEBLOCK) then
				return false, "You can't set your town spawn outside your homeblock."
			end
			if block.town ~= resident.town then
				return false, "This isn't your town!"
			end

			town.pos = pos
			town.look_vertical = player:get_look_vertical()
			town.look_horizontal = player:get_look_horizontal()
			return true
		end
		if paramv[2] == "homeblock" then

			local pos = player:get_pos():copy()
			local block = towny.get_block_by_pos(pos)
			if not block then
				return false, "There is no block here."
			end
			if block.town ~= resident.town then
				return false, "This isn't your town!"
			end

			local town = block.town

			for i = 1, #town do
				if has_flag(town[i].flags, towny.BLOCK_HOMEBLOCK) then
					town[i]:remove_flag(towny.BLOCK_HOMEBLOCK)
					break
				end
			end

			block:add_flag(towny.BLOCK_HOMEBLOCK)
			town.homeblock = block
			town.pos = pos
			town.look_vertical = player:get_look_vertical()
			town.look_horizontal = player:get_look_horizontal()
			return true
		end
		if paramv[2] == "name" then
			if paramv[3] then
				if towny.get_town_by_name(paramv[3]) then
					return false, "There is already a town with this name."
				end
				town.name = paramv[3]
				return true
			else
				return false, "Name cannot be blank."
			end
		end
	end

	if paramv[1] == "toggle" then
		town = resident.town
		if not town then
			return false, "You don't have a town!"
		end

		if not (town.members[player_name] and has_any_flags(resident.flags, towny.RESIDENT_MAYOR + towny.RESIDENT_COMAYOR)) then
			return false, "You don't own this town."
		end

		if paramv[2] then
			local flag = towny.registered_town_flags[paramv[2]]
			if flag then
				town:toggle_flag(flag)
				return true
			end
		end
	end

	if paramv[1] == "invite" then
		town = resident.town
		if not town then
			return false, "You don't have a town!"
		end

		if paramv[2] == "sent" then
			local str = {}
			for _, res in pairs(town.invites) do
				str[#str + 1] = table.concat({"Resident ", res.name})
			end
			if #str == 0 then
				str = {"You sent no invites."}
			end

			return true, table.concat(str, ", ")
		end

		if paramv[2] == "revoke" then
			if paramv[3] then
				if town.invites[paramv[3]] then
					town.invites[paramv[3]] = nil
					return true, table.concat({"Invite to ", paramv[3], "revoked."})
				else
					return false, "You did not invite this player or this player does not exist."
				end
			else
				return false
			end
		end

		if not paramv[2] then
			return false
		end

		local invited_res = towny.residents[paramv[2]]
		if invited_res then
			if invited_res.town then
				return false, invited_res.name .. " is already in a town!"
			end
			if town.invites[invited_res.name] then
				return false, table.concat({"You have already invited ", invited_res.name, "!"})
			end

			town.invites[invited_res.name] = invited_res
			return true, table.concat({"Sent invite to ", invited_res.name, "."})
		else
			return false, table.concat({"There is no player named '", paramv[2], "'."})
		end
	end

	if paramv[1] == "leave" then
		local town = resident.town
		if not town then
			return false, "You don't have a town!"
		end

		if has_flag(resident.flags, towny.RESIDENT_MAYOR) then
			return false, "The mayor can't leave their town, try giving the mayorship to another player or deleting the town."
		end

		-- keep owned blocks
		local str = table.concat({"You have left the town of ", town.name, "."})
		town:remove_resident(resident)
		return true, str
	end

	if paramv[1] == "kick" then
		local town = resident.town

		if not has_any_flags(resident.flags, towny.RESIDENT_MAYOR + towny.RESIDENT_COMAYOR) then
			return false, "Only mayors can kick residents."
		end

		if paramv[2] then
			local member = town.members[paramv[2]]
			if member then
				town:remove_resident(member)
				return true, table.concat({"Kicked " .. member.name, " from the town."})
			else
				return false, table.concat({"There is no player named '", paramv[2], "'."})
			end
		end
	end
	if paramv[1] == "rank" then
		local town = resident.town

		if not town then
			return false, "You don't have a town!"
		end

		if not has_any_flags(resident.flags, towny.RESIDENT_MAYOR + towny.RESIDENT_COMAYOR) then
			return false, "Only mayors or comayors can set ranks!"
		end

		-- paramv[2] is "add" or "remove"
		if paramv[3] then
			if paramv[3] == resident.name and has_flag(resident.flags, towny.RESIDENT_MAYOR) then
				return false, "You are the mayor. There's no need to rank yourself!"
			end

			local res = town.members[paramv[3]]

			if not res then
				return false, paramv[3] .. " is not in your town."
			end

			if paramv[4] then
				local flag = towny.registered_resident_flags[paramv[4]]
				if flag then
				if paramv[2] == "add" then
					res:add_flag(flag)
					return true
				elseif paramv[2] == "remove" then
					res:remove_flag(flag)
					return true
				end
				end
			end
		end
	end

	if paramv[1] == "here" then
		local block = towny.get_block_by_pos(player_pos)
		if block then
			return true, create_town_info_str(block.town)
		else
			return true, "There is no town here."
		end
	end

	if paramv[1] == "spawn" then
		local town = resident.town
		if not town then
			return false, "You don't have a town!"
		end

		player:set_pos(town.pos)
		player:set_look_vertical(town.look_vertical)
		player:set_look_horizontal(town.look_horizontal)
		return true
	end

	if paramv[1] == "trust" then
		local town = resident.town
		if not town then
			return false, "You don't have a town!"
		end
		if not (town.members[player_name] and has_any_flags(resident.flags, towny.RESIDENT_MAYOR + towny.RESIDENT_COMAYOR)) then
			return false, "You don't own this town."
		end

		if paramv[2] == "add" then
			if paramv[3] then
				local res = towny.residents[paramv[3]]
				if res then
					town.trusted[res.name] = res
					return true
				else
					return false, table.concat({"There is no player named '", paramv[3], "'."})
				end
			end
		end
		if paramv[2] == "remove" then
			if paramv[3] then
				local res = town.trusted[paramv[3]]
				if res then
					town.trusted[res.name] = nil
					return true
				else
					return false, table.concat({"'", paramv[3], "' is not on the trusted list."})
				end
			end
		end
	end


	-- always have this code last
	local town = towny.get_town_by_name(paramv[1])
	if town then
		return true, create_town_info_str(town)
	else
		return false, table.concat({"There's no town named '", paramv[1], "'."})
	end

	return false
end})

local function has_block_access(block, player_name)
	return (block.owner == player_name or (block.town.members[player_name] and has_any_flags(towny.residents[player_name].flags, towny.RESIDENT_MAYOR + towny.RESIDENT_COMAYOR)))
end

minetest.register_chatcommand("plot", {
	description = "Manage your town blocks. Run /plot help for more information.",
	privs = {towny = true},
	func =

function (player_name, params)

	local player = minetest.get_player_by_name(player_name)
	if not player then
		return false, "Can't run command on behalf of offline player."
	end

	local player_pos = towny.get_player_pos(player)

	local paramc, paramv = get_paramc_and_paramv(params)
	local resident = towny.residents[player_name]

	if paramv[1]:len() == 0 then
		local block = towny.get_block_by_pos(player_pos)
		if not block then
			return false, "There is no block here."
		end
		local str = {}
		str[#str + 1] = "Name: "
		str[#str + 1] = block.name
		str[#str + 1] = "\n"
		str[#str + 1] = "Owner: "
		str[#str + 1] = block.owner
		str[#str + 1] = "\n"
		str[#str + 1] = "Trusted Players: ["
		local trusted_str = {}
		for name, _ in pairs(block.trusted) do
			trusted_str[#trusted_str + 1] = name
		end
		str[#str + 1] = table.concat(trusted_str, " ")
		str[#str + 1] = "]\n"

		str[#str + 1] = "Block permissions:\n"
		str[#str + 1] = create_perms_str(block.perms)

		return true, table.concat(str)
	end

	if paramv[1] == "trust" then
		local block = towny.get_block_by_pos(player_pos)
		if not block then
			return false, "There is no block here."
		end
		if block.owner == "" then
			return false, "This block is unowned."
		end
		if block.owner ~= player_name then
			return false, "You don't own this block."
		end

		if paramv[2] == "add" then
			if paramv[3] then
				local res = towny.residents[paramv[3]]
				if res then
					block.trusted[res.name] = res
					return true
				else
					return false, table.concat({"There is no player named '", paramv[3], "'."})
				end
			end
		end
		if paramv[2] == "remove" then
			if paramv[3] then
				local res = block.trusted[paramv[3]]
				if res then
					block.trusted[res.name] = nil
					return true
				else
					return false, table.concat({"'", paramv[3], "' is not on the trusted list."})
				end
			end
		end
	end

	if paramv[1] == "set" then
		local block = towny.get_block_by_pos(player_pos)
		if not block then
			return false, "There is no block here."
		end

		if not has_block_access(block, player_name) then
			return false, "You don't own this block or this town."
		end

		if paramv[2] == "perm" then
			if process_perm_command(paramv, block) then
				return true
			end
		end
		if paramv[2] == "owner" then
			if paramv[3] then
				local res = towny.residents[paramv[3]]
				if res.name == block.owner then
					return false, res.name .. " already owns this plot."
				end

				if res then
					block:set_owner(res.name)
					return true
				else
					return false, table.concat({"There is no player named '", paramv[3], "'."})
				end
			else
				block:set_owner("")
				return true
			end
		end
		if paramv[2] == "name" then
			if paramv[3] then
				block.name = paramv[3]
			else
				block.name = ""
			end
			return true
		end
	end

	if paramv[1] == "show" then
		local block = towny.get_block_by_pos(player_pos)
		if not block then
			return false, "There is no block here."
		end

		block:visualize(player_name)
		return true
	end

	if paramv[1] == "forsale" or paramv[1] == "fs" then
		local block = towny.get_block_by_pos(player_pos)
		if not has_block_access(block, player_name) then
			return false, "You don't own this block or this town."
		end
		if block.owner ~= "" and block.owner ~= player_name then
			return false, "You can't set someone else's plot for sale. Try '/plot evict' first."
		end

		block:add_flag(towny.BLOCK_FORSALE)
		return true
	end

	if paramv[1] == "notforsale" or paramv[1] == "nfs" then
		local block = towny.get_block_by_pos(player_pos)
		if not has_block_access(block, player_name) then
			return false, "You don't own this block or this town."
		end
		if block.owner ~= "" and block.owner ~= player_name then
			return false, "You can't set someone else's plot for sale. Try '/plot evict' first."
		end

		block:remove_flag(towny.BLOCK_FORSALE)
		return true
	end

	if paramv[1] == "claim" then
		local block = towny.get_block_by_pos(player_pos)
		if not has_flag(block.flags, towny.BLOCK_FORSALE) then
			return false, "This plot is not for sale!"
		end
		if towny.is_protection_violation(block, player, towny.PERM_BUY) then
			return false, "You aren't allowed to buy this plot."
		end
		if block.owner == player_name then
			return false, "You can't buy your own plot from yourself!"
		end

		-- TODO: economy
		block:remove_flag(towny.BLOCK_FORSALE)
		block:set_owner(player_name)
		return true
	end

	if paramv[1] == "unclaim" then
		local block = towny.get_block_by_pos(player_pos)
		if block.owner ~= player_name then
			return false, "You don't own this plot."
		end
		block:set_owner("")
		return true
	end

	if paramv[1] == "evict" then
		local block = towny.get_block_by_pos(player_pos)

		if not (block.town.members[player_name] and has_any_flags(resident.flags, towny.RESIDENT_MAYOR + towny.RESIDENT_COMAYOR)) then
			return false, "You don't own this town."
		end
		if block.owner == "" then
			return false, "This plot is unowned."
		end

		block:set_owner("")
		return true
	end

	return false
end})

minetest.register_chatcommand("resident", {
	description = "Resident commands. Run /resident help for more information.",
	privs = {towny = true},
	func =

function (player_name, params)
	local player = minetest.get_player_by_name(player_name)
	if not player then
		return false, "Can't run command on behalf of offline player."
	end

	local player_pos = towny.get_player_pos(player)

	local paramc, paramv = get_paramc_and_paramv(params)
	local resident = towny.residents[player_name]

	if paramv[1] == "invite" then
		if resident.town then
			return false, "You're already in a town!"
		end
		if paramv[2] == "accept" then
			if paramv[3] then
				local town = towny.get_town_by_name(paramv[3])
				if town then
					if not town.invites[player_name] then
						return false, "You were not invited to this town."
					end

					town:add_resident(resident)
					town.invites[player_name] = nil
					return true, table.concat({"You have joined the town of ", town.name, "!"})
				else
					return false, table.concat({"There is no town named '", paramv[3], "'."})
				end
			end
		end
		if paramv[2] == "deny" then
			if paramv[3] then
				local town = towny.get_town_by_name(paramv[3])
				if town then
					if not town.invites[player_name] then
						return false, "You were not invited to this town."
					end

					town.invites[player_name] = nil
					return true, "You have denied the invite."
				else
					return false, table.concat({"There is no town named '", paramv[3], "'."})
				end
			end
		end
		if paramv[2] == "list" then
			local str = {}
			for i = 1, #towny.town_array do
				local town = towny.town_array[i]
				if town.invites[player_name] then
					str[#str + 1] = table.concat({"The town of ", town.name})
				end
			end
			if #str == 0 then
				str = {"You have no invites."}
			end
			return true, table.concat(str, ", ")
		end
	end
	if paramv[1] == "join" then
		if resident.town then
			return false, "You're already in a town!"
		end
		local town = towny.get_town_by_name(paramv[2])
		if town then
			if has_flag(town.flags, towny.TOWN_OPEN) then
				town:add_resident(resident)
				return true, table.concat({"You have joined the town of ", town.name, "!"})
			else
				return false, "You have to be invited to this town."
			end
		else
			return false, table.concat({"There is no town named '", paramv[2], "'."})
		end
	end

	if paramv[1] == "set" then
		if paramv[2] == "nickname" then
			if paramv[3] then
				resident.nickname = paramv[3]
			else
				resident.nickname = ""
			end
			return true
		end
	end

	return false
end})

