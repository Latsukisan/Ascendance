-- The Boost gauge. It is the beta's own GUI asset (ui025000, converted to the retail format), driven through
-- its named parameters the way the beta's app.GUI025000 does.
local core = require("ascendance.core")
local boost = require("ascendance.boost")
local spec = require("ascendance.data.common").hud

local hud = { object = nil, gui = nil, holder = nil, failed = false, ready = false }

local API = core.api {
    create = { "via.GameObject", "create(System.String)" },
    destroy = { "via.GameObject", "destroy(via.GameObject)" },
    add = { "via.GameObject", "createComponent(System.Type)" },
    valid = { "via.GameObject", "get_Valid()" },
    draw = { "via.GameObject", "set_DrawSelf(System.Boolean)" },
    set_asset = { "via.gui.GUI", "set_Asset(via.gui.GUIResourceHolder)" },
    set_output = { "via.gui.GUI", "set_RenderOutputID(System.UInt32)" },
    set_clear = { "via.gui.GUI", "set_RenderTargetClear(System.Boolean)" },
    is_ready = { "via.gui.GUI", "get_Ready()" },
    view = { "via.gui.GUI", "get_View()" },
    is_valid = { "via.gui.ParameterVariable", "IsValid()" },
    find = { "via.gui.GUI", "findParameterVariable(System.String)" },
    get_float = { "via.gui.ParameterVariable", "get_ValueFloat()" },
    set_float = { "via.gui.ParameterVariable", "set_ValueFloat(System.Single)" },
    set_uint = { "via.gui.ParameterVariable", "set_ValueUnsignedInt(System.UInt32)" },
    set_state = { "via.gui.ParameterVariable", "set_ValueState(System.String)" },
    get_string = { "via.gui.ParameterVariable", "get_ValueString()" },
    play_state = { "via.gui.Control", "get_PlayState()" },
    play_frame = { "via.gui.Control", "set_PlayFrame(System.Single)" },
    sound = { "app.HunterCharacter", "callSoundTrigger(System.UInt32)" },
    hud_on = { "app.cGUIHudDisplayControl", "get__VisibleHud()" },
    restricted = { "app.HunterCharacter", "checkMovementRetrictionAction()" },
    riding = { "app.HunterCharacter", "get_IsPorterRiding()" },
}

-- Whether the game's HUD is showing (no menu, event or HUD-less dialogue). The game's check only reads global
-- state, so any cGUIHudDisplayControl instance can answer it.
local control

local function hud_on()
    if not API.hud_on then
        return true
    end

    if control == nil then
        local made = sdk.create_instance("app.cGUIHudDisplayControl")
        control = made and made:add_ref() or false
    end

    return not control or control:call(API.hud_on) ~= false
end

-- The two key guides under the gauge. The icon textures are written directly: UVSequenceNo selects the
-- device's icon set and UVPatternNo the key.
local GUIDE = core.api {
    child = { "via.gui.Control", "getObject(System.String)" },
    visible = { "via.gui.PlayObject", "set_Visible(System.Boolean)" },
    hidden = { "via.gui.PlayObject", "set_ForceInvisible(System.Boolean)" },
    sequence = { "via.gui.Texture", "set_UVSequenceNo(System.UInt32)" },
    pattern = { "via.gui.Texture", "set_UVPatternNo(System.UInt32)" },
    message = { "via.gui.Text", "set_Message(System.String)" },
    device = { "app.GUIManager", "get_LastInputDeviceIgnoreMouseMove()" },
    device_icons = { "app.GUIManager", "convertFuncToIconUVSequence(ace.GUIDef.INPUT_DEVICE)" },
    icon = { "app.GUIManager", "convertFuncToIconUVPattern(ace.GUIDef.INPUT_DEVICE, ace.GUIDef.IconSetting)" },
    setting = { "app.GUIManager", "createIconSettingFromPlayerFunc(app.PlayerKey.PAD, app.PlayerKey.MKB)" },
}

