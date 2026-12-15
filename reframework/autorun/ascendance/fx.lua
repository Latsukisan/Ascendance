-- Plays effect files on a joint with the engine's effect player. The beta has an effect container for these, the
-- base game's hunter does not.
local core = require("ascendance.core")

local fx = { live = {} }

local API = core.api {
    create = { "via.GameObject", "create(System.String)" },
    destroy = { "via.GameObject", "destroy(via.GameObject)" },
    add = { "via.GameObject", "createComponent(System.Type)" },
    transform = { "via.GameObject", "get_Transform()" },
    set_parent = { "via.Transform", "set_Parent(via.Transform)" },
    set_joint = { "via.Transform", "set_ParentJoint(System.String)" },
    set_position = { "via.Transform", "set_LocalPosition(via.vec3)" },
    set_world = { "via.Transform", "set_Position(via.vec3)" },
    world = { "via.Transform", "get_Position()" },
    rotation = { "via.Transform", "get_Rotation()" },
    set_rotation = { "via.Transform", "set_Rotation(via.Quaternion)" },
    set_local_rotation = { "via.Transform", "set_LocalRotation(via.Quaternion)" },
    set_scale = { "via.Transform", "set_LocalScale(via.vec3)" },
    set_resource = { "via.effect.EffectPlayer", "set_Resource(via.effect.EffectResourceHolder)" },
    set_action = { "via.effect.EffectPlayer", "set_Action(via.effect.PlayerAction)" },
    state = { "via.effect.EffectPlayer", "get_State()" },
    ready = { "via.effect.EffectPlayer", "get_ReadyResource()" },
    add_extern = { "via.effect.EffectPlayer", "addExternParameter(via.effect.ExternParameter)" },
    get_extern = { "via.effect.EffectPlayer", "getExternParameter(System.String)" },
    extern_name = { "via.effect.ExternParameter", "set_Name(System.String)" },
    extern_color = { "via.effect.ExternParameter", "set_Color(via.Color)" },
}

local START = core.enum("via.effect.PlayerAction", "Start")
local FINISH = core.enum("via.effect.PlayerAction", "Finish")
local KILL = core.enum("via.effect.PlayerAction", "Kill")
local FINISHED = core.enum("via.effect.PlayerState", "Finished")
local RAD = math.pi / 180
local COLOR = sdk.find_type_definition("via.Color")

-- A parameter's type (0 float, 1 color, 2 ranged float, 3 bool, 4 string) has no setter, so type and value are
-- written straight into the native object. The offsets are from the base game's code and checked once.
local TYPE, VALUE, BOOL_VALUE, COLOR_AT = 0x2d, 0x10, 0x14, 0x28
local typed

local function can_type()
    if typed == nil then
        local probe = sdk.create_instance("via.effect.ExternParameter"):add_ref()
        local color = ValueType.new(COLOR)

        color:set_field("rgba", 0x12345678)
        probe:call(API.extern_color, color)
        typed = probe:read_dword(COLOR_AT) == 0x12345678

        if not typed then
            core.fail("effect parameters", "parameter layout not as expected; colors and switches are not passed")
        end
    end

    return typed
end

-- Applies the parameters of the effect's entry. `switches` overrides bools by name.
local function externs(player, list, switches)
    -- without a type it would count as float 0 and replace the effect's default, so set none
    if not can_type() then
        return
    end

    for _, e in ipairs(list) do
        if e.type then
            local parameter = sdk.create_instance("via.effect.ExternParameter"):add_ref()
            local on = switches and switches[e.name]
            parameter:call(API.extern_name, e.name)
            parameter:write_byte(TYPE, e.type)
            parameter:write_float(VALUE, e.value)
            parameter:write_float(BOOL_VALUE, on == nil and e.bool or (on and 1.0 or 0.0))
            parameter:write_dword(COLOR_AT, e.color)
            player:call(API.add_extern, parameter)
        end
    end
end

