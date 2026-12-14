-- Button guide and the training area's action log. A hosted move runs on a retail action that has its own
-- guide id, so the id is swapped for the beta's while the move plays. Rows that need Boost are hidden without it.
local core = require("ascendance.core")

local guide = {}

local API = core.api {
    update = { "app.cGUIActionGuideController", "update()" },
    view = { "app.cGUIActionGuideController", "updateActionGuideViewParam()" },
    info = { "app.HunterCharacter", "get_CurrentActionInfo()" },
    sub_info = { "app.HunterCharacter", "get_CurrentSubActionInfo()" },
    prev_info = { "app.HunterCharacter", "get_PrevActionInfo()" },
    prev_set = { "app.HunterCharacter.cPrevActionInfo", "set_ActionGuideID(System.Int32)" },
    sub_get = { "app.HunterCharacter.cCurSubActionInfo", "get_ActionGuideID()" },
    sub_set = { "app.HunterCharacter.cCurSubActionInfo", "set_ActionGuideID(System.Int32)" },
    set_id = { "app.HunterCharacter.cCurActionInfo", "set_ActionGuideID(System.Int32)" },
    own_id = { "app.cHunterBaseActionBase", "get_ActionGuideID()" },
    action = { "ace.cActionController", "get_CurrentAction()" },
}

local swapped -- address of the action whose guide id was replaced
local covered -- the sub action's own guide id, restored afterwards

-- The guide reads the id every frame, and any change of id adds a line to the training log. The carrier's own
-- id must never show, so this uses the action the hunter is in right now and not the script's older snapshot.
local function swap(controller, p, weapon)
    local hunter = p.hunter
    local info = hunter:call(API.info)
    local action = hunter:call(core.API.base_controller):call(API.action)
    if not info or not action then
        return
    end

    local sub = API.sub_info and API.sub_get and API.sub_set and hunter:call(API.sub_info)
    local want, call = weapon.guide_id(p, core.live_action(hunter))
    if want then
        info:call(API.set_id, want)
        local previous = API.prev_info and API.prev_set and hunter:call(API.prev_info)
        if previous then
            previous:call(API.prev_set, want)
        end

        if sub and sub:call(API.sub_get) ~= -1 then
            covered = sub:call(API.sub_get)
            sub:call(API.sub_set, -1)
        end

        -- overrides whatever the carrier's own state requested
        controller:set_field("_ProgramCallActionGuideID", call or -1)

        if call then
            controller:set_field("_RequestGuideIDType", weapon.guide_type)
        end

        swapped = action:get_address()
    elseif swapped then
        if swapped == action:get_address() and API.own_id then
            info:call(API.set_id, action:call(API.own_id))
        end

        if covered and sub and sub:call(API.sub_get) == -1 then
            sub:call(API.sub_set, covered)
        end

        swapped, covered = nil, nil
    end
end

local function number(x)
    if type(x) == "number" then
        return x
    end

    local ok, value = pcall(function() return x:get_field("value__") end)
    return ok and type(value) == "number" and value or nil
end

-- True if the view has exactly the row's pad keys, in order, ignoring unused slots.
local function same_keys(keys, wanted, invalid)
    if not keys then
        return false
    end

    local n = 0

    for i = 0, keys:get_size() - 1 do
        local key = number(keys:get_element(i))
        if key ~= invalid then
            n = n + 1
            if key ~= nil and key ~= wanted[n] then
                return false
            end
        end
    end

    return n == #wanted
end

-- param is an app.ACTION_GUIDE_PL_PARAM, its rows are app.ACTION_GUIDE_VIEW_PARAM
local function hide(param, weapon, rules)
    local rows = param and rules.conditional[param:get_field("ActionGuideID")]
    local views = rows and param:get_field("TransitionActionParams")
    for i = 0, views and views:get_size() - 1 or -1 do
        local view = views:get_element(i)
        for _, row in ipairs(view and rows or {}) do
            if view:get_field("ActionGuideID") == row.transition and not weapon.guide_when(row.when)
                and same_keys(view:get_field("PadKeys"), row.keys, rules.pad_invalid) then
                view:set_field("ViewType", 0) -- the game refills this every frame, so the row is only hidden for now
            end
        end
    end
end

function guide.install(weapon_of)
    local controller = sdk.find_type_definition("app.cGUIActionGuideController")
    local shapes = sdk.find_type_definition("app.ACTION_GUIDE_PL_PARAM")
        and sdk.find_type_definition("app.ACTION_GUIDE_VIEW_PARAM") and sdk.find_type_definition("app.PlayerKey.PAD")

    if not controller or not API.update or not API.info or not API.set_id or not API.action then
        return
    end

    local function hook(method, fn)
        sdk.hook(controller:get_method(method), function(args)
            local p = core.cfg.enabled and core.player
            local weapon = p and weapon_of(p)
            if weapon and weapon.guide_id then
                core.guard("button guide", fn, sdk.to_managed_object(args[2]), p, weapon)
            end
        end)
    end

    hook(API.update, swap)

    if API.view and shapes then
        hook(API.view, function(object, _, weapon)
            local rules = weapon.guide_when and weapon.guide_rules
            if not rules then
                return
            end

            hide(object:get_field("_CurrentActionGuideParam"), weapon, rules)
            hide(object:get_field("_CurrentProgramCallActionGuideParam"), weapon, rules)
        end)
    end
end

return guide
