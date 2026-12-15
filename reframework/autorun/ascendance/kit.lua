local core = require("ascendance.core")
local boost = require("ascendance.boost")
local bracer = require("ascendance.bracer")
local sound = require("ascendance.sound")

local kit = { current = nil } -- current: the parts of the weapon in hand (kit.new)

local API = core.api {
    context = { "app.HunterCharacter", "get_HunterContext()" },
    action_arg = { "app.cHunterContext", "get_ActionArg()" },
    next_arg = { "app.cHunterContext", "get_NextActionArg()" },
    mark = { "app.cHunterActionArg", "setMarkedWorldPos(via.vec3)" },
    input_dir = { "app.cHunterActionArg", "get_InputWorldDir()" },
    input_on = { "app.cHunterActionArg", "get_IsEnableInputWorldDir()" },
    is_aim = { "app.cHunterContext", "get_IsAim()" },
    status = { "app.HunterCharacter", "get_HunterStatus()" },
    armor_rate = { "app.cHunterStatus", "set_OverwriteHyperArmorDamageReduceRate(System.Nullable`1<System.Single>)" },
    turn = { "app.CharacterBase", "turnDirection(via.vec3, System.Single, ace.AceUtil.DIR4_FBLR)" },
    object = { "app.CharacterBase", "get_GameObject()" },
    transform = { "via.GameObject", "get_Transform()" },
    forward = { "via.Transform", "get_AxisZ()" },
    add_filter = { "app.cMotionSequenceFilterManager",
        "addMotionSequenceFilter(app.MOTION_SEQUENCE_FILTER_ID, System.Boolean, System.Int32)" },
    apply_filter = { "app.cMotionSequenceFilterManager", "applyFilter(System.Int32)" },
    blend_rate = { "via.motion.TreeLayer", "set_BlendRate(System.Single)" },
    blend_mode = { "via.motion.TreeLayer", "set_BlendMode(via.motion.BlendMode)" },
    hunter_motion = { "app.HunterCharacter", "get_HunterMot()" },
    set_motion = { "ace.cCharacterMotionSupporter", "setMotion(System.UInt32, System.Int32)" },
    set_motion_ex = { "ace.cCharacterMotionSupporter",
        "setMotionEx(System.UInt32, ace.MOTION_SET_DETAIL, System.Int32)" },
    customizer = { "app.HunterCharacter", "get_SubMotionWatcherCustomizer()" },
    activate = { "app.HunterCharacter",
        "activateMiniComponent_AfterAction(app.HunterDef.MINI_COMPONENT_AFTER_ACTION)" },
    watch_layers = { "app.mcSubMotionWatcher", "get_LayerNum()" },
    watch_begin = { "app.mcSubMotionWatcher", "preStartWatchingSubMotion(System.Int32, via.motion.BlendMode)" },
    watch_start = { "app.mcSubMotionWatcher",
        "startWatchingSubMotion(System.Int32, app.mcSubMotionWatcher.cRegisterInfo)" },
    watch_finish = { "app.mcSubMotionWatcher", "finishSubMotion(System.Int32)" },
    custom_start = { "app.cHunterSubMotionWatcherCustomizer",
        "startWatchingCustom(System.Int32, app.cHunterSubMotionWatcherCustomizer.cRegisterInfo)" },
    custom_external = { "app.cHunterSubMotionWatcherCustomizer", "setExternalBlendRate(System.Int32, System.Single)" },
    rates_new = { "app.HUNTER_MOVING_BLEND_RATE", ".ctor(System.Single)" },
    camera_commands = { "app.cPlayerCameraCommandOperator", "update()" },
}

local ACTION_ID = sdk.find_type_definition("ace.ACTION_ID")
local FRONT = core.enum("ace.AceUtil.DIR4_FBLR", "F")
local ARMOR_RATE = 0.3                      -- _HyperArmor_DamageRedureRate_Sp
local SHEATHES = "cWpOff cWpMoveOff cWpDodgeOff" -- refused during the gesture (WEAPON_MOVE_OFF_DISABLE in the beta)
local DRAW = { 1, 1 }                       -- the draw with the _WpOnBoostAction window
local CHORD_WAIT = 0.12    -- seconds to hold back the camera button's lock-on, in case the other chord button follows
local GESTURE_SOUND = { boost_on = 2210627607, boost_failed = 1025126091 } -- trigger ids from the motions' sound tracks
local GESTURE_FADE = 80 -- a moving hunter drops the gesture from this frame (_OverwriteMovingBlendRate_3)

-- Sheathed common actions: idle, walk, run, dash, stops and turns.
-- ponytail: the beta has these rows on the sub action cNothing, for any base action.
local SHEATHED_PLAIN = { [1] = true }

