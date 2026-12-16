local core = require("ascendance.core")
local boost = require("ascendance.boost")
local bracer = require("ascendance.bracer")
local fx = require("ascendance.fx")
local kit = require("ascendance.kit")
local sound = require("ascendance.sound")
local data = require("ascendance.data.wp00")
local training_log = require("ascendance.data.common").training_log

local SWORD = core.enum("app.WeaponDef.TYPE", "LONG_SWORD") -- the game's name for the Great Sword
local wp00 = { type = SWORD, host = nil, ready = false, rest = {}, draw_frames = 0 }
local API = core.API

wp00.rules = data.boost
wp00.effects = { data.charge_effect.path }

wp00.sounds = {
    file = "11_TriggerInfoList/2_00_00/Weapon/HunterWp00_Effect_2_00_00_TriggerInfoListData.user",
    trigger = data.charge_effect.sounds[0], -- one id from that list
    media = "12_Bank/2_00_00/Weapon/Wp00/Wp00_2_00_00_m_BankListData.user",
    bank = "Wp00_Cmn_2_00_00_m",
}

local WP = core.api {
    update = { "app.cHunterWp00Handling", "doUpdate()" },
    just_timing = { "app.cHunterWp00Handling", "isJustChargeTiming()" },
    charge_enter = { "app.Wp00Action.cChargeBase", "doEnter()" },
    slash_enter = { "app.Wp00Action.cParrySlash", "doEnter()" },
    set_lean = { "app.cHunterWp00Handling", "set_ChargeTurnDeg(System.Nullable`1<System.Single>)" },
    components = { "app.AppActionUtil.cActionParamEditableArray`1<app.cCharacterActionComponentBase>",
        "get_DataArray()" },
    charge_rate = { "app.cHunterWp00Handling", "get_ChargeTimeRate()" },
    gimmick_end = { "app.cHunterWp00Handling", "endWpGimmickChargeLv_Type0304()" },
    weapon = { "app.HunterCharacter", "get_Weapon()" },
    get_overheat = { "app.cHunterWp00Handling", "get_OverwriteChargeOverHeatTime()" },
    set_overheat = { "app.cHunterWp00Handling", "set_OverwriteChargeOverHeatTime(System.Nullable`1<System.Single>)" },
    seconds = { "app.cHunterWeaponHandlingBase", "get_ElapsedSecond()" }, -- get_DeltaTime() counts in frames
    landed = { "app.cHunterWeaponHandlingBase", "get_IsHitAttackToEnemy()" },
    grounded = { "app.CharacterBase", "get_Landed()" },
    set_grounded = { "app.CharacterBase", "set_Landed(System.Boolean)" },
    fly_strike_enter = { "app.Wp00Action.cPenetrateSlashFly", "doEnter()" },
    fly_strike_update = { "app.Wp00Action.cPenetrateSlashFly", "doUpdate()" },
    parry_state = { "app.cHunterWeaponHandlingBase", "get_ParryState()" },
    parry_continue = { "app.cHunterWeaponHandlingBase", "set_IsParryInfoContinue(System.Boolean)" },
    get_motion = { "app.cSetMotionID", "get_MotionSetID()" },
    set_motion = { "app.cSetMotionID", "setMotionSetID(System.UInt32)" },
    on_status = { "app.HunterCharacter", "onHunterStatusFlag(app.HunterDef.STATUS_FLAG)" },
    has_status = { "app.HunterCharacter", "checkHunterStatusFlag(app.HunterDef.STATUS_FLAG)" },
    hunter_status = { "app.cHunterContext", "get_HunterStatus()" },
    status_flags = { "app.cHunterStatus", "get_HunterStatusFlag()" },
    off_status = { "ace.cSafeContinueFlagGroup", "off(System.UInt32)" },
    on_flag = { "app.HunterCharacter", "onHunterContinueFlag(app.HunterDef.CONTINUE_FLAG)" },
    on_weapon = { "app.HunterCharacter", "onWeaponContinueFlag(app.WeaponDef.CONTINUE_FLAG)" },
    has_attr = { "app.cHunterActionBase", "isAttr(app.HunterDef.ACTION_ATTR)" },
    on_attr = { "app.cHunterActionBase", "onAttr(app.HunterDef.ACTION_ATTR)" },
    off_attr = { "app.cHunterActionBase", "offAttr(app.HunterDef.ACTION_ATTR)" },
    on_character = { "app.CharacterBase", "onContinueFlag(app.CharacterDef.CONTINUE_FLAG)" },
    motion_speed = { "app.HunterCharacter", "set_ActionMotionSpeed(System.Single)" },
    stop_hit_stop = { "app.HunterCharacter", "terminateHitStop()" },
    no_pickup = { "app.HunterCharacter", "requestGiveUpRidePorter()" },
    stamina = { "app.HunterCharacter", "get_HunterStamina()" },
    use_stamina = { "app.cHunterStamina", "requestUseStaminaContinuous(System.Single)" },
    stamina_left = { "app.cHunterStamina", "get_Stamina()" },
    skill = { "app.HunterCharacter", "get_HunterSkill()" },
    draw_skill = { "app.cHunterSkill", "startBttoWaza(System.Boolean)" },
    context = { "app.HunterCharacter", "get_HunterContext()" },
    action_arg = { "app.cHunterContext", "get_ActionArg()" },
    start_on = { "app.cHunterActionArg", "get_IsEnableStartInputWorldDir()" },
    start_dir = { "app.cHunterActionArg", "get_StartInputWorldDir()" },
    input_on = { "app.cHunterActionArg", "get_IsEnableInputWorldDir()" },
    input_dir = { "app.cHunterActionArg", "get_InputWorldDir()" },
    aiming = { "app.cHunterActionArg", "get_IsAim()" },
    look_dir = { "app.cHunterActionArg", "get_CameraLookAtDir()" },
    turn_to = { "app.cHunterActionBase",
        "startAngleYRotToTarget(via.vec3, System.Single, app.mcAngleYRotator.SET_TYPE, via.curve.EaseType)" },
    root_delta = { "app.HunterCharacter", "adjustMotionRootDelta(via.vec3, via.Quaternion)" },
    action_info = { "app.HunterCharacter", "get_CurrentActionInfo()" },
    guide_id = { "app.HunterCharacter.cCurActionInfo", "get_ActionGuideID()" },
    set_camera = { "app.HunterCharacter.cCurActionInfo", "set_BaseCameraAttachParamGuid(System.Guid)" },
    camera_of = { "app.cHunterBaseActionBase", "get_BaseCameraAttachParamGuid()" },
    request = { "app.btable.PlCommand.cRequestAction",
        "success(app.cPlayerBTableCommandWork, app.btable.PlCommand.cRequestActionArg)" },
    request_full = { "app.btable.PlCommand.cRequestActionFull",
        "success(app.cPlayerBTableCommandWork, app.btable.PlCommand.cRequestActionFullArg)" },
    parry_result = { "app.btable.PlCommand.cWpParryResultCheck",
        "success(app.cPlayerBTableCommandWork, app.btable.PlCommand.cWpParryResultCheckArg)" },
    quest = { "app.MissionManager", "get_QuestDirector()" },
    award = { "app.cQuestDirector", "addQuestAwardCount(app.QuestDef.AwardID, System.UInt32)" },
    catalog = { "app.PlayerManager", "get_Catalog()" },
    param = { "app.cPlayerCatalogHolder", "get_Wp00ActionParam()" },
    body_effect = { "app.cHunterEffect", "playBodyEffect(app.EffectID_Common.ID, app.cEffectOverwriteParams)" },
    combo_table = { "app.user_data.cActionGuideDataSetting",
        "get_ActionGuideData_Wp00Cobmo()" }, -- the typo is the game's
    command_result = { "app.cHunterContext", "get_CommandResult()" },
    work_context = { "app.cPlayerBTableCommandWork", "get_HunterContext()" },
    weapon_flag = { "app.HunterCharacter", "checkWeaponContinueFlag(app.WeaponDef.CONTINUE_FLAG)" },
    own_guide = { "app.cHunterBaseActionBase", "get_ActionGuideID()" },
    camouflage = { "app.cGUIActionGuideController", "getCamouflageViewParam_Wp00(app.ACTION_GUIDE_PL_PARAM)" },
    camouflage_always = { "app.cGUIActionGuideController",
        "getCamouflageViewParamAlways_Wp00(app.ACTION_GUIDE_PL_PARAM)" },
    log_buttons = { "app.cGUI600100ActionLogParts.cGUIActionGuideLogParts",
        "updateButtonDisp(app.ACTION_GUIDE_VIEW_PARAM)" },
    key_icon = { "app.cGUITripleGuideIcon",
        "setPLButtonIconTex(via.gui.Panel, app.PlayerKey.PAD, app.PlayerKey.MKB, app.ActionGuideInputType.TYPE, app.ActionGuideInputType.TYPE)" },
    play_state = { "via.gui.Control", "set_PlayState(System.String)" },
    plus_icon = { "app.cGUITripleGuideIcon",
        "setMultiInputIcon(via.gui.Panel, app.ActionGuideMultiInputType.TYPE, System.Boolean, System.Boolean)" },
    log_add = { "app.cGUI600100ActionLogParts", "duplicateLogParts(app.ACTION_GUIDE_VIEW_PARAM, System.Boolean)" },
    log_lines = { "System.Collections.Generic.List`1<app.cGUI600100ActionLogParts.cGUIActionGuideLogParts>",
        "get_Count()" },
    log_line = { "System.Collections.Generic.List`1<app.cGUI600100ActionLogParts.cGUIActionGuideLogParts>",
        "get_Item(System.Int32)" },
    log_width = { "app.cGUI600100ActionLogParts.cGUIActionGuideLogParts", "getSize_X()" },
    log_size = { "app.cGUI600100ActionLogParts.cGUIActionGuideLogParts", "setSize_X(System.Single)" },
    log_position = { "app.cGUI600100ActionLogParts.cGUIActionGuideLogParts", "getPosition()" },
    log_place = { "app.cGUI600100ActionLogParts.cGUIActionGuideLogParts", "setPosition_X(System.Single)" },
    held = { "app.cPlayerCommandResult", "checkKeepCommand(System.Int32)" },
    slinger_judge = { "app.btable.PlCommand.cSlingerShootJudge",
        "judge(app.cPlayerBTableCommandWork, app.btable.PlCommand.cOptionArg)" },
    cancel_window = { "app.cPlayerCommandController",
        "setCancelIndexForCommand(System.Int32, app.ACTION_CANCEL_INDEX, System.Boolean, System.Int32)" },
    combo_param = { "app.cGUIActionGuideController", "getCurrentShortActionParamToCombo()" },
    action_enter = { "app.HunterCharacter", "doBaseActionEnter(ace.ACTION_ID)" },
    after_table = { "app.cMasterPlayerControllerEntity", "updateAfterBtable()" },
    prev_info = { "app.HunterCharacter", "get_PrevActionInfo()" },
    prev_id = { "app.HunterCharacter.cPrevActionInfo", "get_ActionGuideID()" },
    prev_set = { "app.HunterCharacter.cPrevActionInfo", "set_ActionGuideID(System.Int32)" },
    bit_on = { "ace.Bitset", "isOn(System.Int32)" },
    bit_set = { "ace.Bitset", "set(System.Int32, System.Boolean)" },
}

local VEC3 = sdk.find_type_definition("via.vec3")
local ACTION_ID = sdk.find_type_definition("ace.ACTION_ID")
local OPTIONAL = sdk.find_type_definition("System.Nullable`1<System.Single>")
local REQUEST_NONE = core.enum("app.Wp00Def.CHARGE_REQUEST_TYPE", "NONE")
local REQUEST_BASIC = core.enum("app.Wp00Def.CHARGE_REQUEST_TYPE", "BASIC")
local BT_RIDE = core.enum("app.Wp00Def.CHARGE_TYPE", "BT_RIDE")
local PARRY_HIT = core.enum("app.HunterDef.PARRY_STATE", "HIT")
local PARRY_SUCCESS = core.enum("app.HunterDef.PARRY_STATE", "SUCCESS")
local PARRY_RECOIL = core.enum("app.HunterDef.PARRY_STATE", "RECOIL")
local HYPER_ARMOR = core.enum("app.HunterDef.STATUS_FLAG", "HYPER_ARMOR")
local NO_DAMAGE = core.enum("app.HunterDef.STATUS_FLAG", "NO_DAMAGE")
local GUARD = core.enum("app.HunterDef.STATUS_FLAG", "GUARD")
local TECHNICAL_GUARD = core.enum("app.HunterDef.STATUS_FLAG", "TECHNICAL_GUARD")
local GUARD_POINT = core.enum("app.HunterDef.STATUS_FLAG", "GUARD_POINT")
local STAMINA_STOP = core.enum("app.HunterDef.STATUS_FLAG", "STAMINA_STOP_AUTO_RECOVER")
local DISABLE_AIM_TURN = core.enum("app.HunterDef.CONTINUE_FLAG", "DISABLE_AIM_TURN")
local NO_ROOT_TURN = core.enum("app.CharacterDef.CONTINUE_FLAG", "MOTION_ROOT_ROTATION_OFF")
local NO_FALL = core.enum("app.HunterDef.CONTINUE_FLAG", "DISABLE_STAND_FALL")

-- commands the slinger judge reads, named by their default pad buttons
local SLINGER_SHOT = core.enum("app.PlayerCommand.TYPE", "SLINGER_SHOOT")
local CATCH_SHOT = core.enum("app.PlayerCommand.TYPE", "CATCH_SLINGER_SHOOT")
local HELD_R1 = core.enum("app.PlayerCommand.TYPE", "KEEP_ATTACK_SP_B")
local HELD_R2 = core.enum("app.PlayerCommand.TYPE", "KEEP_ATTACK_SP")
local HELD_TRIANGLE = core.enum("app.PlayerCommand.TYPE", "KEEP_ATTACK_00")
local HELD_CIRCLE = core.enum("app.PlayerCommand.TYPE", "KEEP_ATTACK_01")
local AIMED_R1 = core.enum("app.PlayerCommand.TYPE", "AIM_SP_B")

-- guide ids of the Focus Strike from the draw, and its keys in the beta: R2, R1, the draw button and a fourth, Circle
local GUIDE_STRIKE = core.enum("app.ActionGuideID.WP00_Fixed", "WP00_PENETRATE_SLASH")
local GUIDE_STRIKE_AIR = core.enum("app.ActionGuideID.WP00_Fixed", "WP00_PENETRATE_SLASH_AIR")

local STRIKE_PAD = {
    core.enum("app.PlayerKey.PAD", "ATTACK_SP"),
    core.enum("app.PlayerKey.PAD", "ATTACK_SP_B"),
    core.enum("app.PlayerKey.PAD", "WEAPON_ON"),
}

local STRIKE_MKB = {
    core.enum("app.PlayerKey.MKB", "ATTACK_SP"),
    core.enum("app.PlayerKey.MKB", "ATTACK_SP_B"),
    core.enum("app.PlayerKey.MKB", "WEAPON_ON"),
}

local FOURTH_PAD = core.enum("app.PlayerKey.PAD", "ATTACK_01")
local FOURTH_MKB = core.enum("app.PlayerKey.MKB", "ATTACK_01")
local ELEMENTS = 0x20 -- first element of a managed array

local DRAWN_FOCUS_STRIKE = core.enum("app.WeaponDef.CONTINUE_FLAG", "WP00_IS_WPON_PENETRATE_SLASH")
local THIRD_LEVEL_TACKLE = core.enum("app.EffectID_Common.ID", "PL_WP00_JUST_TACKLE_CHARGE_3")
local OFFSET_AWARD = core.enum("app.QuestDef.AwardID", "AWARD_25")
local KEEP_DRAW_SKILL = core.enum("app.HunterDef.ACTION_ATTR", "KEEP_SKILL_WP_ON")
local NO_START_TURN = core.enum("app.HunterDef.ACTION_START_TURN_TYPE", "NONE")
local NO_MOTION = 0xFFFFFFFF
local TREES = 21                     -- bank of the charge loops, blend trees with no event tracks of their own
local PHASE_START, PHASE_LOOP = 0, 1 -- PHASE of cChargeBase, cGuard and cGuardReaction_Block
local TURN_NONE = 0                  -- cGuard.TURN_STATE
local LEVEL_FILTER = 3               -- Wp00_MotSeqFilter.ChargeLv3, its effect filter is on page 1
local BOOSTED = kit.BOOSTED
local PARRY_MOVE, BOOST2_PARRY = 7, 8 -- charge types only the beta has
local NO_HIT_STOP = -361180672       -- PlayerDef.HIT_STOP_TYPE_Fixed.INVALID
local LEAP_SIDE = 60                 -- degrees off the facing from which the second slash turns (calcDir2FSB)
-- turn: seconds to turn to the second slash's direction, push: metres per second, push_angle: degrees off forward
local LEAP = data.leap
local LEAP_SECOND = 111              -- the second slash starts at this frame after a turn motion
local START_TURN = 0.2               -- seconds to turn to the stick when a move starts
local WALK_STAMINA = data.walk_stamina -- per second
local SPIN_ADD = { 93, 96 }          -- a press between these frames restarts the Spinslam at the first one
local RUMBLE = sdk.find_type_definition("app.Wp00PadVibaration") -- the typo is the game's

