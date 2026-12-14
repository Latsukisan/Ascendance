-- Long Sword (Wp03). Every beta move runs on an existing base game action (the "carrier") with its motion replaced
-- by the beta's from bank 520. This file adds the rules from the beta's action classes and command table.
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
    look_dir = { "app.cHunterActionArg", "get_CameraLookAtDir()" },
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
    own_guide = { "app.cHunterBaseActionBase", "get_ActionGuideID()" },
    aim_type = { "app.cHunterContext", "get_AimType()" },
    aim_dir = { "app.HunterCharacter", "getAimTurnWpOffsetDir(app.WeaponDef.TYPE)" },
    y_rotator = { "app.HunterCharacter", "startAngleYRotator(System.Single, System.Single, "
        .. "app.mcAngleYRotator.SET_TYPE, via.curve.EaseType, System.Boolean)" },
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
    cancel = { "app.HunterCharacter", "checkCancelMotion(app.ACTION_CANCEL_INDEX, System.Boolean)" },
    pre_cancel = { "app.HunterCharacter", "checkPreCancelMotion(app.ACTION_CANCEL_INDEX)" },
    table_flag = { "app.HunterCharacter", "checkHunterBTableCommandFlag(app.HunterDef.BTABLE_COMMAND_FLAG)" },
    hunter_motion = { "app.HunterCharacter", "get_HunterMot()" },
    base_seq = { "app.HunterCharacter.cMotionSupporter", "get_BaseBasicMotionSeq()" },
    seq_phase = { "app.motion_track.HunterBasic", "get_ActionPhase()" },
    sub_start = { "app.HunterCharacter.cMotionSupporter",
        "startLinkedMotion_HunterSubActionCore(app.HUNTER_MOTION_SUB_SET_DETAIL, app.PlayerSubMotionUtil.BlendRatePack, System.Boolean)" },
    charge_sub_update = { "app.Wp03SubAction.cKijinCharge", "doUpdate()" },
    apply_filter = { "app.cMotionSequenceFilterManager", "applyFilter(System.Int32)" },
    combo_table = { "app.user_data.cActionGuideDataSetting", "get_ActionGuideData_Wp03Cobmo()" }, -- the typo is the game's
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
local STANCE_STAMINA = 20            -- per second (TYPE_Fixed WP03_BOOST_ACTION)
local ARMOR_RATE = 0.3               -- _HyperArmor_DamageRedureRate_Sp
-- cParryCloseMove._HomingTurnSpeed, _FastTurnSpeed, _InputTurnSpeed (degrees per second)
local HOMING_TURN, FAST_TURN, INPUT_TURN = 90, 210, 30
local DASH_SCALE_FROM = 42 -- motion 520/25 reads its dash target at this frame (MotTransScaleTargetDynamic)
local MIKIRI_SPEED = 1.67            -- Wp03ActionParam02._MikiriSlashSuccessMotSpeed
local ROUND = core.enum("app.Wp03Def.KIJIN_ACTION_TYPE", "KIJIN_SLASH_ROUND")
local CHARGE_FASTEST = core.enum("app.Wp03Def.KIJIN_CHARGE_SPEED_TYPE", "FROM_KIJIN3")
local COMBO_THIRD = core.enum("app.Wp03Def.KIJIN_COMBO_LV", "FROM_KIJIN3")
local STAMINA_STOP = core.enum("app.HunterDef.STATUS_FLAG", "STAMINA_STOP_AUTO_RECOVER")
local ACTION_ID = sdk.find_type_definition("ace.ACTION_ID")
local SHEATHES = "cWpOff cWpMoveOff cWpDodgeOff" -- refused during the gesture (WEAPON_MOVE_OFF_DISABLE in the beta)
local DOUBLE_SLASH_TURN = 0.5        -- cIaiMoveWpOffSlash._StartTurnTime
local BLEND_BACK = { 0, 10, 1, 0 } -- blend into a base game motion: 10 frames, front fade
local STANCE_TURN = 250              -- cBoostAction._TurnSpeed (degrees per second)
local RUSH_MOVE_RATE = 1.9           -- cBoostRenzokuSlash._MoveInputAddRate
local FINISH_MOVE_Z, FINISH_TURN_SPEED = 9.15, 400 -- cBoostRenzokuSlashFinish._MotionMoveZ, _TurnSpeed (action data)
local DOUBLE_SLASH_STAMINA = 50      -- TYPE_Fixed WP03_IAI_MOVE_SLASH
local VIA_CHARGE = 12                -- Wp03_MotSeqFilter.BoostActionFinishViaKijinCharge
local VIA_FILTERS = { [VIA_CHARGE] = true }
local RED_SLASH = { [286] = true, [287] = true, [288] = true, [289] = true } -- cSlash1..3 at red, these keep Boost on
local MIKIRI_RED, MIKIRI_SHORT = 290, 32 -- Foresight Slash at red (bank 20) and its short version (bank 520)
local SHEATHE_LOOP = 250   -- the base game's Special Sheathe loop (bank 20)
local RUSH_TIME = 0.32     -- Wp03ActionParam02._RushInputTime, _RushNeedCount = 1
local IAI_TIME = { renzoku_finish = 6.6, double_slash = 4.5, down_sheathe = 4.5 } -- _IaiWpOffWaitTime per move
local PHASE_1 = core.enum("app.HunterDef.ACTION_PHASE", "PHASE_1")
local FROM_BACK = core.enum("app.HunterDef.BTABLE_COMMAND_FLAG", "SMASH_SMALL_STAND_FROM_BACK")
local DOWN_SLOT = core.enum("app.motion_track.WpCancelBase.COMMON", "DOWN_TO_ATTACK")
local CHARGE_LOOP = 0x14119 -- cKijinCharge's loop (20/281)
local CHORD_WAIT = 0.12    -- seconds to hold back the camera button's lock-on, in case the other chord button follows
local INSTANT_SHELL = { [8] = 25, [9] = 26, [10] = 27 } -- delayed slash shell per spirit level
local IAI_HELD = 3 -- not a real cIaiWpOff phase, so its update only runs the timer
local IAI_LOOP = 1         -- cIaiWpOff.PHASE, stance loop
-- shared by Double Slash, the multislash finisher and the knockdown sheathe
local AIM_TURN_RATE = 1.0                   -- _TurnRate
local AIM_TURN_START, AIM_TURN_STOP = 20, 5 -- _TurnStartThresholdDeg, _TurnEndThresholdDeg
local AIM_TURN_STEP = { L = 54, R = 55 }    -- stepping motions, on sub layer 4
-- the Boosted Sheathe stance has its own: slow turns, and fast ones past 90 degrees
local STANCE_STEP = { L = 16, R = 17, SUDDEN_L = 18, SUDDEN_R = 19 }
local POINT_ATTACK = core.enum("app.HunterDef.AIM_TYPE", "POINT_ATTACK") -- aiming in Focus Mode
-- The counter's success sound sets this parameter for 3 seconds. While it is 1, the Instant's sounds use their
-- second variant.
local MIKIRI = core.enum("app.EffectID_Common.ID", "PL_WP03_MIKIRI")
local MIKIRI_PARAMETER = { 830237709, 1.0, 3.0, 0.0 } -- { id, value, seconds, value afterwards }
local DRAW = { 1, 1 }      -- the draw with the _WpOnBoostAction window (motions 20/243 and 20/322)
-- Sheathed common actions: idle, walk, run, dash, stops and turns.
-- ponytail: the beta has these rows on the sub action cNothing, for any base action.
local SHEATHED_PLAIN = { [1] = true }

for index = 7, 15 do
    SHEATHED_PLAIN[index] = true
end

local FINISH_FLAGS = {} -- set on every frame of the finisher

