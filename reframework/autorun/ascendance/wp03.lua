-- Long Sword (Wp03). Each beta move runs on an existing retail action (its "carrier") whose motion is swapped
-- for the beta's from bank 520. This file adds what the beta's action classes and command table do on top.
local core = require("ascendance.core")
local boost = require("ascendance.boost")
local bracer = require("ascendance.bracer")
local fx = require("ascendance.fx")
local sound = require("ascendance.sound")
local data = require("ascendance.data.wp03")

local TACHI = core.enum("app.WeaponDef.TYPE", "TACHI")
local wp03 = { type = TACHI, host = nil, ready = false, red_parries = 0, rest = {} }
local API = core.API

local WP = core.api {
    aura = { "app.cHunterWp03Handling", "get_AuraLevel()" },
    add_aura = { "app.cHunterWp03Handling", "addAuraLevel()" },
    charge = { "app.cHunterWp03Handling", "get_RealKijinChargeLv()" },
    parry_success = { "app.cHunterWeaponHandlingBase", "onParrySuccess(app.HunterDef.PARRY_STATE)" },
    parry_hit = { "app.cHunterWeaponHandlingBase", "onParryHit(app.HunterDef.PARRY_STATE, via.GameObject, via.vec3)" },
    hit = { "app.HunterCharacter", "evHit_AttackPostProcess(app.HitInfo)" },
    body_effect = { "app.cHunterEffect", "playBodyEffect(app.EffectID_Common.ID, app.cEffectOverwriteParams)" },
    aura_gauge = { "app.cHunterWp03Handling", "get_AuraGauge()" },
    holder_add = { "app.cValueHolderF", "add(System.Single, System.Boolean)" },
    stamina = { "app.HunterCharacter", "get_HunterStamina()" },
    use_stamina = { "app.cHunterStamina", "requestUseStaminaContinuous(System.Single)" },
    stamina_left = { "app.cHunterStamina", "get_Stamina()" },
    status = { "app.HunterCharacter", "get_HunterStatus()" },
    armor_rate = { "app.cHunterStatus", "set_OverwriteHyperArmorDamageReduceRate(System.Nullable`1<System.Single>)" },
    on_status = { "app.HunterCharacter", "onHunterStatusFlag(app.HunterDef.STATUS_FLAG)" },
    context = { "app.HunterCharacter", "get_HunterContext()" },
    extend = { "app.HunterCharacter", "get_HunterExtend()" },
    camera_request = { "app.cHunterContext", "get_CameraRequest()" },
    camera_flag = { "app.cHunterCameraRequest", "onFlag(app.cHunterCameraRequest.FLAG)" },
    action_arg = { "app.cHunterContext", "get_ActionArg()" },
    next_arg = { "app.cHunterContext", "get_NextActionArg()" },
    mark = { "app.cHunterActionArg", "setMarkedWorldPos(via.vec3)" },
    parry_target = { "app.cHunterWeaponHandlingBase", "get_ParryTarget()" },
    turn = { "app.CharacterBase", "turnDirection(via.vec3, System.Single, ace.AceUtil.DIR4_FBLR)" },
    object = { "app.CharacterBase", "get_GameObject()" },
    transform = { "via.GameObject", "get_Transform()" },
    forward = { "via.Transform", "get_AxisZ()" },
    valid = { "via.GameObject", "get_Valid()" },
    motion_speed = { "app.HunterCharacter", "set_ActionMotionSpeed(System.Single)" },
    input_dir = { "app.cHunterActionArg", "get_InputWorldDir()" },
    input_on = { "app.cHunterActionArg", "get_IsEnableInputWorldDir()" },
    stamina_use = { "app.cHunterStamina", "requestUseStaminaTrigger(System.Single)" },
    action_object = { "ace.cActionController", "get_CurrentAction()" },
    add_filter = { "app.cMotionSequenceFilterManager",
        "addMotionSequenceFilter(app.MOTION_SEQUENCE_FILTER_ID, System.Boolean, System.Int32)" },
    root_delta = { "app.HunterCharacter", "adjustMotionRootDelta(via.vec3, via.Quaternion)" },
    warp = { "app.HunterCharacter", "requestPhantomWarp(via.vec3, System.Nullable`1<via.Quaternion>, System.Single, "
        .. "System.Nullable`1<ace.mcPhantomWarp.OPTION>)" },
    renki = { "app.cHunterWp03Handling", "checkRenkiEnough(app.Wp03Def.KIJIN_ACTION_TYPE)" },
    charge_speed = { "app.cHunterWp03Handling", "set_KijinChargeSpeedType(app.Wp03Def.KIJIN_CHARGE_SPEED_TYPE)" },
    turn_to = { "app.cHunterActionBase",
        "startAngleYRotToTarget(via.vec3, System.Single, app.mcAngleYRotator.SET_TYPE, via.curve.EaseType)" },
    request = { "app.btable.PlCommand.cRequestAction",
        "success(app.cPlayerBTableCommandWork, app.btable.PlCommand.cRequestActionArg)" },
    request_full = { "app.btable.PlCommand.cRequestActionFull",
        "success(app.cPlayerBTableCommandWork, app.btable.PlCommand.cRequestActionFullArg)" },
    delay_info = { "app.cHunterWp03Handling", "makeDelayShellInfo(app.HitInfo, System.Boolean)" },
    iai_success = { "app.cHunterWp03Handling", "doOnIaiKijinMikiriSuccessed()" },
    speed_now = { "app.HunterCharacter", "get_ActionMotionSpeed()" },
    skill = { "app.HunterCharacter", "get_HunterSkill()" },
    sheathe_rate = { "app.cHunterSkill", "getSkillWpOffIaiMotionSpeedRate()" },
    is_aim = { "app.cHunterContext", "get_IsAim()" },
    aim_look = { "app.HunterCharacter", "rotateAimTurnLook(System.Single)" },
    blend_rate = { "via.motion.TreeLayer", "set_BlendRate(System.Single)" },
    set_frame = { "via.motion.TreeLayer", "set_Frame(System.Single)" },
    set_motion = { "ace.cCharacterMotionSupporter", "setMotion(System.UInt32, System.Int32)" },
    set_motion_ex = { "ace.cCharacterMotionSupporter", "setMotionEx(System.UInt32, ace.MOTION_SET_DETAIL, System.Int32)" },
    customizer = { "app.HunterCharacter", "get_SubMotionWatcherCustomizer()" },
    activate = { "app.HunterCharacter", "activateMiniComponent_AfterAction(app.HunterDef.MINI_COMPONENT_AFTER_ACTION)" },
    watch_layers = { "app.mcSubMotionWatcher", "get_LayerNum()" },
    watch_begin = { "app.mcSubMotionWatcher", "preStartWatchingSubMotion(System.Int32, via.motion.BlendMode)" },
    watch_start = { "app.mcSubMotionWatcher", "startWatchingSubMotion(System.Int32, app.mcSubMotionWatcher.cRegisterInfo)" },
    watch_finish = { "app.mcSubMotionWatcher", "finishSubMotion(System.Int32)" },
    custom_start = { "app.cHunterSubMotionWatcherCustomizer",
        "startWatchingCustom(System.Int32, app.cHunterSubMotionWatcherCustomizer.cRegisterInfo)" },
    custom_external = { "app.cHunterSubMotionWatcherCustomizer", "setExternalBlendRate(System.Int32, System.Single)" },
    rates_new = { "app.HUNTER_MOVING_BLEND_RATE", ".ctor(System.Single)" },
    flag_on = { "app.HunterCharacter", "onHunterContinueFlag(app.HunterDef.CONTINUE_FLAG)" },
    blend_mode = { "via.motion.TreeLayer", "set_BlendMode(via.motion.BlendMode)" },
    charge_enter = { "app.Wp03Action.cKijinCharge", "doEnter()" },
    charge_sub_enter = { "app.Wp03SubAction.cKijinCharge", "doEnter()" },
    action_owner = { "app.cHunterActionBase", "get_Chara()" },
    combo_lv = { "app.cHunterWp03Handling", "get_KijinComboLv()" },
    set_combo_lv = { "app.cHunterWp03Handling", "set_KijinComboLv(app.Wp03Def.KIJIN_COMBO_LV)" },
    camera_commands = { "app.cPlayerCameraCommandOperator", "update()" },
    cancel ={ "app.HunterCharacter", "checkCancelMotion(app.ACTION_CANCEL_INDEX, System.Boolean)" },
    pre_cancel = { "app.HunterCharacter", "checkPreCancelMotion(app.ACTION_CANCEL_INDEX)" },
    table_flag = { "app.HunterCharacter", "checkHunterBTableCommandFlag(app.HunterDef.BTABLE_COMMAND_FLAG)" },
    hunter_motion = { "app.HunterCharacter", "get_HunterMot()" },
    base_seq = { "app.HunterCharacter.cMotionSupporter", "get_BaseBasicMotionSeq()" },
    seq_phase = { "app.motion_track.HunterBasic", "get_ActionPhase()" },
    sub_start = { "app.HunterCharacter.cMotionSupporter",
        "startLinkedMotion_HunterSubActionCore(app.HUNTER_MOTION_SUB_SET_DETAIL, app.PlayerSubMotionUtil.BlendRatePack, System.Boolean)" },
    charge_sub_update = { "app.Wp03SubAction.cKijinCharge", "doUpdate()" },
    apply_filter = { "app.cMotionSequenceFilterManager", "applyFilter(System.Int32)" },
    combo_table = { "app.user_data.cActionGuideDataSetting", "get_ActionGuideData_Wp03Cobmo()" }, -- the game's spelling
}

local BURST = core.api {
    hit_position = { "app.HitInfo", "get_Position()" },
    near_joint = { "app.HitInfo", "getNearJoint()" },
    attack_data = { "app.HitInfo", "get_AttackData()" },
    damage_data = { "app.HitInfo", "get_DamageData()" },
    joint_valid = { "via.Joint", "get_Valid()" },
    joint_position = { "via.Joint", "get_Position()" },
    joint_rotation = { "via.Joint", "get_Rotation()" },
    valid = { "via.GameObject", "get_Valid()" },
    weapon = { "app.HunterCharacter", "get_Weapon()" },
    info_init = { "app.cShellShootingInfo", ".ctor()" },
    start_pos = { "ace.cShellShootingInfoBase", "set_StartPos(System.Nullable`1<via.vec3>)" },
    start_rot = { "ace.cShellShootingInfoBase", "set_StartRot(System.Nullable`1<via.Quaternion>)" },
    create_shell = { "app.Weapon", "createShell(System.Int32, app.cShellShootingInfo, System.Action`1<ace.ShellBase>)" },
    attach = { "app.mcShellAttach", "setupAttachInfoForHitShell(via.Joint, via.mat4)" },
    find_enemy = { "app.EnemyManager", "findEnemy_UniqueIndex(System.Int32)" },
    enemy_object = { "app.cEnemyManageInfo", "get_Object()" },
    enemy_context = { "app.cEnemyManageInfo", "get_Context()" },
    enemy_browser = { "app.cEnemyManageInfo", "get_Browser()" },
    enemy = { "app.cEnemyContextHolder", "get_Em()" },
    enemy_flag = { "app.cEnemyContext", "checkFlagBit(app.EnemyDef.FLAG_BIT)" },
    enemy_spent = { "app.cEnemyBrowser", "get_IsHealthZero()" },
    weapon_hits = { "app.Weapon", "get_HitController()" },
    hunter_hits = { "app.CharacterBase", "get_HitComponent()" },
    share_groups = { "app.HitController", "setRefGroupHitIDs(app.HitController)" },
    own_groups = { "app.HitController", "clearRefGroupHitIDs()" },
}

local ENEMY_READY = core.enum("app.EnemyDef.FLAG_BIT", "DONE_CONTEXT_SETUP_END")
local BURST_FILTER = { 19, 1 } -- Wp03_MotSeqFilter.Vfx_BoostRenzokuFinishDelayShell: { filter, page }
local RED = core.enum("app.Wp03Def.AURA_LEVEL", "RED")
local CHARGE_FULL = core.enum("app.Wp03Def.KIJIN_CHARGE_LV", "LV3")
local AURA_NONE = core.enum("app.Wp03Def.AURA_LEVEL", "NONE")
local PARRY_HIT = core.enum("app.HunterDef.PARRY_STATE", "HIT")
local PARRY_SUCCESS = core.enum("app.HunterDef.PARRY_STATE", "SUCCESS")
local PARRY_RECOIL = core.enum("app.HunterDef.PARRY_STATE", "RECOIL")
local HYPER_ARMOR = core.enum("app.HunterDef.STATUS_FLAG", "HYPER_ARMOR")
local FRONT = core.enum("ace.AceUtil.DIR4_FBLR", "F")
local RED_RECOVER = { 10, 5, 3, 0 }  -- Wp03ActionParam._RedSlashRoundAuraRecover1..3 and ..Min (spirit gauge seconds)
local STANCE_STAMINA = 20            -- stamina per second of TYPE_Fixed WP03_BOOST_ACTION
local ARMOR_RATE = 0.3               -- _HyperArmor_DamageRedureRate_Sp
local HOMING_TURN, FAST_TURN = 90, 210 -- cParryCloseMove._HomingTurnSpeed, _FastTurnSpeed (degrees per second)
local DASH_SCALE_FROM = 42 -- frame at which motion 520/25's MotTransScaleTargetDynamic track reads the target
local MIKIRI_SPEED = 1.67            -- Wp03ActionParam02._MikiriSlashSuccessMotSpeed
local ROUND = core.enum("app.Wp03Def.KIJIN_ACTION_TYPE", "KIJIN_SLASH_ROUND")
local CHARGE_FASTEST = core.enum("app.Wp03Def.KIJIN_CHARGE_SPEED_TYPE", "FROM_KIJIN3")
local COMBO_THIRD = core.enum("app.Wp03Def.KIJIN_COMBO_LV", "FROM_KIJIN3")
local STAMINA_STOP = core.enum("app.HunterDef.STATUS_FLAG", "STAMINA_STOP_AUTO_RECOVER")
local ACTION_ID = sdk.find_type_definition("ace.ACTION_ID")
local SHEATHES = "cWpOff cWpMoveOff cWpDodgeOff" -- blocked during the gesture, as the beta's WEAPON_MOVE_OFF_DISABLE flag does
local DOUBLE_SLASH_TURN = 0.5        -- cIaiMoveWpOffSlash._StartTurnTime
local BLEND_BACK = { 0, 10, 1, 0 } -- blend into a retail motion: 10 frames, front fade
local STANCE_TURN = 250              -- cBoostAction._TurnSpeed (degrees per second)
local RUSH_MOVE_RATE = 1.9           -- cBoostRenzokuSlash._MoveInputAddRate
local FINISH_MOVE_Z, FINISH_TURN_SPEED = 9.15, 400 -- cBoostRenzokuSlashFinish._MotionMoveZ, _TurnSpeed (action data)
local DOUBLE_SLASH_STAMINA = 50      -- TYPE_Fixed WP03_IAI_MOVE_SLASH
local VIA_CHARGE = 12                -- Wp03_MotSeqFilter.BoostActionFinishViaKijinCharge
local VIA_FILTERS = { [VIA_CHARGE] = true }
local RED_SLASH = { [286] = true, [287] = true, [288] = true, [289] = true } -- cSlash1..3 at red, which keep Boost on
local MIKIRI_RED, MIKIRI_SHORT = 290, 32 -- Foresight Slash at red (bank 20) and its short version (bank 520)
local SHEATHE_LOOP = 250   -- retail Special Sheathe loop (bank 20), where several beta moves end
local RUSH_TIME = 0.32     -- Wp03ActionParam02._RushInputTime, _RushNeedCount = 1
local IAI_TIME = { renzoku_finish = 6.6, double_slash = 4.5, down_sheathe = 4.5 } -- _IaiWpOffWaitTime of each move's class
local PHASE_1 = core.enum("app.HunterDef.ACTION_PHASE", "PHASE_1")
local FROM_BACK = core.enum("app.HunterDef.BTABLE_COMMAND_FLAG", "SMASH_SMALL_STAND_FROM_BACK")
local DOWN_SLOT = core.enum("app.motion_track.WpCancelBase.COMMON", "DOWN_TO_ATTACK")
local CHARGE_LOOP = 0x14119 -- cKijinCharge's loop motion (20/281)
local CHORD_WAIT = 0.12    -- seconds the camera button's lock-on toggle waits for the other chord button
local INSTANT_SHELL = { [8] = 25, [9] = 26, [10] = 27 } -- the delayed slash's shell per spirit level
local IAI_HELD = 3 -- not a real cIaiWpOff phase, so its update only counts its timer
local IAI_LOOP = 1         -- cIaiWpOff.PHASE of the stance loop
local AIM_TURN_RATE = 1.0  -- _TurnRate of cIaiMoveWpOffSlash and cBoostRenzokuSlashFinish
-- The counter's success sound sets a sound parameter for 3 seconds. While it is 1 the Instant's sounds play
-- their second variant.
local MIKIRI = core.enum("app.EffectID_Common.ID", "PL_WP03_MIKIRI")
local MIKIRI_PARAMETER = { 830237709, 1.0, 3.0, 0.0 } -- { id, value, seconds, value afterwards }
local DRAW = { 1, 1 }      -- the draw whose motions (20/243, 20/322) carry the _WpOnBoostAction window
-- Common actions while sheathed: idle, walk, run, dash, their stops and their turns.
-- ponytail: the beta puts the Boost rows on the sub action cNothing, whatever the base action is.
local SHEATHED_PLAIN = { [1] = true }

