-- Privileges

minetest.register_privilege("towny", {
	description = "Can create and join towns",
})

minetest.register_privilege("townyadmin", {
	description = "Can administrate other people's towns",
	give_to_singleplayer = false
})

-- API

--[[
-- Send message to all town members who are online
function towny.chat.announce_to_members(town,message)
	local tdata = towny.towns[town]
	if not tdata then return end
	for member in pairs(tdata.members) do
		if minetest.get_player_by_name(member) then
			minetest.chat_send_player(member,message)
		end
	end
end

-- Commands

local function invite_player(town,player,target)
	local utown = towny.get_player_town(player)
	if not utown then
		return false, "You are not in a town."
	end

	if target == player then
		return false, "You cannot invite yourself!"
	end

	if not minetest.get_player_by_name(target) then
		return false, "You can only invite online players to your town."
	end

	local target_town = towny.get_player_town(target)
	if target_town then
		return false, "This player is already in a town!"
	end

	if towny.chat.invites[town.."-"..target] then
		return false, "This player has already been invited to join your town!"
	end

	local tdata = towny.towns[town]

	minetest.chat_send_player(target, ("You have been invited to join town '%s' by %s"):format(tdata.name, player))
	minetest.chat_send_player(target, "You can accept this invite by typing '/town invite accept' or deny '/town invite deny'")

	towny.chat.invites[town.."-"..target] = { rejected = false, town = town, player = target, invited = player }
	return true, ("Player %s has been invited to join your town."):format(target)
end

local function join_town(town,player,from_invite)
	local tdata = towny.towns[town]
	if not tdata then return false, "No such town" end
	if (not from_invite and not tdata.flags['joinable']) then return false, "You cannot join this town." end
	towny.chat.announce_to_members(town, minetest.colorize("#02aacc", ("%s has joined the town!"):format(player)))
	minetest.chat_send_player(player, ("You have successfully joined the town '%s'!"):format(tdata.name))
	tdata.members[player] = {}
	towny.mark_dirty(town,false)
	return true
end

local function invite_respond(player,response)
	local utown = towny.get_player_town(player)
	if utown then
		return false, "You are already in a town."
	end

	for id,data in pairs(towny.chat.invites) do
		if data.player == player then
			if not data.rejected then
				if response == true then
					towny.chat.invites[id] = nil
					return join_town(data.town,player,true)
				else
					towny.chat.invites[id] = { rejected = true }
					return true, "You have rejected the join request."
				end
			end
		end
	end

	return false, "You do not have any pending invites."
end
local function create_towny_help_str()

	local str = ""

	str = str .. "Basic Towny commands\n"
	str = str .. "/town - Show information about your town\n"
	str = str ..  .. b1(" help") .. " [<category>|all] - " .. "Help on commands" .. "\n"
	str = str .. "   Help categories: members,claim,plot,flags" .. "\n"
	str = str .. tmp .. b1(" new") .. " <town name> - " .. "Create a new town at your current position" .. "\n"
	str = str .. tmp .. b1(" info") .. " <town name> - " .. "Show information about another town" .. "\n"
	str = str .. tmp .. b1(" teleport") .. " - " .. "Teleport to the center of your town" .. "\n"
	str = str .. tmp .. b1(" abandon") .. " - " .. "Abandon your town (deleting it)" .. "\n"

	str = str .. g("Help for Towny member management") .. "\n"
	str = str .. tmp .. b1(" invite") .. " <player> - " .. "Invite someone to your town" .. "\n"
	str = str .. tmp .. b1(" kick") .. " <kick> - " .. "Kick someone from your town" .. "\n"
	str = str .. tmp .. b1(" join") .. " <town name> - " .. "Join a town" .. "\n"
	str = str .. tmp .. b1(" leave") .. " - " .. "Leave your current town" .. "\n"		

	str = str .. g("Help for Towny claims") .. "\n"
	str = str .. tmp .. b1(" claim") .. " - " .. "Claim land for your town at your current position" .. "\n"
	str = str .. tmp .. b1(" unclaim") .. " - " .. "Unclaim the currently stood in block" .. "\n"
	str = str .. tmp .. b1(" visualize") .. " - " .. "Display your currently claimed blocks" .. "\n"

	str = str .. g("Help for Towny plots") .. "\n"
	str = str .. tmp .. b1(" plot ") .. "- " .. "Manage plots" .. "\n"
	str = str .. tmp .. b1(" plot ") .. b2("claim") .. " - " .. "Claim this plot" .. "\n"
	str = str .. tmp .. b1(" plot ") .. b2("abandon") .. " - " .. "Abandon this plot" .. "\n"
	str = str .. tmp .. b1(" plot ") .. b2("delete") .. " - " .. "Delete this plot" .. "\n"
	str = str .. tmp .. b1(" plot ") .. b2("flags") .. " - " .. "Display plot flags" .. "\n"
	str = str .. tmp .. b1(" plot ") .. b2("member") .. " add|remove|flags|set <member> [<flag> <value>] - " 
		.. "Plot member management" .. "\n"

	str = str .. g("Help for Towny town flags") .. "\n"
	str = str .. tmp .. b1(" flags") .. " - " .. "Display current town flags" .. "\n"
	str = str .. tmp .. b1(" set") .. " <flag> <value> - " .. "Modify town flags" .. "\n"

	str = str .. g("Available flags for towns:") .. "\n"
	str = str .. table.concat(towny.chat.print_flag_info("    ", towny.flags.town), "\n") .. "\n"
	str = str .. g("Available flags for town members:") .. "\n"
	str = str .. table.concat(towny.chat.print_flag_info("    ", towny.flags.town_member), "\n") .. "\n"
	str = str .. g("Available flags for town plots:") .. "\n"
	str = str .. table.concat(towny.chat.print_flag_info("    ", towny.flags.plot), "\n") .. "\n"
	str = str .. g("Available flags for town plot members:") .. "\n"
	str = str .. table.concat(towny.chat.print_flag_info("    ", towny.flags.plot_member), "\n") .. "\n"

	return str
end
]]--

