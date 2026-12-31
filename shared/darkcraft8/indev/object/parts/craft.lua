-- maybe i should clean those function
require "/scripts/util.lua"
require "/shared/darkcraft8/indev/object/parts/inventory.lua"
require "/shared/darkcraft8/indev/object/parts/resource.lua"

d8Object.canCraft = function(self, recipe, inputSlot, outputSlot)
    if world.getObjectParameter(d8Object.entityId, "admin") then return true end

    if not recipe then return false end
    local recipePath = copy(recipe)
    if type(recipePath) == "table" then
        recipePath = recipePath.shortdescription or sb.printJson(recipePath.output)
    end
    local recipe = copy(recipe)
    if type(recipe) == "string" then recipe = root.assetJson(recipe) end
    --sb.logInfo("Checking Recipe\n%s", sb.printJson(recipe, 1))

    --sb.logInfo("Checking Input")
    local curInv = d8Object:inventory()
    local hasInput = true
    for _, input in pairs(recipe.input or {}) do
        local item = d8Object:itemDesc(input)
        if hasInput then
            hasInput = d8Object:itemsAvailable(item, inputSlot, recipe.matchInputParameters) > 0
            if not hasInput then break end
        end
    end
    if not hasInput then return false end
    --sb.logInfo("Checking Resource")
    local hasResource = true
    if recipe.resourceInput then
        hasResource = d8Object:hasResource(recipe.resourceInput)
    end
    if not hasResource then return false end

    --sb.logInfo("Checking Output")
    local treasure = false
    local canInsertOutput = true
    if not recipe.output then recipe.output = {} end
    if (not recipe.output.treasure) then
        canInsertOutput = d8Object:canAddItems(recipe.output, outputSlot)
    else
        canInsertOutput, treasure = d8Object:canAddTreasure(recipe.output.treasure, recipe.output.count, outputSlot)
    end
    if recipe.resourceOutput then
        local result = d8Object:hasResourceSpace(recipe.resourceOutput or {})
        if type(result) == "table" then
            for  i, o in pairs(recipe.resourceOutput) do
                local r = result[o.resource]
                if not r[1] then
                    canInsertOutput = false
                    break
                elseif (r[2] < o.count) and (not recipe.resourceOverfill) then
                    canInsertOutput = false
                    break
                end
            end
        elseif type(result) == "boolean" then
            canInsertOutput = result
        else
            canInsertOutput = false
        end
    end
    if not canInsertOutput then return false end
    --sb.logInfo("hasInput %s, hasResource %s, canInsertOutput %s", hasInput, hasResource, canInsertOutput)
    
    return true, treasure
end


d8Object.doCraft = function(self, recipe, inputSlot, outputSlot, returnOutputListInstead, dontConsume)
    local canCraft, treasure = d8Object:canCraft(recipe, inputSlot, outputSlot)
    if canCraft then
        if not (world.getObjectParameter(d8Object.entityId, "admin") or dontConsume) then
            d8Object:consumeItems(recipe.input, inputSlot, recipe.matchInputParameters)
                
            for _, input in pairs(recipe.resourceInput or {}) do
                local descriptor = d8Object:readResourceDescriptor(input)
                if not input.notConsumed then
                    local r = d8Object:modiffResource(descriptor[1], "-", descriptor[2])
                end
            end
        end
        local outputs = treasure or recipe.output
        --sb.logInfo("output %s", outputs)
        if returnOutputListInstead then return outputs end
        d8Object:addItems(outputs, outputSlot)  
        for _, output in pairs(recipe.resourceOutput or {}) do
            local descriptor = d8Object:readResourceDescriptor(output)
            --sb.logInfo("descriptor %s", descriptor)
            local r = d8Object:modiffResource(descriptor[1], "+", output["count"])
        end
    end
end

d8Object.findCraftableRecipe = function(self, recipesList)
    if not recipesList then return end
    local recipesList = copy(recipesList)
    local sort = {}
    if type(recipesList) == "string" then recipesList = root.assetJson(recipesList) end
    for i, recipe in pairs(recipesList) do
        local cfg = recipe
        if type(cfg) == "string" then cfg = root.assetJson(cfg) end
        -- add group filtering here
        table.insert(sort, cfg)
    end
    table.sort(sort, function(a, b)
        return (a.priority or 0) > (b.priority or 0)
    end)
    
    for i, recipe in pairs(sort) do 
        if d8Object:canCraft(recipe) then
            return recipe
        end
    end
end