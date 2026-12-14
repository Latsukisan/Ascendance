-- The Boost Bracer on the hunter's arm, built from the beta's model, material, animation bank and effects.
-- The beta drives it with a component (app.HunterGauntlet) that retail lacks, so this file does that work.
local core = require("ascendance.core")
local boost = require("ascendance.boost")
local fx = require("ascendance.fx")
local sound = require("ascendance.sound")
local spec = require("ascendance.data.common").bracer

local bracer = { object = nil, owner = nil, layer = nil, state = nil, failed = false }
local glow, range, range_idle, range_option, range_keep, track_key, track_frame
local cue -- the trigger window's sparkles, see bracer.cue
local RESTART = 10 -- frames a motion has to jump back to count as played again

local API = core.api {
    create = { "via.GameObject", "create(System.String, via.Folder)" },
    destroy = { "via.GameObject", "destroy(via.GameObject)" },
    add = { "via.GameObject", "createComponent(System.Type)" },
    folder = { "via.GameObject", "get_Folder()" },
    transform = { "via.GameObject", "get_Transform()" },
    hunter_object = { "app.CharacterBase", "get_GameObject()" },
    weapon = { "app.HunterCharacter", "get_Weapon()" },
    component_object = { "via.Component", "get_GameObject()" },
    set_parent = { "via.Transform", "set_Parent(via.Transform)" },
    same_joints = { "via.Transform", "set_SameJointsConstraint(System.Boolean)" },
    set_mesh = { "via.render.Mesh", "setMesh(via.render.MeshResourceHolder)" },
    set_material = { "via.render.Mesh", "set_Material(via.render.MeshMaterialResourceHolder)" },
    set_bank = { "via.motion.Motion", "set_MotionBankAsset(via.motion.MotionBankResourceHolder)" },
    set_layers = { "via.motion.Motion", "setLayerCount(System.UInt32)" },
    skeleton_mask = { "via.motion.Motion", "set_EnabledSkeletonMask(System.Boolean)" },
    root_motion = { "via.motion.Motion", "set_RootMotion(via.motion.RootPlayMode)" },
    constraint_layers = { "via.motion.JointConstraints", "setLayerCount(System.Int32)" },
    set_constraint_layer = { "via.motion.JointConstraints", "setLayer(System.Int32, via.motion.JointConstraintsLayer)" },
    set_constraints = { "via.motion.JointConstraintsLayer",
        "set_JointConstraintsAsset(via.motion.JointConstraintsResourceHolder)" },
    constraint_blend = { "via.motion.JointConstraintsLayer", "set_BlendRate(System.Single)" },
    joint = { "via.Transform", "getJointByName(System.String)" },
    child = { "via.Transform", "get_Child()" },
    next = { "via.Transform", "get_Next()" },
    valid = { "via.GameObject", "get_Valid()" },
    set_joint_rotation = { "via.Joint", "set_LocalRotation(via.Quaternion)" },
    set_parts = { "via.render.Mesh", "setPartsEnable(System.UInt64, System.Boolean)" },
}

-- { trigger played with the effect, trigger played when it ends }. Each id is the hash of "EFF_START_" or
-- "EFF_STOP_" plus the GUID of the effect's entry in epvr_hm_gauntlet, which is what the beta fires.
local EFFECT_SOUND = {
    PL_GAUNTLET_BOOSTING = { 2101543221, 2069489993 }, -- boost_start_loop, then boost_end which also stops the loop
    PL_GAUNTLET_BOOST_REINFORCE = { 1967292974, 1201306593 }, -- boost_strong_loop and its stop
    PL_GAUNTLET_BOOST_PASSIVE_TIMING = { 2376493024, 1783421180 }, -- boost_passive_loop and its stop
    PL_GAUNTLET_BOOST_TRIGGER = { 1279173042 },                    -- boost_trigger
}

local sounding = {} -- loops that were started and not yet stopped
local RAD = math.pi / 180
local ANCHOR = "Slg_Base" -- the joint of the slinger part the bracer hangs from
local ROOT_CONTINUANCE = core.enum("via.motion.RootPlayMode", "Continuance")