local function has_flag(bit_mask, flag)
	return bit.band(bit_mask, flag) == flag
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

local function town_on_perms(town, perms)
	town.perms = bit.bor(town.perms, perms)
	for i = 1, #town do
		local block = town[i]
		if block.owner == "" then
			block.perms = bit.bor(block.perms, perms)
		end
	end
end
local function town_off_perms(town, perms)
	town.perms = bit.band(town.perms, bit.bnot(perms))
	for i = 1, #town do
		local block = town[i]
		if block.owner == "" then
			block.perms = bit.band(block.perms, bit.bnot(perms))
		end
	end
end

-- `.. GROUP ..` is lazy
local function town_process_group(GROUP, paramv, town)
	local PERM_GROUP_PLACE = "PERM_" .. GROUP .. "_PLACE"
	local PERM_GROUP_DIG = "PERM_" .. GROUP .. "_DIG"

	if paramv[4] == "on" then
		town_on_perms(town, towny[PERM_GROUP_PLACE] + towny[PERM_GROUP_DIG])
		return true
	end
	if paramv[4] == "off" then
		town_off_perms(town, towny[PERM_GROUP_PLACE] + towny[PERM_GROUP_DIG])
		return true
	end

	if paramv[4] == "place" then
		if paramv[5] == "on" then
			town_on_perms(town, towny[PERM_GROUP_PLACE])
			return true
		end
		if paramv[5] == "off" then
			town_off_perms(town, towny[PERM_GROUP_PLACE])
			return true
		end
	end

	if paramv[4] == "dig" then
		if paramv[5] == "on" then
			town_on_perms(town, towny[PERM_GROUP_DIG])
			return true
		end
		if paramv[5] == "off" then
			town_off_perms(town, towny[PERM_GROUP_DIG])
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

		local mayors_str = ""
		local members_str = ""

		for _, res in pairs(town.members) do
			members_str = members_str .. res.nickname .. " "

			if has_flag(res.flags, towny.RESIDENT_MAYOR) then
				mayors_str = mayors_str .. res.nickname .. " "
			end
		end

		str = str .. town.name .. "\nMayor: ["
		str = str .. mayors_str
		str = str .. "]\nLocation: " .. town.pos:to_string() .. "\nMembers: ["
		str = str .. members_str
		str = str .. "]\nClaimblocks: " .. #town

		str = str .. "\nTown Permissions:\n"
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
		towny.visualize_town(resident)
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
		
		towny.visualize_block(block)
		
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

			local town = towny.town.new(player, paramv[2])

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

		if paramv[2] == "yes" then
			if not has_flag(resident.flags, towny.RESIDENT_MAYOR) then
				return false, "Only mayors can delete their town."
			end

			minetest.chat_send_all(("The town of %s has fallen!"):format(town.name))
			resident.town:delete()

			return true, "You have successfully deleted your town."
		end

		return false, "Warning: this will permanently delete your town. Everything protected will be wilderness. Please run again with 'yes' after the command to confirm."
	end

	if paramv[1] == "set" then
		if not (resident.town.members[player_name] and has_flag(resident.flags, towny.RESIDENT_MAYOR)) then
			return false, "You don't own this town."
		end

		if paramv[2] == "perm" then
			if paramv[3] == "trusted" then
				if town_process_group("TRUSTED", paramv, resident.town) then
					return true
				end
			end
			if paramv[3] == "resident" then
				if town_process_group("RESIDENT", paramv, resident.town) then
					return true
				end
			end
		end
		if paramv[2] == "mayor" then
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
	--[[
	elseif (pr1 == "invite" and not minetest.get_player_by_name(pr2)) then
		return invite_respond(name, (pr2:lower() == "accept" or minetest.is_yes(pr2)))
	elseif pr1 == "join" and not town then
		return join_town(towny.get_town_by_name(pr2), name, false)
	elseif pr1 == "show" or pr1 == "info" then
		if not towny.get_town_by_name(pr2) then
			return false, "No such town."
		end
		town_info = pr2

	-- Town management commands
	local tdata = towny.towns[town]

	elseif param == "leave" then
		return towny.leave_town(name)
	elseif param == "teleport" then
		local portal = tdata.flags['teleport']
		if not portal then portal = tdata.flags['origin'] end
		player:set_pos(portal)
		return true, "Teleporting you to town.."
	elseif param == "unclaim" then
		return towny.abridge_town(nil, name)
	elseif param == "flags" then
		local flags = towny.get_flags(town)
		if flags then
			return towny.chat.send_flags(flags,"Flags of your town")
		end
	elseif (param == "delete" or param == "abandon") or (pr1 == "delete" or pr1 == "abandon") then
		if towny.chat['delete_verify_' .. name] and pr2 == "I WANT TO DELETE MY TOWN" then
			towny.chat['delete_verify_' .. name] = nil
			return towny.delete_town(nil, name)
		else
			towny.chat['delete_verify_' .. name] = true
			minetest.chat_send_player(name, minetest.colorize("#f79204",
				"WARNING! Deleting your town will render ALL of the buildings in it without protection!"))
			return false, "Please run the command again with 'I WANT TO DELETE MY TOWN' in all caps written after it."
		end
	elseif param == "greeting" then
		local tdata = towny.towns[town]
		if not tdata.flags["greeting"] then return false, "This town has no greeting message." end

		return true,
			minetest.colorize("#078e36", ("[%s] "):format(towny.get_full_name(town))) ..
			minetest.colorize("#02aacc", tdata.flags["greeting"])
	elseif pr1 == "kick" then
		return towny.kick_member(town,name,pr2)
	elseif pr1 == "set" then
		local flag, value = string.match(pr2, "^([%a%d_-]+) (.+)$")
		return towny.set_town_flags(nil,name,flag,value)
	elseif pr1 == "member" then
		local action, user = string.match(pr2, "^([%a%d_-]+) (.+)$")
		if action == "kick" then
			return towny.kick_member(town,name,user)
		elseif action == "flags" then
			local mem = tdata.members[user]
			if not mem then
				return false, "No such member of town."
			end
			return towny.chat.send_flags(mem,string.format("Flags of member \"%s\" in town \"%s\"", user, tdata.name))
		elseif action == "set" then
			local target, flag, value = string.match(user, "^([%a%d_-]+) ([%a%d_-]+) (.+)$")
			return towny.set_town_member_flags(nil,name,target,flag,value)
		end
	end

	-- Plot management commands
	if pr1 == "plot" or pr1 == "plots" then
		local pl1, pl2 = string.match(pr2, "^([%a%d_-]+) (.+)$")
		if pr2 == "claim" then
			return towny.claim_plot(nil,name)
		elseif pr2 == "abandon" then
			return towny.abandon_plot(nil,name)
		elseif pr2 == "delete" then
			return towny.delete_plot(nil,name)
		elseif pr2 == "flags" then
			local flags = towny.get_plot_flags(town,nil,name)
			if flags then
				return towny.chat.send_flags(flags,"Flags of this plot")
			else
				return false, "There's no plot here."
			end
		elseif pl1 == "set" and pl2 then
			local flag, value = string.match(pl2, "^([%a%d_-]+) (.+)$")
			return towny.set_plot_flags(nil,name,flag,value)
		elseif pl1 == "member" and pl2 then
			local action, user = string.match(pl2, "^([%a%d_-]+) (.+)$")
			if action == "add" then
				return towny.plot_member(nil,name,user,1)
			elseif action == "remove" or action == "del" or action == "kick" then
				return towny.plot_member(nil,name,user,0)
			elseif action == "set" then
				local target, flag, value = string.match(user, "^([%a%d_-]+) ([%a%d_-]+) (.+)$")
				return towny.set_plot_member_flags(nil,name,target,flag,value)
			end
		end
	elseif pr1 == "invite" and minetest.get_player_by_name(pr2) then
		return invite_player(town,name,pr2)
	end
	]]--

	return false
