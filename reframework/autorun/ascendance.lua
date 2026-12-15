-- Entry point. Each weapon has its own module under ascendance/.
local core = require("ascendance.core")
local boost = require("ascendance.boost")
local hud = require("ascendance.hud")
local bracer = require("ascendance.bracer")
local fx = require("ascendance.fx")
local sound = require("ascendance.sound")
local guide = require("ascendance.guide")
local combo = require("ascendance.combo")
local kit = require("ascendance.kit")
local loading = require("ascendance.loading")
local wp03 = require("ascendance.wp03")
local weapons = { wp03 }
local common = require("ascendance.data.common")

local function weapon_of(p)
    for _, weapon in ipairs(weapons) do
        if weapon.type == p.weapon then
            return weapon
        end
    end
end

core.load_config()
boost.setup(weapons[1].rules) -- gauge levels and shared rules are the same for every weapon
core.guard("install", boost.install, function(p) return weapon_of(p) ~= nil end)

core.guard("install", kit.install)

for _, weapon in ipairs(weapons) do
    core.guard("install", weapon.install)
end

core.guard("install", guide.install, weapon_of)
core.guard("install", guide.label_tabs, common.play_guide.tabs)
core.guard("install", guide.mark_new, common.play_guide.new)
core.guard("install", combo.install, weapon_of)
core.guard("install", loading.install)

-- Requests all resources up front, so they are loaded by the time something needs them.
local function preload()
    local list = { { "via.gui.GUIResource", common.hud.asset } }
    local b = common.bracer
    if b.mesh then
        list[#list + 1] = { "via.render.MeshResource", b.mesh }
        list[#list + 1] = { "via.render.MeshMaterialResource", b.material }
        list[#list + 1] = { "via.motion.MotionBankResource", b.bank }
        list[#list + 1] = { "via.motion.JointConstraintsResource", b.constraints }
    end

    local effects = {}

    for _, e in pairs(b.effects) do
        effects[e.path] = true
    end

    for _, weapon in ipairs(weapons) do
        for _, path in ipairs(weapon.effects) do
            effects[path] = true
        end
    end

    for path in pairs(effects) do
        list[#list + 1] = { "via.effect.EffectResource", path }
    end

    core.preload(list)
end

local current

local function take(weapon)
    if weapon == current then
        return
    end

    if current then
        core.guard("weapon change", current.leave)
    end

    current, kit.current = weapon, weapon and weapon.parts

    if weapon then
        boost.use(weapon.rules)
    end
end

re.on_pre_application_entry("UpdateBehavior", function()
    if not core.cfg.enabled then
        take(nil)
        return
    end

    core.guard("update", function()
        local dt = core.delta_time()
        local p = core.snapshot()
        local weapon = p and weapon_of(p) or nil
        take(weapon)

        if not weapon then -- no hunter, or a weapon that is not supported yet
            if p then
                hud.hide()
            else
                -- title screen or quitting: remove everything the mod added to the scene
                hud.destroy()
                fx.clear()
            end

            if bracer.object then
                bracer.destroy()
            end

            return
        end

        if not core.preloaded() then
            preload()
        end

        core.poll_input()
        -- separate guards, so one error does not stop the rest
        core.guard("sounds", sound.update, p, weapon.sounds)
        core.guard("boost", boost.update, dt, p)
        core.guard("bracer", bracer.update, p)
        core.guard("weapon", weapon.update, p, dt)
        core.guard("effects", fx.update, dt)
        core.guard("gauge", hud.update, dt, p)
    end)
end)

re.on_pre_application_entry("LateUpdateBehavior", function()
    local p = core.cfg.enabled and core.player
    local weapon = p and weapon_of(p)
    if weapon and weapon.late then
        core.guard("late update", weapon.late, p)
    end
end)

re.on_draw_ui(function()
    if not imgui.tree_node("Ascendance") then
        return
    end

    local cfg, changed = core.cfg, false

    local function option(label, key)
        local hit
        hit, cfg[key] = imgui.checkbox(label, cfg[key])
        changed = changed or hit
    end

    local function number(label, key, low, high)
        local hit
        hit, cfg[key] = imgui.drag_int(label, cfg[key], 1, low or 0, high or 65535)
        changed = changed or hit
    end

    option("Enabled", "enabled")
    option("Boost gauge HUD", "hud")
    number("Boost Bracer level", "bracer_level", 1, #boost.rules.levels)

    if imgui.tree_node("Bindings") then
        imgui.text("Boost Action and the follow-ups use the game's own commands (your normal bindings).")
        imgui.text("Pad values are via.hid.GamePadButton masks, keys are virtual-key codes.")
        number("Pad: Boost on", "pad_boost_toggle")
        number("Key: Boost on", "key_boost_toggle")
        number("Key: Boost Action", "key_boost_action")
        imgui.tree_pop()
    end

    if changed then
        core.save_config()
    end

    imgui.tree_pop()
end)

re.on_config_save(core.save_config)

re.on_script_reset(function()
    take(nil)
    bracer.destroy()
    hud.destroy()
    fx.clear()
end)