for _, name in ipairs({ "DISABLE_PRESS", "DISABLE_FLOW", "MOVING", "ADJUST_ROOT_DELTA_Y_ZERO" }) do
    FINISH_FLAGS[#FINISH_FLAGS + 1] = core.enum("app.HunterDef.CONTINUE_FLAG", name)
end

local NO_LOCKON = core.enum("app.cHunterCameraRequest.FLAG", "DISABLE_LOCKON") -- for the finisher, while _MotionPhase is 1

-- set on every frame of the multislash and its finisher
local NO_SEIKRET = { core.enum("app.HunterDef.CONTINUE_FLAG", "DISABLE_PORTER_CALL"),
    core.enum("app.HunterDef.CONTINUE_FLAG", "DISABLE_PORTER_RIDE") }
local GESTURE_SOUND = { boost_on = { 8, 2210627607 }, boost_failed = { 4, 1025126091 } } -- { frame, trigger } from the motions' sound tracks
local GESTURE_FADE = 80 -- a moving hunter drops the gesture from this frame (_OverwriteMovingBlendRate_3)
local UPPER = { boost_on = 1, boost_off = 3, boost_failed = 5 } -- upper body versions of the gesture motions
local WALK_CHARGE = { BOOST_ACTION_FINISH = { { 0, math.huge } }, Basic02_BoostTriggerTiming = { { 0, math.huge } } }
-- Sounds of the two effects this script plays itself. The ones played by the motions are in
-- data.motions[id].effect_sounds. An id is the hash of "EFF_START_" + the effect entry's GUID.
local INSTANT_SOUND = 1170921247 -- 11_it03_531, the Instant's entry effect
local BURST_SOUND = 2783873228   -- 11_it03_504, the multislash's delayed bursts

-- Which weapon actions each move can go into, from the beta's command table. The carrier has its own follow-ups on
-- the same buttons, so everything else is refused while the move plays.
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

-- stance motions where the hunter stands: start, loop, turns, and the stop after the dash
local STANDING = set(13, 14, 16, 17, 18, 19, 40)

-- Motion ids are the beta's, the carriers were picked for this mod. cRedKijinSlashFinal has the usual attack
-- follow-ups, cBackSlash is a plain attack without code of its own.
local MOVES = {
    -- Boosted Sheathe: Radiance (cBoostAction). Starts moving if the stick is held.
    boost_action = { carrier = "cIaiWpOff", usage = "ACTION", keep = true, allow = FOLLOW.none,
        first = function(p) return core.stick(p) and 10 or 13 end, loop = { [10] = 11, [13] = 14 } },
    -- Offset Slash: Flash (cBoostActionFinish). Has a second motion for the standing stance.
    finish = { carrier = "cRedKijinSlashFinal", keep = true, allow = FOLLOW.finish,
        first = function(_, from) return STANDING[from] and 15 or 12 end },
    -- Peerless Multislash (cBoostRenzokuSlash)
    renzoku = { carrier = "cBackSlash", keep = true, allow = FOLLOW.none, first = function() return 20 end },
    -- Peerless Multislash Finish (cBoostRenzokuSlashFinish): 21, then 22, then the Special Sheathe loop
    renzoku_finish = { carrier = "cIaiWpOff", keep = true, allow = FOLLOW.sheathe, first = function() return 21 end,
        next = { [21] = 22 }, sheathe = true },
    -- Follow-up Crescent Slash (cCloseMove, cCloseSlash, cCloseSlashHit)
    close_move = { carrier = "cRedKijinSlashFinal", keep = true, allow = FOLLOW.dash, first = function() return 25 end,
        next = { [25] = 27 } }, -- the dash, then its stop
    close_slash = { carrier = "cRedKijinSlashFinal", keep = true, allow = FOLLOW.slash, first = function() return 26 end },
    close_hit = { carrier = "cRedKijinSlashFinal", keep = true, allow = FOLLOW.slash, first = function() return 28 end },
    -- Double Slash (cIaiMoveWpOffSlash), ends in Special Sheathe
    double_slash = { carrier = "cIaiWpOff", allow = FOLLOW.sheathe,
        first = function(p) return wp03.steering(p) and 45 or 44 end, sheathe = true },
    -- Special Sheathe from a knockdown (cDownFaceDownToAttack, cDownFaceUpToAttack). The caller picks the motion,
    -- 50 to 53.
    down_sheathe = { carrier = "cIaiWpOff", allow = FOLLOW.sheathe, first = function(_, motion) return motion or 50 end,
        sheathe = true },
    -- Iai Spirit Slash: Instant (cIaiKijinSlash2). One motion and one carrier per spirit level.
    iai_instant = { carriers = { "cIaiKijinSlash", "cIaiKijinSlashWhite", "cIaiKijinSlashYellow",
        "cIaiKijinSlashRed" }, allow = FOLLOW.iai, first = function(p) return 46 + wp03.level(p) end },
    -- The bracer gesture while standing (cBoostOnOff, cBoostOnFailedSub). While moving it is on sub layers.
    boost_on = { carrier = "cIdle", first = function() return 0 end, back = true },
    boost_failed = { carrier = "cIdle", first = function() return 4 end, back = true },
}

-- Boost on with the chord. If Boost is already on, this spends gauge to extend it. The effect restarts either way.
local function switch_on(quiet)
    boost.request("BOOST", quiet)
    bracer.reignite()
end

function wp03.level(p)
    local level = WP.aura and p.handling:call(WP.aura) or AURA_NONE
    return math.max(0, math.min(3, (level or AURA_NONE) - AURA_NONE))
end

-- Quaternions are { x, y, z, w }. product(a, b) applies b first. rotation_matrix returns a via.mat4 with the
-- rotated axes as rows.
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

-- Peerless Multislash burst. Every monster the multislash hits gets a record: nearest joint, hit point in that
-- joint's space, effect angle. The finisher triggers one delayed slash per record.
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

    -- ponytail: uses the joint's position and rotation, not its matrix, so the monster's scale is ignored
    records[damage:get_field("UniqueIndex")] = { joint = joint:add_ref(), angle = angle and angle.z or 0.0,
        point = turned({ x = -q.x, y = -q.y, z = -q.z, w = q.w }, info:call(BURST.hit_position) - joint:call(BURST.joint_position)) }
end

-- True if the record's monster still exists, is set up and is alive.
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

-- One delayed slash: created at the recorded hit point, rotated by the hit's effect angle, then attached to the
-- joint. mcShellAttach places a hit shell only once, on its first update.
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
        sound.trigger(p.hunter, BURST_SOUND) -- ponytail: plays at the hunter, not at the burst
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

    -- with records there will be a burst, so enable the finisher's effects for it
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
        records = {} -- after the multislash only its finisher needs them
    end
end

-- The blade's hits share hit ids with the body collision, so a monster in both is only hit once (_UseBodyHitGroup
-- in the beta). A collision gets its hit id when it turns on, so this runs during the whole move.
-- ponytail: applies to every grouped blade hit of the motion, which is right for both motions that use it.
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

-- Tracks of the current motion, from the beta bank or the base game's.
local function tracks(p)
    if p.bank == data.bank then
        local m = data.motions[p.motion_id]
        -- from a Spirit Charge the Offset Slash uses another cancel track
        local via = m and m.cancel_when and wp03.host and wp03.host.charged and m.cancel_when[VIA_CHARGE]
        return m, via or (m and m.cancel), m and m.flags
    elseif p.bank == data.main_bank then
        local w = data.base_windows[p.motion_id]
        return w, w, w
    end
end

-- Stick direction in world space (cHunterActionArg.InputWorldDir).
function wp03.input_dir(p)
    local context = WP.context and p.hunter:call(WP.context)
    local arg = context and WP.action_arg and context:call(WP.action_arg)
    return arg and WP.input_dir and arg:call(WP.input_dir) or nil
end

-- True while there is movement input, stick or keyboard (cHunterActionArg.IsEnableInputWorldDir). The beta's
-- actions check the same flag.
function wp03.steering(p)
    local context = WP.context and p.hunter:call(WP.context)
    local arg = context and WP.action_arg and context:call(WP.action_arg)
    return (arg ~= nil and WP.input_on ~= nil and arg:call(WP.input_on) == true) or core.stick(p)
end

-- Turns the hunter toward the stick by up to `degrees`. Returns false without stick input.
local function steer(p, degrees)
    if not (core.stick(p) and WP.turn and FRONT) then
        return false
    end

    local way = wp03.input_dir(p)
    if not way or way:length() <= 0.01 then
        return false
    end

    p.hunter:call(WP.turn, way, degrees, FRONT)
    return true
end

-- Hold time for a long press of ATTACK_SP (Wp03ActionParam._KijinChargePressTime).
function wp03.press_time(p)
    local ok, value = pcall(function()
        local param = p.handling:get_field("_ActionParam")
        return param:get_type_definition():is_a("app.user_data.Wp03ActionParam") and param:get_field("_KijinChargePressTime")
    end)

    return ok and type(value) == "number" and value or 0.2
end

-- Motion speed at a frame: 1 before the first key, linear between keys, the last value after.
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

