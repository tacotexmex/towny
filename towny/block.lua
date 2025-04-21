local function has_flag(bit_mask, flag)
	return bit.band(bit_mask, flag) == flag
end
local function has_any_flags(bit_mask, flags)
	return bit.band(bit_mask, flags) > 0
end

-- block class constructor
function towny.block.new(pos, town)
	
	local block = {}
	block.trusted = {}
	setmetatable(block, towny.block)

	town[#town + 1] = block
	block.index = #town

	-- + 0.5 because edges of nodes sometimes get floored to the block
	-- behind it
	block.blockpos = vector.new(math.floor((pos.x + 0.5)/ 16),
		math.floor((pos.y + 0.5)/ 16),
		math.floor((pos.z + 0.5)/ 16))
	block.pos_min = vector.new(block.blockpos.x * 16,
		block.blockpos.y * 16,
		block.blockpos.z * 16)

	block.town = town

	block.perms = town.perms

	return block
end

-- block class constructor for when storage is loaded
function towny.block.new_from_data(data)

	setmetatable(data, towny.block)
	
	data.blockpos = vector.new(data.blockpos.x, data.blockpos.y, data.blockpos.z)
	data.pos_min = vector.new(data.pos_min.x, data.pos_min.y, data.pos_min.z)

	return data
end

-- block class destructor
function towny.block:delete()

	towny.array_remove(self.town, self.index)
	self = nil
end

-- Visualize a block
function towny.block:visualize(player_name)
	
	local i
	for i = 0, 15 do
	
		-- sides
		
		minetest.add_particle({
			pos = vector.add(
				self.pos_min,
				vector.new(0, i, 0)
			),
			expirationtime = 10,
			size = 10,
			texture = "towny_block_visual.png",
			playername = player_name,
		})
		minetest.add_particle({
			pos = vector.add(
				vector.new(self.pos_min.x + 15, self.pos_min.y, self.pos_min.z),
				vector.new(0, i, 0)
			),
			expirationtime = 10,
			size = 10,
			texture = "towny_block_visual.png",
			playername = player_name,
		})
		minetest.add_particle({
			pos = vector.add(
				vector.new(self.pos_min.x + 15, self.pos_min.y, self.pos_min.z + 15),
				vector.new(0, i, 0)
			),
			expirationtime = 10,
			size = 10,
			texture = "towny_block_visual.png",
			playername = player_name,
		})
		minetest.add_particle({
			pos = vector.add(
				vector.new(self.pos_min.x, self.pos_min.y, self.pos_min.z + 15),
				vector.new(0, i, 0)
			),
			expirationtime = 10,
			size = 10,
			texture = "towny_block_visual.png",
			playername = player_name,
		})
	end
end

function towny.block:add_perms(perms)
	self.perms = bit.bor(self.perms, perms)
end
function towny.block:remove_perms(perms)
	self.perms = bit.band(self.perms, bit.bnot(perms))
end

-- Test to see if a position is in a block, return block
function towny.get_block_by_pos(pos)

	local block
	local town
	
	for i = 1, #towny.town_array do
		town = towny.town_array[i]

		for j = 1, #town do
			block = town[j]
			-- `- 0.5` and `+ 15.5` because we're checking the edge of the node
			if pos.x >= block.pos_min.x - 0.5 and
				pos.x <= block.pos_min.x + 15.5 and
				pos.y >= block.pos_min.y - 0.5 and
				pos.y <= block.pos_min.y + 15.5 and
				pos.z >= block.pos_min.z - 0.5 and
				pos.z <= block.pos_min.z + 15.5 then

				return block
			end
		end
	end

	return nil
end

local flags = towny.RESIDENT_MAYOR + towny.RESIDENT_COMAYOR
local function is_violation(block, player, perm)
	local name = player:get_player_name()
	local is_trusted = false
	local is_member = false
	local perm_array = towny.perm_array

	if block.owner == name or (block.town.members[name] and has_any_flags(towny.residents[name].flags, flags)) then
		return false
	end

	local trusted
	if next(block.trusted) == nil then
		trusted = block.town.trusted
	else
		trusted = block.trusted
	end
	if trusted[name] then
		is_trusted = true
		if has_flag(block.perms, perm_array[towny.GROUP_TRUSTED][perm]) then
			return false
		end
	end

	if block.town.members[name] then
		is_member = true
		if has_flag(block.perms, perm_array[towny.GROUP_RESIDENT][perm]) then
			return false
		end
	end

	-- TODO: more groups
	if not (is_trusted or is_member) then
		if has_flag(block.perms, perm_array[towny.GROUP_OUTSIDER][perm]) then
			return false
		end
	end

	return true
end

-- WIP: i'm trying to implement plot groups and permissions
minetest.register_on_mods_loaded(function()
	for nodename, nodedef in pairs(minetest.registered_nodes) do
		local old_on_place = nodedef.on_place
		local old_can_dig = nodedef.can_dig
		minetest.override_item(nodename, {
			on_place = 
function(itemstack, placer, pointed_thing)
	
	local pos = minetest.get_pointed_thing_position(pointed_thing, true)
	local block = towny.get_block_by_pos(pos)
	if block then
		if is_violation(block, placer, towny.PERM_PLACE) then
			return nil
		end
	end

	return old_on_place(itemstack, placer, pointed_thing)
end

		})
		if old_can_dig then
			minetest.override_item(nodename, {
				can_dig =
function(pos, player)
	local block = towny.get_block_by_pos(pos)
	if block then
		return not is_violation(block, player, towny.PERM_DIG)
	end
	return old_can_dig(pos, player)
end
			})
		else
			minetest.override_item(nodename, {
				can_dig =
function(pos, player)
	local block = towny.get_block_by_pos(pos)
	if block then
		return not is_violation(block, player, towny.PERM_DIG)
	end
	return true
end
			})
		end
	end
end)