local PAD = core.enum("ace.GUIDef.INPUT_DEVICE", "PAD")
local KEYBOARD = core.enum("ace.GUIDef.INPUT_DEVICE", "KEYBOARD")
local MOUSE = core.enum("ace.GUIDef.INPUT_DEVICE", "MOUSE")
local NO_KEY = core.enum("app.PlayerKey.MKB", "INVALID")
local GUIDE_ROOT = "RootWindow/PNL_All/PNL_Scale/PNL_Pat00/PNL_Guide/"

local GUIDES = {
    { -- Boost on
        base = "PNL_Guide00/PNL_Guide00_LChange/", buttons = "PNL_GuideButtons00/", text = "PNL_Text00/txt_Text00",
        slots = "PNL_ref_Key_S00 PNL_ref_Key_S01", plus = "PNL_ref_Key_S_add",
    },
    { -- Boost Action: three pad buttons, or a single key
        base = "PNL_Guide01/PNL_Guide01_LChange/", buttons = "PNL_GuideButtons02/", text = "PNL_Text01/txt_Text01",
        slots = "PNL_ref_Key_S00 PNL_ref_Key_S01 PNL_ref_Key_S02", plus = "PNL_ref_Key_S_add PNL_ref_Key_S_add1",
    },
}

-- via.hid.GamePadButton bits of the Boost on chord and their app.GUIIconPad.ICON
local PAD_ICONS = {
    { 4096, core.enum("app.GUIIconPad.ICON", "L3") }, { 8192, core.enum("app.GUIIconPad.ICON", "R3") },
    { 256, core.enum("app.GUIIconPad.ICON", "L1") }, { 1024, core.enum("app.GUIIconPad.ICON", "R1") },
    { 512, core.enum("app.GUIIconPad.ICON", "L2") }, { 2048, core.enum("app.GUIIconPad.ICON", "R2") },
}

local ACTION_KEYS = { core.enum("app.PlayerKey.PAD", "ATTACK_SP_B"), core.enum("app.PlayerKey.PAD", "ATTACK_00"),
    core.enum("app.PlayerKey.PAD", "ATTACK_01") }
local guides, guide_device, guide_time

local function find(node, path)
    for name in path:gmatch("[^/]+") do
        node = node and node:call(GUIDE.child, name)
    end

    return node
end

local function reveal(object, on)
    object:call(GUIDE.visible, on)
    object:call(GUIDE.hidden, not on)
end

local function key_icon(code) -- letters and digits only
    if code and ((code >= 0x41 and code <= 0x5A) or (code >= 0x30 and code <= 0x39)) then
        local name = "KB_" .. string.char(code)
        local field = sdk.find_type_definition("app.GUIIconMkb.ICON"):get_field(name)
        return field and field:get_data(nil)
    end
end