-- Stops an effect's loop sound if it was started. If the hunter is gone, the stop is sent from the next one.
local owed = {}

local function hush(id, hunter)
    local stop = sounding[id] and EFFECT_SOUND[id][2]
    sounding[id] = nil

    if not stop then
        return
    end

    if hunter then
        core.guard("bracer sound", sound.trigger, hunter, stop)
    else
        owed[stop] = true
    end
end

bracer.hush = hush

local function stop_effects(hunter)
    fx.stop(glow)
    fx.stop(range)
    fx.kill(cue)

    for id in pairs(sounding) do
        hush(id, hunter)
    end

    glow, range, cue, range_idle, track_key, track_frame = nil, nil, nil, 0, nil, nil
end

function bracer.destroy(hunter)
    local object = bracer.object
    stop_effects(hunter)
    bracer.object, bracer.owner, bracer.layer, bracer.state = nil, nil, nil, nil
    bracer.render, bracer.motion, bracer.parts, bracer.turned = nil, nil, nil, nil

    if object and API.destroy then
        pcall(function() object:call(API.destroy, object) end)
    end
end

local function build(p)
    if not spec.mesh then
        return false
    end

    local mesh = core.resource("via.render.MeshResource", spec.mesh)
    local material = core.resource("via.render.MeshMaterialResource", spec.material)
    local bank = core.resource("via.motion.MotionBankResource", spec.bank)
    if not mesh or not material or not bank then
        return false
    end

    local owner = p.hunter:call(API.hunter_object)
    local part = owner:call(API.transform):call(API.child)
    while part and not part:call(API.joint, ANCHOR) do
        part = part:call(API.next)
    end

    if not part then
        bracer.waited = (bracer.waited or 0) + 1

        -- the slinger is not there yet
        if bracer.waited < 600 then
            return nil
        end

        part = owner:call(API.transform) -- can't find the part, fallback to owner
    end

    local create = sdk.find_type_definition("via.GameObject"):get_method(API.create)
    local object = create:call(nil, "AscendanceBoostBracer", owner:call(API.folder))
    if not object then
        return false
    end

    object = object:add_ref()
    local transform = object:call(API.transform)
    transform:call(API.set_parent, part)
    transform:call(API.same_joints, true)

    local render = object:call(API.add, sdk.typeof("via.render.Mesh"))
    render:call(API.set_mesh, mesh)
    render:call(API.set_material, material)
    
    local motion = object:call(API.add, sdk.typeof("via.motion.Motion"))

    -- without the skeleton mask the motions pose every joint, arm joints included, and pull the bracer off the arm
    if API.skeleton_mask then
        motion:call(API.skeleton_mask, true)
    end

    if API.root_motion and ROOT_CONTINUANCE then
        motion:call(API.root_motion, ROOT_CONTINUANCE)
    end

    motion:call(API.set_bank, bank)
    motion:call(API.set_layers, 1)
    local constraints = core.resource("via.motion.JointConstraintsResource", spec.constraints)
    if constraints and API.set_constraint_layer and API.set_constraints then
        local component = object:call(API.add, sdk.typeof("via.motion.JointConstraints"))
        local layer = sdk.create_instance("via.motion.JointConstraintsLayer"):add_ref()

        layer:call(API.set_constraints, constraints)
        layer:call(API.constraint_blend, 1.0)
        
        component:call(API.constraint_layers, 1)
        component:call(API.set_constraint_layer, 0, layer)
    end

    bracer.object, bracer.owner, bracer.render, bracer.motion = object, p.hunter, render, motion
    bracer.layer, bracer.state, bracer.parts = nil, nil, nil
    return true
end

-- The model holds four parts (closed or opened, mini or old model) and shows one.
-- ponytail: the beta picks mini, old or none from the equipped arm armor. Here it is the bracer_style setting.
local function parts(open)
    local style = core.cfg.bracer_style or 0
    local want = open and (style == 1 and 3 or 1) or (style == 1 and 2 or style == 2 and -1 or 0)
    if want == bracer.parts or not API.set_parts then
        return
    end

    for i = 0, 3 do
        bracer.render:call(API.set_parts, i, i == want)
    end

    bracer.parts = want