for index = 7, 15 do
    SHEATHED_PLAIN[index] = true
end

-- { name = true, ... }
function kit.set(...)
    local out = {}

    for _, name in ipairs({ ... }) do
        out[name] = true
    end

    return out
end

function kit.in_window(windows, flag, frame)
    local list = windows and windows[flag]
    if not list then
        return false
    end

    for _, w in ipairs(list) do
        if frame >= w[1] and frame <= w[2] then
            return true
        end
    end

    return false
end

function kit.key_at(keys, frame)
    local now

    for _, key in ipairs(keys or {}) do
        if frame >= key[1] then
            now = key[2]
        end
    end

    return now
end

function kit.phase_reached(motion, phase, frame)
    for _, key in ipairs(motion and motion.phase or {}) do
        if key[2] == phase and frame >= key[1] then
            return true
        end
    end

    return false
end

function kit.phase_now(motion, frame)
    return kit.key_at(motion and motion.phase, frame)
end

-- Stick direction in world space (cHunterActionArg.InputWorldDir).
function kit.input_dir(p)
    local context = API.context and p.hunter:call(API.context)
    local arg = context and API.action_arg and context:call(API.action_arg)
    return arg and API.input_dir and arg:call(API.input_dir) or nil
end

-- Movement input, stick or keyboard (cHunterActionArg.IsEnableInputWorldDir, the flag the beta's actions check).
function kit.steering(p)
    local context = API.context and p.hunter:call(API.context)
    local arg = context and API.action_arg and context:call(API.action_arg)
    return (arg ~= nil and API.input_on ~= nil and arg:call(API.input_on) == true) or core.stick(p)
end

-- Turns the hunter toward the stick by up to `degrees`. Returns false without stick input.
function kit.steer(p, degrees)
    if not (core.stick(p) and API.turn and FRONT) then
        return false
    end

    local way = kit.input_dir(p)
    if not way or way:length() <= 0.01 then
        return false
    end

    p.hunter:call(API.turn, way, degrees, FRONT)
    return true
end

-- Motion speed at a frame: 1 before the first key, linear between keys, the last value after.
function kit.speed_at(keys, frame)
    if #keys == 0 or frame < keys[1][1] then
        return 1.0
    end

    for i = 1, #keys - 1 do
        local a, b = keys[i], keys[i + 1]
        if frame < b[1] then
            return a[2] + (b[2] - a[2]) * (frame - a[1]) / (b[1] - a[1])
        end
    end

    return keys[#keys][2]
end

-- Turns on a motion sequence filter on page 0 and the effect page 1, or only on page `only`.
local filter_id

function kit.filter(p, number, only)
    local manager = p.hunter:get_field("_MotionSequenceFilterManager")
    if not manager or not API.add_filter then
        return
    end

    filter_id = filter_id or ValueType.new(sdk.find_type_definition("app.MOTION_SEQUENCE_FILTER_ID"))
    filter_id:set_field("FilterNo", number)

    for page = only or 0, only or 1 do
        filter_id:set_field("PageNo", page)
        manager:call(API.add_filter, filter_id, false, 0)
    end
end

-- Page and number of a motion sequence filter by its static id, e.g. ("app.Wp00_MotSeqFilter", "ChargeLv3").
function kit.find_filter(owner, name)
    local type = sdk.find_type_definition(owner)
    local field = type and type:get_field(name)
    local id = field and field:get_data(nil)
    return id and { page = id:get_field("PageNo"), number = id:get_field("FilterNo") }
end

-- Removes a filter the game added this frame. The filter words are indexed [layer, page], the bit is the filter
-- number. Returns true if it was on.
function kit.drop_filter(p, page, number)
    local manager = p.hunter:get_field("_MotionSequenceFilterManager")
    local words = manager and manager:get_field("_Filters")
    if not words then
        return false
    end

    local at, bit = 0x20 + 4 * page, 1 << number
    local now = words:read_dword(at)
    if now & bit == 0 then
        return false
    end

    words:write_dword(at, now & ~bit)

    if API.apply_filter and manager:get_field("_IsAfterApply") == true then
        manager:call(API.apply_filter, 0)
    end

    return true
end

-- The status clears the armor rate every frame.
local rates = {}

function kit.armor(p, amount)
    local status = API.status and p.hunter:call(API.status)
    if not status or not API.armor_rate then
        return
    end

    amount = amount or ARMOR_RATE
    local rate = rates[amount]

    if not rate then
        rate = ValueType.new(sdk.find_type_definition("System.Nullable`1<System.Single>"))
        rate:set_field("_HasValue", true)
        rate:set_field("_Value", amount)
        rates[amount] = rate
    end

    status:call(API.armor_rate, rate)
end

-- Companion hunters run the same command table classes. True if `work`, a table command's first argument, is theirs.
function kit.not_ours(p, work)
    local character = work and sdk.to_managed_object(work)
    character = character and character:get_field("_Character")
    return character ~= nil and character:get_address() ~= p.hunter:get_address()
end

function kit.mark(p, at, upcoming)
    local context = API.context and p.hunter:call(API.context)
    local arg = context and (upcoming and API.next_arg and context:call(API.next_arg)
        or API.action_arg and context:call(API.action_arg))
    if arg and API.mark then
        arg:call(API.mark, at)
    end
end

-- Signed angle in degrees from the hunter's facing to `way`, on the ground plane. Positive is the beta's turn state
-- L, negative is R.
function kit.angle_to(p, way)
    local forward = API.object and p.hunter:call(API.object):call(API.transform):call(API.forward)
    if not way or not forward then
        return nil
    end

    -- the beta does not normalize vectors shorter than this
    local function flat(v)
        local length = math.sqrt(v.x * v.x + v.z * v.z)
        if length < 1.1920929e-07 then
            return v.x, v.z
        end

        return v.x / length, v.z / length
    end

    local fx, fz = flat(forward)
    local wx, wz = flat(way)
    local angle = math.deg(math.acos(math.max(-1, math.min(1, fx * wx + fz * wz))))

    if wx * fz - wz * fx < 0 then
        angle = -angle
    end

    return angle
end

-- Boost on with the chord. If Boost is already on, this spends gauge to extend it. The effect restarts either way.
function kit.switch_on(quiet)
    boost.request("BOOST", quiet)
    bracer.reignite()
end

function kit.aiming(p) -- Focus Mode
    return API.is_aim ~= nil and API.context ~= nil and p.hunter:call(API.context):call(API.is_aim) == true
end

-- Sub layer motions start the way the game starts them (startLinkedMotion_HunterSubActionCore), but by motion id. Set
-- any other way, they freeze. NO_GROUP: the blend customizer skips the layer and does not put a group's motion back.
local NO_GROUP = 0xFFFFFFFF
local SUB_MOTION = core.enum("app.HunterDef.MINI_COMPONENT_AFTER_ACTION", "SUB_MOTION")

function kit.sub_parts(p)
    if not (API.hunter_motion and API.customizer) then
        return nil
    end

    local ok, watcher = pcall(function() return p.hunter:get_field("_MiniComponents"):get_field("_SubMotion") end)
    if not ok or not watcher then
        return nil
    end

    return watcher, p.hunter:call(API.hunter_motion), p.hunter:call(API.customizer)
end

function kit.sub_layer(p, sub, add)
    return p.motion:call(core.API.layer, sub + (add and 8 or 3)) -- same mapping as mcSubMotionWatcher.convertMotionLayerIndex
end

-- An ace.MOTION_SET_DETAIL from a motion's connect data; without it the game cuts straight to the motion. Layout: four
-- Nullables (start frame, interpolation frames, mode, curve), each a flag with its value 4 bytes later.
local DETAIL = sdk.find_type_definition("ace.MOTION_SET_DETAIL")

function kit.motion_detail(c, start)
    local detail = ValueType.new(DETAIL)
    detail:write_byte(0x0, 1)
    detail:write_dword(0x4, string.unpack("<I4", string.pack("<f", start or c.start)))

    for i, value in ipairs({ c.frames, c.mode, c.curve }) do
        detail:write_byte(i * 8, 1)
        detail:write_dword(i * 8 + 4, value)
    end

    return detail
end

-- Plays a motion on the base layer the way the game does, with its blend and link motion. `start`: frame to start at.
-- `cut`: no blend.
function kit.set_motion(p, id, start, cut)
    local supporter = API.hunter_motion and API.set_motion and p.hunter:call(API.hunter_motion)
    if not supporter then
        return
    end

    if not start or not API.set_motion_ex or not DETAIL then
        supporter:call(API.set_motion, id, 0)
        return
    end

    local detail = ValueType.new(DETAIL)
    detail:write_byte(0x0, 1)
    detail:write_dword(0x4, string.unpack("<I4", string.pack("<f", start)))

    if cut then -- InterpolationMode None
        detail:write_byte(0x10, 1)
        detail:write_dword(0x14, 0)
    end

    supporter:call(API.set_motion_ex, id, detail, 0)
end

-- o: add (additive), moving (blend rate while moving), speed (how fast it gets there), forced (full blend from the
-- first frame), connect (connect data), start (start frame), observe (the game ends it when the base action
-- changes)
function kit.sub_motion(p, sub, bank, motion, o)
    if not (core.API.layer and API.blend_mode and API.blend_rate and API.set_motion and API.watch_layers
        and API.watch_begin and API.watch_start and API.custom_start and API.activate and API.rates_new
        and SUB_MOTION) then
        return false
    end

    local watcher, supporter, customizer = kit.sub_parts(p)
    local layer = watcher and sub < watcher:call(API.watch_layers) and kit.sub_layer(p, sub, o.add)
    if not layer or not supporter or not customizer then
        return false
    end

    local mode, id = o.add and 1 or 0, bank << 12 | motion -- motion set id, same as ace.MotionUtil
    local c = o.connect or {}

    local made, info, custom = pcall(function()
        local linked = sdk.create_managed_array("System.UInt32", 1):add_ref()
        linked:write_dword(0x20, id) -- its only element
        local info = sdk.create_instance("app.mcSubMotionWatcher.cRegisterInfo"):add_ref()

        for field, value in pairs({ _MotionGroupSetID = NO_GROUP, _LinkMotionSetIDList = linked, _BaseBlendRate = 1.0,
            _FadeOutFrame = c.fade_out or 0, _FadeInFrame = c.fade_in or 0, _ToEmptyFrame = c.to_empty or 10,
            _OverwriteDir = -1 }) do
            info:set_field(field, value)
        end

        local rates = sdk.create_instance("app.HUNTER_MOVING_BLEND_RATE"):add_ref()
        rates:call(API.rates_new, o.moving)
        local custom = sdk.create_instance("app.cHunterSubMotionWatcherCustomizer.cRegisterInfo"):add_ref()

        for field, value in pairs({ BlendRate = 1.0, BlendRateMoveSpeed = o.speed, MovingBlendRate = rates,
            NormalMotionGroupSetID = NO_GROUP, ObserveActionChange = o.observe == true, BlendZeroStartWhenMotionEmpty = true,
            UseForcedStartBlendRate = o.forced == true, OverwriteForcedStartBlendRate = 1.0, MotEndNotToEmpty = false,
            OverwriteDir = -1, BlendMode = mode }) do
            custom:set_field(field, value)
        end

        return info, custom
    end)

    if not made then
        core.fail("sub motion", info)
        return false
    end

    local started, err = pcall(function()
        layer:call(API.blend_mode, mode)
        layer:call(API.blend_rate, 1.0)
        watcher:call(API.watch_begin, sub, mode)

        if c.frames and API.set_motion_ex and DETAIL then
            supporter:call(API.set_motion_ex, id, kit.motion_detail(c, o.start), sub + (o.add and 8 or 3))
        else
            supporter:call(API.set_motion, id, sub + (o.add and 8 or 3))
        end

        p.hunter:call(API.activate, SUB_MOTION)
        watcher:call(API.watch_start, sub, info)
        customizer:call(API.custom_start, sub, custom)
    end)

    if not started then -- a motion left on the layer with nothing running it freezes that part of the body
        core.fail("sub motion", err)
        pcall(layer.call, layer, API.blend_rate, 0.0)
        return false
    end

    return true
end

-- Call it three frames after sub_motion. Sets the motion directly if the layer did not take it.
function kit.sub_ensure(p, sub, bank, motion, add)
    local _, supporter = kit.sub_parts(p)
    local layer = supporter and kit.sub_layer(p, sub, add)
    if layer and not (layer:call(core.API.layer_bank) == bank and layer:call(core.API.layer_motion) == motion) then
        supporter:call(API.set_motion, bank << 12 | motion, sub + (add and 8 or 3))
    end
end

-- Ends a sub layer's motion early with a 10 frame blend to empty, if it is still that motion.
function kit.sub_end(p, sub, bank, motion, add)
    local watcher = API.watch_finish and kit.sub_parts(p)
    local layer = watcher and kit.sub_layer(p, sub, add)
    if layer and layer:call(core.API.layer_bank) == bank and layer:call(core.API.layer_motion) == motion then
        watcher:call(API.watch_finish, sub)
    end
end

-- Scales a running sub layer (the customizer's external blend rate). The game resets it on the next start.
function kit.sub_rate(p, sub, rate)
    local _, _, customizer = kit.sub_parts(p)
    if customizer and API.custom_external then
        customizer:call(API.custom_external, sub, rate)
    end
end

-- The parts that belong to one weapon. `wp` is its module table, `data` its data table, and
-- spec = {
--     tracks = fn(p) -> entry, cancel windows, flags of the current motion,
--     upper = { boost_on = id, ... }: upper body versions of the gesture motions, the full body ones are one id lower,
--     sounds = { boost_on = { frame, trigger id }, ... }: the gestures' sounds,
--     trigger = fn(p) -> true if the chord was used as a Boost Trigger (optional),
--     recovery = fn(p) -> true if the gesture may cut the current action short (optional),
-- }
function kit.new(wp, data, spec)
    local parts = {}
    local held_toggle, toggle_was

    function parts.on_action(p, ...)
        for _, class in ipairs({ ... }) do
            local action = data.actions[class]
            if action and p.category == action[1] and p.index == action[2] then
                return true
            end
        end

        return false
    end

    -- The beta's Boost commands, using the base game commands on the same buttons.
    function parts.chord(p)
        -- Boost Action: hold ATTACK_SP_B and press ATTACK_00 + ATTACK_01, or the single keyboard key.
        if (core.keep(p, "KEEP_ATTACK_SP_B") and core.command(p, "ATTACK_00_01")) or core.pressed("boost_action") then
            return true
        end

        -- ponytail: Focus Mode reports the held button as the Focus Strike, so the default pad buttons are checked too
        -- (R1 held, Triangle + Circle). Remapped pads only work through the commands.
        local now, before = core.buttons or 0, wp.buttons or 0
        return now & 1024 ~= 0 and now & 144 == 144 and before & 144 ~= 144
    end

    function parts.trigger_input(p)
        -- BOOST_TRIGGER is the same button as ATTACK_SP_B. With ATTACK_SP held, the game only reports the pair.
        return core.command(p, "ATTACK_SP_B") or wp.trigger_edge == true
    end

    -- Boost Action from idle, moving and Focus Mode, which the beta always allows (the Focus Mode motions are not in
    -- the exported tables). Returns true if it should start.
    function parts.boost_idle(p, cancel)
        -- Sheathed, keyboard key: request the draw and remember the key for the draw's Boost Action window.
        if not wp.host and not p.drawn and p.category == 0 and SHEATHED_PLAIN[p.index] and core.pressed("boost_action") then
            if boost.available("ACTION") and core.request_action(p.hunter, DRAW[1], DRAW[2]) then
                wp.draw_boost = os.clock() + 1.0
            end

            return false
        end

        return not wp.host and not cancel and p.drawn and parts.chord(p) and boost.available("ACTION")
            and parts.on_action(p, "cIdle", "cMove", "cMoveStop", "cMoveTurn", "cAimIdle", "cAimWalk", "cAimWalkStop")
    end

    -- Boost Action from the current motion's windows. Returns true if it should start.
    function parts.boost_window(p, cancel, flags)
        local frame = p.frame
        -- Right after a draw there is no cancel window, only the draw motion's _WpOnBoostAction track, with ATTACK_00,
        -- ATTACK_SP_B and ATTACK_01 held.
        local key = wp.draw_boost ~= nil and os.clock() < wp.draw_boost

        -- Right after a draw there is no cancel window, only the draw motion's _WpOnBoostAction track, with ATTACK_00,
        -- ATTACK_SP_B and ATTACK_01 held, or the keyboard key.
        if not wp.host and kit.in_window(flags, "Basic02_WpOnBoostAction", frame) and boost.available("ACTION")
            and (key or (core.keep(p, "KEEP_ATTACK_00") and core.keep(p, "KEEP_ATTACK_SP_B") and core.keep(p, "KEEP_ATTACK_01"))) then
            wp.draw_boost = nil
            return true
        end

        local pre, open = kit.in_window(cancel, "Pre_BoostAction", frame), kit.in_window(cancel, "BoostAction", frame)

        -- buffered in the pre-cancel window, starts in the cancel window
        if parts.chord(p) and (pre or open) then
            wp.latched = true
        elseif not pre and not open then
            wp.latched = false
        end

        if wp.latched and open then
            wp.latched = false
            return boost.available("ACTION")
        end

        return false
    end

    -- Reads the held buttons of this frame. Call it before the weapon's rules.
    function parts.inputs(p)
        local held = core.keep(p, "KEEP_ATTACK_SP_B") or core.keep(p, "KEEP_ATTACK_SP_SP_B")
        wp.trigger_edge, wp.trigger_held = held and not wp.trigger_held, held
        -- from both buttons down until both are released, plus a moment (see camera_commands)
        local pad = core.cfg.pad_boost_toggle or 0
        local down = (core.buttons or 0) & pad
        if pad ~= 0 and (down == pad or (wp.chord and down ~= 0)) then
            wp.chord = os.clock() + 0.3
        end

        if wp.chord and os.clock() > wp.chord then
            wp.chord = nil
        end
    end

    -- When Boost runs out in a plain stance or in a _BoostOff window with the weapon drawn, the hunter plays the Boost
    -- off gesture (cBoostOffActionSet, beta 0x1059ca0). It is a sub action, so it interrupts nothing. The beta skips it
    -- in Focus Mode.
    function parts.boost_over(p)
        if wp.boosted and not boost.active and not p.halt and not wp.host and not wp.gesture and p.drawn
            and not kit.aiming(p) and parts.on_action(p, "cIdle", "cIdleTurn", "cMove", "cMoveStop", "cMoveTurn") then
            parts.gesture(p, "boost_off")
        elseif wp.boosted and not boost.active and not p.halt and not wp.sheathed and not p.drawn
            and p.category == 0 and SHEATHED_PLAIN[p.index] then
            parts.sheathed(p, "boost_off")
        end

        wp.boosted = boost.active
    end

    -- The gauge flashes if there is not enough for a Boost Action.
    function parts.ask(p)
        local asked = parts.chord(p)
        if asked and not wp.asked then
            boost.input("ACTION")
        end

        wp.asked = asked
    end

    -- Sounds of the weapon effects in the motion's tracks. Only the hunter's sound container has them, so the script
    -- plays them. `filters`: the motion sequence filters that are on.
    function parts.effect_sounds(p, sounds, filters)
        local from = (sounds and sounds == wp.heard and p.frame >= wp.heard_at - 10) and wp.heard_at or -1
        local humming -- the looping effect on this frame

        for _, s in ipairs(sounds or {}) do
            if core.met(s, filters) then
                if s.stop then
                    if p.frame >= s.frame and (s.to == nil or p.frame <= s.to) then
                        humming = s
                    end
                elseif s.frame > from and s.frame <= p.frame then
                    sound.trigger(p.hunter, s.trigger)
                end
            end
        end

        -- An effect with a stop sound loops: its sound plays across motions while the effect runs, then gets its stop.
        local looping = wp.looping
        if looping and not (humming and humming.trigger == looping.trigger) then
            sound.trigger(p.hunter, looping.stop)
            looping = nil
        end

        if humming and not looping then
            sound.trigger(p.hunter, humming.trigger)
        end

        wp.looping = humming
        wp.heard, wp.heard_at = sounds, math.max(p.frame, from)
    end

    -- Boost gestures with the weapon sheathed: masked copies of the motion for the left arm, head and right arm plus an
    -- additive one for body and legs, each on its own sub layer. It fades out while moving (_OverwriteMovingBlendRate).
    function parts.sheathed(p, name, requested)
        local set = data.sheathed and data.sheathed[name]
        if not set then
            return false
        end

        for i, part in ipairs(set.layers) do
            local ok = kit.sub_motion(p, i - 1, data.sheathed.bank, part.motion,
                { add = part.add, moving = 1.0, speed = 1.0, forced = true, connect = part.connect })
            if not ok and i == 1 then
                return false
            end
        end

        wp.sheathed = { name = name, set = set, bank = data.sheathed.bank, frame = 0, time = 0, rate = 1.0, ticks = 0,
            requested = requested, sounded = set.sound == nil }
        return true
    end

    function parts.update_sheathed(p, dt)
        local s = wp.sheathed
        if not s then
            return
        end

        local set = s.set
        s.time, s.ticks = s.time + dt, s.ticks + 1
        s.frame = math.min(s.frame + dt * 60, set.frames)
        if s.name == "boost_on" and not s.requested and set.trigger and s.frame >= set.trigger then
            s.requested = true -- _ActionTrg1 turns Boost on

            if boost.available("BOOST") then
                kit.switch_on(true)
            end
        end

        if not s.sounded and s.frame >= set.sound[1] then
            s.sounded = true -- from the motion's sound track
            sound.trigger(p.hunter, set.sound[2])
        end

        if s.ticks == 3 then
            for i, part in ipairs(set.layers) do
                kit.sub_ensure(p, i - 1, s.bank, part.motion, part.add)
            end
        end

        if set.fade and s.frame > set.fade[1] and core.stick(p) then
            s.rate = math.min(s.rate, math.max(0, (set.fade[2] - s.frame) / (set.fade[2] - set.fade[1])))
        end

        if p.drawn or s.rate <= 0 or s.frame >= set.frames - 1 or not (p.category == 0 and SHEATHED_PLAIN[p.index]) then
            wp.sheathed = nil

            for i, part in ipairs(set.layers) do
                kit.sub_end(p, i - 1, s.bank, part.motion, part.add)
            end

            -- Boost still turns on if the gesture is cut short before its trigger frame
            if s.name == "boost_on" and not s.requested and boost.available("BOOST") then
                kit.switch_on()
            end
        elseif s.rate < 1 then
            for i in ipairs(set.layers) do
                kit.sub_rate(p, i - 1, s.rate)
            end
        end
    end

    -- Boost gestures with the weapon drawn. The upper body motion is on sub layer 0. The full body one (the motion
    -- before it) is on sub layer 1 and only shows while standing. `from` is the frame to continue from after the
    -- standing version.
    function parts.gesture(p, name, from, requested)
        local upper = spec.upper[name]
        local m = data.motions[upper]
        if not m then
            return false
        end

        if parts.on_action(p, "cWpMoveOff") then -- the dash button started a sheathe, the gesture replaces it
            local move = data.actions.cMove
            if move then
                core.request_action(p.hunter, move[1], move[2])
            end
        end

        local connect = data.sub_connect or {}

        if not kit.sub_motion(p, 0, data.bank, upper,
            { moving = 1.0, speed = 1.0, forced = true, connect = connect[upper], start = from }) then
            return false
        end

        kit.sub_motion(p, 1, data.bank, upper - 1, { moving = 0.0, speed = 2.0, connect = connect[upper - 1], start = from })
        local at = spec.sound_at[name]

        wp.gesture = { name = name, motion = upper, frame = from or 0, time = 0, rate = 1.0, ticks = 0,
            requested = requested, sounded = at == nil or (from ~= nil and from >= at) }
        return true
    end

    function parts.gesture_off(p, g)
        wp.gesture = nil
        kit.sub_end(p, 0, data.bank, g.motion)
        kit.sub_end(p, 1, data.bank, g.motion - 1)
    end

    function parts.update_gesture(p, dt)
        local g = wp.gesture
        if not g then
            return
        end

        local m = data.motions[g.motion]
        g.time, g.ticks = g.time + dt, g.ticks + 1
        g.frame = math.min(g.frame + dt * 60, m.frames)
        local frame = g.frame
        wp.no_sheathe = os.clock() + 0.1

        if not g.sounded and frame >= spec.sound_at[g.name] then
            g.sounded = true -- from the motion's sound track
            sound.trigger(p.hunter, GESTURE_SOUND[g.name])
        end

        if g.ticks == 3 then
            kit.sub_ensure(p, 0, data.bank, g.motion)
            kit.sub_ensure(p, 1, data.bank, g.motion - 1)
        end

        if g.name == "boost_on" and not g.requested and m.trigger and frame >= m.trigger.ActionTrg1[1] then
            g.requested = true -- _ActionTrg1 turns Boost on

            if boost.available("BOOST") then
                kit.switch_on(true)
            end
        end

        -- The hunter stopped, so continue as the standing version from the same frame. Not in Focus Mode, where the
        -- base action stays in the aiming stance.
        if not wp.host and p.drawn and spec.standing[g.name] and frame < m.frames - 20 and parts.on_action(p, "cIdle", "cIdleTurn") then
            parts.gesture_off(p, g)

            if wp.start(p, g.name) then
                wp.host.requested, wp.host.resume, wp.host.sounded = g.requested, frame, g.sounded
            elseif g.name == "boost_on" and not g.requested and boost.available("BOOST") then
                kit.switch_on()
            end

            return
        end

        -- a moving hunter drops the gesture from GESTURE_FADE on
        if frame >= GESTURE_FADE and parts.on_action(p, "cMove", "cMoveTurn", "cAimWalk") then
            g.rate = math.max(0, g.rate - 2.0 * dt)
            kit.sub_rate(p, 0, g.rate)
        end

        -- in Focus Mode the beta goes to cAimStart once the motion is in PHASE_1
        local aim = kit.aiming(p)

        local plain = parts.on_action(p, "cIdle", "cIdleTurn", "cMove", "cMoveStop", "cMoveTurn", "cWpMoveOff", "cAimIdle",
            "cAimWalk", "cAimWalkStop")
        local over = not p.drawn or wp.host ~= nil or g.rate <= 0 or frame >= m.frames - 1
            or (aim and kit.phase_now(m, frame) == "PHASE_1") or not plain
        if over then
            parts.gesture_off(p, g)

            -- Boost still turns on if the gesture is cut short before its trigger frame
            if g.name == "boost_on" and not g.requested and boost.available("BOOST") then
                kit.switch_on()
            end

            -- aiming is a sub action too, so request it again
            if aim and plain and p.drawn and not wp.host then
                core.request_sub(p.hunter, "app.WpCommonSubAction.SetID", "AIM_START")
            end
        end
    end

    -- Boost on (BOOST_ONOFF_TRIGGER in the beta).
    function parts.boost_on(p)
        if not core.pressed("boost_toggle") then
            return
        end

        wp.no_sheathe = os.clock() + 0.3 -- one of the two buttons is dash, which would sheathe
        local _, _, flags = spec.tracks(p)
        if kit.in_window(flags, "Basic02_BoostOnDisableInAction", p.frame) then
            return
        end

        boost.input("BOOST")

        if spec.trigger and spec.trigger(p) then
            return
        end

        -- The dash button usually comes in first and starts a sheathe. The beta cancels that into the gesture.
        if not p.drawn and p.category == 0 and SHEATHED_PLAIN[p.index] then -- sheathed, standing or moving
            if wp.sheathed then
                return
            end

            if boost.available("BOOST") and not parts.sheathed(p, "boost_on") then
                kit.switch_on()
            end

            return
        end

        local free = not wp.host and not wp.gesture and p.drawn
        local standing = free and parts.on_action(p, "cIdle", "cIdleTurn", "cWpOff", "cWpDodgeOff")

        -- Focus Mode counts as moving: the base action returns to the aiming stance and the sub layers keep the gesture
        local moving = free and parts.on_action(p, "cMove", "cMoveStop", "cMoveTurn", "cWpMoveOff", "cAimIdle", "cAimWalk",
            "cAimWalkStop")

        if boost.available("BOOST") then
            if standing and wp.start(p, "boost_on") then
                return
            end

            if moving and parts.gesture(p, "boost_on") then
                return
            end

            if spec.recovery and spec.recovery(p) and wp.start(p, "boost_on") then
                return
            end

            kit.switch_on()
        elseif not boost.active then -- not available and not boosted: the failed gesture
            if standing then
                wp.start(p, "boost_failed")
            elseif moving then
                parts.gesture(p, "boost_failed")
            end
        end
    end

    -- The dash button is half of the Boost on chord and sheathes the weapon. The beta has WEAPON_MOVE_OFF_DISABLE for
    -- that. The base game does not, so the sheathe is refused here.
    function parts.keep_drawn(args)
        if not wp.no_sheathe or os.clock() > wp.no_sheathe then
            return
        end

        local p = core.player
        if not p or sdk.to_managed_object(args[2]):get_address() ~= p.hunter:get_address() then
            return
        end

        local ok, sheathe = pcall(function()
            if sdk.get_native_field(args[4], ACTION_ID, "_Category") ~= 1 then
                return false
            end

            local index = sdk.get_native_field(args[4], ACTION_ID, "_Index")

            for class in SHEATHES:gmatch("%S+") do
                local id = data.actions[class]
                if id and id[2] == index then
                    return true
                end
            end

            return false
        end)

        if ok and sheathe then
            kit.turned_down = true
            return sdk.PreHookResult.SKIP_ORIGINAL
        end
    end

    -- The camera button (R3 by default) is the other half of the chord. Before cPlayerCameraCommandOperator updates:
    -- * during the chord the camera gets nothing from the button, and a pending reset is dropped
    -- * without the other button, the lock-on toggle waits CHORD_WAIT, then goes through
    function parts.camera_commands(args)
        local p = core.player
        local pad = core.cfg.pad_boost_toggle or 0
        if not p or kit.current ~= parts or pad == 0 then
            return
        end

        local operator = sdk.to_managed_object(args[2])
        local now = os.clock()
        local toggle = operator:get_field("_CommandTarget") == true

        if (core.buttons or 0) & pad == pad or wp.chord then
            for _, field in ipairs({ "_CommandTarget", "_CommandReset", "_PushResetKey", "_IsReseted" }) do
                operator:set_field(field, false)
            end

            held_toggle = nil
        elseif toggle and not toggle_was then
            held_toggle = now + CHORD_WAIT
            operator:set_field("_CommandTarget", false)
        elseif held_toggle and now >= held_toggle then
            held_toggle = nil
            operator:set_field("_CommandTarget", true)
        end

        toggle_was = toggle
    end

    return parts
end

-- One hook per method, for whichever weapon is in hand.
function kit.install()
    if core.API.request and ACTION_ID then
        sdk.hook(sdk.find_type_definition("app.HunterCharacter"):get_method(core.API.request), function(args)
            return kit.current and kit.current.keep_drawn(args)
        end, function(retval)

            if kit.turned_down then
                kit.turned_down = false
                return sdk.to_ptr(0)
            end

            return retval
        end)
    end

    local operator = sdk.find_type_definition("app.cPlayerCameraCommandOperator")
    if operator and API.camera_commands then
        sdk.hook(operator:get_method(API.camera_commands), function(args)
            if kit.current then
                core.guard("camera commands", kit.current.camera_commands, args)
            end
        end)
    end
end

return kit