local function resolve()
    local view = hud.gui:call(API.view)
    local out = {}

    for i, g in ipairs(GUIDES) do
        local base = find(view, GUIDE_ROOT .. g.base)
        local row = { slots = {}, plus = {}, text = base and find(base, g.text) }

        for name in g.slots:gmatch("%S+") do
            local panel = find(base, g.buttons .. name)
            if not panel then
                return nil
            end

            row.slots[#row.slots + 1] = panel
        end

        for name in g.plus:gmatch("%S+") do
            local panel = find(base, g.buttons .. name)
            if not panel then
                return nil
            end

            row.plus[#row.plus + 1] = panel
        end

        out[i] = row
    end

    return out
end

local function draw_guides()
    local manager = sdk.get_managed_singleton("app.GUIManager")
    if not manager then
        return
    end

    -- a mouse click counts as the keyboard. Anything else counts as the pad, including INVALID before any input
    local device = manager:call(GUIDE.device)
    device = (device == KEYBOARD or device == MOUSE) and KEYBOARD or PAD
    guide_time = (guide_time or 0) + 1

    -- refreshed every second in case the key config changed
    if device == guide_device and guide_time < 60 then
        return
    end

    guide_device, guide_time = device, 0
    local icons = manager:call(GUIDE.device_icons, device)
    local cfg, keys = core.cfg, { {}, {} }

    if device == PAD then
        for _, pair in ipairs(PAD_ICONS) do
            if cfg.pad_boost_toggle & pair[1] ~= 0 and pair[2] and #keys[1] < 2 then
                keys[1][#keys[1] + 1] = pair[2]
            end
        end

        for n = 1, 3 do
            local func = ACTION_KEYS[n]
            keys[2][n] = func and manager:call(GUIDE.icon, device, manager:call(GUIDE.setting, func, NO_KEY))
        end
    else
        keys[1][1] = key_icon(cfg.key_boost_toggle)
        keys[2][1] = key_icon(cfg.key_boost_action)
    end

    for i, row in ipairs(guides) do
        for n, panel in ipairs(row.slots) do
            local pattern = keys[i][n]
            local on = pattern ~= nil and pattern >= 0
            reveal(panel, on)
            local texture = on and find(panel, "PNL_Icon00/tex_key00")
            if texture then
                texture:call(GUIDE.sequence, icons)
                texture:call(GUIDE.pattern, pattern)
            end

            -- The mark for a held key (type texture, pattern 4). In the beta only the keyboard key of the Boost Action row
            -- has it. The three pad buttons have none.
            local mark = find(panel, "PNL_Icon00/tex_on00")
            if mark then
                local held = on and device ~= PAD and i == 2 and n == 1
                reveal(mark, held)

                if held then
                    mark:call(GUIDE.pattern, 4)
                end
            end

            local plus = n > 1 and row.plus[n - 1]
            if plus then
                reveal(plus, on)

                for name, show in pairs({ tex_plus = true, txt_or = false, tex_twoway = false }) do
                    local part = on and find(plus, "PNL_Icon00/" .. name)
                    if part then
                        reveal(part, show)
                    end
                end
            end
        end

        -- the beta's label is empty too
        if row.text and GUIDE.message then
            row.text:call(GUIDE.message, "")
        end
    end
end

local params, sent, panels
local gauge, timer -- the displayed values ramp toward their targets
local mode, stock, open, linger, visible, smooth

local function reset()
    params, sent, panels = {}, {}, {}
    gauge = { value = 0, from = 0, target = 0, time = 0, fresh = true }
    timer = { value = 0, from = 0, target = 0, time = 0, fresh = true }
    mode, stock, open, linger, visible, smooth = "ACTIVE", nil, false, 0, nil, 0.1 -- the layout starts small
end

reset()

function hud.destroy()
    local object = hud.object
    hud.object, hud.gui, hud.ready, hud.waited = nil, nil, false, nil
    guides, guide_device, guide_time = nil, nil, nil
    reset()

    if object and API.destroy then
        pcall(function() object:call(API.destroy, object) end)
    end
end

local function build()
    local holder = core.resource("via.gui.GUIResource", spec.asset)
    if not holder then
        return false
    end

    local create = sdk.find_type_definition("via.GameObject"):get_method(API.create)
    local object = create:call(nil, "AscendanceBoostGauge")
    if not object then
        return false
    end

    hud.object = object:add_ref()
    local gui = object:call(API.add, sdk.typeof("via.gui.GUI"))
    gui:call(API.set_output, 1) -- same settings as the beta's GUI025000 prefab and the retail HUD prefabs
    gui:call(API.set_clear, true)
    gui:call(API.set_asset, holder)
    hud.gui, hud.holder, hud.retry = gui, holder, 0
    return true
end

local function variable(name)
    local v = params[name]
    if v == nil then
        v = hud.gui:call(API.find, name) or false
        if v and API.is_valid and v:call(API.is_valid) ~= true then
            v = false
        end

        params[name] = v
    end

    return v
end

local function set(kind, name, value, always)
    if not always and sent[name] == value then
        return
    end

    local v = variable(name)
    if v then
        v:call(API[kind], value)
        sent[name] = value
    end
end

-- Panels of the gauge's one-shot states. A panel has to be rewound to frame 0 before its state is set, or a
-- state left over from last time does not play again. The consume panel's path is a parameter of the asset.
local PANEL = {
    State_DECIDE_INV = "PNL_ParamSetters/PNL_DECIDE_INV",
    State_GaugeHeal = "RootWindow/PNL_All/PNL_Scale/PNL_Pat00/PNL_GaugeAll/PNL_GaugeMain/PNL_GaugeParts00/PNL_GaugeMain00/PNL_BoostHeal",
    State_TimerHeal = "RootWindow/PNL_All/PNL_Scale/PNL_Pat00/PNL_Symbol/PNL_TimerHeal",
}

local function panel(name)
    local found = panels[name]
    if found == nil then
        local path = PANEL[name]
        if not path then
            local v = variable("Path_" .. name)
            path = v and API.get_string and v:call(API.get_string)
        end

        local view = GUIDE.child and API.view and hud.gui:call(API.view)
        found = view and type(path) == "string" and (find(view, path) or find(view, "RootWindow/" .. path)) or false
        panels[name] = found
    end

    return found
end

-- `idle`: skip if the panel is still playing, so the gain flashes are not restarted midway
local function flash(name, value, idle)
    local target = panel(name)
    if target and API.play_frame then
        if idle and API.play_state and target:call(API.play_state) ~= "DEFAULT" then
            return
        end

        target:call(API.play_frame, 0.0)
    end

    set("set_state", name, value, true)
end

local function ramp(r, target, dt)
    if r.fresh then
        r.value, r.from, r.target, r.fresh = target, target, target, false
        return false
    end

    if target ~= r.target then
        r.from, r.target, r.time = r.value, target, 0
    end

    local before = r.value
    r.time = r.time + dt
    r.value = r.from + (r.target - r.from) * math.min(r.time / smooth, 1)
    return r.value ~= before
end

local function sound(p, name)
    local id = spec.sounds[name]
    if id and API.sound then
        p.hunter:call(API.sound, id)
    end
end

local function show(on)
    if visible ~= on then
        hud.object:call(API.draw, on)
        visible = on
    end
end

function hud.hide()
    if hud.object and hud.ready then
        core.guard("hud", show, false)
    end
end

local function update(dt, p)
    local need, max = boost.need(), boost.max()
    set("set_float", "Gauge_Max", max)
    set("set_float", "Gauge_Threshold", need)
    local moved = ramp(gauge, boost.gauge, dt)
    set("set_float", "Gauge_Current", gauge.value)
    local left = 0

    if boost.active and boost.enabled and boost.limit > 0 then
        left = math.max(0, math.min(1 - boost.timer / boost.limit, 1)) * 100
    end

    ramp(timer, left, dt)
    set("set_float", "Gauge_Timer", timer.value)
    set("set_uint", "Num_AddTimer", 0) -- the extra timers come from a beta-only skill

    local current = gauge.value

    if boost.active then
        if mode ~= "BOOST" then
            mode = "BOOST"
            set("set_state", "State_GaugeMode", "TOBOOST", true)
        end
    elseif mode == "BOOST" then
        mode = "CHARGE"
        sound(p, current < need and "BOOST_RELEASE_NO_GAUGE" or "BOOST_RELEASE")
        set("set_state", "State_GaugeMode", "TOCHARGE", true)
    elseif current < need then
        if mode ~= "CHARGE" then
            mode = "CHARGE"
            set("set_state", "State_GaugeMode", "TOCHARGE", true)
        end
    elseif mode == "ACTIVE" then
        if moved and stock and math.floor(current / need) ~= stock then
            sound(p, "ENERGY_CHARGE")
        end
    else
        mode = "ACTIVE"
        sound(p, "ENERGY_CHARGE_FIRST")
        set("set_state", "State_GaugeMode", "TOACTIVE", true)
    end

    stock = math.floor(current / need)

    -- Full size in combat, while boosting, with the item slider open or an egg carried, and for 5 seconds after
    -- half combat. Small otherwise.
    local ex = p.slider

    if linger > 0 then
        linger, ex = linger - dt, true
    end

    if not p.combat and p.half_combat then
        linger = 5
    end

    local want = boost.active or p.combat or ex
    if want ~= open then
        open = want
        set("set_state", "State_All", want and "FOCUS" or "UNFOCUS", true)
    end

    set("set_state", "State_L1ON", p.slider and "FOCUS" or "UNFOCUS")

    if guides then
        local usable = boost.gauge >= need and not boost.active and not p.camp
        set("set_state", "State_Guide00", usable and "FADE_IN" or "FADE_OUT")
        -- no Boost Action prompt while riding or while the hunter cannot act, such as when knocked down
        local stuck = (API.restricted and p.hunter:call(API.restricted) == true)
            or (API.riding and p.hunter:call(API.riding) == true)
        local action = boost.available("ACTION") and not p.camp and not p.slider and not stuck
        local was = sent.State_Guide01

        if not action then
            set("set_state", "State_Guide01", "FADE_OUT")
        elseif was ~= "FADE_IN" and was ~= "FADE_IN2" then
            set("set_state", "State_Guide01", hud.slider and "FADE_IN2" or "FADE_IN") -- FADE_IN2 when the slider just closed
        end

        core.guard("gauge guides", draw_guides)
    end

    hud.slider = p.slider

    for _, event in ipairs(boost.events) do
        if event.kind == "gain" then
            if event.gauge > 0 then
                flash("State_GaugeHeal", "HEAL", true)
            end

            if event.timer > 0 then
                flash("State_TimerHeal", "HEAL", true)
            end
        elseif event.kind == "invalid" then
            flash("State_DECIDE_INV", "DECIDE")
            sound(p, "INVALID_BOOST")
        elseif event.kind == "consume" then
            flash("State_Consume", "CONSUME")
        end
    end
end

function hud.update(dt, p)
    if hud.failed or not core.cfg.hud or not boost.rules then
        boost.events = {}
        return
    end

    if hud.object and hud.object:call(API.valid) ~= true then
        hud.object, hud.gui, hud.ready = nil, nil, false
        reset()
    end

    if not hud.object then
        local ok, built = pcall(build)
        if not ok or not built then
            hud.failed = true
            core.fail("hud", ok and "gauge not available (the Loose File Loader may be off)" or built)
            return
        end
    end

    if not hud.ready then
        -- The engine builds the view inside set_Asset, and only if the asset has finished loading. Nothing retries, so
        -- the asset is set again until the view exists.
        if hud.gui:call(API.is_ready) ~= true then
            hud.waited = (hud.waited or 0) + dt
            hud.retry = hud.retry + dt
            if hud.retry >= 0.25 and hud.waited <= 20 then
                hud.retry = 0
                hud.gui:call(API.set_asset, hud.holder)
            end

            if hud.waited > 20 then
                core.fail("hud", "gauge view was not built")
            end

            return
        end

        hud.ready = true
        local time = variable("Time_Gauge")
        if time then
            smooth = math.max(time:call(API.get_float), 0.001)
        end

        set("set_state", "State_Guide00", "FADE_OUT")
        set("set_state", "State_Guide01", "FADE_OUT")
        local complete = GUIDE.child and GUIDE.visible and GUIDE.hidden and GUIDE.sequence and GUIDE.pattern
            and GUIDE.device and GUIDE.device_icons and GUIDE.icon and GUIDE.setting
        guides = complete and core.guard("gauge guides", resolve) or nil
    end

    local on = hud_on()
    show(on)

    -- only while the HUD is up
    if on then
        update(dt, p)
    end

    boost.events = {}
end

return hud