local function id(motion)
    return data.bank << 12 | motion
end

-- Moves the beta adds. `refuse`: carrier follow-ups the move lacks. `hold`: Boost keep priority. `armor`: damage rate
-- of kit.armor. `beta`: the beta's action, for the moves its Boost gestures play over (data.gesture_rules). `plain`: no
-- charge skills (Dark Blade and the like). `walk`: motion to walk out with, if not the carrier's. `boost`: a Boost
-- Action (cBoostBase), no charge lean, ends the draw skill. `gimmick`: ends the weapon's charge gimmick, which the
-- carrier keeps (endWpGimmickType0304_onActionEnter, beta 0x5d1ac80, skips only the charge classes and cBoostAction2).
local MOVES = {
    -- Boosted Leaping Slash (cBoostAction). `other`: it can follow its carrier, an action cannot restart itself.
    leap = { beta = "cBoostAction", carrier = "cParrySlashForward", other = "cParrySlash", motion = 40,
        usage = "ACTION", boost = true, plain = true, walk = 341, gimmick = true,
        guide = "WP00_EXP_BOOST_ACTION",
        refuse = kit.set("cCharge", "cSideSlash", "cParrySlashHitS", "cParrySlashHitM", "cParrySlashHitL") },
    -- boosted Offset Rising Slash (cBoostAction2)
    offset = { carrier = "cParrySlash", motion = 50, hold = 300, armor = true, boost = true,
        guide = "WP00_EXP_BOOST_ACTION2",
        met = "WP00_EXP_BOOST_ACTION2_MIDDlE_SUCCESS",
        refuse = kit.set("cParrySlashHitS", "cParrySlashHitM", "cAttackToWalk") },
    -- Offset Return Stroke (cBoostAction2ParryCharge, cBoostAction2ParryAttack)
    stroke_charge = { carrier = "cParryCharge", hold = 300, guide = "WP00_EXP_BOOST_ACTION2_PARRY_CHARGE",
        fields = { _ChargeStartMotion = id(54), _ChargeMotion = id(55), _JustChargeMotion = id(57),
            _IsTurnJustMotUpper = false, _AimTurnMotionL = NO_MOTION, _AimTurnMotionR = NO_MOTION,
            _AimSuddenTurnMotionL = NO_MOTION, _AimSuddenTurnMotionR = NO_MOTION } },
    stroke = { beta = "cBoostAction2ParryAttack", carrier = "cParrySlash", motion = 56, hold = 300, armor = true,
        guide = "WP00_EXP_BOOST_ACTION2_PARRY_ATTACK",
        met = "WP00_EXP_BOOST_ACTION2_PARRY_ATTACK_MIDDLE_SUCCESS",
        refuse = kit.set("cCharge", "cSideSlash", "cParrySlashHitS", "cParrySlashHitM", "cAttackToWalk") },
    -- Follow-up Spinslam Slash (cBoostAction2Success)
    spin = { carrier = "cParrySlash", motion = 53, hold = 400, armor = true, boost = true, plain = true, walk = 341,
        gimmick = true, guide = "WP00_EXP_BOOST_ACTION2_SUCCESS",
        refuse = kit.set("cCharge", "cSideSlash", "cParrySlashHitS", "cParrySlashHitM", "cParrySlashHitL") },
    -- walking Offset Rising Slash charge from a draw (cIdleToMoveParryCharge, cMoveParryChargeStop, cMoveParrySlash)
    walk_charge = { carrier = "cParryCharge", hold = 300,
        fields = { _ChargeStartMotion = id(3), _JustChargeMotion = NO_MOTION } },
    walk_slash = { beta = "cMoveParrySlash", carrier = "cParrySlash", motion = 2, hold = 300, armor = true,
        refuse = kit.set("cAttackToWalk") },
    -- the next charge right after a slash that hit (cHitStopVSlashToStrongCharge, cHitStopStrongVSlashToSpilitCharge)
    hit_strong = { carrier = "cStrongCharge", hold = 200, gimmick = true, fields = { _ChargeStartMotion = id(20) } },
    hit_true = { carrier = "cSpiritCharge", gimmick = true, fields = { _ChargeStartMotion = id(21) } },
    -- True Charged Slash: Destruction (cSpiritVerticalSlashLv4)
    destruction = { beta = "cSpiritVerticalSlashLv4", carrier = "cSpiritVerticalSlash2", motion = 75, hold = 500,
        armor = true,
        guide = "WP00_EXP_SPIRIT_VERTICAL_SLASH_LV4" },
    -- Leaping Wide Slash after a full offset (cSpiritSideSlashParryHitL), then its dash (cSpiritSideSlashCloseMove)
    side_hit = { carrier = "cParrySlashHitL", hold = 300, guide = "INVALID",
        tail = { class = "cCloseMove", name = "side_dash" } },
    side_dash = {},
}

-- cSpiritCharge while boosted: its own loop, no level motion, no turning toward the aim
local TRUE_CHARGE = { _ChargeMotion = id(76), _JustChargeMotion = NO_MOTION, _AimTurnMotionL = NO_MOTION,
    _AimTurnMotionR = NO_MOTION, _AimSuddenTurnMotionL = NO_MOTION, _AimSuddenTurnMotionR = NO_MOTION }
-- lead-ins from a full offset into the dash motion 20/482, the slinger shot at the target is on them
local DASH_LINKS = kit.set(13, 17, 87)

-- the base game's cChargeBase classes, all with the Boost Trigger
local CHARGES = kit.set("cCharge", "cStrongCharge", "cSpiritCharge", "cIdleToParryCharge", "cParryCharge",
    "cWpSlidingOn")

-- Boost keep priority of the base game's own actions (setBoostOnKeep)
local HOLD = {
    cCharge = 0, cStrongCharge = 200, cStrongVerticalSlash = 200, cStrongSideSlash = 200, cSpiritCharge = 500,
    cSpiritVerticalSlash = 500, cSpiritVerticalSlash2 = 500, cIdleToParryCharge = 300, cParryCharge = 300,
    cParrySlashHitS = 300, cParrySlashHitM = 300, cParrySlashHitL = 300, cCloseMove = 300, cCloseSlash = 300,
    cCloseSlash2 = 300, cGuardReaction_Small = 0, cGuardReaction_Middle = 0, cGuardReaction_Large = 0,
    cGuardReaction_Tech = 0, cGuardReaction_TechMiddle = 0, cGuardReaction_Block = 0, cBlockFinish = 0, cBlockEnd = 0,
    cPenetrateSlashHit = 0, cPenetrateSlashHitR = 0, cPenetrateSlashHitWeak = 0, cPenetrateSlashHitWeakR = 0,
}

-- base game attacks that get the damage rate of kit.armor in the beta
local ARMORED = kit.set("cParrySlash", "cParrySlashForward", "cSpiritSideSlash")

-- the beta's actions with attribute 86, which loop the bracer's guard glow with Boost on (updateBoostGauntletEffect,
-- beta 0x2910d4)
local GUARD_GLOW = kit.set("cGuard", "cGuardReaction_Small", "cGuardReaction_Middle", "cGuardReaction_Large",
    "cGuardReaction_Tech", "cGuardReaction_TechMiddle", "cGuardReaction_Laser", "cGuardReaction_Block",
    "cGuardReaction_PowerGuard", "cGuardLaserMoveF", "cGuardLaserMoveL", "cGuardLaserMoveR")

local PERFECT_GUARD = kit.set("cGuardReaction_Tech", "cGuardReaction_TechMiddle")
local LASER_GUARD = kit.set("cGuardReaction_Laser", "cGuardLaserMoveL", "cGuardLaserMoveR", "cGuardLaserMoveF")

-- moves of the base game whose weapon parts open in the beta (_EnableUCSkill)
local OPENING = kit.set("cIdleToParryCharge", "cParryCharge")

-- The beta's Offset Rising Slashes open them too, without the skill's shell (_NoCreateUCSkillShell, cParrySlash ctor
-- 0x836956c). The base game would create it, so the flag is raised by hand.
local UC_SLASH = kit.set("cParrySlash", "cParrySlashForward")
local UC_MOVES = kit.set("stroke", "walk_slash", "offset") -- the boosted one sets it in doEnter (beta 0x60fedd8)
local UC_SKILL = core.enum("app.WeaponDef.CONTINUE_FLAG", "WP00_UCSKILL")

-- common actions a requested move may still start from
local STILL = kit.set("cIdle", "cIdleTurn", "cMove", "cMoveStop", "cMoveTurn", "cGuard", "cGuardReaction_Tech",
    "cGuardReaction_TechMiddle", "cGuardReaction_Block", "cWpOn", "cWpMoveOn", "cWpSpOn", "cWpMoveSpOn", "cAimIdle",
    "cAimWalk", "cAimWalkStop", "cBlockFinish")

-- the standing hunter's Boost gestures: full body motion, { frame, trigger } of its sound
local STANDING = {
    boost_on = { motion = 30, sound = data.gesture_sounds[30] },
    boost_failed = { motion = 34, sound = data.gesture_sounds[34] },
}

-- Common actions with the beta's row that cuts them into the standing Boost on gesture (WpCommon_Pack 0x618c90), and
-- the weapon's own actions without it
local CUT_BY_BOOST = kit.set("cDodge", "cDodgeFront", "cDodgeBack", "cDodgeLeft", "cDodgeRight", "cRecoil",
    "cGuardReaction_Block", "cBlockFinish", "cBlockEnd", "cBattleRideFinishAttack", "cStealthAttack",
    "cStealthJumpAttack", "cPorterRideDismountAttackLand")

local NOT_CUT = kit.set("cIdleToCharge", "cCharge", "cStrongCharge", "cSpiritCharge", "cChargeFly", "cVerticalFly",
    "cSpiritVerticalSlash", "cIdleToParryCharge", "cParryCharge", "cCloseSlash", "cWallDashAttack", "cSlidingSlash",
    "cSlidingSlash2", "cAttackToWalk", "cAttackToWalkLater", "cGuardLaserMoveL", "cGuardLaserMoveR",
    "cGuardLaserMoveF", "cAimEnd")

local classes = {} -- class name by category * 1000 + index

for class, key in pairs(data.actions) do
    classes[key[1] * 1000 + key[2]] = class
end

-- wp00.class: the hunter's action, as of the last weapon update. wp00.move: the beta move on it, if any.
-- charge: the state the base game's charge lacks.
--   lv4: fourth level reached, quick: which of data.charge.rates applies, kind: a charge type only the beta has,
--   wait: motion and frame the charge starts at, full: boosted True Charge, over: ended by time,
--   released, fresh: see true_charge, fly: timer and level of a jump out of a slide
local charge = {}

local function met(state)
    return state == PARRY_HIT or state == PARRY_RECOIL
end

local function tracks(p)
    local entry

    if p.bank == data.bank then
        entry = data.motions[p.motion_id]
    elseif p.bank == data.main_bank then
        entry = data.base_windows[p.motion_id]
    end

    -- the weapon's windows the beta adds to the hunter's common motions (the Boost Action at the top of a wall run)
    local common = not entry and data.common_cancel and data.common_cancel[p.bank]
    return entry, entry and entry.cancel or common and common[p.motion_id], entry and entry.flags
end

local parts = kit.new(wp00, data, {
    tracks = tracks,
    action = "leap",
    upper = { boost_on = 31, boost_off = 33, boost_failed = 35 },
    sounds = { boost_on = STANDING.boost_on.sound, boost_failed = STANDING.boost_failed.sound },
    -- the slide's trigger ignores the Boost on keys (_IsCheckBoostOnCommand, acBoostPassiveTrigger 0x8fcde0)
    trigger = function(p) return wp00.class ~= "cWpSlidingOn" and wp00.pull(p, true, true) end,
    -- cChargeBase.doUpdate 0xcfd6a8, until the action ends
    after_trigger = function() return charge.quick == "trigger" end,
    recovery = function(p) -- attacks and dodges have a window for it, with the motion's own follow-ups
        local _, cancel = tracks(p)
        local busy = wp00.pending or (wp00.host and (not wp00.host.entered or wp00.host.standing))
        local own = p.category == 2 and (wp00.host ~= nil or not NOT_CUT[wp00.class])
        return p.drawn and not busy and (own or CUT_BY_BOOST[wp00.class] == true)
            and wp00.parts.open(p, cancel, "BoostOn")
    end,
    hosted = function() return wp00.host.entered == true end,
})

wp00.parts = parts

-- Expected types of the actions whose fields the script changes, in case a game update renumbers the actions.
local TYPES = {
    cStrongCharge = "app.Wp00Action.cChargeBase",
    cSpiritCharge = "app.Wp00Action.cChargeBase",
    cParryCharge = "app.Wp00Action.cChargeBase",
    cParrySlash = "app.Wp00Action.cChargeAttackBase",
    cParrySlashForward = "app.Wp00Action.cChargeAttackBase",
    cSpiritVerticalSlash2 = "app.Wp00Action.cChargeAttackBase",
    cParrySlashHitL = "app.WpCommonActions.cParryHitBase",
    cCloseMove = "app.WpCommonActions.cParryCloseMove",
    cTackle = "app.Wp00Action.cTackle",
    cTackle2 = "app.Wp00Action.cTackle",
    cGuard = "app.WpCommonActions.cGuard",
    cGuardEnd = "app.PlayerCommonAction.cHunterActionSingleMotionBase",
    cGuardReaction_Block = "app.WpCommonActions.cGuardReaction_Block",
    cBlockFinish = "app.WpCommonActions.cBlockFinish",
}

local function action_of(p, class)
    local key = data.actions[class]
    local action = key and core.action(p.hunter, key[1], key[2])
    if not action or (TYPES[class] and not action:get_type_definition():is_a(TYPES[class])) then
        return nil
    end

    return action
end

local function action_arg(p)
    local context = WP.context and p.hunter:call(WP.context)
    return context and WP.action_arg and context:call(WP.action_arg) or nil
end

-- Fields the script has changed. The running move and the next one can hold the same field, so each field keeps the
-- game's own value, then one entry per move. The last entry is the one written.
local changed = {}

local function write(field, value)
    if type(field.name) == "number" then
        field.object:call(value and WP.on_attr or WP.off_attr, field.name)
    elseif field.name == "_RootSubActionId" then
        core.set_root_sub(field.object, value)
    elseif field.name then
        field.object:set_field(field.name, value)
    else
        field.object:call(WP.set_motion, value)
    end
end

