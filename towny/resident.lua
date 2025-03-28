-- resident class constructor
function towny.resident.new(player)

	local resident = {}
	resident.friends = {}
	setmetatable(resident, towny.resident)
	towny.resident.__index = towny.resident

	resident.name = player:get_player_name()
	resident.nickname = resident.name -- can be changed later by player

	towny.residents[resident.name] = resident
	
	return resident
end

-- resident class constructor for when storage is loaded
function towny.resident.new_from_data(data)

	setmetatable(data, towny.resident)

	towny.residents[data.name] = data
	if data.town_index then
		local town = towny.town_array[data.town_index]
		data.town = town
		data.town_index = nil
		town.members[data.name] = data
	end

	return data
end

minetest.register_on_joinplayer(function(player)
	if not towny.residents[player:get_player_name()] then
		towny.resident.new(player)
	end
end)