end})

local function on_perms(block, perms)
	block.perms = bit.bor(block.perms, perms)
end
local function off_perms(block, perms)
	block.perms = bit.band(block.perms, bit.bnot(perms))
end

-- `.. GROUP ..` is lazy
local function process_group(GROUP, paramv, block)
	local PERM_GROUP_PLACE = "PERM_" .. GROUP .. "_PLACE"
	local PERM_GROUP_DIG = "PERM_" .. GROUP .. "_DIG"

	if paramv[4] == "on" then
		on_perms(block, towny[PERM_GROUP_PLACE] + towny[PERM_GROUP_DIG])
		return true
	end
	if paramv[4] == "off" then
		off_perms(block, towny[PERM_GROUP_PLACE] + towny[PERM_GROUP_DIG])
		return true
	end

	if paramv[4] == "place" then
		if paramv[5] == "on" then
			on_perms(block, towny[PERM_GROUP_PLACE])
			return true
		end
		if paramv[5] == "off" then
			off_perms(block, towny[PERM_GROUP_PLACE])
			return true
		end
	end

	if paramv[4] == "dig" then
		if paramv[5] == "on" then
			on_perms(block, towny[PERM_GROUP_DIG])
			return true
		end
		if paramv[5] == "off" then
			off_perms(block, towny[PERM_GROUP_DIG])
			return true
		end
	end

	return false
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

		if not (block.owner == player_name or (block.town.members[player_name] and has_flag(towny.residents[player_name].flags, towny.RESIDENT_MAYOR))) then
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

		towny.visualize_block(block, player_name)
		return true
	end
	return false
end})
