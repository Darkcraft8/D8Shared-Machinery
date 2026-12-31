--[[
    The Processor's are object that have special/specific recipes, most can work automaticaly
]]
require("/shared/darkcraft8/indev/object/parts/general.lua")
require("/shared/darkcraft8/indev/object/parts/craft.lua")
-- Vanilla Callback, override those if your using the premade script as base through the `require` function

function init() end
function update(dt) d8_processor.update(dt) end
function uninit() if d8_processor.states["uninit"] then d8_processor.states["uninit"]() end end
function die() d8_processor.dropObject() end

-- Processor Functions --
d8_processor = d8_processor or {
    states = {
        error = function() end
    },
    state = "init",
    curRecipe = nil,
    curProgress = 0,
    curProgressSpeed = 0
}

d8_processor.update = function(dt)
    if d8_processor.states[d8_processor.state] then d8_processor.states[d8_processor.state](dt) else
        sb.logError(defaultProcessorParameters.errMessage.missingState, d8_processor.state)
        d8_processor.state = "error"
    end
    --root.assetJson("/test/recipe/test2.objectRecipe")
end
d8_processor.recursiveRecipeCheck = function(recipeList, assetJson)
    local result = {}
    local recipesList = copy(recipeList)
    if type(recipesList) == "string" then recipesList = root.assetJson(recipesList) end
    --sb.logInfo("recipesList %s", sb.printJson(recipesList, 1))
    for i, r in pairs(recipesList or {}) do
        if type(i) == "number" then
            if type(r) == "string" then r = root.assetJson(r) end
            for i2, r2 in pairs(d8_processor.recursiveRecipeCheck(r or {}, false)) do
                result[i2] = r2
            end
        else
            result[i] = r
        end
    end
    if assetJson ~= false then
        local result2 = {}
        for i, r in pairs(result or {}) do
            if type(r) == "string" then 
                result2[i] = root.assetJson(r)
            else
                result2[i] = r
            end
        end
        result = copy(result2)
        --sb.logInfo("result %s", sb.printJson(result, 1))
    end
    return result
end
-- state
d8_processor.states.init = function()
    message.setHandler("processor", function(msgName, isLocal, requestType)
        if not requestType then return end
        if (string.lower(requestType) == "progress") then
            return d8_processor.curProgress
        elseif (string.lower(requestType) == "ping") then
            script.setUpdateDelta(5)
            sleepTimer = 5
        end
    end)

    d8Object.entityId = entity.id()
    defaultItemsParameters = root.assetJson("/items/defaultparameters.config")
    defaultProcessorParameters = root.assetJson("/shared/darkcraft8/indev/object/config.json:processor")
    d8_processor.objectCfg = world.getObjectParameter(d8Object.entityId, "", {})
    d8_processor.recipesList = copy(d8_processor.objectCfg.recipesList or {})
    if d8_processor.objectCfg.autoSearchRecipe == nil then d8_processor.objectCfg.autoSearchRecipe = true end
    d8_processor.recipesList = d8_processor.recursiveRecipeCheck(d8_processor.recipesList or {})
    --local stringifiedRecipesList = "d8_processor.recipesList"
    --for i, r in pairs(d8_processor.recipesList or {}) do 
        --stringifiedRecipesList = stringifiedRecipesList .. string.format("\n%s", sb.printJson(r))
    --end
    --sb.logInfo(stringifiedRecipesList)

    if d8_processor.objectCfg.inventory then
        d8Object:setSlotsItems(d8_processor.objectCfg.inventory)
        object.setConfigParameter("inventory", nil)
        d8_processor:logMap("loading stored inventory")
    end
    
    if d8_processor.objectCfg.resource then
        storage.resources = copy(d8_processor.objectCfg.resource)
        object.setConfigParameter("resource", nil)
        d8_processor:logMap("loading stored resource")
    end
    
    if d8_processor.scriptStored() then
        local st = d8_processor.scriptStored()
        d8_processor.state = st.state
        d8_processor.curRecipe = st.curRecipe
        d8_processor.curProgress = st.curProgress
        d8_processor.curProgressSpeed = st.curProgressSpeed
        d8_processor:logMap("loading stored state")
    else
        d8_processor.state = "idle"
    end
    d8_processor.inputSlot, d8_processor.outputSlot = d8_processor.objectCfg.inputSlot, d8_processor.objectCfg.outputSlot
    -- Test
    --d8_processor.setRecipe("/test/recipe/test.objectRecipe")
    d8_processor:logMap("initialisation completed")
