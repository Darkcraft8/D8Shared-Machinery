require("/scripts/util.lua")
-- Function to easily check and modify object's inventory
    d8Object = d8Object or {}
    d8Object.inventory = function()
        return world.containerItems(d8Object.entityId)
    end
    
    d8Object.itemName = function(self, itemDescriptor) -- taken from arlm system recipe utils
        if type(itemDescriptor) == "string" then return itemDescriptor end
        return itemDescriptor.item or itemDescriptor.name or itemDescriptor.itemName or itemDescriptor.objectName or itemDescriptor.id or itemDescriptor[1]
    end

    d8Object.itemDesc = function(self, input)
        if not input then return nil end
        local itemName = d8Object:itemName(input)
        local inpDesc = {
            name = itemName,
            count = (input.count or input[2] or 0),
            parameters = (input.parameters or input[3])
        }
        return inpDesc
    end

    d8Object.setSlotItems = function(self, slot, item)
        if not item or not slot then return end
        
        local remItems = world.containerTakeAt(d8Object.entityId, slot-1)
        local PutItems = not world.containerPutItemsAt(d8Object.entityId, item, slot-1)
        --[[ Debug
        sb.logInfo("setting slot n°%s item to %s", slot-1, item)
        if PutItems then
            sb.logInfo("successfully set item for slot n°%s", slot-1)
        else
            sb.logInfo("failed to set item for slot n°%s", slot-1)
        end
        --]]
        return PutItems, remItems
    end
    d8Object.setSlotsItems = function(self, items)
        for slot, item in pairs(items) do 
            d8Object:setSlotItems(slot, item)
        end
    end

    d8Object.canInsert = function(self, item, slots)
        if not item then return end
        if not slots then return (world.containerItemsCanFit(d8Object.entityId, item) or 0) end
        if not itemDefaultparameters then itemDefaultparameters = root.assetJson "/items/defaultparameters.config" end
        local itemConfig = root.itemConfig(item)
        local maxStack = itemConfig["parameters"]["maxStack"] or itemConfig["config"]["maxStack"] or itemDefaultparameters.defaultMaxStack
        local placeFor = 0
        for _, slot in pairs(slots) do
            --sb.logInfo("%s, %s", slot, slot-1)
            local slotItems = world.containerItemAt(d8Object.entityId, slot-1)
            if slotItems then
                local sameItems = root.itemDescriptorsMatch({name = d8Object:itemName(item), parameters = item.parameters, count = 1}, {name = d8Object:itemName(slotItems), parameters = slotItems.parameters, count = 1}, true)
                --sb.logInfo("items %s : %s", itemName, slotItems.name)
                --sb.logInfo("sameItems at %s : %s", slot, sameItems)
                if sameItems then -- same itemName
                    placeFor = placeFor + math.max(maxStack - slotItems.count, 0)
                end
            else
                placeFor = placeFor + maxStack
            end
        end
        --sb.logInfo("placeFor %s", placeFor)
        return placeFor
    end

    d8Object.addItems = function(self, items, slots)
        if not items then return end
        local itemName = d8Object:itemName(items)
        if not slots then
            if type(itemName) == "string" then
                world.containerAddItems(d8Object.entityId, items)
            else
                for _, item in pairs(items or {}) do
                    world.containerAddItems(d8Object.entityId, item)
                end
            end
        else
            if type(itemName) == "string" then
                for _, slot in pairs(slots) do 
                    local leftOver = world.containerPutItemsAt(d8Object.entityId, items, slot-1)
                    --sb.logInfo("leftOver %s", leftOver)
                    if not leftOver then break end
                end 
            else
                for _, item in pairs(items or {}) do
                    for _, slot in pairs(slots) do 
                        local leftOver = world.containerPutItemsAt(d8Object.entityId, item, slot-1)
                        --sb.logInfo("leftOver %s", leftOver)
                        if not leftOver then break end
                    end 
                end
            end
        end
    end

    d8Object.consumeItems = function(self, items, slots, matchInputParameters)
        if not items then return end
        local itemName = d8Object:itemName(items)
        if not slots then
            if type(itemName) == "string" then
                world.containerConsume(d8Object.entityId, items)
            else
                for _, item in pairs(items or {}) do
                    d8Object:consumeItems(item, slots, matchInputParameters)
                end
            end
        else
            if type(itemName) == "string" then
                local tbc = copy(items.count)
                local function itemMatch(a, b, matchInputParameters)
                    if not (a and b) then return false end
                    local _a = {
                        name = d8Object:itemName(a),
                        parameters = a.parameters or {}
                    }
                    local _b = {
                        name = d8Object:itemName(b),
                        parameters = b.parameters or {}
                    }
                    if not matchInputParameters then
                        _a.parameters = nil
                        _b.parameters = nil
                    end
                    return compare(_a, _b)
                end
                for _, slot in pairs(slots) do 
                    local itemInSlot = world.containerItemAt(d8Object.entityId, slot-1)
                    --sb.logInfo("items : %s, itemInSlot : %s, itemMatch : %s", items, itemInSlot, itemMatch(items, itemInSlot))
                    if itemMatch(items, itemInSlot, matchInputParameters) then
                        local removed = world.containerTakeNumItemsAt(d8Object.entityId, slot-1, tbc)
                        --sb.logInfo("removed %s", removed) sb.logInfo("tbc %s", tbc)
                        if removed then tbc = tbc - removed.count end
                    end
                    if (tbc <= 0) then break end
                end 
            else
                for _, item in pairs(items or {}) do
                    d8Object:consumeItems(item, slots, matchInputParameters)
                end
            end
        end
    end

    d8Object.itemsAvailable = function(self, item, slots, matchInputParameters)
        if not slots then return (world.containerAvailable(d8Object.entityId, item) or 0) end
        local contain = 0
        for _, slot in pairs(slots) do 
            local slotItems = world.containerItemAt(d8Object.entityId, slot-1)
            if slotItems then
                if root.itemDescriptorsMatch({name = d8Object:itemName(item), parameters = item.parameters, count = 1}, {name = d8Object:itemName(slotItems), parameters = slotItems.parameters, count = 1}, matchInputParameters) then -- same item
                    contain = contain + slotItems.count
                end
            end
        end
        return contain
    end

    d8Object.canAddItems = function(self, items, outputSlot)
        local canInsertOutput = true
        local itemName = d8Object:itemName(items)
        if type(itemName) == "string" then
            canInsertOutput = d8Object:canInsert(items, outputSlot) > 0
        else
            for _, item in pairs(items or {}) do
                if canInsertOutput then
                    canInsertOutput = d8Object:canInsert(item, output) > 0
                    if not canInsertOutput then break end
                end
            end
        end
        return canInsertOutput
    end

    d8Object.canAddTreasure = function(self, treasurePool, count, outputSlot)
        if not root.isTreasurePool(treasurePool) then return false end
        local treasure = {}
        for i = 1, (count or 1) do
            for _, item in pairs(root.createTreasure(treasurePool, object.level())) do
                table.insert(treasure, item)
            end
        end
        local canAdd = d8Object:canAddItems(treasure, outputSlot)
        return canAdd, treasure
    end