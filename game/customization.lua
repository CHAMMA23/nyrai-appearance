local sharedConfig = require 'config.shared'
local config = require 'config.client'

local constants = require 'game.constants'

local totalTattoos = require 'data.tattoos'
local pedModels = require 'data.peds'

local callback

local reverseCamera

local allowedAces = {}
local freemodePeds = {}
local allPeds = {}

for i = 1, #pedModels do
    local model = pedModels[i]

    allPeds[#allPeds + 1] = model

    if string.find(model, 'freemode') then
        freemodePeds[#freemodePeds + 1] = model
    end
end

lib.callback('appearance:server:checkAces', false, function(result)
    allowedAces = result
end)

local function getRgbColors()
    local colors = {
        hair = {},
        makeUp = {},
    }

    for i = 0, GetNumHairColors() - 1 do
        colors.hair[i + 1] = { GetPedHairRgbColor(i) }
    end

    for i = 0, GetNumMakeupColors() - 1 do
        colors.makeUp[i + 1] = { GetPedMakeupRgbColor(i) }
    end

    return colors
end

local function addToBlacklist(item, drawable, drawableId, blacklistSettings)
    if drawable == drawableId and item.textures then
        for i = 1, #item.textures do
            blacklistSettings.textures[#blacklistSettings.textures + 1] = item.textures[i]
        end
    end

    if not item.textures or #item.textures == 0 then
        blacklistSettings.drawables[#blacklistSettings.drawables + 1] = drawable
    end
end

---@param item table<'groups' | 'userIds', string[] | number[]>
local function allowedForPlayer(item)
    -- if table.type(item.groups) == 'array' then
    --     for i = 1, #item.groups do
    --         if exports.core:HasGroup(item.groups[i]) then
    --             return true
    --         end
    --     end
    -- end

    -- if table.type(item.userIds) == 'array' then
    --     for i = 1, #item.userIds do
    --         if item.userIds[i] == playerState.userId then
    --             return true
    --         end
    --     end
    -- end

    return false
end

local function filterTattoosByGender(tattoos)
    local filtered = {}
    local gender = client.getPedDecorationType(cache.ped)

    for k, v in pairs(tattoos) do
        filtered[k] = {}

        for i = 1, #v do
            local tattoo = v[i]

            if tattoo['hash' .. gender:gsub('^%l', string.upper)] ~= '' then
                filtered[k][#filtered[k] + 1] = tattoo
            end
        end
    end

    return filtered
end

---@param items table
---@param drawableId number
local function filterBlacklistSettings(items, drawableId)
    local blacklistSettings = {
        drawables = {},
        textures = {},
    }

    for i = 1, #items do
        local item = items[i]

        if not item.drawables or #item.drawables == 0 then
            goto skip
        end

        if item.vip and not allowedAces.vipClothing or not allowedForPlayer(item) then
            for j = 0, #item.drawables do
                addToBlacklist(item, item.drawables[j], drawableId, blacklistSettings)
            end
        end

        ::skip::
    end

    return blacklistSettings
end

local function componentBlacklistMap(gender, componentId)
    local genderSettings = sharedConfig.blacklist[gender].components

    if componentId == 1 then
        return genderSettings.masks
    elseif componentId == 3 then
        return genderSettings.upperBody
    elseif componentId == 4 then
        return genderSettings.lowerBody
    elseif componentId == 5 then
        return genderSettings.bags
    elseif componentId == 6 then
        return genderSettings.shoes
    elseif componentId == 7 then
        return genderSettings.scarfAndChains
    elseif componentId == 8 then
        return genderSettings.shirts
    elseif componentId == 9 then
        return genderSettings.bodyArmor
    elseif componentId == 10 then
        return genderSettings.decals
    elseif componentId == 11 then
        return genderSettings.jackets
    end

    return {}
end

local function propBlacklistMap(gender, propId)
    local genderSettings = sharedConfig.blacklist[gender].props

    if propId == 0 then
        return genderSettings.hats
    elseif propId == 1 then
        return genderSettings.glasses
    elseif propId == 2 then
        return genderSettings.ear
    elseif propId == 6 then
        return genderSettings.watches
    elseif propId == 7 then
        return genderSettings.bracelets
    end

    return {}
end

local playerHeading

function client.getHeading()
    return playerHeading
end

local playerAppearance

function client.getAppearance()
    if not playerAppearance then
        playerAppearance = client.getPedAppearance(cache.ped)
    end

    return playerAppearance
end

---@param ped integer
---@param componentId number
---@return table
function client.getComponentSettings(ped, componentId)
    local drawableId = GetPedDrawableVariation(ped, componentId)
    local gender = client.getPedDecorationType(ped)

    local blacklistSettings = {
        drawables = {},
        textures = {},
    }

    return {
        component_id = componentId,
        drawable = {
            min = 0,
            max = GetNumberOfPedDrawableVariations(ped, componentId) - 1,
        },
        texture = {
            min = 0,
            max = GetNumberOfPedTextureVariations(ped, componentId, drawableId) - 1,
        },
        blacklist = blacklistSettings,
    }
end

---@param ped integer
---@param propId number
---@return table
function client.getPropSettings(ped, propId)
    local drawableId = GetPedPropIndex(ped, propId)
    local gender = client.getPedDecorationType(ped)

    local blacklistSettings = {
        drawables = {},
        textures = {},
    }

    local settings = {
        prop_id = propId,
        drawable = {
            min = -1,
            max = GetNumberOfPedPropDrawableVariations(ped, propId) - 1,
        },
        texture = {
            min = -1,
            max = GetNumberOfPedPropTextureVariations(ped, propId, drawableId) - 1,
        },
        blacklist = blacklistSettings,
    }

    return settings
end

---@param ped integer
---@return table
function client.getHairSettings(ped)
    local colors = getRgbColors()
    local gender = client.getPedDecorationType(ped)

    local blacklistSettings = {
        drawables = {},
        textures = {},
    }

    if client.isPedFreemodeModel(ped) then
        blacklistSettings =
            filterBlacklistSettings(sharedConfig.blacklist[gender].hair, GetPedDrawableVariation(ped, 2))
    end

    local settings = {
        style = {
            min = 0,
            max = GetNumberOfPedDrawableVariations(ped, 2) - 1,
        },
        color = {
            items = colors.hair,
        },
        highlight = {
            items = colors.hair,
        },
        texture = {
            min = 0,
            max = GetNumberOfPedTextureVariations(ped, 2, GetPedDrawableVariation(ped, 2)) - 1,
        },
        blacklist = blacklistSettings,
    }

    return settings
end

function client.getAppearanceSettings()
    local ped = {
        model = {
            items = allowedAces.pedMenu and allPeds or freemodePeds,
        },
    }

    local tattoos = {
        items = filterTattoosByGender(totalTattoos),
    }

    local components = {}
    for i = 1, #constants.pedComponentIds do
        components[i] = client.getComponentSettings(cache.ped, constants.pedComponentIds[i])
    end

    local props = {}
    for i = 1, #constants.pedPropsIds do
        props[i] = client.getPropSettings(cache.ped, constants.pedPropsIds[i])
    end

    local hair = client.getHairSettings(cache.ped)

    local headBlend = {
        shapeFirst = {
            min = 0,
            max = constants.headBlendShapeMax,
        },
        shapeSecond = {
            min = 0,
            max = constants.headBlendShapeMax,
        },
        shapeThird = {
            min = 0,
            max = constants.headBlendShapeMax,
        },
        skinFirst = {
            min = 0,
            max = constants.headBlendSkinMax,
        },
        skinSecond = {
            min = 0,
            max = constants.headBlendSkinMax,
        },
        skinThird = {
            min = 0,
            max = constants.headBlendSkinMax,
        },
        shapeMix = {
            min = 0,
            max = 1,
            factor = 0.1,
        },
        skinMix = {
            min = 0,
            max = 1,
            factor = 0.1,
        },
        thirdMix = {
            min = 0,
            max = 1,
            factor = 0.1,
        },
    }

    local size = #constants.faceFeatures
    local faceFeatures = table.create(0, size)

    for i = 1, size do
        local feature = constants.faceFeatures[i]
        faceFeatures[feature] = { min = -1, max = 1, factor = 0.1 }
    end

    local colors = getRgbColors()

    local colorMap = {
        beard = colors.hair,
        eyebrows = colors.hair,
        chestHair = colors.hair,
        makeUp = colors.makeUp,
        blush = colors.makeUp,
        lipstick = colors.makeUp,
    }

    size = #constants.headOverlays
    local headOverlays = table.create(0, size)

    for i = 1, size do
        local overlay = constants.headOverlays[i]

        local settings = {
            style = {
                min = 0,
                max = GetPedHeadOverlayNum(i - 1) - 1,
            },
            opacity = {
                min = 0,
                max = 1,
                factor = 0.1,
            },
        }

        if colorMap[overlay] then
            settings.color = {
                items = colorMap[overlay],
            }
        end

        headOverlays[overlay] = settings
    end

    local eyeColor = {
        min = 0,
        max = 30,
    }

    return {
        ped = ped,
        components = components,
        props = props,
        headBlend = headBlend,
        faceFeatures = faceFeatures,
        headOverlays = headOverlays,
        hair = hair,
        eyeColor = eyeColor,
        tattoos = tattoos,
    }
end

local cfg

function client.getConfig()
    return cfg
end

local isCameraInterpolating
local currentCamera
local cameraHandle

---@param key string
function client.setCamera(key)
    if isCameraInterpolating then
        return
    end

    if key ~= 'current' then
        currentCamera = key
    end

    local coords, point = table.unpack(constants.cameras[currentCamera])
    local reverseFactor = reverseCamera and -1 or 1

    if cameraHandle then
        local camCoords = GetOffsetFromEntityInWorldCoords(
            cache.ped,
            coords.x * reverseFactor,
            coords.y * reverseFactor,
            coords.z
        )

        local camPoint = GetOffsetFromEntityInWorldCoords(cache.ped, point.x, point.y, point.z)

        local tmpCamera = CreateCameraWithParams(
            'DEFAULT_SCRIPTED_CAMERA',
            camCoords.x,
            camCoords.y,
            camCoords.z,
            0.0,
            0.0,
            0.0,
            50.0,
            false,
            0
        )

        PointCamAtCoord(tmpCamera, camPoint.x, camPoint.y, camPoint.z)
        SetCamActiveWithInterp(tmpCamera, cameraHandle, 1000, 1, 1)

        isCameraInterpolating = true

        CreateThread(function()
            repeat
                Wait(500)
            until not IsCamInterpolating(cameraHandle) and IsCamActive(tmpCamera)

            DestroyCam(cameraHandle, false)

            cameraHandle = tmpCamera
            isCameraInterpolating = false
        end)
    else
        local camCoords = GetOffsetFromEntityInWorldCoords(cache.ped, coords.x, coords.y, coords.z)

        local camPoint = GetOffsetFromEntityInWorldCoords(cache.ped, point.x, point.y, point.z)

        cameraHandle = CreateCameraWithParams(
            'DEFAULT_SCRIPTED_CAMERA',
            camCoords.x,
            camCoords.y,
            camCoords.z,
            0.0,
            0.0,
            0.0,
            50.0,
            false,
            0
        )

        PointCamAtCoord(cameraHandle, camPoint.x, camPoint.y, camPoint.z)
        SetCamActive(cameraHandle, true)
    end
end

---@param direction 'left' | 'right'
function client.rotateCamera(direction)
    if isCameraInterpolating then
        return
    end

    local coords, point = table.unpack(constants.cameras[currentCamera])
    local offset = constants.offsets[currentCamera]

    local sideFactor = direction == 'left' and 1 or -1
    local reverseFactor = reverseCamera and -1 or 1

    local camCoords = GetOffsetFromEntityInWorldCoords(
        cache.ped,
        (coords.x + offset.x) * sideFactor * reverseFactor,
        (coords.y + offset.y) * reverseFactor,
        coords.z
    )

    local camPoint = GetOffsetFromEntityInWorldCoords(cache.ped, point.x, point.y, point.z)

    local tmpCamera = CreateCameraWithParams(
        'DEFAULT_SCRIPTED_CAMERA',
        camCoords.x,
        camCoords.y,
        camCoords.z,
        0.0,
        0.0,
        0.0,
        50.0,
        false,
        0
    )

    PointCamAtCoord(tmpCamera, camPoint.x, camPoint.y, camPoint.z)

    SetCamActiveWithInterp(tmpCamera, cameraHandle, 1000, 1, 1)

    isCameraInterpolating = true

    CreateThread(function()
        repeat
            Wait(500)
        until not IsCamInterpolating(cameraHandle) and IsCamActive(tmpCamera)

        DestroyCam(cameraHandle, false)

        cameraHandle = tmpCamera
        isCameraInterpolating = false
    end)
end

local playerCoords

---@param ped integer
function client.pedTurnAround(ped)
    reverseCamera = not reverseCamera

    local sequenceTaskId = OpenSequenceTask() or 0

    if sequenceTaskId ~= 0 then
        TaskGoStraightToCoord(
            0,
            playerCoords.x,
            playerCoords.y,
            playerCoords.z,
            8.0,
            -1,
            GetEntityHeading(ped) - 180.0,
            0.1
        )
        TaskStandStill(0, -1)

        CloseSequenceTask(sequenceTaskId)

        ClearPedTasks(ped)
        TaskPerformSequence(ped, sequenceTaskId)
        ClearSequenceTask(sequenceTaskId)
    end
end

---@param data table
---@param typeClothes string
function client.wearClothes(data, typeClothes)
    local dataClothes = constants.dataClothes[typeClothes]
    local animationsOn = dataClothes.animations.on
    local appliedComponents = data.components

    local gender = client.getPedDecorationType(cache.ped)

    local components = dataClothes.components[gender]
    local props = dataClothes.props[gender]
    local appliedProps = data.props

    lib.requestAnimDict(animationsOn.dict)

    for i = 1, #components do
        local componentId = components[i][1]

        for j = 1, #appliedComponents do
            local applied = appliedComponents[j]

            if applied.component_id == componentId then
                SetPedComponentVariation(cache.ped, componentId, applied.drawable, applied.texture, 2)
            end
        end
    end

    for i = 1, #props do
        local propId = props[i][1]

        for j = 1, #appliedProps do
            local applied = appliedProps[j]

            if applied.prop_id == propId then
                SetPedPropIndex(cache.ped, propId, applied.drawable, applied.texture, true)
            end
        end
    end

    TaskPlayAnim(
        cache.ped,
        animationsOn.dict,
        animationsOn.anim,
        3.0,
        3.0,
        animationsOn.duration,
        animationsOn.move,
        0,
        false,
        false,
        false
    )
end

---@param typeClothes string
function client.removeClothes(typeClothes)
    local dataClothes = constants.dataClothes[typeClothes]
    local animationsOff = dataClothes.animations.off

    local gender = client.getPedDecorationType(cache.ped)

    local components = dataClothes.components[gender]
    local props = dataClothes.props[gender]

    lib.requestAnimDict(animationsOff.dict)

    for i = 1, #components do
        local component = components[i]
        SetPedComponentVariation(cache.ped, component[1], component[2], 0, 2)
    end

    for i = 1, #props do
        ClearPedProp(cache.ped, props[i][1])
    end

    TaskPlayAnim(
        cache.ped,
        animationsOff.dict,
        animationsOff.anim,
        3.0,
        3.0,
        animationsOff.duration,
        animationsOff.move,
        0,
        false,
        false,
        false
    )
end

function client.getCollections()
    local components = {}

    for componentId = 0, 11 do
        components[componentId] = {}

        local numDrawables = GetNumberOfPedDrawableVariations(cache.ped, componentId)
        for drawableId = 0, numDrawables - 1 do
            table.insert(components[componentId], {
                name = GetPedCollectionNameFromDrawable(cache.ped, componentId, drawableId),
                index = GetPedCollectionLocalIndexFromDrawable(cache.ped, componentId, drawableId),
            })
        end
    end

    local props = {}

    for anchorPoint = 0, 7 do
        props[anchorPoint] = {}

        local numProps = GetNumberOfPedPropDrawableVariations(cache.ped, anchorPoint)
        for propId = 0, numProps - 1 do
            table.insert(props[anchorPoint], {
                name = GetPedCollectionNameFromProp(cache.ped, anchorPoint, propId),
                index = GetPedCollectionLocalIndexFromProp(cache.ped, anchorPoint, propId),
            })
        end
    end

    return {
        components = components,
        props = props,
    }
end

---@param cb fun(appearance?: table)
function client.startPlayerCustomization(cb, conf)
    playerAppearance = client.getPedAppearance(cache.ped)

    callback = cb

    if not conf then
        conf = config.defaultCustomizationConfig
    end

    cfg = conf

    playerCoords = GetEntityCoords(cache.ped, true)
    playerHeading = GetEntityHeading(cache.ped)

    reverseCamera = false
    isCameraInterpolating = false

    client.setCamera('default')

    RenderScriptCams(true, false, 0, true, true)
    TaskStandStill(cache.ped, -1)

    exports.ui:setAppearanceVisible(true)
end

---@param appearance table?
function client.exitPlayerCustomization(appearance)
    RenderScriptCams(false, false, 0, true, true)
    DestroyCam(cameraHandle, false)

    ClearPedTasks(cache.ped)

    exports.ui:setAppearanceVisible(false)

    if not appearance then
        client.setPlayerAppearance(client.getAppearance())
    else
        client.setPedTattoos(cache.ped, appearance.tattoos)
    end

    if callback then
        callback(appearance)
    end

    callback = nil
    cfg = nil

    playerAppearance = nil

    playerCoords = nil

    cameraHandle = nil
    currentCamera = nil
    reverseCamera = nil

    isCameraInterpolating = nil
end

exports('startPlayerCustomization', client.startPlayerCustomization)
