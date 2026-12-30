local defaultPeds = require '@core.data.default-peds'
local constants = require 'game.constants'
local pedModels = require 'data.peds'

local shop = exports.shop

local PED_TATTOOS = {}
local pedModelsByHash = {}

for i = 1, #pedModels do
    local model = pedModels[i]

    pedModelsByHash[joaat(model)] = model
end

---@param num number
---@return number
local function tofloat(num)
    return num + 0.0
end

---@param ped integer
---@return boolean
local function isPedFreemodeModel(ped)
    local model = GetEntityModel(ped)
    return model == `mp_m_freemode_01` or model == `mp_f_freemode_01`
end

---@param ped number entity id
---@return string
--- Get the model name from an entity's model hash
local function getPedModel(ped)
    return pedModelsByHash[GetEntityModel(ped)]
end

---@param ped number entity id
---@return table<number, table<string, number>>
local function getPedComponents(ped)
    local size = #constants.pedComponentIds
    local components = table.create(size, 0)

    for i = 1, size do
        local componentId = constants.pedComponentIds[i]

        local drawableId = GetPedDrawableVariation(ped, componentId)

        components[i] = {
            component_id = componentId,
            drawable = drawableId,
            collectionName = GetPedCollectionNameFromDrawable(ped, componentId, drawableId),
            localIndex = GetPedCollectionLocalIndexFromDrawable(ped, componentId, drawableId),
            texture = GetPedTextureVariation(ped, componentId),
        }
    end

    return components
end

---@param ped number entity id
---@return table<number, table<string, number>>
local function getPedProps(ped)
    local size = #constants.pedPropsIds
    local props = table.create(size, 0)

    for i = 1, size do
        local anchorPoint = constants.pedPropsIds[i]

        local propId = GetPedPropIndex(ped, anchorPoint)

        props[i] = {
            prop_id = anchorPoint,
            drawable = propId,
            collectionName = GetPedCollectionNameFromProp(ped, anchorPoint, propId),
            localIndex = GetPedCollectionLocalIndexFromProp(ped, anchorPoint, propId),
            texture = GetPedPropTextureIndex(ped, anchorPoint),
        }
    end

    return props
end

---@param ped number entity id
---@return table <number, number>
---```
---{ shapeFirst, shapeSecond, shapeThird, skinFirst, skinSecond, skinThird, shapeMix, skinMix, thirdMix }
---```
local function getPedHeadBlend(ped)
    -- GET_PED_HEAD_BLEND_DATA
    local shapeFirst, shapeSecond, shapeThird, skinFirst, skinSecond, skinThird, shapeMix, skinMix, thirdMix =
        Citizen.InvokeNative(
            0x2746BD9D88C5C5D0,
            ped,
            Citizen.PointerValueIntInitialized(0),
            Citizen.PointerValueIntInitialized(0),
            Citizen.PointerValueIntInitialized(0),
            Citizen.PointerValueIntInitialized(0),
            Citizen.PointerValueIntInitialized(0),
            Citizen.PointerValueIntInitialized(0),
            Citizen.PointerValueFloatInitialized(0),
            Citizen.PointerValueFloatInitialized(0),
            Citizen.PointerValueFloatInitialized(0)
        )

    shapeMix = tonumber(string.sub(shapeMix, 0, 4))
    if shapeMix > 1 then
        shapeMix = 1
    end

    skinMix = tonumber(string.sub(skinMix, 0, 4))
    if skinMix > 1 then
        skinMix = 1
    end

    if not thirdMix then
        thirdMix = 0
    end

    thirdMix = tonumber(string.sub(thirdMix, 0, 4))
    if thirdMix > 1 then
        thirdMix = 1
    end

    return {
        shapeFirst = shapeFirst,
        shapeSecond = shapeSecond,
        shapeThird = shapeThird,
        skinFirst = skinFirst,
        skinSecond = skinSecond,
        skinThird = skinThird,
        shapeMix = shapeMix,
        skinMix = skinMix,
        thirdMix = thirdMix,
    }
end

