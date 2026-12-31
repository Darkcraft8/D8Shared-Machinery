--[[
    Need to make a pane script for this because container don't care about scripts onInteraction function and don't call them
]]
local containerId
local interactAction, interactData
function init()
    containerId = pane.containerEntityId()
    interactAction, interactData = world.getObjectParameter(containerId, "interactAction"), world.getObjectParameter(containerId, "interactData")
    if not interactAction or not interactData then sb.logError(config.getParameter("errMessage:missingActionAndOrData")) pane.dismiss() return end
end
local rpc, rpcResult
function isOpen()
    if not rpc then
        rpc = world.sendEntityMessage(containerId, "isOpenFor", player.id())
    elseif not rpcResult then
        --sb.setLogMap("0|Object Interaction", "finished %s", rpc:finished())
        if rpc:finished() then
            rpcResult = rpc:result()
            --sb.setLogMap("0|Object Interaction", "rpcResult %s", rpcResult)
        end
    end

    if rpcResult then
        --sb.setLogMap("0|Object Interaction", "rpcResult %s", rpcResult)
        return rpcResult
    else
        return nil
    end
end

function update(dt)
    isOpen()
    --sb.setLogMap("0.1|Object Interaction", "isOpen() == nil %s", not (rpcResult ~= nil))
    if not (rpcResult ~= nil) then return end
    if string.lower(interactAction) == "scriptpane" then
        local scriptPaneCfg = {}
        if type(interactData.config) == "string" then
            scriptPaneCfg = root.assetJson(interactData.config)
        else
            scriptPaneCfg = interactData.config
        end
        scriptPaneCfg.containerEntityId = containerId
        --sb.logInfo("rpcResult %s", rpcResult)
        if not rpcResult then
            player.interact(interactAction, scriptPaneCfg, containerId)
            world.sendEntityMessage(containerId, "openFor", player.id())
        else
            player.interact(interactAction, {
                gui = {},
                scripts = {"/shared/darkcraft8/indev/object/pane/onInteractionImplementation/selfDismiss.lua"}
            }, containerId)
            world.sendEntityMessage(containerId, "closedFor", player.id())
        end
    else
        sb.logWarn(config.getParameter("warnMessage:notScriptPane"))
        
    end
    --sb.logInfo("container onInteraction done")
    pane.dismiss()
end

function isntNil(a)
    if type(a) ~= "nil" then return true end

end