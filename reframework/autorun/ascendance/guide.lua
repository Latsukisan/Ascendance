-- Button guide and the training area's action log. A beta move runs on a base game action that has its own guide
-- id, so the id is replaced while the move plays. Rows that need Boost are hidden without it.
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
    play_guide_tab = { "app.GUI600200PartsContentsList", "setupTab(System.Int32, System.Int32)" },
}

-- The play guide of the menu: the left list has the categories, the other one the pages of a tab.
local PLAY = core.api {
    tabs = { "app.GUI600200PartsContentsList", "setupCategory()" },
    page = { "app.GUI600200PartsContentsList", "updateListItem(System.Int32, via.gui.SelectItem, System.Int32)" },
    pages_owner = { "app.GUI600200PartsContentsList", "get_MyOwner()" },
    dots = { "app.GUI600200PartsContentsList", "get__PartsDotTab()" },
    category = { "app.GUI600200PartsCategoryList", "updateListItem(System.Int32, via.gui.SelectItem, System.Int32)" },
    categories_owner = { "app.GUI600200PartsCategoryList", "get_MyOwner()" },
    mode = { "app.GUI600200", "get_Mode()" },
    data = { "app.GUI600200", "get_DataLists()" },
    selected = { "app.GUI600200", "get_CurrentCategoryIndex()" },
    steps = { "app.GUI600200.WPTData", "get_Datas()" },
    id = { "app.user_data.WeaponTutorial.cData", "get_DataId()" },
    dot_color = { "app.cGUIDotTab", "setColor(System.Int32, app.cGUIDotTab.DotColorType)" },
    pattern = { "via.gui.Control", "set_StatePattern(System.UInt32)" },
}

local WEAPON_PAGES = core.enum("app.GUI600200.MODE", "WEAPON")
local YELLOW = core.enum("app.cGUIDotTab.DotColorType", "YELLOW")
local BLUE = core.enum("app.cGUIDotTab.DotColorType", "BLUE")

local GUID_SIZE = 16
local ARRAY_DATA = 0x20 -- offset of the first element in a managed array

local swapped -- address of the action whose guide id was replaced
local covered -- the sub action's own guide id, put back afterwards

-- The guide reads the id every frame, and every change adds a line to the training log. The carrier's id must never
-- show, so this uses the current action, not the snapshot.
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

        -- overrides what the carrier requested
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

-- True if the view has exactly the row's pad keys, in order. Unused slots are ignored.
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

-- Two rows can differ only in how the button is pressed (mashed or once).
local function same_press(view, input)
    local types = input and view:get_field("PadKeyInputTypes")
    return not types or types:get_size() == 0 or number(types:get_element(0)) == input
end

-- param is an app.ACTION_GUIDE_PL_PARAM, its rows are app.ACTION_GUIDE_VIEW_PARAM
local function hide(param, weapon, rules)
    local rows = param and rules.conditional[param:get_field("ActionGuideID")]
    local views = rows and param:get_field("TransitionActionParams")
    for i = 0, views and views:get_size() - 1 or -1 do
        local view = views:get_element(i)
        for _, row in ipairs(view and rows or {}) do
            if view:get_field("ActionGuideID") == row.transition and not weapon.guide_when(row.when)
                and same_keys(view:get_field("PadKeys"), row.keys, rules.pad_invalid)
                and same_press(view, row.input) then
                view:set_field("ViewType", 0) -- only hidden for this frame, the game refills it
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

-- Labels of the play guide's Boost tabs.
function guide.label_tabs(tabs)
    local list = sdk.find_type_definition("app.GUI600200PartsContentsList")
    local labels = list and list:get_field("_TabMsgs")
    if not labels or not API.play_guide_tab then
        return
    end

    sdk.hook(list:get_method(API.play_guide_tab), function()
        core.guard("play guide", function()
            local guids = labels:get_data(nil)

            for _, tab in ipairs(tabs) do
                if guids and tab.index < guids:get_size() then
                    for k = 1, 4 do
                        guids:write_dword(ARRAY_DATA + tab.index * GUID_SIZE + 4 * (k - 1), tab.name[k])
                    end
                end
            end
        end)
    end)
end

local function at(list, i)
    return list and i >= 0 and i < list:call("get_Count") and list:call("get_Item", i) or nil
end

-- Runs fn(list part, index, item) after a method of the play guide, with the method's own arguments.
local function after(type_name, method, fn)
    local part, index, item

    sdk.hook(sdk.find_type_definition(type_name):get_method(method), function(args)
        part, index, item = args[2], args[3], args[4]
    end, function(retval)

        core.guard("play guide", fn, sdk.to_managed_object(part), index, item)
        return retval
    end)
end

-- The beta shows the pages it added in blue: their boxes, the dot of their tab and the name of their category.
-- new = { weapon = marks, general = marks }, marks = { pages, tabs, categories }, each a set of page ids. A tab or a
-- category is known by its first page.
function guide.mark_new(new)
    if not (PLAY.tabs and PLAY.page and PLAY.category and PLAY.pattern and PLAY.dot_color) then
        return
    end

    local function marks(owner)
        return owner:call(PLAY.mode) == WEAPON_PAGES and new.weapon or new.general
    end

    local function first_page(tab)
        local row = at(tab, 0)
        local page = row and at(row:call(PLAY.steps), 0)
        return page and page:call(PLAY.id)
    end

    local function paint(control, blue)
        if control then
            control:call(PLAY.pattern, blue and 1 or 0)
        end
    end

    after("app.GUI600200PartsContentsList", PLAY.tabs, function(part)
        local owner = part:call(PLAY.pages_owner)
        local tabs = at(owner:call(PLAY.data), owner:call(PLAY.selected))
        local count = tabs and tabs:call("get_Count") or 0

        -- a single tab has no dots
        for i = 0, count > 1 and count - 1 or -1 do
            local blue = marks(owner).tabs[first_page(at(tabs, i))]
            part:call(PLAY.dots):call(PLAY.dot_color, i, blue and BLUE or YELLOW)
        end
    end)

    after("app.GUI600200PartsContentsList", PLAY.page, function(part, index, item)
        local owner = part:call(PLAY.pages_owner)
        local tabs = at(owner:call(PLAY.data), owner:call(PLAY.selected))
        local row = at(at(tabs, part:get_field("_LoaderTabIndex")), sdk.to_int64(index) & 0xFFFFFFFF)
        local steps = row and row:call(PLAY.steps)
        local box = core.find_control(sdk.to_managed_object(item), "PNL_List00")
        if not steps or not box then
            return
        end

        -- a page without follow-ups may use either kind of box
        for i = 0, steps:call("get_Count") - 1 do
            local blue = marks(owner).pages[at(steps, i):call(PLAY.id)]
            paint(core.find_control(box, "PNL_List_2line/PNL_List_2line_" .. i + 1), blue)

            if i == 0 then
                paint(core.find_control(box, "PNL_List_1line"), blue)
            end
        end
    end)

    after("app.GUI600200PartsCategoryList", PLAY.category, function(part, index, item)
        local owner = part:call(PLAY.categories_owner)
        local tabs = at(owner:call(PLAY.data), sdk.to_int64(index) & 0xFFFFFFFF)
        paint(sdk.to_managed_object(item), marks(owner).categories[first_page(at(tabs, 0))])
    end)
end

return guide