end

local function play(name)
    bracer.layer:call(core.API.change_motion, 0, spec.motions[name], 0.0)
    bracer.state = name
end

local function switches(option)
    if option then
        return { [option:gsub("^%$", "")] = true }
    end
end

-- Plays one of the bracer's effects by its app.EffectID_Common.ID name. Without a parent it goes on the joint
-- its entry names, on the bracer if it has that joint and on the hunter's arm otherwise.
local function effect(id, option, parent, joint, offset, rotate, scale, quiet)
    local e = spec.effects[id]
    if not e or not bracer.object then
        return nil
    end

    local own = e.joint == nil or e.joint == "" or bracer.object:call(API.transform):call(API.joint, e.joint) ~= nil
    local base = (own or not bracer.owner) and bracer.object or bracer.owner:call(API.hunter_object)

    local handle = fx.play {
        path = e.path, externs = e.externs, switches = switches(option), detached = e.detached,
        parent = parent or base:call(API.transform), joint = joint or e.joint,
        offset = offset or e.offset, rotate = rotate or e.rotate, scale = scale or e.scale,
    }

    local pair = EFFECT_SOUND[id]
    if handle and not quiet and pair and bracer.owner then
        core.guard("bracer sound", sound.trigger, bracer.owner, pair[1], true)

        if pair[2] then
            sounding[id] = true
        end
    end

    return handle
end

bracer.effect = effect

-- Restarts a looping effect that has played out.
-- ponytail: at most once a second, in case an effect reports its end early.
local restarted = {}

local function loop(handle, id, option)
    if handle and handle.player then
        return handle
    end

    local now = os.clock()
    if handle and restarted[id] and now - restarted[id] < 1 then
        return handle
    end

    restarted[id] = now
    return effect(id, option, nil, nil, nil, nil, nil, handle ~= nil) -- only the first start plays the sound
end

-- The sparkles that show Boost can be triggered now. Call it every frame with whether the weapon's trigger
-- window is open.
function bracer.cue(open, hunter)
    if open and not cue then
        cue = effect("PL_GAUNTLET_BOOST_PASSIVE_TIMING")
    elseif cue and not open then
        fx.kill(cue)
        hush("PL_GAUNTLET_BOOST_PASSIVE_TIMING", hunter)
        cue = nil
    end
end

-- Restarts the Boost effect and its sound. The beta does this whenever the chord is pressed, even while Boost
-- is already on.
function bracer.reignite()
    fx.stop(glow)
    -- no stop sound here: the "boost end" voice shares a culling group (limit 1) with the start sound and would
    -- make the next start get dropped
    glow = nil
end

-- A one-shot effect placed on the hunter or the weapon.
local function trigger(p, t)
    local parent

    if t.parent == "PL" then
        parent = p.hunter:call(API.hunter_object):call(API.transform)
    else
        local weapon = p.hunter:call(API.weapon)
        parent = weapon and weapon:call(API.component_object):call(API.transform)
    end

    if parent then
        effect(t.id, t.option, parent, t.joint, t.offset, t.rotate, t.scale)
    end
end

-- Replays the bracer tracks of the motion being played, since converted motions cannot carry them. `entry`
-- comes from a weapon's data table. `filters` is the set of motion sequence filters that are on.
function bracer.tracks(p, entry, filters)
    if not bracer.object then
        return
    end

    local key = entry and (p.bank * 4096 + p.motion_id) or nil
    -- a trigger fires once per play of the motion. Only a new motion or a jump back in frames lets it fire again
    local from = (key ~= nil and key == track_key and p.frame >= track_frame - RESTART) and track_frame or -1
    local inside

    if entry then
        for _, t in ipairs(entry.bracer_fx or {}) do
            local on = (not t.when or (filters and filters[t.when])) and not (t.unless and filters and filters[t.unless])
            if on and t.at > from and t.at <= p.frame then
                core.guard("bracer effect", trigger, p, t)
            end
        end

        for _, r in ipairs(entry.bracer_fx_range or {}) do
            if r.to > r.from and p.frame >= r.from and p.frame <= r.to then
                inside = r
            end
        end
    end

    if inside then
        range_idle, range_keep = 0, inside.keep

        if range and inside.option ~= range_option then
            -- the track's switch changed. The effect is restarted with the new switch and its loop sound keeps playing
            fx.stop(range)
            range = effect(inside.id, inside.option, nil, nil, nil, nil, nil, true)
        end

        range, range_option = loop(range, inside.id, inside.option), inside.option
    elseif range then
        range_idle = range_idle + 1

        -- the effect may linger for continue_frames after its track ends
        if not range_keep or range_idle > spec.continue_frames then
            fx.stop(range)
            hush("PL_GAUNTLET_BOOST_REINFORCE", p.hunter)
            range = nil
        end
    end

    track_key, track_frame = key, math.max(p.frame, from)
