-- resident class constructor
function towny.resident.new(player)

	local resident = {}
	setmetatable(resident, towny.resident)
	towny.resident.__index = towny.resident

	resident.name = player:get_player_name()
	resident.nickname = resident.name -- can be changed later by player

	towny.residents[resident.name] = resident
	
	return resident
end

minetest.register_on_joinplayer(function(player)
	if not towny.residents[player:get_player_name()] then
		towny.resident.new(player)
	end
end)

