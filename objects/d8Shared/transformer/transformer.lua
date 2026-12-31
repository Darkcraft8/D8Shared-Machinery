--[[
    
]]
require("/shared/darkcraft8/indev/object/parts/general.lua")
require("/shared/darkcraft8/indev/object/parts/craft.lua")
-- Vanilla Callback, override those if your using the premade script as base through the `require` function
local keepInv, keepRes
function init()
    keepInv = world.getObjectParameter(entity.id(), "keepInventory", false)
    keepRes = world.getObjectParameter(entity.id(), "keepResources", false)
    d8Object.entityId = entity.id()
end

function update(dt) 
    d8_transmitter.update(dt) 
end

function uninit()
end

function die() 
    d8Object:dropObject(keepInv, keepRes)
end

-- Transmitter Functions --
d8_transmitter = d8_transmitter or {}

d8_transmitter.update = function(dt)
    d8_transmitter:gather(dt)
    d8_transmitter:send(dt)
end

d8_transmitter.gather = function(self, dt)

end

d8_transmitter.send = function(self, dt)

end

d8_transmitter.getInput = function(self, dt)

end

d8_transmitter.getOutput = function(self, dt)

end

d8_transmitter.logMap = function(self, ...)
    if debug then
        sb.setLogMap("transmitter ".. world.entityName(d8Object.entityId) .. ":" .. tostring(d8Object.entityId), ...)
    end
end