end

-- Turns the bracer's wing joint as the motion's track asks: x clamped to -90..90, y to -45..80, applied as
-- qY(-y) * qX(x) * qZ(-z). Must run after the motions (late update).
local function wing(x, y, z)
    local joint = bracer.object:call(API.transform):call(API.joint, spec.control_joint)
    if not joint then
        return
    end

    x, y = math.max(-90, math.min(90, x)) * RAD / 2, math.max(-45, math.min(80, y)) * RAD / 2
    z = z * RAD / 2
    local sx, cx, sy, cy, sz, cz = math.sin(x), math.cos(x), math.sin(y), math.cos(y), math.sin(z), math.cos(z)
    joint:call(API.set_joint_rotation, Quaternion.new(cx * cy * cz + sx * sy * sz, sx * cy * cz + cx * sy * sz,
        sx * cy * sz - cx * sy * cz, sx * sy * cz - cx * cy * sz))
end

function bracer.late(p, entry)
    if not bracer.object or not API.joint or not API.set_joint_rotation then
        return
    end

    for _, r in ipairs(entry and entry.bracer_rot or {}) do
        if p.frame >= r[1] and p.frame <= r[2] and (r[3] ~= 0 or r[4] ~= 0 or r[5] ~= 0) then
            wing(r[3], r[4], r[5])
            bracer.turned = true
            return
        end
    end

    if bracer.turned then
        bracer.turned = false
        wing(0, 0, 0)
    end
end

-- The bracer is open while Boost is on.
function bracer.update(p)
    if bracer.failed then
        return
    end

    for stop in pairs(owed) do
        owed[stop] = nil
        core.guard("bracer sound", sound.trigger, p.hunter, stop)
    end

    -- a change of armor destroys the slinger part and the bracer with it, so build it again
    if bracer.object and (not core.same(bracer.owner, p.hunter) or (API.valid and bracer.object:call(API.valid) ~= true)) then
        bracer.destroy(p.hunter)
    end

    if not bracer.object then
        if not core.warmed() then
            return
        end

        local ok, built = pcall(build, p)

        -- waits for the slinger part
        if ok and built == nil then
            return
        end

        if not ok or not built then
            bracer.failed = true
            core.fail("bracer", ok and "model not available (not shipped, or the Loose File Loader is off)" or built)
            return
        end
    end

    -- the Motion component gets its layer a few frames after it is added
    local layer = bracer.layer or bracer.motion:call(core.API.layer, 0)
    bracer.layer = layer

    local function ended()
        return not layer or layer:call(core.API.layer_frame) >= layer:call(core.API.layer_end) - 1
    end

    if boost.active then
        if layer then
            if bracer.state ~= "open" and bracer.state ~= "loop" then
                play("open")
            elseif bracer.state == "open" and ended() then
                play("loop")
            end
        end

        glow = loop(glow, "PL_GAUNTLET_BOOSTING")
        parts(true)
    else
        if layer and (bracer.state == "open" or bracer.state == "loop") then
            play("close")
        end

        -- the opened parts stay until the closing motion has played out
        if bracer.state ~= "close" or ended() then
            parts(false)
        end

        if glow then
            fx.stop(glow)
            glow = nil
        end

        hush("PL_GAUNTLET_BOOSTING", p.hunter) -- plays "boost end", which also stops the loop
    end
end

return bracer
