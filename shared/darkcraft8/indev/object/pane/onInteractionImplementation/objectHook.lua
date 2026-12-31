local openPane = {}
function init()
    prepareOnInteractionHook()
end

function uninit()
    cleanOnInteractionHook()
end

function prepareOnInteractionHook()
    message.setHandler("openFor", function(_, isLocal, playerId)
        openPane[playerId] = true
    end)
    message.setHandler("closedFor", function(_, isLocal, playerId)
        openPane[playerId] = false
    end)
    message.setHandler("isOpenFor", function(_, isLocal, playerId)
        return openPane[playerId] or false
    end)
end

function cleanOnInteractionHook()
    openPane = {}
end
-- onInteraction is done inside the container pane because the container object type doesn't care about script wanting to change the onInteraction function