---@param ped number entity id
---@return table<number, table<string, number>>
local function getPedFaceFeatures(ped)
    local size = #constants.faceFeatures
    local faceFeatures = table.create(0, size)

    for i = 1, size do
        local feature = constants.faceFeatures[i]
        faceFeatures[feature] = math.round(GetPedFaceFeature(ped, i - 1), 1)
    end

    return faceFeatures
end

---@param ped number entity id
---@return table<number, table<string, number>>
local function getPedHeadOverlays(ped)
    local size = #constants.headOverlays
    local headOverlays = table.create(0, size)

    for i = 1, size do
        local overlay = constants.headOverlays[i]
        local hasOverlay, value, _, firstColor, secondColor, opacity = GetPedHeadOverlayData(ped, i - 1)

        if hasOverlay and value ~= 255 and value ~= -1 then
            opacity = math.round(opacity, 1)
        else
            value = 0
            opacity = 0
            firstColor, secondColor = 0, 0
        end

        headOverlays[overlay] =
            { style = value, opacity = opacity, color = firstColor, secondColor = secondColor }
    end

    return headOverlays
end

---@param ped number entity id
---@return table<string, number>
local function getPedHair(ped)
    return {
        style = GetPedDrawableVariation(ped, 2),
        color = math.max(0, GetPedHairColor(ped)),
        highlight = math.max(0, GetPedHairHighlightColor(ped)),
        texture = GetPedTextureVariation(ped, 2),
    }
end

---@param ped integer
---@return string
local function getPedDecorationType(ped)
    local pedModel = GetEntityModel(ped)
    local decorationType

    if pedModel == `mp_m_freemode_01` then
        decorationType = 'male'
    elseif pedModel == `mp_f_freemode_01` then
        decorationType = 'female'
    else
        decorationType = IsPedMale(ped) and 'male' or 'female'
    end

    return decorationType
end

local function getPedAppearance(ped)
    local eyeColor = GetPedEyeColor(ped)

    return {
        model = getPedModel(ped) or 'mp_m_freemode_01',
        headBlend = getPedHeadBlend(ped),
        faceFeatures = getPedFaceFeatures(ped),
        headOverlays = getPedHeadOverlays(ped),
        components = getPedComponents(ped),
        props = getPedProps(ped),
        hair = getPedHair(ped),
        tattoos = client.getPedTattoos(ped),
        eyeColor = eyeColor >= 0 and eyeColor < #constants.eyeColors and eyeColor or 0,
    }
end

local function setPedHeadBlend(ped, headBlend)
    if headBlend and isPedFreemodeModel(ped) then
        SetPedHeadBlendData(
            ped,
            headBlend.shapeFirst,
            headBlend.shapeSecond,
            headBlend.shapeThird,
            headBlend.skinFirst,
            headBlend.skinSecond,
            headBlend.skinThird,
            tofloat(headBlend.shapeMix or 0),
            tofloat(headBlend.skinMix or 0),
            tofloat(headBlend.thirdMix or 0),
            false
        )
    end
end

local function setPedFaceFeatures(ped, faceFeatures)
    if faceFeatures then
        for k, v in pairs(constants.faceFeatures) do
            SetPedFaceFeature(ped, k - 1, tofloat(faceFeatures[v]))
        end
    end
end

local function setPedHeadOverlays(ped, headOverlays)
    if headOverlays then
        for k, v in pairs(constants.headOverlays) do
            local headOverlay = headOverlays[v]
            SetPedHeadOverlay(ped, k - 1, headOverlay.style, tofloat(headOverlay.opacity))

            if headOverlay.color then
                local colorType = 1

                if v == 'blush' or v == 'lipstick' or v == 'makeUp' then
                    colorType = 2
                end

                SetPedHeadOverlayColor(ped, k - 1, colorType, headOverlay.color, headOverlay.secondColor)
            end
        end
    end
end

local function setTattoos(ped, tattoos, style)
    ClearPedDecorations(ped)

    for _, value in pairs(tattoos) do
        if type(value) == 'string' then
            shop:ApplyTattooItemToPed(ped, value)
        elseif value[1] and value[2] then
            AddPedDecorationFromHashes(ped, value[1], value[2])
        end
    end
