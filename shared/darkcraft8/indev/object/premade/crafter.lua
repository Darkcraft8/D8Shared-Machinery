--[[ CraftingStationButBetter@whyinstthisathinginvanilla
    A Crafting Station that doesn't require the player to be next to them to continue crafting...
    think subnautica fabricator

    When the player select a recipes in their interface to be craft, they would handle it without needing the player to be nearby...
    likely would add some timewarp system so that the recipes progress even when unloaded...
    something like
    ```
    if (world.time() - lastTimeLoaded) > 0 then
        while (world.time() - lastTimeLoaded) > 0 do
            local progressSkip = dt * (world.time() - lastTimeLoaded)
            lastTimeLoaded = progressSkip - progress

            genericRecipeProgressFuncHere()
        end
    end 
    ```
]]