end
local sleepTimer = 0
d8_processor.states.idle = function(dt)
    if d8_processor.objectCfg.autoSearchRecipe and (not d8_processor.curRecipe) then
        local craftableRecipe = d8Object:findCraftableRecipe(d8_processor.recipesList)
        d8_processor:logMap("searching for eligible recipes, deltaTime %s", dt)
        if craftableRecipe then
            --sb.logInfo("processor %s:%s| valid recipe found, waking up!", world.entityName(d8Object.entityId), d8Object.entityId) -- wake up
            script.setUpdateDelta(5) -- might change that to [2,5] update per tick
            d8_processor.state = "working"
            d8_processor.setRecipe(craftableRecipe)
            d8_processor:logMap("found eligible recipes, entering high update cycle")
            sleepTimer = 5
            return
        end
        if sleepTimer > 0 then
            if dt < 1 then 
                --sb.logInfo("processor %s:%s| going to sleep!", world.entityName(d8Object.entityId), d8Object.entityId) -- sleep
                script.setUpdateDelta(60) -- set to update each second
                d8_processor:logMap("no recipe found, entering low update cycle")
            end
        else
            sleepTimer = sleepTimer - dt
        end
    end
end

d8_processor.states.working = function(dt)
    if not d8_processor.curRecipe then
        d8_processor:logMap("curRecipe is nil, changing state to idle")
        d8_processor:clearRecipe()
        return
    end
    if d8_processor.curRecipe.produceForDuration or d8Object:canCraft(d8_processor.curRecipe, d8_processor.inputSlot, d8_processor.outputSlot) then
        local prevProgress = copy(d8_processor.curProgress)
        d8_processor.curProgress = math.min(d8_processor.curProgress + (d8_processor.curProgressSpeed * dt), 1)
        --sb.logInfo("dt %s", dt)
        local recipe = copy(d8_processor.curRecipe)
        d8_processor:logMap( "current recipe progress : %s, produceForDuration %s", d8_processor.curProgress, recipe.produceForDuration or false)

        if recipe.produceForDuration then -- for recipes that gradualy produce the output
            local _recipe = copy(recipe)
            _recipe.input = nil
            _recipe.currencyInput = nil
            _recipe.resourceInput = nil

            if (d8_processor.curProgress == 1) then 
                d8Object:doCraft(_recipe, d8_processor.inputSlot, d8_processor.outputSlot)
                d8_processor.setRecipe()
                return
            end
            local produceAmount = (1 / (d8_processor.curProgressSpeed * (dt))) / 60 -- 1 divided by the current progress speed that was multiplied by delta, the result then divided by 60 milisecond
            --sb.logInfo("%s : %s", dt, produceAmount)
            for i = 0, math.floor(produceAmount) do
                d8Object:doCraft(_recipe, d8_processor.inputSlot, d8_processor.outputSlot, false, true)
            end
        elseif d8_processor.curProgress == 1 then
            d8Object:doCraft(recipe, d8_processor.inputSlot, d8_processor.outputSlot)
            d8_processor.setRecipe()
        end
    else
        d8_processor:logMap("couldn't progress the current recipe, changing state to idle")
        d8_processor:clearRecipe()
    end
end

d8_processor.states.uninit = function(dt)
    d8_processor.scriptStore()
end

-- recipe
d8_processor.setRecipe = function(recipe)
    if recipe then
        if type(recipe) == "string" then recipe = root.assetJson(recipe) end
        if d8Object:canCraft(recipe, d8_processor.inputSlot, d8_processor.outputSlot) then
            local recipe = copy(recipe)
            d8_processor.state = "working"
            d8_processor.curRecipe = recipe
            d8_processor.curProgress = 0
            local duration = recipe.duration
            if (duration == 0) or (not duration) then duration = defaultProcessorParameters.defaultDuration or defaultItemsParameters.defaultCraftDuration or 0.5 end
            d8_processor.curProgressSpeed = d8_processor:progressSpeedCalc(duration)
            if recipe.produceForDuration then
                d8Object:doCraft(recipe, d8_processor.inputSlot, d8_processor.outputSlot, true, false)
            end
        end
    else
        d8_processor:clearRecipe()
    end
end

d8_processor.resetRecipe = function()
    d8_processor.curProgress = 0
end

d8_processor.clearRecipe = function()
    d8_processor.state = "idle"
    d8_processor.curRecipe = nil
    d8_processor.curProgress = 0
    d8_processor.curProgressSpeed = 0
end

d8_processor.progressSpeedCalc = function(self, duration)
    local speed = (d8_processor.objectCfg["level"] or 1) * (d8_processor.objectCfg["speedMul"] or 1)
    speed = speed / (duration or 1)
    return speed
end
-- other
d8_processor.scriptStore = function()
    storage.processor = {
        state = d8_processor.state,
        curRecipe = d8_processor.curRecipe,
        curProgress = d8_processor.curProgress,
        curProgressSpeed = d8_processor.curProgressSpeed
    }
end
d8_processor.scriptStored = function()
    return storage.processor
end

d8_processor.dropObject = function()
    d8Object:dropObject(d8_processor.objectCfg.keepInventory, d8_processor.objectCfg.keepResources)
end

d8_processor.logMap = function(self, ...)
    if debug then
        sb.setLogMap("processor ".. world.entityName(d8Object.entityId) .. ":" .. tostring(d8Object.entityId), ...)
    end
end

