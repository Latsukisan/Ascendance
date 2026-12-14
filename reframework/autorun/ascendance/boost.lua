-- Boost gauge and timer. A port of the beta's app.cHunterBoostAbility, driven by the beta's own
-- BoostAbilityParam values from data/.
local core = require("ascendance.core")

local OFF, ON, ON_EMPTY = 0, 1, 2 -- cHunterBoostAbility.BoostCondition

local boost = {
    rules = nil,
    gauge = 0,
    condition = OFF,
    active = false,                  -- condition ~= OFF
    timer = 0, limit = 0, -- the timer counts up to its limit
    enabled = false, timeout = false,
    add_count = 0, -- timer extensions used so far
    interval = -1, -- cooldown before Boost can be switched on again
    armor = -1, -- hyper armor time left
    angry = false, -- the one-off gain for an enraged monster was given
    refused = -1, decided = -1, -- while either runs, a refused input does not flash the gauge
    -- set by the weapon module every frame and cleared after each update
    keep = false, -- the current action holds Boost on past its timer
    motion_rate = 1, -- how fast the current motion drains the timer
    events = {}, -- { kind, gauge, timer } entries for the HUD, which empties the list
}

boost.OFF, boost.ON, boost.ON_EMPTY = OFF, ON, ON_EMPTY

local STATUS = core.api {
    on_status = { "app.HunterCharacter", "onHunterStatusFlag(app.HunterDef.STATUS_FLAG)" },
}

local HYPER_ARMOR = core.enum("app.HunterDef.STATUS_FLAG", "HYPER_ARMOR")

local VIBRATION = core.api {
    request = { "app.AppPadVibrationManager",
        "requestVibration(System.Guid, via.GameObject, ace.cJointHash, System.Nullable`1<via.vec3>, System.Boolean)" },
}

-- Guid of app.PlCommonPadVibration.BOOST_ON
local BOOST_ON = { 0x0afb6ffc, 0xa45b, 0x4fc8, 0x82, 0xd4, 0x75, 0x40, 0x18, 0x33, 0x47, 0x7e }

-- The pad rumble when Boost switches on.
local function vibrate()
    local manager = sdk.get_managed_singleton("app.AppPadVibrationManager")
    if not manager or not VIBRATION.request then
        return
    end

    local guid = ValueType.new(sdk.find_type_definition("System.Guid"))
    guid:set_field("mData1", BOOST_ON[1])
    guid:set_field("mData2", BOOST_ON[2])
    guid:set_field("mData3", BOOST_ON[3])
    guid:set_field("mData4_0", BOOST_ON[4])
    guid:set_field("mData4_1", BOOST_ON[5])
    guid:set_field("mData4_2", BOOST_ON[6])
    guid:set_field("mData4_3", BOOST_ON[7])
    guid:set_field("mData4_4", BOOST_ON[8])
    guid:set_field("mData4_5", BOOST_ON[9])
    guid:set_field("mData4_6", BOOST_ON[10])
    guid:set_field("mData4_7", BOOST_ON[11])
    local nowhere = ValueType.new(sdk.find_type_definition("System.Nullable`1<via.vec3>"))
    manager:call(VIBRATION.request, guid, nil, nil, nowhere, false)
end