end

---@param ped integer
---@param hair table
---@param tattoos? table
local function setPedHair(ped, hair, tattoos)
    if not hair then
        return
    end

    SetPedComponentVariation(ped, 2, hair.style, hair.texture, 0)
    SetPedHairColor(ped, hair.color, hair.highlight)

    if isPedFreemodeModel(ped) then
        setTattoos(ped, tattoos or PED_TATTOOS, hair.style)
    end
end

---@param ped integer
---@param eyeColor integer
local function setPedEyeColor(ped, eyeColor)
    if not eyeColor then
        return
    end

    SetPedEyeColor(ped, eyeColor)
end

---@param ped integer
---@param component table|string
---@param useGlobalId boolean
local function setPedComponent(ped, component, useGlobalId)
    if type(component) == 'string' then
        shop:ApplyClothingItemToPed(ped, component)
        return
    end

    if not component then
        return
    end

    if isPedFreemodeModel(ped) and (component.component_id == 0 or component.component_id == 2) then
        return
    end

    if
        not exports.gangclothing:CanWear(
            ped,
            false,
            component.component_id,
            component.drawable,
            component.texture,
            component.collectionName,
            component.localIndex,
            useGlobalId
        )
    then
        return false
    end

    if not useGlobalId and component.localIndex then
        SetPedCollectionComponentVariation(
            ped,
            component.component_id,
            component.collectionName,
            component.localIndex,
            component.texture,
            0
        )
    else
        SetPedComponentVariation(ped, component.component_id, component.drawable, component.texture, 0)
    end
end

---@param ped integer
---@param components table|string[]
local function setPedComponents(ped, components)
    if not components then
        return
    end

    for _, v in pairs(components) do
        setPedComponent(ped, v, false)
    end
end

---@param ped integer
---@param prop table|string
---@param useGlobalId boolean
local function setPedProp(ped, prop, useGlobalId)
    if type(prop) == 'string' then
        shop:ApplyClothingItemToPed(ped, prop)
        return
    end

    if not prop then
        return
    end

    if
        not exports.gangclothing:CanWear(
            ped,
            true,
            prop.prop_id,
            prop.drawable,
            prop.texture,
            prop.collectionName,
            prop.localIndex,
            useGlobalId
        )
    then
        return false
    end

    if useGlobalId or not prop.localIndex then
        if prop.drawable == -1 then
            ClearPedProp(ped, prop.prop_id)
        else
            SetPedPropIndex(ped, prop.prop_id, prop.drawable, prop.texture, false)
        end
    else
        if prop.localIndex == -1 then
            ClearPedProp(ped, prop.prop_id)
        else
            SetPedCollectionPropIndex(
                ped,
                prop.prop_id,
                prop.collectionName,
                prop.localIndex,
                prop.texture,
                false
            )
        end
    end
end

---@param ped integer
---@param props table
local function setPedProps(ped, props)
    if not props then
        return
    end

    for _, v in pairs(props) do
        setPedProp(ped, v, false)
    end
end

local function setPedTattoos(ped, tattoos)
    PED_TATTOOS = tattoos
    setTattoos(ped, tattoos)
end

local function getPedTattoos(ped)
    return GetPedDecorations(ped)
end

local function addPedTattoo(ped, tattoos)
    setTattoos(ped, tattoos)
end

local function removePedTattoo(ped, tattoos)
    setTattoos(ped, tattoos)
end

local function setPreviewTattoo(ped, tattoos, tattoo)
    local isMale = client.getPedDecorationType(ped) == 'male'
    local tattooGender = isMale and tattoo.hashMale or tattoo.hashFemale

    ClearPedDecorations(ped)
    AddPedDecorationFromHashes(ped, joaat(tattoo.collection), tattooGender)

    for k in pairs(tattoos) do
        for i = 1, #tattoos[k] do
            local aTattoo = tattoos[k][i]

            if aTattoo.name ~= tattoo.name then
                local aTattooGender = isMale and aTattoo.hashMale or aTattoo.hashFemale

                AddPedDecorationFromHashes(ped, joaat(aTattoo.collection), joaat(aTattooGender))
            end
        end
    end
