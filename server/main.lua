-- NYRA-I appearance server
local core = exports.core

local function saveAppearance(source, appearanceData)
    local player = core:GetPlayer(source)
    if not player then return false end

    player.appearance = appearanceData
    MySQL.update.await('UPDATE users SET appearance = ? WHERE identifier = ?', {
        json.encode(appearanceData),
        player.identifier,
    })
    return true
end

exports('saveAppearance', saveAppearance)
lib.callback.register('appearance:server:saveAppearance', saveAppearance)

exports('getPedAppearance', function(pedOrSource)
    local src = tonumber(pedOrSource)
    if not src or src <= 0 then
        src = NetworkGetEntityOwner(pedOrSource)
    end
    if src and src > 0 then
        local player = core:GetPlayer(src)
        if player and player.appearance then
            return player.appearance
        end
    end
    local defaultPeds = require '@core.data.default-peds'
    return (defaultPeds and defaultPeds.male) or {}
end)

lib.callback.register('appearance:server:checkAces', function(source)
    return {
        admin = IsPlayerAceAllowed(source, 'admin'),
        customPed = true,
    }
end)

