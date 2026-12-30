local client = client

exports('getSettingsAndData', function()
    local config = client.getConfig()
    local appearanceSettings = client.getAppearanceSettings()

    local appearanceData = client.getAppearance()
    local collections = client.getCollections()

    if appearanceData.tattoos then
        client.setPedTattoos(cache.ped, appearanceData.tattoos)
    end

    return {
        config = config,
        appearanceData = appearanceData,
        appearanceSettings = appearanceSettings,
        collections = collections,
    }
end)

---@param camera string
exports('setCamera', function(camera)
    client.setCamera(camera)
end)

exports('turnAround', function()
    client.pedTurnAround(cache.ped)
end)

---@param direction 'left' | 'right'
exports('rotateCamera', function(direction)
    client.rotateCamera(direction)
end)

---@param model string
exports('changeModel', function(model)
    client.setPlayerModel(model)

    SetEntityHeading(cache.ped, client.getHeading())
    TaskStandStill(cache.ped, -1)

    local savedAppearance = lib.callback.await('core:server:getModelAppearance', nil, model)
    if savedAppearance then
        client.setPedAppearance(cache.ped, savedAppearance)
    end

    local appearanceData = client.getPedAppearance(cache.ped)
    local appearanceSettings = client.getAppearanceSettings()
    local collections = client.getCollections()

    return {
        appearanceSettings = appearanceSettings,
        appearanceData = appearanceData,
        collections = collections,
    }
end)

---@param component table
---@param useGlobalId boolean
exports('changeComponent', function(component, useGlobalId)
    client.setPedComponent(cache.ped, component, useGlobalId)

    return client.getComponentSettings(cache.ped, component.component_id)
end)

---@param prop table
---@param useGlobalId boolean
exports('changeProp', function(prop, useGlobalId)
    client.setPedProp(cache.ped, prop, useGlobalId)

    return client.getPropSettings(cache.ped, prop.prop_id)
end)

---@param headBlend table
exports('changeHeadBlend', function(headBlend)
    client.setPedHeadBlend(cache.ped, headBlend)
end)

---@param faceFeatures table
exports('changeFaceFeature', function(faceFeatures)
    client.setPedFaceFeatures(cache.ped, faceFeatures)
end)

---@param headOverlays table
exports('changeHeadOverlay', function(headOverlays)
    client.setPedHeadOverlays(cache.ped, headOverlays)
end)

---@param hair table
exports('changeHair', function(hair)
    client.setPedHair(cache.ped, hair)

    return client.getHairSettings(cache.ped)
end)

---@param eyeColor number
exports('changeEyeColor', function(eyeColor)
    client.setPedEyeColor(cache.ped, eyeColor)
end)

---@param data table
exports('applyTattoo', function(data)
    client.addPedTattoo(cache.ped, data)
end)

---@param previewTattoo table
exports('previewTattoo', function(previewTattoo)
    client.setPreviewTattoo(cache.ped, previewTattoo.data, previewTattoo.tattoo)
end)

---@param data table
exports('deleteTattoo', function(data)
    client.removePedTattoo(cache.ped, data)
end)

---@param dataWearClothes table
exports('wearClothes', function(dataWearClothes)
    client.wearClothes(dataWearClothes.data, dataWearClothes.key)
end)

---@param clothes string
exports('removeClothes', function(clothes)
    client.removeClothes(clothes)
end)

exports('resetAppearance', function()
    local appearanceData = client.getAppearance()

    client.setPlayerAppearance(appearanceData)

    return { appearanceData = appearanceData }
end)

exports('getAppearance', function()
    return client.getAppearance()
end)

---@param appearance table
exports('saveAppearance', function(appearance)
    client.wearClothes(appearance, 'head')
    client.wearClothes(appearance, 'body')
    client.wearClothes(appearance, 'bottom')

    client.exitPlayerCustomization(appearance)
end)

exports('hideMenu', function()
    client.exitPlayerCustomization()
end)