local function level()
    local levels = boost.rules.levels
    return levels[math.max(1, math.min(core.cfg.bracer_level or 1, #levels))]
end

local function clamp(value)
    return math.max(0, math.min(level().max, value))
end

local function emit(kind, gauge, timer)
    boost.events[#boost.events + 1] = { kind = kind, gauge = gauge or 0, timer = timer or 0 }
end

function boost.setup(rules)
    boost.rules = rules
    boost.gauge = math.min(level().init, level().max)
    boost.condition, boost.active = OFF, false
    boost.timer, boost.limit, boost.enabled, boost.timeout = 0, 0, false, false
    boost.add_count, boost.interval, boost.armor, boost.angry = 0, -1, -1, false
    boost.refused, boost.decided = -1, -1
end

-- The gauge goes back to its initial value and Boost ends, as the beta does after a scene load and on
-- entering or leaving the training area.
function boost.reset()
    if not boost.rules then
        return
    end

    boost.gauge = clamp(level().init)
    boost.request("BOOST_OFF")
end

function boost.max()
    return level().max
end

function boost.need()
    return level().need
end

local function set_condition(value)
    if boost.condition ~= OFF and value == OFF then
        emit("off")
    end

    boost.condition, boost.active = value, value ~= OFF
end

-- Boost ends when its timer runs out, unless the current action keeps it on.
local function expire()
    if boost.condition ~= OFF and (boost.timeout or not boost.enabled) then
        set_condition(boost.keep and ON_EMPTY or OFF)
    end
end

local function row(usage)
    return boost.rules.usage[usage]
end

function boost.cost(usage)
    local u = row(usage)
    if not u then
        return 0
    end

    return boost.active and u.cost_boosted or u.cost
end

function boost.available(usage)
    if not boost.active and boost.gauge < level().need then
        return false
    end

    if boost.gauge < boost.cost(usage) then
        return false
    end

    -- Boost cannot be switched on during its cooldown, or where it would end at once (camps)
    return usage ~= "BOOST" or (boost.interval < 0 and not boost.halted)
end

-- Flashes the gauge when the input cannot be paid for. Call it when the command is pressed, before anything
-- spends the gauge.
function boost.input(usage)
    if not boost.rules or boost.refused >= 0 or boost.decided >= 0 or boost.gauge >= boost.cost(usage) then
        return
    end

    emit("invalid")
    boost.refused = boost.rules.param.ErrorInputIntervalTime
end

-- Time is spent by moving the timer forward. boost.add_timer refunds it, and a refund larger than the
-- elapsed time extends the limit.
local function consume_timer(amount)
    if not boost.enabled or amount == 0 then
        return
    end

    boost.timer = boost.timer + amount
    boost.timeout = boost.timer >= boost.limit
end

function boost.add_timer(amount)
    if boost.add_count >= boost.rules.param.TimerIncreaseCountMax then
        return 0
    end

    boost.add_count = boost.add_count + 1

    if boost.timer >= amount then
        boost.timer = boost.timer - amount
    else
        boost.limit = boost.limit + amount - boost.timer
        boost.timer = 0
    end

    boost.timeout = boost.timer >= boost.limit
    return amount
end

-- Callers must check boost.available first. `quiet` skips the rumble when the motion already has its own.
function boost.request(usage, quiet)
    local u = row(usage)

    if usage == "BOOST_OFF" or usage == "BOOST_EMPTY" then
        local was_on = boost.active
        boost.enabled = false

        if u then
            boost.gauge = clamp(boost.gauge - boost.cost(usage))
        end

        if was_on then
            boost.timer, boost.timeout = boost.limit, true
        end

        expire()
        return true
    end

    if not u then
        return false
    end

    local boosting = boost.active
    local cost = boosting and u.cost_boosted or u.cost
    consume_timer(u.timer_cost_boosted)
    local time = (not boosting) and u.time or (u.extend and u.time_boosted or 0)
    time = time * level().timer_add_rate
    if time ~= 0 and boost.gauge > 0.01 then
        local rate = (boosting and boost.gauge < cost) and boost.gauge / cost or 1
        boost.enabled, boost.timeout, boost.timer, boost.limit = true, false, 0, time * rate

        if u.hyper_armor_frames > 0 then
            boost.armor = math.max(u.hyper_armor_frames / 60, boost.armor)
        end

        if u.reset_add_count then
            boost.add_count = 0
        end
    end

    boost.interval = boost.rules.param.ActivateIntervalTime
    boost.decided = boost.rules.param.ErrorInputIntervalTime
    boost.gauge = clamp(boost.gauge - cost)

    if not boosting then
        emit("on")

        if not quiet and (usage == "BOOST" or usage == "BOOST_TRIGGER") then
            core.guard("boost vibration", vibrate)
        end
    end

    set_condition(ON)
    expire()
    return true
end

-- Fixed gains, such as part breaks and wounds.
function boost.add(kind)
    local a = boost.rules.add[kind]
    if not a then
        return
    end

    local before = boost.gauge
    boost.gauge = clamp(boost.gauge + a.gauge)
    local timer = boost.active and boost.add_timer(a.timer) or 0
    emit("gain", boost.gauge - before, timer)
end

-- Gain from a hit on a monster. `attack` is _FixAttack + _OriginalAttack of the attack that landed.
function boost.on_hit(attack, is_boss, weak_part, weak_scar)
    local rules = boost.rules
    local param, per_attack = rules.param, rules.attack
    local rate = weak_part and param.WeakHitDamageRate_Parts or weak_scar and param.WeakHitDamageRate_Scar
        or param.BaseDamageRate
    local gain = attack * per_attack.gauge_add_rate * rate
        * (is_boss and param.BossEnemyGaugeRate or param.ZakoEnemyGaugeRate)

    if boost.active then
        gain = gain * param.BoostingDamageRate
    end

    gain = gain * per_attack.weapon_rate * level().damage_rate
    if gain > 0 then
        boost.gauge = clamp(boost.gauge + gain)
    end
end

local HIT = core.api {
    post = { "app.HunterCharacter", "evHit_AttackPostProcess(app.HitInfo)" },
    attack_data = { "app.HitInfo", "get_AttackData()" },
    damage_data = { "app.HitInfo", "get_DamageData()" },
    damage_owner = { "app.HitInfo", "get_DamageOwner()" },
    component = { "via.GameObject", "getComponent(System.Type)" },
    em = { "app.cEnemyContextHolder", "get_Em()" },
    is_boss = { "app.cEnemyContext", "get_IsBoss()" },
    is_zako = { "app.cEnemyContext", "get_IsZako()" },
    scar_state = { "app.cEmModuleScar.cScarParts", "get_State()" },
    scar_change = { "app.cEmModuleScar.cScarParts",
        "changeState(app.cEmModuleScar.cScarParts.STATE, app.TARGET_ACCESS_KEY, System.Boolean)" },
    key_player = { "app.TargetAccessKeyUtil",
        "getPlayerManageInfo(app.TARGET_ACCESS_KEY, System.Boolean, System.Boolean)" },
    key_npc = { "app.TargetAccessKeyUtil", "getNpcHunterCharacter(app.TARGET_ACCESS_KEY, System.Boolean)" },
    info_character = { "app.cPlayerManageInfo", "get_Character()" },
    is_user = { "app.HunterCharacter", "get_IsUserControl()" },
}

local KEY = sdk.find_type_definition("app.TARGET_ACCESS_KEY")
local KEY_UTIL = sdk.find_type_definition("app.TargetAccessKeyUtil")
local KEY_PLAYER = core.enum("app.TARGET_ACCESS_KEY.CATEGORY", "PLAYER")
local KEY_NPC = core.enum("app.TARGET_ACCESS_KEY.CATEGORY", "NPC")

-- Returns "" for the local hunter's own wound, "_NOT_USERCONTROL" for another hunter's within range, and nil
-- when nobody gets credit (palico, monster, trap).
local function scar_owner(p, category, index)
    if (category ~= KEY_PLAYER and category ~= KEY_NPC) or index < 0 then
        return nil
    end

    local key = ValueType.new(KEY)
    key:set_field("Category", category)
    key:set_field("UniqueIndex", index)
    local info = KEY_UTIL:get_method(HIT.key_player):call(nil, key, false, false)
    local attacker = info and info:call(HIT.info_character) or KEY_UTIL:get_method(HIT.key_npc):call(nil, key, false)
    if not attacker then
        return nil
    end

    if attacker:call(HIT.is_user) == true then
        return ""
    end

    local apart = (core.position(attacker) - core.position(p.hunter)):length()
    return apart <= boost.rules.param.OtherPlayerAddGaugeRange and "_NOT_USERCONTROL" or nil
end

local SCAR = { [0] = "NORMAL", "TEAR", "RAW", "OLD", "HEAL" } -- cScarParts.STATE

local RESET = core.api {
    scene = { "app.cHunterStatus", "resetOnSceneLoad(app.HunterCharacter)" },
    training = { "app.cHunterStatus", "resetOnCommonTrainingArea(app.HunterCharacter)" },
}

local START = core.api {
    player = { "app.cMasterPlayerControllerEntity", "entityStart()" },
}

-- Hooks what feeds the gauge: hits on monsters and wound state changes. `usable(p)` says whether the local
-- hunter has Boost.
function boost.install(usable)
    local function hunter()
        local p = core.player
        return p and core.cfg.enabled and usable(p) and p or nil
    end

    if HIT.post and HIT.attack_data and HIT.damage_owner and HIT.em then
        local enemy_type = sdk.typeof("app.EnemyCharacter")

        sdk.hook(sdk.find_type_definition("app.HunterCharacter"):get_method(HIT.post), function(args)
            local p = hunter()
            if not p then
                return
            end

            core.guard("hit gauge", function()
                if sdk.to_managed_object(args[2]):get_address() ~= p.hunter:get_address() then
                    return
                end

                local info = sdk.to_managed_object(args[3])
                local attack, owner = info:call(HIT.attack_data), info:call(HIT.damage_owner)
                local enemy = owner and owner:call(HIT.component, enemy_type)
                local holder = enemy and enemy:get_field("_Context")
                local em = holder and holder:call(HIT.em)
                if not attack or not em then
                    return
                end

                local boss = em:call(HIT.is_boss) == true

                -- endemic life gives nothing
                if not boss and em:call(HIT.is_zako) ~= true then
                    return
                end

                local damage = info:call(HIT.damage_data)
                local monster = damage and damage:get_type_definition():is_a("app.cDamageParamEm")

                boost.on_hit(attack:get_field("_FixAttack") + attack:get_field("_OriginalAttack"), boss,
                    monster and damage:get_field("IsHitWeakPoint_Parts") == true,
                    monster and damage:get_field("IsHitWeakPoint_Scar") == true)
            end)
        end)
    end

    if HIT.scar_change and HIT.scar_state then
        local before, suffix
        local keyed = KEY and KEY_UTIL and HIT.key_player and HIT.key_npc and KEY_PLAYER and KEY_NPC

        sdk.hook(sdk.find_type_definition("app.cEmModuleScar.cScarParts"):get_method(HIT.scar_change),
            function(args)
                local p = hunter()
                before = p and sdk.to_managed_object(args[2]):call(HIT.scar_state) or nil
                if before == (sdk.to_int64(args[3]) & 0xFFFFFFFF) then
                    before = nil
                end

                suffix = ""

                if before and keyed then
                    -- the attacker key arrives by reference. If it cannot be read, the wound counts as the hunter's own
                    local ok, owner = pcall(function()
                        return scar_owner(p, sdk.get_native_field(args[4], KEY, "Category"),
                            sdk.get_native_field(args[4], KEY, "UniqueIndex")) or false
                    end)

                    if ok then
                        suffix = owner
                    else
                        core.fail("wound owner", owner)
                    end
                end
            end,
            function(retval)
                if before and suffix and SCAR[before] and boost.rules then
                    core.guard("wound gauge", boost.add, "SCAR_BREAK_" .. SCAR[before] .. suffix)
                end

                before = nil
                return retval
            end)
    end

    for _, method in pairs(HIT.is_user and RESET or {}) do
        sdk.hook(sdk.find_type_definition("app.cHunterStatus"):get_method(method), function(args)
            core.guard("boost reset", function()
                if sdk.to_managed_object(args[3]):call(HIT.is_user) == true then
                    boost.reset()
                end
            end)
        end)
    end

    -- the game sets up a new hunter status here, e.g. when a save is loaded from the title screen
    if START.player then
        sdk.hook(sdk.find_type_definition("app.cMasterPlayerControllerEntity"):get_method(START.player), function()
            boost.setup(boost.rules)
        end)
    end
end

function boost.update(dt, p)
    local rules = boost.rules
    if not rules or p.paused then
        return
    end

    local param = rules.param
    boost.halted = p.halt

    if p.halt and boost.active then
        boost.request("BOOST_EMPTY")
    end

    if boost.condition == OFF then
        if not p.rest then
            local rate = p.combat and param.GaugeAutoIncreaseCombatValue or param.GaugeAutoIncreaseValue

            if p.angry then
                rate = rate * param.GaugeAutoIncreaseAngryRate

                if not boost.angry then
                    boost.angry = true
                    boost.gauge = clamp(boost.gauge + param.GaugeIncreaseAngryTriggerValue)
                end
            end

            boost.gauge = clamp(boost.gauge + rate * level().auto_rate * dt)
        end
    else
        if not p.rest then
            consume_timer(dt * boost.motion_rate)
        end

        expire()

        if boost.active and boost.armor >= 0 then
            boost.armor = boost.armor - dt

            if STATUS.on_status and HYPER_ARMOR then
                p.hunter:call(STATUS.on_status, HYPER_ARMOR)
            end
        end

        if boost.condition == ON_EMPTY and not boost.keep then
            set_condition(boost.gauge <= 0 and OFF or ON)
        end
    end

    if not p.angry then
        boost.angry = false
    end

    if boost.interval >= 0 then
        boost.interval = boost.interval - dt
    end

    if boost.refused >= 0 then
        boost.refused = boost.refused - dt
    end

    if boost.decided >= 0 then
        boost.decided = boost.decided - dt
    end

    boost.keep, boost.motion_rate = false, 1
end

return boost
