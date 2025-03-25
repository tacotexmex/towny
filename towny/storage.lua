function towny.storage_save()
	
	local i, j
	local table_str
	-- pointers
	local res
	local block
	local town

	for _, res in pairs(towny.residents) do

		if res.town then res.town_index = res.town.index end -- keep track of town
		-- no duplicate data or clones of classes
		local res_town = res.town
		res.town = nil
		table_str = minetest.serialize(res)
		towny.storage:set_string("res " .. tostring(res.name), table_str)
		res.town = res_town
		res.town_index = nil
	end
	for i = 1, #towny.town_array do

		town = towny.town_array[i]

		for j = 1, #town.block_array do

			block = town.block_array[j]
			local block_town = block.town
			block.town = nil
			block.town_index = town.index
			table_str = minetest.serialize(block)
			towny.storage:set_string("block " .. tostring(town.index) .. " " .. block.index,
				table_str)
			block.town = block_town
			block.town_index = nil
		end
	
		local town_block_array = town.block_array
		town.block_array = nil
		local town_members = town.members
		town.members = nil
		table_str = minetest.serialize(town)
		towny.storage:set_string("town " .. tostring(town.index), table_str)
		town.block_array = town_block_array
		town.members = town_members
	end
end

-- TODO: make town and resident `new_from_data` functions
-- called just after initialization
function towny.storage_load()
	local i
	local storage_table_fields = towny.storage:to_table().fields
	local res
	local block
	local town
	local table_type

	-- load towns first
	for key, value in pairs(storage_table_fields) do

		table_type = key:match("^[%a]+")

		if table_type == "town" then
			
			town = minetest.deserialize(value)

			local pos = town.pos
			town.pos = vector.new(pos.x, pos.y, pos.z)
			towny.town_array[town.index] = town

			town.block_array = {}
			town.members = {}
		end
	end

	for key, value in pairs(storage_table_fields) do

		table_type = key:match("^[%a]+")

		-- residents
		if table_type == "res" then

			res = minetest.deserialize(value)
			towny.residents[res.name] = res
			
			if res.town_index then

				town = towny.town_array[res.town_index]
				res.town = town
				town.members[res.name] = res
				res.town_index = nil
			end
		end

		-- blocks
		if table_type == "block" then

			block = towny.block.new_from_data(minetest.deserialize(value))
			--block = minetest.deserialize(value)
		end
	end

end

-- delete all data
function towny.delete_all_data()

	-- storage
	local storage_table_fields = towny.storage:to_table().fields
	local table_type
	
	for key, value in pairs(storage_table_fields) do
		towny.storage:set_string(key, "")
	end

	-- memory
	local i
	for res_name, _ in pairs(towny.residents) do
		towny.residents[res_name] = nil
	end
	
	for i = 1, #towny.town_array do
		towny.town_array[i] = nil
	end

	minetest.request_shutdown("All towny data was deleted by towny admin", false, 0)
end

minetest.register_on_mods_loaded(function ()

	print("[towny] Loading towny storage.")
	towny.storage_load()
end)

minetest.register_on_shutdown(function ()

	print("[towny] Saving towny memory to storage.")
	towny.storage_save()
end)

local clock = 0

minetest.register_globalstep(function (dtime)
	clock = clock + dtime
	-- Autosave every x seconds
	if clock > towny.setting_autosave_interval then
		print("[towny] Autosaving towny memory to storage.")
		towny.storage_save()
		clock = 0
	end
end)
