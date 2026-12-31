--[[ Function for compatibility between resource systems...
- Permission from sva was obtained to add compatibility layer for arcana power system
- Frackin Universe is Creative Common, though i think, like arcana, that there isn't any need to copy anything,
    mostly just making a translation layer from fupower.lua
]]
local cache = {}
targetUse = { -- to be used when the object is on the transmitting end
    frackin = function(entId)
        if not cache[tostring(entId)] then cache[tostring(entId)] = {} end
        if cache[tostring(entId)].useFrackin then return cache[tostring(entId)].useFrackin end -- so that we don't need to recheck objects

        for i, s in pairs(world.getObjectParameter(entId, "scripts", {})) do
            if string.find(s, "fupower.lua") then
                cache[tostring(entId)].useFrackin = true
                break
            end
        end

        if not cache[tostring(entId)].useFrackin then cache[tostring(entId)].useFrackin = false end
        return cache[tostring(entId)].useFrackin
    end,
    arcana = function(entId)
        if not cache[tostring(entId)] then cache[tostring(entId)] = {} end
        if cache[tostring(entId)].useArcana then return cache[tostring(entId)].useArcana end -- so that we don't need to recheck objects
        local r, m = world.sendEntityMessage(entId, "getState")
        if type(r) ~= nil then
            cache[tostring(entId)].useArcana = true
        end

        if not cache[tostring(entId)].useArcana then cache[tostring(entId)].useArcana = false end
        return cache[tostring(entId)].useArcana
    end
}

power = {}
--[[ Arcana ]]
    power.add = function(val) -- the only function that arcana_power.lua call on other objects
        local overflow = d8Object:modiffResource("power", "add", val)
        return overflow
    end

--]]

--[[ FU Power
    power.consume(amount) -- take only number and return a boolean
    power.onNodeConnectionChange
    - power.objectPowerType == 'battery' or 'output' -- might need to make the script spoof the type
    power.getEnergy -- will need to make a spoof power table with spoofier functions...
    power.receivePower(amount) -- take only number and return nothing
    -- see : https://github.com/sayterdarkwynd/FrackinUniverse/blob/master/scripts/fupower.lua
--]] 
--[[ -- disabled as it unfinished
power.init = function()
    if resourcesStorage then
        power.objectPowerType = "battery"
    else
    end
end
power.getEnergy = function()
    if d8Object and d8Object.resource then
        return d8Object:resource("power") or 0
    end
end
targetUseFrackin
--]]