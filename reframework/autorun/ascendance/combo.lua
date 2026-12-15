-- Recommended combos in the training area. The beta shows three Boost combos while Boost is on, so this points the
-- three combo rows to the added Boost rows, and back when Boost ends.
local core = require("ascendance.core")

local combo = {}

local API = core.api {
    display = { "app.GUI600100",
        "updateTrainingRecommendComboDisplay(app.WeaponDef.TYPE, System.Boolean, System.Boolean)" },
    setting = { "app.VariousDataManager", "get_Setting()" },
    guide = { "app.user_data.VariousDataManagerSetting", "get_ActionGuideSetting()" },
    values = { "ace.user_data.ExcelUserData", "get_Values()" },
}

local ID, NAME = "_ComboID", "_ComboName" -- same fields in every weapon's combo row class

local shown = {} -- per weapon. true: Boost combos, false: the game's own, nil: not known yet
local broken = {}

-- rules.rows[i] = { id, name, base_id, base_name }. Names are Guids as four dwords. Writes nothing unless every row
-- has one of its two known ids.
local function point(rules, boosted)
    local manager = sdk.get_managed_singleton("app.VariousDataManager")
    local setting = manager and manager:call(API.setting)
    local guide = setting and setting:call(API.guide)
    local data = guide and guide:call(rules.table)
    local values = data and data:call(API.values)

    if not values or values:get_size() < #rules.rows then
        return false
    end

    local writes = {}

    for i, entry in ipairs(rules.rows) do
        local row = values:get_element(i - 1)
        local td = row and row:get_type_definition()
        local id, name = td and td:get_field(ID), td and td:get_field(NAME)

        if not id or not name then
            return false
        end

        local id_at, name_at = id:get_offset_from_base(), name:get_offset_from_base()
        local now, first = row:read_dword(id_at) & 0xFFFFFFFF, row:read_dword(name_at) & 0xFFFFFFFF
        if now ~= row:get_field(ID) or (now ~= entry.id and now ~= entry.base_id)
            or (first ~= entry.name[1] and first ~= entry.base_name[1]) then
            return false
        end

        writes[#writes + 1] = {
            row,
            id_at,
            name_at,
            boosted and entry.id or entry.base_id,
            boosted and entry.name or entry.base_name
        }
    end

    for _, w in ipairs(writes) do
        w[1]:write_dword(w[2], w[4])

        for k = 1, 4 do
            w[1]:write_dword(w[3] + 4 * (k - 1), w[5][k])
        end
    end

    return true
end

function combo.install(weapon_of)
    local gui = sdk.find_type_definition("app.GUI600100")
    if not gui or not API.display or not API.setting or not API.guide or not API.values then
        return
    end

    sdk.hook(gui:get_method(API.display), function(args)
        local p = core.player
        local weapon = p and weapon_of(p)
        local rules = weapon and weapon.combo_rules
        if not rules or broken[p.weapon] or sdk.to_int64(args[3]) & 0xFFFFFFFF ~= p.weapon then
            return
        end

        local want = core.cfg.enabled == true and weapon.combo_when ~= nil and weapon.combo_when() == true
        if want == shown[p.weapon] then
            return
        end

        core.guard("training combos", function()
            if not point(rules, want) then
                broken[p.weapon] = true
                core.fail("training combos", "combo table not as expected; the lines stay the game's own")
                return
            end

            shown[p.weapon] = want
            sdk.to_managed_object(args[2]):set_field("_ComboLastDispWeaponType", -1) -- forces the screen to rebuild its lines
        end)
    end)
end

return combo