end

---@param ped integer
---@param appearance table
local function setPedAppearance(ped, appearance)
    if not ped or not appearance then
        return
    end

    setPedComponents(ped, appearance.components)
    setPedProps(ped, appearance.props)

    if appearance.headBlend and isPedFreemodeModel(ped) then
        setPedHeadBlend(ped, appearance.headBlend)
    end
    if appearance.faceFeatures then
        setPedFaceFeatures(ped, appearance.faceFeatures)
    end
    if appearance.headOverlays then
        setPedHeadOverlays(ped, appearance.headOverlays)
    end
    if appearance.hair then
        setPedHair(ped, appearance.hair, appearance.tattoos)
    end
    if appearance.eyeColor then
        setPedEyeColor(ped, appearance.eyeColor)
    end
    if appearance.tattoos then
        setPedTattoos(ped, appearance.tattoos)
    end
end

local function setPlayerModel(model)
    model = lib.requestModel(model, 30000)

    local loadout = exports.core:CapturePedLoadout(PlayerPedId())
    SetPlayerModel(cache.playerId, model)

    while cache.ped ~= PlayerPedId() do
        Wait(0)
    end
    exports.core:RestorePedLoadout(PlayerPedId(), loadout)
    SetModelAsNoLongerNeeded(model)

    if isPedFreemodeModel(cache.ped) then
        if model == `mp_m_freemode_01` then
            setPedAppearance(cache.ped, defaultPeds.male)
        elseif model == `mp_f_freemode_01` then
            setPedAppearance(cache.ped, defaultPeds.female)
        end
    end

    PED_TATTOOS = {}
end

---@param appearance table
local function setPlayerAppearance(appearance)
    if not appearance then
        return
    end

    setPlayerModel(appearance.model)
    setPedAppearance(cache.ped, appearance)
end

exports('getPedModel', getPedModel)
exports('getPedComponents', getPedComponents)
exports('getPedProps', getPedProps)
exports('getPedHeadBlend', getPedHeadBlend)
exports('getPedFaceFeatures', getPedFaceFeatures)
exports('getPedHeadOverlays', getPedHeadOverlays)
exports('getPedHair', getPedHair)
exports('getPedAppearance', getPedAppearance)
exports('getPedDecorationType', getPedDecorationType)

exports('setPlayerModel', setPlayerModel)
exports('setPedHeadBlend', setPedHeadBlend)
exports('setPedFaceFeatures', setPedFaceFeatures)
exports('setPedHeadOverlays', setPedHeadOverlays)
exports('setPedHair', setPedHair)
exports('setPedEyeColor', setPedEyeColor)
exports('setPedComponent', setPedComponent)
exports('setPedComponents', setPedComponents)
exports('setPedProp', setPedProp)
exports('setPedProps', setPedProps)
exports('setPlayerAppearance', setPlayerAppearance)
exports('setPedAppearance', setPedAppearance)
exports('setPedTattoos', setPedTattoos)

client = {
    getPedAppearance = getPedAppearance,
    setPlayerModel = setPlayerModel,
    setPedHeadBlend = setPedHeadBlend,
    setPedFaceFeatures = setPedFaceFeatures,
    setPedHair = setPedHair,
    setPedHeadOverlays = setPedHeadOverlays,
    setPedEyeColor = setPedEyeColor,
    setPedComponent = setPedComponent,
    setPedProp = setPedProp,
    setPlayerAppearance = setPlayerAppearance,
    setPedAppearance = setPedAppearance,
    getPedDecorationType = getPedDecorationType,
    isPedFreemodeModel = isPedFreemodeModel,
    setPreviewTattoo = setPreviewTattoo,
    setPedTattoos = setPedTattoos,
    getPedTattoos = getPedTattoos,
    addPedTattoo = addPedTattoo,
    removePedTattoo = removePedTattoo,
    getPedModel = getPedModel,
    setPedComponents = setPedComponents,
    setPedProps = setPedProps,
    getPedComponents = getPedComponents,
    getPedProps = getPedProps,
}