-- Changes a field and records it in `notes`, restore(notes) undoes it. No name: the motion of a cSetMotionID. A number:
-- an action attribute.
local function claim(notes, object, name, value)
    local key = object:get_address() .. ":" .. (name or "")
    local field = changed[key]

    if not field then
        local own

        if type(name) == "number" then
            own = object:call(WP.has_attr, name) == true
        elseif name == "_RootSubActionId" then
            own = core.root_sub(object)
        elseif name then
            own = object:get_field(name)
        else
            own = object:call(WP.get_motion)
        end

        field = { key = key, object = object, name = name, values = { { value = own } } }
        changed[key] = field
    end

    field.values[#field.values + 1] = { owner = notes, value = value }
    notes[#notes + 1] = field
    write(field, value)
end

local function change(notes, object, fields)
    for name, value in pairs(fields) do
        claim(notes, object, name, value)
    end
end

local function no_start_turn(notes, action)
    local turn = action:get_field("_StartTurnInfo")
    if turn and turn:get_type_definition():is_a("app.cHunterActionTurnInfo") then
        change(notes, turn, { _StartTurnType = NO_START_TURN })
    end
end

-- The carrier's own start turn type again. The next action reads it as the previous one's (base game 0x87471a0).
local function own_start_turn(notes, action)
    local turn = action:get_field("_StartTurnInfo")
    local field = turn and changed[turn:get_address() .. ":_StartTurnType"]
    if field then
        claim(notes, turn, "_StartTurnType", field.values[1].value)
    end
end

local function change_motion(notes, action, motion)
    local holder = action:get_field("_SetMotionID")
    if not holder or not WP.get_motion or not WP.set_motion then
        return false
    end

    claim(notes, holder, nil, motion)
    return true
end

-- The motion cAttackToWalk plays belongs to the action it follows.
local NEXT_MOVE = "app.PlayerCommonActionComponent.acNextMoveSetting"

local function walk_out_with(notes, action, motion)
    local array = action:get_field("_ActionComponentArray")
    local list = array and WP.components and array:call(WP.components)

    for i = 0, list and list:get_size() - 1 or -1 do
        local component = list:get_element(i)
        local setting = component and component:get_type_definition():is_a(NEXT_MOVE)
            and component:get_field("<Setting>k__BackingField")

        if setting then
            claim(notes, setting, "StartMotionFront", data.main_bank << 12 | motion)
        end
    end
end

local function restore(notes)
    for i = #notes, 1, -1 do
        local field = notes[i]
        local values, last = field.values, false
        notes[i] = nil

        for at = #values, 2, -1 do
            if values[at].owner == notes then
                last = last or at == #values
                table.remove(values, at)
            end
        end

        if last then
            pcall(write, field, values[#values].value)
        end

        if #values == 1 then
            changed[field.key] = nil
        end
    end
end

-- Undoes what the current move and the one before it changed.
local function drop_host()
    local host = wp00.host
    wp00.host = nil

    while host do
        restore(host.notes)
        host = host.before
    end
end

local function show_standing(p, host)
    kit.set_motion(p, id(STANDING[host.name].motion))
    host.shown, host.class = true, wp00.class
end

-- The rows below the script's in the beta's tables (tools/out/btdec), by move or action. Where none is listed, the
-- evasions, the guard and the sheathes come first.
local EVADES = "dodge sheathe slinger whetstone aim walk"

local BELOW = {
    offset = "fall guard " .. EVADES, cVerticalFlyLand = "fall guard " .. EVADES,
    cWallDashAttackLand = "fall guard " .. EVADES, cSlidingSlash2Land = "fall guard " .. EVADES,
    cGuardReaction_Tech = "fall guard dodge walk", cGuardReaction_TechMiddle = "fall guard dodge walk",
    cWpOn = "sheathe slinger walk", cWpMoveOn = "walk", cSpiritCharge = "walk",
}

-- The same for the Boost on gesture: an action the game starts in the same frame ends the one of a standing hunter.
local BELOW_GESTURE = {
    cIdle = "walk", cIdleTurn = "walk", cWpOff = "fall walk", cWpDodgeOff = "fall walk",
    cDodge = "guard attack " .. EVADES, cDodgeFront = "guard attack " .. EVADES, cDodgeBack = "guard attack " .. EVADES,
    cDodgeLeft = "guard attack " .. EVADES, cDodgeRight = "guard attack " .. EVADES,
}

-- The Boost gestures of a standing hunter run on the idle action. While moving they are on sub layers, see kit.lua.
local function stand(p, name)
    local below = BELOW_GESTURE[wp00.class] or "attack " .. EVADES
    local cut = not parts.on_action(p, "cIdle", "cIdleTurn")

    if not parts.on_action(p, "cIdle", "cIdleTurn") then
        local idle = data.actions.cIdle
        if not core.request_action(p.hunter, idle[1], idle[2]) then
            return false
        end
    end

    drop_host()
    wp00.host = { name = name, standing = true, cut = cut, notes = {}, wait = 0, lost = 0, actions = kit.actions }
    parts.claim(below)

    if parts.on_action(p, "cIdle", "cIdleTurn") then
        show_standing(p, wp00.host)
    end

    return true
end

-- The carrier takes the root sub action and influence of the beta's action (data.sub_roots). `name`: the move, nil for
-- the carrier's own. `again`: the beta starts a new action on the running carrier, whose start asks for the root at once
-- (HunterCharacter.doBaseActionEnter, beta 0x85d7e0).
function wp00.sub_rules(p, host, name, again)
    local action = action_of(p, host.class)
    local sub = name and (data.sub_roots or {})[name]
    if not action or (name and not sub) then
        return
    end

    local function take(field, now)
        local record = changed[action:get_address() .. ":" .. field]
        local want = sub and sub[field]

        if not sub and record then
            want = record.values[1].value
        end

        if now ~= nil and want ~= nil and now ~= want then
            claim(host.notes, action, field, want)
        end
    end

    take("_SubMotionInfluence", action:get_field("_SubMotionInfluence"))
    take("_RootSubActionId", core.root_sub(action))

    if again and (not sub or sub.resets) then
        core.request_root(p.hunter, action)
    end
end

-- Starts a move. The carrier's motion and fields are set before the request, so the game starts it with them.
function wp00.start(p, name)
    if STANDING[name] then
        return stand(p, name)
    end

    local move = MOVES[name]
    if move.usage and not boost.available(move.usage) then
        return false
    end

    local class = wp00.class == move.carrier and move.other or move.carrier
    local key, action = data.actions[class], action_of(p, class)
    if not action then
        return false
    end

    local old = wp00.host
    if old and not old.entered then -- an earlier start whose action never began
        parts.turn_on(old)
        restore(old.notes)
        old = old.before
    end

    local host = { name = name, move = move, class = class, key = key, notes = {}, wait = 0, before = old,
        actions = kit.actions }

    if move.motion and not change_motion(host.notes, action, id(move.motion)) then
        return false
    end

    change(host.notes, action, move.fields or {})
    core.guard("sub action", wp00.sub_rules, p, host, name)

    no_start_turn(host.notes, action)

    if move.boost and WP.has_attr and WP.on_attr and WP.off_attr and KEEP_DRAW_SKILL then
        claim(host.notes, action, KEEP_DRAW_SKILL, false)
    end

    if move.walk then
        walk_out_with(host.notes, action, move.walk)
    end

    if move.plain then
        change(host.notes, action, { _EnableDarkBladeSkill = false, _EnableUCSkill = false })
    end

    if name == "hit_true" and boost.active then
        change(host.notes, action, TRUE_CHARGE)
        change(host.notes, action, { _ChargeStartMotion = id(85) })
    elseif name == "side_hit" then
        local dash = action_of(p, "cCloseMove")
        local stop = action:get_field("_HitStopType")
        if dash and stop then
            change(host.notes, dash, data.side_dash)
            no_start_turn(host.notes, dash)
            change(host.notes, stop, { _Value = NO_HIT_STOP })
        end
    end

    if not core.request_action(p.hunter, key[1], key[2]) then
        restore(host.notes)
        return false
    end

    host.below = BELOW[wp00.move] or move.usage and parts.below_boost(p) or BELOW[wp00.class] or ""
    wp00.host, wp00.pending = host, nil
    parts.claim(host.below)
    return true
end

-- Requests a move of this file or one of the weapon's own actions. The game's table reads the same buttons, so other
-- requests are refused until it starts. `below`: the rows that come after it, if not those of BELOW.
local function go(p, target, below)
    if MOVES[target] then
        return wp00.start(p, target)
    end

    local key = data.actions[target]
    if not key or not core.request_action(p.hunter, key[1], key[2]) then
        return false
    end

    if target == "cSpiritSideSlash" and WP.parry_continue then
        p.handling:call(WP.parry_continue, false) -- its own offset counts, not the one before it
    end

    wp00.pending = { class = target, key = key, wait = 0, actions = kit.actions,
        below = below or BELOW[wp00.move or wp00.class] or "" }
    parts.claim(wp00.pending.below)
    return true
end

local function keep_asking(p)
    local wish = wp00.pending or (wp00.host and not wp00.host.entered and not wp00.host.standing and wp00.host) or nil
    if not wish then
        return
    end

    wish.wait = wish.wait + 1

    if wish == wp00.pending and wp00.class == wish.class then
        wp00.pending = nil
    elseif wish.actions == kit.actions and wish.wait <= 6 then -- not after an action the table put before it
        core.request_action(p.hunter, wish.key[1], wish.key[2])
        parts.claim(wish.below)
    elseif wish == wp00.pending then
        wp00.pending = nil
    else
        restore(wish.notes)
        wp00.host = wish.before
    end
end

-- Charge: the fourth level and the faster charges, which the base game's update lacks. Its timer gets the missing time
-- here and its time limit is lifted. From the fourth level on this replaces it, or it shows the third level's glow.
local optional

local function set_optional(wp, setter, value)
    optional = optional or ValueType.new(OPTIONAL)
    optional:set_field("_HasValue", value ~= nil)
    optional:set_field("_Value", value or 0.0)
    wp:call(setter, optional)
end

local function set_limit(wp, seconds)
    set_optional(wp, WP.set_overheat, seconds)
end

local function charge_before(p, wp)
    if wp00.fake then -- see tackle()
        wp:set_field("_ChargeLevel", 0)
    end

    charge.own = nil
    charge.asked = wp:get_field("_ChargeRequestType")

    if charge.asked == REQUEST_NONE then
        return
    end

    -- the charge out of a landed slash starts late in its motion
    if charge.wait then
        local bank, motion = p.layer:call(API.layer_bank), p.layer:call(API.layer_motion)
        local here = bank == data.bank and motion == charge.wait.motion
        if not (bank == TREES or (here and p.layer:call(API.layer_frame) >= charge.wait.frame)) then
            wp:set_field("_ChargeRequestType", REQUEST_NONE)
            charge.asked = REQUEST_NONE
            return
        end

        charge.wait = nil
    end

    if charge.asked ~= REQUEST_BASIC then
        if charge.lv4 then
            wp:set_field("_ChargeRequestType", REQUEST_NONE)
        end

        return
    end

    -- the base game's cChargeFly.doUpdate puts the slide's type and level back every frame (0x92f66a4)
    if charge.fly then
        wp:set_field("_ChargeTimer", charge.fly.timer)
        wp:set_field("_ChargeType", charge.fly.kind)

        if charge.fly.level then
            wp:set_field("_ChargeLevel", charge.fly.level)
            wp:set_field("_EffectChargeLevel", charge.fly.effect)
        end
    end

    local kind = charge.kind or wp:get_field("_ChargeType")
    local fourth = boost.active and kind ~= BT_RIDE
    if not fourth and not charge.quick and not charge.kind then
        return
    end

    local rule, quick = data.charge.types[kind], charge.quick and data.charge.rates[charge.quick] or 1
    local rate, step = wp:call(WP.charge_rate), wp:call(WP.seconds)
    local set = wp:call(WP.get_overheat)
    local timer = wp:get_field("_ChargeTimer")

    charge.own = { rule = rule, fourth = fourth, rate = rate / quick,
        limit = set and set:get_field("_HasValue") == true and set:get_field("_Value") or nil }

    if charge.lv4 and fourth then
        wp:set_field("_ChargeTimer", timer + step * rate / quick)
        wp:set_field("_ChargeRequestType", REQUEST_NONE)
    else
        wp:set_field("_ChargeTimer", timer + step * rate * (1 / quick - 1))
        set_limit(wp, 1.0e6)
    end
end

local function charge_after(wp)
    local own = charge.own
    if not own then
        if charge.fly then
            charge.fly.timer, charge.fly.level = wp:get_field("_ChargeTimer"), wp:get_field("_ChargeLevel")
            charge.fly.effect = wp:get_field("_EffectChargeLevel")
        end

        return
    end

    set_limit(wp, own.limit)
    local timer, rule = wp:get_field("_ChargeTimer"), own.rule
    local over = own.limit or (own.fourth and rule.overheat_lv4) or rule.overheat

    if over > 0 and timer >= own.rate * over then -- real seconds, whatever the charge speed
        local level = own.fourth and 4 or (own.limit and 3) or rule.overheat_level
        charge.lv4, charge.over = level == 4, true
        wp:set_field("_ChargeLevel", math.min(level, 3))
        wp:set_field("_IsOverheat", true)
    elseif own.fourth and timer >= rule.time[4] then
        if not charge.lv4 and RUMBLE then
            core.guard("charge vibration", function() core.vibrate(RUMBLE:get_field("Wp00_Charge"):get_data(nil)) end)
        end

        charge.lv4 = true
    else
        charge.lv4 = false
    end

    if charge.fly then
        charge.fly.timer, charge.fly.level = timer, wp:get_field("_ChargeLevel")
        charge.fly.effect = wp:get_field("_EffectChargeLevel")
    end
end

-- The fourth level's glow on the hunter, for as long as something charges.
local function glow(p)
    local on = charge.lv4 == true and charge.asked ~= nil and charge.asked ~= REQUEST_NONE and not p.mute_body
    if on and not (wp00.glow and wp00.glow.player) then
        local e, object = data.charge_effect, p.hunter:call(API.character_object)
        local started = wp00.glow ~= nil -- a loop that ended early, its sound has played

        wp00.glow = fx.play { path = e.path, parent = object:call(API.object_transform), joint = e.joint,
            offset = e.offset, rotate = e.rotate, scale = e.scale }

        local kind = math.min(charge.kind and 5 or p.handling:get_field("_ChargeType"), 6)
        if not started and e.sounds[kind] then
            sound.trigger(p.hunter, e.sounds[kind])
        end
    elseif not on and wp00.glow then
        fx.stop(wp00.glow)
        wp00.glow = nil
    end
end

-- Uses the camera setting of another action. The game reads it every frame from the current action's info.
local function use_camera(p, class)
    local info = WP.action_info and p.hunter:call(WP.action_info)
    local action = action_of(p, class)

    if info and action and WP.set_camera and WP.camera_of then
        info:call(WP.set_camera, action:call(WP.camera_of))
    end
end

-- Sets up cSpiritCharge the way the beta starts it with Boost on. `motion` plays before the loop.
local function full_charge(p, motion, fresh)
    local action = action_of(p, "cSpiritCharge")
    if not action then
        return
    end

    wp00.tuned = wp00.tuned or {}
    change(wp00.tuned, action, TRUE_CHARGE)
    action:set_field("_Phase", PHASE_START)
    action:set_field("_NeedLoopMotion", false)
    kit.set_motion(p, id(motion))
    charge.full, charge.fresh, charge.released = true, fresh, false

    if not fresh then -- a level up motion on the upper body ends
        core.guard("sub action", core.reset_sub, p.hunter, action)
    end
end

-- The boosted True Charge. Its fields go in at doEnter: the action's first update runs in the frame it starts, and any
-- later the normal loop has played and the lead-in to 520/78 is lost.
local function charge_enter(p, entering)
    local host = wp00.host
    if not boost.active or (host and host.name == "hit_true" and not host.entered) then
        return
    end

    local action = action_of(p, "cSpiritCharge")
    if not action or action:get_address() ~= entering:get_address() then
        return
    end

    restore(wp00.tuned or {})
    wp00.tuned, wp00.armed = {}, true
    change(wp00.tuned, action, TRUE_CHARGE)
    change(wp00.tuned, action, { _ChargeStartMotion = id(78) })
end

-- The carrier of a Boost Action would turn by the charge's lean.
local function slash_enter(p, entering)
    local host = wp00.host
    if not host or host.entered or host.standing or not host.move.boost or not WP.set_lean then
        return
    end

    local action = action_of(p, host.class)
    if action and action:get_address() == entering:get_address() then
        set_optional(p.handling, WP.set_lean, nil)
    end
end

-- The offset quest award counts once per move. The base game counts it every frame of a move with no reaction to a
-- partial offset.
local function count_offset(wp)
    if not wp00.offset_new or wp00.awarded or wp:call(WP.parry_state) < PARRY_HIT then
        return
    end

    wp00.awarded = true
    local manager = sdk.get_managed_singleton("app.MissionManager")
    local director = manager and WP.quest and manager:call(WP.quest)

    if director and WP.award and OFFSET_AWARD then
        director:call(WP.award, OFFSET_AWARD, 1)
    end
end

-- The hunter turns to the stick at the start of some moves. `now`: the move starts inside the carrier's action, whose
-- own start direction is older.
local function turn_to_stick(p, action, now)
    local arg, on, way = action_arg(p), WP.start_on, WP.start_dir

    if now then
        on, way = WP.input_on, WP.input_dir
    end

    if arg and on and way and WP.turn_to and arg:call(on) == true then
        action:call(WP.turn_to, arg:call(way), START_TURN, 0, 8) -- SET_TYPE OVERWRITE, EaseType OutCubic
    end
end

-- Runs in the frame an action starts, after the game has set it up.
local function entered(p, wp, class)
    local from, left, host = wp00.class, wp00.move, wp00.host
    local walk = left == "walk_charge" and host and (host.before or host) or nil
    wp00.class, wp00.from, wp00.move, wp00.left = class, from, nil, left
    wp00.from_lead_in = left == "hit_strong" and host ~= nil and not host.through
    wp00.mashed, wp00.draw_frames = 0, 0
    wp00.entry_boost = boost.active
    wp00.awarded, wp00.offset_new = false, wp:call(WP.parry_state) < PARRY_HIT -- else it is the last move's offset
    wp00.no_jump = false

    if charge.fly and charge.fly.level then
        wp:set_field("_ChargeLevel", charge.fly.level) -- the game carried over the slide's level
    end

    local lv4 = charge.lv4 == true and wp:get_field("_ChargeLevel") == 3
    local switched, walked, marked = wp00.switched, wp00.walked, wp00.marked
    wp00.marked = nil
    charge = { lv4 = lv4, asked = REQUEST_NONE }
    wp00.switched, wp00.walked = false, class == "cAttackToWalk" and left == "leap"

    local armed = wp00.armed and class == "cSpiritCharge"
    wp00.armed = nil

    if wp00.tuned and not armed then
        restore(wp00.tuned)
        wp00.tuned = nil
    end

    restore(wp00.linked or {})
    restore(wp00.finish_notes or {})
    wp00.linked, wp00.finish_notes = nil, nil

    if wp00.guard_notes and class ~= "cGuardEnd" and class ~= "cGuard" then
        restore(wp00.guard_notes)
        wp00.guard_notes = nil
    end

    if class ~= "cGuard" then
        wp00.guard_kept = nil -- the guard after cBoostGuardEnd is a plain cGuard, which keeps nothing
    end

    if host and not host.entered and host.class == class then
        host.entered, wp00.move = true, host.name

        if host.before then
            restore(host.before.notes)
            host.before = nil
        end
    elseif host and host.entered then
        local tail = host.move.tail
        if tail and tail.class == class then
            host.name, host.class, host.move = tail.name, class, MOVES[tail.name]
            wp00.move = tail.name
        else
            restore(host.notes)
            wp00.host = nil
        end
    elseif host and host.before then
        restore(host.before.notes)
        host.before = nil
    end

    -- knocked down or the like: give up on what was requested
    local key = type(class) == "string" and data.actions[class]
    if not (key and key[1] == 2) and not STILL[class] then
        if wp00.host and not wp00.host.entered and not wp00.host.standing then
            restore(wp00.host.notes)
            wp00.host = nil
        end

        wp00.pending = wp00.pending and wp00.pending.class == class and wp00.pending or nil
    end

    local name = wp00.move
    local action = action_of(p, class)

    if name and MOVES[name] and MOVES[name].gimmick and WP.gimmick_end then
        wp:call(WP.gimmick_end)
    end

    if class == "cChargeFly" and from == "cWpSlidingOn" then
        -- the base game holds a jump out of a slide at the slide's level, the beta goes on charging
        charge.fly = { timer = wp:get_field("_ChargeTimer"), kind = core.enum("app.Wp00Def.CHARGE_TYPE", "FLY") }
    elseif class == "cBlockFinish" then
        -- the finisher asks for the usage once more when the Power Clash's update marked it, whatever Boost is now
        -- (cBlockFinish.doEnter, beta 0x5f738e7); with Boost on that only restarts the cooldown
        if marked then
            boost.request("GUARD_BLOCK_BOOST")
        end

        boost.add("GUARD_BLOCK")
    elseif class == "cWpSlidingOn" and WP.no_pickup then
        p.hunter:call(WP.no_pickup) -- the draw on a slope calls off a Seikret that is on its way (doEnter 0xcd17ea2)
    end

    if not action then
        return
    end

    -- the walking charge has attribute NEXT_DODGE_NO_JUMP (ctor 0x939095d), its stop does not
    if walk and not walk.stopped and action:get_type_definition():is_a("app.WpCommonActions.cDodge") then
        wp00.no_jump = true
    end

    if CHARGES[class] and (left == "leap" or walked) then
        charge.quick = "leap"
    end

    if name == "hit_strong" or name == "hit_true" then
        local motion = action:get_field("_ChargeStartMotion") & 0xFFF
        charge.quick = "hit"
        charge.wait = { motion = motion, frame = data.motions[motion].flags.ActionFlag1[1][1] }
        host.boosted = boost.active
        core.guard("charge camera", use_camera, p, "cVerticalSlash") -- the start motion has the camera of the slashes
    elseif armed then
        charge.full, charge.fresh, charge.released = true, true, false

        if switched then -- Boost came on during the previous action
            wp:set_field("_ChargeTimer", data.charge.types[2].time[4])
        end

        if from == "cTackle2" and wp00.perfect then
            charge.quick = "tackle"
        end
    elseif name == "stroke_charge" then
        charge.kind = BOOST2_PARRY

        if host.quick then
            charge.quick = "parry"
        end
    elseif name == "walk_charge" then
        charge.kind = PARRY_MOVE
        turn_to_stick(p, action)

        local skill = from == "cWpOn" and WP.skill and WP.draw_skill and p.hunter:call(WP.skill)
        if skill then
            skill:call(WP.draw_skill, true)
        end
    elseif name == "leap" or name == "spin" then
        if WP.parry_continue then
            wp:call(WP.parry_continue, false) -- the carrier passes the offset result on, these two do not
        end
    end

    if name == "leap" then -- cBoostAction.doEnter
        boost.request(MOVES.leap.usage)
        boost.events[#boost.events + 1] = { kind = "consume" }
        kit.boost_commands_off()
        boost.hold(0)
        turn_to_stick(p, action)
        wp:set_field("_ChargeLevel", 0)
        charge.lv4 = false
    elseif name == "offset" then -- cBoostAction2
        boost.request("ACTION_2")
        kit.boost_commands_off()
    elseif name == "destruction" then
        wp:set_field("_IsSpiritSlashEnhanced", false)
    end

    wp00.perfect = false
end

-- Motion sequence filters the beta adds, and the fourth level in place of the third.
local function filter_tracks(p)
    if boost.active then
        kit.filter(p, 13, 0) -- IsBoost
        kit.filter(p, 6, 1)  -- Vfx_Boost
    end

    kit.boost_filters(p)

    for page = 0, charge.lv4 and 1 or -1 do
        if kit.drop_filter(p, page, LEVEL_FILTER) then
            kit.filter(p, LEVEL_FILTER + 1, page)
        end
    end

    if wp00.fake then -- see tackle()
        wp00.fake = false

        if kit.drop_filter(p, 0, 1) then
            kit.filter(p, 0, 0)
        end
    end

    if wp00.move == "spin" and wp00.host and wp00.host.added then
        local step = math.max((charge.lv4 and 4 or p.handling:get_field("_ChargeLevel")) - 1, 0)
        kit.filter(p, 14 + step, 0) -- Boost2ParryAdd
        kit.filter(p, 15 + step, 1)
    elseif wp00.move == "destruction" and wp00.entry_boost then
        kit.filter(p, 5, 1) -- Vfx_SpiritSlashEnhanced, with Boost on at the start (doEnter 0x60ebfea)
    end
end

-- What the beta's actions raise on every frame.
-- With Boost on every guard is a perfect one (HunterCharacter.doLateUpdateEnd, beta 0x55a11f7). A status flag lives
-- through the frame after the one that raised it, so it is taken back when the guard is over.
local function perfect_guard(p)
    if not WP.has_status or not WP.on_status or not GUARD or not TECHNICAL_GUARD then
        return
    end

    local context = WP.context and p.hunter:call(WP.context)
    local status = context and WP.hunter_status and context:call(WP.hunter_status)
    local flags = status and WP.status_flags and status:call(WP.status_flags)

    -- The beta asks whether GUARD was raised in this frame (checkKeep 0x28e720): the bit in _KeepFlag of the flag's
    -- group, which the base game's flags have too. Array data starts at 0x20, a GROUP is 0x20 bytes.
    local read, raised = pcall(function()
        local slots, groups = flags:get_field("_GroupAccessTable"), flags:get_field("_Groups")
        local group, bit = slots:read_dword(0x20 + 8 * GUARD), slots:read_dword(0x24 + 8 * GUARD)
        local keep = sdk.to_managed_object(groups:read_qword(0x20 + 0x20 * group + 8))
        return (keep:get_field("_Value"):read_dword(0x20 + 4 * (bit >> 5)) >> (bit & 31)) & 1 == 1
    end)

    local guarding = raised == true

    if not read or raised == nil then
        guarding = p.hunter:call(WP.has_status, GUARD) == true
    end

    if guarding and boost.active and not (GUARD_POINT and p.hunter:call(WP.has_status, GUARD_POINT) == true) then
        p.hunter:call(WP.on_status, TECHNICAL_GUARD)
        wp00.perfected = true
    elseif wp00.perfected then
        wp00.perfected = false

        if flags and not guarding and WP.off_status then
            flags:call(WP.off_status, TECHNICAL_GUARD)
        end
    end
end

local function raise_flags(p, wp)
    local class, name = wp00.class, wp00.move

    local function status(flag)
        if WP.on_status and flag then
            p.hunter:call(WP.on_status, flag)
        end
    end

    if (name and MOVES[name].armor) or (not name and ARMORED[class]) then
        kit.armor(p)
    end

    if class == "cParrySlashHitL" then
        status(NO_DAMAGE)
        status(HYPER_ARMOR)
    elseif class == "cParrySlashHitM" or class == "cParrySlashHitS" then
        status(HYPER_ARMOR)
    elseif class == "cAttackToWalk" and PERFECT_GUARD[wp00.from] then
        local _, _, flags = tracks(p)

        if kit.in_window(flags, "ActionFlag1", p.frame) then
            status(GUARD)
        end
    elseif LASER_GUARD[class] then
        status(HYPER_ARMOR)
        kit.armor(p, data.charge.laser_rate)
    elseif class == "cPenetrateSlashFly" and wp00.from == "cWpFlyOn" and WP.on_weapon and DRAWN_FOCUS_STRIKE then
        p.hunter:call(WP.on_weapon, DRAWN_FOCUS_STRIKE) -- the button guide names the strike by it
    elseif UC_SLASH[class] and (not name or UC_MOVES[name]) and WP.on_weapon and UC_SKILL then
        p.hunter:call(WP.on_weapon, UC_SKILL)
    end

    if wp00.offset_new and met(wp:call(WP.parry_state)) then
        status(HYPER_ARMOR) -- for the rest of the move, after a full offset the game does it
    end

    -- no jump out of the dodge before the hunter has been on the ground once (cDodge.doUpdate 0x7f3d84)
    if wp00.no_jump and WP.grounded and WP.on_flag and NO_FALL then
        if p.hunter:call(WP.grounded) == true then
            wp00.no_jump = false
        else
            p.hunter:call(WP.on_flag, NO_FALL)
        end
    end

    if charge.full and charge.released and not charge.fresh then
        status(HYPER_ARMOR)
    end

    if (class == "cSpiritSideSlash" or name == "destruction") and WP.parry_continue then
        wp:call(WP.parry_continue, true) -- the next action gets the result of the offset
        count_offset(wp)
    end

    local host = wp00.host or {}

    if name == "leap" and host.turning and WP.on_character and NO_ROOT_TURN then
        p.hunter:call(WP.on_character, NO_ROOT_TURN)
    elseif name == "walk_charge" and not host.stopped then
        status(STAMINA_STOP)
    elseif name == "walk_slash" and WP.on_flag and DISABLE_AIM_TURN and kit.steering(p) then
        p.hunter:call(WP.on_flag, DISABLE_AIM_TURN)
    end

    -- The beta's fourth level sets parts bit 0x20 instead of the third's 0x10 (updateChargeParts, beta 0xc2f7f30), and
    -- no Great Sword condition reads it (cWp00CommonCondition.updateWp 0x1044d50).
    local weapon = charge.lv4 and wp:get_field("_EffectChargeLevel") == 3 and WP.weapon and p.hunter:call(WP.weapon)
    local kind = weapon and weapon:get_type_definition()
    local parts_bits = kind and kind:is_a("app.Weapon") and kind:get_field("_CustomPartsConditionType")

    if parts_bits then
        local at = parts_bits:get_offset_from_base()
        local bits = weapon:read_byte(at)

        if bits & 0x10 ~= 0 then
            weapon:write_byte(at, bits & ~0x10 | 0x20)
        end
    end
end

-- The base game's cCloseMove starts 20/482 unless its dash motion plays already, which cuts a lead-in before its
-- slinger shot. The beta lets the lead-in finish, so while one plays it is set as the dash motion.
local function link_dash(p)
    local motion = p.layer:call(API.layer_motion)
    local playing = wp00.class == "cParrySlashHitL" and p.layer:call(API.layer_bank) == data.bank and DASH_LINKS[motion]

    if playing and not wp00.linked then
        local dash = action_of(p, "cCloseMove")
        wp00.linked = {}

        if dash then
            change(wp00.linked, dash, { _DashMotionSetID = id(motion) })
        end
    elseif not playing and wp00.linked then
        restore(wp00.linked)
        wp00.linked = nil
    end
end

local filters_on -- below

-- Boost Trigger: R1 in a charge turns Boost on and speeds up the rest of it. Returns true if Boost came on. `chord`:
-- pressed with the Boost chord, which does not flash the gauge for the trigger (updateGlobalCommandCheck).
function wp00.pull(p, pressed, chord)
    local _, _, flags = tracks(p)
    local open = CHARGES[wp00.class] and not boost.active and not charge.over
        and p.handling:get_field("_IsOverheat") ~= true -- canActivateBoost, beta 0x5b8f860
        and (p.bank == TREES or kit.in_window(flags, "Basic02_BoostTriggerTiming", p.frame, filters_on(p)))
    if not open then
        return false
    end

    if pressed and not chord then
        boost.input("BOOST_TRIGGER")
    end

    if not boost.available("BOOST_TRIGGER") then
        return false
    end

    wp00.window = not pressed -- shows the sparkles, see bracer.cue
    wp00.trigger_row = true

    -- the Boost Action chord reported in the same frame refuses the trigger (checkBoostTriggerCommand, beta 0xea248a)
    if not pressed or parts.chord() then
        return false
    end

    -- in the charge's own update (acBoostPassiveTrigger.preUpdate, beta 0x8fcde0), which an action the table starts
    -- in this frame replaces
    local class = wp00.class

    kit.in_update(function()
        -- an overheated charge refuses it (cChargeBase.canActivateBoost, beta 0x5b8f860)
        if wp00.class ~= class or boost.active or p.handling:get_field("_IsOverheat") == true then
            return
        end

        boost.request("BOOST_TRIGGER")
        bracer.effect("PL_GAUNTLET_BOOST_TRIGGER")
        charge.quick = "trigger"
        local action = action_of(p, class)

        if action then
            action:set_field("_IsChargeMax", true) -- no level up motion for the rest of this charge
        end
    end)

    return true
end

-- The True Charge's own update: the boosted charge once Boost is on (cChargeBase.checkSetBoostMotion, beta 0xcfd800),
-- and its release (cSpiritCharge.doUpdate 0x103f825), which the table reads in the next frame. If the charge started
-- boosted, holding the button again cancels the release.
local function true_charge_update(p)
    if wp00.class ~= "cSpiritCharge" then
        return
    end

    local host = wp00.move == "hit_true" and wp00.host or nil

    -- out of a landed slash the normal charge starts at PHASE_2
    if host and not host.through then
        if p.bank ~= data.bank or (p.motion_id ~= 21 and p.motion_id ~= 85)
            or kit.phase_now(data.motions[p.motion_id], p.frame) ~= "PHASE_2" then
            return
        end

        local action = action_of(p, "cSpiritCharge")
        host.through = true
        core.guard("sub action", wp00.sub_rules, p, host, nil, true)
        core.guard("charge camera", use_camera, p, "cSpiritCharge")

        if action then -- the beta's own cSpiritCharge starts here
            own_start_turn(host.notes, action)
        end

        if boost.active then
            if wp00.switched then -- Boost came on during the start motion
                p.handling:set_field("_ChargeTimer", data.charge.types[2].time[4])
            end

            full_charge(p, 78, true)
        elseif action then
            action:set_field("_Phase", PHASE_LOOP)
            kit.set_motion(p, action:get_field("_ChargeMotion"))
        end

        return
    end

    if not boost.active and not charge.full then
        return
    end

    if not charge.full then -- Boost came on during the hold: the fourth level at once
        p.handling:set_field("_ChargeTimer", data.charge.types[2].time[4])
        full_charge(p, 77, false)
        return
    end

    if not core.keep(p, "KEEP_ATTACK_00") then
        charge.released = true
    elseif charge.fresh then
        charge.released = false
    end
end

-- The boosted True Charge ends in Destruction, once the cancel window is open after a release.
local function true_charge(p, cancel)
    if not charge.full then
        return
    end

    local looping = p.bank == data.bank and p.motion_id == 76

    if charge.quick == "tackle" then
        wp00.speed = data.charge.tackle_speed
    elseif charge.quick == "leap" and not looping then
        wp00.speed = data.charge.leap_speed
    end

    if charge.over or (charge.released and kit.in_window(cancel, "SPIRIT_VERTICAL_SLASH_LV4", p.frame)) then
        return wp00.start(p, "destruction")
    end
end

-- The charge out of a landed Charged Slash goes into the normal loop at PHASE_2.
local function strong_charge(p)
    local host = wp00.class == "cStrongCharge" and wp00.move == "hit_strong" and wp00.host or nil
    if host and not host.through and p.bank == data.bank and p.motion_id == 20
        and kit.phase_now(data.motions[20], p.frame) == "PHASE_2" then
        local action = action_of(p, "cStrongCharge")
        host.through = true
        core.guard("sub action", wp00.sub_rules, p, host, nil, true)
        core.guard("charge camera", use_camera, p, "cStrongCharge")

        if action then -- the beta's own cStrongCharge starts here
            own_start_turn(host.notes, action)
            action:set_field("_Phase", PHASE_LOOP)
            kit.set_motion(p, action:get_field("_ChargeMotion"))
        end
    end
end

local function both_up(p)
    return not core.keep(p, "KEEP_ATTACK_00") and not core.keep(p, "KEEP_ATTACK_01")
end

-- Per-frame rules of the moves.
local RULES = {}

function RULES.leap(p, host, dt, flags)
    if p.bank ~= data.bank then
        return
    end

    if p.motion_id == 40 and not host.turned then
        local way = kit.steering(p) and kit.input_dir(p)
        if way and way:length() > 0.01 and kit.in_window(flags, "ActionFlag3", p.frame)
            and math.abs(kit.angle_to(p, way) or 180) < LEAP.push_angle then
            way = way:normalized()
            wp00.push = { x = way.x * LEAP.push * dt, z = way.z * LEAP.push * dt }
        end

        if p.frame < data.motions[40].trigger.ActionTrg1[1] then
            return
        end

        -- the second slash goes to the aim in Focus Mode, else to the stick
        host.turned = true
        local arg, action = action_arg(p), action_of(p, host.class)
        local to = arg and ((arg:call(WP.aiming) == true and arg:call(WP.look_dir))
            or (arg:call(WP.input_on) == true and arg:call(WP.input_dir))) or nil
        local angle = to and kit.angle_to(p, to)
        if not angle or not action then
            return
        end

        action:call(WP.turn_to, to, LEAP.turn, 0, 8)

        if math.abs(angle) > LEAP_SIDE then
            host.turning = true
            kit.set_motion(p, id(angle > 0 and 44 or 45))
        end
    elseif host.turning and (p.motion_id == 44 or p.motion_id == 45) then
        if kit.motion_over(p) then
            host.turning = false
            kit.set_motion(p, id(40), LEAP_SECOND)
        end
    end
end

-- One press of an attack button or R1 after a hit adds a fast last hit.
function RULES.spin(p, host, dt, flags)
    if not host.added and kit.in_window(flags, "ActionFlag1", p.frame) and p.handling:call(WP.landed) == true
        and (core.command(p, "ATTACK_00") or core.command(p, "ATTACK_01") or core.command(p, "ATTACK_SP_B")) then
        host.added = true

        if WP.stop_hit_stop then
            p.hunter:call(WP.stop_hit_stop)
        end

        if p.frame > SPIN_ADD[1] and p.frame < SPIN_ADD[2] then
            kit.set_motion(p, id(53), SPIN_ADD[1] - dt * 60, true)
        end
    end

    if host.added and kit.key_at(data.motions[53].motion_phase, p.frame) == "PHASE_2" then
        wp00.speed = data.charge.spin_speed
    end
end

function RULES.walk_charge(p, host, dt, flags, cancel)
    local walking = p.bank == data.bank and p.motion_id == 3
    local moving = walking or (p.bank == data.bank and p.motion_id == 4)
    local stamina = WP.stamina and p.hunter:call(WP.stamina)

    if not host.stopped and stamina and WP.use_stamina then
        stamina:call(WP.use_stamina, WALK_STAMINA)
    end

    if moving and kit.phase_now(data.motions[p.motion_id], p.frame) == "PHASE_2" then
        kit.steer(p, data.charge.walk_turn * dt)
    end

    -- in the standing loop after it the base game's own rows apply, see refuse()
    if charge.over or (moving and both_up(p) and kit.in_window(cancel, "MOVE_PARRY_SLASH", p.frame)) then
        return wp00.start(p, boost.active and "offset" or "walk_slash")
    end

    -- the walk stops with the stick or the stamina, where the walk raised WP00_PARRY_MOVING in the frame before
    if not host.stopped and host.moving
        and (not kit.steering(p) or (stamina and WP.stamina_left and stamina:call(WP.stamina_left) <= 0)) then
        local action = action_of(p, "cParryCharge")
        host.stopped = true
        core.guard("sub action", wp00.sub_rules, p, host, "walk_stop", true)
        charge.quick = nil -- a new action in the beta

        for _, field in ipairs(host.notes) do
            if field.name == "_JustChargeMotion" and action then
                action:set_field(field.name, field.values[1].value)
            end
        end

        if action then
            action:set_field("_Phase", PHASE_START)
            action:set_field("_IsChargeMax", p.handling:call(WP.just_timing) == true)
            turn_to_stick(p, action, true) -- the stick is still held if the stamina ran out (doEnter 0x60711a0)
        end

        kit.set_motion(p, id(4))
    end
end

function RULES.stroke_charge(p, _, _, _, cancel)
    if charge.over or (both_up(p) and kit.in_window(cancel, "BOOST_ACTION2_PARRY_ATTACK", p.frame)) then
        return wp00.start(p, "stroke")
    end
end

function RULES.destruction(p)
    if p.handling:call(WP.parry_state) == PARRY_SUCCESS then
        return go(p, "cParrySlashHitL", "guard " .. EVADES)
    end
end

local function offset_met(p)
    return met(p.handling:call(WP.parry_state))
end

local function has_landed(p)
    return p.handling:call(WP.landed) == true
end

local SPIRIT = { "ATTACK_00", "cSpiritCharge", "SPIRIT_CHARGE" }
local WIDE_LEAP = { "ATTACK_01", "cSpiritSideSlash", "SPIRIT_SIDE_SLASH" }
local OFFSET_CHARGE = { "ATTACK_00_01", "cParryCharge", "PARRY_CHARGE" }
local STRONG = { "ATTACK_00", "cStrongCharge", "STORNG_CHARGE" } -- the typo is the game's
local WIDE = { "ATTACK_01", "cStrongSideSlash", "STRONG_SIDE_SLASH" }
local STRONG_FIRST = { STRONG[1], STRONG[2], STRONG[3], first = true }
local WIDE_FIRST = { WIDE[1], WIDE[2], WIDE[3], first = true }

-- Rows of the beta's command table that the base game's lacks, by move or action: { command, target, cancel flag,
-- condition }. They are read in this order. The _DELAY commands are the same buttons with a window of their own. The
-- Focus Strike comes before all of them except those with `first`.
local ROWS = {
    leap = { OFFSET_CHARGE, WIDE_LEAP, SPIRIT },
    offset = {
        { "ATTACK_00_DELAY", "cSpiritCharge", "SPIRIT_CHARGE", offset_met, first = true },
        { "ATTACK_01_DELAY", "cSpiritSideSlash", "SPIRIT_SIDE_SLASH", offset_met, first = true },
        { "ATTACK_00_01", "stroke_charge", "BOOST_ACTION2_PARRY_CHARGE" },
    },
    stroke = {
        { "ATTACK_00_DELAY", "cSpiritCharge", "SPIRIT_CHARGE", offset_met },
        { "ATTACK_01_DELAY", "cSpiritSideSlash", "SPIRIT_SIDE_SLASH", offset_met },
        STRONG,
        WIDE,
    },
    spin = { OFFSET_CHARGE, SPIRIT, WIDE_LEAP },
    side_dash = { { "ATTACK_00", "spin", "BOOST_ACTION2_SUCCESS", parts.boost_row } },
    cCloseMove = { { "ATTACK_00", "spin", "BOOST_ACTION2_SUCCESS", parts.boost_row } },
    cVerticalSlash = { { "ATTACK_00_DELAY", "hit_strong", "HITSTOP_VSLASH_TO_STRONGCHARGE", has_landed } },
    cStrongVerticalSlash = { { "ATTACK_00_DELAY", "hit_true", "HITSTOP_STRONGVSLASH_TO_SPIRITCHARGE", has_landed } },
    cSpiritSideSlash = { { "ATTACK_00_DELAY", "cSpiritCharge", "SPIRIT_CHARGE", offset_met, first = true },
        OFFSET_CHARGE },
    cStrongSideSlash = { OFFSET_CHARGE },
    cVerticalFlyLand = { OFFSET_CHARGE },
    cWallDashAttackLand = { OFFSET_CHARGE },
    cKick = { OFFSET_CHARGE },
    cSlidingSlash2Land = { OFFSET_CHARGE },
    cGuardReaction_Tech = { STRONG_FIRST, WIDE_FIRST },
    cGuardReaction_TechMiddle = { STRONG_FIRST, WIDE_FIRST },
}

local FOCUS_STRIKE = { core.enum("app.PlayerCommand.TYPE", "AIM_SP_B"),
    core.enum("app.PlayerCommand.TYPE", "AIM_ATTACK_00_SP_B"), core.enum("app.PlayerCommand.TYPE", "AIM_ATTACK_01_SP_B") }

-- Commands whose rows the beta has above the evasions in these moves, their carriers below (beta cBoostAction2,
-- cBoostAction2ParryAttack, cBoostAction2Success, cMoveParrySlash).
local ABOVE_EVADES = {
    offset = { core.enum("app.PlayerCommand.TYPE", "ATTACK_00"), core.enum("app.PlayerCommand.TYPE", "ATTACK_01"),
        table.unpack(FOCUS_STRIKE) },
    stroke = FOCUS_STRIKE,
    spin = FOCUS_STRIKE,
    walk_slash = FOCUS_STRIKE,
}

local EVADE_COMMANDS = {} -- what the rows of the rolls and the guard read

for _, name in ipairs({ "DODGE_NEUTRAL", "DODGE_FRONT", "DODGE_BACK", "DODGE_LEFT", "DODGE_RIGHT", "KEEP_ATTACK_SP" }) do
    EVADE_COMMANDS[#EVADE_COMMANDS + 1] = core.enum("app.PlayerCommand.TYPE", name)
end

-- Requests of the single attack buttons, which the pair replaces where it has a row above.
local SINGLES = kit.set("cCharge", "cSideSlash", "cStrongCharge", "cStrongSideSlash", "cSpiritCharge",
    "cSpiritSideSlash", "cStrike")

-- The actions whose rows cAttackToWalk keeps until it goes on to cAttackToWalkLater (cPrevActionSwitch, beta 0xb3b42d).
-- All but the Boosted Leaping Slash have one for the Boosted Leaping Slash.
local KEEPS_ROWS = kit.set("cVerticalSlash", "cStrongVerticalSlash", "cSideSlash", "cStrongSideSlash", "cUpSlash",
    "cSpiritVerticalSlash2", "cSpiritSideSlash", "cParrySlash", "cParrySlashForward", "cParrySlashHitM",
    "cPenetrateSlash", "cPenetrateSlashHit", "cPenetrateSlashR", "cPenetrateSlashHitR", "cPenetrateSlashHigh",
    "cPenetrateSlashHighHit", "cGuardReaction_Tech", "cGuardReaction_TechMiddle")

local function rows_now()
    if wp00.class == "cAttackToWalk" then
        return KEEPS_ROWS[wp00.from] and ROWS[wp00.left or wp00.from] or nil
    end

    return ROWS[wp00.move or wp00.class]
end

-- Drops the presses of the single attack buttons.
local function drop_singles()
    local kept = wp00.kept
    wp00.kept = { ATTACK_00_01 = kept.ATTACK_00_01, BOOST_ACTION_SINGLE = kept.BOOST_ACTION_SINGLE }
end

-- Follow-ups from the rows above. A row's condition is checked in the frame its press takes effect.
local function follow_up(p, cancel)
    local rows = rows_now()
    if not rows or wp00.pending or (wp00.host and not wp00.host.entered) then
        wp00.both = false
        return false
    end

    local taken = {}

    for _, row in ipairs(rows) do
        taken[row[1]] = parts.taken(p, row[1], kit.window(cancel, row[3], p.frame))
    end

    -- The pair hides the single buttons in the conflict groups. The base game does that only where its own table has a
    -- row for the pair, so with `both` the request hook also refuses the single buttons until their delay is over.
    local pair = kit.press("ATTACK_00_01")

    if pair.pushed and (taken.ATTACK_00_01 or wp00.kept.ATTACK_00_01) then
        wp00.both, taken = true, { ATTACK_00_01 = taken.ATTACK_00_01 }
        drop_singles()
    elseif not pair.waiting then
        wp00.both = false
    end

    if taken.ATTACK_00_01 ~= nil and wp00.kept.ATTACK_00_01 then
        kit.pair_hides()
    end

    local strike = kit.accepted(p, table.unpack(FOCUS_STRIKE))

    for _, row in ipairs(rows) do
        if taken[row[1]] and (row.first or not strike) and (not row[4] or row[4](p)) then
            local parry = p.handling:call(WP.parry_state)
            local quick = row[2] == "stroke_charge" and (parry == PARRY_HIT or parry == PARRY_SUCCESS)
            local started = go(p, row[2])

            if started and quick then
                wp00.host.quick = true
            end

            return started
        end
    end

    return false
end

local function leap_allowed(p)
    if wp00.guard_notes then -- cBoostGuard and cBoostGuardEnd have no row for it
        return false
    end

    -- the beta's standing and moving draws only check the Boost Action with R2 up, R2 makes it the Focus Strike
    if (wp00.class == "cWpOn" or wp00.class == "cWpMoveOn") and core.keep(p, "KEEP_ATTACK_SP") then
        return false
    end

    return wp00.class ~= "cAttackToWalk" or (KEEPS_ROWS[wp00.from] == true and wp00.left ~= "leap")
end

local function command_bits(p)
    local context = WP.context and p.hunter:call(WP.context)
    local result = context and context:call(WP.command_result)
    return result and result:get_field("_CommandResultKeep"), result and result:get_field("_CommandResultNormal")
end

local function bit_on(bits, command)
    return command ~= nil and bits:call(WP.bit_on, command) == true
end

-- Both attack buttons held from the start of a draw: the walking charge. The draw's own update latches the held
-- Triangle and raises WP00_WPON_TO_PARRY_SLASH in _ActionFlag2 (cWpOn.doUpdate, beta 0x787de05, cWpMoveOn 0xfa7beb),
-- which the table reads in the next frame with its Normal bits (cWp00WponToParrySlash 0x1082700).
local function draw_update(p, fresh)
    local entry, _, flags = tracks(p)
    local done = entry and entry.trigger and entry.trigger.ActionTrg3
    wp00.to_walk = false

    -- A boosted draw into guard ends at _ActionTrg3 (cWpSpOn.doUpdate, beta 0xfc6ae0), and the table goes on to the
    -- guard in the next frame. In its first frame the snapshot still has the motion before it.
    wp00.draw_over = (wp00.class == "cWpSpOn" or wp00.class == "cWpMoveSpOn") and boost.active and not fresh
        and done ~= nil and p.frame >= done[1]

    if wp00.class ~= "cWpOn" and wp00.class ~= "cWpMoveOn" then
        wp00.drawing = nil
        return
    end

    local keep = command_bits(p)
    if not keep then
        return
    end

    wp00.drawing = (wp00.drawing == nil or wp00.drawing) and bit_on(keep, HELD_TRIANGLE)
    wp00.to_walk = wp00.drawing and not fresh and kit.in_window(flags, "ActionFlag2", p.frame)
end

local function draw(p)
    local _, now = command_bits(p)

    return wp00.to_walk and now ~= nil and bit_on(now, HELD_TRIANGLE) and bit_on(now, HELD_CIRCLE)
        and not bit_on(now, HELD_R2) and not bit_on(now, HELD_R1) and wp00.start(p, "walk_charge")
end

-- The fourth level's perfect tackle effect (cTackle.doUpdate 0x102ab83). The beta asks for the loop once, so it is
-- finished right after it starts (cEffectItem.update 0x54389f0).
local function tackle_glow(p)
    local e, object = data.charge_effect, p.hunter:call(API.character_object)
    wp00.tackle_glow = fx.play { path = e.path, parent = object:call(API.object_transform), joint = e.joint,
        offset = e.offset, rotate = e.rotate, scale = e.scale }

    if wp00.tackle_glow and e.tackle_sound then
        sound.trigger(p.hunter, e.tackle_sound)
    end
end

-- Tackle. The base game needs a charge level for a perfect tackle, so in its window level 0 is set to 1 while the
-- action runs (charge_before and filter_tracks undo it). A perfect tackle at the fourth level keeps that level.
local function tackle(p, flags)
    local wp, action = p.handling, (wp00.class == "cTackle" or wp00.class == "cTackle2") and action_of(p, wp00.class)
    if not action then
        return
    end

    local perfect = action:get_field("_IsJusted") == true
    if perfect and not wp00.perfect and charge.lv4 then
        local time = data.charge.types[0].time
        wp:set_field("_ChargeTimer", time[4])
        set_limit(wp, time[4] + time[3])
        core.guard("tackle glow", tackle_glow, p)
    end

    wp00.perfect = perfect

    if not perfect and wp:get_field("_ChargeLevel") == 0 and kit.in_window(flags, "ActionFlag1", p.frame) then
        wp:set_field("_ChargeLevel", 1)
        wp00.fake = true
    end
end

-- The boosted guard: its own motions and always a perfect guard. Holding guard and pressing R1 turns Boost on.
local ARM = { raise = 70, hold = 71 }

local function guard(p, cancel, dt)
    local class, on = wp00.class, boost.active
    local action = action_of(p, "cGuard")
    if not action then
        return
    end

    if wp00.guarding ~= on then
        restore(wp00.guard_motions)

        if on then
            change(wp00.guard_motions, action, { _StartMotionID = id(60), _LoopMotionID = id(61) })
        end

        if class == "cGuard" and wp00.guarding ~= nil then
            action:set_field("_Phase", PHASE_START)
            action:set_field("_CurrentAimTurnState", TURN_NONE)
            kit.set_motion(p, action:get_field("_StartMotionID"))
        end

        wp00.guarding = on

        if not on and wp00.guard_notes then -- the boosted guard's end motion only lasts while Boost is on
            restore(wp00.guard_notes)
            wp00.guard_notes = nil
        end
    end

    -- the bracer arm, which the turning motions do not have: raised with the guard, then held
    local arm = wp00.arm

    if class == "cGuard" and on then
        local raised = arm and (arm.motion == ARM.hold or kit.sub_over(p, 0, data.bank, ARM.raise))
        local motion = (raised or not arm and action:get_field("_Phase") ~= PHASE_START) and ARM.hold or ARM.raise

        if not arm or arm.motion ~= motion then
            kit.sub_motion(p, 0, data.bank, motion,
                { moving = 1.0, speed = 1.0, observe = true, connect = data.sub_connect[motion] })
            wp00.arm = { motion = motion }
        end
    elseif arm then
        kit.sub_end(p, 0, data.bank, arm.motion)
        wp00.arm = nil
    end

    local drawing = class == "cWpSpOn" or class == "cWpMoveSpOn"

    if wp00.draw_over and core.keep(p, "KEEP_ATTACK_SP") and not wp00.pending then
        go(p, "cGuard")
    end

    -- Boost ran out in a draw begun with it on: BOOST_EMPTY_IN_ACTION (beta 0x142a41e) and the draw's row @b39c91
    if drawing and wp00.entry_boost and not on and not wp00.pending then
        go(p, "cGuard")
    end

    if parts.boost_row() or not (class == "cGuard" or drawing) then
        return
    end

    local pre, open = kit.window(cancel, "BoostGuard", p.frame)
    local pressed = parts.taken(p, "BOOST_GUARD", pre or kit.in_window(cancel, "PreAll", p.frame),
        open or kit.in_window(cancel, "All", p.frame))

    if kit.press("BOOST_GUARD").reported then
        boost.input("GUARD")
    end

    if pressed and boost.available("GUARD") and boost.request("GUARD") then -- cBoostGuard
        local ending = action_of(p, "cGuardEnd")
        wp00.guard_notes, wp00.guard_kept = {}, true
        kit.boost_commands_off()

        if ending then
            change_motion(wp00.guard_notes, ending, id(62))
        end

        if drawing then
            go(p, "cGuard")
        end
    end
end

-- With Boost on the Power Clash finisher is 520/90, the same motion as 20/137. The True Charge after it has its
-- lead-in from there.
local function boosted_finish(p, on)
    if on == (wp00.finish_notes ~= nil) then
        return
    end

    restore(wp00.finish_notes or {})
    wp00.finish_notes = nil

    local finish = on and action_of(p, "cBlockFinish")
    if finish then
        wp00.finish_notes = {}
        change_motion(wp00.finish_notes, finish, id(90))
    end
end

-- Power Clash: R1, switching Boost on, or one press of the mash button with Boost on goes to the finisher. The action's
-- update raises BLOCK_FINISH for the table of the next frame (cGuardReaction_Block.updateBlock, beta 0xcef166), and
-- sees a Boost on by button in the update after it (0xcef0c6).
local function clash(p)
    local action = wp00.class == "cGuardReaction_Block" and action_of(p, wp00.class)
    if not action or wp00.pending then
        return
    end

    local value = action:get_field("_MashingValue")
    local mashed = value > wp00.mashed
    wp00.mashed = value
    boosted_finish(p, boost.active)

    if action:get_field("_Phase") == PHASE_START then
        return
    end

    -- the press raises BOOST_TRIGGER_INPUT_REQUESTED, which tests the Boost Trigger's row (beta 0x2fc3dc, 0x62e041)
    local pressed = parts.trigger_input()
    if pressed then
        boost.input("BOOST_TRIGGER")
    end

    if pressed and boost.available("GUARD_BLOCK_BOOST") then
        boost.request("GUARD_BLOCK_BOOST")
        boosted_finish(p, boost.active)
        wp00.marked = true
        return go(p, "cBlockFinish")
    end

    if boost.active and (mashed or wp00.switched) then
        wp00.marked = true
        return go(p, "cBlockFinish")
    end
end

-- What a perfect guard adds to the monster's clash meter. The game reads it from Wp00ActionParam, so it is changed
-- there while Boost is on.
local function clash_stock(on)
    if wp00.stock == on then
        return
    end

    local manager = sdk.get_managed_singleton("app.PlayerManager")
    local catalog = manager and WP.catalog and manager:call(WP.catalog)
    local param = catalog and WP.param and catalog:call(WP.param)
    local rows = param and param:get_type_definition():is_a("app.user_data.Wp00ActionParam")
        and param:get_field("_GuardBlockStock_Tech")
    if not rows or rows:get_size() ~= #data.charge.clash_stock then
        return
    end

    wp00.stock_values = wp00.stock_values or {}

    for i, row in ipairs(data.charge.clash_stock) do
        local entry = rows:get_element(i - 1)
        wp00.stock_values[i] = wp00.stock_values[i] or entry:get_field("_Value")
        entry:set_field("_Value", on and row[2] or wp00.stock_values[i])
    end

    wp00.stock = on
end

-- Boost keep priority of the action that runs now (setBoostOnKeep in the beta's doUpdate of each).
local function hold_boost(p)
    local host = wp00.host
    local move = wp00.move and MOVES[wp00.move]
    local hold = wp00.move and move.hold or HOLD[wp00.class]

    if wp00.move == "side_dash" then
        hold = nil
    elseif wp00.move == "hit_true" then
        -- the lead-in keeps with Boost at its start (0xbad79ec), the cSpiritCharge after it always (0x103f85b)
        hold = host and (host.through or host.boosted) and 500 or nil
    elseif wp00.class == "cVerticalSlash" then
        hold = p.handling:get_field("_ChargeLevel") ~= 0 and 0 or nil
    elseif wp00.class == "cTackle2" and wp00.from == "cStrongCharge" and not wp00.from_lead_in then
        hold = 200 -- the landed slash's lead-in is not a cStrongCharge (cTackle.doEnter 0x5f70d5f)
    elseif wp00.guard_kept and wp00.class == "cGuard" then
        local action = action_of(p, "cGuard")
        hold = action and action:get_field("_Phase") == PHASE_START and 0 or nil
    end

    if hold then
        boost.hold(hold)
    end
end

-- The walking charge raises WP00_PARRY_MOVING in its _ActionFlag1 (cMoveParryChargeBase.doUpdate, beta 0x60714c0), and
-- the table reads it in the next frame.
local function walk_update(p)
    local host = wp00.move == "walk_charge" and wp00.host
    if host then
        local _, _, flags = tracks(p)
        host.moving = p.bank == data.bank and p.motion_id == 3 and kit.in_window(flags, "ActionFlag1", p.frame)
    end
end

-- actions that show the Boost Trigger's row all the time, without the sparkles of a trigger window
local HINTED = kit.set("cGuard", "cWpSpOn", "cWpMoveSpOn", "cGuardReaction_Block")

-- Right after the actions' update. The beta's actions decide these in their own update, so the requests start in the
-- next frame, then the weapon's updateBoost turns Boost on.
local function before_update(p, wp)
    core.guard("sheathed gesture", parts.cut_sheathed, p)
    core.guard("gesture end", parts.gestures_end, p)
    core.guard("dash lead-in", link_dash, p)

    local category, index = core.live_action(p.hunter)
    local key = category and category * 1000 + index
    local fresh = key ~= nil and key ~= wp00.key
    wp00.fresh = fresh

    if fresh then
        wp00.key = key
        core.guard("action start", entered, p, wp, classes[key] or key)
    end

    core.guard("boost keep", hold_boost, p)

    -- Flag 319 selects the guide row before R1 can activate Boost (cGuardReaction_Block, beta 0xceeabf).
    wp00.trigger_row = not boost.active and HINTED[wp00.class] == true and boost.gauge >= boost.need()
    core.guard("power clash", clash, p)
    core.guard("draw", draw_update, p, fresh)
    core.guard("walking charge", walk_update, p)
    core.guard("boost updates", kit.updated, "actions")

    core.guard("boost trigger", wp00.pull, p, parts.trigger_input())
    core.guard("true charge", true_charge_update, p)
    core.guard("strong charge", strong_charge, p)
    core.guard("boost updates", kit.updated, "handling")
    core.guard("charge", charge_before, p, wp)
end

-- The swing, gear and footstep curves of the beta's action behind the current move. A standing Boost gesture is a sub
-- action over the idle one, unless it cut another action short (WpCommon_Pack 0x618c90).
function wp00.sound_curves(p)
    local host, curves = wp00.host, data.sound_curves or {}
    local name = host and host.entered and wp00.move or nil

    if host and host.standing then
        name = host.shown and host.cut and host.name == "boost_on" and "boost_on" or nil
    elseif name == "walk_charge" and host.stopped then
        name = "walk_stop"
    elseif (name == "hit_strong" or name == "hit_true") and host.through then
        name = nil -- the charge itself
    end

    local want = name and curves[name]
    if want ~= wp00.curves then
        wp00.curves = want
        sound.curves(p.hunter, want, wp00.fresh)
    end
end

local function after_update(p, wp)
    local host = wp00.host

    if host and host.standing and not host.shown and (wp00.class == "cIdle" or wp00.class == "cIdleTurn") then
        core.guard("standing gesture", show_standing, p, host) -- the idle action asked for has just started
    end

    core.guard("charge", charge_after, wp)
    core.guard("track filters", filter_tracks, p)
    core.guard("move flags", raise_flags, p, wp)
    core.guard("perfect guard", perfect_guard, p)
    core.guard("clash meter", clash_stock, boost.active)
    core.guard("move sound curves", wp00.sound_curves, p)
end

local function cut_short(host)
    wp00.host = nil
    parts.turn_on(host)
end

local function update_standing(p, host)
    local show = STANDING[host.name]
    local m = data.motions[show.motion]
    local idle = parts.on_action(p, "cIdle", "cIdleTurn")

    if not idle and host.went_on == p.category * 1000 + p.index then
        -- walking, Focus Mode or another action the beta's gesture goes on over: continue it on the sub layers
        wp00.host = nil

        if not wp00.gesture and not host.taken then -- a newer one or another sub action plays over it
            parts.gesture(p, host.name, host.frame, host.requested)
        end

        return
    end

    if not host.shown then
        host.wait = host.wait + 1

        if idle then
            show_standing(p, host)
        elseif host.wait > 30 then
            cut_short(host)
        end

        return
    end

    if not idle then
        return cut_short(host)
    end

    if p.bank ~= data.bank or p.motion_id ~= show.motion then
        host.lost = host.lost + 1 -- a motion change is visible one frame late

        if host.class ~= wp00.class then -- the idle action changed, continue on the new one
            host.class, host.lost = wp00.class, 0
            kit.set_motion(p, id(show.motion), host.frame or 0)
        elseif host.lost > 2 then
            cut_short(host)
        end

        return
    end

    host.lost, host.frame = 0, p.frame

    if host.name == "boost_on" and not host.requested and p.frame >= m.trigger.ActionTrg1[1] then
        host.requested = true
        kit.switch_on(true) -- no rumble, the motion has its own; ignores the cooldown the gesture started
    end

    if kit.motion_over(p) and not host.held and kit.hold_last_frame(p, p.seconds) then
        host.held = true
    elseif kit.motion_over(p) then
        local rest = wp00.rest[wp00.class] or wp00.rest.cIdle
        wp00.host = nil

        if rest then
            kit.set_motion(p, rest)
        end
    end
end

-- Charge loops are blend trees: their bracer effects are in the leaf with the most weight, the middle one, or a side
-- once the lean passes half way to it. The sides of the Offset charge have none.
local LEAF = { [10] = 227, [11] = 230, [12] = 238, [13] = 241, [14] = 249, [15] = 252, [18] = 475, [19] = 478 }

local function bracer_entry(p, entry)
    -- ponytail: matches the beta as played, not its files, which start the moving draw's glow (20/221) at once. The
    -- glow waits a frame, so a draw the Focus Strike replaces after one frame shows none.
    if (wp00.class == "cWpOn" or wp00.class == "cWpMoveOn") and wp00.draw_frames < 1 then
        return nil
    end

    if p.bank ~= TREES then
        return entry
    end

    local action = p.motion_id >= 18 and action_of(p, wp00.class)
    local lean = action and action:get_field("_BlendRate")
    if lean and math.abs(lean - 0.5) > 0.25 then
        return nil
    end

    return data.base_windows[LEAF[p.motion_id]]
end

-- The sequence filters that are on, for the tracks the script plays. Page 1 counts from 32.
function filters_on(p)
    local level = charge.lv4 and 4 or p.handling:get_field("_ChargeLevel")
    local on = { [BOOSTED] = boost.active, [13] = boost.active, [32 + 6] = boost.active, [32 + level] = true }

    if not CHARGES[wp00.class] and wp00.class ~= "cWpMoveOn" then -- only the attacks turn the level's own filter on
        on[level] = true
    end

    if wp00.move == "spin" and wp00.host and wp00.host.added then
        on[14 + math.max(level - 1, 0)], on[32 + 15 + math.max(level - 1, 0)] = true, true
    elseif wp00.move == "destruction" then
        on[32 + 5] = wp00.entry_boost == true
    end

    return on
end

-- Rows of the beta's tables that the base game's lack, and what is below them (parts.late_rows)
local LATE_ROWS = {
    cASkill004Dodge = { table.pack("sheathe", "whetstone"), "step walk" },
    cGuardEnd = { table.pack("sheathe", "whetstone", "slinger"), "dodge walk" }, -- not in cBoostGuardEnd
    cUseItemToishi = { { "fall" }, "walk" },
}

function wp00.update(p, dt)
    if not wp00.ready or not core.same(wp00.motion, p.motion) or core.bank_lost(p.motion) then
        wp00.ready = core.attach_bank(p.motion, data.resource.bank)
        wp00.motion = p.motion
        drop_host()
        restore(wp00.guard_motions or {})
        wp00.boosted = boost.active -- new hunter, so Boost did not just run out
        wp00.guarding, wp00.guard_motions, wp00.arm = nil, {}, nil
        restore(wp00.opening or {})
        wp00.opening = {}

        for class in pairs(OPENING) do
            local action = action_of(p, class)

            if action then
                change(wp00.opening, action, { _EnableUCSkill = true })
            end
        end

        if not wp00.ready then
            return
        end
    end

    if not wp00.class then -- the weapon update has not run yet
        return
    end

    if not wp00.host and p.drawn and p.bank ~= data.bank and parts.on_action(p, "cIdle", "cIdleTurn") then
        wp00.rest[wp00.class] = p.bank << 12 | p.motion_id
    end

    keep_asking(p)

    if wp00.host and wp00.host.standing then
        core.guard("standing gesture", update_standing, p, wp00.host)
    end

    core.guard("gesture", parts.update_gesture, p, dt)
    core.guard("sheathed gesture", parts.update_sheathed, p)

    local _, cancel, flags = tracks(p)
    wp00.draw_frames = wp00.draw_frames + 1
    parts.inputs(p)
    parts.boost_on(p)
    parts.boost_over(p)
    parts.ask()

    wp00.push, wp00.speed, wp00.window = nil, nil, false

    local host = wp00.host

    core.guard("tackle", tackle, p, flags)
    core.guard("guard", guard, p, cancel, dt)

    core.guard("follow-ups", function()
        if wp00.class == "cSpiritCharge" then
            true_charge(p, cancel)
        elseif wp00.class == "cSpiritSideSlash" and p.handling:call(WP.parry_state) == PARRY_SUCCESS then
            wp00.start(p, "side_hit")
        end

        -- a full offset dash with Boost switched on by button goes into the Spinslam by itself
        if wp00.class == "cCloseMove" and wp00.switched and kit.in_window(cancel, "BOOST_ACTION2_SUCCESS", p.frame) then
            return wp00.start(p, "spin")
        end

        if host and host.entered and RULES[host.name] and host == wp00.host then
            RULES[host.name](p, host, dt, flags, cancel)
        end

        if wp00.host ~= host or wp00.pending then
            return -- something just started
        end

        if leap_allowed(p) then
            -- cSpiritSideSlashCloseMove buffers the chord but has no leap row (beta 0x7194600).
            local leap = parts.boost_idle(p, nil) or parts.boost_window(p, cancel, flags)
            if leap and wp00.move ~= "side_dash" then
                return wp00.start(p, "leap")
            elseif parts.chord_first(p, cancel) then
                wp00.both = false
                drop_singles()
                return
            end
        else
            wp00.latched = false
        end

        local late = not wp00.guard_notes and LATE_ROWS[wp00.class]

        if late and core.guard("late rows", parts.late_rows, p, late[1], false, late[2]) then
            return
        end

        if not follow_up(p, cancel) and not draw(p) and ABOVE_EVADES[wp00.move]
            and kit.accepted(p, table.unpack(ABOVE_EVADES[wp00.move])) then
            kit.take_out(p, EVADE_COMMANDS)
        end
    end)


    if WP.motion_speed and (wp00.speed or wp00.sped) then -- the beta sets the motion speed every frame
        p.hunter:call(WP.motion_speed, wp00.speed or 1.0)
        wp00.sped = wp00.speed ~= nil
    end

end

-- After the motions: what the beta reads from the motion's tracks in the same frame.
function wp00.late(p)
    if not wp00.class then
        return
    end

    local entry, filters = tracks(p), filters_on(p)
    bracer.tracks(p, bracer_entry(p, entry), filters, boost.active and GUARD_GLOW[wp00.class] == true)
    parts.effect_sounds(p, entry and entry.effect_sounds or nil, filters)

    for _, span in ipairs(entry and entry.timer_rate or {}) do
        if p.frame >= span[1] and p.frame <= span[2] then
            boost.motion_rate = span[3]
        end
    end

    local host = wp00.host
    local show = host and host.standing and host.shown and STANDING[host.name]

    if show and not host.sounded and p.bank == data.bank and p.motion_id == show.motion
        and p.frame >= show.sound[1] then
        host.sounded = true
        sound.trigger(p.hunter, show.sound[2])
    end

    bracer.cue(wp00.window, p.hunter)
    core.guard("charge glow", glow, p)

    if wp00.tackle_glow and wp00.tackle_glow.started then
        fx.stop(wp00.tackle_glow)
        wp00.tackle_glow = nil
    end
end

-- Another weapon is in hand now.
function wp00.leave()
    drop_host()
    restore(wp00.tuned or {})
    restore(wp00.linked or {})
    restore(wp00.finish_notes or {})
    restore(wp00.guard_notes or {})
    restore(wp00.guard_motions or {})
    restore(wp00.opening or {})
    core.guard("clash meter", clash_stock, false)

    if wp00.glow then
        fx.stop(wp00.glow)
    end

    if wp00.tackle_glow then
        fx.stop(wp00.tackle_glow)
    end

    wp00.host, wp00.pending, wp00.tuned, wp00.linked, wp00.guard_notes, wp00.glow = nil, nil, nil, nil, nil, nil
    wp00.tackle_glow, wp00.guard_kept = nil, nil
    wp00.finish_notes, wp00.arm = nil, nil
    wp00.gesture, wp00.sheathed, wp00.key, wp00.class, wp00.move, wp00.curves = nil, nil, nil, nil, nil, nil
    wp00.boost_press, wp00.refused, wp00.kept = nil, false, {}
    wp00.ready, wp00.guarding, wp00.perfect, wp00.fake, wp00.armed = false, nil, false, false, nil
    wp00.game_class, wp00.before_draw, wp00.after_draw = nil, nil, nil
    charge = {}
end

-- Requests from the game's command table that the beta does not have, or replaces with another move.
local function verdict(p, class)
    local name, from, parry = wp00.move, wp00.class, p.handling:call(WP.parry_state)
    local _, cancel = tracks(p)
    local walking = from == "cAttackToWalk"

    if walking then -- it has the rows of the move before it
        name, from = wp00.left, wp00.from
    end

    local function near(flag)
        return kit.in_window(cancel, flag, p.frame) or kit.in_window(cancel, "Pre_" .. flag, p.frame)
    end

    -- something was requested, so nothing else may take the same buttons
    if wp00.pending then
        return class ~= wp00.pending.class and "refuse" or nil
    elseif wp00.host and not wp00.host.entered and not wp00.host.standing then
        return class ~= wp00.host.class and "refuse" or nil
    end

    if from == "cParryCharge" or from == "cIdleToParryCharge" then
        local slash = class == "cParrySlash" or class == "cParrySlashForward"
        if name == "stroke_charge" and (slash or class == "cUpSlash") then
            return "refuse" -- RULES.stroke_charge starts it once its window is open
        elseif slash and boost.active then
            return "offset"
        elseif slash and name == "walk_charge" then
            return "walk_slash"
        end
    elseif (name == "hit_strong" or name == "hit_true") and wp00.host and not wp00.host.through then
        return class ~= "cTackle2" and "refuse" or nil -- the start motion cannot be let go early
    elseif from == "cSpiritCharge" and charge.full then
        if class == "cSpiritVerticalSlash" then
            return charge.over and "destruction" or "refuse"
        elseif class == "cTackle2" and charge.released then
            return "refuse"
        end
    elseif not walking and (from == "cVerticalSlash" and class == "cStrongCharge"
        or from == "cStrongVerticalSlash" and class == "cSpiritCharge") then
        return has_landed(p) and "refuse" or nil
    elseif from == "cCloseMove" and class == "cCloseSlash" then
        return parts.boost_row() and "refuse" or nil
    elseif from == "cSpiritSideSlash" and class == "cStrike" then
        return met(parry) and near("SPIRIT_CHARGE") and "refuse" or nil
    elseif from == "cGuardReaction_Tech" or from == "cGuardReaction_TechMiddle" then
        return (class == "cCharge" and near("STORNG_CHARGE") or class == "cSideSlash" and near("STRONG_SIDE_SLASH"))
            and "refuse" or nil
    end

    if SINGLES[class] and wp00.both then
        return "refuse"
    end

    if name == "offset" and met(parry) and (class == "cCharge" or class == "cSideSlash") then
        return "refuse"
    end

    return name and MOVES[name].refuse and MOVES[name].refuse[class] and "refuse" or nil
end

-- Sheathed in Focus Mode, the beta's slinger judge ignores the catch shot (Circle) while R1 and R2 or Triangle are
-- held, and the shot (R2) too when Circle or Triangle is also held (the Focus Strike buttons). Clears those presses for
-- the base game's judge and returns what it cleared.
local function hold_shots(p, work)
    if p.hunter:call(API.weapon_on) == true then
        return nil
    end

    local context = sdk.to_managed_object(work):call(WP.work_context)
    local result = context and context:call(WP.command_result)
    local presses = result and result:get_field("_CommandResultCancel")
    if not presses then
        return nil
    end

    local function held(command)
        return result:call(WP.held, command) == true
    end

    local triangle = held(HELD_TRIANGLE)
    if not held(HELD_R1) or not (held(HELD_R2) or triangle) then
        return nil
    end

    local turn = { CATCH_SHOT }

    if held(HELD_CIRCLE) or triangle then
        turn[2] = SLINGER_SHOT
    end

    local off = { bits = presses }

    for _, command in ipairs(turn) do
        if presses:call(WP.bit_on, command) == true then
            presses:call(WP.bit_set, command, false)
            table.insert(off, command)
        end
    end

    return off
end

local function give_back_shots(off)
    for _, command in ipairs(off) do
        off.bits:call(WP.bit_set, command, true)
    end
end

-- the Focus Strike from the draw: the base game's row asks for L2, R1 and Circle, the beta's for R2 as well
local DRAW_STRIKE = kit.set("cPenetrateSlash", "cPenetrateSlashHigh", "cPenetrateSlashR")
local DRAWS = kit.set("cWpOn", "cWpMoveOn")

-- The beta's Focus Strike rows of both draws register no command (cWp00WpOnPenetrateJudge and its case, beta
-- 0x5b42cb0). The base game's give L2 + R1 (AIM_SP_B) a cancel window, which hides the held R1 while the draw's window
-- is open (conflict groups, base updateCommand 0x7c220f0) and delays the Focus Strike. Skipping the registration
-- crashes the base game's case rows, so only the window is left unset (onActionChanged, base 0x7c22a50, has just
-- cleared it).
local function draw_window(controller, command)
    local p = core.player
    if not p or command ~= AIMED_R1 or kit.current ~= parts or not core.cfg.enabled then
        return false
    end

    local hunter = sdk.to_managed_object(controller):get_field("<Character>k__BackingField")
    if not hunter or hunter:get_address() ~= p.hunter:get_address() then
        return false
    end

    local category, index = core.live_action(p.hunter)
    return category ~= nil and DRAWS[classes[category * 1000 + index]] == true
end

-- Before a charge, these put back the guide id of the action before them (doExit: cWpMoveOn 0x603b940, cIdleToCharge
-- 0x60bb1f0, cWpOn 0x787de50 only before the walking charge), so a charge at level 0 does not show theirs.
local LEAD_INS = kit.set("cWpOn", "cWpMoveOn", "cIdleToCharge")

local function action_entered(hunter, action_id)
    local class = classes[sdk.get_native_field(action_id, ACTION_ID, "_Category") * 1000
        + sdk.get_native_field(action_id, ACTION_ID, "_Index")]
    local info = hunter:call(WP.prev_info)
    if not info then
        return
    end

    local walking = class == "cParryCharge" and wp00.host ~= nil and wp00.host.name == "walk_charge"

    if LEAD_INS[class] then
        wp00.before_draw, wp00.after_draw = info:call(WP.prev_id), nil
    elseif LEAD_INS[wp00.game_class] and CHARGES[class] and wp00.before_draw
        and (wp00.game_class ~= "cWpOn" or walking) then
        info:call(WP.prev_set, wp00.before_draw)
        wp00.after_draw = wp00.before_draw
    else
        wp00.after_draw = nil
    end

    wp00.game_class = class
end

-- the previous action's id the guide may write while it swaps ids
function wp00.guide_prev()
    return wp00.after_draw
end

-- ponytail: matches the beta as played, not its files. Walking with the weapon away ends the training combo in both
-- games, but not while the slinger aims (ActionIgnoreComboEndIDList). Then only the standing draw does, by the files.
local function draw_ends_combo(retval)
    local p = core.player
    local param = p and sdk.to_managed_object(retval)
    if not param or not param:get_type_definition():is_a("app.ACTION_GUIDE_PL_PARAM") then
        return
    end

    local category, index = core.live_action(p.hunter)
    if category and classes[category * 1000 + index] == "cWpMoveOn" then
        param:set_field("IsComboEnd", true)
    end
end

-- After the whetstone the beta turns on the spot before it walks if the stick is 60 degrees or more off (cWpTurn, beta
-- 0x1028aa0). The base game's table goes straight to walking.
local function turns_first(p)
    local info = p.hunter:call(WP.action_info)
    local way = not core.command(p, "AIM") and info:get_field("NextMoveSetting") == nil and kit.stick_dir(p)
    local angle = way and kit.angle_to(p, way)
    return angle and math.abs(angle) >= 60
end

local function refuse(args, field)
    local p = core.player
    if not p or kit.current ~= parts or not wp00.class or kit.not_ours(p, args[3]) then
        return
    end

    local ok, answer = pcall(function()
        local wish = sdk.to_managed_object(args[4]):get_field(field)
        if not wish or wish:get_field("_HasValue") ~= true then
            return nil
        end

        local target = wish:get_field("_Value")
        local category, index = target:get_field("_Category"), target:get_field("_Index")
        local class = classes[category * 1000 + index]

        if parts.outranked(category, index) then
            return "refuse"
        end

        if class == "cMove" and wp00.class == "cUseItemToishi" and turns_first(p) then
            local turn = data.actions.cIdleTurn
            return core.request_action(p.hunter, turn[1], turn[2]) and "refuse" or nil
        end

        -- the lead-ins from a landed slash have no row for falling
        if class == "cFall" and (wp00.move == "hit_strong" or wp00.move == "hit_true") and wp00.host
            and not wp00.host.through then
            return "refuse"
        end

        if DRAW_STRIKE[class] and not core.keep(p, "KEEP_ATTACK_SP") then
            -- the request comes from inside the game's update, wp00.class can still be the sheathed action
            local now_category, now_index = core.live_action(p.hunter)
            if now_category and DRAWS[classes[now_category * 1000 + now_index]] then
                return "refuse" -- the table's next row then starts the charge from the draw
            end
        end

        return category == 2 and class and verdict(p, class) or nil
    end)

    if not ok then
        core.fail("command table", answer)
        return
    end

    if not answer then
        return
    end

    if answer ~= "refuse" and not core.guard("follow-up", wp00.start, p, answer) then
        return
    end

    return sdk.PreHookResult.SKIP_ORIGINAL
end

-- Button guide: the id to show instead of the action's own, and optionally the id of a state on top of it (a "program
-- call", as the game does for its own moves).
wp00.guide_rules = data.guide
wp00.guide_type = core.enum("app.ACTION_GUIDE_VIEW_PARAM_TYPE", "WP00")

-- states of the game's own moves with Boost on
local BOOSTED_NAME = {
    [core.enum("app.ActionGuideID.WP00_Fixed", "WP00_CHARGE")] = "WP00_EXP_BOOST_CHARGE",
    [core.enum("app.ActionGuideID.WP00_Fixed", "WP00_STORNG_CHARGE")] = "WP00_EXP_BOOST_STORNG_CHARGE",
    [core.enum("app.ActionGuideID.WP00_Fixed", "WP00_SPIRIT_CHARGE")] = "WP00_EXP_SPIRIT_CHARGE",
    [core.enum("app.ActionGuideID.WP00_Fixed", "WP00_CHARGE_VERTICAL_SLASH")] = "WP00_EXP_BOOST_CHARGE_VERTICAL_SLASH",
    [core.enum("app.ActionGuideID.WP00_Fixed", "WP00_STRONG_VERTICAL_SLASH")] = "WP00_EXP_BOOST_STRONG_VERTICAL_SLASH",
    [core.enum("app.ActionGuideID.WP00_Fixed", "WP00_PARRY_CHARGE")] = "WP00_EXP_PARRY_CHARGE",
    [core.enum("app.ActionGuideID.WP00_Fixed", "WP00_CLOSE_MOVE")] = "WP00_EXP_CLOSE_MOVE",
    [core.enum("app.ActionGuideID.WP00_Fixed", "WP00_GUARD")] = "WP00_EXP_BOOST_GUARD",
    [core.enum("app.ActionGuideID.WP00_Fixed", "WP00_JUMP_CHARGE_VERTICAL_SLASH")] =
        "WP00_EXP_BOOST_JUMP_CHARGE_VERTICAL_SLASH",
    [core.enum("app.ActionGuideID.WP00_Fixed", "WP00_CHARGE_UP_SLASH")] = "WP00_EXP_BOOST_CHARGE_UP_SLASH",
}

-- Started with Boost on, these keep the Boost id until they end (initializeCurrentActionInfo, beta 0x1054300), with a
-- program call back to the plain id while Boost is off (doUpdateActionGuide, 0xb67ac0).
local AT_START = {
    [core.enum("app.ActionGuideID.WP00_Fixed", "WP00_CHARGE")] = "WP00_EXP_BOOST_CHARGE",
    [core.enum("app.ActionGuideID.WP00_Fixed", "WP00_PARRY_CHARGE")] = "WP00_EXP_PARRY_CHARGE",
}

-- The beta raises USE_PREV_ACTION_GUIDE_ID_IGNORE_PGCALL in all of cIdleToCharge (doUpdate 0x101fa50) and in the
-- charges of types 0, 5, 7 and 8 at level 0 (cChargeBase.doUpdate 0xcfd39a): the previous action's id, no program call.
local LEVEL_0_PREVIOUS = kit.set("cCharge", "cIdleToParryCharge", "cParryCharge")

local NO_GUIDE = core.enum("app.ActionGuideID.WP00_Fixed", "INVALID")
local SIDE_SLASH = core.enum("app.ActionGuideID.WP00_Fixed", "WP00_SPIRIT_SIDE_SLASH")
local OVERHEAD = core.enum("app.ActionGuideID.WP00_Fixed", "WP00_VERTICAL_SLASH")
local shown -- last ids returned, and the action they were for

local function guide_now(p, class, key)
    -- nil leaves it to the base game's own flag: the previous action showed its own id
    if class == "cIdleToCharge" or (LEVEL_0_PREVIOUS[class] and p.handling:get_field("_ChargeLevel") == 0) then
        return wp00.after_draw or (shown and shown.id) or nil
    end

    local ids, host = data.guide.ids, wp00.host
    local parry = WP.parry_state and p.handling:call(WP.parry_state)
    local move = host and not host.standing and host.class == class and host.move
    if move and move.guide == "INVALID" then
        return NO_GUIDE
    elseif move and move.guide then
        return ids[move.guide], move.met and met(parry) and ids[move.met] or nil
    end

    -- The beta's moving draw raises USE_PREV_ACTION_GUIDE_ID_IGNORE_PGCALL every frame (doUpdate 0xfa79f0): the guide
    -- keeps the previous action's id and shows no program call. The base game's version keeps program calls.
    if class == "cWpMoveOn" then
        return nil
    end

    -- the guide can run before the weapon update has seen the action start
    local boosted = boost.active

    if key == wp00.key then
        boosted = wp00.entry_boost == true
    end

    -- the action's own id: the current action info holds the id last shown
    local action = WP.own_guide and API.action_object and p.hunter:call(API.base_controller):call(API.action_object)
    local base = action and action:get_type_definition():is_a("app.cHunterBaseActionBase") and action:call(WP.own_guide)
    if boosted and AT_START[base] then
        return ids[AT_START[base]], not boost.active and base or nil
    end

    local info = WP.action_info and WP.guide_id and p.hunter:call(WP.action_info)
    local own = info and info:call(WP.guide_id)
    if own == SIDE_SLASH and met(parry) then
        return own, ids.WP00_EXP_SPIRIT_SIDE_SLASH_MIDDLE_SUCCESS
    end

    -- a Charged Slash has the id of the Overhead Slash
    if boost.active and own == OVERHEAD and p.handling:get_field("_ChargeLevel") ~= 0 then
        return own, ids.WP00_EXP_BOOST_CHARGE_VERTICAL_SLASH
    end

    if boost.active and BOOSTED_NAME[own] then
        return own, ids[BOOSTED_NAME[own]]
    end
end

function wp00.guide_id(p, category, index)
    if not data.guide or not wp00.class then
        return nil
    end

    local key = (category or p.category) * 1000 + (index or p.index)
    local class = classes[key]
    local guide, call = guide_now(p, class, key)
    local host = wp00.host

    if guide then
        shown = { id = guide, call = call, class = class }
    elseif host and not host.entered and not host.standing and shown and shown.class == class then
        -- the next move's carrier has not started yet, so keep the ids: the training log takes the next name from them
        return shown.id, shown.call
    elseif not host then
        shown = nil
    end

    return guide, call
end

-- Rows lit while the hunter does what they lead to: { [row's id] = ids of the actions }. The base game lights the plain
-- Charged Slash by the same two (isSelectActionGuideParamTypeClassic_Wp00, beta 0x598870, base game 0x877fde0).
wp00.guide_lit = data.guide and {
    [data.guide.ids.WP00_EXP_BOOST_CHARGE_VERTICAL_SLASH] = kit.set(
        core.enum("app.ActionGuideID.WP00_Fixed", "WP00_CHARGE"),
        core.enum("app.ActionGuideID.WP00_Fixed", "WP00_VERTICAL_SLASH")),
}

-- Rows that only show with Boost on, or only in a Boost Trigger window.
function wp00.guide_when(when)
    if when == "trigger" then
        return wp00.trigger_row == true
    end

    local boosted = boost.active and not wp00.trigger_row

    -- base game row that a Boost row replaces
    if when == "noboost" then
        return not boosted
    end

    return boosted
end

-- Training area: the three Boost combos replace the game's own while Boost is on.
wp00.combo_rules = data.combo and WP.combo_table and { table = WP.combo_table, rows = data.combo.rows }

function wp00.combo_when()
    return wp00.guide_when("boost")
end

-- the key arrays of a guide row of the Focus Strike, or nil
local function strike_rows(param)
    local guide = param and param:get_type_definition():is_a("app.ACTION_GUIDE_VIEW_PARAM")
        and param:get_field("ActionGuideID")
    if guide ~= GUIDE_STRIKE and guide ~= GUIDE_STRIKE_AIR then
        return nil
    end

    local rows = {
        { param:get_field("PadKeys"), param:get_field("PadKeyInputTypes"), STRIKE_PAD },
        { param:get_field("MkbKeys"), param:get_field("MkbKeyInputTypes"), STRIKE_MKB },
    }

    for _, row in ipairs(rows) do
        if not row[1] or not row[2] or row[1]:get_size() < 3 or row[2]:get_size() < 3 then
            return nil
        end
    end

    return rows
end

-- A Focus Strike from the draw gets the beta's keys in the guide and the training log (getCamouflageViewParam_Wp00 and
-- getCamouflageViewParamAlways_Wp00). The base game writes R1, Triangle and Circle into the same row.
local function strike_keys(param)
    local p = core.player
    local rows = strike_rows(param)
    if not rows or not p or p.hunter:call(WP.weapon_flag, DRAWN_FOCUS_STRIKE) ~= true then
        return
    end

    for _, row in ipairs(rows) do
        for i, key in ipairs(row[3]) do
            row[1]:write_dword(ELEMENTS + (i - 1) * 4, key)
            row[2]:write_dword(ELEMENTS + (i - 1) * 4, 0)
        end
    end
end

-- The base game's row holds three keys. A log line with the beta's keys draws the fourth in the slot the beta adds to
-- ui600100.gui, and plays the beta's FOUR_BTN on its key and name panels.
local function fourth_key(line, param)
    local rows = strike_rows(param)
    if not rows then
        return
    end

    for i, key in ipairs(STRIKE_PAD) do
        if rows[1][1]:read_dword(ELEMENTS + (i - 1) * 4) ~= key then
            return
        end
    end

    local icon, keys, name = line:get_field("_GuideIcon"), line:get_field("_GuideBtn"), line:get_field("_GuideText")
    local slot = keys and keys:call(API.gui_child, "PNL_ref_Key_S03")
    local plus = keys and keys:call(API.gui_child, "PNL_ref_Key_S_add_02")
    if not icon or not slot or not plus or not name then
        return
    end

    icon:call(WP.key_icon, slot, FOURTH_PAD, FOURTH_MKB, 0, 0)
    icon:call(WP.plus_icon, plus, param:get_field("MultiInputType"), true, false)
    icon:set_field("ValidInputPanelNum", 4)
    line:set_field("_DispBtnNum", 4)
    keys:call(WP.play_state, "FOUR_BTN")
    name:call(WP.play_state, "FOUR_BTN")
end

-- duplicateLogParts widens a new line by _ComHis_BtnPlusParam01_02 or _03 for its keys, and places it after the line
-- before by the same rule. The beta adds _ComHis_BtnPlusParam01_04 for four keys, which the base game lacks.
local function four_key_width(list, line)
    local lines = list:get_field("_ActionGuideLogParts")
    local count = lines and lines:call(WP.log_lines) or 0
    local before = count > 0 and lines:call(WP.log_line, count - 1)

    -- the overflow check measures a line without adding it to the list
    if before and before:get_address() == line:get_address() then
        before = count > 1 and lines:call(WP.log_line, count - 2)
    end

    if line:get_field("_DispBtnNum") == 4 then
        line:call(WP.log_size, line:call(WP.log_width) + training_log.four_keys)
    end

    local position = before and before:get_field("_DispBtnNum") == 4 and line:call(WP.log_position)
    if position then
        line:call(WP.log_place, position.x + training_log.four_keys)
    end
end

function wp00.install()
    local handling = sdk.find_type_definition("app.cHunterWp00Handling")

    local function own(this)
        local p = core.player
        return p and p.handling and kit.current == parts and core.cfg.enabled
            and sdk.to_managed_object(this):get_address() == p.handling:get_address() and p or nil
    end

    if handling and WP.update and WP.charge_rate and WP.seconds and WP.get_overheat and WP.set_overheat
        and OPTIONAL then
        local p

        sdk.hook(handling:get_method(WP.update), function(args)
            p = own(args[2])

            if p then
                core.guard("weapon update", before_update, p, p.handling)
            end
        end, function(retval)

            if p then
                core.guard("weapon update", after_update, p, p.handling)
            end

            return retval
        end)
    end

    if handling and WP.just_timing then
        local timed

        sdk.hook(handling:get_method(WP.just_timing), function(args)
            timed = boost.active and own(args[2]) ~= nil
        end, function(retval)

            local wp = timed and core.player and core.player.handling
            local kind = wp and (charge.kind or wp:get_field("_ChargeType"))
            if not wp or kind == BT_RIDE then
                return retval
            end

            -- with Boost on the last level is the fourth
            local rule = data.charge.types[kind]
            return sdk.to_ptr(wp:get_field("_ChargeTimer") >= rule.time[4] - data.charge.just_before and 1 or 0)
        end)
    end

    if WP.charge_enter then
        sdk.hook(sdk.find_type_definition("app.Wp00Action.cChargeBase"):get_method(WP.charge_enter), function(args)
            local p = core.player
            if p and kit.current == parts and core.cfg.enabled then
                core.guard("charge start", charge_enter, p, sdk.to_managed_object(args[2]))
            end
        end)
    end

    if WP.slash_enter then
        sdk.hook(sdk.find_type_definition("app.Wp00Action.cParrySlash"):get_method(WP.slash_enter), function(args)
            local p = core.player
            if p and p.handling and kit.current == parts and core.cfg.enabled then
                core.guard("slash start", slash_enter, p, sdk.to_managed_object(args[2]))
            end
        end)
    end

    -- The beta's aerial Focus Strike skips its landing check in its first update (_IsEnterFrame, beta 0x97b8c23), the
    -- base game's lands at once if the hunter still counts as landed (0x98c600e).
    if WP.fly_strike_enter and WP.fly_strike_update and WP.grounded and WP.set_grounded then
        local strike = sdk.find_type_definition("app.Wp00Action.cPenetrateSlashFly")
        local first, lifted

        local function mine(this)
            local p = core.player
            local action = p and kit.current == parts and core.cfg.enabled and action_of(p, "cPenetrateSlashFly")
            return action and action:get_address() == sdk.to_managed_object(this):get_address() and p or nil
        end

        sdk.hook(strike:get_method(WP.fly_strike_enter), function(args)
            core.guard("aerial strike", function()
                first = first or mine(args[2]) ~= nil
            end)
        end)

        sdk.hook(strike:get_method(WP.fly_strike_update), function(args)
            core.guard("aerial strike", function()
                local p = first and mine(args[2])
                if not p then
                    return
                end

                first = false

                if p.hunter:call(WP.grounded) == true then
                    lifted = p.hunter
                    lifted:call(WP.set_grounded, false)
                end
            end)
        end, function(retval)

            if lifted then
                core.guard("aerial strike", function() lifted:call(WP.set_grounded, true) end)
                lifted = nil
            end

            return retval
        end)
    end

    -- at the fourth level the beta plays the effect of tackle_glow instead
    if WP.body_effect and THIRD_LEVEL_TACKLE then
        sdk.hook(sdk.find_type_definition("app.cHunterEffect"):get_method(WP.body_effect), function(args)
            local p = core.player
            if not p or not charge.lv4 or kit.current ~= parts or not core.cfg.enabled
                or (sdk.to_int64(args[3]) & 0xFFFFFFFF) ~= THIRD_LEVEL_TACKLE then
                return
            end

            local own = p.hunter:get_field("_HunterEffect")
            if own and own:get_address() == sdk.to_managed_object(args[2]):get_address() then
                return sdk.PreHookResult.SKIP_ORIGINAL -- cTackle does not use the container it returns
            end
        end, function(retval) return retval end)
    end

    if WP.parry_result then
        sdk.hook(sdk.find_type_definition("app.btable.PlCommand.cWpParryResultCheck"):get_method(WP.parry_result),
            function(args)
                local p = core.player
                if not p or kit.current ~= parts or not core.cfg.enabled or kit.not_ours(p, args[3]) then
                    return
                end

                if wp00.awarded then
                    return sdk.PreHookResult.SKIP_ORIGINAL -- counting is all it does
                end

                wp00.awarded = true
            end, function(retval) return retval end)
    end

    if WP.root_delta and VEC3 then
        sdk.hook(sdk.find_type_definition("app.HunterCharacter"):get_method(WP.root_delta), function(args)
            local push, p = wp00.push, core.player
            if push and p and sdk.to_managed_object(args[2]):get_address() == p.hunter:get_address() then
                for axis, more in pairs(push) do
                    sdk.set_native_field(args[3], VEC3, axis, sdk.get_native_field(args[3], VEC3, axis) + more)
                end
            end
        end)
    end

    if WP.slinger_judge and WP.command_result and WP.held and WP.bit_on and WP.bit_set
        and SLINGER_SHOT and CATCH_SHOT and HELD_R1 and HELD_R2 and HELD_TRIANGLE and HELD_CIRCLE then
        local off

        sdk.hook(sdk.find_type_definition("app.btable.PlCommand.cSlingerShootJudge"):get_method(WP.slinger_judge),
            function(args)
                off = nil
                local p = core.player
                if p and kit.current == parts and core.cfg.enabled and not kit.not_ours(p, args[3]) then
                    off = core.guard("slinger", hold_shots, p, args[3])
                end
            end, function(retval)

                if off then
                    core.guard("slinger", give_back_shots, off)
                    off = nil
                end

                return retval
            end)
    end

    if WP.combo_param then
        sdk.hook(sdk.find_type_definition("app.cGUIActionGuideController"):get_method(WP.combo_param), function() end,
            function(retval)
                if kit.current == parts and core.cfg.enabled then
                    core.guard("combo end", draw_ends_combo, retval)
                end

                return retval
            end)
    end

    if WP.action_enter and WP.prev_info and WP.prev_id and WP.prev_set and ACTION_ID then
        sdk.hook(sdk.find_type_definition("app.HunterCharacter"):get_method(WP.action_enter), function(args)
            local p = core.player
            if p and kit.current == parts and core.cfg.enabled
                and sdk.to_managed_object(args[2]):get_address() == p.hunter:get_address() then
                core.guard("previous guide id", action_entered, p.hunter, args[3])
            end
        end)
    end

    -- The beta ends the lead-in from a Wide Slash early by a link data field the base game lacks. Its motion supporter does
    -- it after the command table, before the actions, and adds the frames past the end to the next motion
    -- (updateLinkedMotion beta 0x543d7e3 and 0x543d75a, called by CharacterBase.updateCore 0x543bda0).
    if WP.after_table then
        sdk.hook(sdk.find_type_definition("app.cMasterPlayerControllerEntity"):get_method(WP.after_table), function(args)
            local p, cut = core.player, data.cut_link
            if not p or not p.entity or kit.current ~= parts or not core.cfg.enabled
                or sdk.to_managed_object(args[2]):get_address() ~= p.entity:get_address() then
                return
            end

            if wp00.class == "cUpSlash" and p.bank == data.main_bank and p.motion_id == cut[1] and p.frame >= cut[2]
                and not wp00.cut then
                wp00.cut = true
                core.guard("lead-in cut", kit.set_motion, p, data.main_bank << 12 | cut[3], cut[4] + p.frame - cut[2])
            elseif wp00.class ~= "cUpSlash" then
                wp00.cut = false
            end
        end)
    end

    if WP.cancel_window and AIMED_R1 then
        sdk.hook(sdk.find_type_definition("app.cPlayerCommandController"):get_method(WP.cancel_window), function(args)
            local command = sdk.to_int64(args[3]) & 0xFFFFFFFF
            local full_body = (sdk.to_int64(args[6]) & 0xFFFFFFFF) == 0 -- 1 is the sub action's table
            if command == AIMED_R1 and full_body and core.guard("draw strike", draw_window, args[2], command) then
                return sdk.PreHookResult.SKIP_ORIGINAL
            end
        end, function(retval) return retval end)
    end

    for _, method in pairs({ WP.camouflage, WP.camouflage_always }) do
        if WP.weapon_flag and DRAWN_FOCUS_STRIKE then
            sdk.hook(sdk.find_type_definition("app.cGUIActionGuideController"):get_method(method), function() end,
                function(retval)
                    if kit.current == parts and core.cfg.enabled then
                        core.guard("guide keys", strike_keys, sdk.to_managed_object(retval))
                    end

                    return retval
                end)
        end
    end

    if WP.log_buttons and WP.key_icon and WP.play_state and API.gui_child then
        local log_parts = sdk.find_type_definition("app.cGUI600100ActionLogParts.cGUIActionGuideLogParts")
        local line, param

        sdk.hook(log_parts:get_method(WP.log_buttons), function(args)
            line, param = nil, nil

            if kit.current == parts and core.cfg.enabled then
                line, param = sdk.to_managed_object(args[2]), sdk.to_managed_object(args[3])
            end
        end, function(retval)

            if line and param then
                core.guard("training log keys", fourth_key, line, param)
            end

            line, param = nil, nil
            return retval
        end)
    end

    if WP.log_add and WP.log_lines and WP.log_line and WP.log_width and WP.log_size and WP.log_position and WP.log_place
        and training_log then
        local list

        sdk.hook(sdk.find_type_definition("app.cGUI600100ActionLogParts"):get_method(WP.log_add), function(args)
            list = sdk.to_managed_object(args[2])
        end, function(retval)

            local line = list and sdk.to_managed_object(retval)
            if line then
                core.guard("training log width", four_key_width, list, line)
            end

            list = nil
            return retval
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
end

return wp00