-- spec: { path, parent or position, joint, offset, rotate (degrees), scale, externs, switches, detached }.
-- `detached` places the effect at its parent once and leaves it there. Returns a handle or nil.
function fx.play(spec)
    local holder = core.resource("via.effect.EffectResource", spec.path)
    if not holder or not API.create or not API.set_resource then
        return nil
    end

    local create = sdk.find_type_definition("via.GameObject"):get_method(API.create)
    local object = create:call(nil, "AscendanceEffect")
    if not object then
        return nil
    end

    object = object:add_ref()
    local transform = object:call(API.transform)
    local o, r, s = spec.offset or { 0, 0, 0 }, spec.rotate or { 0, 0, 0 }, spec.scale or 1

    if spec.parent then
        transform:call(API.set_parent, spec.parent)

        if spec.joint and spec.joint ~= "" then
            transform:call(API.set_joint, spec.joint)
        end

        transform:call(API.set_position, Vector3f.new(o[1], o[2], o[3]))
    else
        transform:call(API.set_world, spec.position)
    end

    -- the beta rotates z, then x, then y on the parent's axes: qY * qX * qZ
    local x, y, z = r[1] * RAD / 2, r[2] * RAD / 2, r[3] * RAD / 2
    local sx, cx, sy, cy, sz, cz = math.sin(x), math.cos(x), math.sin(y), math.cos(y), math.sin(z), math.cos(z)

    transform:call(API.set_local_rotation, Quaternion.new(cy * cx * cz + sy * sx * sz, cy * sx * cz + sy * cx * sz,
        sy * cx * cz - cy * sx * sz, cy * cx * sz - sy * sx * cz))
    transform:call(API.set_scale, Vector3f.new(s, s, s))

    local player = object:call(API.add, sdk.typeof("via.effect.EffectPlayer"))
    player:call(API.set_resource, holder)

    if spec.externs and API.add_extern and API.extern_name and API.extern_color and COLOR then
        core.guard("effect parameters", externs, player, spec.externs, spec.switches)
    end

    -- fx.update starts the player later. A component is not ready in the frame it is added, and Start does nothing
    -- until its resource has loaded.
    local handle = {
        object = object,
        player = player,
        age = 0,
        frames = 0,
        started = false,
        detach = spec.detached and spec.parent ~= nil
    }

    fx.live[#fx.live + 1] = handle
    return handle
end

-- Turns a switch of a running effect on or off, the way the game does it (base game 0x9c2a339).
function fx.switch(handle, name, on)
    if not handle or not handle.player or not API.get_extern or not can_type() then
        return
    end

    local parameter = handle.player:call(API.get_extern, name)
    if parameter then
        parameter:write_float(BOOL_VALUE, on and 1.0 or 0.0)
    end
end

function fx.stop(handle)
    if handle and handle.player and not handle.stopping then
        handle.stopping = true
        pcall(function() handle.player:call(API.set_action, FINISH) end)
    end
end

-- Removes the effect immediately. Use fx.stop to let a loop finish its cycle.
function fx.kill(handle)
    if handle and handle.player then
        handle.stopping, handle.stopped = true, 10
        pcall(function() handle.player:call(API.set_action, KILL) end)
    end
end

local function destroy(handle)
    pcall(function() handle.object:call(API.destroy, handle.object) end)
    handle.object, handle.player = nil, nil
end

-- Removes finished effects. Stopped ones that never report their end are dropped after 5 seconds.
function fx.update(dt)
    for i = #fx.live, 1, -1 do
        local handle = fx.live[i]
        handle.age = handle.age + dt
        handle.frames = handle.frames + 1

        if handle.stopping then
            handle.stopped = (handle.stopped or 0) + dt
        end

        if not handle.started and handle.frames >= 2 then
            local ready = not API.ready or pcall(function() return handle.player:call(API.ready) end)
                and handle.player:call(API.ready) == true
            if ready or handle.frames > 30 then
                handle.started = true

                if handle.detach and API.world and API.rotation and API.set_rotation then
                    pcall(function()
                        local transform = handle.object:call(API.transform)
                        local at, facing = transform:call(API.world), transform:call(API.rotation)
                        transform:call(API.set_parent, nil)
                        transform:call(API.set_world, at)
                        transform:call(API.set_rotation, facing)
                    end)
                end

                if not handle.stopping then
                    pcall(function() handle.player:call(API.set_action, START) end)
                end
            end
        end

        local ok, state = pcall(function() return handle.player:call(API.state) end)
        if not ok or (handle.started and state == FINISHED) or (handle.stopped or 0) > 5 or handle.age > 60 then
            destroy(handle)
            table.remove(fx.live, i)
        end
    end
end

function fx.clear()
    for _, handle in ipairs(fx.live) do
        destroy(handle)
    end

    fx.live = {}
end

return fx
