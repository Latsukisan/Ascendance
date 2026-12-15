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
local training = require("ascendance.training")
local hints = require("ascendance.hints")
local wp00 = require("ascendance.wp00")
local wp03 = require("ascendance.wp03")
local weapons = { wp00, wp03 }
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
core.guard("install", guide.light_rows, weapon_of)
core.guard("install", guide.label_tabs, common.play_guide.tabs)
core.guard("install", guide.mark_new, common.play_guide.new)
core.guard("install", combo.install, weapon_of)
core.guard("install", combo.install_log)
core.guard("install", loading.install)
core.guard("install", training.install)
core.guard("install", hud.install)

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
local pending -- the weapon whose rules have not run in this frame, and the frame's length
local late_dt = 0

-- The weapon's rules, once this frame's commands are known (kit.run). If the game skips the hunter's input, for example
-- in an event, they run after its update.
local function decide()
    local frame = pending
    pending = nil

    if frame and core.player then
        kit.decide(frame.weapon.update, core.player, frame.dt)
        core.guard("bracer motion", bracer.switched)
    end
end

kit.run = decide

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

-- Takes everything the mod added out of the scene.
local function remove()
    local p = core.player
    take(nil)
    core.guard("key delays", kit.restore_lags)
    core.guard("bracer", bracer.destroy, p and p.hunter)
    hud.destroy()
    fx.clear()
    core.player, pending = nil, nil
end

re.on_pre_application_entry("UpdateBehavior", function()
    if not core.cfg.enabled then
        remove()
        return
    end

    core.guard("update", function()
        pending = nil
        local dt = core.delta_time()
        local p = core.snapshot()
        local weapon = p and weapon_of(p) or nil
        take(weapon)

        if not weapon then -- no hunter, or a weapon that is not supported yet
            core.guard("key delays", kit.restore_lags)

            if p then
                core.guard("boost", boost.update, dt, p) -- Boost and the gauge go on with every weapon
                hud.hide()
            else
                -- title screen or quitting: remove everything the mod added to the scene
                hud.destroy()
                fx.clear()
            end

            if bracer.object then
                bracer.destroy(p and p.hunter)
            end

            return
        end

        if not core.preloaded() then
            preload()
        end

        core.poll_input()
        core.guard("command masks", kit.tick, p)
        core.guard("key delays", kit.key_lags, p)
        core.guard("key icons", guide.bind_keys)
        core.guard("boost", boost.update, dt, p)
        p.clock = dt
        pending = { weapon = weapon, dt = p.seconds or dt } -- actions count the hunter's own time, hit stop included
        late_dt = dt
    end)
end)

-- After the hunter's actions and motions have moved on. What the beta's effects, bracer and gauge do after the motions,
-- and everything that makes objects, is done here.
re.on_pre_application_entry("LateUpdateBehavior", function()
    local p = core.cfg.enabled and core.player
    local weapon = p and weapon_of(p)

    if weapon then
        decide()
        core.guard("weapon update", kit.updated) -- where the weapon's update did not run
    end

    core.guard("hints", hints.update)

    if not weapon then
        return
    end

    -- separate guards, so one error does not stop the rest
    core.guard("late state", core.refresh, p)
    core.guard("sounds", sound.update, p, weapon.sounds)
    core.guard("late update", weapon.late, p, late_dt)
    core.guard("late gesture", weapon.parts.late_gesture, p)
    core.guard("sheathed gesture", weapon.parts.late_sheathed, p)
    core.guard("wing", bracer.late, p, weapon.parts.entry(p))
    core.guard("bracer", bracer.update, p)
    core.guard("effects", fx.update, late_dt)
    core.guard("gauge flash", boost.late)
    core.guard("gauge", hud.update, late_dt, p)
end)

-- via.hid.GamePadButton bits, in rows of four
local PAD_BUTTONS = {
    { "D-pad up", 1 }, { "D-pad down", 2 }, { "D-pad left", 4 }, { "D-pad right", 8 },
    { "Triangle / Y", 16 }, { "Cross / A", 32 }, { "Square / X", 64 }, { "Circle / B", 128 },
    { "L1 / LB", 256 }, { "L2 / LT", 512 }, { "R1 / RB", 1024 }, { "R2 / RT", 2048 },
    { "L3 / LS", 4096 }, { "R3 / RS", 8192 },
}

local key_names -- what the key lists show: no key, then every key in the game's order

local function list_keys()
    local numbers, by_number = core.mouse_keys(), {}

    for name, number in pairs(numbers) do
        by_number[number] = name
    end

    key_names = { "-" }

    for number = 0, numbers.MAX - 1 do
        key_names[#key_names + 1] = by_number[number]
    end
end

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

    local function choice(label, key, ...) -- the setting counts from 0
        local hit, index = imgui.combo(label, cfg[key] + 1, { ... })
        if hit then
            cfg[key], changed = index - 1, true
        end
    end

    -- the buttons that have to be held together, ticked one by one
    local function pad_buttons(label, key)
        local mask, names = cfg[key] or 0, {}

        for _, button in ipairs(PAD_BUTTONS) do
            if mask & button[2] ~= 0 then
                names[#names + 1] = button[1]
            end
        end

        imgui.text(label .. ": " .. (#names > 0 and table.concat(names, " + ") or "none"))

        for i, button in ipairs(PAD_BUTTONS) do
            if i % 4 ~= 1 then
                imgui.same_line()
            end

            local hit, on = imgui.checkbox(button[1] .. "##" .. key, mask & button[2] ~= 0)
            if hit then
                mask = on and mask | button[2] or mask & ~button[2]
                cfg[key], changed = mask, true
            end
        end

        if imgui.button("Default##" .. key) then
            cfg[key], changed = core.defaults[key], true
        end
    end

    local function keyboard_key(label, key)
        local now = 1

        for i, name in ipairs(key_names) do
            if name == cfg[key] then
                now = i
            end
        end

        local hit, index = imgui.combo(label, now, key_names)
        if hit then
            cfg[key], changed = index > 1 and key_names[index] or false, true
        end
    end

    option("Enabled", "enabled")
    number("Boost Bracer level", "bracer_level", 1, #boost.rules.levels)
    choice("Boost Gauge", "hud_size", "Small", "Default", "Large", "Hidden")
    choice("Boost Gauge Display", "hud_display", "Fixed", "Dynamic")
    choice("Evasion Input Settings for Weapons (Long Sword)", "evade_input", "Type 1", "Type 2")

    if imgui.tree_node("Bindings") then
        pad_buttons("Controller: Boost on", "pad_boost_toggle")

        if not key_names then
            list_keys()
        end

        keyboard_key("Keyboard: Boost on", "key_boost_toggle")
        keyboard_key("Keyboard, second key: Boost on", "key_boost_toggle_2")
        keyboard_key("Keyboard: Boost Action", "key_boost_action")
        keyboard_key("Keyboard, second key: Boost Action", "key_boost_action_2")
        imgui.tree_pop()
    end

    if changed then
        core.save_config()
    end

    imgui.tree_pop()
end)

re.on_config_save(core.save_config)

re.on_script_reset(remove)