-- During the multislash's hops the stick adds to the movement direction. The base game's adjustMotionRootDelta does
-- not do that, so its argument is changed before the call:
-- delta = (unit(delta) + unit(stick)) * min(|sum|, |delta|) * _MoveInputAddRate, on the ground plane.
local VEC3 = sdk.find_type_definition("via.vec3")

local function rush_move(args)
    local stick, back, p = wp03.rush or wp03.slide, wp03.back, core.player
    if not p or sdk.to_managed_object(args[2]):get_address() ~= p.hunter:get_address() then
        return
    end

    local x, z = sdk.get_native_field(args[3], VEC3, "x"), sdk.get_native_field(args[3], VEC3, "z")

    if back then
        -- the finisher scales its forward movement (_RootTransRate.z)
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
        -- Double Slash while aiming: same distance, but in the direction the stick had at the start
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

-- Turns on a motion sequence filter, which enables some tracks of the converted motions. Sets page 0 and the effect
-- page 1, or only the given page.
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

-- The status clears this every frame.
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

-- The Follow-up Crescent dash goes to the monster whose attack was offset.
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

-- Returns the Special Sheathe action (cIaiWpOff) if it is the current one.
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

    local same = p.category == action[1] and p.index == action[2] -- already on the carrier, only the motion changes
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
        -- After a hit shakes the camera, the game mutes the motions' own shakes until the next action. Starting on
        -- the same carrier is not a new action, so clear the flag here.
        core.guard("move start", function()
            local extend = WP.extend and p.hunter:call(WP.extend)
            if extend and extend:get_type_definition():is_a("app.HunterCharacter.cHunterExtendPlayer") then
                extend:set_field("_IsDisableMotSeqCameraShake", false)
            end
        end)
    end

    if name == "renzoku_finish" and WP.object and WP.forward then -- where the finisher started, it slides back there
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

    -- Boost still turns on if the gesture is cut short before its trigger frame
    if host and host.name == "boost_on" and not host.requested and boost.available("BOOST") then
        switch_on()
    end
end

-- Link motions from the beta's motion connect data. After certain motions, a short one plays first. The game's
-- setMotion does this by itself, the layer call does not.
local function link_for(from_bank, from_id, bank, motion_id)
    local list = data.links and data.links[bank] and data.links[bank][motion_id]
    for _, link in ipairs(list or {}) do
        if link[1] == from_bank and link[2] == from_id and data.motions[link[3]] then
            return link
        end
    end
end

-- Changes the motion with the blend from the beta's connect data. `from` is the previous motion, if it is not the
-- one playing now.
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
    if host.resume then -- gesture continued from the upper body version
        p.layer:call(API.change_motion_blend, bank, motion_id, host.resume, 6.0, 1, 0)
        host.resume = nil
    else
        play(p, bank, motion_id, not host.applied and host.source or nil)
    end

    -- Restarted on the same motion (Double Slash into Double Slash). The snapshot still has the late frame of the
    -- previous run for one more frame, so ignore it.
    host.stale = p.bank == bank and p.motion_id == motion_id and { frame = p.frame, age = 0 } or nil
    host.motion, host.bank, host.applied = motion_id, bank, true
end

-- Starts the actual motion once its link motion is done.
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
        wp03.link = nil -- something else changed the motion
    end
end

-- End frame of a motion: its _MotionEnd key, or the last frame.
local function ends_at(m)
    return m.motion_end or m.frames
end

local function finished(p)
    local m = data.motions[p.motion_id]
    -- 3 frames early, so the carrier never sees the motion end at any frame rate
    return m and not m.loops and p.frame >= ends_at(m) - 3
end

-- Keeps the beta motion on the carrier, starts the next or loop motion, and ends when the action changes.
local function drive(p, host, dt)
    local on_carrier = p.category == host.action[1] and p.index == host.action[2]
    local move = host.move
    local carrier = on_carrier and move.carrier == "cIaiWpOff" and sheathe_action(p)
    if carrier then
        -- The beta counts IAI_TIME from the start of the move, so set the carrier's timer to what is left. The
        -- carrier also has to stay out of its phases, they set the stance's motions and the motion speed.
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
                -- the carrier turns to the stick at the start, the beta's knockdown actions do not
                core.guard("knockdown sheathe turn", function()
                    local action = p.hunter:call(API.base_controller):call(WP.action_object)
                    if action then
                        action:call(WP.turn_to, host.way, 0.05, 0, 8)
                    end
                end)
            end
        else
            -- another action may have taken the same buttons first, so ask again for a few frames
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
        -- In the beta the stance always ends in the Offset Slash, and the multislash in its finisher. Do the same
        -- if the carrier ended by itself.
        local from, name = host.motion, host.name

        if move.back and on_action(p, "cIdle", "cIdleTurn") then
            -- the idle action changed, so continue the gesture on the new one
            host.action, host.lost = { p.category, p.index }, 0
            p.layer:call(API.change_motion_blend, data.bank, host.motion, host.frame or 0.0, 6.0, 1, 0)
            return
        end

        if move.back and host.frame and wp03.gesture_on
            and on_action(p, "cMove", "cMoveTurn", "cMoveStop", "cAimIdle", "cAimWalk", "cAimWalkStop") then
            -- walking or Focus Mode: continue the gesture on the sub layers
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
        host.lost = host.lost + 1 -- a motion change is visible one frame late
        if host.lost > 2 then
            if move.loop or (carrier and host.bank == data.bank) then
                apply(p, host, data.bank, host.motion) -- the carrier set its own motion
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
    -- the motion's own sound track is not audible, so play the gesture's sound here
    local cue = GESTURE_SOUND[host.name]
    if cue and not host.sounded and host.bank == data.bank and p.frame >= cue[1] then
        host.sounded = true
        sound.trigger(p.hunter, cue[2])
    end

    if move.keep then
        boost.keep = true
    end

    if host.bank ~= data.bank then -- Special Sheathe loop, ended by the carrier's timer
        if host.time >= (IAI_TIME[host.name] or 4.5) + 0.5 then -- the timer did not end it
            local idle = data.actions.cIaiEnd
            if idle then
                core.request_action(p.hunter, idle[1], idle[2])
            end

            wp03.stop()
        end

        return
    end

    if finished(p) then
        -- Only if the start motion is still the current one. The snapshot can show it for one more frame after the
        -- stance changed to a turn or to standing.
        local after = (move.next and move.next[p.motion_id])
            or (move.loop and p.motion_id == host.motion and move.loop[p.motion_id])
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
            -- back to the carrier's own loop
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

-- The beta's Boost commands, using the base game commands on the same buttons.
local function chord(p)
    -- Boost Action: hold ATTACK_SP_B and press ATTACK_00 + ATTACK_01, or the single keyboard key.
    if (core.keep(p, "KEEP_ATTACK_SP_B") and core.command(p, "ATTACK_00_01")) or core.pressed("boost_action") then
        return true
    end

    -- ponytail: in Focus Mode the held button is reported as the Focus Strike, so the default pad buttons are
    -- checked too (R1 held, Triangle + Circle). Remapped pads only work through the commands.
    local now, before = core.buttons or 0, wp03.buttons or 0
    return now & 1024 ~= 0 and now & 144 == 144 and before & 144 ~= 144
end

local function trigger_input(p)
    -- BOOST_TRIGGER is the same button as ATTACK_SP_B. With ATTACK_SP held, the game only reports the pair.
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

-- The multislash always goes to its finisher, on Evade or when the slashes stop.
local function finish_renzoku(p, frame)
    wp03.phase = phase_of(data.motions[20], frame) -- the finisher's strength depends on how far the multislash got
    return wp03.start(p, "renzoku_finish")
end

-- Face up or face down per downed action, for the Special Sheathe from a knockdown.
-- ponytail: cDurationDamageEnd on the two sliding knockdowns is not checked, cEmShellWaterFlow is missing.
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

-- Checks the motion's _DOWN_TO_ATTACK cancel and pre-cancel windows. The cancel index is a copy of the game's Guard
-- one with another slot.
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

