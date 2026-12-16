local core = require("ascendance.core")
local boost = require("ascendance.boost")
local bracer = require("ascendance.bracer")
local fx = require("ascendance.fx")
local kit = require("ascendance.kit")
local sound = require("ascendance.sound")
local data = require("ascendance.data.wp03")

local TACHI = core.enum("app.WeaponDef.TYPE", "TACHI")
local wp03 = { type = TACHI, host = nil, ready = false, red_parries = 0, rest = {}, turns = {}, roots = {} }

wp03.rules = data.boost
wp03.effects = { data.burst.effect, data.burst.instant.path }

wp03.sounds = {
    file = "11_TriggerInfoList/2_00_00/Weapon/HunterWp03_Effect_2_00_00_TriggerInfoListData.user",
    trigger = 1113993379, -- one id from that list
    media = "12_Bank/2_00_00/Weapon/Wp03/Wp03_2_00_00_m_BankListData.user",
    bank = "Wp03_Cmn_2_00_00_m",
}

local API = core.API

local WP = core.api {
    aura = { "app.cHunterWp03Handling", "get_AuraLevel()" },
    add_aura = { "app.cHunterWp03Handling", "addAuraLevel()" },
    charge = { "app.cHunterWp03Handling", "get_RealKijinChargeLv()" },
    parry_success = { "app.cHunterWeaponHandlingBase", "onParrySuccess(app.HunterDef.PARRY_STATE)" },
    parry_hit = { "app.cHunterWeaponHandlingBase", "onParryHit(app.HunterDef.PARRY_STATE, via.GameObject, via.vec3)" },
    hit = { "app.HunterCharacter", "evHit_AttackPostProcess(app.HitInfo)" },
    use_sharpness = { "app.cHunterWeaponHandlingBase", "consumeKireajiFromAttack(app.HitInfo)" },
    weapon_flag = { "app.HunterCharacter", "checkWeaponContinueFlag(app.WeaponDef.CONTINUE_FLAG)" },
    damage_owner = { "app.HitInfo", "get_DamageOwner()" },
    arg_aim = { "app.cHunterActionArg", "get_IsAim()" },
    start_look = { "app.cHunterActionArg", "get_StartCameraLookAtDir()" },
    camera_turn = { "app.cHunterCameraRequest",
        "requestRotateOverwrite(via.vec3, System.Nullable`1<System.Single>, System.Nullable`1<via.curve.EaseType>, System.Boolean, System.Boolean)" },
    body_effect = { "app.cHunterEffect", "playBodyEffect(app.EffectID_Common.ID, app.cEffectOverwriteParams)" },
    aura_gauge = { "app.cHunterWp03Handling", "get_AuraGauge()" },
    handling_update = { "app.cHunterWp03Handling", "doUpdate()" },
    handling_reset = { "app.cHunterWp03Handling", "reset()" },
    holder_add = { "app.cValueHolderF", "add(System.Single, System.Boolean)" },
    stamina = { "app.HunterCharacter", "get_HunterStamina()" },
    use_stamina = { "app.cHunterStamina", "requestUseStaminaContinuous(System.Single)" },
    stamina_left = { "app.cHunterStamina", "get_Stamina()" },
    stamina_enough = { "app.cHunterStamina", "checkStaminaEnough(System.Single, System.Boolean)" },
    on_status = { "app.HunterCharacter", "onHunterStatusFlag(app.HunterDef.STATUS_FLAG)" },
    context = { "app.HunterCharacter", "get_HunterContext()" },
    extend = { "app.HunterCharacter", "get_HunterExtend()" },
    camera_request = { "app.cHunterContext", "get_CameraRequest()" },
    camera_flag = { "app.cHunterCameraRequest", "onFlag(app.cHunterCameraRequest.FLAG)" },
    action_arg = { "app.cHunterContext", "get_ActionArg()" },
    parry_target = { "app.cHunterWeaponHandlingBase", "get_ParryTarget()" },
    turn = { "app.CharacterBase", "turnDirection(via.vec3, System.Single, ace.AceUtil.DIR4_FBLR)" },
    object = { "app.CharacterBase", "get_GameObject()" },
    transform = { "via.GameObject", "get_Transform()" },
    forward = { "via.Transform", "get_AxisZ()" },
    valid = { "via.GameObject", "get_Valid()" },
    motion_speed = { "app.HunterCharacter", "set_ActionMotionSpeed(System.Single)" },
    look_dir = { "app.cHunterActionArg", "get_CameraLookAtDir()" },
    stamina_use = { "app.cHunterStamina", "requestUseStaminaTrigger(System.Single)" },
    action_object = { "ace.cActionController", "get_CurrentAction()" },
    root_delta = { "app.HunterCharacter", "adjustMotionRootDelta(via.vec3, via.Quaternion)" },
    warp = { "app.HunterCharacter", "requestPhantomWarp(via.vec3, System.Nullable`1<via.Quaternion>, System.Single, "
        .. "System.Nullable`1<ace.mcPhantomWarp.OPTION>)" },
    renki = { "app.cHunterWp03Handling", "checkRenkiEnough(app.Wp03Def.KIJIN_ACTION_TYPE)" },
    charge_speed = { "app.cHunterWp03Handling", "set_KijinChargeSpeedType(app.Wp03Def.KIJIN_CHARGE_SPEED_TYPE)" },
    turn_to = { "app.cHunterActionBase",
        "startAngleYRotToTarget(via.vec3, System.Single, app.mcAngleYRotator.SET_TYPE, via.curve.EaseType)" },
    start_turn = { "app.HunterCharacter",
        "beginActionStartTurn(app.cHunterBaseActionBase, app.HunterDef.ACTION_START_TURN_TYPE)" },
    request = { "app.btable.PlCommand.cRequestAction",
        "success(app.cPlayerBTableCommandWork, app.btable.PlCommand.cRequestActionArg)" },
    press_check = { "app.btable.PlCommand.cWp03AttackSPInputTypeCheck",
        "executeNormal(app.cPlayerBTableCommandWork, app.btable.PlCommand.cWp03AttackSPInputTypeArg)" },
    request_full = { "app.btable.PlCommand.cRequestActionFull",
        "success(app.cPlayerBTableCommandWork, app.btable.PlCommand.cRequestActionFullArg)" },
    delay_info = { "app.cHunterWp03Handling", "makeDelayShellInfo(app.HitInfo, System.Boolean)" },
    iai_success = { "app.cHunterWp03Handling", "doOnIaiKijinMikiriSuccessed()" },
    skill = { "app.HunterCharacter", "get_HunterSkill()" },
    sheathe_rate = { "app.cHunterSkill", "getSkillWpOffIaiMotionSpeedRate()" },
    draw_skill = { "app.cHunterSkill", "startBttoWaza(System.Boolean)" },
    end_draw_skill = { "app.cHunterSkill", "disableBattoPowerFlag()" },
    is_aim = { "app.cHunterContext", "get_IsAim()" },
    aim_look = { "app.HunterCharacter", "rotateAimTurnLook(System.Single)" },
    own_guide = { "app.cHunterBaseActionBase", "get_ActionGuideID()" },
    aim_type = { "app.cHunterContext", "get_AimType()" },
    aim_dir = { "app.HunterCharacter", "getAimTurnWpOffsetDir(app.WeaponDef.TYPE)" },
    y_rotator = { "app.HunterCharacter", "startAngleYRotator(System.Single, System.Single, "
        .. "app.mcAngleYRotator.SET_TYPE, via.curve.EaseType, System.Boolean)" },
    flag_on = { "app.HunterCharacter", "onHunterContinueFlag(app.HunterDef.CONTINUE_FLAG)" },
    on_ground = { "app.CharacterBase", "get_Landed()" },
    dash_through = { "app.cHunterBaseActionBase", "throughCollision_Dash()" },
    no_pickup = { "app.HunterCharacter", "requestGiveUpRidePorter()" },
    charge_enter = { "app.Wp03Action.cKijinCharge", "doEnter()" },
    charge_sub_enter = { "app.Wp03SubAction.cKijinCharge", "doEnter()" },
    action_owner = { "app.cHunterActionBase", "get_Chara()" },
    combo_lv = { "app.cHunterWp03Handling", "get_KijinComboLv()" },
    set_combo_lv = { "app.cHunterWp03Handling", "set_KijinComboLv(app.Wp03Def.KIJIN_COMBO_LV)" },
    cancel = { "app.HunterCharacter", "checkCancelMotion(app.ACTION_CANCEL_INDEX, System.Boolean)" },
    pre_cancel = { "app.HunterCharacter", "checkPreCancelMotion(app.ACTION_CANCEL_INDEX)" },
    table_flag = { "app.HunterCharacter", "checkHunterBTableCommandFlag(app.HunterDef.BTABLE_COMMAND_FLAG)" },
    hunter_status = { "app.HunterCharacter", "get_HunterStatus()" },
    down_time = { "app.cHunterStatus", "get_DurationActionTimer()" },
    hunter_motion = { "app.HunterCharacter", "get_HunterMot()" },
    base_seq = { "app.HunterCharacter.cMotionSupporter", "get_BaseBasicMotionSeq()" },
    seq_phase = { "app.motion_track.HunterBasic", "get_ActionPhase()" },
    sub_start = { "app.HunterCharacter.cMotionSupporter",
        "startLinkedMotion_HunterSubActionCore(app.HUNTER_MOTION_SUB_SET_DETAIL, app.PlayerSubMotionUtil.BlendRatePack, System.Boolean)" },
    charge_sub_update = { "app.Wp03SubAction.cKijinCharge", "doUpdate()" },
    -- the typo is the game's
    combo_table = { "app.user_data.cActionGuideDataSetting", "get_ActionGuideData_Wp03Cobmo()" },
    dodge_judge = { "app.btable.PlCommand.cDodgeTypeJudge",
        "judge(app.cPlayerBTableCommandWork, app.btable.PlCommand.cOptionArg)" },
    combat_enemies = { "app.HunterCharacter", "get_CombatEnemyList()" },
    enemy_count = { "System.Collections.Generic.List`1<app.TARGET_ACCESS_KEY>", "get_Count()" },
    fall_check = { "app.btable.PlCommand.cNoGroundHighToRequestAction",
        "executeCheck(app.cPlayerBTableCommandWork, app.btable.PlCommand.cRequestActionArg)" },
    slash_dir = { "app.Wp03Action.cSlash1", "judgeSlashDir()" },
    spirit_dir = { "app.Wp03Action.cKijinSlashBase", "judgeSlashDir()" },
    aim_attack = { "app.cHunterActionArg", "get_IsAimAttack()" },
    start_dir = { "app.cHunterActionArg", "get_StartInputWorldDir()" },
    start_on = { "app.cHunterActionArg", "get_IsEnableStartInputWorldDir()" },
    action_dir = { "app.cHunterActionArg", "get_StartActionInputWorldDir()" },
    set_action_dir = { "app.cHunterActionArg", "set_StartActionInputWorldDir(via.vec3)" },
}

