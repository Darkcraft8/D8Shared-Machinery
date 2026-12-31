--[[ Function for object resources
    a simple collection of functions for handling object resources (not including inventories)
]]
    d8Object = d8Object or {} --add `d8Object` table in case it doesn't exist, those function are added to this table
    d8Object.resourceConfig = function(self, resourceName)
        if not d8Object.resourcesCfg then
            d8Object.resourcesCfg = config.getParameter("resources", {})
            if not storage.resources then d8Object:resetResources() end
        end
        if not resourceName then return end
        return d8Object.resourcesCfg[resourceName]
    end

    d8Object.resetResources = function(self, resources)
        d8Object:resourceConfig()
        if type(resources) == "table" then
            for _, resource in pairs(resources) do 
                if not storage.resources then d8Object:resetResources() end
                storage.resources[resource] = d8Object:resourceMin(resource)
            end
        elseif type(resources) == "string" then
            if not storage.resources then d8Object:resetResources() end
            storage.resources[resources] = d8Object:resourceMin(resources)
        else
            for resource, _ in pairs(d8Object.resourcesCfg) do 
                if not storage.resources then storage.resources = {} end
                storage.resources[resource] = d8Object:resourceMin(resource)
            end
        end
    end

    d8Object.setResourceConfig = function(self, resourceName, min, max)
        d8Object:resourceConfig()
        d8Object.resourcesCfg[resourceName] = {
            min = min or 0,
            max = max or 9999
        }
        return d8Object.resourcesCfg[resourceName]
    end
    
    d8Object.resourceMin = function(self, resourceName)
        return d8Object:resourceConfig(resourceName).min or 0
    end

    d8Object.resourceMax = function(self, resourceName)
        return d8Object:resourceConfig(resourceName).max or 9999
    end
    d8Object.resource = function(self, resourceName)
        if type(resourceName) ~= "string" then return end
        if not storage.resources then d8Object:resetResources() end
        return storage.resources[resourceName] or 0
    end
    d8Object.resourcePositive = function(self, resourceNameorTable)
        if type(resourceNameorTable) ~= "string" and type(resourceNameorTable) ~= "table" then return end
        if not storage.resources then d8Object:resetResources() end
        if type(resourceNameorTable) == "string" then
            if (storage.resources[resourceNameorTable] > 0) then return true end
            return false
        else
            for resource, _ in pairs(resourceNameorTable) do
                if not (storage.resources[resource] > 0) then return false end
            end
            return true
        end
    end

    d8Object.hasResource = function(self, resourceNameorTable, amount)
        if type(resourceNameorTable) ~= "string" and type(resourceNameorTable) ~= "table" then return end
        if not storage.resources then d8Object:resetResources() end
        if type(resourceNameorTable) == "string" then
            if not (storage.resources[resourceNameorTable] == amount) then
                return false
            end
        else
            for resource, amount in pairs(resourceNameorTable) do
                if type(amount) == "table" then
                    local _desc = d8Object:readResourceDescriptor(amount)
                    local _curAmount = storage.resources[_desc[1]] or 0
                    local _amount = _desc[2]
                    local _op = _desc[3]
        
                    if _op == "==" then 
                        if not (_curAmount == _amount) then
                            return false
                        end
                    elseif _op == "<=" then
                        if not (_curAmount <= _amount) then
                            return false
                        end
                    elseif _op == ">" then
                        if not (_curAmount > _amount) then
                            return false
                        end
                    elseif _op == "<" then
                        if not (_curAmount < _amount) then
                            return false
                        end
                    else
                        if not (_curAmount >= _amount) then
                            return false
                        end
                    end
                else    
                    if not (storage.resources[resource] >= amount) then
                        return false
                    end
                end
            end
            return true
        end
    end
    d8Object.hasResourceSpace = function(self, resourceNameorTable)
        if type(resourceNameorTable) ~= "string" and type(resourceNameorTable) ~= "table" then return end
        if not storage.resources then d8Object:resetResources() end
        if type(resourceNameorTable) == "string" then
            local max = d8Object:resourceMax(resourceNameorTable)
            local amount = d8Object:resource(resourceNameorTable)
            return (amount < max), (max - amount)
        else
            local resultTable = {}
            for _, resource in pairs(resourceNameorTable) do 
                local descriptor = d8Object:readResourceDescriptor(resource)
                local r, r2 = d8Object:hasResourceSpace(descriptor[1])
                resultTable[descriptor[1]] = {r, r2}
            end

            return resultTable
        end
        return true
    end

    d8Object.modiffResource = function(self, resourceNameorTable, operation, amount) -- return overflowed amount(either as float or array) or nil if the object doesn't take the resources
        if type(resourceNameorTable) ~= "string" and type(resourceNameorTable) ~= "table" then return end
        if not storage.resources then d8Object:resetResources() end

        if type(resourceNameorTable) == "string" then
            if (not (amount ~= nil)) or (not (operation ~= nil)) then return end
            local resourceConfig = d8Object:resourceConfig(resourceNameorTable)
            if resourceConfig then
                local min, max = resourceConfig.min or 0, resourceConfig.max or 9999
                local prevCount = storage.resources[resourceNameorTable] or 0
                if (operation == "add" or operation == "+") then
                    local overflowed = (prevCount + amount) - max 
                    storage.resources[resourceNameorTable] = math.min(prevCount + amount, max)
                    return overflowed
                elseif (operation == "sub" or operation == "-") then
                    local overtaken = (prevCount - amount) - math.max(prevCount - amount, min)
                    storage.resources[resourceNameorTable] = math.max(prevCount - amount, min)
                    return overtaken
                elseif (operation == "set" or operation == "=") then -- return zero because this op is mean't for pre-calculated amount
                    storage.resources[resourceNameorTable] = amount

                    return 0
                end
            end
        else
            local resultTable = {}
            for _, resource in pairs(resourceNameorTable) do 
                local descriptor = d8Object:readResourceDescriptor(resource)
                resultTable[descriptor[1]] = d8Object:modiffResource(descriptor[1], descriptor[2], descriptor[3])
            end
            return resultTable
        end
    end

    d8Object.readResourceDescriptor = function(self, resource)
        if type(resource) ~= "string" then
            local _name = resource.name or resource.resourceName or resource.resource or resource.id or resource[1]
            local _count = resource.amount or resource.count or resource[2]
            local _op = resource.operation or resource.op or resource[3]
            return {_name, _count, _op}
        else
            return {resource, 0}
        end
    end