-- ATTACK_SP_02 starts the move in the cancel window. A press in the pre-cancel window is buffered.
local function knockdown(p)
    local face = p.drawn and p.category == 1 and down_face(p)
    local open, pre = false, false

    if face then
        open, pre = down_window(p)
        -- the beta's stand-up motions still have the window, the base game's do not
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
    -- stick held backwards: use the motion that gets up toward the back
    local forward = WP.object and p.hunter:call(WP.object):call(WP.transform):call(WP.forward)
    local way = core.stick(p) and wp03.input_dir(p)
    local back = way and forward and way:dot(forward) < 0
    if not wp03.start(p, "down_sheathe", (face == "up" and 52 or 50) + (back and 1 or 0)) then
        return false
    end

    wp03.host.way = forward
    return true
end

-- Signed angle in degrees from the hunter's facing to `way`, on the ground plane. Positive is the beta's turn state
-- L, negative is R.
local function angle_to(p, way)
    local forward = WP.object and p.hunter:call(WP.object):call(WP.transform):call(WP.forward)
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

-- The stance's turn rate by how far off the aim is (_TurnCurve). All keys have flat tangents, so this is a
-- smoothstep between them.
local function stance_turn_rate(angle)
    local keys = data.stance_aim.curve

    for i = 1, #keys - 1 do
        local from, to = keys[i], keys[i + 1]

        if angle < to[1] then
            local s = (angle - from[1]) / (to[1] - from[1])
            return from[2] + (to[2] - from[2]) * (3 - 2 * s) * s * s
        end
    end

    return keys[#keys][2]
end

-- host.aim_turn is the current turn. Returns a key of STANCE_STEP to start a turn, "KEEP", or nil to end.
local function stance_turn_state(p, host)
    local context = WP.context and p.hunter:call(WP.context)
    if not (context and WP.aim_type and WP.aim_dir and context:call(WP.aim_type) == POINT_ATTACK) then
        return nil
    end

    local angle = angle_to(p, p.hunter:call(WP.aim_dir, TACHI))
    if not angle then
        return nil
    end

    local aim, turning = data.stance_aim, host.aim_turn
    host.aim_angle = angle

    if angle > aim.sudden and turning ~= "SUDDEN_L" then
        host.aim_extra = angle - aim.sudden
        return "SUDDEN_L"
    end

    if angle < -aim.sudden and turning ~= "SUDDEN_R" then
        host.aim_extra = angle + aim.sudden
        return "SUDDEN_R"
    end

    if angle > aim.turn and turning ~= "L" and turning ~= "SUDDEN_L" then
        return "L"
    end

    if angle < -aim.turn and turning ~= "R" and turning ~= "SUDDEN_R" then
        return "R"
    end

    if turning == "SUDDEN_L" or turning == "SUDDEN_R" then
        -- a fast turn ends with its motion
        local m = p.bank == data.bank and p.motion_id == STANCE_STEP[turning] and data.motions[p.motion_id]
        if m and p.frame >= m.frames - 3 then
            return nil
        end

        return "KEEP"
    end

    -- a slow turn ends once the hunter has turned past the aim
    if (turning == "L" and angle <= 0) or (turning == "R" and angle >= 0) then
        return nil
    end

    return "KEEP"
end

-- Turns the standing stance toward the aim in Focus Mode: slowly from stance_aim.turn degrees off, fast from
-- stance_aim.sudden.
local function stance_turn(p, host, flags, frame)
    local turning = host.aim_turn

    -- only in the standing loop, late in the standing start, and while turning
    if not turning and not (p.bank == data.bank
        and (p.motion_id == 14 or (p.motion_id == 13 and in_window(flags, "ActionFlag3", frame)))) then
        return
    end

    local state = stance_turn_state(p, host)
    local motion = STANCE_STEP[state]

    if motion then
        host.aim_turn, host.aim_rotate = state, false
        apply(p, host, data.bank, motion)

        if (state == "SUDDEN_L" or state == "SUDDEN_R") and WP.y_rotator then
            -- also rotate the body by the angle beyond stance_aim.sudden, over one second (SET_TYPE OVERWRITE,
            -- EaseType InOutSine)
            p.hunter:call(WP.y_rotator, host.aim_extra, 1.0, 0, 3, true)
        end
    elseif state == "KEEP" then
        -- once the aim was more than stance_aim.rate degrees off, rotate the body too until the turn ends
        if math.abs(host.aim_angle) > data.stance_aim.rate then
            host.aim_rotate = true
        end

        if (turning == "L" or turning == "R") and host.aim_rotate and WP.aim_look then
            p.hunter:call(WP.aim_look, stance_turn_rate(math.abs(host.aim_angle)))
        end
    elseif turning then
        host.aim_turn = nil
        apply(p, host, data.bank, 14)
    end
end

-- The beta's command table and action class rules that the base game's actions do not have.
local function rules(p, dt)
    local host = wp03.host
    if host and host.stale then
        return
    end

    local name = host and host.applied and host.name
    local _, cancel, flags = tracks(p)
    local frame = p.frame

    if name == "iai_instant" and not host.entered then
        -- effect on the hunter at the start of the Instant
        host.entered = true
        local e = data.burst and data.burst.instant
        if e and WP.object then
            fx.play { path = e.path, parent = p.hunter:call(WP.object):call(WP.transform), joint = e.joint,
                offset = e.offset, rotate = e.rotate, scale = e.scale }
            sound.trigger(p.hunter, INSTANT_SOUND)
        end
    end

    if name == "boost_on" then
        -- Boost turns on at _ActionTrg1. No rumble here, the motion has its own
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
        -- the stance drains stamina and goes to the Offset Slash at zero
        armor(p)
        local stamina = WP.stamina and WP.use_stamina and p.hunter:call(WP.stamina)
        if stamina then
            stamina:call(WP.use_stamina, STANCE_STAMINA)

            if WP.stamina_left and stamina:call(WP.stamina_left) <= 0 then
                return wp03.start(p, "finish", p.motion_id)
            end
        end

        -- the stick steers the dash and turns the standing hunter
        steer(p, STANCE_TURN * dt)

        -- releasing the stick stops the dash for good
        if (p.motion_id == 11 or (p.motion_id == 10 and in_window(flags, "ActionFlag1", frame))) and not core.stick(p) then
            apply(p, host, data.bank, 14)
        end

        stance_turn(p, host, flags, frame)

        -- from PHASE_2: Offset Slash when ATTACK_SP_B is released, or on ATTACK_01 in the cancel window
        local open = in_window(cancel, "BOOST_ACTION_FINISH", frame) or in_window(cancel, "All", frame)

        -- holding the keyboard key counts as holding ATTACK_SP_B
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

        -- a motion change is visible one frame late
        if p.bank ~= data.bank then
            return
        end

        if in_window(cancel, "BOOST_RENZOKU_SLASH_FINISH", frame) and core.command(p, "DODGE") then
            return finish_renzoku(p, p.motion_id == 20 and frame or 0)
        end

        -- still on the link motion (61 / 62), which is its first slash
        if p.motion_id ~= 20 then
            return
        end

        if in_window(flags, "ActionFlag1", frame) then
            -- for the root motion hook, which only needs the direction
            wp03.rush = wp03.input_dir(p)
        end

        -- the attack buttons have to be pressed again every _RushInputTime to keep going
        local sp, at = core.keep(p, "KEEP_ATTACK_SP"), core.keep(p, "KEEP_ATTACK_00")

        if not host.missed and key_at(m.motion_phase, frame) == "PHASE_2" then
            if (sp and not host.sp) or (at and not host.at) then
                host.edges = host.edges + 1
            end

            host.rush = host.rush + dt
            if host.rush >= RUSH_TIME then
                -- from the previous frame, so an _ActionTrg1 in this update also ends the rush
                if host.edges < 1 then
                    host.missed = host.seen or frame
                end

                host.rush, host.edges = 0, 0
            end
        end

        host.sp, host.at, host.seen = sp, at, frame

        -- the motion ends at its _MotionEnd key, and the end of the action goes to the finisher
        if frame >= ends_at(m) - 1 then
            return finish_renzoku(p, frame)
        end

        if host.missed then -- ends at the next _ActionTrg1
            for _, at in ipairs(m.trigger and m.trigger.ActionTrg1 or {}) do
                if at > host.missed and frame >= at then
                    return finish_renzoku(p, frame)
                end
            end
        end

        return
    end

    if name == "close_move" then
        -- The dash has armor and turns toward the offset monster. The motion's own track sets the distance, from
        -- the marked position in the action argument.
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

            if WP.turn and FRONT and way:length() > 0.01 then
                way = way:normalized()
                local facing = WP.object and p.hunter:call(WP.object):call(WP.transform):call(WP.forward)

                -- Within 90 degrees of the target the stick can steer. Once it does, homing is off for the rest of
                -- the dash.
                if facing and facing:dot(way) >= 0 then
                    host.facing_target = true
                end

                if host.facing_target and in_window(flags, "ActionFlag1", frame) and steer(p, INPUT_TURN * dt) then
                    host.steered = true
                end

                if not host.steered then
                    local speed = in_window(flags, "ActionFlag2", frame) and FAST_TURN or HOMING_TURN
                    p.hunter:call(WP.turn, way, speed * dt, FRONT)
                end
            end
        end

        -- ATTACK_SP or ATTACK_00, buffered from the pre-cancel window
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
        return wp03.start(p, "close_hit") -- the slash hit
    end

    if name == "finish" then
        armor(p)

        if host.charged then
            core.guard("sequence filter", wp03.filter, p, VIA_CHARGE)
        end
    end

    if (name == "double_slash" or name == "renzoku_finish" or name == "down_sheathe") and host.bank == data.bank then
        -- first phase of Double Slash and the knockdown sheathe, turn phase of the finisher
        if name == "double_slash" and WP.on_status and STAMINA_STOP then
            p.hunter:call(WP.on_status, STAMINA_STOP) -- no stamina recovery during the slash
        end

        -- the knockdown sheathe turns to the aim during its whole motion
        if name == "down_sheathe" and WP.is_aim and WP.aim_look and WP.context then
            local context = p.hunter:call(WP.context)
            if context and context:call(WP.is_aim) == true then
                p.hunter:call(WP.aim_look, AIM_TURN_RATE)
            end
        end

        if name == "renzoku_finish" and WP.flag_on then
            -- the dash goes through its target: no pushing against characters, and root motion stays level
            for _, flag in ipairs(FINISH_FLAGS) do
                p.hunter:call(WP.flag_on, flag)
            end
        end

        local now = name == "renzoku_finish" and p.bank == data.bank and data.motions[p.motion_id]
        if now and key_at(now.motion_phase, frame) == "PHASE_2" and WP.context and WP.camera_request and WP.camera_flag
            and NO_LOCKON then
            -- no lock-on camera during the dash through the target and the slide back
            local request = p.hunter:call(WP.context):call(WP.camera_request)
            if request then
                request:call(WP.camera_flag, NO_LOCKON)
            end
        end

        if name == "renzoku_finish" and p.motion_id == 22 and host.from and host.rate then
            -- The turn phase slides the hunter back to where the finisher started, still facing along the dash. The
            -- slide is scaled to the distance covered. At _ActionTrg2 a phantom warp does the rest (0.2 s) and the
            -- hunter turns back to the original facing (0.4 s).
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
                        -- same option as the beta (Nullable<OPTION>, value at +4): TargetMode IGNORE_BLEND, with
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
            -- the motion speed is set every frame, with the Quick Sheathe rate during _ActionFlag1
            local skill = in_window(flags, "ActionFlag1", frame) and WP.skill and WP.sheathe_rate and p.hunter:call(WP.skill)
            wp03.speed_now = skill and skill:call(WP.sheathe_rate) or 1.0
        end

        local context = name == "double_slash" and WP.is_aim and WP.context and p.hunter:call(WP.context)
        if context and context:call(WP.is_aim) == true then
            -- Focus Mode: the hunter turns to where the stick pointed at the start and slides that way, while the
            -- body turns to the aim.
            -- ponytail: slides that way from the first frame, not only inside the _AimTurnRate window.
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
        end
    end

    -- Double Slash: ATTACK_01 in Special Sheathe. The stance loop has no cancel keys, it keeps what the previous
    -- motion opened.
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
                -- with the stick held, turn to it over _StartTurnTime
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

    -- Sheathed, keyboard key: request the draw and remember the key for the draw's Boost Action window.
    if not host and not p.drawn and p.category == 0 and SHEATHED_PLAIN[p.index] and core.pressed("boost_action") then
        if boost.available("ACTION") and core.request_action(p.hunter, DRAW[1], DRAW[2]) then
            wp03.draw_boost = os.clock() + 1.0
        end

        return
    end

    -- Boost Action from idle, moving and Focus Mode. The beta always allows it there, and the Focus Mode motions
    -- are not in the exported tables.
    if not host and not cancel and p.drawn and chord(p)
        and on_action(p, "cIdle", "cMove", "cMoveStop", "cMoveTurn", "cAimIdle", "cAimWalk", "cAimWalkStop") then
        if boost.available("ACTION") then
            return wp03.start(p, "boost_action")
        end

        return
    end

    -- Spirit Charge while walking uses blend trees, which are not in the exported tables.
    -- ponytail: their Boost windows count as open once the charge is full, like in the standing loop.
    if not cancel and not host and on_action(p, "cKijinChargeWalk", "cKijinChargeWalkStop") and WP.charge
        and p.handling:call(WP.charge) == CHARGE_FULL then
        cancel, flags = WALK_CHARGE, WALK_CHARGE
    end

    if not cancel then
        return
    end

    -- Boost Action right after a draw. There is no cancel window, only the draw motion's _WpOnBoostAction track,
    -- with ATTACK_00, ATTACK_SP_B and ATTACK_01 held.
    local key = wp03.draw_boost ~= nil and os.clock() < wp03.draw_boost

    if not host and in_window(flags, "Basic02_WpOnBoostAction", frame) and boost.available("ACTION")
        and (key or (core.keep(p, "KEEP_ATTACK_00") and core.keep(p, "KEEP_ATTACK_SP_B") and core.keep(p, "KEEP_ATTACK_01"))) then
        wp03.draw_boost = nil
        return wp03.start(p, "boost_action")
    end

    -- Boost Action: buffered in the pre-cancel window, starts in the cancel window.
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

    -- BOOST_TRIGGER in a trigger window flashes the gauge if there is not enough
    if in_window(flags, "Basic02_BoostTriggerTiming", frame) and trigger_input(p) then
        boost.input("BOOST_TRIGGER")
    end

    -- Boost Trigger: a successful Foresight Slash or a full Spirit Charge can turn Boost on.
    local charging = on_action(p, "cKijinCharge", "cKijinChargeWalk", "cKijinChargeWalkStop")
    local earned = p.handling:get_field("IsMikiriSuccessed") == true

    if charging then
        earned = WP.charge ~= nil and p.handling:call(WP.charge) == CHARGE_FULL
    end

    if in_window(flags, "Basic02_BoostTriggerTiming", frame) and not boost.active and earned
        and boost.gauge >= boost.need() then
        wp03.window = true -- shows the sparkles, see bracer.cue

        if trigger_input(p) and boost.gauge >= boost.cost("BOOST_TRIGGER") then
            wp03.window = false -- no sparkles after the trigger
            boost.request("BOOST_TRIGGER")
            bracer.effect("PL_GAUNTLET_BOOST_TRIGGER")
            -- Lasts as long as the action that earned it. The charge actions pass it on to each other, but a
            -- Foresight does not pass it on to the charge.
            wp03.triggered = charging
        end
    end

    -- Foresight Slash while boosted, after it succeeded: at red it changes to the short motion, at other levels the
    -- follow-through plays faster.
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

    -- ponytail: the beta raises WP03_BOOST_RED_MIKIRI_SHORT from the red slash on. Here it starts with the short
    -- motion, because the cancel windows of the base game's motion are not exported.
    local red_short = foresight and p.bank == data.bank and p.motion_id == MIKIRI_SHORT
    wp03.red_short = red_short

    if red_short or (foresight and p.bank == data.main_bank and p.motion_id == MIKIRI_RED) then
        boost.keep = true -- Boost stays on during the red slash
    end

    if red_short then
        wp03.short_until = os.clock() + 0.2 -- for a Spirit Charge right after it
    end

    -- ATTACK_SP_01 during the boosted Foresight Whirl Slash is buffered from the pre-cancel window on, and carries
    -- over to the Spirit Charge after the short motion
    local sp01 = core.command(p, "ATTACK_SP_01") or (core.keep(p, "KEEP_ATTACK_SP") and core.command(p, "ATTACK_01"))
    local finish_open = in_window(cancel, "BOOST_ACTION_FINISH", frame)
    if foresight and sp01 and (finish_open or in_window(cancel, "Pre_BOOST_ACTION_FINISH", frame)) then
        wp03.pre_finish = true
    elseif not foresight and not charging then
        wp03.pre_finish = false
    end

    -- With that flag the ATTACK_SP row to the Spirit Roundslash is off (see the request hook). A short press goes
    -- to the Roundslash, a long one to the Spirit Charge, which starts in its loop, fully charged.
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

    -- Offset Slash while boosted:
    -- * from Spirit Charge: BOOST_TRIGGER, ATTACK_SP_01, or right after a Boost Trigger
    -- * from the boosted Foresight Whirl Slash: ATTACK_SP_01
    -- * from the charge after the short motion: the buffered input, immediately
    if not host and boost.active and ((charging and wp03.pre_finish) or (finish_open
        and ((charging and (wp03.triggered or trigger_input(p) or sp01)) or (foresight and (sp01 or wp03.pre_finish))))) then
        wp03.triggered, wp03.pre_finish = false, false

        if wp03.start(p, "finish") then
            wp03.host.charged = true
        end

        return
    end

    -- An Offset Slash from Spirit Charge that offset nothing has the normal ATTACK_SP follow-ups instead of the
    -- multislash (hold: Spirit Charge, tap: Spirit Blade I)
    if name == "finish" and host.charged and not host.parried then
        local held, was, need = wp03.sp_hold or 0, wp03.sp_was or 0, wp03.press_time(p)
        local to = (held >= need and in_window(cancel, "KIJIN_CHARGE", frame) and data.actions.cKijinCharge)
            or (held == 0 and was > 0 and was < need and in_window(cancel, "KIJIN_SLASH", frame) and data.actions.cKijinSlash1)
        if to and core.request_action(p.hunter, to[1], to[2]) then
            return
        end
    end

    -- Peerless Multislash: ATTACK_SP. From Spinning Crimson Slash it needs Boost. Not after an Offset Slash with a
    -- clean offset, that one goes to the Follow-up Crescent Slash. The Spirit Charge version has to have offset
    -- something.
    local pre, open = in_window(cancel, "Pre_BOOST_RENZOKU_SLASH", frame), in_window(cancel, "BOOST_RENZOKU_SLASH", frame)
    if (pre or open) and core.command(p, "ATTACK_SP") then
        wp03.multislash = true -- buffered until the cancel window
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

    -- Follow-up Crescent Slash: starts by itself after a clean offset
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

-- Plays a motion on a hunter sub layer the way the game does (startLinkedMotion_HunterSubActionCore), but by motion
-- id. Set any other way, the motion stays frozen. NO_GROUP makes the blend customizer skip it, so it does not put a
-- group's motion back.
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

-- Builds an ace.MOTION_SET_DETAIL from a motion's connect data. Without it the game cuts straight to the motion.
-- Layout: four Nullables (start frame, interpolation frames, mode, curve), each a flag with its value 4 bytes
-- later.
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

-- o: add (additive), moving (blend rate while moving), speed (how fast it gets there), forced (full blend from the
-- first frame), connect (connect data), start (start frame), observe (the game ends it when the base action
-- changes)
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
        rates:call(WP.rates_new, o.moving)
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

    if not started then -- a motion left there with nothing running it freezes that part of the body
        core.fail("sub motion", err)
        pcall(layer.call, layer, WP.blend_rate, 0.0)
        return false
    end

    return true
end

-- Runs three frames after sub_motion. Sets the motion directly if the layer did not take it.
local function sub_ensure(p, sub, bank, motion, add)
    local _, supporter = sub_parts(p)
    local layer = supporter and sub_layer(p, sub, add)
    if layer and not (layer:call(API.layer_bank) == bank and layer:call(API.layer_motion) == motion) then
        supporter:call(WP.set_motion, bank << 12 | motion, sub + (add and 8 or 3))
    end
end

-- Ends a sub layer's motion early with a 10 frame blend to empty, if it is still that motion.
local function sub_end(p, sub, bank, motion, add)
    local watcher = WP.watch_finish and sub_parts(p)
    local layer = watcher and sub_layer(p, sub, add)
    if layer and layer:call(API.layer_bank) == bank and layer:call(API.layer_motion) == motion then
        watcher:call(WP.watch_finish, sub)
    end
end

-- Scales a running sub layer (the customizer's external blend rate). The game resets it on the next start.
local function sub_rate(p, sub, rate)
    local _, _, customizer = sub_parts(p)
    if customizer and WP.custom_external then
        customizer:call(WP.custom_external, sub, rate)
    end
end

-- Focus Mode in the sheathing moves: the hunter turns toward the aim from AIM_TURN_START degrees off until it is
-- within AIM_TURN_STOP.
-- `turning` is nil, "L", "R" or "STOP". Returns "L" or "R" to start a turn, "KEEP", "STOP" or nil.
local function aim_turn_state(p, turning)
    local context = WP.context and p.hunter:call(WP.context)
    local arg = context and WP.action_arg and context:call(WP.action_arg)
    local angle = angle_to(p, arg and WP.look_dir and arg:call(WP.look_dir))
    if not angle then
        return nil
    end

    if angle > AIM_TURN_START and turning ~= "L" then
        return "L"
    end

    if angle < -AIM_TURN_START and turning ~= "R" then
        return "R"
    end

    if turning == "L" then
        return angle <= AIM_TURN_STOP and "STOP" or "KEEP"
    end

    if turning == "R" then
        return angle >= -AIM_TURN_STOP and "STOP" or "KEEP"
    end

    return turning and "KEEP" or nil
end

-- Turn window: _ActionFlag2 for Double Slash and the knockdown sheathe, PHASE_3 of motion 22 for the finisher.
local function aim_turn_window(p)
    local host = wp03.host
    if not (host and host.applied and not host.stale and host.bank == data.bank and p.bank == data.bank) then
        return false
    end

    local context = WP.is_aim and WP.context and p.hunter:call(WP.context)
    if not (context and context:call(WP.is_aim) == true) then
        return false
    end

    local m, _, flags = tracks(p)

    if host.name == "double_slash" or host.name == "down_sheathe" then
        return in_window(flags, "ActionFlag2", p.frame)
    end

    return host.name == "renzoku_finish" and p.motion_id == 22 and m ~= nil
        and key_at(m.motion_phase, p.frame) == "PHASE_3"
end

local function aim_turn(p)
    local turning = wp03.turning
    local stepping = turning == "L" or turning == "R"

    if not aim_turn_window(p) then
        if stepping then
            sub_end(p, 4, data.bank, AIM_TURN_STEP[turning])
        end

        wp03.turning = nil
        return
    end

    local state = aim_turn_state(p, turning)
    if state == "L" or state == "R" then
        local motion = AIM_TURN_STEP[state]

        sub_motion(p, 4, data.bank, motion, {
            moving = 1.0,
            speed = 1.0,
            observe = true,
            connect = data.sub_connect and data.sub_connect[motion],
        })

        wp03.turning = state
        stepping = true
    elseif state ~= "KEEP" then
        if stepping then
            sub_end(p, 4, data.bank, AIM_TURN_STEP[turning])
        end

        wp03.turning = state
        return
    end

    if stepping and WP.aim_look then
        p.hunter:call(WP.aim_look, AIM_TURN_RATE)
    end
end

-- Boost gestures with the weapon sheathed. The motion plays on the left arm, head and right arm as masked copies,
-- plus an additive one for body and legs, each on its own sub layer. It fades out while moving
-- (_OverwriteMovingBlendRate).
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
        s.requested = true -- _ActionTrg1 turns Boost on

        if boost.available("BOOST") then
            switch_on(true)
        end
    end

    if not s.sounded and s.frame >= set.sound[1] then
        s.sounded = true -- from the motion's sound track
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

        -- Boost still turns on if the gesture is cut short before its trigger frame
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

-- Boost gestures with the weapon drawn. The upper body motion is on sub layer 0. The full body one (the motion
-- before it) is on sub layer 1 and only shows while standing. `from` is the frame to continue from after the
-- standing version.
local function gesture(p, name, from, requested)
    local upper = UPPER[name]
    local m = data.motions[upper]
    if not m then
        return false
    end

    if on_action(p, "cWpMoveOff") then -- the dash button started a sheathe, the gesture replaces it
        local move = data.actions.cMove
        if move then
            core.request_action(p.hunter, move[1], move[2])
        end
    end

    local connect = data.sub_connect or {}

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
        g.sounded = true -- from the motion's sound track
        sound.trigger(p.hunter, GESTURE_SOUND[g.name][2])
    end

    if g.ticks == 3 then
        sub_ensure(p, 0, data.bank, g.motion)
        sub_ensure(p, 1, data.bank, g.motion - 1)
    end

    if g.name == "boost_on" and not g.requested and m.trigger and frame >= m.trigger.ActionTrg1[1] then
        g.requested = true -- _ActionTrg1 turns Boost on

        if boost.available("BOOST") then
            switch_on(true)
        end
    end

    -- The hunter stopped, so continue as the standing version from the same frame. Not in Focus Mode, where the
    -- base action stays in the aiming stance.
    if not wp03.host and p.drawn and MOVES[g.name] and frame < m.frames - 20 and on_action(p, "cIdle", "cIdleTurn") then
        gesture_off(p, g)

        if wp03.start(p, g.name) then
            wp03.host.requested, wp03.host.resume, wp03.host.sounded = g.requested, frame, g.sounded
        elseif g.name == "boost_on" and not g.requested and boost.available("BOOST") then
            switch_on()
        end

        return
    end

    -- a moving hunter drops the gesture from GESTURE_FADE on
    if frame >= GESTURE_FADE and on_action(p, "cMove", "cMoveTurn", "cAimWalk") then
        g.rate = math.max(0, g.rate - 2.0 * dt)
        sub_rate(p, 0, g.rate)
    end

    -- in Focus Mode the beta goes to cAimStart once the motion is in PHASE_1
    local aim = aiming(p)

    local plain = on_action(p, "cIdle", "cIdleTurn", "cMove", "cMoveStop", "cMoveTurn", "cWpMoveOff", "cAimIdle",
        "cAimWalk", "cAimWalkStop")
    local over = not p.drawn or wp03.host ~= nil or g.rate <= 0 or frame >= m.frames - 1
        or (aim and phase_now(m, frame) == "PHASE_1") or not plain
    if over then
        gesture_off(p, g)

        -- Boost still turns on if the gesture is cut short before its trigger frame
        if g.name == "boost_on" and not g.requested and boost.available("BOOST") then
            switch_on()
        end

        -- aiming is a sub action too, so request it again
        if aim and plain and p.drawn and not wp03.host then
            core.request_sub(p.hunter, "app.WpCommonSubAction.SetID", "AIM_START")
        end
    end
end

-- Boost on (BOOST_ONOFF_TRIGGER in the beta).
local function boost_on(p)
    if not core.pressed("boost_toggle") then
        return
    end

    wp03.no_sheathe = os.clock() + 0.3 -- one of the two buttons is dash, which would sheathe
    local _, _, flags = tracks(p)
    if in_window(flags, "Basic02_BoostOnDisableInAction", p.frame) then
        return
    end

    boost.input("BOOST")

    -- The dash button usually comes in first and starts a sheathe. The beta cancels that into the gesture.
    if not p.drawn and p.category == 0 and SHEATHED_PLAIN[p.index] then -- sheathed, standing or moving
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

    -- Focus Mode counts as moving: the base action returns to the aiming stance and the sub layers keep the gesture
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
        wp03.boosted = boost.active -- new hunter, so Boost did not just run out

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

    if wp03.owed then -- the multislash's carrier ended before the finisher was requested
        wp03.owed = wp03.owed > 1 and wp03.owed - 1 or nil

        if not wp03.host and on_action(p, "cIdle", "cMove") and wp03.start(p, "renzoku_finish") then
            wp03.owed = nil
        end
    end

    if wp03.host then
        drive(p, wp03.host, dt)
    end

    local loop = wp03.charge_loop
    if loop then -- full Spirit Charge after the short Foresight: its loop, after the link motion
        loop.tries = loop.tries - 1

        if on_action(p, "cKijinCharge") then
            local bank, id = loop.motion >> 12, loop.motion & 0xFFF
            local link = link_for(data.bank, MIKIRI_SHORT, bank, id)
            if not ((p.bank == bank and p.motion_id == id) or (link and p.bank == data.bank and p.motion_id == link[3])) then
                play(p, bank, id, { data.bank, MIKIRI_SHORT }) -- the start motion won, so set the loop a frame later
            end

            wp03.charge_loop = nil
        elseif loop.tries <= 0 then
            wp03.charge_loop = nil
        end
    end

    -- the beta has a link motion here, the base game does not (after the short Foresight)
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

    if wp03.quick_charge then -- waits for the charge's doEnter hook
        wp03.quick_charge = wp03.quick_charge > 1 and wp03.quick_charge - 1 or nil
    end

    -- tracks that need Boost, on motions both games have (Crimson Slash II and III)
    local boosted = boost.active and p.bank == data.main_bank and data.boosted[p.motion_id] or nil
    if boosted and boosted.when == "foresight"
        and not (on_action(p, "cMikiriSlash") and p.handling:get_field("IsMikiriSuccessed") == true) then
        boosted = nil
    end

    bracer.tracks(p, (p.bank == data.bank and entry) or boosted or nil,
        wp03.host and wp03.host.charged and VIA_FILTERS or nil)
    -- Sounds of the weapon effects in the motion's tracks. Only the hunter's sound container has them, so they have
    -- to be played from here.
    local sounds = p.bank == data.bank and entry and entry.effect_sounds or nil
    local from = (sounds and sounds == wp03.heard and p.frame >= wp03.heard_at - 10) and wp03.heard_at or -1

    -- motion sequence filters these effects depend on
    local filters = {
        [VIA_CHARGE] = wp03.host ~= nil and wp03.host.charged == true,
        [BURST_FILTER[1]] = next(records) ~= nil,
    }

    local humming -- the looping effect on this frame

    for _, s in ipairs(sounds or {}) do
        if (s.when == nil or filters[s.when]) and not (s.unless ~= nil and filters[s.unless]) then
            if s.stop then
                if p.frame >= s.frame and (s.to == nil or p.frame <= s.to) then
                    humming = s
                end
            elseif s.frame > from and s.frame <= p.frame then
                sound.trigger(p.hunter, s.trigger)
            end
        end
    end

    -- An effect with a stop sound loops. It keeps playing across motions while the effect is there, then gets its
    -- stop.
    local looping = wp03.looping
    if looping and not (humming and humming.trigger == looping.trigger) then
        sound.trigger(p.hunter, looping.stop)
        looping = nil
    end

    if humming and not looping then
        sound.trigger(p.hunter, humming.trigger)
    end

    wp03.looping = humming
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
    -- from both buttons down until both are released, plus a moment (see camera_commands)
    local pad = core.cfg.pad_boost_toggle or 0
    local down = (core.buttons or 0) & pad
    if pad ~= 0 and (down == pad or (wp03.chord and down ~= 0)) then
        wp03.chord = os.clock() + 0.3
    end

    if wp03.chord and os.clock() > wp03.chord then
        wp03.chord = nil
    end

    boost_on(p)

    -- When Boost runs out in a plain stance with the weapon drawn, the hunter plays the Boost off gesture. It is a
    -- sub action, so it interrupts nothing. The beta skips it in Focus Mode.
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
    local asked = chord(p) -- the gauge flashes if there is not enough for it
    if asked and not wp03.asked then
        boost.input("ACTION")
    end

    wp03.asked = asked
    rules(p, dt)
    aim_turn(p)

    if WP.motion_speed and (wp03.speed_now or wp03.sped) then -- the beta sets the motion speed every frame
        p.hunter:call(WP.motion_speed, wp03.speed_now or 1.0)
        wp03.sped = wp03.speed_now ~= nil
    end

    wp03.buttons = core.buttons or 0
    bracer.cue(wp03.window, p.hunter)
    core.guard("hit groups", share_hits, p)
    update_burst(p, dt)
end

-- A successful Offset Slash raises the spirit level. The beta does it in onParrySuccess for HIT and SUCCESS, and in
-- onParryHit for RECOIL.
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
                p.handling:set_field("_IsAuraStop", true) -- holds the new level's gauge for _AuraStopTime
            end
        elseif WP.aura_gauge and WP.holder_add then
            -- at red it refills the spirit gauge instead, less each time while the level lasts
            local amount = RED_RECOVER[math.min(wp03.red_parries, 3) + 1]
            wp03.red_parries = wp03.red_parries + 1
            local gauge = p.handling:call(WP.aura_gauge)
            if gauge and amount > 0 then
                gauge:call(WP.holder_add, amount, false)
            end
        end
    end)
end

-- Hits of the Instant are stored for the delayed slashes, same as the normal Iai Spirit Slash. The slashes start
-- once the counter succeeded.
-- ponytail: the beta skips hits whose damage object has flag bit 14 set, that is not checked here.
local function instant_hit(p, hit)
    local wp = p.handling
    local list = wp:get_field("_IaiDelayHitInfo")

    -- the game's own handler ignored the hit
    if not list or wp:get_field("_IsHit") ~= true then
        return
    end

    if list:call("get_Count") == hit.count then
        local record = wp:call(WP.delay_info, hit.info, true)
        if record then
            list:call("Add", record)
            wp03.instant = true -- these use the stronger delayed slashes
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

-- After the short red Foresight the Spirit Charge starts in its loop with charge speed type 3. The base game's
-- doEnter reads the speed type from the combo level if there is one, so set that for the call. The loop motion is
-- set on the next update, because doEnter's own motion wins over one set in the hook.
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
    -- doEnter just set the start motion, so put the loop over it. The next update checks that it stayed.
    play(p, CHARGE_LOOP >> 12, CHARGE_LOOP & 0xFFF, { data.bank, MIKIRI_SHORT })
    wp03.charge_loop = { motion = CHARGE_LOOP, tries = 3 }
end

-- After the short Foresight the beta starts the charge's two upper body motions at blend rate 0 and never adds the
-- KijinChargeStart filter.
local DETAIL = sdk.find_type_definition("app.HUNTER_MOTION_SUB_SET_DETAIL")

local function quiet_sub_start(args)
    sdk.set_native_field(args[3], DETAIL, "<BlendRate>k__BackingField", 0.0)
    sdk.set_native_field(args[3], DETAIL, "<BlendZeroStartWhenMotionEmpty>k__BackingField", true)
end

-- The base game's sub action adds that filter on enter and on every update, so remove it again here. Filter words
-- are indexed [layer, page], the bit is the filter number.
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

-- Button guide. Returns the guide id to show instead of the carrier's, and optionally the id of a state on top of
-- it (a "program call", the way the game shows states of its own moves).
wp03.guide_rules = data.guide
wp03.guide_type = core.enum("app.ACTION_GUIDE_VIEW_PARAM_TYPE", "WP03")

local function guide_now(p, category, index)
    local ids, host = data.guide and data.guide.ids, wp03.host
    -- a move counts from the first frame of its carrier, before its motion is set
    local name = host and category == host.action[1] and index == host.action[2] and host.name
    local wp = p.handling

    if name == "double_slash" or name == "renzoku_finish" or name == "down_sheathe" then
        -- Special Sheathe offers the Instant only during PHASE_2 of the move before it. Right after a start the
        -- snapshot still has the previous motion, so check that it is this move's.
        local phase = not host.stale and host.bank == data.bank and p.bank == data.bank and p.motion_id == host.motion
            and phase_now(data.motions[p.motion_id], p.frame)
        local state

        if host.applied and (host.bank ~= data.bank or phase == "PHASE_3") then
            state = ids.WP03_IAI_WP_OFF_MISS
        elseif phase == "PHASE_2" then
            state = ids.WP03_IAI_WP_OFF_TRUE
        end

        -- the knockdown sheathe has no name, it uses the sheathe's id
        if name == "down_sheathe" then
            return ids.WP03_IAI_WP_OFF_TRUE, state ~= ids.WP03_IAI_WP_OFF_TRUE and state or nil
        end

        return name == "double_slash" and ids.WP03_EXP_IAI_MOVE_WP_OFF_SLASH or ids.WP03_EXP_BOOST_RENZOKU_SLASH_FINISH,
            state
    elseif name == "finish" then
        if not host.charged then
            return ids.WP03_EXP_BOOST_ACTION_FINISH
        end

        local met = host.parried == PARRY_HIT or host.parried == PARRY_RECOIL
        return ids.WP03_EXP_BOOST_ACTION_FINISH_VIA_KIJIN_CHARGE,
            met and ids.WP03_EXP_BOOST_ACTION_FINISH_MIDDLE_SUCCESS or nil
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

    -- with Boost on, the second and third slash have Boost versions, and red is a state of those
    if on("cSlash2") then
        return ids.WP03_EXP_BOOST_SLASH_TWO, red and ids.WP03_EXP_BOOST_SLASH_TWO_REDMODE or nil
    end

    if on("cSlash3") then
        return ids.WP03_EXP_BOOST_BESIDE, red and ids.WP03_EXP_BOOST_BESIDE_REDMODE or nil
    end

    if on("cMikiriSlash") then -- boosted Foresight: the results are states of the action's own id
        local state

        if wp:get_field("IsMikiriHitSuccessed") == true then
            state = red and ids.WP03_EXP_BOOST_MIKIRI_SLASH or ids.WP03_EXP_BOOST_MIKIRI_SLASH_HIT
        elseif not red and wp:get_field("IsMikiriSuccessed") == true then
            state = ids.WP03_EXP_BOOST_MIKIRI_SLASH_SUCCESS
        end

        local action = state and WP.action_object and WP.own_guide
            and p.hunter:call(API.base_controller):call(WP.action_object)
        if action and action:get_type_definition():is_a("app.cHunterBaseActionBase") then
            return action:call(WP.own_guide), state
        end

        return state
    end
end

local shown -- last ids returned, and the action they were for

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
        shown = { id = id, call = call, category = category, index = index }
    elseif host and not host.applied and shown and shown.category == category and shown.index == index then
        -- The next move's carrier has not started yet, so keep the same ids. Without the state, the old move's
        -- plain name shows for a frame and the training log records that as the next move.
        return shown.id, shown.call
    elseif not host then
        shown = nil
    end

    return id, call
end

-- Rows that only show with Boost on, or only in a Boost Trigger window.
function wp03.guide_when(when)
    if when == "trigger" then
        return wp03.window == true
    end

    -- base game row that a Boost row replaces
    if when == "noboost" then
        return not boost.active
    end

    return boost.active and not wp03.window
end

-- Training area: the three Boost combos replace the game's own while Boost is on.
wp03.combo_rules = data.combo and WP.combo_table and { table = WP.combo_table, rows = data.combo.rows }

function wp03.combo_when()
    return wp03.guide_when("boost")
end

-- Filters weapon action requests from the game's command table.
-- * During a move, only what the beta's table allows from it goes through.
-- * After Crimson Slash III a short ATTACK_SP is Spirit Roundslash in the beta, Spirit Blade I in the base game.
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
            -- in the beta the end of the multislash goes to the finisher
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
            -- boosted red Foresight Whirl Slash: no ATTACK_SP to the Roundslash
            if class == "cKijinSlashRound" and wp03.red_short and on_action(p, "cMikiriSlash") then
                return "refuse"
            end

            local third = (class == "cKijinSlash1" or class == "cKijinSlash1NoCombo") and on_action(p, "cSlash3")
            return third and WP.aura and p.handling:call(WP.aura) == RED and "round" or nil
        end

        local verdict = "refuse"

        if not host.applied then -- a move was requested, so the old action must not take the same buttons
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

-- The dash button is half of the Boost on chord and sheathes the weapon. The beta has WEAPON_MOVE_OFF_DISABLE for
-- that. The base game does not, so the sheathe is refused here.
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

-- The camera button (R3 by default) is the other half of the chord. Before cPlayerCameraCommandOperator updates:
-- * during the chord the camera gets nothing from the button, and a pending reset is dropped
-- * without the other button, the lock-on toggle waits CHORD_WAIT, then goes through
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
        -- the beta marks some hits with _ActionIntValue, which the base game's hit data does not have
        local instant

        sdk.hook(sdk.find_type_definition("app.HunterCharacter"):get_method(WP.hit), function(args)
            local host, p = wp03.host, core.player
            if not host or not p or sdk.to_managed_object(args[2]):get_address() ~= p.hunter:get_address() then
                return
            end

            if host.name == "close_slash" then
                host.struck = true -- 2: the second Follow-up Crescent Slash needs the first one to hit
            elseif host.name == "renzoku" then
                -- 1: multislash hits (request set 952)
                core.guard("multislash record", remember, sdk.to_managed_object(args[3]))
            elseif host.name == "iai_instant" and WP.delay_info then
                -- 3: handled after the game's own handler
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
        -- the Instant's delayed slashes have their own shells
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
            local starting, quiet -- the sub action entering after the short Foresight, then its address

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