local BURST = core.api {
    hit_position = { "app.HitInfo", "get_Position()" },
    near_joint = { "app.HitInfo", "getNearJoint()" },
    attack_data = { "app.HitInfo", "get_AttackData()" },
    damage_data = { "app.HitInfo", "get_DamageData()" },
    damage_object = { "app.HitInfo", "get_DamageObj()" },
    effect_params = { "app.cEffectOverwriteParams", ".ctor()" },
    effect_at = { "app.cEffectOverwriteParams", "set_Pos(via.vec3)" },
    effect_placed = { "app.cEffectOverwriteParams", "set_IsUpdatePos(System.Boolean)" },
    joint_valid = { "via.Joint", "get_Valid()" },
    joint_position = { "via.Joint", "get_Position()" },
    joint_rotation = { "via.Joint", "get_Rotation()" },
    valid = { "via.GameObject", "get_Valid()" },
    weapon = { "app.HunterCharacter", "get_Weapon()" },
    info_init = { "app.cShellShootingInfo", ".ctor()" },
    start_pos = { "ace.cShellShootingInfoBase", "set_StartPos(System.Nullable`1<via.vec3>)" },
    start_rot = { "ace.cShellShootingInfoBase", "set_StartRot(System.Nullable`1<via.Quaternion>)" },
    create_shell = { "app.Weapon",
        "createShell(System.Int32, app.cShellShootingInfo, System.Action`1<ace.ShellBase>)" },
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

local GROUND = core.api {
    updated = { "app.HunterCharacter", "doLateUpdateMiddle()" }, -- runs right after updateGround
    now = { "app.CharacterBase", "get_GroundInfo()" },
    before = { "app.CharacterBase", "get_GroundInfoPrev()" },
    height = { "app.CharacterBase", "get_GroundHeight()" },
    detect = { "app.CharacterBase", "detectGround()" },
    slope = { "app.CharacterBase", "updateSlopeInfo()" },
    is_landed = { "app.CharacterBase", "checkIsLanded(app.cGroundInfo)" },
    no_landing = { "app.CharacterBase", "get_IsLandIgnoreTime()" },
    set_landed = { "app.CharacterBase", "set_Landed(System.Boolean)" },
    stop_fall = { "app.cCharacterGravity", "land()" },
    move_to = { "via.Transform", "set_Position(via.vec3)" },
    info_object = { "app.cGroundInfo", "get_GameObject()" }, -- unused, lets lua_check see the type's fields
}

local LEDGE = 1.0 -- metres, constant in the beta's updateGround (0x52f5c6b)

local STEP = core.api {
    update = { "app.Wp03Action.cIaiWpOff", "doUpdate()" }, -- the finisher's carrier
    frames = { "app.cCharacterActionBase", "get_CharaDeltaTime()" },
    ask = { "app.HunterCharacter",
        "enabledFrontWallCheck(System.Single, System.Single, System.Single, System.Single)" },
    checker = { "app.HunterCharacter", "get_FrontWallChecker()" },
    set_reach = { "app.mcFrontWallChecker", "set_CheckDist(System.Single)" },
    has_top = { "app.mcFrontWallChecker", "get_IsUpperGroundDetect()" },
    wall = { "app.HunterCharacter", "get_FrontWallInfo()" },
    hit = { "app.cCharacterWallInfo", "get_Contact()" },
    distance = { "app.cCharacterWallInfo", "get_WallDist()" },
    top = { "app.HunterCharacter", "get_FrontUpperGroundInfo()" },
    height = { "app.cCharacterGroundInfo", "get_GroundHeight()" },
    flag = { "app.CharacterBase", "onContinueFlag(app.CharacterDef.CONTINUE_FLAG)" },
}

-- constants of the finisher's stepUp and checkStartStepUp (beta 0xeda960, 0x5debfc0)
local STEP_REACH = 3.0 -- metres, length of the wall check
local STEP_NEAR, STEP_HIGHEST = 1.0, 1.0 -- metres, distance and height of a step
local LIFT_OVER = -0.5 -- frames, the lift ends when its timer is down to this
local ZERO_GRAVITY = core.enum("app.CharacterDef.CONTINUE_FLAG", "ZERO_GRAVITY")
local ENEMY_READY = core.enum("app.EnemyDef.FLAG_BIT", "DONE_CONTEXT_SETUP_END")
local BURST_FILTER = { 19, 1 } -- Wp03_MotSeqFilter.Vfx_BoostRenzokuFinishDelayShell: { filter, page }
local RED = core.enum("app.Wp03Def.AURA_LEVEL", "RED")
local CHARGE_FULL = core.enum("app.Wp03Def.KIJIN_CHARGE_LV", "LV3")
local AURA_NONE = core.enum("app.Wp03Def.AURA_LEVEL", "NONE")
local PARRY_HIT = core.enum("app.HunterDef.PARRY_STATE", "HIT")
local KEEP_SHARP = core.enum("app.WeaponDef.CONTINUE_FLAG", "DISABLE_KIREAJI_CONSUME")
local PARRY_SUCCESS = core.enum("app.HunterDef.PARRY_STATE", "SUCCESS")
local PARRY_RECOIL = core.enum("app.HunterDef.PARRY_STATE", "RECOIL")
local HYPER_ARMOR = core.enum("app.HunterDef.STATUS_FLAG", "HYPER_ARMOR")
local NO_START_TURN = core.enum("app.HunterDef.ACTION_START_TURN_TYPE", "NONE")
local FRONT = core.enum("ace.AceUtil.DIR4_FBLR", "F")
local P = data.params -- the beta's action data, global parameters and stamina costs
local RED_RECOVER = P.red_recover -- spirit gauge seconds, less for each offset while the level stays red
local STANCE_STAMINA = P.stance_stamina -- per second
local HOMING_TURN, FAST_TURN, INPUT_TURN = P.homing_turn, P.fast_turn, P.input_turn -- degrees per second
local DASH_SCALE_FROM = P.dash_scale_from -- motion 520/25 reads its dash target at this frame
local ROUND = core.enum("app.Wp03Def.KIJIN_ACTION_TYPE", "KIJIN_SLASH_ROUND")
local CHARGE_FASTEST = core.enum("app.Wp03Def.KIJIN_CHARGE_SPEED_TYPE", "FROM_KIJIN3")
local COMBO_SECOND = core.enum("app.Wp03Def.KIJIN_COMBO_LV", "FROM_KIJIN2")
local COMBO_THIRD = core.enum("app.Wp03Def.KIJIN_COMBO_LV", "FROM_KIJIN3")
local SHORT_PRESS = core.enum("app.btable.PlCommand.cWp03AttackSPInputTypeCheck.INPUT_TYPE", "SHORT")
local STAMINA_STOP = core.enum("app.HunterDef.STATUS_FLAG", "STAMINA_STOP_AUTO_RECOVER")
local CAMERA_TIME = P.camera_time -- the Follow-up Crescent dash turns the camera to the monster in this time
local STANCE_TURN = P.stance_turn -- degrees per second
local VIA_CHARGE = 12                -- Wp03_MotSeqFilter.BoostActionFinishViaKijinCharge
local VIA_FILTERS = { [VIA_CHARGE] = true }
-- Boost keep priority of cSlash1..3 at red, by motion (setBoostOnKeep in their doUpdate)
-- 327 and 328 lead into 285 to 287
local RED_SLASH = { [285] = 200, [286] = 200, [287] = 200, [288] = 200, [289] = 300, [327] = 200, [328] = 200 }
local MIKIRI_RED, MIKIRI_SHORT = 290, 32 -- Foresight Slash at red (bank 20) and its short version (bank 520)
local SHEATHE_LOOP = 250   -- the base game's Special Sheathe loop (bank 20)
local RUSH_TIME, RUSH_COUNT = P.rush_time, P.rush_count -- cBoostRenzokuSlash._RushInputTime, _RushNeedCount
local IAI_TIME = P.iai_wait -- _IaiWpOffWaitTime per move
local PHASE_1 = core.enum("app.HunterDef.ACTION_PHASE", "PHASE_1")
local PHASE_3 = core.enum("app.HunterDef.ACTION_PHASE", "PHASE_3")
local FROM_BACK = core.enum("app.HunterDef.BTABLE_COMMAND_FLAG", "SMASH_SMALL_STAND_FROM_BACK")
local DOWN_SLOT = core.enum("app.motion_track.WpCancelBase.COMMON", "DOWN_TO_ATTACK")
local CHARGE_LOOP = 0x14119 -- cKijinCharge's loop (20/281)
-- delayed slash shell per spirit level (updateIaiDelayHit, beta 0xa2ca61)
local INSTANT_SHELL = { [8] = 25, [9] = 26, [10] = 27 }
local IAI_HELD = 3 -- not a real cIaiWpOff phase, so its update only runs the timer
local IAI_LOOP = 1         -- cIaiWpOff.PHASE, stance loop
-- shared by Double Slash, the multislash finisher and the knockdown sheathe
local AIM_TURN_START, AIM_TURN_STOP = P.aim_turn.start, P.aim_turn.stop -- degrees
local AIM_TURN_STEP = { L = 54, R = 55 }    -- stepping motions, on sub layer 4
-- the Boosted Sheathe stance has its own: slow turns, and fast ones past 90 degrees
local STANCE_STEP = { L = 16, R = 17, SUDDEN_L = 18, SUDDEN_R = 19 }
local POINT_ATTACK = core.enum("app.HunterDef.AIM_TYPE", "POINT_ATTACK") -- aiming in Focus Mode
-- The counter's success sound sets this parameter for 3 seconds. While it is 1, the Instant's sounds use their
-- second variant.
local MIKIRI = core.enum("app.EffectID_Common.ID", "PL_WP03_MIKIRI")
local IAI_HIT = core.enum("app.EffectID_Common.ID", "PL_WP03_IAI_KIJIN_SLASH")
local MIKIRI_PARAMETER = { 830237709, 1.0, 3.0, 0.0 } -- { id, value, seconds, value afterwards }
local FINISH_FLAGS = {} -- set on every frame of the finisher

for _, name in ipairs({ "DISABLE_PRESS", "DISABLE_FLOW", "MOVING", "ADJUST_ROOT_DELTA_Y_ZERO" }) do
    FINISH_FLAGS[#FINISH_FLAGS + 1] = core.enum("app.HunterDef.CONTINUE_FLAG", name)
end

local NO_STAND_FALL = core.enum("app.HunterDef.CONTINUE_FLAG", "DISABLE_STAND_FALL")
-- the Follow-up Crescent moves are not pushed by water waves
local NO_FLOW = core.enum("app.HunterDef.CONTINUE_FLAG", "DISABLE_FLOW")
-- for the finisher, while _MotionPhase is 1
local NO_LOCKON = core.enum("app.cHunterCameraRequest.FLAG", "DISABLE_LOCKON")

-- set on every frame of the stance, the multislash and its finisher
local NO_SEIKRET = { core.enum("app.HunterDef.CONTINUE_FLAG", "DISABLE_PORTER_CALL"),
    core.enum("app.HunterDef.CONTINUE_FLAG", "DISABLE_PORTER_RIDE") }
-- the beta's draw attacks (attribute START_SKILL_WP_ON, read by onBaseActionEnter, base game 0x55e2c69)
local DRAW_ATTACK = kit.set("finish", "double_slash")
-- moves without a fall row in the beta's command table, on carriers that have one
local NO_FALL = kit.set("renzoku", "renzoku_finish", "down_sheathe")
-- { frame, trigger } from the motions' sound tracks
local GESTURE_SOUND = { boost_on = data.gesture_sounds[0], boost_failed = data.gesture_sounds[4] }
local UPPER = { boost_on = 1, boost_off = 3, boost_failed = 5 } -- upper body versions of the gesture motions
local WALK_CHARGE = { BOOST_ACTION_FINISH = { { 0, math.huge } }, Basic02_BoostTriggerTiming = { { 0, math.huge } } }
-- sounds of the two effects this script plays
local INSTANT_SOUND = data.burst.instant.sound -- the Instant's entry effect
local BURST_SOUND = data.burst.sound -- the multislash's delayed bursts

-- Step of the Crimson Slash combo, and the Spirit attack after each step with the gauge check of its row
local SLASH_STEP = { cSlash1NoCombo = 1, cSlash1 = 1, cSlash2 = 2, cSlash3 = 3 }

local NEXT_BLADE = {
    { "cKijinSlash2", core.enum("app.Wp03Def.KIJIN_ACTION_TYPE", "KIJIN_SLASH_2") },
    { "cKijinSlash3", core.enum("app.Wp03Def.KIJIN_ACTION_TYPE", "KIJIN_SLASH_3") },
    { "cKijinSlashRound", ROUND },
}

-- Crimson Slash after the landing of a jumping Spirit attack at red
local LANDING_SLASH = {
    cKijinJumpSlash1Land = { "cSlash2" },
    cKijinJumpSlash2Land = { "cSlash3" },
    cKijinJumpSlash3Land = { "cSlash3" },
}

-- Attacks out of the end of the whetstone (beta table_7329c114): command, attack, attack in Focus Mode. The base game
-- only has dodging and moving there. `hides`: single presses the row's buttons replace. ATTACK_01_DELAY is ATTACK_01,
-- whose own name the Double Slash asks for in every frame. "step": see step_slash.
local WHETSTONE = {
    { "ATTACK_SP_00", "cKijinStub", "cKijinStub", hides = kit.set("ATTACK_SP", "ATTACK_00") },
    { "AIM_SP_B", "cWeakHitStart", "cWeakHitStart" },
    { "ATTACK_00_01", "cBackSlash", "step", hides = kit.set("ATTACK_00", "ATTACK_01_DELAY") },
    { "ATTACK_00", "cSlash1NoCombo", "cSlash1NoCombo" },
    { "ATTACK_01_DELAY", "cStub", "cStub" },
    { "ATTACK_SP", "cKijinSlash1NoCombo", "cKijinSlash1" },
}

-- More rows the base game's tables lack, in the beta's order (parts.late_rows)
local WHETSTONE_ROWS = { "slinger", "fall", "sheathe", "whetstone", "aim" } -- table_dbefc999
local MANTLE_ROWS = table.pack("whetstone", "sheathe") -- cASkill004Dodge, table_abc73d8d

-- After a stealth attack the beta's table (table_4315dff1) has the attacks before dodging, sheathing and moving, the base
-- game's has them last.
local STEALTH_ACTIONS = table.pack("cStealthAttack", "cStealthJumpAttack")

local STEALTH = {
    { command = "AIM_SP_B", attack = "cWeakHitStart" },
    { command = "ATTACK_SP_01", attack = "cMikiriSlash" },
    { command = "ATTACK_SP_00", attack = "cKijinStub" },
    { command = "ATTACK_SP_02", attack = "cIaiWpOff" },
    { command = "ATTACK_00", attack = "cSlash1" },
    { command = "ATTACK_01", attack = "cUSlash" },
    { command = "ATTACK_00_01", attack = "step" },
}

for _, row in ipairs(STEALTH) do
    row.id = core.enum("app.PlayerCommand.TYPE", row.command)
end

local AFTER_ATTACKS = kit.set("cDodge", "cDodgeFront", "cDodgeBack", "cDodgeLeft", "cDodgeRight", "cWpOff", "cWpMoveOff",
    "cSlingerShoot", "cUseItemToishi", "cMove", "cAimWalk", "cIdle")

-- Weapon actions each move can go into, from the beta's command table. The carrier has its own rows on the same
-- buttons, so everything else is refused while the move plays.
local FOLLOW = {
    none = {},
    slash = kit.set("cWeakHitStart", "cMikiriSlash", "cKijinStub", "cIaiWpOff", "cSlash1", "cUSlash", "cLeftStepSlash",
        "cRightStepSlash", "cBackSlash"),
    dash = kit.set("cWeakHitStart", "cIaiWpOff"),
    sheathe = kit.set("cIaiEnd", "cIaiSlash", "cIaiKijinSlash", "cIaiKijinSlashWhite", "cIaiKijinSlashYellow",
        "cIaiKijinSlashRed"),
    iai = kit.set("cWeakHitStart", "cKijinStub", "cSlash1", "cIaiWpOff", "cKijinCharge", "cKijinSlash3"),
}

-- The evasions and the like below the row of a move in the beta's tables (tools/out/btdec). Where none is listed, they
-- come first.
local BELOW = { close_slash = "fall dodge sheathe slinger whetstone walk",
    close_hit = "fall dodge sheathe slinger whetstone walk", boost_on = "walk", boost_failed = "walk" }
local FROM_STANCE = { below = "fall dodge walk" }

local BELOW_KNOCKDOWN = { cDownFaceDownToMove = "fall sheathe slinger whetstone step walk",
    cDownFaceUpToMove = "fall sheathe slinger whetstone step walk", cDownFaceDownStandUp = "walk",
    cDownFaceUpStandUp = "walk" }

-- In these the beta has the roll above the slashes, the carrier below cIaiSlash (cBoostRenzokuSlashFinish,
-- cDownFaceDownToAttack, cDownFaceUpToAttack).
local ROLL_FIRST = kit.set("renzoku_finish", "down_sheathe")
local COMMAND = {}

for _, name in ipairs({ "ATTACK_00", "ATTACK_SP", "DODGE", "AIM_SP_B" }) do
    COMMAND[name] = core.enum("app.PlayerCommand.TYPE", name)
end

-- stance motions where the hunter stands: start, loop, turns, and the stop after the dash
local STANDING = kit.set(13, 14, 16, 17, 18, 19, 40)

-- Motion ids are the beta's. cRedKijinSlashFinal has the usual attack follow-ups, cBackSlash is a plain attack with
-- no code of its own. `beta`: the beta's action, for the moves its Boost gestures play over (data.gesture_rules).
local MOVES = {
    -- Boosted Sheathe: Radiance (cBoostAction). Starts moving if the stick is held.
    boost_action = { carrier = "cIaiWpOff", usage = "ACTION", keep = "enter", allow = FOLLOW.none,
        first = function(p) return core.stick(p) and 10 or 13 end, loop = { [10] = 11, [13] = 14 } },
    -- Offset Slash: Flash (cBoostActionFinish). Has a second motion for the standing stance.
    finish = { beta = "cBoostActionFinish", carrier = "cRedKijinSlashFinal", keep = true, allow = FOLLOW.slash,
        first = function(_, from) return STANDING[from] and 15 or 12 end },
    -- Peerless Multislash (cBoostRenzokuSlash)
    renzoku = { carrier = "cBackSlash", keep = true, allow = FOLLOW.none, first = function() return 20 end },
    -- Peerless Multislash Finish (cBoostRenzokuSlashFinish): 21, then 22, then the Special Sheathe loop
    renzoku_finish = { carrier = "cIaiWpOff", keep = true, allow = FOLLOW.sheathe, first = function() return 21 end,
        next = { [21] = 22 }, sheathe = true },
    -- Follow-up Crescent Slash (cCloseMove, cCloseSlash, cCloseSlashHit)
    close_move = { carrier = "cRedKijinSlashFinal", keep = true, allow = FOLLOW.dash, first = function() return 25 end,
        next = { [25] = 27 } }, -- the dash, then its stop
    close_slash = { beta = "cCloseSlash", carrier = "cRedKijinSlashFinal", keep = true, allow = FOLLOW.slash,
        first = function() return 26 end },
    close_hit = { beta = "cCloseSlashHit", carrier = "cRedKijinSlashFinal", keep = true, allow = FOLLOW.slash,
        first = function() return 28 end },
    -- Double Slash (cIaiMoveWpOffSlash), ends in Special Sheathe
    double_slash = { carrier = "cIaiWpOff", allow = FOLLOW.sheathe,
        first = function(p) return kit.steering(p) and 45 or 44 end, sheathe = true },
    -- Special Sheathe from a knockdown (cDownFaceDownToAttack, cDownFaceUpToAttack), motion 50 to 53 from the caller
    down_sheathe = { carrier = "cIaiWpOff", allow = FOLLOW.sheathe, first = function(_, motion) return motion or 50 end,
        sheathe = true },
    -- Iai Spirit Slash: Instant (cIaiKijinSlash2). One motion and one carrier per spirit level.
    iai_instant = { beta = "cIaiKijinSlash2", carriers = { "cIaiKijinSlash", "cIaiKijinSlashWhite",
        "cIaiKijinSlashYellow", "cIaiKijinSlashRed" }, allow = FOLLOW.iai,
        first = function(p) return 46 + wp03.level(p) end },
    -- The bracer gesture while standing (cBoostOnOff, cBoostOnFailedSub). While moving it is on sub layers.
    boost_on = { carrier = "cIdle", first = function() return 0 end, back = true },
    boost_failed = { carrier = "cIdle", first = function() return 4 end, back = true },
}

function wp03.level(p)
    local level = WP.aura and p.handling:call(WP.aura) or AURA_NONE
    return math.max(0, math.min(3, level - AURA_NONE))
end

local function forward_of(p)
    return p.hunter:call(WP.object):call(WP.transform):call(WP.forward)
end

local function current_action(p)
    return p.hunter:call(API.base_controller):call(WP.action_object)
end

local turned, product = core.turned, core.product

-- A via.mat4 with the axes turned by quaternion q as rows.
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

-- Flags of the object a hit struck (a word of the native GameObject). The game's hit handler only counts a hit with bit
-- 18 and without bit 22, and stores no delayed slash for one with bit 14 (base game 0x40f9544, 0x40f9b3b).
local function struck_flags(info)
    local object = BURST.damage_object and info:call(BURST.damage_object)
    return object and object:read_dword(0x30) or 0
end

-- A hit of the body's own collision uses up sharpness too, which the base game never does (beta 0xac8110, 0x5bcaca0).
local function use_sharpness(p, info)
    local attack = info:call(BURST.attack_data)
    if attack and attack:get_type_definition():is_a("app.cAttackParamPl") and attack:get_field("_IsWpPhysicalAttack") == true
        and struck_flags(info) & 0x440000 == 0x40000
        and not (WP.weapon_flag and KEEP_SHARP and p.hunter:call(WP.weapon_flag, KEEP_SHARP) == true) then
        p.handling:call(WP.use_sharpness, info)
    end
end

local function remember(info)
    local damage, joint = info:call(BURST.damage_data), info:call(BURST.near_joint)
    if not damage or not damage:get_type_definition():is_a("app.cDamageParamEm")
        or struck_flags(info) & 0x440000 ~= 0x40000 then
        return
    end

    if not joint or joint:call(BURST.joint_valid) ~= true then
        return
    end

    local attack = info:call(BURST.attack_data)
    local angle = attack and attack:get_type_definition():is_a("app.cAttackParamPl")
        and attack:get_field("_HitEffectAngle")
    local q = joint:call(BURST.joint_rotation)

    -- the monster's scale cancels out: the burst goes back through the same joint
    records[damage:get_field("UniqueIndex")] = { joint = joint:add_ref(), angle = angle and angle.z or 0.0,
        point = turned({ x = -q.x, y = -q.y, z = -q.z, w = q.w },
            info:call(BURST.hit_position) - joint:call(BURST.joint_position)) }
end

-- True if the record's monster still exists, is set up and is alive.
local function alive(index, record)
    local manager = sdk.get_managed_singleton("app.EnemyManager")
    local found = index ~= -1 and manager and manager:call(BURST.find_enemy, index)
    if not found then
        return false
    end

    local object, holder, browser = found:call(BURST.enemy_object), found:call(BURST.enemy_context),
        found:call(BURST.enemy_browser)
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
    local front = forward_of(p)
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
            local at = record.joint:call(BURST.joint_position)
                + turned(record.joint:call(BURST.joint_rotation), record.point)
            points[#points + 1] = at

            if weapon then
                shoot(p, weapon, record, at)
            end
        end
    end

    local transform = p.hunter:call(WP.object):call(WP.transform)

    for _, at in ipairs(points) do -- PL_WP03_ADD_BOOST_RENZOKU at every hit point, it moves with the hunter
        if fx.play { path = data.burst.effect, parent = transform, position = at, offset = data.burst.offset } then
            sound.trigger_at(p.hunter, BURST_SOUND, at)
        end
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

local arrive
local updates = {} -- what the beta's actions do in their own update, from the weapon's update

-- The swing, gear and footstep curves of the beta's action behind the current move. Over the idle action the standing
-- Boost gestures are sub actions, only out of another action the Boost on is a base action of its own.
local function sound_curves(p)
    local host, want = wp03.host, nil
    local category, index = core.live_action(p.hunter)

    if host and host.applied and category == host.action[1] and index == host.action[2]
        and not (host.move.back and host.same) then
        want = (data.sound_curves or {})[host.name]
    end

    if want ~= wp03.curves then
        wp03.curves = want
        sound.curves(p.hunter, want, host ~= nil and not host.same)
    end
end

-- Filters and camera requests of the current move. The hunter's update empties the filter list when it starts (base
-- game 0x495a912) and applies it after the actions (0x495be7d), so they are added from the weapon's update in between.
-- Boost keep and what the rules left to the hunter's update are done here too, where the beta does them.
local function requests(p)
    core.guard("sheathed gesture", wp03.parts.cut_sheathed, p)
    core.guard("gesture end", wp03.parts.gestures_end, p)
    core.guard("move start", arrive, p)
    core.guard("move sound curves", sound_curves, p)
    local host = wp03.host

    -- the beta's action keeps Boost from its own first update (take_over), not while it is still asked for
    local now = host and host.move.keep == true and host.applied and core.look(p)

    if now and now.category == host.action[1] and now.index == host.action[2] then
        boost.hold(0)
    end

    core.guard("boost keep", updates.keep_boost, core.look(p))
    core.guard("crescent slash hit", updates.slash_hit, p)
    core.guard("multislash end", updates.renzoku_end, p)
    core.guard("boost updates", kit.updated, "actions")
    core.guard("red foresight", updates.foresight_short, core.look(p))
    core.guard("boost updates", kit.updated, "handling")

    kit.boost_filters(p)

    if host and host.name == "finish" and host.charged then
        kit.filter(p, VIA_CHARGE)
    end

    -- The finisher's effects for the burst: from the first record on, and after the burst until the finisher ends
    -- (_HasBoostRenzokuAddShellInAction, resetRenzokuDelayAttackInfo 0x5bb51c0 leaves it on).
    wp03.burst_filter = next(records) ~= nil
        or (wp03.burst_filter == true and host ~= nil and host.name == "renzoku_finish")

    if wp03.burst_filter then
        kit.filter(p, BURST_FILTER[1], BURST_FILTER[2])
    end

    local now = host and host.name == "renzoku_finish" and host.bank == data.bank and p.bank == data.bank
        and data.motions[p.motion_id]
    if now and kit.key_at(now.motion_phase, p.frame) == "PHASE_2"
        and WP.context and WP.camera_request and WP.camera_flag and NO_LOCKON then
        -- no lock-on camera during the dash through the target and the slide back
        local request = p.hunter:call(WP.context):call(WP.camera_request)
        if request then
            request:call(WP.camera_flag, NO_LOCKON)
        end
    end

    -- the beta's get-up attacks keep the damage camera on every frame until their stance ends (beta 0x5f94848)
    local damage = core.enum("app.cHunterCameraRequest.FLAG", "DAMAGE")
    if host and host.name == "down_sheathe" and damage and WP.context and WP.camera_request and WP.camera_flag then
        local request = p.hunter:call(WP.context):call(WP.camera_request)
        if request then
            request:call(WP.camera_flag, damage)
        end
    end
end

-- _UseBodyHitGroup: the blade's hits share hit ids with the body collision, so a monster in both is hit once. A
-- collision takes its hit id when it turns on, so this stays on for the whole move.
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

local parts = kit.new(wp03, data, {
    tracks = tracks,
    action = "boost_action",
    upper = UPPER,
    sounds = GESTURE_SOUND,
    -- until the Foresight ends (acBoostPassiveTrigger 0x8fcf9c), or through the charges that pass it on (0x1832fec)
    after_trigger = function(p)
        return wp03.foresight_triggered
            or (wp03.triggered and wp03.parts.on_action(p, "cKijinCharge", "cKijinChargeWalk", "cKijinChargeWalkStop"))
    end,
    hosted = function(p)
        local host = wp03.host
        return host.applied and not host.stale and p.bank == data.bank and p.motion_id == host.motion
    end,
})

wp03.parts = parts

-- Hold time for a long press of ATTACK_SP (Wp03ActionParam._KijinChargePressTime).
function wp03.press_time(p)
    local ok, value = pcall(function()
        local param = p.handling:get_field("_ActionParam")
        return param:get_type_definition():is_a("app.user_data.Wp03ActionParam")
            and param:get_field("_KijinChargePressTime")
    end)

    return ok and type(value) == "number" and value or 0.6
end

local function other_press(p)
    return core.command(p, "ATTACK_SP_00") or core.command(p, "ATTACK_SP_01") or core.command(p, "ATTACK_SP_00_01")
        or core.command(p, "ATTACK_SP_02")
end

-- "long" or "short" press of ATTACK_SP, from the motion's PHASE_3 on (cWp03AttackSPInputTypeCheck, beta 0xc4a0b0). `s`
-- is wp03.press of the frame before, so a frame that does not ask starts it over.
local function press_kind(p, s, phase)
    s = s or { time = 0.0 }
    wp03.press = s
    local held, pressed = core.keep(p, "KEEP_ATTACK_SP"), core.command(p, "ATTACK_SP")
    s.released = s.released or not held
    -- Both rows run the same timer, so it counts twice a frame. Table rows do not count the hunter's time (beta 0xc4a33f).
    local step = held and 2 * p.clock or 0.0

    if phase == "PHASE_1" then
        s.other, s.down = false, held and s.released
        s.time = held and s.time + step or 0.0
        return nil
    end

    if phase == "PHASE_2" or phase == "PHASE_5" then
        if other_press(p) then
            s.other, s.time = true, 0.0
        elseif pressed and s.released and not s.other then
            s.down = true
        end

        s.time = s.down and held and s.time + step or 0.0
        return nil
    end

    if not held then
        s.time = 0.0
    end

    if s.time > wp03.press_time(p) and not s.other then
        return "long"
    end

    if s.down and not held then
        return "short"
    end

    s.time, s.down = s.time + step, s.down or pressed
end

-- The base game takes a press in PHASE_3 as short at once, the beta waits for the release or the hold time (0xc4a317).
-- Returns the check if a short press has to wait.
local function late_press(args)
    local p = core.player
    if not p or p.weapon ~= TACHI or kit.not_ours(p, args[3]) then
        return nil
    end

    local arg = sdk.to_managed_object(args[4])
    local short = arg:get_type_definition():is_a("app.btable.PlCommand.cWp03AttackSPInputTypeArg")
        and arg:get_field("_EditArg"):get_field("_Value") == SHORT_PRESS

    return short and core.keep(p, "KEEP_ATTACK_SP") and sdk.to_managed_object(args[2]) or nil
end

local VEC3 = sdk.find_type_definition("via.vec3")
local EPSILON = 2 ^ -23 -- FLT_EPSILON, adjustMotionRootDelta (beta 0x5a803e)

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

    local distance2 = x * x + z * z
    local tilt2 = stick.x * stick.x + stick.z * stick.z

    if not wp03.rush then
        local tilt = math.sqrt(tilt2)
        if math.sqrt(distance2) < 1e-6 or tilt < 1e-6 then
            return
        end

        -- Double Slash projects the full distance onto the initial stick direction.
        local y = sdk.get_native_field(args[3], VEC3, "y")
        local all = math.sqrt(distance2 + y * y)
        sdk.set_native_field(args[3], VEC3, "x", stick.x / tilt * all)
        sdk.set_native_field(args[3], VEC3, "y", 0.0)
        sdk.set_native_field(args[3], VEC3, "z", stick.z / tilt * all)
        return
    end

    tilt2 = tilt2 + stick.y * stick.y
    if distance2 <= EPSILON or tilt2 < EPSILON then
        return
    end

    local length, tilt = math.sqrt(distance2), math.sqrt(tilt2)
    local sx, sz = x / length + stick.x / tilt, z / length + stick.z / tilt
    local sy = stick.y / tilt
    local sum = math.sqrt(sx * sx + sy * sy + sz * sz)
    local scale = sum < EPSILON and 0 or math.min(sum, length) * P.rush_move_rate
    sdk.set_native_field(args[3], VEC3, "x", sx * scale)
    sdk.set_native_field(args[3], VEC3, "z", sz * scale)
end

-- The Follow-up Crescent dash goes to the monster whose attack was offset.
local function dash_target(host)
    local target = host.target
    if target and WP.valid and target:call(WP.valid) == true then
        return core.position(target)
    end
end

-- In Focus Mode the multislash finisher starts by turning to where the camera looked.
local function aim_start_turn(p)
    local arg = WP.context and WP.action_arg and p.hunter:call(WP.context):call(WP.action_arg)
    local look = arg and arg:call(WP.arg_aim) == true and arg:call(WP.start_look)
    local action = look and look:get_field("_HasValue") == true and WP.turn_to and WP.action_object
        and current_action(p)
    if action then
        action:call(WP.turn_to, look:get_field("_Value"), P.finish_start_turn, 0, 8)
    end
end

-- The finisher stops at an edge with a drop of more than LEDGE: the hunter goes back to where the ground was a frame
-- earlier (flag STAY_PREV_GROUND_POS in the beta's updateGround, 0x52f5711).
local function stay_on_ground(p, host)
    local hunter = p.hunter
    local category, index = core.live_action(hunter)
    if host.bank == data.main_bank or category ~= host.action[1] or index ~= host.action[2] then
        return
    end

    local now, before = hunter:call(GROUND.now), hunter:call(GROUND.before)
    local contact = now:get_field("Contact") == true
    if contact and (hunter:call(GROUND.height) <= LEDGE or hunter:call(GROUND.is_landed, now) == true) then
        return
    end

    if before:get_field("Contact") ~= true then
        return
    end

    hunter:call(WP.object):call(WP.transform):call(GROUND.move_to, before:get_field("Pos"))

    -- updateGround has already run for this frame, so check the ground again from there
    if hunter:call(GROUND.detect) ~= true then
        return
    end

    hunter:call(GROUND.slope)

    if hunter:call(GROUND.is_landed, now) == true and hunter:call(GROUND.no_landing) ~= true then
        hunter:call(GROUND.set_landed, true)
        hunter:get_field("_GravityController"):call(GROUND.stop_fall)
    end
end

-- Height of the step the wall check found, or nil if the hunter cannot be lifted onto it.
local function step_height(hunter)
    local wall = hunter:call(STEP.wall)
    if wall:call(STEP.hit) ~= true or hunter:call(STEP.checker):call(STEP.has_top) ~= true
        or wall:call(STEP.distance) > STEP_NEAR then
        return nil
    end

    local height = hunter:call(STEP.top):call(STEP.height)
    return height >= P.step_up.lowest and height <= STEP_HIGHEST and height or nil
end

-- The finisher lifts the hunter onto a step in its way, ahead in the dash and behind in the slide back. This has to run
-- inside the carrier's update: a gravity flag raised before the game's update is dropped before anything reads it.
local function step_up(p, host, action)
    local hunter, lift = p.hunter, host.lift
    hunter:call(STEP.ask, STEP_REACH, P.step_up.ray_height, P.step_up.ray_up, P.step_up.ray_offset)

    if host.motion == 22 then
        -- enabledFrontWallCheck ignores a negative length
        hunter:call(STEP.checker):call(STEP.set_reach, -STEP_REACH)
    end

    local motion = p.bank == data.bank and (p.motion_id == 21 or p.motion_id == 22) and data.motions[p.motion_id]

    if not lift or lift.time <= LIFT_OVER then
        local height = motion and kit.in_window(motion.flags, "ActionFlag3", p.frame) and step_height(hunter)
        host.lift = height and { motion = p.motion_id, time = P.step_up.time, rise = height / P.step_up.time } or nil
        return
    end

    if not motion or p.motion_id ~= lift.motion or p.frame >= motion.trigger.ActionTrg2[1] then
        host.lift = nil
        return
    end

    local frames = action:call(STEP.frames)

    if lift.time > 0 then
        local at = core.position(hunter)
        at.y = at.y + lift.rise * frames
        hunter:call(WP.object):call(WP.transform):call(GROUND.move_to, at)
    end

    lift.time = lift.time - frames

    if hunter:call(GROUND.now):get_field("Contact") == true and hunter:call(GROUND.height) <= P.step_up.hold then
        hunter:call(STEP.flag, ZERO_GRAVITY)
    end
end

-- The Follow-up Crescent dash turns the camera to the offset monster and keeps its pitch (cParryCloseMove.doEnter,
-- base 0x9c4a561).
local function camera_to_target(p, host)
    local at = dash_target(host)
    local request = at and WP.context and WP.camera_request and WP.camera_turn
        and p.hunter:call(WP.context):call(WP.camera_request)
    if not request then
        return
    end

    local time = ValueType.new(sdk.find_type_definition("System.Nullable`1<System.Single>"))
    time:set_field("_HasValue", true)
    time:set_field("_Value", CAMERA_TIME)
    local ease = ValueType.new(sdk.find_type_definition("System.Nullable`1<via.curve.EaseType>"))
    request:call(WP.camera_turn, at - core.position(p.hunter), time, ease, true, false)
    request:write_byte(0xc2, 1) -- _AutoRot.IgnorePitch
end

-- A dodge out of the Boosted Sheathe stance does not turn into a jump before the hunter has been on the ground once
-- (cBoostAction's attribute NEXT_DODGE_NO_JUMP, read by cDodge, beta 0xf36d54 and 0xd4deba).
local function dodge_no_jump(p)
    local action = WP.action_object and current_action(p)
    local dodging = action and action:get_type_definition():is_a("app.PlayerCommonAction.cDodge")

    if not dodging or not WP.on_ground or p.hunter:call(WP.on_ground) == true then
        wp03.no_jump = false
    elseif WP.flag_on and NO_STAND_FALL then
        p.hunter:call(WP.flag_on, NO_STAND_FALL)
    end
end

-- Returns the Special Sheathe action (cIaiWpOff) if it is the current one.
local function sheathe_action(p)
    local action = WP.action_object and current_action(p)
    return action and action:get_type_definition():is_a("app.Wp03Action.cIaiWpOff") and action or nil
end

-- The carrier gets the start turn type of the beta's action. The game reads the type of the action that starts and of the
-- one before it (base game 0x8727bb9, 0x87471a0), so it stays until the next action has started.
local function set_start_turn(p, key, kind)
    local action = kind and core.action(p.hunter, key[1], key[2])
    local info = action and action:get_field("_StartTurnInfo")

    if info and info:get_type_definition():is_a("app.cHunterActionTurnInfo") then
        local at = key[1] * 1000 + key[2]
        wp03.turns[at] = wp03.turns[at] or { info = info, own = info:get_field("_StartTurnType") }
        info:set_field("_StartTurnType", kind)
    end
end

local function reset_start_turns(p)
    local host = wp03.host

    for at, turn in pairs(wp03.turns) do
        if not p or (at ~= p.category * 1000 + p.index and not (host and at == host.action[1] * 1000 + host.action[2])) then
            turn.info:set_field("_StartTurnType", turn.own)
            wp03.turns[at] = nil
        end
    end

    for at, own in pairs(wp03.roots) do
        if not p or (at ~= p.category * 1000 + p.index and not (host and at == host.action[1] * 1000 + host.action[2])) then
            own.action:set_field("_SubMotionInfluence", own.influence)
            core.set_root_sub(own.action, own.root)
            wp03.roots[at] = nil
        end
    end
end

-- The carrier takes the root sub action and influence of the beta's action (data.sub_roots). `same`: the move starts on
-- the carrier the hunter is already on, a new action in the beta, whose start asks for the root at once
-- (HunterCharacter.doBaseActionEnter, beta 0x85d7e0).
function wp03.sub_rules(p, key, name, same)
    local sub = (data.sub_roots or {})[name]
    local action = sub and core.action(p.hunter, key[1], key[2])
    local root = action and core.root_sub(action)
    local influence = action and action:get_field("_SubMotionInfluence")
    if root == nil or type(influence) ~= "number" then
        return
    end

    local at = key[1] * 1000 + key[2]
    wp03.roots[at] = wp03.roots[at] or { action = action, root = root, influence = influence }

    if influence ~= sub._SubMotionInfluence then
        action:set_field("_SubMotionInfluence", sub._SubMotionInfluence)
    end

    if root ~= sub._RootSubActionId then
        core.set_root_sub(action, sub._RootSubActionId)
    end

    if same and sub.resets then
        core.request_root(p.hunter, action)
    end
end

-- cIaiWpOff turns to the stick in its doEnter, after the game's start turn (base game 0x45cd076). These beta actions have
-- only the start turn, so the carrier's turn is undone and the start turn run again.
local ENTER_TURN_UNDONE = kit.set("boost_action", "down_sheathe")

local function redo_start_turn(p, host)
    local action = current_action(p)
    if not action then
        return
    end

    action:call(WP.turn_to, forward_of(p), 0.05, 0, 8)
    local kind = P.start_turn[host.name]

    if kind and kind ~= NO_START_TURN and WP.start_turn then
        p.hunter:call(WP.start_turn, action, kind)
    end
end

local take_over

-- `more`: fields for the host that the move needs from its first frame on.
function wp03.start(p, name, from, more)
    local move = MOVES[name]
    local carrier = move and (move.carriers and move.carriers[wp03.level(p) + 1] or move.carrier)
    local action = carrier and data.actions[carrier]
    if not action then
        return false
    end

    if move.usage and not boost.available(move.usage) then
        return false
    end

    core.guard("start turn", set_start_turn, p, action, P.start_turn[name])
    local same = p.category == action[1] and p.index == action[2] -- already on the carrier, only the motion changes
    core.guard("sub action", wp03.sub_rules, p, action, name, same)

    if not same and not core.request_action(p.hunter, action[1], action[2]) then
        return false
    end

    if same then -- a new action in the beta
        kit.action_changed()
    end

    if move.usage then
        kit.boost_commands_off() -- cBoostAction's doEnter masks the dash sheathes for the next frame
    end

    if wp03.host then
        parts.turn_on(wp03.host)
    end

    local host = { name = name, move = move, action = action, carrier = carrier, motion = move.first(p, from),
        applied = false, wait = 0, lost = 0, time = 0, rush = 0, edges = 0, parried = false, struck = false,
        actions = kit.actions, born = kit.frame, same = same,
        source = { id = p.bank << 12 | p.motion_id, frame = p.frame } }
    wp03.host = host

    for key, value in pairs(more or {}) do
        host[key] = value
    end

    if name == "renzoku_finish" and WP.object and WP.forward then -- where the finisher started, it slides back there
        host.from = core.position(p.hunter)
        host.facing = forward_of(p)
    end

    host.below = host.below or move.usage and parts.below_boost(p) or BELOW[name] or ""
    parts.claim(host.below)

    if same then
        -- After a hit shakes the camera, the game mutes the motions' own shakes until the next action. The same
        -- carrier is not a new action, so clear the flag here.
        core.guard("move start", function()
            local extend = WP.extend and p.hunter:call(WP.extend)
            if extend and extend:get_type_definition():is_a("app.HunterCharacter.cHunterExtendPlayer") then
                extend:set_field("_IsDisableMotSeqCameraShake", false)
            end
        end)

        core.guard("move start", take_over, p, host)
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

    if host then
        parts.turn_on(host)
    end
end

local function apply(p, host, bank, motion_id)
    local id = bank << 12 | motion_id

    if host.applied or host.same then
        kit.set_motion(p, id)
    else
        kit.set_motion_after(p, id, host.source) -- the carrier has just set its own motion
    end

    -- Restarted on the same motion (Double Slash into Double Slash). The snapshot still has the late frame of the
    -- previous run for one more frame, so ignore it.
    host.stale = p.bank == bank and p.motion_id == motion_id and { frame = p.frame, age = 0 } or nil
    host.motion, host.bank, host.applied = motion_id, bank, true
end

local function finished(p)
    local m = data.motions[p.motion_id]
    return m and not m.loops and kit.motion_over(p)
end

-- The beta's doEnter: its motion goes on the carrier, which has just started.
function take_over(p, host)
    local move = host.move
    local carrier = move.carrier == "cIaiWpOff" and sheathe_action(p)

    if move.keep then
        boost.hold(0)
    end

    if carrier then
        carrier:set_field("_Phase", IAI_HELD)

        if WP.motion_speed then
            -- cIaiWpOff sets the Quick Sheathe speed in its first update, before it can be held. The beta's moves start
            -- at normal speed.
            p.hunter:call(WP.motion_speed, 1.0)
        end
    end

    -- cBoostAction's doEnter spends the usage and calls off a Seikret that is on its way
    if move.usage then
        boost.request(move.usage)
        boost.events[#boost.events + 1] = { kind = "consume" }

        if WP.no_pickup then
            p.hunter:call(WP.no_pickup)
        end
    end

    local skill = WP.skill and p.hunter:call(WP.skill)

    if skill and DRAW_ATTACK[host.name] and WP.draw_skill then
        skill:call(WP.draw_skill, true)
    elseif skill and host.same and WP.end_draw_skill then
        skill:call(WP.end_draw_skill) -- the game ends it when an action starts, and this one goes on
    end

    apply(p, host, data.bank, host.motion)

    if ENTER_TURN_UNDONE[host.name] and not host.same and WP.turn_to and WP.action_object then
        core.guard("start turn", redo_start_turn, p, host)
    elseif host.name == "double_slash" and host.stick and host.way and WP.turn_to and WP.action_object then
        -- Double Slash turns to the stick over _StartTurnTime
        core.guard("sheathing move turn", function()
            local action = current_action(p)
            if action then
                action:call(WP.turn_to, host.way, P.double_slash_turn, 0, 8)
            end
        end)
    elseif host.name == "renzoku_finish" then
        core.guard("finisher turn", aim_start_turn, p)
    elseif host.name == "close_move" then
        core.guard("dash camera", camera_to_target, p, host)
    elseif host.name == "iai_instant" then
        local e = data.burst and data.burst.instant -- effect on the hunter

        if e and WP.object then
            local handle = fx.play { path = e.path, parent = p.hunter:call(WP.object):call(WP.transform),
                joint = e.joint, offset = e.offset, rotate = e.rotate, scale = e.scale }

            if handle then
                sound.trigger(p.hunter, INSTANT_SOUND)
            end
        end
    end
end

-- From the weapon's update, right after the actions: the carrier asked for in this frame has started.
function arrive(p)
    local host = wp03.host
    local now = host and not host.applied and core.look(p)

    if now and now.category == host.action[1] and now.index == host.action[2] then
        take_over(now, host)
    end
end

-- Keeps the beta motion on the carrier, starts the next or loop motion, and ends when the action changes.
local function drive(p, host, dt)
    local move = host.move
    local on_carrier = p.category == host.action[1] and p.index == host.action[2]
    local carrier = on_carrier and move.carrier == "cIaiWpOff" and sheathe_action(p)
    if carrier then
        -- The beta counts IAI_TIME from the start of the move, so the carrier's timer gets what is left. The
        -- carrier is kept out of its phases, which set the stance's motions and the motion speed.
        local limit = IAI_TIME[host.name]
        carrier:set_field("_WaitTimer", limit and math.max(limit - host.time, 0.0) or 10.0)

        if not host.applied or host.bank == data.bank then
            carrier:set_field("_Phase", IAI_HELD)
        end
    end

    if move.back and host.went_on == p.category * 1000 + p.index and not parts.on_action(p, "cIdle", "cIdleTurn") then
        -- walking, Focus Mode or another action the beta's gesture goes on over: continue it on the sub layers
        local requested = host.requested
        host.requested = true
        wp03.stop()

        if not wp03.gesture and not host.taken then -- a newer one or another sub action plays over it
            parts.gesture(p, host.name, host.frame, requested)
        end

        return
    end

    if not host.applied then
        host.wait = host.wait + 1

        if on_carrier then
            take_over(p, host)
        elseif host.actions ~= kit.actions or host.wait > 6 then
            wp03.stop() -- a hit, or a row of the game's table that comes first
        else
            core.request_action(p.hunter, host.action[1], host.action[2])
            parts.claim(host.below)
        end

        return
    end

    if not on_carrier then
        -- In the beta the stance always ends in the Offset Slash, and the multislash in its finisher. Do the same
        -- if the carrier ended by itself.
        local from, name = host.motion, host.name

        if move.back and parts.on_action(p, "cIdle", "cIdleTurn") then
            -- the idle action changed, so continue the gesture on the new one
            host.action, host.lost = { p.category, p.index }, 0
            kit.set_motion(p, data.bank << 12 | host.motion, host.frame or 0)
            return
        end

        local sheathed, idle = data.actions.cIaiEnd, data.actions.cIdle
        local ended = (name == "boost_action" and sheathed ~= nil
                and p.category == sheathed[1] and p.index == sheathed[2])
            or ((name == "boost_action" or name == "renzoku") and idle ~= nil
                and p.category == idle[1] and p.index == idle[2])
        wp03.no_jump = name == "boost_action"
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
            if move.loop or (carrier and host.bank == data.bank) or not host.frame then
                apply(p, host, data.bank, host.motion) -- the carrier set its own motion
                host.lost, host.frame = 0, host.frame or 0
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
            return
        end

        host.stale = nil
    end

    host.time = host.time + dt
    host.frame = p.frame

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
                host.rate = way:length() / P.finish_move_z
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
        elseif move.back and not host.held and kit.hold_last_frame(p, dt) then
            host.held = true -- the last frame once more, see kit.hold_last_frame
        elseif move.back then
            local rest = wp03.rest[p.category * 1000 + p.index]
            if rest then
                kit.set_motion(p, rest[1] << 12 | rest[2]) -- back to the stance's own motion
            else
                core.request_action(p.hunter, host.action[1], host.action[2])
            end

            wp03.stop()
        end
    end
end

-- The multislash always goes to its finisher, on Evade or when the slashes stop.
local function finish_renzoku(p, frame)
    wp03.phase = phase_of(data.motions[20], frame) -- the finisher's strength depends on how far the multislash got
    return wp03.start(p, "renzoku_finish")
end

-- attack: { action, gauge check of its row }
local function request_attack(p, attack)
    local action, kind = data.actions[attack[1]], attack[2]
    if action and (not kind or (WP.renki and p.handling:call(WP.renki, kind) == true)) then
        core.request_action(p.hunter, action[1], action[2])
    end
end

local function request_round(p)
    request_attack(p, NEXT_BLADE[3])
end

-- Both attack buttons in Focus Mode: the stick against where the camera looks (cWp03MoveKijinSlashDirTypeJudge, beta
-- 0x76bda50)
local function step_slash(p)
    local param = p.handling:get_field("_ActionParam")
    local sight = p.hunter:get_field("<SightController>k__BackingField")
    local way = kit.aiming(p) and kit.stick_dir(p)
    local angle = way and sight:get_type_definition():is_a("app.cHunterSightController")
        and kit.angle_to(p, way, sight:get_field("_CameraLookAtDir"))

    if angle and param:get_type_definition():is_a("app.user_data.Wp03ActionParam")
        and math.abs(angle) > param:get_field("_MoveSlashMinHorizontalInputDeg")
        and math.abs(angle) < param:get_field("_MoveSlashMaxHorizontalInputDeg") then
        return angle > 0 and "cLeftStepSlash" or "cRightStepSlash"
    end

    return "cBackSlash"
end

-- The windows are _PreAll_IgnoreMove and _All_IgnoreMove of 20/4.
local function whetstone_attack(p)
    local pre, open = parts.pre_open(p, nil, "All"), parts.open(p, nil, "All")
    local taken = {}

    for _, row in ipairs(WHETSTONE) do
        taken[row[1]] = parts.taken(p, row[1], pre, open)
    end

    for _, row in ipairs(WHETSTONE) do
        if taken[row[1]] or wp03.kept[row[1]] then
            for single in pairs(row.hides or {}) do
                taken[single], wp03.kept[single] = nil, nil
            end
        end
    end

    for _, row in ipairs(WHETSTONE) do
        if taken[row[1]] then
            local class = row[kit.aiming(p) and 3 or 2]
            local both = row[1] == "ATTACK_SP_00" and core.command(p, "ATTACK_SP_00_01")
            return not both and parts.ask_for(p, class == "step" and step_slash(p) or class)
        end
    end

    return false
end

-- Thrust and Rising Slash keep the step of the Crimson Slash they came from at red, also from one to the other.
local function follow_slashes(p, aura)
    if parts.on_action(p, "cStub", "cUSlash") then
        if wp03.slash_from then
            wp03.slash_step, wp03.slash_from = aura == RED and wp03.slash_from or nil, nil
        end

        return
    end

    wp03.slash_step, wp03.slash_from = nil, nil

    for class, step in pairs(SLASH_STEP) do
        if parts.on_action(p, class) then
            wp03.slash_from = step
        end
    end
end

-- The attack the beta's row asks for where the base game's asks for `class`
local function beta_attack(p, class)
    local red = WP.aura and p.handling:call(WP.aura) == RED

    if class == "cKijinSlash1" or class == "cKijinSlash1NoCombo" then
        local step = red and parts.on_action(p, "cSlash3") and 3
            or parts.on_action(p, "cStub", "cUSlash") and wp03.slash_step
        return step and NEXT_BLADE[step] or nil
    end

    if class == "cSlash1" and red then
        for landing, attack in pairs(LANDING_SLASH) do
            if parts.on_action(p, landing) then
                return attack
            end
        end
    end
end

-- True while the `name` cancel window is open and its button was pressed now, or while only its pre-cancel window
-- was on. The game keeps such a press until the window opens.
local function buffered(host, name, cancel, frame, pressed)
    local open = kit.in_window(cancel, name, frame)
    if host and pressed and not open and kit.in_window(cancel, "Pre_" .. name, frame) then
        host.buffered = host.buffered or {}
        host.buffered[name] = true
    end

    return open and (pressed or (host ~= nil and host.buffered ~= nil and host.buffered[name] == true))
end

-- Pre-cancel and cancel window of the Offset Slash. In Spirit Charge the upper body has its own motion on sub layer 0:
-- the cancel window has to be open in both (checkCancelMotion, beta 0x54cbb10), the pre-cancel window in one
-- (0x54cca60).
local function finish_windows(p, cancel, charging)
    local pre, open = kit.in_window(cancel, "Pre_BOOST_ACTION_FINISH", p.frame),
        kit.in_window(cancel, "BOOST_ACTION_FINISH", p.frame)
    local layer = charging and core.API.layer and kit.sub_layer(p, 0)
    local upper = layer and layer:call(core.API.layer_bank) == data.main_bank
        and data.base_windows[layer:call(core.API.layer_motion)]

    if upper then
        local at = layer:call(core.API.layer_frame)
        pre = pre or kit.in_window(upper, "Pre_BOOST_ACTION_FINISH", at)
        open = open and kit.in_window(upper, "BOOST_ACTION_FINISH", at)
    end

    return pre, open
end

-- True in the first action phase of the motion the game plays.
local function first_phase(p)
    local supporter = WP.hunter_motion and p.hunter:call(WP.hunter_motion)
    local seq = supporter and WP.base_seq and supporter:call(WP.base_seq)
    return seq ~= nil and WP.seq_phase ~= nil and seq:call(WP.seq_phase) == PHASE_1
end

-- Action class by index, for one action category.
local function classes_of(category)
    local classes = {}

    for class, id in pairs(data.actions) do
        if id[1] == category then
            classes[id[2]] = class
        end
    end

    return classes
end

-- Face up or face down per downed action, for the Special Sheathe from a knockdown. The beta's cEmShellWaterFlow is not
-- in the base game.
local FACE_DOWN = kit.set("cDamageSlipBack", "cLandSmashFront", "cLandSmashLeft", "cLandSmashRight",
    "cDownFaceDownToMove", "cSmashMiddleFrontToStandUp", "cSmashMiddleLeftToStandUp", "cSmashMiddleRightToStandUp",
    "cSmashWallCrashLandBack", "cLandSmashHyper")

local FACE_UP = kit.set("cDamageSlipFront", "cDamageSlipLeft", "cDamageSlipRight", "cLandSmashBack",
    "cDownFaceUpToMove", "cSmashMiddleBackToStandUp", "cSmashWallCrashLandFront", "cLandSmashUpper",
    "cLandSmashUpperReverse", "cDamageEx00Middle", "cDamageEx00LargeLand")

local FACE_BY_FLAG = kit.set("cSmashSmallLandFront", "cSmashSmallLandBack", "cSmashSmallLandLeft",
    "cSmashSmallLandRight", "cSlipPullLand")
local common_actions

local function down_face(p)
    common_actions = common_actions or classes_of(1)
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

    -- cDurationDamageEnd: the two slides have to be over
    local function slid()
        local status = WP.hunter_status and WP.down_time and p.hunter:call(WP.hunter_status)
        return status ~= nil and (status:call(WP.down_time) or 0) <= 0
    end

    if FACE_BY_FLAG[class] then
        return WP.table_flag and FROM_BACK and p.hunter:call(WP.table_flag, FROM_BACK) == true and "down" or "up"
    elseif class == "cSmashMiddleFaceDownSlideMove" then
        return slid() and (first_phase(p) and "down" or "up") or nil
    elseif class == "cSmashMiddleFaceUpSlideMove" then
        return slid() and (first_phase(p) and "up" or "down") or nil
    elseif class == "cDownFaceDownStandUp" then -- the stand-ups only in their first phase
        return first_phase(p) and "down" or nil
    elseif class == "cDownFaceUpStandUp" then
        return first_phase(p) and "up" or nil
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

-- ATTACK_SP_02 starts the move in its window.
local function knockdown(p)
    local face = p.drawn and p.category == 1 and down_face(p)
    local open, pre = false, false

    if face then
        open, pre = down_window(p)
        -- the base game's copies of the common knockdown motions lack the window
        local _, cancel = tracks(p)
        local shared = data.knockdown_windows[p.bank]
        cancel = cancel or (shared and shared[p.motion_id])
        open = open or kit.in_window(cancel, "DOWN_TO_ATTACK", p.frame)
        pre = pre or kit.in_window(cancel, "PRE_DOWN_TO_ATTACK", p.frame)
    end

    if not parts.taken(p, "ATTACK_SP_02", pre, open) then
        return false
    end

    -- stick held backwards: use the motion that gets up toward the back
    local forward = WP.object and forward_of(p)
    local way = core.stick(p) and kit.input_dir(p)
    local back = way and forward and way:dot(forward) < 0
    return wp03.start(p, "down_sheathe", (face == "up" and 52 or 50) + (back and 1 or 0),
        { below = BELOW_KNOCKDOWN[common_actions[p.index]] or "dodge walk" })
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

    local angle = kit.angle_to(p, p.hunter:call(WP.aim_dir, TACHI))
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
        if p.bank == data.bank and p.motion_id == STANCE_STEP[turning] and kit.motion_over(p) then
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
        and (p.motion_id == 14 or (p.motion_id == 13 and kit.in_window(flags, "ActionFlag3", frame)))) then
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
    local host, press = wp03.host, wp03.press
    wp03.press = nil

    if host and host.stale then
        return
    end

    local name = host and host.applied and host.name
    local _, cancel, flags = tracks(p)
    local frame = p.frame

    if name == "boost_on" then
        -- Boost turns on at _ActionTrg1. No rumble here, the motion has its own
        local trigger = p.bank == data.bank and data.motions[p.motion_id] and data.motions[p.motion_id].trigger
        if not host.requested and trigger and frame >= trigger.ActionTrg1[1] then
            host.requested = true
            kit.switch_on(true) -- whatever the cooldown the gesture started
        end
    end

    if name == "boost_on" or name == "boost_failed" then
        if parts.boost_window(p, cancel, flags) then
            return wp03.start(p, "boost_action")
        end

        parts.chord_first(p, cancel)
        return
    end

    if (name == "boost_action" or name == "renzoku" or name == "renzoku_finish") and WP.flag_on then
        for _, flag in ipairs(NO_SEIKRET) do
            p.hunter:call(WP.flag_on, flag)
        end
    end

    if name == "boost_action" then
        -- the stance drains stamina and from PHASE_2 goes to the Offset Slash at zero
        kit.armor(p)
        local ours = p.bank == data.bank -- not in the frame the start motion is set
        local phase2 = ours and kit.phase_reached(data.motions[p.motion_id], "PHASE_2", frame)
        local stamina = WP.stamina and WP.use_stamina and p.hunter:call(WP.stamina)
        if stamina then
            stamina:call(WP.use_stamina, STANCE_STAMINA)

            if phase2 and WP.stamina_left and stamina:call(WP.stamina_left) <= 0 then
                return wp03.start(p, "finish", p.motion_id, FROM_STANCE)
            end
        end

        -- the stick steers the dash and turns the standing hunter
        kit.steer(p, STANCE_TURN * dt)

        -- releasing the stick stops the dash for good
        if ours and (p.motion_id == 11 or (p.motion_id == 10 and kit.in_window(flags, "ActionFlag1", frame)))
            and not core.stick(p) then
            apply(p, host, data.bank, 14)
        end

        stance_turn(p, host, flags, frame)

        -- from PHASE_2: Offset Slash when ATTACK_SP_B is released, or on ATTACK_01 in the cancel window
        local pre, open = kit.window(cancel, "BOOST_ACTION_FINISH", frame)
        local slash = parts.taken(p, "ATTACK_01", pre, open or kit.in_window(cancel, "All", frame))

        -- holding the keyboard key counts as holding ATTACK_SP_B
        if phase2 and (not (core.keep(p, "KEEP_ATTACK_SP_B") or core.held("boost_action"))
            or slash) then
            return wp03.start(p, "finish", p.motion_id, FROM_STANCE)
        end

        return
    end

    if name == "renzoku" then
        local m = data.motions[20]

        -- a motion change is visible one frame late
        if p.bank ~= data.bank then
            return
        end

        if host.ended then -- the action ended in its last update
            return finish_renzoku(p, host.ended)
        end

        if parts.taken(p, "DODGE", kit.window(cancel, "BOOST_RENZOKU_SLASH_FINISH", frame)) then
            return finish_renzoku(p, p.motion_id == 20 and frame or 0)
        end

        -- still on the link motion (61 / 62), which is its first slash
        if p.motion_id ~= 20 then
            return
        end

        if kit.in_window(flags, "ActionFlag1", frame) then
            -- for the root motion hook, which only needs the direction
            wp03.rush = kit.input_dir(p)
        end

        -- the attack buttons have to be pressed again every _RushInputTime to keep going
        local sp, at = core.keep(p, "KEEP_ATTACK_SP"), core.keep(p, "KEEP_ATTACK_00")

        -- the held state is only read in this phase, so a button held into it counts as a press
        if not host.missed and kit.key_at(m.motion_phase, frame) == "PHASE_2" then
            if (sp and not host.sp) or (at and not host.at) then
                host.edges = host.edges + 1
            end

            host.sp, host.at = sp, at
            host.rush = host.rush + dt
            if host.rush >= RUSH_TIME then
                -- from the previous frame, so an _ActionTrg1 in this update also ends the rush
                if host.edges < RUSH_COUNT then
                    host.missed = host.seen or frame
                end

                host.rush, host.edges = 0, 0
            end
        end

        host.seen = frame
        return
    end

    if (name == "close_move" or name == "close_slash" or name == "close_hit") and WP.flag_on and NO_FLOW then
        p.hunter:call(WP.flag_on, NO_FLOW)
    end

    if name == "close_slash" or name == "close_hit" then
        kit.armor(p)
    end

    if name == "close_move" then
        -- The dash has armor and turns toward the offset monster. The motion's own track sets the distance, from
        -- the marked position in the action argument.
        kit.armor(p)

        if WP.on_status and HYPER_ARMOR then
            p.hunter:call(WP.on_status, HYPER_ARMOR)
        end

        local at = dash_target(host)
        if at then
            if frame < DASH_SCALE_FROM then
                kit.mark(p, at, false)
            end

            local way = at - core.position(p.hunter)
            way.y = 0

            if WP.turn and FRONT and way:length() > 0.01 then
                way = way:normalized()
                local facing = WP.object and forward_of(p)

                -- Within 90 degrees of the target the stick can steer. Once it does, homing is off for the rest of
                -- the dash.
                if facing and facing:dot(way) >= 0 then
                    host.facing_target = true
                end

                if host.facing_target and kit.in_window(flags, "ActionFlag1", frame)
                    and kit.steer(p, INPUT_TURN * dt) then
                    host.steered = true
                end

                if not host.steered then
                    local speed = kit.in_window(flags, "ActionFlag2", frame) and FAST_TURN or HOMING_TURN
                    p.hunter:call(WP.turn, way, speed * dt, FRONT)
                end
            end
        end

        local pre, open = kit.window(cancel, "CLOSE_SLASH", frame)
        local spirit, slash = parts.taken(p, "ATTACK_SP", pre, open), parts.taken(p, "ATTACK_00", pre, open)

        if spirit or slash then
            if not wp03.start(p, "close_slash") then
                return false
            end

            -- the slash turns to the offset monster over _StartTurnTime
            if at and WP.turn_to and WP.action_object then
                core.guard("crescent slash turn", function()
                    local action = current_action(p)
                    if action then
                        action:call(WP.turn_to, at - core.position(p.hunter), P.close_slash_turn, 0, 8)
                    end
                end)
            end

            return true
        end

        if parts.boost_window(p, cancel, flags) then
            return wp03.start(p, "boost_action")
        end

        parts.chord_first(p, cancel)
        return
    end

    if name == "close_slash" and wp03.slash_landed then
        return wp03.start(p, "close_hit") -- the slash hit
    end

    if name == "finish" then
        kit.armor(p)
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
                p.hunter:call(WP.aim_look, P.aim_turn.rate)
            end
        end

        -- not aiming, it turns once toward the stick held when it started, at _ActionTrg1 (beta 0x5f94a7a)
        local trigger = name == "down_sheathe" and p.bank == data.bank and p.motion_id == host.motion
            and (data.motions[p.motion_id] or {}).trigger
        if trigger and trigger.ActionTrg1 and not host.stick_turned and p.frame >= trigger.ActionTrg1[1] then
            host.stick_turned = true
            local context = WP.context and p.hunter:call(WP.context)
            local arg = context and WP.action_arg and context:call(WP.action_arg)
            local action = arg and current_action(p)

            if action and context:call(WP.is_aim) ~= true and arg:call(WP.start_on) == true then
                action:call(WP.turn_to, arg:call(WP.start_dir), P.down_sheathe_turn, 0, 8)
            end
        end

        if name == "renzoku_finish" and WP.flag_on then
            -- the dash goes through its target: no pushing against characters, and root motion stays level
            for _, flag in ipairs(FINISH_FLAGS) do
                p.hunter:call(WP.flag_on, flag)
            end

            local action = WP.dash_through and sheathe_action(p)
            if action then
                action:call(WP.dash_through) -- the objects a roll passes through do not stop it
            end
        end

        if name == "renzoku_finish" and p.motion_id == 22 and host.from and host.rate then
            -- The turn phase slides the hunter back to where the finisher started, still facing along the dash. The
            -- slide is scaled to the distance covered. At _ActionTrg2 a phantom warp does the rest (0.2 s) and the
            -- hunter turns back to the original facing (0.4 s).
            local way = core.position(p.hunter) - host.from
            way.y = 0

            if kit.in_window(flags, "ActionFlag2", frame) and way:length() > 0.01 and WP.turn and FRONT then
                p.hunter:call(WP.turn, way:normalized(), P.finish_turn_speed * dt, FRONT)
            end

            if kit.in_window(flags, "ActionFlag3", frame) and WP.object and WP.forward then
                wp03.back = { rate = host.rate, axis = forward_of(p) }
            end

            local at = data.motions[22].trigger and data.motions[22].trigger.ActionTrg2
            if at and frame >= at[1] and host.lift and host.lift.time > LIFT_OVER then
                host.returned = true -- a lift that is still on uses this trigger up, then there is no warp
            end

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

                    local action = WP.turn_to and WP.action_object and current_action(p)
                    if action then
                        action:call(WP.turn_to, host.facing, 0.4, 0, 8)
                    end
                end)
            end
        end

        if name ~= "renzoku_finish" or p.motion_id == 22 then
            -- the motion speed is set every frame, with the Quick Sheathe rate during _ActionFlag1
            local skill = kit.in_window(flags, "ActionFlag1", frame) and WP.skill and WP.sheathe_rate
                and p.hunter:call(WP.skill)
            wp03.speed_now = skill and skill:call(WP.sheathe_rate) or 1.0
        end

        local context = name == "double_slash" and WP.is_aim and WP.context and p.hunter:call(WP.context)
        if context and context:call(WP.is_aim) == true and kit.in_window(flags, "AimTurn", frame) then
            -- Focus Mode: while the body turns to the aim, the slide keeps the direction of the start
            wp03.slide = host.way
        end
    end

    local roll = ROLL_FIRST[name] and kit.accepted(p, COMMAND.DODGE)

    if roll then
        kit.take_out(p, { COMMAND.ATTACK_00 })
    end

    -- Double Slash: ATTACK_01 in Special Sheathe, also while it turns toward the aim
    local stance = parts.on_action(p, "cIaiWpOff") and p.bank == data.main_bank
        and parts.open(p, cancel, "IAI_MOVE_WP_OFF_SLASH")
    local slash_pre, slash_open = kit.window(cancel, "IAI_MOVE_WP_OFF_SLASH", frame)
    local double = parts.taken(p, "ATTACK_01", slash_pre, stance or slash_open)

    -- Iai Slash comes first, and from a knockdown the Iai Spirit Slash as well
    if double and not roll and not kit.accepted(p, COMMAND.ATTACK_00)
        and not (name == "down_sheathe" and kit.accepted(p, COMMAND.ATTACK_SP)) then
        local stamina = WP.stamina and p.hunter:call(WP.stamina)
        if not stamina or not WP.stamina_enough
            or stamina:call(WP.stamina_enough, P.double_slash_stamina, false) == true then
            local way = kit.steering(p) and kit.input_dir(p)

            if not wp03.start(p, "double_slash", nil, { way = way or (WP.object and forward_of(p)),
                stick = way ~= nil and way ~= false, below = "dodge" }) then
                return false
            end

            if stamina and WP.stamina_use then
                stamina:call(WP.stamina_use, P.double_slash_stamina)
            end

            return true
        end
    end

    if not host and core.guard("knockdown sheathe", knockdown, p) then
        return true
    end

    if parts.boost_idle(p, cancel) then
        return wp03.start(p, "boost_action")
    end

    -- Spirit Charge while walking uses blend trees, which are not in the exported tables. Their motions (20/275 to 278)
    -- have the windows open throughout, so the upper body's motion decides (finish_windows).
    if not cancel and not host and parts.on_action(p, "cKijinChargeWalk", "cKijinChargeWalkStop") then
        cancel, flags = WALK_CHARGE, WALK_CHARGE
    end

    if parts.boost_window(p, cancel, flags) then
        return wp03.start(p, "boost_action")
    end

    parts.chord_first(p, cancel)

    if not host and parts.on_action(p, "cUseItemToishi") then
        local attacked = whetstone_attack(p)
        return core.guard("whetstone", parts.late_rows, p, WHETSTONE_ROWS, attacked, "walk") or attacked
    end

    if not host and parts.on_action(p, "cASkill004Dodge")
        and core.guard("mantle dodge", parts.late_rows, p, MANTLE_ROWS, false, "dodge step walk") then
        return true
    end

    if not cancel then
        return
    end

    -- BOOST_TRIGGER in a trigger window flashes the gauge if there is not enough
    if kit.in_window(flags, "Basic02_BoostTriggerTiming", frame) and parts.trigger_input() then
        boost.input("BOOST_TRIGGER")
    end

    -- Boost Trigger: a successful Foresight Slash or a full Spirit Charge can turn Boost on.
    local charging = parts.on_action(p, "cKijinCharge", "cKijinChargeWalk", "cKijinChargeWalkStop")
    -- the Foresight's canActivateBoost (beta 0x89acf50) reads its _IsSuccess, which its update sets a frame after the
    -- counter's IsMikiriSuccessed
    local foresight_action = parts.on_action(p, "cMikiriSlash") and WP.action_object and current_action(p)
    local earned = foresight_action and foresight_action:get_type_definition():is_a("app.Wp03Action.cMikiriSlash")
        and foresight_action:get_field("_IsSuccess") == true

    if charging then
        earned = WP.charge ~= nil and p.handling:call(WP.charge) == CHARGE_FULL
    end

    if kit.in_window(flags, "Basic02_BoostTriggerTiming", frame) and not boost.active and earned
        and boost.gauge >= boost.need() then
        wp03.window = true -- shows the sparkles, see bracer.cue
        wp03.trigger_row = true -- also in the frame of the trigger: the training log takes the next move's keys from it

        -- the Boost Action chord reported in the same frame refuses the trigger (checkBoostTriggerCommand, beta 0xea248a)
        if parts.trigger_input() and not parts.chord() and boost.gauge >= boost.cost("BOOST_TRIGGER") then
            wp03.window = false -- no sparkles after the trigger
            local category, index = p.category, p.index

            -- in the action's own update (acBoostPassiveTrigger.preUpdate, beta 0x8fcde0), which an action the table
            -- starts in this frame replaces
            kit.in_update(function()
                local category_now, index_now = core.live_action(p.hunter)
                if category_now ~= category or index_now ~= index or boost.active then
                    return
                end

                boost.request("BOOST_TRIGGER")
                bracer.effect("PL_GAUNTLET_BOOST_TRIGGER")
                -- Lasts as long as the action that earned it. The charge actions pass it on to each other, but a
                -- Foresight does not pass it on to the charge.
                wp03.triggered = charging
                wp03.foresight_triggered = not charging
            end)
        end
    end

    -- Foresight Slash while boosted, after it succeeded: at red it changes to the short motion, at other levels the
    -- follow-through plays faster.
    local foresight = not host and boost.active and parts.on_action(p, "cMikiriSlash")
        and p.handling:get_field("IsMikiriSuccessed") == true
    if foresight and p.bank == data.main_bank and p.motion_id ~= MIKIRI_RED
        and kit.in_window(flags, "ActionFlag2", frame) then
        wp03.speed_now = P.mikiri_speed
    end

    local short = foresight and p.bank == data.bank and p.motion_id == MIKIRI_SHORT
    -- the beta's flag WP03_BOOST_RED_MIKIRI_SHORT, on from the red slash itself
    local red_short = short or (foresight and p.bank == data.main_bank and p.motion_id == MIKIRI_RED)
    wp03.red_short = red_short

    if short then
        wp03.short_until = os.clock() + 0.2 -- for a Spirit Charge right after it
    end

    -- its follow-ups below need the counter slash to have hit (cWp03MikiriSuccessed[WP03_MIKIRI])
    local landed = foresight and p.handling:get_field("IsMikiriHitSuccessed") == true

    -- ATTACK_SP_01 during the boosted Foresight Whirl Slash is buffered from the pre-cancel window on, and carries
    -- over to the Spirit Charge after the short motion
    local sp01 = core.command(p, "ATTACK_SP_01") or (core.keep(p, "KEEP_ATTACK_SP") and core.command(p, "ATTACK_01"))
    local finish_pre, finish_open = finish_windows(p, cancel, charging)
    if landed and sp01 and (finish_open or finish_pre) then
        wp03.pre_finish = true
    elseif not foresight and not charging then
        wp03.pre_finish = false
    end

    -- With that flag the ATTACK_SP row to the Spirit Roundslash is off (see the request hook). A short press goes
    -- to the Roundslash, a long one to the Spirit Charge, which starts in its loop, fully charged.
    if red_short and landed and not (finish_open and (sp01 or wp03.pre_finish)) then
        local phase = short and (kit.phase_now(data.motions[MIKIRI_SHORT], frame) or "PHASE_1")
            or (first_phase(p) and "PHASE_1" or "PHASE_2")
        local kind = press_kind(p, press, phase)

        if kind == "long" then
            local charge = data.actions.cKijinCharge
            if charge and core.request_action(p.hunter, charge[1], charge[2]) then
                wp03.quick_charge = 30
            end

            return
        elseif kind == "short" then
            request_round(p)
            return
        end
    end

    -- Offset Slash while boosted:
    -- * from Spirit Charge with stamina left: BOOST_TRIGGER or ATTACK_SP_01 in the window, or right after a Boost
    --   Trigger
    -- * from the boosted Foresight Whirl Slash: ATTACK_SP_01
    -- * from the charge after the short motion: the buffered input, immediately
    local stamina = charging and WP.stamina and p.hunter:call(WP.stamina)
    local winded = stamina and WP.stamina_left and stamina:call(WP.stamina_left) <= 0

    -- a press in the pre-cancel window is kept for the cancel window
    wp03.charge_press = charging and boost.active and not winded and (finish_open or finish_pre)
        and (wp03.charge_press or sp01 or parts.trigger_input())

    -- letting go of ATTACK_SP comes before both of the first (table_b56636c5)
    local from_charge = charging and (wp03.pre_finish
        or (not winded and core.keep(p, "KEEP_ATTACK_SP") and (wp03.triggered or (finish_open and wp03.charge_press))))

    local from_counter = finish_open and landed and (sp01 or wp03.pre_finish)
        and not kit.accepted(p, COMMAND.AIM_SP_B) -- the Focus Strike

    if not host and boost.active and (from_charge or from_counter) then
        wp03.triggered, wp03.pre_finish = false, false

        wp03.start(p, "finish", nil, { charged = true, below = from_charge and "dodge walk" or "" })
        return
    end

    -- An Offset Slash from Spirit Charge that offset nothing has the normal ATTACK_SP follow-ups instead of the
    -- multislash (hold: Spirit Charge, tap: Spirit Blade I)
    if name == "finish" and host.charged and not host.parried and p.bank == data.bank then
        local kind = press_kind(p, press, kit.phase_now(data.motions[p.motion_id], frame) or "PHASE_1")
        local to = (kind == "long" and data.actions.cKijinCharge) or (kind == "short" and data.actions.cKijinSlash1)
        if to and core.request_action(p.hunter, to[1], to[2]) then
            return
        end
    end

    -- Peerless Multislash: ATTACK_SP. From Spinning Crimson Slash it needs Boost. Not after an Offset Slash with a
    -- clean offset, that one goes to the Follow-up Crescent Slash. The Spirit Charge version has to have offset
    -- something.
    if parts.taken(p, "ATTACK_SP", kit.window(cancel, "BOOST_RENZOKU_SLASH", frame)) then
        local allowed = name == "close_slash" or name == "close_hit"
            or (not host and parts.boost_row() and parts.on_action(p, "cRedKijinSlashFinal"))

        if name == "finish" then
            allowed = host.parried ~= PARRY_SUCCESS

            if host.charged then
                allowed = host.parried == PARRY_HIT or host.parried == PARRY_RECOIL
            end
        end

        if allowed then
            return wp03.start(p, "renzoku")
        end
    end

    -- Follow-up Crescent Slash: starts by itself after a clean offset, if the offset monster is still there
    local target = name == "finish" and host.parried == PARRY_SUCCESS and kit.in_window(cancel, "CLOSE_MOVE", frame)
        and WP.parry_target and p.handling:call(WP.parry_target)
    if target and WP.valid and target:call(WP.valid) == true then
        core.guard("dash target", kit.mark, p, core.position(target), true)
        return wp03.start(p, "close_move", nil, { target = target:add_ref() })
    end

    -- After the Spirit Charge version of the Offset Slash, Crimson Slash I opens with the Follow-up Crescent Slash.
    -- Its row is the first with ATTACK_00 in the beta's table, and a command keeps the first window it gets.
    if name == "finish" and host.charged
        and parts.taken(p, "ATTACK_00", kit.window(cancel, "CLOSE_MOVE", frame)) then
        local slash = data.actions.cSlash1
        if slash and core.request_action(p.hunter, slash[1], slash[2]) then
            return
        end
    end

    -- Iai Spirit Slash: Instant, in PHASE_2
    if buffered(host, "IAI_KIJIN_SLASH2", cancel, frame, core.command(p, "ATTACK_SP"))
        and not kit.accepted(p, COMMAND.ATTACK_00) and kit.phase_now(data.motions[p.bank == data.bank and p.motion_id], frame) == "PHASE_2" then
        return wp03.start(p, "iai_instant")
    end
end

-- The multislash ends in its own update, at the end of its motion or at the _ActionTrg1 after a missed rush
-- (cBoostRenzokuSlash.doUpdate, beta 0x109efb6), and the table takes the finisher in the frame after
-- (cActionEndToRequestAction 0x13105f0).
function updates.renzoku_end(p)
    local host = wp03.host
    if not host or host.name ~= "renzoku" or not host.applied or host.ended or p.bank ~= data.bank
        or p.motion_id ~= 20 then
        return
    end

    local m = data.motions[20]

    if kit.motion_over(p) then
        host.ended = p.frame
    elseif host.missed then
        for _, at in ipairs(m.trigger and m.trigger.ActionTrg1 or {}) do
            if at > host.missed and p.frame >= at then
                host.ended = p.frame
            end
        end
    end
end

-- The boosted red Foresight Slash changes to the short motion in its own update, after a Boost Trigger of the same
-- update (cMikiriSlash.doUpdate, beta 0xb621d65).
function updates.foresight_short(p)
    local _, _, flags = tracks(p)

    if not wp03.host and boost.active and parts.on_action(p, "cMikiriSlash") and p.bank == data.main_bank
        and p.motion_id == MIKIRI_RED and p.handling:get_field("IsMikiriSuccessed") == true
        and kit.in_window(flags, "ActionFlag1", p.frame) and data.motions[MIKIRI_SHORT] then
        kit.set_motion(p, data.bank << 12 | MIKIRI_SHORT)
    end
end

-- The slash that hit raises WP03_BOOST_PARRY_HIT in its _ActionFlag1 (cCloseSlash.doUpdate, beta 0x70728ad), and the
-- table reads it in the next frame.
function updates.slash_hit(p)
    local host = wp03.host
    local _, _, flags = tracks(p)
    wp03.slash_landed = host ~= nil and host.name == "close_slash" and host.applied and host.struck
        and p.bank == data.bank and p.motion_id == host.motion and kit.in_window(flags, "ActionFlag1", p.frame)
end

-- Focus Mode in the sheathing moves: the hunter turns toward the aim from AIM_TURN_START degrees off until it is
-- within AIM_TURN_STOP.
-- `turning` is nil, "L", "R" or "STOP". Returns "L" or "R" to start a turn, "KEEP", "STOP" or nil.
local function aim_turn_state(p, turning)
    local context = WP.context and p.hunter:call(WP.context)
    local arg = context and WP.action_arg and context:call(WP.action_arg)
    local angle = kit.angle_to(p, arg and WP.look_dir and arg:call(WP.look_dir))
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
        return kit.in_window(flags, "ActionFlag2", p.frame)
    end

    return host.name == "renzoku_finish" and p.motion_id == 22 and m ~= nil
        and kit.key_at(m.motion_phase, p.frame) == "PHASE_3"
end

local function aim_turn(p)
    local turning = wp03.turning
    local stepping = turning == "L" or turning == "R"

    if not aim_turn_window(p) then
        if stepping then
            kit.sub_end(p, 4, data.bank, AIM_TURN_STEP[turning])
        end

        wp03.turning = nil
        return
    end

    local state = aim_turn_state(p, turning)
    if state == "L" or state == "R" then
        local motion = AIM_TURN_STEP[state]

        kit.sub_motion(p, 4, data.bank, motion, {
            moving = 1.0,
            speed = 1.0,
            observe = true,
            connect = data.sub_connect and data.sub_connect[motion],
        })

        wp03.turning = state
        stepping = true
    elseif state ~= "KEEP" then
        if stepping then
            kit.sub_end(p, 4, data.bank, AIM_TURN_STEP[turning])
        end

        wp03.turning = state
        return
    end

    if stepping and WP.aim_look then
        p.hunter:call(WP.aim_look, P.aim_turn.rate)
    end
end

-- Boost keep priority of the base game's actions (setBoostOnKeep in the beta's doUpdate of each). `p`: the action and
-- motion that run now.
function updates.keep_boost(p)
    local priority = parts.on_action(p, "cSlash1", "cSlash1NoCombo", "cSlash2", "cSlash3")
        and p.bank == data.main_bank and RED_SLASH[p.motion_id]

    if parts.on_action(p, "cMikiriSlash") then
        -- red or pre-red (_IsRed)
        priority = ((p.bank == data.main_bank and p.motion_id == MIKIRI_RED)
            or (p.bank == data.bank and p.motion_id == MIKIRI_SHORT)) and 400
    elseif parts.on_action(p, "cKijinCharge", "cKijinChargeWalk", "cKijinChargeWalkStop") then
        priority = 500
    elseif parts.on_action(p, "cKijinSlashRound") then
        local action = WP.action_object and current_action(p)
        priority = action and action:get_type_definition():is_a("app.Wp03Action.cKijinSlashBase")
            and action:get_field("_IsRed") == true and 600
    elseif parts.on_action(p, "cRedKijinSlashFinal") and not wp03.host then
        priority = 700
    end

    if priority then
        boost.hold(priority)
    end
end

-- Tracks that need Boost, on motions both games have (Crimson Slash II and III). The installed motion list has the same
-- speed keys behind filter 26, which nothing raises for this weapon. Raising it would apply them twice.
local function boosted_tracks(p)
    local boosted = boost.active and p.bank == data.main_bank and data.boosted[p.motion_id] or nil
    if boosted and boosted.when == "foresight"
        and not (parts.on_action(p, "cMikiriSlash") and p.handling:get_field("IsMikiriSuccessed") == true) then
        return nil
    end

    return boosted
end

function wp03.update(p, dt)
    core.guard("start turn", reset_start_turns, p)

    if not parts.on_action(p, "cMikiriSlash", "cKijinCharge", "cKijinChargeWalk", "cKijinChargeWalkStop") then
        wp03.triggered, wp03.charge_press = false, false
    end

    if not parts.on_action(p, "cMikiriSlash") then
        wp03.foresight_triggered = false
    end

    wp03.red_short = false
    local aura = WP.aura and p.handling:call(WP.aura)

    if aura == RED and wp03.aura ~= RED then
        wp03.red_parries = 0
    end

    wp03.aura = aura

    follow_slashes(p, aura)

    if not wp03.ready or not core.same(wp03.motion, p.motion) or core.bank_lost(p.motion) then
        wp03.ready = core.attach_bank(p.motion, data.resource.bank)
        wp03.motion = p.motion
        wp03.boosted = boost.active -- new hunter, so Boost did not just run out

        if not wp03.ready then
            return
        end
    end

    if not wp03.host and p.drawn and p.bank ~= data.bank and parts.on_action(p, "cIdle", "cAimIdle") then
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

        if not wp03.host and parts.on_action(p, "cIdle", "cMove") and wp03.start(p, "renzoku_finish") then
            wp03.owed = nil
        end
    end

    if wp03.host then
        drive(p, wp03.host, dt)
    end

    if wp03.no_jump then
        core.guard("dodge", dodge_no_jump, p)
    end

    local loop = wp03.charge_loop
    if loop then -- full Spirit Charge after the short Foresight: its loop, after the link motion
        loop.tries = loop.tries - 1

        if parts.on_action(p, "cKijinCharge") then
            if p.bank << 12 | p.motion_id ~= CHARGE_LOOP and not kit.linking(p) then
                kit.set_motion_after(p, CHARGE_LOOP, loop.from) -- the start motion won
            end

            wp03.charge_loop = nil
        elseif loop.tries <= 0 then
            wp03.charge_loop = nil
        end
    end

    core.guard("gesture", parts.update_gesture, p, dt)
    core.guard("sheathed gesture", parts.update_sheathed, p)

    if wp03.quick_charge then -- waits for the charge's doEnter hook
        wp03.quick_charge = wp03.quick_charge > 1 and wp03.quick_charge - 1 or nil
    end

    parts.inputs(p)
    parts.boost_on(p)
    parts.boost_over(p)
    wp03.rush, wp03.slide, wp03.back, wp03.trigger_row = nil, nil, nil, false
    wp03.window, wp03.speed_now = false, nil
    parts.ask()
    rules(p, dt)
    aim_turn(p)

    if WP.motion_speed and (wp03.speed_now or wp03.sped) then -- the beta sets the motion speed every frame
        p.hunter:call(WP.motion_speed, wp03.speed_now or 1.0)
        wp03.sped = wp03.speed_now ~= nil
    end

    core.guard("hit groups", share_hits, p)
    update_burst(p, dt)
end

-- Another weapon is in hand now.
function wp03.leave()
    core.guard("start turn", reset_start_turns)
    wp03.rush, wp03.slide, wp03.back = nil, nil, nil
    wp03.host, wp03.gesture, wp03.sheathed, wp03.ready, wp03.curves = nil, nil, nil, false, nil
    wp03.boost_press, wp03.refused, wp03.kept = nil, false, {}

    if sharing then
        pcall(sharing.call, sharing, BURST.own_groups)
        sharing = nil
    end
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

    -- every attack that meets the slash reports its result, and the last one counts
    host.parried = sdk.to_int64(args[3]) & 0xFFFFFFFF

    core.guard("offset reward", function()
        if not WP.aura then
            return
        end

        if p.handling:call(WP.aura) ~= RED then
            if WP.add_aura then
                p.handling:call(WP.add_aura) -- the game raises the level only once per action
                p.handling:set_field("_IsAuraStop", true) -- holds the new level's gauge for _AuraStopTime

                if p.handling:call(WP.aura) == RED then
                    wp03.red_parries, wp03.aura = 0, RED
                end
            end
        elseif not host.refilled and WP.aura_gauge and WP.holder_add then
            -- at red it refills the spirit gauge instead, once per Offset Slash, less each time while the level lasts
            host.refilled = true
            local amount = RED_RECOVER[math.min(wp03.red_parries, 3) + 1]
            wp03.red_parries = wp03.red_parries + 1
            local gauge = p.handling:call(WP.aura_gauge)
            if gauge and amount > 0 then
                gauge:call(WP.holder_add, amount, false)
            end
        end
    end)
end

-- The Iai Spirit Slash's effect at the point of a hit. The game sends its sound.
local function iai_effect(p, info)
    local effects = p.hunter:get_field("_HunterEffect")
    if not (effects and IAI_HIT and WP.body_effect and BURST.effect_params and BURST.effect_at
        and BURST.effect_placed) then
        return
    end

    local params = sdk.create_instance("app.cEffectOverwriteParams"):add_ref()
    params:call(BURST.effect_params)
    params:call(BURST.effect_at, info:call(BURST.hit_position))
    params:call(BURST.effect_placed, true)
    effects:call(WP.body_effect, IAI_HIT, params)
end

-- Hits of the Instant are stored for the delayed slashes, same as the normal Iai Spirit Slash. The slashes start
-- once the counter succeeded.
local function instant_hit(p, hit)
    local wp = p.handling
    local list = wp:get_field("_IaiDelayHitInfo")
    local flags = struck_flags(hit.info)

    -- the game's own handler ignored the hit
    if not list or wp:get_field("_IsHit") ~= true or flags & 0x440000 ~= 0x40000 then
        return
    end

    if list:call("get_Count") == hit.count and flags & 0x4000 == 0 then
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

    iai_effect(p, hit.info)
end

-- After the motions: what the beta reads from the motion's tracks in the same frame.
function wp03.late(p)
    local entry = tracks(p)
    local slash = wp03.host

    -- a partial offset gives armor for the rest of the slash (cHunterWeaponHandlingBase.lateUpdate, beta 0x28e541)
    if slash and slash.name == "finish" and (slash.parried == PARRY_HIT or slash.parried == PARRY_RECOIL)
        and p.category == slash.action[1] and p.index == slash.action[2] and WP.on_status and HYPER_ARMOR then
        p.hunter:call(WP.on_status, HYPER_ARMOR)
    end

    bracer.tracks(p, (p.bank == data.bank and entry) or boosted_tracks(p),
        wp03.host and wp03.host.charged and VIA_FILTERS or nil)

    -- the motion sequence filters the effects depend on
    parts.effect_sounds(p, p.bank == data.bank and entry and entry.effect_sounds or nil, {
        [VIA_CHARGE] = wp03.host ~= nil and wp03.host.charged == true,
        [BURST_FILTER[1]] = wp03.burst_filter,
    })

    for _, span in ipairs(entry and entry.timer_rate or {}) do
        if p.frame >= span[1] and p.frame <= span[2] then
            boost.motion_rate = span[3]
        end
    end

    -- the standing gesture's own sound track is not audible
    local host = wp03.host
    local cue = host and host.applied and GESTURE_SOUND[host.name]

    if cue and not host.sounded and p.bank == data.bank and p.motion_id == host.motion and p.frame >= cue[1] then
        host.sounded = true
        sound.trigger(p.hunter, cue[2])
    end

    bracer.cue(wp03.window, p.hunter)
end

local function mine(p, action)
    local owner = WP.action_owner and action:call(WP.action_owner)
    return owner ~= nil and owner:get_address() == p.hunter:get_address()
end

-- The Spirit Charge's doEnter reads its charge speed type from the combo level if there is one, so the level is set for
-- the call only. At red, Crimson Slash II and III give the speed of Spirit Blade II and III.
local function charge_enter(p, action, level)
    if not level and WP.aura and p.handling:call(WP.aura) == RED then
        level = parts.on_action(p, "cSlash2") and COMBO_SECOND or parts.on_action(p, "cSlash3") and COMBO_THIRD
    end

    if not level or not mine(p, action) or not WP.combo_lv or not WP.set_combo_lv then
        return nil
    end

    local before = p.handling:call(WP.combo_lv)
    p.handling:call(WP.set_combo_lv, level)
    return before
end

local function charge_entered(p, _, before)
    p.handling:call(WP.set_combo_lv, before)
end

-- After the short red Foresight the charge starts in its loop with speed type 3. The loop motion is set on the next
-- update, because doEnter's own motion wins over one set in the hook.
local function quick_charge_entered(p, action, before)
    p.handling:call(WP.set_combo_lv, before)
    action:set_field("_Phase", 1)
    -- doEnter just set the start motion, so put the loop over it. The next update checks that it stayed.
    local from = { id = data.bank << 12 | MIKIRI_SHORT, frame = p.motion_id == MIKIRI_SHORT and p.frame or 0.0 }
    kit.set_motion_after(p, CHARGE_LOOP, from)
    wp03.charge_loop = { from = from, tries = 3 }
end

-- After the short Foresight the beta starts the charge's two upper body motions at blend rate 0 and never adds the
-- KijinChargeStart filter.
local DETAIL = sdk.find_type_definition("app.HUNTER_MOTION_SUB_SET_DETAIL")

local function quiet_sub_start(args)
    sdk.set_native_field(args[3], DETAIL, "<BlendRate>k__BackingField", 0.0)
    sdk.set_native_field(args[3], DETAIL, "<BlendZeroStartWhenMotionEmpty>k__BackingField", true)
end

-- The base game's sub action adds that filter on enter and on every update, so remove it again here.
local start_filter

local function drop_charge_start(p)
    if start_filter == nil then
        start_filter = kit.find_filter("app.Wp03_MotSeqFilter", "KijinChargeStart") or false
    end

    if start_filter then
        kit.drop_filter(p, start_filter.page, start_filter.number)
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
            and kit.phase_now(data.motions[p.motion_id], p.frame)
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

        local action = state and WP.action_object and WP.own_guide and current_action(p)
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
        return wp03.trigger_row == true
    end

    local boosted = boost.active and not wp03.trigger_row

    -- base game row that a Boost row replaces
    if when == "noboost" then
        return not boosted
    end

    return boosted
end

-- Training area: the three Boost combos replace the game's own while Boost is on.
wp03.combo_rules = data.combo and WP.combo_table and { table = WP.combo_table, rows = data.combo.rows }

function wp03.combo_when()
    return wp03.guide_when("boost")
end

-- The attack the beta's table would have taken in this frame after a stealth attack, or nil. `work`: the row's first
-- argument.
local press_row -- the base game's check of R2 (cWp03AttackSPInputTypeCheck)

local function stealth_attack(p, work)
    local on = kit.commands(work, true)

    for _, row in ipairs(STEALTH) do
        if on(row.id) and not (row.command == "ATTACK_SP_00" and core.command(p, "ATTACK_SP_00_01")) then
            return row.attack == "step" and step_slash(p) or row.attack
        end
    end

    local supporter = press_row and WP.hunter_motion and p.hunter:call(WP.hunter_motion)
    local seq = supporter and WP.base_seq and WP.seq_phase and supporter:call(WP.base_seq)
    if not seq or seq:call(WP.seq_phase) ~= PHASE_3 then
        return nil
    end

    local held = core.keep(p, "KEEP_ATTACK_SP")
    if held and press_row:get_field("_PressedTimer") > wp03.press_time(p)
        and press_row:get_field("_IsOncePressedOtherKey") ~= true then
        return "cKijinCharge"
    end

    return not held and press_row:get_field("_IsOncePressedR2") == true and "cKijinSlash1" or nil
end

-- Filters action requests from the game's command table.
-- * A row only the beta has was asked for in this frame: none of the rows after it.
-- * During a move, only what the beta's table allows from it goes through.
-- * At red some rows lead to another attack in the beta (beta_attack).
local weapon_actions

local function refuse(args, field)
    local host, p = wp03.host, core.player
    if not p or p.weapon ~= TACHI or kit.not_ours(p, args[3]) then
        return
    end

    weapon_actions = weapon_actions or classes_of(2)

    local ok, verdict = pcall(function()
        local id = sdk.to_managed_object(args[4]):get_field(field)
        if not id or id:get_field("_HasValue") ~= true then
            return nil
        end

        local target = id:get_field("_Value")

        if parts.outranked(target:get_field("_Category"), target:get_field("_Index")) then
            return "refuse"
        end

        if not host and target:get_field("_Category") == 1 and parts.on_action(p, table.unpack(STEALTH_ACTIONS)) then
            common_actions = common_actions or classes_of(1)
            local attack = AFTER_ATTACKS[common_actions[target:get_field("_Index")]] and stealth_attack(p, args[3])
            return attack and { attack } or nil
        end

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

        if class == "cKijinStub" and core.command(p, "ATTACK_SP_00_01") then
            return "refuse"
        end

        if not host then
            -- boosted red Foresight Whirl Slash: no ATTACK_SP to the Roundslash
            if class == "cKijinSlashRound" and wp03.red_short and parts.on_action(p, "cMikiriSlash") then
                return "refuse"
            end

            return beta_attack(p, class)
        end

        local verdict = "refuse"

        -- a move starts in this frame, and the table must not take the same buttons for the old or the new one
        if not host.applied or host.born == kit.frame then
            if class == host.carrier and not host.same then
                verdict = nil
            end
        elseif not host.move.allow or p.category ~= host.action[1] or p.index ~= host.action[2] then
            verdict = nil
        else
            local motion = host.bank == data.bank and data.motions[p.motion_id]
            local over = motion and not motion.loops and not host.move.loop and host.name ~= "renzoku"
                and not (host.move.next and host.move.next[p.motion_id]) and kit.motion_over(p)
            -- in PHASE_2 of the sheathing moves ATTACK_SP is the Instant's, also where the normal slash's window is open
            local instant = host.move.sheathe and class:find("^cIaiKijinSlash") ~= nil
                and kit.phase_now(motion, p.frame) == "PHASE_2"

            if not instant and (over or host.move.allow[class]) then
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

    if type(verdict) == "table" then
        request_attack(p, verdict)
    end

    return sdk.PreHookResult.SKIP_ORIGINAL
end

function wp03.install()
    if WP.handling_update then
        sdk.hook(sdk.find_type_definition("app.cHunterWp03Handling"):get_method(WP.handling_update), function(args)
            core.guard("move requests", function()
                local p = core.player
                if p and p.weapon == TACHI and p.handling
                    and sdk.to_managed_object(args[2]):get_address() == p.handling:get_address() then
                    requests(p)
                end
            end)
        end)
    end

    -- the beta's reset (faint and setup) also clears the red Offset count and the multislash's delayed slashes
    if WP.handling_reset then
        sdk.hook(sdk.find_type_definition("app.cHunterWp03Handling"):get_method(WP.handling_reset), function(args)
            core.guard("handling reset", function()
                local p = core.player
                if p and p.handling and sdk.to_managed_object(args[2]):get_address() == p.handling:get_address() then
                    wp03.red_parries = 0
                    records, pending = {}, nil
                end
            end)
        end)
    end

    if WP.root_delta and VEC3 then
        sdk.hook(sdk.find_type_definition("app.HunterCharacter"):get_method(WP.root_delta), function(args)
            if wp03.rush or wp03.slide or wp03.back then
                pcall(rush_move, args)
            end
        end)
    end

    if GROUND.updated then
        sdk.hook(sdk.find_type_definition("app.HunterCharacter"):get_method(GROUND.updated), function(args)
            local host, p = wp03.host, core.player
            if host and host.name == "renzoku_finish" and p
                and sdk.to_managed_object(args[2]):get_address() == p.hunter:get_address() then
                core.guard("finisher ground", stay_on_ground, p, host)
            end
        end)
    end

    if STEP.update then
        sdk.hook(sdk.find_type_definition("app.Wp03Action.cIaiWpOff"):get_method(STEP.update), function(args)
            local host, p = wp03.host, core.player
            if host and host.name == "renzoku_finish" and host.applied and host.bank == data.bank and p then
                local action = sdk.to_managed_object(args[2])

                if mine(p, action) then
                    core.guard("finisher step up", step_up, p, host, action)
                end
            end
        end)
    end

    if WP.press_check and SHORT_PRESS then
        local row = sdk.find_type_definition("app.btable.PlCommand.cWp03AttackSPInputTypeCheck")
        local waiting

        sdk.hook(row:get_method(WP.press_check), function(args)
            waiting = core.guard("late press", late_press, args)

            core.guard("stealth press", function()
                local p = core.player
                local known = press_row and press_row:get_address() == sdk.to_int64(args[2])

                if p and p.weapon == TACHI and not known and parts.on_action(p, table.unpack(STEALTH_ACTIONS))
                    and not kit.not_ours(p, args[3]) then
                    press_row = sdk.to_managed_object(args[2]):add_ref()
                end
            end)
        end, function(retval)

            if not waiting or (sdk.to_int64(retval) & 0xFFFFFFFF) == 0 then
                return retval
            end

            waiting:set_field("_IsOncePressedR2", true)
            return sdk.to_ptr(0)
        end)
    end

    for key, field in pairs({ request = "_ActionID", request_full = "_BaseActionIDCache" }) do
        if WP[key] then
            local owner = key == "request" and "app.btable.PlCommand.cRequestAction"
                or "app.btable.PlCommand.cRequestActionFull"
            sdk.hook(sdk.find_type_definition(owner):get_method(WP[key]),
                function(args) return refuse(args, field) end, function(retval) return retval end)
        end
    end

    -- true if the row is run for the player's hunter during one of the moves in `names`
    local function in_move(args, names)
        local p, host = core.player, wp03.host
        return p ~= nil and p.weapon == TACHI and host ~= nil and names[host.name] == true
            and not kit.not_ours(p, args[3])
    end

    -- true if the row is run for the player's hunter in cIaiWpOff, the Special Sheathe and the moves on it. Their doUpdate
    -- raises weapon flag WP03_IAI in the beta (0xe5c9b1), which stops the escape dodge (isEscapeDashCondition, 0x237554).
    -- The base game has no such flag.
    local function in_sheathe(args)
        local p, key = core.player, data.actions.cIaiWpOff
        return p ~= nil and p.weapon == TACHI and p.category == key[1] and p.index == key[2] and not kit.not_ours(p, args[3])
    end

    if WP.dodge_judge and WP.combat_enemies and WP.enemy_count then
        local enemies, count

        -- The judge tries the escape dodge on each monster of this list, and with none it goes on to its other checks.
        sdk.hook(sdk.find_type_definition("app.btable.PlCommand.cDodgeTypeJudge"):get_method(WP.dodge_judge),
            function(args)
                local list = in_sheathe(args) and core.player.hunter:call(WP.combat_enemies)
                if list then
                    enemies, count = list, list:call(WP.enemy_count)
                    list:set_field("_size", 0)
                end
            end, function(retval)

                if enemies then
                    enemies:set_field("_size", count)
                    enemies = nil
                end

                return retval
            end)
    end

    if WP.fall_check then
        local row = sdk.find_type_definition("app.btable.PlCommand.cNoGroundHighToRequestAction")
        local barred

        -- Refusing the request instead would still end the table, and the dodge and sheathe rows come after this one.
        sdk.hook(row:get_method(WP.fall_check), function(args)
            barred = in_move(args, NO_FALL)
        end, function(retval)

            if barred then
                return sdk.to_ptr(0)
            end

            return retval
        end)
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
                -- 2: the second Follow-up Crescent Slash needs the first one to hit the monster it offset
                core.guard("crescent slash hit", function()
                    local info = sdk.to_managed_object(args[3])
                    local target = WP.parry_target and p.handling:call(WP.parry_target)
                    local owner = WP.damage_owner and info:call(WP.damage_owner)
                    if target and owner and WP.valid and target:call(WP.valid) == true
                        and owner:get_address() == target:get_address()
                        and struck_flags(info) & 0x440000 == 0x40000 then
                        host.struck = true
                    end
                end)
            elseif host.name == "renzoku" then
                -- 1: multislash hits (request set 952)
                core.guard("multislash record", remember, sdk.to_managed_object(args[3]))
            elseif host.name == "iai_instant" and WP.delay_info then
                -- 3: handled after the game's own handler
                core.guard("instant hit", function()
                    local list = p.handling:get_field("_IaiDelayHitInfo")

                    instant = { info = sdk.to_managed_object(args[3]):add_ref(),
                        count = list and list:call("get_Count") }
                end)
            elseif host.name == "finish" and WP.use_sharpness then
                core.guard("offset slash sharpness", use_sharpness, p, sdk.to_managed_object(args[3]))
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

    -- In Focus Mode the beta judges the direction from the stick at the slash's start (cSlash1 beta 0x7072f84,
    -- cKijinSlashBase 0x5d8d144), the base game from the command's.
    local function aimed_direction(type_name, key)
        local slash = sdk.find_type_definition(type_name)
        if not (slash and WP[key] and WP.aim_attack and WP.start_dir and WP.action_dir and WP.set_action_dir) then
            return
        end

        local arg, saved

        sdk.hook(slash:get_method(WP[key]), function(args)
            local p = core.player
            arg, saved = nil, nil

            if not p or p.weapon ~= TACHI or not WP.context or not WP.action_arg then
                return
            end

            core.guard("aimed slash direction", function()
                local now = p.hunter:call(WP.context):call(WP.action_arg)
                if now and now:call(WP.aim_attack) == true and mine(p, sdk.to_managed_object(args[2])) then
                    arg, saved = now, now:call(WP.action_dir)
                    now:call(WP.set_action_dir, now:call(WP.start_dir))
                end
            end)
        end, function(retval)

            local now, dir = arg, saved
            arg, saved = nil, nil

            if now then
                core.guard("aimed slash direction", function() now:call(WP.set_action_dir, dir) end)
            end

            return retval
        end)
    end

    aimed_direction("app.Wp03Action.cSlash1", "slash_dir")
    aimed_direction("app.Wp03Action.cKijinSlashBase", "spirit_dir")

    local charge = sdk.find_type_definition("app.Wp03Action.cKijinCharge")
    if charge and WP.charge_enter then
        local function quick()
            local p = core.player
            return p and p.weapon == TACHI
                and (wp03.quick_charge or (wp03.short_until and os.clock() <= wp03.short_until)) and p or nil
        end

        local entering, before, short

        sdk.hook(charge:get_method(WP.charge_enter), function(args)
            local p = core.player
            entering, before, short = nil, nil, quick() ~= nil

            if not p or p.weapon ~= TACHI then
                return
            end

            local action = sdk.to_managed_object(args[2])
            before = core.guard("charge speed", charge_enter, p, action, short and COMBO_THIRD or nil)
            entering = before ~= nil and action or nil
        end, function(retval)

            local action, p = entering, core.player
            entering = nil

            if action and p then
                core.guard("charge speed", short and quick_charge_entered or charge_entered, p, action, before)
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
end

return wp03
