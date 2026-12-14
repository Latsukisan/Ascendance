-- Loads the beta's sound trigger lists into the hunter's own sound container, once per hunter. That container
-- is the one HunterCharacter.callSoundTrigger and the motions' sound tracks use.
local core = require("ascendance.core")
local hud = require("ascendance.data.common").hud

local sound = { checked = nil }
local _, gauge = next(hud and hud.sounds or {})

local API = core.api {
    object = { "app.CharacterBase", "get_GameObject()" },
    component = { "via.GameObject", "getComponent(System.Type)" },
    lists = { "soundlib.SoundContainer", "get_AllTriggerInfoListData()" },
    triggers = { "soundlib.SoundTriggerInfoListData", "get_TriggerInfoList()" },
    id = { "soundlib.SoundTriggerInfo", "get_TriggerId()" },
    load = { "soundlib.SoundContainer", "dynamicLoadContainerList(soundlib.SoundContainableUserData)" },
    call = { "app.HunterCharacter", "callSoundTrigger(System.UInt32)" },
    banks = { "soundlib.SoundContainer", "get_BankResourceList()" },
    bank_path = { "via.simplewwise.BankResourceHolder", "get_ResourcePath()" },
    junction = { "soundlib.SoundContainer",
        "junctionTrigger(System.UInt32, via.GameObject, via.GameObject, System.UInt32, System.Boolean)" },
    parameters = { "soundlib.SoundSubManager`1<soundlib.SoundGameParameterManager>", "get_Instance()" },
    set_parameter = { "soundlib.SoundGameParameterManager",
        "setRtpcValue(System.UInt64, System.UInt32, System.Single, System.Boolean, System.Single, System.Boolean)" },
}

local PARAMETERS = "soundlib.SoundSubManager`1<soundlib.SoundGameParameterManager>"

-- Sets a global sound parameter for a while, then puts it back to its default. The beta does this with
-- SoundApplyRtpcByTriggerParam, which retail does not have.
local timed = {}

local function parameter(id, value)
    if not API.parameters or not API.set_parameter then
        return false
    end

    local manager = sdk.find_type_definition(PARAMETERS):get_method(API.parameters):call(nil)
    if not manager then
        return false
    end

    manager:call(API.set_parameter, 0, id, value, true, 0.0, false)
    return true
end

function sound.parameter(id, value, seconds, after)
    if parameter(id, value) then
        timed[id] = { ends = os.clock() + seconds, after = after }
    end
end

-- With `junction`, the trigger goes through the container's junction list, which picks the variant for the
-- state the motion's SoundJunctionTracks set. Without it, this plays like HunterCharacter.callSoundTrigger.
function sound.trigger(hunter, id, junction)
    if junction and API.junction and API.object and API.component then
        local object = hunter:call(API.object)
        local container = object and object:call(API.component, sdk.typeof("soundlib.SoundContainer"))
        if container then
            container:call(API.junction, id, object, nil, 0xFFFFFFFF, false)
            return
        end
    end

    if API.call then
        hunter:call(API.call, id)
    end
end

local ROOT = "Sound/UserData/"

-- { user file, type, one trigger id from it }
local LISTS = {
    { ROOT .. "11_TriggerInfoList/2_00_00/Hunter/HunterCmnGauntlet_TriggerInfoListData.user",
        "soundlib.SoundTriggerInfoListData", 2101543221 },
    { ROOT .. "11_TriggerInfoList/2_00_00/GUI/GUICmn_2_00_00_TriggerInfoListData.user",
        "soundlib.SoundTriggerInfoListData", gauge },
    { ROOT .. "11_TriggerInfoList/2_00_00/Weapon/HunterWp03_Effect_2_00_00_TriggerInfoListData.user",
        "soundlib.SoundTriggerInfoListData", 1113993379 },
}

-- The Long Sword effect bank has no wave data of its own. Without this second bank its sounds are silent.
local MEDIA = { ROOT .. "12_Bank/2_00_00/Weapon/Wp03/Wp03_2_00_00_m_BankListData.user", "soundlib.SoundBankListData",
    "Wp03_Cmn_2_00_00_m" }

local function has_bank(container, name)
    local list = container:call(API.banks)
    for i = 0, list and list:call("get_Count") - 1 or -1 do
        local holder = list:call("get_Item", i)
        local path = holder and holder:call(API.bank_path)
        if type(path) == "string" and path:find(name, 1, true) then
            return true
        end
    end

    return false
end

-- Returns the wanted trigger ids the container already has.
local function known(container, wanted)
    local found, lists = {}, container:call(API.lists)
    for i = 0, lists and lists:call("get_Count") - 1 or -1 do
        local infos = lists:call("get_Item", i):call(API.triggers)
        for j = 0, infos and infos:get_size() - 1 or -1 do
            local id = infos:get_element(j):call(API.id)
            if wanted[id] then
                found[id] = true
            end
        end
    end

    return found
end

function sound.update(p)
    for id, t in pairs(timed) do
        if os.clock() >= t.ends then
            timed[id] = nil
            parameter(id, t.after)
        end
    end

    if not core.warmed() or core.same(sound.checked, p.hunter) then
        return
    end

    sound.checked = p.hunter

    if not API.component or not API.lists or not API.triggers or not API.id or not API.load then
        return
    end

    local container = p.hunter:call(API.object):call(API.component, sdk.typeof("soundlib.SoundContainer"))
    if not container then
        return
    end

    local wanted = {}

    for _, list in ipairs(LISTS) do
        if list[3] then
            wanted[list[3]] = true
        end
    end

    local found = known(container, wanted)

    for _, list in ipairs(LISTS) do
        if list[3] and not found[list[3]] then
            local data = sdk.create_userdata(list[2], list[1])
            if data then
                container:call(API.load, data:add_ref())
            end
        end
    end

    if API.banks and API.bank_path and not has_bank(container, MEDIA[3]) then
        local data = sdk.create_userdata(MEDIA[2], MEDIA[1])
        if data then
            container:call(API.load, data:add_ref())
        end
    end
end

return sound
