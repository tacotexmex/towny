-- A township system for Minetest servers.
-- The MIT License - 2024  Olivia May <olivia.may@tuta.io>

towny.flag_inherit(towny.resident)

-- resident class constructor
function towny.resident.new(player)

	local resident = {}
	setmetatable(resident, towny.resident)
	towny.resident.__index = towny.resident

	resident.name = player:get_player_name()
	resident.nickname = "" -- can be changed later by player
	resident.flags = 0

	towny.residents[resident.name] = resident
	
	return resident
end

-- resident class constructor for when storage is loaded
function towny.resident.new_from_data(data)

	setmetatable(data, towny.resident)

	return data
end

-- get name to be displayed in town screen, etc.
function towny.resident:get_display_name()
	if self.nickname:len() > 0 then
		local name = {}
		name[#name + 1] = self.nickname
		name[#name + 1] = " ("
		name[#name + 1] = self.name
		name[#name + 1] = ")"

		return table.concat(name)
	else
		return self.name
	end
end

minetest.register_on_joinplayer(function(player)
	if not towny.residents[player:get_player_name()] then
		towny.resident.new(player)
	end
end)

