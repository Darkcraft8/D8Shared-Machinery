require("/scripts/util.lua")
require("/scripts/rect.lua")
require("/shared/darkcraft8/indev/object/parts/compatibility.lua")
d8Object = d8Object or {}

d8Object.dropObject = function(self, keepInv, keepResources)
    local objectCfg = world.getObjectParameter(d8Object.entityId, "", {})
    local itemDrop = {
        name = copy((objectCfg or {}).objectName or "d8Shared_Machinery_test_processor"),
        count = 1,
        parameters = {}
    }
    if objectCfg.retainObjectParametersInItem then
        itemDrop.parameters = copy(objectCfg)
    end
    --sb.logInfo("keepInv %s, keepResources %s", keepInv, keepResources)
    if keepInv then
        local containerInv = world.containerItems(d8Object.entityId)
        itemDrop.parameters.inventory = objectCfg.inventory or containerInv -- not only using d8Object:inventory in case the inventory part isn't loaded
        if not objectCfg.inventory then
            if containerInv then -- check if the object is a container
                world.containerTakeAll(d8Object.entityId)
            end
        end
    end
    if keepResources then
        itemDrop.parameters.resource = objectCfg.resource or storage.resources
    end
    local objectCenter = rect.center(object.boundBox())
    world.spawnItem(itemDrop, objectCenter)
end