for index = 7, 15 do
    SHEATHED_PLAIN[index] = true
end

local FINISH_FLAGS = {} -- raised every frame of the finisher's two motions

for _, name in ipairs({ "DISABLE_PRESS", "DISABLE_FLOW", "MOVING", "ADJUST_ROOT_DELTA_Y_ZERO" }) do
    FINISH_FLAGS[#FINISH_FLAGS + 1] = core.enum("app.HunterDef.CONTINUE_FLAG", name)
end

local NO_LOCKON = core.enum("app.cHunterCameraRequest.FLAG", "DISABLE_LOCKON") -- for the finisher while its _MotionPhase is 1

-- raised every frame of the multislash and its finisher
local NO_SEIKRET = { core.enum("app.HunterDef.CONTINUE_FLAG", "DISABLE_PORTER_CALL"),
    core.enum("app.HunterDef.CONTINUE_FLAG", "DISABLE_PORTER_RIDE") }
local GESTURE_SOUND = { boost_on = { 8, 2210627607 }, boost_failed = { 4, 1025126091 } } -- { frame, trigger } of the motions' sound tracks
local GESTURE_FADE = 80 -- frame from which a moving hunter drops the gesture (_OverwriteMovingBlendRate_3)
local UPPER = { boost_on = 1, boost_off = 3, boost_failed = 5 } -- upper body copies of the gesture motions (same animation, masked)
local WALK_CHARGE = { BOOST_ACTION_FINISH = { { 0, math.huge } }, Basic02_BoostTriggerTiming = { { 0, math.huge } } }
-- Sounds of the beta's new weapon effects, per motion of bank 520 as { frame, trigger }. A trigger id is the
-- hash of "EFF_START_" plus the effect entry's GUID. Not placed: 11_it03_515, 11_it03_520, 11_it03_532.
local INSTANT_SOUND = 1170921247 -- 11_it03_531, the Instant's entry effect
local BURST_SOUND = 2783873228   -- 11_it03_504, the multislash's delayed bursts

local EFFECT_SOUNDS = {
    [12] = { { 15, 1113993379 } }, [15] = { { 15, 1113993379 } },                                -- 50-0: boost_offset_slash
    [44] = { { 64, 1932264816 } }, [45] = { { 78, 1932264816 } }, [22] = { { 80, 1932264816 } }, -- 50-8: iai_kijin_strong_ready
    [26] = { { 0, 1205523298 } }, [28] = { { 0, 1205523298 } },                                  -- 50-6: beam_saber_attack
    [20] = { { 42, 2236386747 }, { 121, 2236386747 }, { 228, 2236386747 }, { 305, 2236386747 } }, -- continuous_slash_speedup
}

-- The weapon actions the beta's command table allows after each move. The carrier's own table rows answer the
-- same buttons, so anything not listed here is refused while the move plays.
local function set(...)
    local out = {}

    for _, name in ipairs({ ... }) do
        out[name] = true
    end

    return out
end

local FOLLOW = {
    none = {},
    slash = set("cWeakHitStart", "cMikiriSlash", "cKijinStub", "cIaiWpOff", "cSlash1", "cUSlash", "cLeftStepSlash",
        "cRightStepSlash", "cBackSlash"),
    finish = set("cWeakHitStart", "cMikiriSlash", "cKijinStub", "cIaiWpOff", "cSlash1", "cUSlash", "cLeftStepSlash",
        "cRightStepSlash", "cBackSlash", "cKijinCharge", "cKijinSlash1"),
    dash = set("cWeakHitStart", "cIaiWpOff"),
    sheathe = set("cIaiEnd", "cIaiSlash", "cIaiKijinSlash", "cIaiKijinSlashWhite", "cIaiKijinSlashYellow",
        "cIaiKijinSlashRed"),
    iai = set("cWeakHitStart", "cKijinStub", "cSlash1", "cIaiWpOff", "cKijinCharge", "cKijinSlash3"),
}

-- Motion ids are the beta's. The carriers are this mod's choice: cRedKijinSlashFinal has the usual attack
-- follow-ups, and cBackSlash is a plain attack with no code of its own.
local MOVES = {
    -- Boosted Sheathe: Radiance (cBoostAction). Holding the stick at the start picks the stepping draw.
    boost_action = { carrier = "cIaiWpOff", usage = "ACTION", keep = true, allow = FOLLOW.none,
        first = function(p) return core.stick(p) and 10 or 13 end, loop = { [10] = 11, [13] = 14 } },
    -- Offset Slash: Flash (cBoostActionFinish). From the standing stance it uses the second motion.
    finish = { carrier = "cRedKijinSlashFinal", keep = true, allow = FOLLOW.finish,
        first = function(_, from) return (from == 13 or from == 14 or from == 40) and 15 or 12 end },
    -- Peerless Multislash (cBoostRenzokuSlash)
    renzoku = { carrier = "cBackSlash", keep = true, allow = FOLLOW.none, first = function() return 20 end },
    -- Peerless Multislash Finish (cBoostRenzokuSlashFinish): 21, then 22, then the Special Sheathe loop
    renzoku_finish = { carrier = "cIaiWpOff", keep = true, allow = FOLLOW.sheathe, first = function() return 21 end,
        next = { [21] = 22 }, sheathe = true },
    -- Follow-up Crescent Slash (cCloseMove, cCloseSlash, cCloseSlashHit)
    close_move = { carrier = "cRedKijinSlashFinal", keep = true, allow = FOLLOW.dash, first = function() return 25 end,
        next = { [25] = 27 } }, -- the dash, then its stop motion
    close_slash = { carrier = "cRedKijinSlashFinal", keep = true, allow = FOLLOW.slash, first = function() return 26 end },
    close_hit = { carrier = "cRedKijinSlashFinal", keep = true, allow = FOLLOW.slash, first = function() return 28 end },
    -- Double Slash (cIaiMoveWpOffSlash), which ends in the Special Sheathe stance
    double_slash = { carrier = "cIaiWpOff", allow = FOLLOW.sheathe,
        first = function(p) return wp03.steering(p) and 45 or 44 end, sheathe = true },
    -- Special Sheathe out of a knockdown (the beta's cDownFaceDownToAttack and cDownFaceUpToAttack). The caller
    -- picks the motion, 50 to 53.
    down_sheathe = { carrier = "cIaiWpOff", allow = FOLLOW.sheathe, first = function(_, motion) return motion or 50 end,
        sheathe = true },
    -- Iai Spirit Slash: Instant (cIaiKijinSlash2). One motion per spirit level, on the matching retail action.
    iai_instant = { carriers = { "cIaiKijinSlash", "cIaiKijinSlashWhite", "cIaiKijinSlashYellow",
        "cIaiKijinSlashRed" }, allow = FOLLOW.iai, first = function(p) return 46 + wp03.level(p) end },
    -- The bracer gesture while standing (cBoostOnOff, cBoostOnFailedSub). A moving hunter gets it on sub layers.
    boost_on = { carrier = "cIdle", first = function() return 0 end, back = true },
    boost_failed = { carrier = "cIdle", first = function() return 4 end, back = true },
}

-- Boost on by the chord. Pressing it while Boost is already on spends gauge to extend it, and the Boost
-- effect starts over either way.
local function switch_on(quiet)
    boost.request("BOOST", quiet)
    bracer.reignite()
end

function wp03.level(p)
    local level = WP.aura and p.handling:call(WP.aura) or AURA_NONE
    return math.max(0, math.min(3, (level or AURA_NONE) - AURA_NONE))
end

-- Quaternions are { x, y, z, w }. product(a, b) applies b first. rotation_matrix returns a via.mat4 whose rows
-- are the turned axes.
local function turned(q, v)
    local tx, ty, tz = 2 * (q.y * v.z - q.z * v.y), 2 * (q.z * v.x - q.x * v.z), 2 * (q.x * v.y - q.y * v.x)
    return Vector3f.new(v.x + q.w * tx + q.y * tz - q.z * ty, v.y + q.w * ty + q.z * tx - q.x * tz,
        v.z + q.w * tz + q.x * ty - q.y * tx)
end

local function product(a, b)
    return { x = a.w * b.x + a.x * b.w + a.y * b.z - a.z * b.y, y = a.w * b.y - a.x * b.z + a.y * b.w + a.z * b.x,
        z = a.w * b.z + a.x * b.y - a.y * b.x + a.z * b.w, w = a.w * b.w - a.x * b.x - a.y * b.y - a.z * b.z }
end

local function rotation_matrix(q)
    local m = ValueType.new(sdk.find_type_definition("via.mat4"))
    local x, y, z, w = q.x, q.y, q.z, q.w
    local cells = { 1 - 2 * (y * y + z * z), 2 * (x * y + w * z), 2 * (x * z - w * y), 0,
        2 * (x * y - w * z), 1 - 2 * (x * x + z * z), 2 * (y * z + w * x), 0,
        2 * (x * z + w * y), 2 * (y * z - w * x), 1 - 2 * (x * x + y * y), 0,
        0, 0, 0, 1 }
    for i, cell in ipairs(cells) do
        m:write_dword((i - 1) * 4, string.unpack("<I4", string.pack("<f", cell)))
    end

    return m
end

-- Peerless Multislash burst. Each monster the multislash hits gets one record (nearest joint, hit point in that
-- joint's space, effect angle), and the finisher sets off one delayed slash per record.
local records, pending = {}, nil

local function remember(info)
    local damage, joint = info:call(BURST.damage_data), info:call(BURST.near_joint)
    if not damage or not damage:get_type_definition():is_a("app.cDamageParamEm") then
        return
    end

    if not joint or joint:call(BURST.joint_valid) ~= true then
        return
    end

    local attack = info:call(BURST.attack_data)
    local angle = attack and attack:get_type_definition():is_a("app.cAttackParamPl") and attack:get_field("_HitEffectAngle")
    local q = joint:call(BURST.joint_rotation)

    -- ponytail: joint position and rotation instead of its matrix, which ignores a change of the monster's scale
    records[damage:get_field("UniqueIndex")] = { joint = joint:add_ref(), angle = angle and angle.z or 0.0,
        point = turned({ x = -q.x, y = -q.y, z = -q.z, w = q.w }, info:call(BURST.hit_position) - joint:call(BURST.joint_position)) }
end

-- True while the record's monster still exists, is set up and is not dead.
local function alive(index, record)
    local manager = sdk.get_managed_singleton("app.EnemyManager")
    local found = index ~= -1 and manager and manager:call(BURST.find_enemy, index)
    if not found then
        return false
    end

    local object, holder, browser = found:call(BURST.enemy_object), found:call(BURST.enemy_context), found:call(BURST.enemy_browser)
    local em = holder and holder:call(BURST.enemy)
    if not em or not object or not browser then
        return false
    end

    return object:call(BURST.valid) == true and record.joint:call(BURST.joint_valid) == true
        and em:call(BURST.enemy_flag, ENEMY_READY) == true and browser:call(BURST.enemy_spent) ~= true
end

local function shell_attach(shell)
    local list = shell:get_field("_MiniCompUpdator"):get_field("_MiniComponentsList")
    local items = list:get_field("_Array")

    for i = 0, list:get_field("_Count") - 1 do
        local part = items:get_element(i)
        if part and part:get_type_definition():is_a("app.mcShellAttach") then
            return part
        end
    end
end

-- One delayed slash. It is created at the recorded hit point, rolled and turned by the hit's effect angle, then
-- pinned to the joint. mcShellAttach only places a hit shell once, at its first update.
local function shoot(p, weapon, record, at)
    local roll = math.rad(data.burst.roll + 180 + data.burst.roll_spread * (math.random(2) == 1 and -1 or 1)) / 2
    local front = p.hunter:call(WP.object):call(WP.transform):call(WP.forward)
    local half = math.rad(record.angle) / 2
    local s = -math.sin(half)
    local q = product({ x = front.x * s, y = front.y * s, z = front.z * s, w = math.cos(half) },
        { x = 0, y = 0, z = math.sin(roll), w = math.cos(roll) })
    local info = sdk.create_instance("app.cShellShootingInfo"):add_ref()
    info:call(BURST.info_init)
    local start = ValueType.new(sdk.find_type_definition("System.Nullable`1<via.vec3>"))
    start:set_field("_HasValue", true)
    start:set_field("_Value", at)
    info:call(BURST.start_pos, start)
    local facing = ValueType.new(sdk.find_type_definition("System.Nullable`1<via.Quaternion>"))
    facing:write_byte(0x0, 1)

    for i, part in ipairs({ q.x, q.y, q.z, q.w }) do
        facing:write_dword(0x10 + (i - 1) * 4, string.unpack("<I4", string.pack("<f", part)))
    end

    info:call(BURST.start_rot, facing)
    local shell = weapon:call(BURST.create_shell, data.burst.shell + pending.phase, info, nil)
    local attach = shell and shell_attach(shell)
    if attach then
        attach:call(BURST.attach, record.joint, rotation_matrix(q))
    end
end

local function burst(p)
    local weapon = p.hunter:call(BURST.weapon)
    local points = {}

    for index, record in pairs(records) do
        if alive(index, record) then
            local at = record.joint:call(BURST.joint_position) + turned(record.joint:call(BURST.joint_rotation), record.point)
            points[#points + 1] = at

            if weapon then
                shoot(p, weapon, record, at)
            end
        end
    end

    for _, at in ipairs(points) do
        fx.play { path = data.burst.effect, position = at } -- PL_WP03_ADD_BOOST_RENZOKU, at every hit point
        sound.trigger(p.hunter, BURST_SOUND) -- ponytail: played from the hunter, not from the burst's own position
    end
end

local function phase_of(motion, frame)
    local index = 0

    for i, key in ipairs(motion.phase) do
        if frame >= key[1] then
            index = i - 1
        end
    end

    return math.min(index, 4)
end

local function update_burst(p, dt)
    local host = wp03.host
    local name = host and host.name

    -- while there are records, let the finisher's effects for the coming burst through
    if next(records) then
        core.guard("sequence filter", wp03.filter, p, BURST_FILTER[1], BURST_FILTER[2])
    end

    if pending then
        pending.time = pending.time + dt
        if pending.time > data.burst.delay + data.burst.interval then
            core.guard("multislash burst", burst, p)
            records, pending = {}, nil
        end
    elseif name == "renzoku_finish" then
        local trigger = data.motions[22].trigger
        if host.applied and not host.reserved and p.bank == data.bank and p.motion_id == 22 and trigger
            and p.frame >= trigger.ActionTrg1[1] then
            host.reserved = true
            pending = { phase = wp03.phase or 0, time = 0 }
        end
    elseif name ~= "renzoku" and not wp03.owed and next(records) then
        records = {} -- records only outlive the multislash for its finisher
    end
end

-- Makes the blade's hits share the body collision's hit ids, so a monster both shapes reach is struck once (the
-- beta's _UseBodyHitGroup). A collision takes its hit id when it is switched on, so this runs for the whole move.
-- ponytail: covers every grouped blade hit of the motion, which is all of them in the two motions that use it.
local sharing

local function share_hits(p)
    local host = wp03.host
    local m = host and (not host.applied or host.bank == data.bank) and data.motions[host.motion]
    local want = m ~= nil and m ~= false and m.body_group == true
    if want == (sharing ~= nil) then
        return
    end

    if sharing then
        pcall(sharing.call, sharing, BURST.own_groups) -- the weapon may be gone
        sharing = nil
        return
    end

    local weapon = p.hunter:call(BURST.weapon)
    local blade, body = weapon and weapon:call(BURST.weapon_hits), p.hunter:call(BURST.hunter_hits)
    if not blade or not body then
        return
    end

    blade:call(BURST.share_groups, body)
    sharing = blade:add_ref()
end

local function in_window(windows, flag, frame)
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

-- Returns the tracks of the motion being played, from the beta bank or the shared retail one.
local function tracks(p)
    if p.bank == data.bank then
        local m = data.motions[p.motion_id]
        -- the Offset Slash out of a Spirit Charge has its own cancel track
        local via = m and m.cancel_when and wp03.host and wp03.host.charged and m.cancel_when[VIA_CHARGE]
        return m, via or (m and m.cancel), m and m.flags
    elseif p.bank == data.main_bank then
        local w = data.retail_windows[p.motion_id]
        return w, w, w
    end
end

-- The stick's direction in world space (cHunterActionArg.InputWorldDir).
function wp03.input_dir(p)
    local context = WP.context and p.hunter:call(WP.context)
    local arg = context and WP.action_arg and context:call(WP.action_arg)
    return arg and WP.input_dir and arg:call(WP.input_dir) or nil
end

-- True while there is movement input from any device. The beta's actions pick their stick versions by the
-- same flag (cHunterActionArg.IsEnableInputWorldDir).
function wp03.steering(p)
    local context = WP.context and p.hunter:call(WP.context)
    local arg = context and WP.action_arg and context:call(WP.action_arg)
    return (arg ~= nil and WP.input_on ~= nil and arg:call(WP.input_on) == true) or core.stick(p)
end

-- How long ATTACK_SP has to be held to count as a long press (Wp03ActionParam._KijinChargePressTime).
function wp03.press_time(p)
    local ok, value = pcall(function()
        local param = p.handling:get_field("_ActionParam")
        return param:get_type_definition():is_a("app.user_data.Wp03ActionParam") and param:get_field("_KijinChargePressTime")
    end)

    return ok and type(value) == "number" and value or 0.2
end

-- Motion speed from the motion's keys: 1 before the first key, linear between keys, the last value after.
function wp03.speed_at(keys, frame)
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

-- During the multislash's hops the stick adds to the direction of travel. Retail's adjustMotionRootDelta lacks
-- that branch, so the same argument is changed before the method runs:
-- delta = (unit(delta) + unit(stick)) * min(|sum|, |delta|) * _MoveInputAddRate, on the ground plane.
local VEC3 = sdk.find_type_definition("via.vec3")

local function rush_move(args)
    local stick, back, p = wp03.rush or wp03.slide, wp03.back, core.player
    if not p or sdk.to_managed_object(args[2]):get_address() ~= p.hunter:get_address() then
        return
    end

    local x, z = sdk.get_native_field(args[3], VEC3, "x"), sdk.get_native_field(args[3], VEC3, "z")

    if back then
        -- the finisher scales its travel along the hunter's forward axis (_RootTransRate.z)
        local more = (back.rate - 1) * (x * back.axis.x + z * back.axis.z)
        sdk.set_native_field(args[3], VEC3, "x", x + more * back.axis.x)
        sdk.set_native_field(args[3], VEC3, "z", z + more * back.axis.z)
        return
    end

    if not stick then
        return
    end

    local length, tilt = math.sqrt(x * x + z * z), math.sqrt(stick.x * stick.x + stick.z * stick.z)
    if length < 1e-6 or tilt < 1e-6 then
        return
    end

    if not wp03.rush then
        -- Double Slash while aiming: the slide keeps its length and goes where the stick pointed at the start,
        -- whatever the hunter faces now
        sdk.set_native_field(args[3], VEC3, "x", stick.x / tilt * length)
        sdk.set_native_field(args[3], VEC3, "z", stick.z / tilt * length)
        return
    end

    local sx, sz = x / length + stick.x / tilt, z / length + stick.z / tilt
    local sum = math.sqrt(sx * sx + sz * sz)
    if sum < 1e-6 then
        return
    end

    local scale = math.min(sum, length) * RUSH_MOVE_RATE
    sdk.set_native_field(args[3], VEC3, "x", sx * scale)
    sdk.set_native_field(args[3], VEC3, "z", sz * scale)
end

-- Switches on a motion sequence filter, which gates tracks of the converted motions. Sets page 0 and its effect
-- page 1, or only the page given.
local filter_id

function wp03.filter(p, number, only)
    local manager = p.hunter:get_field("_MotionSequenceFilterManager")
    if not manager or not WP.add_filter then
        return
    end

    filter_id = filter_id or ValueType.new(sdk.find_type_definition("app.MOTION_SEQUENCE_FILTER_ID"))
    filter_id:set_field("FilterNo", number)

    for page = only or 0, only or 1 do
        filter_id:set_field("PageNo", page)
        manager:call(WP.add_filter, filter_id, false, 0)
    end
end

-- The status clears this every frame, so it has to be written every frame.
local rate

local function armor(p)
    local status = WP.status and p.hunter:call(WP.status)
    if not status or not WP.armor_rate then
        return
    end

    if not rate then
        rate = ValueType.new(sdk.find_type_definition("System.Nullable`1<System.Single>"))
        rate:set_field("_HasValue", true)
        rate:set_field("_Value", ARMOR_RATE)
    end

    status:call(WP.armor_rate, rate)
end

-- The Follow-up Crescent dash heads for the monster whose attack was offset.
local function dash_target(host)
    local target = host.target
    if target and WP.valid and target:call(WP.valid) == true then
        return core.position(target)
    end
end

local function mark(p, at, upcoming)
    local context = WP.context and p.hunter:call(WP.context)
    local arg = context and (upcoming and WP.next_arg and context:call(WP.next_arg) or WP.action_arg and context:call(WP.action_arg))
    if arg and WP.mark then
        arg:call(WP.mark, at)
    end
end

local function on_action(p, ...)
    for _, class in ipairs({ ... }) do
        local action = data.actions[class]
        if action and p.category == action[1] and p.index == action[2] then
            return true
        end
    end

    return false
end

-- Returns the retail Special Sheathe action if it is the current one.
local function sheathe_action(p)
    local action = WP.action_object and p.hunter:call(API.base_controller):call(WP.action_object)
    return action and action:get_type_definition():is_a("app.Wp03Action.cIaiWpOff") and action or nil
end

function wp03.start(p, name, from)
    local move = MOVES[name]
    local carrier = move and (move.carriers and move.carriers[wp03.level(p) + 1] or move.carrier)
    local action = carrier and data.actions[carrier]
    if not action then
        return false
    end

    if move.usage and not boost.available(move.usage) then
        return false
    end

    local same = p.category == action[1] and p.index == action[2] -- already on the carrier, so only the motion changes
    if not same and not core.request_action(p.hunter, action[1], action[2]) then
        return false
    end

    if move.usage then
        boost.request(move.usage)
        boost.events[#boost.events + 1] = { kind = "consume" }
    end

    wp03.host = { name = name, move = move, action = action, carrier = carrier, motion = move.first(p, from), applied = false,
        wait = 0, lost = 0, time = 0, rush = 0, edges = 0, parried = false, struck = false,
        source = { p.bank, p.motion_id } }

    if same then
        -- A hit that shook the camera switches the motions' own shakes off until the next action. A move started on
        -- the same carrier is no new action, so the flag is cleared here.
        core.guard("move start", function()
            local extend = WP.extend and p.hunter:call(WP.extend)
            if extend and extend:get_type_definition():is_a("app.HunterCharacter.cHunterExtendPlayer") then
                extend:set_field("_IsDisableMotSeqCameraShake", false)
            end
        end)
    end

    if name == "renzoku_finish" and WP.object and WP.forward then -- remember where the finisher started and which way it faced
        wp03.host.from = core.position(p.hunter)
        wp03.host.facing = p.hunter:call(WP.object):call(WP.transform):call(WP.forward)
    end

    return true
end

function wp03.stop()
    local host, p = wp03.host, core.player
    wp03.host = nil

    if host and host.applied and host.bank == data.bank and host.move.carrier == "cIaiWpOff" and p then
        core.guard("sheathe phase", function()
            local carrier = sheathe_action(p)
            if carrier and carrier:get_field("_Phase") == IAI_HELD then
                carrier:set_field("_Phase", IAI_LOOP)
            end
        end)
    end

    -- a gesture cut short before its trigger frame still switches Boost on
    if host and host.name == "boost_on" and not host.requested and boost.available("BOOST") then
        switch_on()
    end
end

-- Link motions from the beta's motion connect data. A motion that follows one of the listed motions is led in by
-- a link motion that plays to its end first. The game's setMotion does this, the layer call does not.
local function link_for(from_bank, from_id, bank, motion_id)
    local list = data.links and data.links[bank] and data.links[bank][motion_id]
    for _, link in ipairs(list or {}) do
        if link[1] == from_bank and link[2] == from_id and data.motions[link[3]] then
            return link
        end
    end
end

-- Changes the motion with the blend the beta's connect data gives. `from` is the motion it follows, when that
-- is not the one playing.
local function play(p, bank, motion_id, from)
    local link = link_for(from and from[1] or p.bank, from and from[2] or p.motion_id, bank, motion_id)
    wp03.link = link and { bank = bank, motion = motion_id, id = link[3], age = 0,
        blend = { link[4], link[5], link[6], link[7] } } or nil

    if link then
        bank, motion_id = data.bank, link[3]
    end

    local entry = bank == data.bank and data.motions[motion_id]
    local blend = entry and ((p.bank == data.bank and entry.blend_from and entry.blend_from[p.motion_id]) or entry.blend)
        or BLEND_BACK

    if API.change_motion_blend then
        p.layer:call(API.change_motion_blend, bank, motion_id, blend[1], blend[2], blend[3], blend[4])
    else
        p.layer:call(API.change_motion, bank, motion_id, blend[1])
    end
end

wp03.play = play

local function apply(p, host, bank, motion_id)
    if host.resume then -- a gesture taken over from the upper body continues at its frame
        p.layer:call(API.change_motion_blend, bank, motion_id, host.resume, 6.0, 1, 0)
        host.resume = nil
    else
        play(p, bank, motion_id, not host.applied and host.source or nil)
    end

    -- restarted on its own motion (Double Slash into Double Slash): the snapshot still shows the old run's late
    -- frame for one more frame, and nothing may be read from it
    host.stale = p.bank == bank and p.motion_id == motion_id and { frame = p.frame, age = 0 } or nil
    host.motion, host.bank, host.applied = motion_id, bank, true
end

-- When the link motion has played out, starts the motion it led to.
local function update_link(p)
    local link = wp03.link
    if not link then
        return
    end

    link.age = link.age + 1

    if p.bank == data.bank and p.motion_id == link.id then
        link.seen = true

        if p.frame >= data.motions[link.id].frames - 3 then
            wp03.link = nil
            local b = link.blend

            if API.change_motion_blend then
                p.layer:call(API.change_motion_blend, link.bank, link.motion, b[1], b[2], b[3], b[4])
            else
                p.layer:call(API.change_motion, link.bank, link.motion, b[1])
            end
        end
    elseif link.seen or link.age > 4 then
        wp03.link = nil -- something else took the layer
    end
end

-- The frame an action treats as the motion's end: its _MotionEnd key if it has one, else the last frame.
local function ends_at(m)
    return m.motion_end or m.frames
end

local function finished(p)
    local m = data.motions[p.motion_id]
    -- three frames early, so the carrier never sees its motion end at any frame rate
    return m and not m.loops and p.frame >= ends_at(m) - 3
end

-- Keeps the hosted motion on the carrier, advances chains and loops, and ends when the action moves on.
local function drive(p, host, dt)
    local on_carrier = p.category == host.action[1] and p.index == host.action[2]
    local move = host.move
    local carrier = on_carrier and move.carrier == "cIaiWpOff" and sheathe_action(p)
    if carrier then
        -- The beta counts the stance time (IAI_TIME) from the start of the move, so the carrier's own timer is set to
        -- what is left of it. The carrier is also kept out of its phases while a beta motion plays, because they put
        -- the stance's motions back and write the motion speed.
        local limit = IAI_TIME[host.name]
        carrier:set_field("_WaitTimer", limit and math.max(limit - host.time, 0.0) or 10.0)

        if not host.applied or host.bank == data.bank then
            carrier:set_field("_Phase", IAI_HELD)
        end
    end

    if not host.applied then
        if on_carrier then
            apply(p, host, data.bank, host.motion)

            if host.name == "down_sheathe" and host.way and WP.turn_to and WP.action_object then
                -- the beta's knockdown actions do not turn at the start, but the carrier would turn to the stick
                core.guard("knockdown sheathe turn", function()
                    local action = p.hunter:call(API.base_controller):call(WP.action_object)
                    if action then
                        action:call(WP.turn_to, host.way, 0.05, 0, 8)
                    end
                end)
            end
        else
            -- the game's own command table may have answered the same buttons first, so ask again for a few frames
            host.wait = host.wait + 1
            if host.wait <= 6 then
                core.request_action(p.hunter, host.action[1], host.action[2])
            end

            if host.wait > 30 then
                wp03.stop()
            end
        end

        return
    end

    if not on_carrier then
        -- The stance never ends by itself in the beta: its end goes to the Offset Slash. If the carrier ended anyway,
        -- the slash follows. Same for the multislash and its finisher.
        local from, name = host.motion, host.name

        if move.back and on_action(p, "cIdle", "cIdleTurn") then
            -- the idle action changed under the standing gesture, so continue it where it was
            host.action, host.lost = { p.category, p.index }, 0
            p.layer:call(API.change_motion_blend, data.bank, host.motion, host.frame or 0.0, 6.0, 1, 0)
            return
        end

        if move.back and host.frame and wp03.gesture_on
            and on_action(p, "cMove", "cMoveTurn", "cMoveStop", "cAimIdle", "cAimWalk", "cAimWalkStop") then
            -- the hunter walked off or entered Focus Mode during the standing gesture, so it continues on the sub layers
            local requested = host.requested
            host.requested = true
            wp03.stop()
            wp03.gesture_on(p, name, host.frame, requested)
            return
        end

        local sheathed, idle = data.actions.cIaiEnd, data.actions.cIdle
        local ended = (name == "boost_action" and sheathed ~= nil and p.category == sheathed[1] and p.index == sheathed[2])
            or ((name == "boost_action" or name == "renzoku") and idle ~= nil and p.category == idle[1]
                and p.index == idle[2])
        wp03.stop()

        if ended and name == "renzoku" then
            if not wp03.start(p, "renzoku_finish") then
                wp03.owed = 10
            end
        elseif ended then
            wp03.start(p, "finish", from)
        end

        return
    end

    if p.bank ~= host.bank then
        host.lost = host.lost + 1 -- a motion change shows up a frame late
        if host.lost > 2 then
            if move.loop or (carrier and host.bank == data.bank) then
                apply(p, host, data.bank, host.motion) -- the carrier put a motion of its own back
                host.lost = 0
            else
                wp03.stop()
            end
        end

        return
    end

    host.lost = 0

    if host.stale then
        host.stale.age = host.stale.age + 1
        if p.frame >= host.stale.frame and host.stale.age <= 3 then
            if move.keep then
                boost.keep = true
            end

            return
        end

        host.stale = nil
    end

    host.time = host.time + dt
    host.frame = p.frame
    -- the gesture's sound is sent from here because its motion's sound track is not heard
    local cue = GESTURE_SOUND[host.name]
    if cue and not host.sounded and host.bank == data.bank and p.frame >= cue[1] then
        host.sounded = true
        sound.trigger(p.hunter, cue[2])
    end

    if move.keep then
        boost.keep = true
    end

    if host.bank ~= data.bank then -- in the retail sheathe loop, which the carrier's timer ends
        if host.time >= (IAI_TIME[host.name] or 4.5) + 0.5 then -- the timer did not end it, so end it here
            local idle = data.actions.cIaiEnd
            if idle then
                core.request_action(p.hunter, idle[1], idle[2])
            end

            wp03.stop()
        end

        return
    end

    if finished(p) then
        local after = (move.next and move.next[p.motion_id]) or (move.loop and move.loop[p.motion_id])
        if after then
            if host.from and not host.rate then -- _TurnMoveRate.z = distance covered / _MotionMoveZ
                local way = core.position(p.hunter) - host.from
                way.y = 0
                host.rate = way:length() / FINISH_MOVE_Z
            end

            apply(p, host, data.bank, after)
        elseif move.loop and p.motion_id == host.motion then
            apply(p, host, data.bank, p.motion_id) -- stance loop
        elseif move.sheathe then
            -- hand the stance back to the carrier
            if carrier then
                carrier:set_field("_Phase", IAI_LOOP)
            end

            apply(p, host, data.main_bank, SHEATHE_LOOP)
        elseif move.back then
            local rest = wp03.rest[p.category * 1000 + p.index]
            if rest then
                play(p, rest[1], rest[2]) -- back to the stance's own motion
            else
                core.request_action(p.hunter, host.action[1], host.action[2])
            end

            wp03.stop()
        end
    end
end

-- The beta's Boost commands, expressed with the retail commands on the same buttons.
local function chord(p)
    -- Boost Action: ATTACK_SP_B held with ATTACK_00 and ATTACK_01 pressed, or the single keyboard key
    if (core.keep(p, "KEEP_ATTACK_SP_B") and core.command(p, "ATTACK_00_01")) or core.pressed("boost_action") then
        return true
    end

    -- ponytail: in Focus Mode the held button reports as the Focus Strike, so the pad's default buttons are read
    -- too (R1 held, Triangle and Circle down, one of them new). A rebound pad only works through the command path.
    local now, before = core.buttons or 0, wp03.buttons or 0
    return now & 1024 ~= 0 and now & 144 == 144 and before & 144 ~= 144
end

local function trigger_input(p)
    -- BOOST_TRIGGER is on the same button as ATTACK_SP_B. With ATTACK_SP held the game only reports the held pair.
    return core.command(p, "ATTACK_SP_B") or wp03.trigger_edge == true
end

local function phase_reached(motion, phase, frame)
    for _, key in ipairs(motion and motion.phase or {}) do
        if key[2] == phase and frame >= key[1] then
            return true
        end
    end

    return false
end

local function key_at(keys, frame)
    local now

    for _, key in ipairs(keys or {}) do
        if frame >= key[1] then
            now = key[2]
        end
    end

    return now
end

local function phase_now(motion, frame)
    return key_at(motion and motion.phase, frame)
end

-- The multislash always ends in its finisher, on Evade or when the slashes stop.
local function finish_renzoku(p, frame)
    wp03.phase = phase_of(data.motions[20], frame) -- how far the multislash got decides the finisher's strength
    return wp03.start(p, "renzoku_finish")
end

-- Which way the hunter lies, per downed action, for the Special Sheathe out of a knockdown.
-- ponytail: cDurationDamageEnd on the two sliding knockdowns is not read, and cEmShellWaterFlow is left out.
local FACE_DOWN = set("cDamageSlipBack", "cLandSmashFront", "cLandSmashLeft", "cLandSmashRight", "cDownFaceDownToMove",
    "cSmashMiddleFrontToStandUp", "cSmashMiddleLeftToStandUp", "cSmashMiddleRightToStandUp", "cSmashWallCrashLandBack",
    "cLandSmashHyper", "cDownFaceDownStandUp")

local FACE_UP = set("cDamageSlipFront", "cDamageSlipLeft", "cDamageSlipRight", "cLandSmashBack", "cDownFaceUpToMove",
    "cSmashMiddleBackToStandUp", "cSmashWallCrashLandFront", "cLandSmashUpper", "cLandSmashUpperReverse",
    "cDamageEx00Middle", "cDamageEx00LargeLand", "cDownFaceUpStandUp")

local FACE_BY_FLAG = set("cSmashSmallLandFront", "cSmashSmallLandBack", "cSmashSmallLandLeft", "cSmashSmallLandRight",
    "cSlipPullLand")
local common_actions

local function down_face(p)
    if not common_actions then
        common_actions = {}

        for class, id in pairs(data.actions) do
            if id[1] == 1 then
                common_actions[id[2]] = class
            end
        end
    end

    local class = common_actions[p.index]
    if not class then
        return nil
    end

    if FACE_DOWN[class] then
        return "down"
    end

    if FACE_UP[class] then
        return "up"
    end

    local function first_phase()
        local supporter = WP.hunter_motion and p.hunter:call(WP.hunter_motion)
        local seq = supporter and WP.base_seq and supporter:call(WP.base_seq)
        return seq ~= nil and WP.seq_phase ~= nil and seq:call(WP.seq_phase) == PHASE_1
    end

    if FACE_BY_FLAG[class] then
        return WP.table_flag and FROM_BACK and p.hunter:call(WP.table_flag, FROM_BACK) == true and "down" or "up"
    elseif class == "cSmashMiddleFaceDownSlideMove" then
        return first_phase() and "down" or "up"
    elseif class == "cSmashMiddleFaceUpSlideMove" then
        return first_phase() and "up" or "down"
    end
end

-- Asks the game for the downed motion's _DOWN_TO_ATTACK window and its pre-cancel window, using a copy of the
-- game's Guard cancel index with the slot changed.
local down_index

local function down_window(p)
    if down_index == nil then
        down_index = false
        local owner = sdk.find_type_definition("app.motion_track.WpCancelBase")
        local guard = owner and owner:get_field("CancelIndex_Guard")
        guard = guard and guard:get_data(nil)
        local kind = sdk.find_type_definition("app.ACTION_CANCEL_INDEX")
        if guard and kind and DOWN_SLOT then
            local index = ValueType.new(kind)

            for at = 0, 0x14, 4 do
                index:write_dword(at, guard:read_dword(at))
            end

            index:set_field("_CancelIndex", DOWN_SLOT)
            down_index = index
        end
    end

    if not down_index or not WP.cancel then
        return false, false
    end

    return p.hunter:call(WP.cancel, down_index, false) == true,
        WP.pre_cancel ~= nil and p.hunter:call(WP.pre_cancel, down_index) == true
end

-- ATTACK_SP_02 starts the move while the window is open. A press during the pre-cancel window is remembered.
local function knockdown(p)
    local face = p.drawn and p.category == 1 and down_face(p)
    local open, pre = false, false

    if face then
        open, pre = down_window(p)
        -- the beta's Long Sword stand-up motions keep the window open, the retail copies have no such track
        local _, cancel = tracks(p)
        open = open or in_window(cancel, "DOWN_TO_ATTACK", p.frame)
        pre = pre or in_window(cancel, "PRE_DOWN_TO_ATTACK", p.frame)
    end

    if (open or pre) and core.command(p, "ATTACK_SP_02") then
        wp03.down_latch = true
    end

    if not open and not pre then
        wp03.down_latch = false
    end

    if not (wp03.down_latch and open) then
        return false
    end

    wp03.down_latch = false
    -- the stick held behind the hunter picks the motion that gets up toward the back
    local forward = WP.object and p.hunter:call(WP.object):call(WP.transform):call(WP.forward)
    local way = core.stick(p) and wp03.input_dir(p)
    local back = way and forward and way:dot(forward) < 0
    if not wp03.start(p, "down_sheathe", (face == "up" and 52 or 50) + (back and 1 or 0)) then
        return false
    end

    wp03.host.way = forward
    return true
end

-- What the beta's command table and action classes add on top of the retail follow-ups.
local function rules(p, dt)
    local host = wp03.host
    if host and host.stale then
        return
    end

    local name = host and host.applied and host.name
    local _, cancel, flags = tracks(p)
    local frame = p.frame

    if name == "iai_instant" and not host.entered then
        -- the Instant starts with a body effect, whose sound is paired by name
        host.entered = true
        local e = data.burst and data.burst.instant
        if e and WP.object then
            fx.play { path = e.path, parent = p.hunter:call(WP.object):call(WP.transform), joint = e.joint,
                offset = e.offset, rotate = e.rotate, scale = e.scale }
            sound.trigger(p.hunter, INSTANT_SOUND)
        end
    end

    if name == "boost_on" then
        -- the motion's _ActionTrg1 switches Boost on, and the motion brings its own rumble
        wp03.no_sheathe = os.clock() + 0.1
        local trigger = p.bank == data.bank and data.motions[p.motion_id] and data.motions[p.motion_id].trigger
        if not host.requested and trigger and frame >= trigger.ActionTrg1[1] then
            host.requested = true

            if boost.available("BOOST") then
                switch_on(true)
            end
        end

        return
    end

    if name == "boost_failed" then
        wp03.no_sheathe = os.clock() + 0.1
        return
    end

    if name == "boost_action" then
        -- the stance drains stamina and ends in the Offset Slash when it runs out
        armor(p)
        local stamina = WP.stamina and WP.use_stamina and p.hunter:call(WP.stamina)
        if stamina then
            stamina:call(WP.use_stamina, STANCE_STAMINA)

            if WP.stamina_left and stamina:call(WP.stamina_left) <= 0 then
                return wp03.start(p, "finish", p.motion_id)
            end
        end

        -- the stick steers the dash and turns the standing stance
        if core.stick(p) and WP.turn and FRONT and WP.input_dir then
            local context = WP.context and p.hunter:call(WP.context)
            local arg = context and WP.action_arg and context:call(WP.action_arg)
            local way = arg and arg:call(WP.input_dir)
            if way and way:length() > 0.01 then
                p.hunter:call(WP.turn, way, STANCE_TURN * dt, FRONT)
            end
        end

        -- letting go of the stick settles into the standing stance for good
        if (p.motion_id == 11 or (p.motion_id == 10 and in_window(flags, "ActionFlag1", frame))) and not core.stick(p) then
            apply(p, host, data.bank, 14)
        end

        -- from PHASE_2 on: Offset Slash when ATTACK_SP_B is let go, or on ATTACK_01 in the cancel window
        local open = in_window(cancel, "BOOST_ACTION_FINISH", frame) or in_window(cancel, "All", frame)

        -- the keyboard's Boost Action key holds the stance like the pad's ATTACK_SP_B
        if phase_reached(data.motions[p.motion_id], "PHASE_2", frame)
            and (not (core.keep(p, "KEEP_ATTACK_SP_B") or core.held("boost_action"))
            or (open and core.command(p, "ATTACK_01"))) then
            return wp03.start(p, "finish", p.motion_id)
        end

        return
    end

    if (name == "renzoku" or name == "renzoku_finish") and WP.flag_on then
        for _, flag in ipairs(NO_SEIKRET) do
            p.hunter:call(WP.flag_on, flag)
        end
    end

    if name == "renzoku" then
        local m = data.motions[20]

        -- the motion change shows up a frame late
        if p.bank ~= data.bank then
            return
        end

        if in_window(cancel, "BOOST_RENZOKU_SLASH_FINISH", frame) and core.command(p, "DODGE") then
            return finish_renzoku(p, p.motion_id == 20 and frame or 0)
        end

        -- its first slash, a link motion (61 / 62), is still playing
        if p.motion_id ~= 20 then
            return
        end

        if in_window(flags, "ActionFlag1", frame) then
            -- used by the root motion hook this frame, which only takes the direction
            wp03.rush = wp03.input_dir(p)
        end

        -- the attack buttons must be pressed again every _RushInputTime to keep the multislash going
        local sp, at = core.keep(p, "KEEP_ATTACK_SP"), core.keep(p, "KEEP_ATTACK_00")

        if not host.missed and key_at(m.motion_phase, frame) == "PHASE_2" then
            if (sp and not host.sp) or (at and not host.at) then
                host.edges = host.edges + 1
            end

            host.rush = host.rush + dt
            if host.rush >= RUSH_TIME then
                -- uses the previous frame, so an _ActionTrg1 reached in this very update also ends the rush
                if host.edges < 1 then
                    host.missed = host.seen or frame
                end

                host.rush, host.edges = 0, 0
            end
        end

        host.sp, host.at, host.seen = sp, at, frame

        -- the motion counts as over at its _MotionEnd key, and the action's end leads into the finisher
        if frame >= ends_at(m) - 1 then
            return finish_renzoku(p, frame)
        end

        if host.missed then -- it ends at the motion's next _ActionTrg1
            for _, at in ipairs(m.trigger and m.trigger.ActionTrg1 or {}) do
                if at > host.missed and frame >= at then
                    return finish_renzoku(p, frame)
                end
            end
        end

        return
    end

    if name == "close_move" then
        -- The dash is armored and turns toward the offset monster. Its length comes from the motion's own track, which
        -- reads the marked position of the action argument.
        armor(p)

        if WP.on_status and HYPER_ARMOR then
            p.hunter:call(WP.on_status, HYPER_ARMOR)
        end

        local at = dash_target(host)
        if at then
            if frame < DASH_SCALE_FROM then
                mark(p, at, false)
            end

            local way = at - core.position(p.hunter)
            way.y = 0

            if not host.steered and WP.turn and FRONT and way:length() > 0.01 then
                way = way:normalized()
                local speed = in_window(flags, "ActionFlag2", frame) and FAST_TURN or HOMING_TURN
                p.hunter:call(WP.turn, way, speed * dt, FRONT)
                -- ponytail: once the hunter faces the target the beta lets the stick steer (30 deg/s). Here the stick only
                -- stops the homing.
                local facing = WP.object and p.hunter:call(WP.object):call(WP.transform):call(WP.forward)
                if facing and facing:dot(way) >= 0 and in_window(flags, "ActionFlag1", frame) and core.stick(p) then
                    host.steered = true
                end
            end
        end

        -- ATTACK_SP or ATTACK_00, remembered from the pre-cancel window
        if (core.command(p, "ATTACK_SP") or core.command(p, "ATTACK_00"))
            and (in_window(cancel, "Pre_CLOSE_SLASH", frame) or in_window(cancel, "CLOSE_SLASH", frame)) then
            host.slash = true
        end

        if host.slash and in_window(cancel, "CLOSE_SLASH", frame) then
            return wp03.start(p, "close_slash")
        end

        return
    end

    if name == "close_slash" and host.struck and in_window(flags, "ActionFlag1", frame) then
        return wp03.start(p, "close_hit") -- the slash connected
    end

    if name == "finish" then
        armor(p)

        if host.charged then
            core.guard("sequence filter", wp03.filter, p, VIA_CHARGE)
        end
    end

    if (name == "double_slash" or name == "renzoku_finish" or name == "down_sheathe") and host.bank == data.bank then
        -- the first phase of Double Slash and the knockdown sheathe, and the finisher's turn phase
        if name == "double_slash" and WP.on_status and STAMINA_STOP then
            p.hunter:call(WP.on_status, STAMINA_STOP) -- no stamina recovery while the slash plays
        end

        if name == "down_sheathe" and WP.is_aim and WP.aim_look and WP.context and in_window(flags, "ActionFlag2", frame) then
            local context = p.hunter:call(WP.context)
            if context and context:call(WP.is_aim) == true then
                p.hunter:call(WP.aim_look, AIM_TURN_RATE)
            end
        end

        if name == "renzoku_finish" and WP.flag_on then
            -- no pushing against other characters, because the dash goes through its target, and root motion stays level
            for _, flag in ipairs(FINISH_FLAGS) do
                p.hunter:call(WP.flag_on, flag)
            end
        end

        local now = name == "renzoku_finish" and p.bank == data.bank and data.motions[p.motion_id]
        if now and key_at(now.motion_phase, frame) == "PHASE_2" and WP.context and WP.camera_request and WP.camera_flag
            and NO_LOCKON then
            -- hold the lock-on camera off during the dash through the target and the slide back
            local request = p.hunter:call(WP.context):call(WP.camera_request)
            if request then
                request:call(WP.camera_flag, NO_LOCKON)
            end
        end

        if name == "renzoku_finish" and p.motion_id == 22 and host.from and host.rate then
            -- The turn phase slides the hunter back to where the finisher started. It keeps facing along the dash, the
            -- slide is scaled to the distance covered, and at _ActionTrg2 a phantom warp closes the rest (0.2 s) while the
            -- hunter turns back to its first facing (0.4 s).
            local way = core.position(p.hunter) - host.from
            way.y = 0

            if in_window(flags, "ActionFlag2", frame) and way:length() > 0.01 and WP.turn and FRONT then
                p.hunter:call(WP.turn, way:normalized(), FINISH_TURN_SPEED * dt, FRONT)
            end

            if in_window(flags, "ActionFlag3", frame) and WP.object and WP.forward then
                wp03.back = { rate = host.rate, axis = p.hunter:call(WP.object):call(WP.transform):call(WP.forward) }
            end

            local at = data.motions[22].trigger and data.motions[22].trigger.ActionTrg2
            if not host.returned and at and frame >= at[1] then
                host.returned = true

                core.guard("finisher return", function()
                    local turn = sdk.find_type_definition("System.Nullable`1<via.Quaternion>")
                    local option = sdk.find_type_definition("System.Nullable`1<ace.mcPhantomWarp.OPTION>")
                    local how = option and ValueType.new(option)
                    if WP.warp and turn and how and how.write_byte then
                        -- the option as the beta writes it (a Nullable<OPTION>, value at +4): TargetMode IGNORE_BLEND, with
                        -- ApplyMotionDiffPosition and ApplyMotionDiffRotation on
                        how:write_byte(0x0, 1)
                        how:write_byte(0x14, 1)
                        how:write_dword(0x18, 1)
                        how:write_dword(0x1c, 0x01010101)
                        p.hunter:call(WP.warp, host.from, ValueType.new(turn), 0.2, how)
                    end

                    local action = WP.turn_to and WP.action_object and p.hunter:call(API.base_controller):call(WP.action_object)
                    if action then
                        action:call(WP.turn_to, host.facing, 0.4, 0, 8)
                    end
                end)
            end
        end

        if name ~= "renzoku_finish" or p.motion_id == 22 then
            -- the motion speed is written every frame, with the Quick Sheathe rate during _ActionFlag1
            local skill = in_window(flags, "ActionFlag1", frame) and WP.skill and WP.sheathe_rate and p.hunter:call(WP.skill)
            wp03.speed_now = skill and skill:call(WP.sheathe_rate) or 1.0
        end

        local context = name == "double_slash" and WP.is_aim and WP.context and p.hunter:call(WP.context)
        if context and context:call(WP.is_aim) == true then
            -- Focus Mode: the hunter turns to where the stick pointed at the start, and the slide keeps that direction
            -- while the body turns to the aim.
            -- ponytail: the slide keeps that direction from the first frame, not only inside the _AimTurnRate window.
            local window = flags and flags.AimTurn and flags.AimTurn[1]

            if host.stick then
                if host.time < DOUBLE_SLASH_TURN and WP.turn and FRONT then
                    p.hunter:call(WP.turn, host.way, 360 * dt, FRONT)
                end

                if window and frame <= window[2] then
                    wp03.slide = host.way
                end
            elseif in_window(flags, "AimTurn", frame) then
                wp03.slide = host.way
            end

            -- ponytail: the beta also plays turning steps on the sub layers once the slashes are out
            if WP.aim_look and in_window(flags, "ActionFlag2", frame) then
                p.hunter:call(WP.aim_look, AIM_TURN_RATE)
            end
        end
    end

    -- Double Slash: ATTACK_01 in the Special Sheathe stance. The stance loop has no cancel keys of its own and
    -- keeps what the motion before it opened.
    local stance = on_action(p, "cIaiWpOff") and p.bank == data.main_bank and p.motion_id == SHEATHE_LOOP
    if (stance or in_window(cancel, "IAI_MOVE_WP_OFF_SLASH", frame)) and core.command(p, "ATTACK_01") then
        local stamina = WP.stamina and p.hunter:call(WP.stamina)
        if not stamina or not WP.stamina_left or stamina:call(WP.stamina_left) >= DOUBLE_SLASH_STAMINA then
            local way = wp03.steering(p) and wp03.input_dir(p)

            if not wp03.start(p, "double_slash") then
                return false
            end

            if stamina and WP.stamina_use then
                stamina:call(WP.stamina_use, DOUBLE_SLASH_STAMINA)
            end

            wp03.host.way = way or (WP.object and p.hunter:call(WP.object):call(WP.transform):call(WP.forward))
            wp03.host.stick = way ~= nil and way ~= false

            if way and WP.turn_to and WP.action_object then
                -- with the stick held, the hunter turns to it over _StartTurnTime
                core.guard("double slash turn", function()
                    local action = p.hunter:call(API.base_controller):call(WP.action_object)
                    if action then
                        action:call(WP.turn_to, way, DOUBLE_SLASH_TURN, 0, 8)
                    end
                end)
            end

            return true
        end
    end

    if not host and core.guard("knockdown sheathe", knockdown, p) then
        return true
    end

    -- Sheathed, on the keyboard's single key: request the game's draw and remember the key for that draw's Boost
    -- Action window.
    if not host and not p.drawn and p.category == 0 and SHEATHED_PLAIN[p.index] and core.pressed("boost_action") then
        if boost.available("ACTION") and core.request_action(p.hunter, DRAW[1], DRAW[2]) then
            wp03.draw_boost = os.clock() + 1.0
        end

        return
    end

    -- Boost Action from idle, moving and the Focus Mode stances. The beta keeps the cancel open in all of them, and
    -- the Focus Mode motions are not in the exported tables.
    if not host and not cancel and p.drawn and chord(p)
        and on_action(p, "cIdle", "cMove", "cMoveStop", "cMoveTurn", "cAimIdle", "cAimWalk", "cAimWalkStop") then
        if boost.available("ACTION") then
            return wp03.start(p, "boost_action")
        end

        return
    end

    -- Spirit Charge on the move uses blend trees that are not in the exported tables.
    -- ponytail: their Boost windows count as open once the charge is full, as in the standing charge loop.
    if not cancel and not host and on_action(p, "cKijinChargeWalk", "cKijinChargeWalkStop") and WP.charge
        and p.handling:call(WP.charge) == CHARGE_FULL then
        cancel, flags = WALK_CHARGE, WALK_CHARGE
    end

    if not cancel then
        return
    end

    -- Boost Action straight out of a draw. There is no cancel window: it takes the draw motion's _WpOnBoostAction
    -- track with ATTACK_00 and ATTACK_SP_B + ATTACK_01 held.
    local key = wp03.draw_boost ~= nil and os.clock() < wp03.draw_boost

    if not host and in_window(flags, "Basic02_WpOnBoostAction", frame) and boost.available("ACTION")
        and (key or (core.keep(p, "KEEP_ATTACK_00") and core.keep(p, "KEEP_ATTACK_SP_B") and core.keep(p, "KEEP_ATTACK_01"))) then
        wp03.draw_boost = nil
        return wp03.start(p, "boost_action")
    end

    -- Boost Action: an input in the pre-cancel window is remembered and fires when the cancel opens.
    if chord(p) and (in_window(cancel, "Pre_BoostAction", frame) or in_window(cancel, "BoostAction", frame)) then
        wp03.latched = true
    elseif not in_window(cancel, "Pre_BoostAction", frame) and not in_window(cancel, "BoostAction", frame) then
        wp03.latched = false
    end

    if wp03.latched and in_window(cancel, "BoostAction", frame) then
        wp03.latched = false

        if boost.available("ACTION") then
            return wp03.start(p, "boost_action")
        end
    end

    -- BOOST_TRIGGER inside a motion's trigger window is an input the gauge may refuse
    if in_window(flags, "Basic02_BoostTriggerTiming", frame) and trigger_input(p) then
        boost.input("BOOST_TRIGGER")
    end

    -- Boost Trigger: a successful Foresight Slash or a full Spirit Charge may switch Boost on
    local charging = on_action(p, "cKijinCharge", "cKijinChargeWalk", "cKijinChargeWalkStop")
    local earned = p.handling:get_field("IsMikiriSuccessed") == true

    if charging then
        earned = WP.charge ~= nil and p.handling:call(WP.charge) == CHARGE_FULL
    end

    if in_window(flags, "Basic02_BoostTriggerTiming", frame) and not boost.active and earned
        and boost.gauge >= boost.need() then
        wp03.window = true -- bracer.cue shows the sparkles while this is set

        if trigger_input(p) and boost.gauge >= boost.cost("BOOST_TRIGGER") then
            wp03.window = false -- no cue once the trigger succeeded
            boost.request("BOOST_TRIGGER")
            bracer.effect("PL_GAUNTLET_BOOST_TRIGGER")
            -- The flag lasts as long as the action that earned it. Only the charge actions hand it on to each other, so
            -- one earned by a Foresight does not reach the charge.
            wp03.triggered = charging
        end
    end

    -- Foresight Slash while boosted, after it succeeded: the red-level slash switches to its short motion and the
    -- other levels play their follow-through faster
    local foresight = not host and boost.active and on_action(p, "cMikiriSlash")
        and p.handling:get_field("IsMikiriSuccessed") == true
    if foresight and p.bank == data.main_bank then
        if p.motion_id == MIKIRI_RED then
            if in_window(flags, "ActionFlag1", frame) and data.motions[MIKIRI_SHORT] then
                play(p, data.bank, MIKIRI_SHORT)
            end
        else
            if in_window(flags, "ActionFlag2", frame) then
                wp03.speed_now = MIKIRI_SPEED
            end
        end
    end

    -- ponytail: the beta raises WP03_BOOST_RED_MIKIRI_SHORT from the red-level slash on. Here it counts from the
    -- short motion, because the retail motion's cancel windows are not exported.
    local red_short = foresight and p.bank == data.bank and p.motion_id == MIKIRI_SHORT
    wp03.red_short = red_short

    if red_short or (foresight and p.bank == data.main_bank and p.motion_id == MIKIRI_RED) then
        boost.keep = true -- Boost stays on while the red-level slash plays
    end

    if red_short then
        wp03.short_until = os.clock() + 0.2 -- for the Spirit Charge that may follow
    end

    -- ATTACK_SP_01 during the boosted Foresight Whirl Slash is remembered from the pre-cancel window on, and into
    -- the Spirit Charge that follows the short motion
    local sp01 = core.command(p, "ATTACK_SP_01") or (core.keep(p, "KEEP_ATTACK_SP") and core.command(p, "ATTACK_01"))
    local finish_open = in_window(cancel, "BOOST_ACTION_FINISH", frame)
    if foresight and sp01 and (finish_open or in_window(cancel, "Pre_BOOST_ACTION_FINISH", frame)) then
        wp03.pre_finish = true
    elseif not foresight and not charging then
        wp03.pre_finish = false
    end

    -- With that flag up the table's ATTACK_SP row to the Spirit Roundslash is off (refused in the request hook). A
    -- short press goes to the Roundslash and a long one to the Spirit Charge, which then starts in its loop, full.
    local held, was, need = wp03.sp_hold or 0, wp03.sp_was or 0, wp03.press_time(p)

    if not red_short then
        wp03.red_press, wp03.red_tap = false, false
    else
        if held > 0 and was == 0 then
            wp03.red_press = true
        end

        if held == 0 and was > 0 then
            wp03.red_tap, wp03.red_press = wp03.red_press and was < need, false
        end
    end

    if red_short and not (finish_open and (sp01 or wp03.pre_finish)) then
        if held >= need and in_window(cancel, "KIJIN_CHARGE", frame) then
            local charge = data.actions.cKijinCharge
            if charge and core.request_action(p.hunter, charge[1], charge[2]) then
                wp03.quick_charge = 30
            end

            return
        elseif wp03.red_tap and in_window(cancel, "KIJIN_SLASH", frame) then
            wp03.red_tap = false
            local round = data.actions.cKijinSlashRound
            if round and WP.renki and ROUND and p.handling:call(WP.renki, ROUND) == true then
                core.request_action(p.hunter, round[1], round[2])
            end

            return
        end
    end

    -- Offset Slash while boosted. From Spirit Charge: BOOST_TRIGGER, ATTACK_SP_01, or right after a Boost Trigger.
    -- From the boosted Foresight Whirl Slash: ATTACK_SP_01. From the charge after the short motion: the remembered
    -- input, at once.
    if not host and boost.active and ((charging and wp03.pre_finish) or (finish_open
        and ((charging and (wp03.triggered or trigger_input(p) or sp01)) or (foresight and (sp01 or wp03.pre_finish))))) then
        wp03.triggered, wp03.pre_finish = false, false

        if wp03.start(p, "finish") then
            wp03.host.charged = true
        end

        return
    end

    -- An Offset Slash from Spirit Charge that met no attack gets the retail ATTACK_SP rows instead of the
    -- multislash (held: Spirit Charge, tapped: Spirit Blade I)
    if name == "finish" and host.charged and not host.parried then
        local held, was, need = wp03.sp_hold or 0, wp03.sp_was or 0, wp03.press_time(p)
        local to = (held >= need and in_window(cancel, "KIJIN_CHARGE", frame) and data.actions.cKijinCharge)
            or (held == 0 and was > 0 and was < need and in_window(cancel, "KIJIN_SLASH", frame) and data.actions.cKijinSlash1)
        if to and core.request_action(p.hunter, to[1], to[2]) then
            return
        end
    end

    -- Peerless Multislash: ATTACK_SP. From the retail Spinning Crimson Slash it needs Boost. After an Offset Slash it
    -- is refused if the slash cleanly offset an attack, since the Follow-up Crescent Slash comes instead. After the
    -- Spirit Charge version it needs the slash to have met an attack.
    local pre, open = in_window(cancel, "Pre_BOOST_RENZOKU_SLASH", frame), in_window(cancel, "BOOST_RENZOKU_SLASH", frame)
    if (pre or open) and core.command(p, "ATTACK_SP") then
        wp03.multislash = true -- a press in the pre-cancel window is kept until the cancel opens
    elseif not pre and not open then
        wp03.multislash = false
    end

    if open and wp03.multislash then
        local allowed = name == "close_slash" or name == "close_hit"
            or (not host and boost.active and on_action(p, "cRedKijinSlashFinal"))

        if name == "finish" then
            allowed = host.parried ~= PARRY_SUCCESS

            if host.charged then
                allowed = host.parried == PARRY_HIT or host.parried == PARRY_RECOIL
            end
        end

        if allowed then
            wp03.multislash = false
            return wp03.start(p, "renzoku")
        end
    end

    -- Follow-up Crescent Slash: starts by itself once the Offset Slash has offset an attack
    if name == "finish" and host.parried == PARRY_SUCCESS and in_window(cancel, "CLOSE_MOVE", frame) then
        local target = WP.parry_target and p.handling:call(WP.parry_target)

        if not wp03.start(p, "close_move") then
            return false
        end

        if target then
            wp03.host.target = target:add_ref()
            core.guard("dash target", mark, p, core.position(target), true)
        end

        return true
    end

    if in_window(cancel, "IAI_KIJIN_SLASH2", frame) and core.command(p, "ATTACK_SP")
        and phase_now(data.motions[p.bank == data.bank and p.motion_id], frame) == "PHASE_2" then
        return wp03.start(p, "iai_instant")
    end
end

-- Starts a motion on one of the hunter's sub layers the way the game does (startLinkedMotion_HunterSubActionCore),
-- but with the motion given by id. A motion put on such a layer any other way stays frozen.
-- NO_GROUP is the group id the blend customizer skips, so it does not put a group's motion back.
local NO_GROUP = 0xFFFFFFFF
local SUB_MOTION = core.enum("app.HunterDef.MINI_COMPONENT_AFTER_ACTION", "SUB_MOTION")

local function sub_parts(p)
    if not (WP.hunter_motion and WP.customizer) then
        return nil
    end

    local ok, watcher = pcall(function() return p.hunter:get_field("_MiniComponents"):get_field("_SubMotion") end)
    if not ok or not watcher then
        return nil
    end

    return watcher, p.hunter:call(WP.hunter_motion), p.hunter:call(WP.customizer)
end

local function sub_layer(p, sub, add)
    return p.motion:call(API.layer, sub + (add and 8 or 3)) -- same mapping as mcSubMotionWatcher.convertMotionLayerIndex
end

-- Builds an ace.MOTION_SET_DETAIL from a motion's connect data, without which retail would cut to the motion.
-- It holds four Nullable values (start frame, interpolation frames, mode, curve), each a flag with its value
-- four bytes after it.
local DETAIL = sdk.find_type_definition("ace.MOTION_SET_DETAIL")

local function motion_detail(c, start)
    local detail = ValueType.new(DETAIL)
    detail:write_byte(0x0, 1)
    detail:write_dword(0x4, string.unpack("<I4", string.pack("<f", start or c.start)))

    for i, value in ipairs({ c.frames, c.mode, c.curve }) do
        detail:write_byte(i * 8, 1)
        detail:write_dword(i * 8 + 4, value)
    end

    return detail
end

-- o: add (additive motion), moving (blend rate while the hunter moves), speed (how fast that rate is reached),
-- forced (full from the first frame), connect (the motion's connect data), start (frame to start from)
local function sub_motion(p, sub, bank, motion, o)
    if not (API.layer and WP.blend_mode and WP.blend_rate and WP.set_motion and WP.watch_layers and WP.watch_begin
        and WP.watch_start and WP.custom_start and WP.activate and WP.rates_new and SUB_MOTION) then
        return false
    end

    local watcher, supporter, customizer = sub_parts(p)
    local layer = watcher and sub < watcher:call(WP.watch_layers) and sub_layer(p, sub, o.add)
    if not layer or not supporter or not customizer then
        return false
    end

    local mode, id = o.add and 1 or 0, bank << 12 | motion -- a motion set id, as ace.MotionUtil builds it
    local c = o.connect or {}

    local made, info, custom = pcall(function()
        local linked = sdk.create_managed_array("System.UInt32", 1):add_ref()
        linked:write_dword(0x20, id) -- its one element
        local info = sdk.create_instance("app.mcSubMotionWatcher.cRegisterInfo"):add_ref()

        for field, value in pairs({ _MotionGroupSetID = NO_GROUP, _LinkMotionSetIDList = linked, _BaseBlendRate = 1.0,
            _FadeOutFrame = c.fade_out or 0, _FadeInFrame = c.fade_in or 0, _ToEmptyFrame = c.to_empty or 10,
            _OverwriteDir = -1 }) do
            info:set_field(field, value)
        end

        local rates = sdk.create_instance("app.HUNTER_MOVING_BLEND_RATE"):add_ref()
        rates:call(WP.rates_new, o.moving)
        local custom = sdk.create_instance("app.cHunterSubMotionWatcherCustomizer.cRegisterInfo"):add_ref()

        for field, value in pairs({ BlendRate = 1.0, BlendRateMoveSpeed = o.speed, MovingBlendRate = rates,
            NormalMotionGroupSetID = NO_GROUP, ObserveActionChange = false, BlendZeroStartWhenMotionEmpty = true,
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
        layer:call(WP.blend_mode, mode)
        layer:call(WP.blend_rate, 1.0)
        watcher:call(WP.watch_begin, sub, mode)

        if c.frames and WP.set_motion_ex and DETAIL then
            supporter:call(WP.set_motion_ex, id, motion_detail(c, o.start), sub + (o.add and 8 or 3))
        else
            supporter:call(WP.set_motion, id, sub + (o.add and 8 or 3))
        end

        p.hunter:call(WP.activate, SUB_MOTION)
        watcher:call(WP.watch_start, sub, info)
        customizer:call(WP.custom_start, sub, custom)
    end)

    if not started then -- a layer left with a motion nothing runs would freeze that part of the body
        core.fail("sub motion", err)
        pcall(layer.call, layer, WP.blend_rate, 0.0)
        return false
    end

    return true
end

-- Called three frames after sub_motion. If the layer did not take the motion, sets it plainly.
local function sub_ensure(p, sub, bank, motion, add)
    local _, supporter = sub_parts(p)
    local layer = supporter and sub_layer(p, sub, add)
    if layer and not (layer:call(API.layer_bank) == bank and layer:call(API.layer_motion) == motion) then
        supporter:call(WP.set_motion, bank << 12 | motion, sub + (add and 8 or 3))
    end
end

-- Ends a sub layer's motion early, blending to the empty motion over 10 frames, if it is still the one given.
local function sub_end(p, sub, bank, motion, add)
    local watcher = WP.watch_finish and sub_parts(p)
    local layer = watcher and sub_layer(p, sub, add)
    if layer and layer:call(API.layer_bank) == bank and layer:call(API.layer_motion) == motion then
        watcher:call(WP.watch_finish, sub)
    end
end

-- Scales a running sub layer through the customizer's external blend rate. The game resets it at the next start.
local function sub_rate(p, sub, rate)
    local _, _, customizer = sub_parts(p)
    if customizer and WP.custom_external then
        customizer:call(WP.custom_external, sub, rate)
    end
end

-- The Boost gestures of a hunter with the weapon sheathed. One animation plays on the left arm, the head and the
-- right arm as three masked copies, plus an additive one on the body and legs, each on its own sub layer. While
-- the hunter moves, the motion's _OverwriteMovingBlendRate keys fade it out.
local function sheathed(p, name, requested)
    local set = data.sheathed and data.sheathed[name]
    if not set then
        return false
    end

    for i, part in ipairs(set.layers) do
        local ok = sub_motion(p, i - 1, data.sheathed.bank, part.motion,
            { add = part.add, moving = 1.0, speed = 1.0, forced = true, connect = part.connect })
        if not ok and i == 1 then
            return false
        end
    end

    wp03.sheathed = { name = name, set = set, bank = data.sheathed.bank, frame = 0, time = 0, rate = 1.0, ticks = 0,
        requested = requested, sounded = set.sound == nil }
    return true
end

local function update_sheathed(p, dt)
    local s = wp03.sheathed
    if not s then
        return
    end

    local set = s.set
    s.time, s.ticks = s.time + dt, s.ticks + 1
    s.frame = math.min(s.frame + dt * 60, set.frames)
    if s.name == "boost_on" and not s.requested and set.trigger and s.frame >= set.trigger then
        s.requested = true -- the motion's _ActionTrg1 switches Boost on

        if boost.available("BOOST") then
            switch_on(true)
        end
    end

    if not s.sounded and s.frame >= set.sound[1] then
        s.sounded = true -- the motion's own sound track
        sound.trigger(p.hunter, set.sound[2])
    end

    if s.ticks == 3 then
        for i, part in ipairs(set.layers) do
            sub_ensure(p, i - 1, s.bank, part.motion, part.add)
        end
    end

    if set.fade and s.frame > set.fade[1] and core.stick(p) then
        s.rate = math.min(s.rate, math.max(0, (set.fade[2] - s.frame) / (set.fade[2] - set.fade[1])))
    end

    if p.drawn or s.rate <= 0 or s.frame >= set.frames - 1 or not (p.category == 0 and SHEATHED_PLAIN[p.index]) then
        wp03.sheathed = nil

        for i, part in ipairs(set.layers) do
            sub_end(p, i - 1, s.bank, part.motion, part.add)
        end

        -- a gesture cut short before its trigger frame still switches Boost on
        if s.name == "boost_on" and not s.requested and boost.available("BOOST") then
            switch_on()
        end
    elseif s.rate < 1 then
        for i in ipairs(set.layers) do
            sub_rate(p, i - 1, s.rate)
        end
    end
end

local function aiming(p) -- Focus Mode
    return WP.is_aim ~= nil and WP.context ~= nil and p.hunter:call(WP.context):call(WP.is_aim) == true
end

-- The Boost gestures of a hunter with the weapon drawn. The upper body copy plays on sub layer 0, and the whole
-- body copy (the motion before it) on sub layer 1, which shows on a standing hunter. `from` continues a gesture
-- taken over from the standing version at that version's frame.
local function gesture(p, name, from, requested)
    local upper = UPPER[name]
    local m = data.motions[upper]
    if not m then
        return false
    end

    if on_action(p, "cWpMoveOff") then -- the sheathe the dash button started gives way to the gesture
        local move = data.actions.cMove
        if move then
            core.request_action(p.hunter, move[1], move[2])
        end
    end

    local connect = data.gesture_connect or {}

    if not sub_motion(p, 0, data.bank, upper,
        { moving = 1.0, speed = 1.0, forced = true, connect = connect[upper], start = from }) then
        return false
    end

    sub_motion(p, 1, data.bank, upper - 1, { moving = 0.0, speed = 2.0, connect = connect[upper - 1], start = from })
    local cue = GESTURE_SOUND[name]

    wp03.gesture = { name = name, motion = upper, frame = from or 0, time = 0, rate = 1.0, ticks = 0,
        requested = requested, sounded = cue == nil or (from ~= nil and from >= cue[1]) }
    return true
end

wp03.gesture_on = gesture

local function gesture_off(p, g)
    wp03.gesture = nil
    sub_end(p, 0, data.bank, g.motion)
    sub_end(p, 1, data.bank, g.motion - 1)
end

local function update_gesture(p, dt)
    local g = wp03.gesture
    if not g then
        return
    end

    local m = data.motions[g.motion]
    g.time, g.ticks = g.time + dt, g.ticks + 1
    g.frame = math.min(g.frame + dt * 60, m.frames)
    local frame = g.frame
    wp03.no_sheathe = os.clock() + 0.1

    if not g.sounded and frame >= GESTURE_SOUND[g.name][1] then
        g.sounded = true -- the motion's own sound track
        sound.trigger(p.hunter, GESTURE_SOUND[g.name][2])
    end

    if g.ticks == 3 then
        sub_ensure(p, 0, data.bank, g.motion)
        sub_ensure(p, 1, data.bank, g.motion - 1)
    end

    if g.name == "boost_on" and not g.requested and m.trigger and frame >= m.trigger.ActionTrg1[1] then
        g.requested = true -- the motion's _ActionTrg1 switches Boost on

        if boost.available("BOOST") then
            switch_on(true)
        end
    end

    -- the hunter has stopped, so the gesture continues as the standing version from the same frame. Not in Focus
    -- Mode, where the base action stays the aiming stance.
    if not wp03.host and p.drawn and MOVES[g.name] and frame < m.frames - 20 and on_action(p, "cIdle", "cIdleTurn") then
        gesture_off(p, g)

        if wp03.start(p, g.name) then
            wp03.host.requested, wp03.host.resume, wp03.host.sounded = g.requested, frame, g.sounded
        elseif g.name == "boost_on" and not g.requested and boost.available("BOOST") then
            switch_on()
        end

        return
    end

    -- from GESTURE_FADE on, a moving hunter drops the gesture
    if frame >= GESTURE_FADE and on_action(p, "cMove", "cMoveTurn", "cAimWalk") then
        g.rate = math.max(0, g.rate - 2.0 * dt)
        sub_rate(p, 0, g.rate)
    end

    -- in Focus Mode the beta's sub action table leaves for cAimStart once the motion is in PHASE_1
    local aim = aiming(p)

    local plain = on_action(p, "cIdle", "cIdleTurn", "cMove", "cMoveStop", "cMoveTurn", "cWpMoveOff", "cAimIdle",
        "cAimWalk", "cAimWalkStop")
    local over = not p.drawn or wp03.host ~= nil or g.rate <= 0 or frame >= m.frames - 1
        or (aim and phase_now(m, frame) == "PHASE_1") or not plain
    if over then
        gesture_off(p, g)

        -- a gesture cut short before its trigger frame still switches Boost on
        if g.name == "boost_on" and not g.requested and boost.available("BOOST") then
            switch_on()
        end

        -- the aiming pose is a sub action too, so it has to be requested again
        if aim and plain and p.drawn and not wp03.host then
            core.request_sub(p.hunter, "app.WpCommonSubAction.SetID", "AIM_START")
        end
    end
end

-- Boost on (the beta's BOOST_ONOFF_TRIGGER command).
local function boost_on(p)
    if not core.pressed("boost_toggle") then
        return
    end

    wp03.no_sheathe = os.clock() + 0.3 -- one of the two buttons is the game's dash, which would sheathe
    local _, _, flags = tracks(p)
    if in_window(flags, "Basic02_BoostOnDisableInAction", p.frame) then
        return
    end

    boost.input("BOOST")

    -- The dash button usually lands a moment before the other and starts a sheathe, which the beta's table cancels
    -- into the gesture.
    if not p.drawn and p.category == 0 and SHEATHED_PLAIN[p.index] then -- weapon sheathed, standing or moving
        if wp03.sheathed then
            return
        end

        if boost.available("BOOST") and not sheathed(p, "boost_on") then
            switch_on()
        end

        return
    end

    local free = not wp03.host and not wp03.gesture and p.drawn
    local standing = free and on_action(p, "cIdle", "cIdleTurn", "cWpOff", "cWpDodgeOff")

    -- Focus Mode counts as moving: the base action goes straight back into the aiming stance and the sub layers
    -- keep the gesture
    local moving = free and on_action(p, "cMove", "cMoveStop", "cMoveTurn", "cWpMoveOff", "cAimIdle", "cAimWalk",
        "cAimWalkStop")

    if boost.available("BOOST") then
        if standing and wp03.start(p, "boost_on") then
            return
        end

        if moving and gesture(p, "boost_on") then
            return
        end

        switch_on()
    elseif not boost.active then -- not available and not boosted: the failed gesture
        if standing then
            wp03.start(p, "boost_failed")
        elseif moving then
            gesture(p, "boost_failed")
        end
    end
end

function wp03.update(p, dt)
    if p.weapon ~= TACHI then
        if wp03.host then
            wp03.stop()
        end

        core.guard("hit groups", share_hits, p)
        return
    end

    if not on_action(p, "cMikiriSlash", "cKijinCharge", "cKijinChargeWalk", "cKijinChargeWalkStop") then
        wp03.triggered = false
    end

    if not on_action(p, "cMikiriSlash") then
        wp03.red_press, wp03.red_tap = false, false
    end

    wp03.red_short = false
    local aura = WP.aura and p.handling:call(WP.aura)

    if aura == RED and wp03.aura ~= RED then
        wp03.red_parries = 0
    end

    wp03.aura = aura

    if not wp03.ready or not core.same(wp03.motion, p.motion) then
        wp03.ready = core.attach_bank(p.motion, data.resource.bank)
        wp03.motion = p.motion
        wp03.boosted = boost.active -- a new hunter has no Boost that just ran out

        if not wp03.ready then
            return
        end
    end

    if not wp03.host and p.drawn and p.bank ~= data.bank and on_action(p, "cIdle", "cAimIdle") then
        wp03.rest[p.category * 1000 + p.index] = { p.bank, p.motion_id }
    end

    if wp03.mikiri then
        wp03.mikiri = nil
        sound.parameter(MIKIRI_PARAMETER[1], MIKIRI_PARAMETER[2], MIKIRI_PARAMETER[3], MIKIRI_PARAMETER[4])
    end

    if wp03.instant then
        local list = p.handling:get_field("_IaiDelayHitInfo")
        if not list or list:call("get_Count") == 0 then
            wp03.instant = false
        end
    end

    if wp03.owed then -- the multislash's carrier ended before the finisher could be requested
        wp03.owed = wp03.owed > 1 and wp03.owed - 1 or nil

        if not wp03.host and on_action(p, "cIdle", "cMove") and wp03.start(p, "renzoku_finish") then
            wp03.owed = nil
        end
    end

    if wp03.host then
        drive(p, wp03.host, dt)
    end

    local loop = wp03.charge_loop
    if loop then -- the full Spirit Charge after the short Foresight: its loop motion, led in by the link motion
        loop.tries = loop.tries - 1

        if on_action(p, "cKijinCharge") then
            local bank, id = loop.motion >> 12, loop.motion & 0xFFF
            local link = link_for(data.bank, MIKIRI_SHORT, bank, id)
            if not ((p.bank == bank and p.motion_id == id) or (link and p.bank == data.bank and p.motion_id == link[3])) then
                play(p, bank, id, { data.bank, MIKIRI_SHORT }) -- the start motion won, so the loop comes a frame late
            end

            wp03.charge_loop = nil
        elseif loop.tries <= 0 then
            wp03.charge_loop = nil
        end
    end

    -- a retail action started a motion that the beta leads into with a link motion (after the short Foresight)
    local last = wp03.last
    if last and not wp03.link and not wp03.host and (last[1] ~= p.bank or last[2] ~= p.motion_id) and p.frame < 4
        and link_for(last[1], last[2], p.bank, p.motion_id) then
        play(p, p.bank, p.motion_id, last)
    end

    wp03.last = { p.bank, p.motion_id }
    update_link(p)
    core.guard("gesture", update_gesture, p, dt)
    core.guard("sheathed gesture", update_sheathed, p, dt)
    local entry = tracks(p)
    wp03.sp_was = wp03.sp_hold or 0
    wp03.sp_hold = core.keep(p, "KEEP_ATTACK_SP") and wp03.sp_was + dt or 0

    if wp03.quick_charge then -- waits for the hook on the charge's doEnter
        wp03.quick_charge = wp03.quick_charge > 1 and wp03.quick_charge - 1 or nil
    end

    -- tracks the beta plays only while boosted, on motions both games have (Crimson Slash II and III)
    local boosted = boost.active and p.bank == data.main_bank and data.boosted[p.motion_id] or nil
    if boosted and boosted.when == "foresight"
        and not (on_action(p, "cMikiriSlash") and p.handling:get_field("IsMikiriSuccessed") == true) then
        boosted = nil
    end

    bracer.tracks(p, (p.bank == data.bank and entry) or boosted or nil,
        wp03.host and wp03.host.charged and VIA_FILTERS or nil)
    local sounds = p.bank == data.bank and EFFECT_SOUNDS[p.motion_id] or nil
    local from = (sounds and sounds == wp03.heard and p.frame >= wp03.heard_at - 10) and wp03.heard_at or -1

    for _, s in ipairs(sounds or {}) do
        if s[1] > from and s[1] <= p.frame then
            sound.trigger(p.hunter, s[2])
        end
    end

    wp03.heard, wp03.heard_at = sounds, math.max(p.frame, from)

    for _, span in ipairs(entry and entry.timer_rate or {}) do
        if p.frame >= span[1] and p.frame <= span[2] then
            boost.motion_rate = span[3]
        end
    end

    if boost.active and p.bank == data.main_bank and RED_SLASH[p.motion_id] then
        boost.keep = true
    end

    local held = core.keep(p, "KEEP_ATTACK_SP_B") or core.keep(p, "KEEP_ATTACK_SP_SP_B")
    wp03.trigger_edge, wp03.trigger_held = held and not wp03.trigger_held, held
    -- the chord lasts from both buttons down until both are released, plus a moment (see camera_commands)
    local pad = core.cfg.pad_boost_toggle or 0
    local down = (core.buttons or 0) & pad
    if pad ~= 0 and (down == pad or (wp03.chord and down ~= 0)) then
        wp03.chord = os.clock() + 0.3
    end

    if wp03.chord and os.clock() > wp03.chord then
        wp03.chord = nil
    end

    boost_on(p)

    -- When Boost runs out, a hunter in a plain stance with the weapon drawn waves the bracer off. It is a sub action,
    -- so it interrupts nothing. The beta does not play it in Focus Mode.
    if wp03.boosted and not boost.active and not p.halt and not wp03.host and not wp03.gesture and p.drawn
        and not aiming(p) and on_action(p, "cIdle", "cIdleTurn", "cMove", "cMoveStop", "cMoveTurn") then
        gesture(p, "boost_off")
    elseif wp03.boosted and not boost.active and not p.halt and not wp03.sheathed and not p.drawn
        and p.category == 0 and SHEATHED_PLAIN[p.index] then
        sheathed(p, "boost_off")
    end

    wp03.boosted = boost.active
    wp03.rush, wp03.slide, wp03.back = nil, nil, nil
    wp03.window, wp03.speed_now = false, boosted and boosted.speed and wp03.speed_at(boosted.speed, p.frame) or nil
    local asked = chord(p) -- the Boost Action command is an input the gauge may refuse
    if asked and not wp03.asked then
        boost.input("ACTION")
    end

    wp03.asked = asked
    rules(p, dt)

    if WP.motion_speed and (wp03.speed_now or wp03.sped) then -- the beta writes the motion speed every frame
        p.hunter:call(WP.motion_speed, wp03.speed_now or 1.0)
        wp03.sped = wp03.speed_now ~= nil
    end

    wp03.buttons = core.buttons or 0
    bracer.cue(wp03.window, p.hunter)
    core.guard("hit groups", share_hits, p)
    update_burst(p, dt)
end

-- A successful offset with Offset Slash raises the spirit level. The beta does this from onParrySuccess on HIT
-- and SUCCESS, and from onParryHit on RECOIL.
local function parried(args, states)
    local host, p = wp03.host, core.player
    if not host or host.name ~= "finish" or not p or not states[sdk.to_int64(args[3]) & 0xFFFFFFFF] then
        return
    end

    if sdk.to_managed_object(args[2]):get_address() ~= p.handling:get_address() then
        return
    end

    local state = sdk.to_int64(args[3]) & 0xFFFFFFFF
    local first = not host.parried
    host.parried = (state == PARRY_SUCCESS or not host.parried) and state or host.parried

    if not first then
        return
    end

    core.guard("offset reward", function()
        if not WP.aura then
            return
        end

        if p.handling:call(WP.aura) ~= RED then
            if WP.add_aura then
                p.handling:call(WP.add_aura)
                p.handling:set_field("_IsAuraStop", true) -- the new level's gauge holds for _AuraStopTime
            end
        elseif WP.aura_gauge and WP.holder_add then
            -- at red the spirit gauge is topped up instead, less each time while the level lasts
            local amount = RED_RECOVER[math.min(wp03.red_parries, 3) + 1]
            wp03.red_parries = wp03.red_parries + 1
            local gauge = p.handling:call(WP.aura_gauge)
            if gauge and amount > 0 then
                gauge:call(WP.holder_add, amount, false)
            end
        end
    end)
end

-- A hit of the Instant is kept for the delayed slashes like an Iai Spirit Slash's own, and those start once the
-- counter succeeded.
-- ponytail: the beta leaves out hits whose damage object has flag bit 14 set. That flag is not read here.
local function instant_hit(p, hit)
    local wp = p.handling
    local list = wp:get_field("_IaiDelayHitInfo")

    -- the game's own handler turned the hit down
    if not list or wp:get_field("_IsHit") ~= true then
        return
    end

    if list:call("get_Count") == hit.count then
        local record = wp:call(WP.delay_info, hit.info, true)
        if record then
            list:call("Add", record)
            wp03.instant = true -- these take the stronger delayed slashes
        end
    end

    if wp:get_field("IsIaiKijinSlashHitted") ~= true then
        wp:set_field("IsIaiKijinSlashHitted", true)

        if wp:get_field("IsIaiKijinMikiriSuccessed") == true and WP.iai_success then
            wp:call(WP.iai_success)
        end
    end
end

function wp03.late(p)
    if p.weapon == TACHI then
        bracer.late(p, p.bank == data.bank and data.motions[p.motion_id] or nil)
    end
end

-- Spirit Charge after the short red Foresight starts in its loop at charge speed type 3. Retail's doEnter takes
-- the speed type from the combo level when one is set, so that is given to it for the call. The loop motion is
-- put on from the next update, because a motion set inside the hook loses to the one doEnter asked for.
local function mine(p, action)
    local owner = WP.action_owner and action:call(WP.action_owner)
    return owner ~= nil and owner:get_address() == p.hunter:get_address()
end

local function quick_charge_enter(p, action)
    if not mine(p, action) or not WP.combo_lv or not WP.set_combo_lv or not COMBO_THIRD then
        return nil
    end

    local before = p.handling:call(WP.combo_lv)
    p.handling:call(WP.set_combo_lv, COMBO_THIRD)
    return before
end

local function quick_charge_entered(p, action, before)
    p.handling:call(WP.set_combo_lv, before)
    action:set_field("_Phase", 1)
    -- the loop replaces the start motion that retail's doEnter has just put on, and the next update checks that
    -- it stayed
    play(p, CHARGE_LOOP >> 12, CHARGE_LOOP & 0xFFF, { data.bank, MIKIRI_SHORT })
    wp03.charge_loop = { motion = CHARGE_LOOP, tries = 3 }
end

-- After the short Foresight the beta starts the charge's two upper body motions at blend rate 0 and never adds
-- the KijinChargeStart filter.
local DETAIL = sdk.find_type_definition("app.HUNTER_MOTION_SUB_SET_DETAIL")

local function quiet_sub_start(args)
    sdk.set_native_field(args[3], DETAIL, "<BlendRate>k__BackingField", 0.0)
    sdk.set_native_field(args[3], DETAIL, "<BlendZeroStartWhenMotionEmpty>k__BackingField", true)
end

-- The retail sub action adds that filter when it enters and on every update, so it is taken out again here.
-- Filter words are indexed [layer, page] and the bit is the filter number.
local start_filter

local function drop_charge_start(p)
    if start_filter == nil then
        start_filter = false
        local owner = sdk.find_type_definition("app.Wp03_MotSeqFilter")
        local field = owner and owner:get_field("KijinChargeStart")
        local id = field and field:get_data(nil)
        if id then
            start_filter = { page = id:get_field("PageNo"), bit = 1 << id:get_field("FilterNo") }
        end
    end

    local manager = start_filter and p.hunter:get_field("_MotionSequenceFilterManager")
    local words = manager and manager:get_field("_Filters")
    if not words then
        return
    end

    local at = 0x20 + 4 * start_filter.page
    local now = words:read_dword(at)
    if now & start_filter.bit == 0 then
        return
    end

    words:write_dword(at, now & ~start_filter.bit)

    if WP.apply_filter and manager:get_field("_IsAfterApply") == true then
        manager:call(WP.apply_filter, 0)
    end
end

-- Button guide: returns the guide id of what is being played when it is not the carrier's own. A second value
-- is a state's id, raised as a program call on top of the move's own id like the game does for its own states.
wp03.guide_rules = data.guide
wp03.guide_type = core.enum("app.ACTION_GUIDE_VIEW_PARAM_TYPE", "WP03")

local function guide_now(p, category, index)
    local ids, host = data.guide and data.guide.ids, wp03.host
    -- a move counts from the first frame of its carrier, before its motion is on
    local name = host and category == host.action[1] and index == host.action[2] and host.name
    local wp = p.handling

    if name == "double_slash" or name == "renzoku_finish" or name == "down_sheathe" then
        -- The Special Sheathe the move ends in only offers the Instant during the move's PHASE_2. For one frame after a
        -- start the snapshot still shows the previous motion, whose phase is not this move's.
        local phase = not host.stale and host.bank == data.bank and p.bank == data.bank and p.motion_id == host.motion
            and phase_now(data.motions[p.motion_id], p.frame)
        if host.applied and (host.bank ~= data.bank or phase == "PHASE_3") then
            return ids.WP03_IAI_WP_OFF_MISS
        end

        if phase == "PHASE_2" or name == "down_sheathe" then
            return ids.WP03_IAI_WP_OFF_TRUE
        end

        return name == "double_slash" and ids.WP03_EXP_IAI_MOVE_WP_OFF_SLASH or ids.WP03_EXP_BOOST_RENZOKU_SLASH_FINISH
    elseif name == "finish" then
        if not host.charged then
            return ids.WP03_EXP_BOOST_ACTION_FINISH
        end

        local met = host.parried == PARRY_HIT or host.parried == PARRY_RECOIL
        return met and ids.WP03_EXP_BOOST_ACTION_FINISH_MIDDLE_SUCCESS or ids.WP03_EXP_BOOST_ACTION_FINISH_VIA_KIJIN_CHARGE
    elseif name == "iai_instant" then
        local countered = wp:get_field("IsIaiKijinMikiriSuccessed") == true
        return ids.WP03_EXP_IAI_KIJIN_SLASH2, countered and ids.WP03_EXP_IAI_KIJIN_SLASH2_HIT or nil
    elseif name then
        return ids[({ boost_action = "WP03_EXP_BOOST_ACTION", close_move = "WP03_EXP_BOOST_ACTION_FINISH_SUCCESS",
            close_slash = "WP03_EXP_CLOSE_SLASH", close_hit = "WP03_EXP_CLOSE_SLASH_HIT",
            renzoku = "WP03_EXP_BOOST_RENZOKU_SLASH" })[name]]
    end

    if host or not boost.active then
        return nil
    end

    local function on(class)
        local id = data.actions[class]
        return id ~= nil and category == id[1] and index == id[2]
    end

    local red = WP.aura and wp:call(WP.aura) == RED

    -- with Boost on, the second and third slash show as their Boost versions
    if on("cSlash2") then
        return red and ids.WP03_EXP_BOOST_SLASH_TWO_REDMODE or ids.WP03_EXP_BOOST_SLASH_TWO
    end

    if on("cSlash3") then
        return red and ids.WP03_EXP_BOOST_BESIDE_REDMODE or ids.WP03_EXP_BOOST_BESIDE
    end

    if on("cMikiriSlash") then -- boosted Foresight
        if wp:get_field("IsMikiriHitSuccessed") == true then
            return red and ids.WP03_EXP_BOOST_MIKIRI_SLASH or ids.WP03_EXP_BOOST_MIKIRI_SLASH_HIT
        elseif not red and wp:get_field("IsMikiriSuccessed") == true then
            return ids.WP03_EXP_BOOST_MIKIRI_SLASH_SUCCESS
        end
    end
end

local shown -- the last id given, and the action it was given on

function wp03.guide_id(p, category, index)
    if not data.guide or not data.guide.ids then
        return nil
    end

    if not category then
        category, index = p.category, p.index
    end

    local id, call = guide_now(p, category, index)
    local host = wp03.host

    if id then
        shown = { id = id, category = category, index = index }
    elseif host and not host.applied and shown and shown.category == category and shown.index == index then
        return shown.id -- the move's carrier is not in yet, so keep the last id and avoid a flash of this action's own name
    elseif not host then
        shown = nil
    end

    return id, call
end

-- Rows the beta shows only with Boost on, or only while the Boost Trigger window is open.
function wp03.guide_when(when)
    if when == "trigger" then
        return wp03.window == true
    end

    -- a retail row a Boost row stands in for
    if when == "noboost" then
        return not boost.active
    end

    return boost.active and not wp03.window
end

-- Training area: the three Boost combos take the place of the game's own while Boost is on.
wp03.combo_rules = data.combo and WP.combo_table and { table = WP.combo_table, rows = data.combo.rows }

function wp03.combo_when()
    return wp03.guide_when("boost")
end

-- Decides what happens to a weapon action request from the game's command table.
--  * While a move is hosted, only what the beta's table allows from that move goes through.
--  * After Crimson Slash III the beta sends a short ATTACK_SP to the Spirit Roundslash where retail has Spirit Blade I.
local weapon_actions

local function refuse(args, field)
    local host, p = wp03.host, core.player
    if not p or p.weapon ~= TACHI then
        return
    end

    if not weapon_actions then
        weapon_actions = {}

        for class, id in pairs(data.actions) do
            if id[1] == 2 then
                weapon_actions[id[2]] = class
            end
        end
    end

    local ok, verdict = pcall(function()
        local id = sdk.to_managed_object(args[4]):get_field(field)
        if not id or id:get_field("_HasValue") ~= true then
            return nil
        end

        local target = id:get_field("_Value")
        local idle = data.actions.cIdle
        if host and idle and target:get_field("_Category") == idle[1] and target:get_field("_Index") == idle[2] then
            -- the beta's table has the finisher on the multislash's "action end" row
            if host.applied and host.name == "renzoku" then
                return "finisher"
            end

            if not host.applied and host.name == "renzoku_finish" then
                return "refuse"
            end
        end

        if target:get_field("_Category") ~= 2 then
            return nil
        end

        local class = weapon_actions[target:get_field("_Index")]
        if not class then
            return nil
        end

        if not host then
            -- the boosted red Foresight Whirl Slash: the table's ATTACK_SP row to the Roundslash is off
            if class == "cKijinSlashRound" and wp03.red_short and on_action(p, "cMikiriSlash") then
                return "refuse"
            end

            local third = (class == "cKijinSlash1" or class == "cKijinSlash1NoCombo") and on_action(p, "cSlash3")
            return third and WP.aura and p.handling:call(WP.aura) == RED and "round" or nil
        end

        local verdict = "refuse"

        if not host.applied then -- a move was requested, and the action it leaves must not answer the buttons first
            if class == host.carrier then
                verdict = nil
            end
        elseif not host.move.allow or p.category ~= host.action[1] or p.index ~= host.action[2] then
            verdict = nil
        else
            local motion = host.bank == data.bank and data.motions[p.motion_id]
            local over = motion and not motion.loops and not host.move.loop and host.name ~= "renzoku" and not wp03.link
                and not (host.move.next and host.move.next[p.motion_id]) and p.frame >= ends_at(motion) - 4
            if over or host.move.allow[class] then
                verdict = nil
            end
        end

        return verdict
    end)

    if not ok or not verdict then
        return
    end

    if verdict == "finisher" then
        local started = core.guard("multislash end", finish_renzoku, p, p.frame)
        if not started then
            return
        end

        return sdk.PreHookResult.SKIP_ORIGINAL
    end

    if verdict == "round" then
        local round = data.actions.cKijinSlashRound
        if round and WP.renki and ROUND and p.handling:call(WP.renki, ROUND) == true then
            core.request_action(p.hunter, round[1], round[2])
        end
    end

    return sdk.PreHookResult.SKIP_ORIGINAL
end

-- The game's dash button is half of the Boost on chord and sheathes the weapon. The beta blocks that with
-- WEAPON_MOVE_OFF_DISABLE, a flag retail lacks, so the sheathe request is refused here.
local turned_down = false

local function keep_drawn(args)
    if not wp03.no_sheathe or os.clock() > wp03.no_sheathe then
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
        turned_down = true
        return sdk.PreHookResult.SKIP_ORIGINAL
    end
end

-- The camera button (R3 by default) is half of the Boost on chord. Before cPlayerCameraCommandOperator updates:
--  * during the chord nothing of the button reaches the camera, and a reset waiting for the release is dropped;
--  * a lock-on toggle that comes with the button alone waits CHORD_WAIT for the other button, then goes through.
local held_toggle, toggle_was

local function camera_commands(args)
    local p = core.player
    local pad = core.cfg.pad_boost_toggle or 0
    if not p or p.weapon ~= TACHI or pad == 0 then
        return
    end

    local operator = sdk.to_managed_object(args[2])
    local now = os.clock()
    local toggle = operator:get_field("_CommandTarget") == true

    if (core.buttons or 0) & pad == pad or wp03.chord then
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

function wp03.install()
    if API.request and ACTION_ID then
        sdk.hook(sdk.find_type_definition("app.HunterCharacter"):get_method(API.request), keep_drawn, function(retval)
            if turned_down then
                turned_down = false
                return sdk.to_ptr(0)
            end

            return retval
        end)
    end

    if WP.root_delta and VEC3 then
        sdk.hook(sdk.find_type_definition("app.HunterCharacter"):get_method(WP.root_delta), function(args)
            if wp03.rush or wp03.slide or wp03.back then
                pcall(rush_move, args)
            end
        end)
    end

    for key, field in pairs({ request = "_ActionID", request_full = "_BaseActionIDCache" }) do
        if WP[key] then
            local owner = key == "request" and "app.btable.PlCommand.cRequestAction" or "app.btable.PlCommand.cRequestActionFull"
            sdk.hook(sdk.find_type_definition(owner):get_method(WP[key]),
                function(args) return refuse(args, field) end, function(retval) return retval end)
        end
    end

    local handling = sdk.find_type_definition("app.cHunterWeaponHandlingBase")
    if handling and WP.parry_success and PARRY_HIT and PARRY_SUCCESS then
        local states = { [PARRY_HIT] = true, [PARRY_SUCCESS] = true }
        sdk.hook(handling:get_method(WP.parry_success), function(args) parried(args, states) end)
    end

    if handling and WP.parry_hit and PARRY_RECOIL then
        local states = { [PARRY_RECOIL] = true }
        sdk.hook(handling:get_method(WP.parry_hit), function(args) parried(args, states) end)
    end

    if WP.hit then
        -- hits the beta marks with _ActionIntValue (a field the retail hit data does not have)
        local instant

        sdk.hook(sdk.find_type_definition("app.HunterCharacter"):get_method(WP.hit), function(args)
            local host, p = wp03.host, core.player
            if not host or not p or sdk.to_managed_object(args[2]):get_address() ~= p.hunter:get_address() then
                return
            end

            if host.name == "close_slash" then
                host.struck = true -- 2: the Follow-up Crescent Slash has to connect to earn its second slash
            elseif host.name == "renzoku" then
                -- _ActionIntValue 1: the multislash's hits (request set 952)
                core.guard("multislash record", remember, sdk.to_managed_object(args[3]))
            elseif host.name == "iai_instant" and WP.delay_info then
                -- 3: handled once the game's own handler has seen the hit
                core.guard("instant hit", function()
                    local list = p.handling:get_field("_IaiDelayHitInfo")
                    instant = { info = sdk.to_managed_object(args[3]):add_ref(), count = list and list:call("get_Count") }
                end)
            end
        end, function(retval)

            local hit, p = instant, core.player
            instant = nil

            if hit and p then
                core.guard("instant hit", instant_hit, p, hit)
            end

            return retval
        end)
    end

    if WP.body_effect and MIKIRI then
        sdk.hook(sdk.find_type_definition("app.cHunterEffect"):get_method(WP.body_effect), function(args)
            local p = core.player
            if not p or (sdk.to_int64(args[3]) & 0xFFFFFFFF) ~= MIKIRI then
                return
            end

            local own = p.hunter:get_field("_HunterEffect")
            if own and own:get_address() == sdk.to_managed_object(args[2]):get_address() then
                wp03.mikiri = true
            end
        end)
    end

    if BURST.create_shell and BURST.weapon then
        -- the delayed slashes of an Instant hit use their own shells
        sdk.hook(sdk.find_type_definition("app.Weapon"):get_method(BURST.create_shell), function(args)
            local p = core.player
            local to = wp03.instant and p and INSTANT_SHELL[sdk.to_int64(args[3]) & 0xFFFFFFFF]
            if not to then
                return
            end

            local ok, own = pcall(function()
                local weapon = p.hunter:call(BURST.weapon)
                return weapon and weapon:get_address() == sdk.to_managed_object(args[2]):get_address()
                    and p.handling:get_field("_IsIaiDelayHitStart") == true
            end)

            if ok and own then
                args[3] = sdk.to_ptr(to)
            end
        end)
    end

    local charge = sdk.find_type_definition("app.Wp03Action.cKijinCharge")
    if charge and WP.charge_enter then
        local function quick()
            local p = core.player
            return p and p.weapon == TACHI and (wp03.quick_charge or (wp03.short_until and os.clock() <= wp03.short_until))
                and p or nil
        end

        local entering, before

        sdk.hook(charge:get_method(WP.charge_enter), function(args)
            local p = quick()
            entering, before = nil, nil

            if not p then
                return
            end

            local action = sdk.to_managed_object(args[2])
            before = core.guard("quick charge", quick_charge_enter, p, action)
            entering = before ~= nil and action or nil
        end, function(retval)

            local action, p = entering, core.player
            entering = nil

            if action and p then
                core.guard("quick charge", quick_charge_entered, p, action, before)
            end

            return retval
        end)

        local sub = sdk.find_type_definition("app.Wp03SubAction.cKijinCharge")
        if sub and WP.charge_sub_enter and WP.charge_speed and CHARGE_FASTEST then
            local starting, quiet -- the sub action being entered after the short Foresight, and its address after

            sdk.hook(sub:get_method(WP.charge_sub_enter), function(args)
                local p = quick()
                starting, quiet = false, nil

                if not p then
                    return
                end

                core.guard("quick charge", function()
                    local action = sdk.to_managed_object(args[2])
                    if mine(p, action) then
                        p.handling:call(WP.charge_speed, CHARGE_FASTEST)
                        starting, quiet = true, action:get_address()
                    end
                end)
            end, function(retval)

                local p = core.player
                if starting and p then
                    core.guard("charge start filter", drop_charge_start, p)
                end

                starting = false
                return retval
            end)

            if WP.sub_start and DETAIL then
                sdk.hook(sdk.find_type_definition("app.HunterCharacter.cMotionSupporter"):get_method(WP.sub_start),
                    function(args)
                        if starting then
                            core.guard("charge upper body", quiet_sub_start, args)
                        end
                    end)
            end

            if WP.charge_sub_update then
                local updating

                sdk.hook(sub:get_method(WP.charge_sub_update), function(args)
                    updating = quiet ~= nil and sdk.to_managed_object(args[2]):get_address() == quiet
                end, function(retval)

                    local p = core.player
                    if updating and p then
                        core.guard("charge start filter", drop_charge_start, p)
                    end

                    updating = false
                    return retval
                end)
            end
        end
    end

    local operator = sdk.find_type_definition("app.cPlayerCameraCommandOperator")
    if operator and WP.camera_commands then
        sdk.hook(operator:get_method(WP.camera_commands), function(args) core.guard("camera commands", camera_commands, args) end)
    end
end

return wp03
