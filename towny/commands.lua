-- Privileges

minetest.register_privilege("towny", {
	description = "Can create and join towns",
})

minetest.register_privilege("townyadmin", {
	description = "Can administrate other people's towns",
	give_to_singleplayer = false
})

local function has_flag(bit_mask, flag)
	return bit.band(bit_mask, flag) == flag
end
local function has_any_flags(bit_mask, flags)
	return bit.band(bit_mask, flags) > 0
end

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

-- Commands

minetest.register_chatcommand("townyadmin", {
	description = "Settings for players with the 'townyadmin' priv. Run /townyadmin help for more information.",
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
	description = "View and manage your towny settings Run /towny help for more information.",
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

-- `.. GROUP ..` is lazy
local function process_group(GROUP, paramv, obj)
	local PERM_GROUP_PLACE = "PERM_" .. GROUP .. "_PLACE"
	local PERM_GROUP_DIG = "PERM_" .. GROUP .. "_DIG"

	if paramv[4] == "on" then
		obj:add_perms(towny[PERM_GROUP_PLACE] + towny[PERM_GROUP_DIG])
		return true
	end
	if paramv[4] == "off" then
		obj:remove_perms(towny[PERM_GROUP_PLACE] + towny[PERM_GROUP_DIG])
		return true
	end

	if paramv[4] == "place" then
		if paramv[5] == "on" then
			obj:add_perms(towny[PERM_GROUP_PLACE])
			return true
		end
		if paramv[5] == "off" then
			obj:remove_perms(towny[PERM_GROUP_PLACE])
			return true
		end
	end

	if paramv[4] == "dig" then
		if paramv[5] == "on" then
			obj:add_perms(towny[PERM_GROUP_DIG])
			return true
		end
		if paramv[5] == "off" then
			obj:remove_perms(towny[PERM_GROUP_DIG])
			return true
		end
	end

	return false
end

local function create_perms_str(perms)
	local str = ""
	str = str .. "\nTrusted:\n"
	if has_flag(perms, towny.PERM_TRUSTED_PLACE) then
		str = str .. "p"
	else
		str = str .. "-"
	end
	if has_flag(perms, towny.PERM_TRUSTED_DIG) then
		str = str .. "d"
	else
		str = str .. "-"
	end

	str = str .. "\nResident:\n"
	if has_flag(perms, towny.PERM_RESIDENT_PLACE) then
		str = str .. "p"
	else
		str = str .. "-"
	end
	if has_flag(perms, towny.PERM_RESIDENT_DIG) then
		str = str .. "d"
	else
		str = str .. "-"
	end

	str = str .. "\nOutsider:\n"
	if has_flag(perms, towny.PERM_OUTSIDER_PLACE) then
		str = str .. "p"
	else
		str = str .. "-"
	end
	if has_flag(perms, towny.PERM_OUTSIDER_DIG) then
		str = str .. "d"
	else
		str = str .. "-"
	end

	return str
end

minetest.register_chatcommand("town", {
	description = "Manage your town. Run /town help for more information.",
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

		local str = ""
		local i

		local mayor_str = ""
		local comayors_str = ""
		local members_str = ""

		str = str .. "Open: "
		if has_flag(town.flags, towny.TOWN_OPEN) then
			str = str .. "true"
		else
			str = str .. "false"
		end
		str = str .. ", "
		str = str .. "\n"

		for _, res in pairs(town.members) do
			local display_name = res:get_display_name()
			members_str = members_str .. display_name .. " "

			if has_flag(res.flags, towny.RESIDENT_MAYOR) then
				mayor_str = mayor_str .. display_name .. " "
			end
			if has_flag(res.flags, towny.RESIDENT_COMAYOR) then
				comayors_str = comayors_str .. display_name .. " "
			end
		end

		str = str .. town.name .. "\n"
		str = str .. "Mayor: " .. mayor_str .. " \n"
		str = str .. "Comayor(s): [" .. comayors_str .. "]\n"
		str = str .. "Location: " .. town.pos:to_string() .. "\n"
		str = str .. "Members: [" .. members_str .. "]\n"
		str = str .. "Claimblocks: " .. #town .. "\n"

		str = str .. "Town Permissions:\n"
		str = str .. create_perms_str(town.perms)

		return true, str
	end


	if paramv[1] == "help" then
		-- TODO: help
		return true, "help" --print_help(pr2)
	end

	if paramv[1] == "show" then
		if not resident.town then
			return false, "You have no town to show."
		end
		resident.town:visualize(resident.name)
		return true
	end

	if paramv[1] == "claim" then
		if not resident.town then
			return false, "You don't have a town!"
		end
	
		if towny.get_block_by_pos(player_pos) then

			return false, "This area is already claimed!"
		end

		local block = towny.block.new(player_pos, resident.town)
		
		block:visualize()
		
		return true, 
			"Successfully claimed block " .. block.blockpos:to_string() .. "."
	end

	if paramv[1] == "unclaim" then
		if not resident.town then
			return false, "You don't have a town!"
		end

		local block = towny.get_block_by_pos(player_pos)

		if not block then
			return false, "This area is not claimed."
		end

		if block.is_town_center then
			return false, "You can not unclaim your town center! Try /town delete or move your town center."
		end

		local str = "Unclaimed block " .. block.blockpos:to_string() .. "."
		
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
				return false, "There's already a town named '" .. paramv[2] .. "'."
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
			if paramv[3] == "trusted" then
				if process_group("TRUSTED", paramv, town) then
					return true
				end
			end
			if paramv[3] == "resident" then
				if process_group("RESIDENT", paramv, town) then
					return true
				end
			end
			if paramv[3] == "outsider" then
				if process_group("OUTSIDER", paramv, town) then
					return true
				end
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
					resident.flags = bit.band(resident.flags, bit.bnot(towny.RESIDENT_MAYOR))
					new_mayor.flags = bit.bor(new_mayor.flags, towny.RESIDENT_MAYOR)
					return true
				else
					return false, "There is no player named '" .. paramv[3] .. "'."
				end
			else
				return true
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

		if paramv[2] == "open" then
			town.flags = bit.bxor(town.flags, towny.TOWN_OPEN)
			return true
		end
	end

	if paramv[1] == "invite" then
		town = resident.town
		if not town then
			return false, "You don't have a town!"
		end

		if paramv[2] == "sent" then
			local str = ""
			for _, res in pairs(town.invites) do
				str = str .. "Resident " .. res.name .. ", "
			end
			if str == "" then
				str = "You sent no invites."
			end

			return true, str
		end

		if paramv[2] == "revoke" then
			if paramv[3] then
				if town.invites[paramv[3]] then
					town.invites[paramv[3]] = nil
					return true, "Invite to " .. paramv[3] .. "revoked."
				else
					return false, "You did not invite this player or this player does not exist."
				end
			else
				return false
			end
		end

		local invited_res = towny.residents[paramv[2]]
		if invited_res then
			if invited_res.town then
				return false, invited_res.name .. " is already in a town!"
			end
			if town.invites[invited_res.name] then
				return false, "You have already invited " .. invited_res.name .. "!"
			end

			town.invites[invited_res.name] = invited_res
			return true, "Sent invite to " .. invited_res.name .. "."
		else
			return false, "There is no player named '" .. paramv[2] .. "'."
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
		local str = "You have left the town of " .. town.name .. "."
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
				return true, "Kicked " .. member.name .. " from the town."
			else
				return false, "There is no player named '" .. paramv[2] .. "'."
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

			if paramv[4] == "comayor" then
				if paramv[2] == "add" then
					res.flags = bit.bor(res.flags, towny.RESIDENT_COMAYOR)
					return true
				end
				if paramv[2] == "remove" then
					res.flags = bit.band(res.flags, bit.bnot(towny.RESIDENT_COMAYOR))
					return true
				end
			end
		end
	end

	return false
end})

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
		local str = ""
		str = str .. "Owner: " .. block.owner .. "\n"
		str = str .. "Trusted Players: "
		for name, _ in pairs(block.trusted) do
			str = str .. name .. " "
		end
		str = str .. "\n"

		str = str .. "Block permissions:\n"
		str = str .. create_perms_str(block.perms)

		return true, str
	end

	if paramv[1] == "trusted" then
		local block = towny.get_block_by_pos(player_pos)
		if not block then
			return false, "There is no block here."
		end
		if paramv[2] == "add" then
			if paramv[3] then
				local res = towny.residents[paramv[3]]
				if res then
					block.trusted[res.name] = res
					return true
				else
					return false, "There is no player named '" .. paramv[3] .. "'."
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
					return false, "'" .. paramv[3] .. "' is not on the trusted list."
				end
			end
		end
	end

	if paramv[1] == "set" then
		local block = towny.get_block_by_pos(player_pos)
		if not block then
			return false, "There is no block here."
		end

		if not (block.owner == player_name or (block.town.members[player_name] and has_any_flags(towny.residents[player_name].flags, towny.RESIDENT_MAYOR + towny.RESIDENT_COMAYOR))) then
			return false, "You don't own this block or this town."
		end

		if paramv[2] == "perm" then
			if paramv[3] == "trusted" then
				if process_group("TRUSTED", paramv, block) then
					return true
				end
			end
			if paramv[3] == "resident" then
				if process_group("RESIDENT", paramv, block) then
					return true
				end
			end
			if paramv[3] == "outsider" then
				if process_group("OUTSIDER", paramv, block) then
					return true
				end
			end
		end
		if paramv[2] == "owner" then
			if paramv[3] then
				local res = towny.residents[paramv[3]]
				if res then
					block.owner = res.name
					return true
				else
					return false, "There is no player named '" .. paramv[3] .. "'."
				end
			else
				block.owner = ""
				return true
			end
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
					return true, "You have joined the town of " .. town.name .. "!"
				else
					return false, "There is no town named '" .. paramv[3] .. "'."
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
					return false, "There is no town named '" .. paramv[3] .. "'."
				end
			end
		end
		if paramv[2] == "list" then
			local str = ""
			for i = 1, #towny.town_array do
				local town = towny.town_array[i]
				if town.invites[player_name] then
					str = str .. "The town of " .. town.name .. ", "
				end
			end
			if str == "" then
				str = "You have no invites."
			end
			return true, str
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
				return true, "You have joined the town of " .. town.name .. "!"
			else
				return false, "You have to be invited to this town."
			end
		else
			return false, "There is no town named '" .. paramv[2] .. "'."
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

