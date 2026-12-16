local core = require("ascendance.core")
local boost = require("ascendance.boost")
local bracer = require("ascendance.bracer")
local sound = require("ascendance.sound")

local common = require("ascendance.data.common")

-- current: the parts of the weapon in hand (kit.new), actions: how many actions the hunter has started, run: what is to
-- run once this frame's commands are known
local kit = { current = nil, actions = 0, run = nil }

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
    cancel_open = { "app.HunterCharacter", "checkCancelMotion(app.ACTION_CANCEL_INDEX, System.Boolean)" },
    cancel_pre = { "app.HunterCharacter", "checkPreCancelMotion(app.ACTION_CANCEL_INDEX)" },
    influence = { "app.cHunterBaseActionBase", "get_SubMotionInfluence()" },
    sub_seq = { "app.HunterCharacter.cMotionSupporter", "get_Sub1BasicMotionSeq()" },
    trigger_1 = { "app.motion_track.HunterBasic", "get_ActionTrg1()" },
    sub_over = { "app.HunterCharacter.cMotionSupporter", "isMotionEnd_HunterSub(System.Int32)" },
    camera_update = { "app.cMasterPlayerControllerEntity", "requestCameraUpdate()" },
    draw_judge = { "app.btable.PlCommand.cWpOnJudge",
        "judge(app.cPlayerBTableCommandWork, app.btable.PlCommand.cOptionArg)" },
    step_judge = { "app.btable.PlCommand.cWpStepOnJudge",
        "judge(app.cPlayerBTableCommandWork, app.btable.PlCommand.cOptionArg)" },
    work_context = { "app.cPlayerBTableCommandWork", "get_HunterContext()" },
    command_result = { "app.cHunterContext", "get_CommandResult()" },
    held = { "app.cPlayerCommandResult", "checkKeepCommand(System.Int32)" },
    bit_on = { "ace.Bitset", "isOn(System.Int32)" },
    catalog = { "app.PlayerManager", "get_Catalog()" },
    global_param = { "app.cPlayerCatalogHolder", "get_GlobalParam()" },
    weapon_param = { "app.cPlayerCatalogHolder", "getWeaponActionParam(app.WeaponDef.TYPE)" },
    item_slider = { "app.cPlayerCommandController", "updateItemSlider()" },
    commands_done = { "app.cPlayerInputControllerEntity", "updatePorterCommunication()" },
    motion_over = { "app.HunterCharacter.cMotionSupporter", "isMotionEnd(System.Int32)" },
    set_frame = { "via.motion.TreeLayer", "set_Frame(System.Single)" },
    link_element = { "ace.cCharacterMotionSupporter",
        "findMotionConnectLinkElement(System.UInt32, System.UInt32, System.Single)" },
    connect_data = { "ace.cCharacterMotionSupporter", "findMotionConnectData(System.UInt32)" },
    change_param = { "ace.cCharacterMotionSupporter",
        "findChangeParamElement(ace.user_data.MotionConnect.cOneMotionData, System.UInt32, System.Single)" },
    connect = { "ace.cCharacterMotionSupporter", "get__MotionConnectSupporter()" },
    link_motion = { "ace.cMotionConnectSupporter",
        "convertMotionSetID(ace.user_data.MotionConnect.cLinkMotionElement.cLinkMotion)" },
    link_list = { "ace.user_data.MotionConnect.cLinkMotionElement", "get_LinkMotionList()" },
    link_first = { "System.Collections.Generic.List`1<ace.user_data.MotionConnect.cLinkMotionElement.cLinkMotion>",
        "get_Item(System.Int32)" },
    link_start = { "ace.user_data.MotionConnect.cLinkMotionElement.cLinkMotion", "get_StartFrame()" },
    layer_info = { "ace.cMotionLayerCoordinator`1<ace.cMotionConnectSupporter.cLayerInfo>", "get_Item(System.Int32)" },
    change_start = { "ace.user_data.MotionConnect.cChangeParamElement", "get_StartFrame()" },
    change_frames = { "ace.user_data.MotionConnect.cChangeParamElement", "get_InterpolationFrame()" },
    change_mode = { "ace.user_data.MotionConnect.cChangeParamElement", "get_InterpolationMode()" },
    change_curve = { "ace.user_data.MotionConnect.cChangeParamElement", "get_InterpolationCurve()" },
    bit_off = { "ace.Bitset", "off(System.Int32)" },
    command_reset = { "app.cPlayerCommandInput", "resetForNext()" },
    action_enter = { "app.HunterCharacter", "doBaseActionEnter(ace.ACTION_ID)" },
    toggle_dash = { "app.cMasterPlayerControllerEntity", "updateToggleDash()" },
    command_flag = { "app.HunterCharacter", "onHunterBTableCommandFlag(app.HunterDef.BTABLE_COMMAND_FLAG)" },
    body_adjust = { "app.HunterCharacter",
        "onUpperBodyAdjust(app.user_data.UpperBodyAdjust.cUpperBodyAdjustParamSet)" },
    world_blend = { "app.mcHunterMotFilterWorldBlend",
        "requestActive(app.HunterDef.MOT_WORLD_BLEND_LAYER, app.cMotionWorldBlendFilterParam)" },
    joint_list_new = { "System.Collections.Generic.List`1<app.cMotionWorldBlendFilterParam.JointParamInfo>",
        ".ctor()" },
    joint_list_add = { "System.Collections.Generic.List`1<app.cMotionWorldBlendFilterParam.JointParamInfo>",
        "Add(app.cMotionWorldBlendFilterParam.JointParamInfo)" },
    sheathe_judge = { "app.btable.PlCommand.cWpOffJudge",
        "judge(app.cPlayerBTableCommandWork, app.btable.PlCommand.cOptionArg)" },
    item_judge = { "app.btable.PlCommand.cWpUseItemJudge",
        "judge(app.cPlayerBTableCommandWork, app.btable.PlCommand.cOptionArg)" },
    info_holder = { "app.HunterCharacter", "get_HunterInfoHolder()" },
    forced_move = { "app.HunterCharacter.cForceMoveTargetInfo", "get_IsActive()" },
    sand_peak = { "app.HunterCharacter", "checkInGroundPeak()" },
    hunter_flag = { "app.HunterCharacter", "checkHunterContinueFlag(app.HunterDef.CONTINUE_FLAG)" },
    stand_state = { "app.CharacterBase", "get_StandState()" },
    character_flag = { "app.CharacterBase", "checkContinueFlag(app.CharacterDef.CONTINUE_FLAG)" },
    item_success = { "app.btable.PlCommand.cWpUseItemJudgeCase",
        "success(app.cPlayerBTableCommandWork, app.btable.PlCommand.cUseItemJudgeCaseArg)" },
    any_item_judge = { "app.btable.PlCommand.cUseItemJudge",
        "judge(app.cPlayerBTableCommandWork, app.btable.PlCommand.cOptionArg)" },
    weapon_flag = { "app.HunterCharacter", "checkWeaponContinueFlag(app.WeaponDef.CONTINUE_FLAG)" },
    slinger_ammo = { "app.HunterCharacter", "get_SlingerAmmo()" },
    ammo_type = { "app.cSlingerAmmo", "get_AmmoType()" },
    ammo_count = { "app.cSlingerAmmo", "get_AmmoNum()" },
    ammo_emote = { "app.cSlingerAmmo", "isExEmote00Slinger()" },
    item_type = { "app.HunterItemActionTable", "getItemActionTypeFromItemID(app.ItemDef.ID)" },
    item_status = { "app.GUIManager", "getActiveItemStatus(app.ItemDef.ID)" },
    set_item = { "app.HunterCharacter", "set_UsedItemID(app.ItemDef.ID)" },
    set_other_item = { "app.HunterCharacter", "set_OverWriteUsedItemID(app.ItemDef.ID)" },
    mark_value = { "app.cHunterActionArg", "setMarkedValue(System.Int32, System.Int32)" },
    no_pickup = { "app.HunterCharacter", "requestGiveUpRidePorter()" },
    aim_command = { "app.cMasterPlayerControllerEntity", "updateAimCommand()" },
    add_input = { "app.cLaggedKey", "addInput(System.Boolean, System.Boolean, System.Boolean)" },
    riding = { "app.HunterCharacter", "get_IsPorterRiding()" },
    jacked = { "app.cPlayerModuleNpcJack", "get_IsJacking()" },
    command_index = { "app.cPlayerCommandController", "getCancelIndex(System.Int32, System.Int32)" },
    player_context = { "app.cPlayerContext", "get_IsInBaseCamp()" }, -- unused, lets lua_check see the type's fields
    sharpness_use = { "app.cHunterWeaponHandlingBase", "consumeKireajiFromAttack(app.HitInfo)" },
    hit_damage = { "app.HitInfo", "get_DamageData()" },
    hit_target = { "app.HitInfo", "get_DamageOwner()" },
    component = { "via.GameObject", "getComponent(System.Type)" },
    enemy_em = { "app.cEnemyContextHolder", "get_Em()" },
    is_zako = { "app.cEnemyContext", "get_IsZako()" },
    sharpness = { "app.cWeaponKireaji", "get_CurrentValue()" }, -- unused, lets lua_check see the type's fields
}

local FRONT = core.enum("ace.AceUtil.DIR4_FBLR", "F")
local SUB_ACTION_WAIT = 0.166 -- seconds, HunterCharacter.changeActionRequest (beta 0x6179e2, base 0x86609c4)
local DRAW_PRESS = core.enum("app.PlayerCommand.TYPE", "WEAPON_ON")
local MOVING_DRAW_PRESS = core.enum("app.PlayerCommand.TYPE", "WEAPON_MOVE_ON")
local CIRCLE = core.enum("app.PlayerCommand.TYPE", "ATTACK_01")
local HELD_R1 = core.enum("app.PlayerCommand.TYPE", "KEEP_ATTACK_SP_B")

local DASH_SHEATHES = {
    core.enum("app.PlayerCommand.TYPE", "WEAPON_OFF_DASH"),
    core.enum("app.PlayerCommand.TYPE", "WEAPON_MOVE_OFF_DASH"),
}

local DASH_SHEATHE = 3 -- the judge's results from here on are the dash sheathes (cWpOffJudge.RESULT DASH_NEUTRAL)
local SHEATHE_REQUEST = core.enum("app.WeaponDef.CONTINUE_FLAG", "REQUEST_WP_OFF")
local AIM_BASE = core.enum("app.HunterDef.BTABLE_COMMAND_FLAG", "WP_AIM_BASE_ACTION")
local AIM_SUB = core.enum("app.HunterDef.BTABLE_COMMAND_FLAG", "WP_AIM_SUB_ACTION")
local BLEND_SUB_0 = core.enum("app.HunterDef.MOT_WORLD_BLEND_LAYER", "SUB_0")
local LAYER_SUB = core.enum("app.AppActionDef.LAYER", "SUB")
local ACTION_ID = sdk.find_type_definition("ace.ACTION_ID")
local LAG_TIME = 0x30 -- cLaggedKey.LagParam._LagTime
local MOUSE_STYLE = core.enum("app.InputDef.DEVICE_STYLE", "MOUSE_KEYBOARD")
local MONGOLIAN_STYLE = core.enum("app.InputDef.DEVICE_STYLE", "MONGOLIAN")
local SWORD_AND_SHIELD = core.enum("app.WeaponDef.TYPE", "SHORT_SWORD")
local GREAT_SWORD = core.enum("app.WeaponDef.TYPE", "LONG_SWORD")
local LONG_SWORD = core.enum("app.WeaponDef.TYPE", "TACHI")
local INSECT_GLAIVE = core.enum("app.WeaponDef.TYPE", "ROD")
local HEAVY_BOWGUN = core.enum("app.WeaponDef.TYPE", "HEAVY_BOWGUN")
local LIGHT_BOWGUN = core.enum("app.WeaponDef.TYPE", "LIGHT_BOWGUN")
local KEY_ATTACK_00 = core.enum("app.PlayerKey.PAD", "ATTACK_00")
local KEY_ATTACK_01 = core.enum("app.PlayerKey.PAD", "ATTACK_01")
local KEY_ATTACK_SP = core.enum("app.PlayerKey.PAD", "ATTACK_SP")
local KEY_ATTACK_SP_B = core.enum("app.PlayerKey.PAD", "ATTACK_SP_B")
local KEY_DODGE = core.enum("app.PlayerKey.PAD", "DODGE")
local KEY_AIM = core.enum("app.PlayerKey.PAD", "AIM")
local KEY_WEAPON_SP_ON = core.enum("app.PlayerKey.PAD", "WEAPON_SP_ON")
local KEY_WEAPON_OFF = core.enum("app.PlayerKey.PAD", "WEAPON_OFF")
local KEY_DASH = core.enum("app.PlayerKey.PAD", "DASH")
local KEY_SIT = core.enum("app.PlayerKey.PAD", "SIT")
local KEY_CAMERA_LOCK = core.enum("app.PlayerKey.PAD", "CAMERA_LOCK_CHANGE")
local KEY_SLINGER = core.enum("app.PlayerKey.PAD", "SLINGER_SHOOT")
local KEY_DRAWN_SLINGER = core.enum("app.PlayerKey.PAD", "WP_ON_SLINGER_SHOOT")
local MKB_DRAW = core.enum("app.PlayerKey.MKB", "WEAPON_ON")

local MKB_BOOST_ACTION = { -- the keys the Boost Action key presses with mouse and keyboard
    attack_00 = core.enum("app.PlayerKey.MKB", "ATTACK_00"),
    draw = MKB_DRAW,
    attack_01 = core.enum("app.PlayerKey.MKB", "ATTACK_01"),
    attack_sp_b = core.enum("app.PlayerKey.MKB", "ATTACK_SP_B"),
}

local MASKED = { -- commands the beta resets after a Boost on (applyButtonMaskForCharacter)
    core.enum("app.PlayerCommand.TYPE", "WP_ON_SLINGER_SHOOT"),
    core.enum("app.PlayerCommand.TYPE", "WEAPON_OFF_DASH"),
    core.enum("app.PlayerCommand.TYPE", "WEAPON_MOVE_OFF_DASH"),
}

-- The base game's commands after L3 + R3 in the beta's conflict group 5. The lock-on has its own rule, see kit.lock_on.
-- WP_ON_ACTIVE_SKILL is in the group too, but updateCommand reaches it earlier through group 0.
local BELOW_TOGGLE = {
    core.enum("app.PlayerCommand.TYPE", "WP_ON_SLINGER_SHOOT"),
    core.enum("app.PlayerCommand.TYPE", "AIM_ATTACK_00_SP_B"),
    core.enum("app.PlayerCommand.TYPE", "AIM_ATTACK_01_SP_B"),
    core.enum("app.PlayerCommand.TYPE", "KEEP_ATTACK_SP_SP_B"),
    core.enum("app.PlayerCommand.TYPE", "AIM_SP_B"),
    core.enum("app.PlayerCommand.TYPE", "KEEP_AIM_SP_B"),
    core.enum("app.PlayerCommand.TYPE", "ATTACK_SP_B"),
    core.enum("app.PlayerCommand.TYPE", "KEEP_ATTACK_SP_B"),
    core.enum("app.PlayerCommand.TYPE", "WEAPON_OFF_DASH"),
    core.enum("app.PlayerCommand.TYPE", "WEAPON_MOVE_OFF_DASH"),
}

-- Below BOOST_ACTION_SINGLE in the beta's conflict groups (playercommandlist). The lock-on has its own rule (lock_on).
local BELOW_CHORD = {}

for _, name in ipairs({ "WP_ON_ACTIVE_SKILL", "ATTACK_SP_00_01", "ATTACK_SP_02", "DODGE_ATTACK_03", "DODGE_NEUTRAL",
    "SQUAT", "DODGE_FRONT", "DODGE_BACK", "DODGE_LEFT", "DODGE_RIGHT", "DODGE", "WEAPON_MOVE_OFF", "WEAPON_OFF",
    "WEAPON_SP_ON", "ATTACK_SP_00", "ATTACK_SP_01", "AIM_SP", "KEEP_AIM_SP", "ATTACK_SP_NAUTRAL", "ATTACK_SP_FRONT",
    "ATTACK_SP_BACK", "ATTACK_SP_LEFT", "ATTACK_SP_RIGHT", "ATTACK_SP_LSTICK", "ATTACK_SP", "ATTACK_00_01_FRONT",
    "ATTACK_00_01_LSTICK", "ATTACK_00_01", "ATTACK_00_NAUTRAL", "ATTACK_00_FRONT", "ATTACK_00_BACK", "ATTACK_00_LEFT",
    "ATTACK_00_RIGHT", "ATTACK_00_LSTICK", "ATTACK_00", "ATTACK_00_DELAY", "ATTACK_01_NAUTRAL", "ATTACK_01_FRONT",
    "ATTACK_01_BACK", "ATTACK_01_LEFT", "ATTACK_01_RIGHT", "ATTACK_01_LSTICK", "ATTACK_01", "ATTACK_01_DELAY",
    "WP_ON_SLINGER_SHOOT", "AIM_ATTACK_00_SP_B", "AIM_ATTACK_01_SP_B", "KEEP_ATTACK_SP_SP_B", "AIM_SP_B",
    "KEEP_AIM_SP_B", "ATTACK_SP_B", "KEEP_ATTACK_SP_B", "WEAPON_MOVE_OFF_DASH", "WEAPON_OFF_DASH" }) do
    BELOW_CHORD[#BELOW_CHORD + 1] = core.enum("app.PlayerCommand.TYPE", name)
end

local BELOW_PAIR = { -- below ATTACK_00_01, see kit.pair_hides
    core.enum("app.PlayerCommand.TYPE", "ATTACK_00"),
    core.enum("app.PlayerCommand.TYPE", "ATTACK_00_DELAY"),
    core.enum("app.PlayerCommand.TYPE", "ATTACK_01"),
    core.enum("app.PlayerCommand.TYPE", "ATTACK_01_DELAY"),
}

-- The drawn slinger leads these in the beta's conflict group (playercommandlist group 5), the base game has it in none
local DRAWN_SLINGER = core.enum("app.PlayerCommand.TYPE", "WP_ON_SLINGER_SHOOT")
local BELOW_SLINGER = {}

for _, name in ipairs({ "AIM_ATTACK_00_SP_B", "AIM_ATTACK_01_SP_B", "KEEP_ATTACK_SP_SP_B", "AIM_SP_B", "KEEP_AIM_SP_B",
    "ATTACK_SP_B", "KEEP_ATTACK_SP_B", "WEAPON_MOVE_OFF_DASH", "WEAPON_OFF_DASH" }) do
    BELOW_SLINGER[#BELOW_SLINGER + 1] = core.enum("app.PlayerCommand.TYPE", name)
end

-- { index = true, ... } of the common sub actions with these names
local function sub_actions(...)
    local out = {}

    for _, name in ipairs({ ... }) do
        local index = core.enum("app.PlayerCommonSubAction.ID", name)
        if index then
            out[index] = true
        end
    end

    return out
end

-- Sub actions whose command table has the sheathed Boost rows (beta CommonSub 0x41d080, compiled code): on foot
-- table_d7afa8b3, with Boost on and off, on the Seikret table_1d797c28, with Boost on only.
local FOOT_ROWS = sub_actions("RootStand", "RootAir", "ITEM_PICK", "MINING_PICK", "GASAGOSO_PICK", "GASAGOSO_ALOE_L",
    "GASAGOSO_PICKEL", "GASAGOSO_QUEEN", "GASAGOSO_RELIC", "GASAGOSO_RAFFLESIA", "GASAGOSO_OIL", "GASAGOSO_CORDYCEPS",
    "KNIFE_CUT", "USE_DRINK_ITEM", "NO_USE_DRINK_ITEM", "USE_TABLET_ITEM", "NO_USE_TABLET_ITEM", "EatMeat",
    "USE_POWDER_ITEM", "USE_THROW_ITEM", "CLOSE_NOTEBOOK", "MAYDAY", "END_ITEM_FISHING_ROD", "DAMAGE_STUN_END")

local RIDE_ROWS = sub_actions("RootPorterRide", "ROOT_PORTER_RIDE_SPLINT", "ROOT_PORTER_RIDE_STEP", "PORTER_RIDE_START",
    "PORTER_RIDE_AVOID_SIDE", "PORTER_RIDE_CLOSE_NOTEBOOK", "PORTER_RIDE_USE_THROW_ITEM",
    "PORTER_RIDE_WEAPON_CHANGE", "PORTER_RIDE_ITEM_REPLENISH_END", "PORTER_RIDE_ITEM_PICK",
    "PORTER_RIDE_POP_ACTIVATE", "PORTER_RIDE_MINING_PICK_UP", "PORTER_RIDE_BONE_PICK_UP",
    "PORTER_RIDE_USE_ITEM_TOISHI", "PORTER_RIDE_SOUGANKYOU_END", "QUEST_CLEAR_GESTURE", "GESTURE")

-- The root sub actions among them. A gesture goes on when the hunter changes from one to another of its own.
local ROOTS = {
    foot = sub_actions("RootStand", "RootAir"),
    ride = sub_actions("RootPorterRide", "ROOT_PORTER_RIDE_SPLINT", "ROOT_PORTER_RIDE_STEP"),
}

-- Base actions that do not end the sub action when they start (HunterCharacter.doBaseActionEnter, beta 0x85de8d).
local GOES_ON = {}

for _, name in ipairs({ "REDUCE_1", "REDUCE_2", "REDUCE_3", "REDUCE_DAMAGE", "NONE" }) do
    GOES_ON[core.enum("app.HunterDef.SUB_MOTION_INFLUENCE", name) or -1] = true
end

-- The cancel index of those rows. On foot the beta's is 48 with the group All_IgnoreBaseMove: the base game has no 48,
-- so its last, unused one stands in. On the Seikret none is set, which reads as index 0 (IDLE) without a group.
-- `draw`: the beta's HunterCommonCancel.CancelIndex_WpOn (static 0x15f3ac38), which the base game lacks.
local cancel_indexes

local function cancel_index(row)
    if not cancel_indexes then
        local type = sdk.find_type_definition("app.ACTION_CANCEL_INDEX")
        local foot, ride = ValueType.new(type), ValueType.new(type)
        local group = core.enum("app.motion_track.HunterCommonCancel.GROUP_BIT", "All_IgnoreBaseMove")
        foot:set_field("_CancelIndex", core.enum("app.motion_track.HunterCancelBase", "MaxFlagNum") - 1)
        foot:set_field("_GroupBit", group)

        local wp_on = core.enum("app.motion_track.HunterCommonCancel.TYPE", "WP_ON")
        local draw = wp_on ~= nil and ValueType.new(type)

        if draw then
            draw:set_field("_CancelIndex", wp_on)
            draw:set_field("_GroupBit", group)
        end

        cancel_indexes = { foot = foot, ride = ride, draw = draw }
    end

    return cancel_indexes[row]
end

-- A cancel index of the game by the name of its constant: whether its pre-cancel and its cancel window are open.
local weapon_indexes = {}

local function game_window(p, name)
    local index = weapon_indexes[name]

    if not index then
        local constant = sdk.find_type_definition("app.motion_track.WpCancelBase"):get_field(name):get_data(nil)
        index = ValueType.new(sdk.find_type_definition("app.ACTION_CANCEL_INDEX"))

        for _, field in ipairs({ "_ActionLayer", "_CancelIndex", "_MotionSequenceID", "_GroupBit" }) do
            index:set_field(field, constant:get_field(field))
        end

        weapon_indexes[name] = index
    end

    return p.hunter:call(API.cancel_pre, index) == true, p.hunter:call(API.cancel_open, index, false) == true
end

local function base_action(p)
    local action = p.hunter:call(core.API.base_controller):call(core.API.action_object)
    return action and action:get_type_definition():is_a("app.cHunterBaseActionBase") and action or nil
end

-- Sub actions by category * 1000 + index. The beta starts a drawn Boost gesture from the empty ones and from aiming.
local SUB_EMPTY = { [0] = true, [1] = true, [1000] = true, [1001] = true } -- [1]: the one of the sheathes
local SUB_AIM = { [1009] = true, [1010] = true, [1011] = true } -- cAimStart, cAimRoot, cAimEnd

-- The hunter's current sub action, nil for an empty one.
local function sub_action(p)
    local category, index = core.live_action(p.hunter, true)
    local key = category and category * 1000 + index
    return key and key >= 0 and not SUB_EMPTY[key] and key or nil
end

-- The catalog's app.user_data.PlayerGlobalParam, and the catalog.
local function global_param()
    local players = sdk.get_managed_singleton("app.PlayerManager")
    local catalog = players and players:call(API.catalog)
    local global = catalog and catalog:call(API.global_param)
    return global and global:get_type_definition():is_a("app.user_data.PlayerGlobalParam") and global or nil, catalog
end

-- Pre-cancel and cancel window `name` at `frame`.
function kit.window(cancel, name, frame)
    return kit.in_window(cancel, "Pre_" .. name, frame), kit.in_window(cancel, name, frame)
end

-- { name = true, ... }
function kit.set(...)
    local out = {}

    for _, name in ipairs({ ... }) do
        out[name] = true
    end

    return out
end

-- `filters`: the sequence filters that are on (bit + 32 * page), for windows of tracks behind them. Without it only
-- BoostEnabled counts.
function kit.in_window(windows, flag, frame, filters)
    local list = windows and windows[flag]
    if not list then
        return false
    end

    for _, w in ipairs(list) do
        if frame >= w[1] and frame <= w[2]
            and (w.when == nil and w.unless == nil or core.met(w, filters or { [kit.BOOSTED] = boost.active })) then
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

-- WpCommon_MotSeqFilter.BoostEnabled of the beta, drawn or sheathed (applyMotionFilter, beta 0x19286f)
kit.BOOSTED = 26

function kit.boost_filters(p)
    if boost.active then
        for page = 0, 2 do
            kit.filter(p, kit.BOOSTED, page)
        end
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

    amount = amount or common.armor_rate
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

-- The command result of a table command's first argument: on(command) for this frame's presses, and the result.
-- `accepted`: only the presses whose cancel window is open.
function kit.commands(work, accepted)
    local context = sdk.to_managed_object(work):call(API.work_context)
    local result = context and context:call(API.command_result)
    local now = result and result:get_field(accepted and "_CommandResultCancel" or "_CommandResultNormal")

    return function(command)
        return now ~= nil and now:call(API.bit_on, command) == true
    end, result
end

function kit.mark(p, at, upcoming)
    local context = API.context and p.hunter:call(API.context)
    local arg = context and (upcoming and API.next_arg and context:call(API.next_arg)
        or API.action_arg and context:call(API.action_arg))
    if arg and API.mark then
        arg:call(API.mark, at)
    end
end

-- Stick direction in world space of this frame, nil without stick input.
function kit.stick_dir(p)
    local input = p.hunter:call(API.context):call(API.command_result)
    return input:get_field("_IsEnableLStick") == true and input:get_field("_InputWorldDir") or nil
end

-- Signed angle in degrees from the hunter's facing (or `from`) to `way`, on the ground plane. Positive is the beta's
-- turn state L, negative is R.
function kit.angle_to(p, way, from)
    local forward = from or (API.object and p.hunter:call(API.object):call(API.transform):call(API.forward))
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

local queued = { actions = {}, handling = {} } -- what the rules leave to the hunter's update

local function queue(stage, fn)
    if kit.deciding then
        table.insert(queued[stage], fn)
    else
        fn()
    end
end

-- Runs `fn` after the actions' update, or now outside the rules. The beta does it there, after the command table, so the
-- table sees it in the next frame.
function kit.in_update(fn)
    queue("actions", fn)
end

-- The same for the weapon's updateBoost, which comes after the actions' update and before its doUpdate (beta 0x2df394).
function kit.in_handling(fn)
    queue("handling", fn)
end

-- A Boost gesture starts, by its sub action's doEnter (beta 0x5cb66a9).
local function gesture_started(on)
    kit.in_update(function()
        boost.gesture_started(on)
    end)
end

local function run(stage)
    local list = queued[stage]
    queued[stage] = {}

    for _, fn in ipairs(list) do
        fn()
    end
end

-- From the weapons' update hooks, and after the motions where that did not run. `stage`: "actions" or "handling", both
-- if nil. Call it after the requests of the hook: the bracer opens on a request before the motions.
function kit.updated(stage)
    if stage ~= "handling" then
        run("actions")
    end

    if stage ~= "actions" then
        run("handling")
    end

    core.guard("bracer motion", bracer.switched)
end

-- Boost on with the chord. If Boost is already on, this spends gauge to extend it. The effect restarts either way. The
-- gestures and the Boost on in an action turn it on in the hunter's update (cBoostOnOffSubBase.doUpdate beta 0xe57bfd,
-- updateBoostOnInAction 0x2df88e).
function kit.switch_on(quiet)
    kit.in_update(function()
        boost.request("BOOST", quiet)
        bracer.reignite()
    end)
end

function kit.aiming(p) -- Focus Mode
    return API.is_aim ~= nil and API.context ~= nil and p.hunter:call(API.context):call(API.is_aim) == true
end

-- Sub layer motions start the way the game starts them (startLinkedMotion_HunterSubActionCore), but by motion id. Set
-- any other way, they freeze. NO_GROUP: the blend customizer skips the layer and does not put a group's motion back.
local NO_GROUP = 0xFFFFFFFF
local SUB_MOTION = core.enum("app.HunterDef.MINI_COMPONENT_AFTER_ACTION", "SUB_MOTION")

-- same mapping as mcSubMotionWatcher.convertMotionLayerIndex
local function layer_index(sub, add)
    return sub + (add and 8 or 3)
end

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
    return p.motion:call(core.API.layer, layer_index(sub, add))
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

-- The check the game's own actions make: the base layer's motion has reached its _MotionEnd key or its last frame.
function kit.motion_over(p)
    return p.hunter:call(API.hunter_motion):call(API.motion_over, 0) == true
end

-- The beta's gestures end in their own update at the end of the motion, which shows its last frame once more, and the
-- next action starts in the frame after (cBoostOnOff.doUpdate 0x69a899c, cActionEndToRequestAction 0x13105f0). A carrier
-- that answers the end in its own update (base cIdle.doUpdate 0x9f2b4e8) is kept from seeing it by stepping the frame back
-- by half of what this update adds, so the motion update comes back to the last frame. Returns false and changes nothing
-- where the layer still reports the end. seconds: the hunter's time of this update.
function kit.hold_last_frame(p, seconds)
    local frame = p.layer:call(core.API.layer_frame)
    local back = math.min(frame, (seconds or 0) * 30)
    if not API.set_frame or back <= 0 then
        return false
    end

    p.layer:call(API.set_frame, frame - back)

    if kit.motion_over(p) then
        p.layer:call(API.set_frame, frame)
        return false
    end

    return true
end

-- What the game notes about the base layer's link motion.
local function link_state(supporter)
    local work = supporter:call(API.connect):get_field("_LayerCoordinator"):call(API.layer_info, 0)
        :get_field("<LinkCtrlWork>k__BackingField")
    return work:get_type_definition():is_a("ace.cMotionConnectSupporter.cLinkControlWork") and work
end

-- True while a link motion plays on the base layer, before the motion that was asked for.
function kit.linking(p)
    return link_state(p.hunter:call(API.hunter_motion)):get_field("_LinkElement") ~= nil
end

-- The same as set_motion after `from` = { id, frame }, with the link motion and the blend the beta's connect data has from
-- there. For an action whose doEnter has just set a motion of its own, which nobody has seen yet.
function kit.set_motion_after(p, id, from)
    local supporter = p.hunter:call(API.hunter_motion)
    local link = supporter:call(API.link_element, id, from.id, from.frame)
    local step = link and link:call(API.link_list):call(API.link_first, 0)
    local first = step and supporter:call(API.connect):call(API.link_motion, step) or id

    local one = supporter:call(API.connect_data, first)
    local change = one and supporter:call(API.change_param, one, from.id, from.frame)
    local detail = ValueType.new(DETAIL)

    if change then
        local start = step and step:call(API.link_start) or -1

        detail = kit.motion_detail({
            start = start >= 0 and start or change:call(API.change_start),
            frames = change:call(API.change_frames),
            mode = change:call(API.change_mode),
            curve = change:call(API.change_curve),
        })
    end

    supporter:call(API.set_motion_ex, first, detail, 0)

    if step then -- what startLinkedMotion notes (base game 0x809bab0); the game goes on to `id` when the link is over
        local work = link_state(supporter)
        work:set_field("_FromMotionSetID", from.id)
        work:set_field("_TargetMotionSetID", id)
        work:set_field("_CurrentIndex", 0)
        work:set_field("_LinkElement", link)
    end
end

-- o: add (additive), moving (blend rate while moving), speed (how fast it gets there), forced (full blend from the
-- first frame), connect (connect data), start (start frame), observe (the game ends it when the base action
-- changes), special (blend rate while an idle variety motion plays)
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

        for field, value in pairs({
            _MotionGroupSetID = NO_GROUP,
            _LinkMotionSetIDList = linked,
            _BaseBlendRate = 1.0,
            _FadeOutFrame = c.fade_out or 0,
            _FadeInFrame = c.fade_in or 0,
            _ToEmptyFrame = c.to_empty or 10,
            _OverwriteDir = -1,
        }) do

            info:set_field(field, value)
        end

        local blend_rates = sdk.create_instance("app.HUNTER_MOVING_BLEND_RATE"):add_ref()
        blend_rates:call(API.rates_new, o.moving)
        local custom = sdk.create_instance("app.cHunterSubMotionWatcherCustomizer.cRegisterInfo"):add_ref()

        for field, value in pairs({
            BlendRate = 1.0,
            BlendRateMoveSpeed = o.speed,
            MovingBlendRate = blend_rates,
            NormalMotionGroupSetID = NO_GROUP,
            ObserveActionChange = o.observe == true,
            BlendZeroStartWhenMotionEmpty = true,
            UseForcedStartBlendRate = o.forced == true,
            OverwriteForcedStartBlendRate = 1.0,
            MotEndNotToEmpty = false,
            OverwriteDir = -1,
            BlendMode = mode,
        }) do

            custom:set_field(field, value)
        end

        if o.special then -- SpecialIdleBlendRate, a Nullable
            custom:write_byte(0x30, 1)
            custom:write_float(0x34, o.special)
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
            supporter:call(API.set_motion_ex, id, kit.motion_detail(c, o.start), layer_index(sub, o.add))
        else
            supporter:call(API.set_motion, id, layer_index(sub, o.add))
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
        supporter:call(API.set_motion, bank << 12 | motion, layer_index(sub, add))
    end
end

-- The sub layer plays this motion and has reached its end.
function kit.sub_over(p, sub, bank, motion)
    local layer = kit.sub_layer(p, sub)
    return layer and layer:call(core.API.layer_bank) == bank and layer:call(core.API.layer_motion) == motion
        and p.hunter:call(API.hunter_motion):call(API.sub_over, sub) == true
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

-- One update of an L3 + R3 press. The same as step_press, except that the report of a pair stays on
-- (cPlayerCommandChecker_2Trigger.success, beta 0x11525b0). Returns the command's Normal and Cancel result, and if it
-- is over.
local function step_toggle(press, section, reported)
    if press.section == 0 then
        return reported, false, reported
    elseif press.section == 2 then
        if not reported or not press.moved or section == 2 then
            return reported, reported, reported
        elseif section == 0 then
            return true, false, true
        end

        press.section, press.done = 1, true
        return false, false, false
    end

    if section == 2 then
        press.opened = true
        local taken = reported or press.done == true
        return taken, taken, taken
    elseif section == 0 and press.moved then
        return true, false, true
    elseif not reported then
        return false, false, section == 0 and not press.opened
    end

    press.done = true
    return true, press.opened == true, press.opened == true
end

local toggle_from -- when the first pad button of the Boost on chord went down

-- L3 + R3 or the key. The second button has to go down within the first one's delay
-- (cPlayerCommandChecker_2Trigger.push, beta 0x5491c40).
local function toggle_pressed()
    local pad = core.cfg.pad_boost_toggle or 0

    if not core.pressed("boost_toggle") then
        return false
    elseif pad == 0 or (core.buttons or 0) & pad ~= pad then
        return true
    end

    local since = os.clock() - (toggle_from or os.clock())
    return since == 0 or since < (kit.boost_lag or 0)
end

-- The world blend of the gestures' upper body layer, made once per weapon from its table { fade, joints }.
local JOINTS = "System.Collections.Generic.List`1<app.cMotionWorldBlendFilterParam.JointParamInfo>"
local blends = {}

local function world_blend(values)
    if not blends[values] then
        local list = sdk.create_instance(JOINTS):add_ref()
        list:call(API.joint_list_new)

        for _, joint in ipairs(values.joints) do
            local hash = sdk.create_instance("ace.cJointHash"):add_ref()
            hash:set_field("_Hash", joint[1])
            local info = sdk.create_instance("app.cMotionWorldBlendFilterParam.JointParamInfo"):add_ref()
            info:set_field("_JointHash", hash)
            info:set_field("_BlendRate", joint[2])
            list:call(API.joint_list_add, info)
        end

        local param = sdk.create_instance("app.cMotionWorldBlendFilterParam"):add_ref()
        param:set_field("_JointData", list)
        param:set_field("_FadeOutSpeed", values.fade)
        blends[values] = param
    end

    return blends[values]
end

-- Commands whose presses the script keeps for a window: the button, the second button of a pair, the held one. `as` is
-- the base game's command on the same button. `new` ones the base game does not have.
local PRESSES = {
    ATTACK_00 = { KEY_ATTACK_00 },
    ATTACK_00_DELAY = { KEY_ATTACK_00, as = "ATTACK_00" },
    ATTACK_01 = { KEY_ATTACK_01 },
    ATTACK_01_DELAY = { KEY_ATTACK_01, as = "ATTACK_01" },
    ATTACK_00_01 = { KEY_ATTACK_00, KEY_ATTACK_01 },
    ATTACK_SP = { KEY_ATTACK_SP },
    ATTACK_SP_00 = { KEY_ATTACK_00, held = KEY_ATTACK_SP },
    ATTACK_SP_02 = { KEY_DODGE, held = KEY_ATTACK_SP },
    AIM_SP_B = { KEY_ATTACK_SP_B, held = KEY_AIM },
    DODGE = { KEY_DODGE },
    WEAPON_OFF = { KEY_WEAPON_OFF },
    WEAPON_MOVE_OFF = { KEY_WEAPON_OFF },
    WEAPON_OFF_DASH = { KEY_DASH },
    WEAPON_MOVE_OFF_DASH = { KEY_DASH },
    WP_ON_SLINGER_SHOOT = { KEY_DRAWN_SLINGER },
    BOOST_ACTION_SINGLE = { KEY_ATTACK_00, KEY_ATTACK_01, held = KEY_ATTACK_SP_B, new = true },
    BOOST_GUARD = { KEY_ATTACK_SP_B, held = KEY_ATTACK_SP, new = true },
}

-- From this frame's command update, by command: `pushed` when the buttons went down, `waiting` while a key's delay runs,
-- `reported` (new commands only) when it is over.
local presses = { now = {}, next = {}, started = {}, entered = false }
local NOTHING = {}

function kit.press(command)
    return presses.now[command] or NOTHING
end

-- One update of a kept press, like cPlayerCommandInput.updateSuccess (base game 0x97044e0). `section` is 2 in the
-- cancel window, 1 in the pre-cancel window, else 0. Returns true when the move starts and false to drop the press.
local function step_press(press, section, reported, waiting)
    if not reported and not waiting and not press.done then
        return false -- another command took the buttons
    end

    if press.section == 2 then
        if not reported then
            return nil
        elseif not press.moved or section == 2 then
            return true -- also if the window has closed since the press
        elseif section == 0 then
            return false
        end

        press.section, press.done = 1, true
        return nil
    end

    if section == 0 and (press.moved or not press.opened) then
        return false
    elseif (section == 2 and (reported or press.done)) or (reported and press.opened) then
        return true
    end

    press.opened = press.opened or section == 2
    press.done = press.done or reported
    return nil
end

-- frame, timer, on: the beta's hunter flags WP_ON_SLINGER_SHOOT_DISABLE and WEAPON_MOVE_OFF_DISABLE, raised by a Boost
-- action or gesture for the frame after it starts (cBoostBase.doEnter, beta 0xdc2cb0). toggle, chord, slinger: this frame
-- the Boost on, the Boost Action chord or the drawn slinger hides the commands below it.
local masked = { frame = nil, timer = nil, from = nil, on = false, toggle = false, chord = false, pair = false,
    slinger = false }

local STANCES = { "cIdle", "cMove", "cMoveStop", "cMoveTurn", "cAimIdle", "cAimWalk", "cAimWalkStop" }
local SHEATHES = { "cWpOff", "cWpMoveOff", "cWpDodgeOff" }

-- Actions whose sheathe row takes the Boost Action chord (cWpOffJudge.executePrepareAction, beta 0xfb21b0) without a row
-- that starts one: the chord hides the commands below it and waits for the next action.
local KEEPS_CHORD = { "cFall", "cJump", "cStepUpCancelJump", "cWallDashSlipDown", "cWallDashToFallSlash",
    "cKabutowariRunUpJump", "cAirStepUp1", "cAirStepUp2", "cAirStepUp3", "cASkill004Dodge", "cSlingerShoot", "cKick",
    "cCloseMove", "cGuardReaction_Block", "cBlockEnd", "cAimEnd" }

-- The game's own rows that can come after one of the script's in the beta's tables, see parts.claim.
local BELOW = {
    walk = "cIdle cIdleTurn cMove cMoveStop cMoveTurn cAimWalk cAimWalkStop",
    step = "cStepUp0 cStepUp1 cStepUp1_2 cStepUp2 cStepUp3 cStepUpWallDash",
    dodge = "cDodge cDodgeFront cDodgeBack cDodgeLeft cDodgeRight",
    sheathe = "cWpOff cWpMoveOff",
    slinger = "cSlingerShoot",
    whetstone = "cUseItemToishi",
    aim = "cAimIdle",
    guard = "cGuard",
    fall = "cFall",
}

local SHEATHED_DODGES = { -- out of the Special Sheathe
    core.enum("app.PlayerCommonAction.ID", "Dodge"),
    core.enum("app.PlayerCommonAction.ID", "ESCAPE_DODGE"),
    core.enum("app.PlayerCommonAction.ID", "Sliding"),
}

local kind_sets = {}

-- "walk dodge" -> { walk = true, dodge = true }
local function kind_set(text)
    if not kind_sets[text] then
        kind_sets[text] = {}

        for kind in text:gmatch("%a+") do
            kind_sets[text][kind] = true
        end
    end

    return kind_sets[text]
end

local WHETSTONE = core.enum("app.HunterDef.ITEM_ACTION_TYPE", "TOISHI")
local MANTLE = core.enum("app.HunterDef.ITEM_ACTION_TYPE", "MANTLE")
local NEVER_SHEATHES = core.enum("app.ItemDef.ID", "ITEM_0123") -- left out by the judge (base game 0x9af0001)
local USABLE = core.enum("app.GUIManager.ItemStatus", "ENABLE")
local AIM_START = 1009 -- sub action cAimStart
local ON_FOOT = core.enum("app.CharacterDef.STAND_STATE", "GROUND")
local NO_GRAVITY = core.enum("app.CharacterDef.CONTINUE_FLAG", "ZERO_GRAVITY")
local NO_STAND_FALL = core.enum("app.HunterDef.CONTINUE_FLAG", "DISABLE_STAND_FALL")
local EAT_MEAT = core.enum("app.HunterDef.ITEM_ACTION_TYPE", "EAT_MEAT")
local TABLET = core.enum("app.HunterDef.ITEM_ACTION_TYPE", "TABLET")

-- slinger ammo the drawn shot does not take
local NO_SHOT = {
    [core.enum("app.HunterDef.SLINGER_AMMO_TYPE", "NONE")] = true,
    [core.enum("app.HunterDef.SLINGER_AMMO_TYPE", "CAPTURE_NET")] = true,
    [core.enum("app.HunterDef.SLINGER_AMMO_TYPE", "EXEMOTE00_10")] = true,
}

-- The parts that belong to one weapon. `wp` is its module table, `data` its data table, and
-- spec = {
--     tracks = fn(p) -> entry, cancel windows, flags of the current motion,
--     upper = { boost_on = id, ... }: upper body versions of the gesture motions, the full body ones are one id lower,
--     sounds = { boost_on = { frame, trigger id }, ... }: the gestures' sounds,
--     action = name of the weapon's Boost Action in its move table,
--     trigger = fn(p) -> true if the chord was used as a Boost Trigger (optional),
--     recovery = fn(p) -> true if the gesture may cut the current action short (optional),
--     hosted = fn(p) -> true once the motion of the hosted move plays,
--     after_trigger = fn(p) -> true while the current action follows its Boost Trigger, the beta's weapon flag
--         BOOST_PASSIVE_SUCCESS (optional),
-- }
function kit.new(wp, data, spec)
    local parts = {}
    local asked = {} -- by command: the last frame it was asked for
    wp.kept = {} -- by command: the press that waits for its window or its key's delay

    function parts.entry(p)
        return (spec.tracks(p))
    end

    function parts.on_action(p, ...)
        for _, class in ipairs({ ... }) do
            local action = data.actions[class]
            if action and p.category == action[1] and p.index == action[2] then
                return true
            end
        end

        return false
    end

    -- The standing Boost on or failed gesture, which plays on the base layer.
    local function standing_gesture()
        local host = wp.host
        return host and (host.name == "boost_on" or host.name == "boost_failed") and host or nil
    end

    -- The beta's rules for a drawn Boost gesture on the current action (data.gesture_rules), nil where none starts. A
    -- hosted move has those of the beta's action.
    local function gesture_rule(p)
        if wp.host and not standing_gesture() then
            return spec.hosted(p) and data.gesture_rules[wp.host.move.beta] or nil
        end

        return data.gesture_rules[p.category * 1000 + p.index]
    end

    -- True if a gesture can start over the current action. The gestures are sub actions, and the game refuses those
    -- right after the start of an action that resets them.
    local function gesture_allowed(p)
        local rule = gesture_rule(p)
        if not rule or not rule.starts then
            return false
        elseif rule.keeps then
            return true
        end

        local action = base_action(p)
        local age = action and action:get_field("_RawTotalElapsedSecond")
        return type(age) ~= "number" or age > SUB_ACTION_WAIT
    end

    -- True from the frame after a drawn gesture started, when the beta's gesture action has raised its flags. `name`:
    -- only for that gesture.
    function parts.gesturing(name)
        local g = wp.gesture or standing_gesture()
        return g ~= nil and (g.born or 0) < kit.frame and (name == nil or g.name == name)
    end

    -- Boost as the beta's command table sees it: also on while the on gesture plays (cWpIsBoost, beta 0x1028e50).
    -- Everything else reads boost.active.
    function parts.boost_row()
        return boost.active or parts.gesturing("boost_on")
    end

    -- Boost still turns on if the on gesture is cut short before its trigger frame.
    function parts.turn_on(g)
        if g.name == "boost_on" and not g.requested then
            g.requested = true
            kit.switch_on(true)
        end
    end

    -- An action starts, see kit.action_changed. It ends the gesture unless the beta's goes on over it, and starts with
    -- Boost on (doBaseActionEnter, beta 0x85ea82). `went_on`: the last action the gesture went on over.
    function parts.action_started(key)
        local p = core.player
        local g = wp.gesture or standing_gesture()
        local rule = key and data.gesture_rules[key]

        if not p or not g then
            return
        elseif rule and rule.keeps and (wp.host == nil or wp.host == g or wp.host == g.host) then
            g.went_on = key
            return
        end

        local refused = g.born == kit.frame

        if not refused then
            parts.turn_on(g)
        else
            -- the game refuses a sub action in the frame a new action is requested (changeActionRequest, beta 0x61797c)
            wp.refused = g.name == "boost_on" and not g.requested
        end

        if not wp.gesture then
            wp.host = nil
            return
        end

        parts.gesture_off(p, g)

        if refused then
            for sub = 0, 1 do -- none of it may show
                kit.sub_layer(p, sub):call(API.blend_rate, 0.0)
            end
        end
    end

    -- The beta's gestures are sub actions and replace the one that runs. The mod's are not, so the running one is put
    -- back to the empty one.
    local function clear_sub(p)
        local action = sub_action(p) and base_action(p)
        if action then
            core.reset_sub(p.hunter, action)
        end
    end

    -- At its end the beta's gesture asks for the action's own sub action (cRequestRootSubActionWp, beta 0x10825a0). Over
    -- an action it went on over, that is not always the one under it.
    local function back_to_root(p)
        local action = base_action(p)
        local root = action and action:get_field("_RootSubActionId")
        local id = root and root:get_field("_HasValue") == true and root:get_field("_Value")
        local category, index = core.live_action(p.hunter, true)

        if id and id:get_field("_Index") >= 0
            and (category ~= id:get_field("_Category") or index ~= id:get_field("_Index")) then
            core.reset_sub(p.hunter, action, true)
        end
    end

    -- What the beta's gesture action raises every frame, standing or not. Returns true if another sub action has taken
    -- over, the Seikret whistle for example.
    local function hold_gesture(p, g, aim)
        if aim and API.command_flag and AIM_BASE and AIM_SUB then
            if g.name ~= "boost_failed" then
                p.hunter:call(API.command_flag, AIM_SUB) -- takes the aiming stance (beta 0xe57c15)
            end

            -- holds back the base game's cAimStart, which a standing gesture does not stop by its phase
            if g == wp.host and (p.bank ~= data.bank
                or kit.phase_now(data.motions[p.motion_id], p.frame) ~= "PHASE_1") then
                p.hunter:call(API.command_flag, AIM_BASE)
            end
        end

        local sub = (g.born or 0) < kit.frame and sub_action(p)
        return sub and not (g == wp.host and SUB_AIM[sub])
    end

    -- Keeps the torso out of the legs' sway, like the base game's own gestures. The game reads it once a frame.
    local function adjust_body(p)
        local global = global_param()
        local adjust = global and global:get_field("_UpperBodyAdjust")
        local values = adjust and adjust:get_type_definition():is_a("app.user_data.UpperBodyAdjust")
            and adjust:get_field("_Data")
        if values and values:get_type_definition():is_a("app.user_data.UpperBodyAdjust.cData") and API.body_adjust then
            p.hunter:call(API.body_adjust, values:get_field("_Gesture"))
        end
    end

    -- The posture of the upper body while moving (beta 0xe57b1a, 0xe57b8b). The game reads both once a frame.
    local function posture(p)
        adjust_body(p)

        local filter = p.hunter:get_field("_MiniComponents"):get_field("_MotFilterWorldBlend")
        if filter and API.world_blend and API.joint_list_new and API.joint_list_add and BLEND_SUB_0 then
            filter:call(API.world_blend, BLEND_SUB_0, world_blend(data.gesture_blend))
        end
    end

    -- True while the beta's cancel index of `flag` is open. `_All` and `_All_IgnoreMove` of the motion open all of them
    -- (data.group_windows), so only ask for a move the current action has a row for.
    function parts.open(p, cancel, flag)
        return kit.in_window(cancel, flag, p.frame)
            or kit.in_window(data.group_windows.open[p.bank], p.motion_id, p.frame)
    end

    -- The same for its pre-cancel window, where a press is kept until the index opens.
    function parts.pre_open(p, cancel, flag)
        return kit.in_window(cancel, "Pre_" .. flag, p.frame)
            or kit.in_window(data.group_windows.pre[p.bank], p.motion_id, p.frame)
    end

    -- True when a press of `command` starts its move. The window counts from the moment the button goes down, the press
    -- once the key's delay is over. Ask once in every frame the action has the move.
    function parts.taken(p, command, pre, open)
        local input, press = kit.press(command), wp.kept[command]
        local section = open and 2 or pre and 1 or 0

        if asked[command] ~= kit.frame - 1 then
            press = nil
        end

        asked[command] = kit.frame

        if press and kit.entered then
            press.moved = true -- cPlayerCommandInput.onActionChanged
        end

        if not press and input.pushed and section > 0 then
            press = { section = section }
        end

        local started = nil

        if press then
            local reported = input.reported or core.command(p, PRESSES[command].as or command)
            started = step_press(press, section, reported, input.waiting)
        end

        wp.kept[command] = started == nil and press or nil
        return started == true
    end

    -- The Boost Action chord (BOOST_ACTION_SINGLE) or its keyboard key, which has no delay.
    local function chord_taken(p, pre, open)
        if asked.BOOST_ACTION_SINGLE == kit.frame then
            return false
        end

        local taken = parts.taken(p, "BOOST_ACTION_SINGLE", pre, open)

        if not boost.available("BOOST") then
            -- the beta resets both commands while Boost could not turn on (applyButtonMaskForCharacter 0x17c25a)
            wp.kept.BOOST_ACTION_SINGLE, taken = nil, false
        elseif core.pressed("boost_action") then
            taken = taken or open

            if pre and not open then
                wp.kept.BOOST_ACTION_SINGLE = { section = 1, done = true }
            end
        end

        wp.latched = wp.kept.BOOST_ACTION_SINGLE ~= nil
        return taken
    end

    -- True in the frame the chord or its key is reported, in any window.
    function parts.chord()
        return boost.available("BOOST")
            and (kit.press("BOOST_ACTION_SINGLE").reported == true or core.pressed("boost_action"))
    end

    -- BOOST_TRIGGER and BOOST_GUARD_BLOCK_ON: ATTACK_SP_B's button on a key of its own, which has no delay.
    function parts.trigger_input()
        return wp.trigger_edge == true and wp.trigger_frame == kit.frame -- read again in the hunter's update
    end

    -- Pre-cancel and cancel window of the Boost Action chord in the current action, and whether it starts the move.
    local function action_windows(p, cancel)
        if wp.host and not standing_gesture() then -- a hosted move has the windows of its own motion
            local pre, open = kit.window(cancel, "BoostAction", p.frame)
            return pre, open, true
        end

        local starts = data.boost_action_rows[p.category * 1000 + p.index] ~= nil

        if starts or parts.on_action(p, table.unpack(KEEPS_CHORD)) then
            return parts.pre_open(p, cancel, "BoostAction"), parts.open(p, cancel, "BoostAction"), starts
        end

        return false, false, false
    end

    -- What is below the hunter: app.cGroundInfo, nil while he stands on it.
    local function ground_below(p)
        local ground = p.hunter:get_field("_GroundInfo")
        return ground and ground:get_type_definition():is_a("app.cGroundInfo")
            and p.hunter:get_field("<Landed>k__BackingField") ~= true and ground or nil
    end

    -- The rows below the Boost Action's in the beta's table of the current action, for parts.claim.
    function parts.below_boost(p)
        return data.below_boost_action[p.category * 1000 + p.index] or ""
    end

    -- Close to the ground in a fall the beta's judge refuses the dash sheathes, and every sheathe once the chord was
    -- pressed, which then starts the Boost Action on landing (cWpOffJudge::judge, beta 0xfb2626 to 0xfb2972).
    function parts.sheathe_held()
        return wp.near_ground == true, wp.air_chord == kit.actions
    end

    function parts.near_ground(p)
        local _, cancel = spec.tracks(p)
        local pre, open = action_windows(p, cancel)
        wp.near_ground = false

        if not pre and not open then
            wp.air_chord = nil
            return
        end

        local ground, gravity = ground_below(p), p.hunter:get_field("_GravityController")

        if not ground or ground:get_field("Contact") ~= true or not gravity
            or not gravity:get_type_definition():is_a("ace.cVelocityController") then
            return
        end

        wp.near_ground = gravity:get_field("_Velocity").y < common.air_sheathe.speed
            and core.position(p.hunter).y - ground:get_field("Pos").y < common.air_sheathe.height

        if wp.near_ground and parts.chord() then
            wp.air_chord = kit.actions
        end
    end

    -- Boost Action from idle, moving and Focus Mode, which the beta always allows (the Focus Mode motions are not in
    -- the exported tables). Returns true if it should start.
    function parts.boost_idle(p, cancel)
        return not wp.host and not cancel and p.drawn and parts.on_action(p, table.unpack(STANCES))
            and chord_taken(p, false, true) and boost.available("ACTION")
    end

    -- The sheathes look at the held buttons, not at a press: ATTACK_SP_B and both attack buttons, those not longer than
    -- key_lag.sheathe_hold (cWpOffCancelBoostAction, beta 0x101de90).
    local function sheathe_hold(p, cancel)
        return not wp.host and wp.pair_held ~= nil and wp.pair_held < common.key_lag.sheathe_hold
            and core.keep(p, "KEEP_ATTACK_SP_B") and parts.on_action(p, table.unpack(SHEATHES))
            and parts.open(p, cancel, "BoostAction")
    end

    -- Boost Action from the current motion's windows. Returns true if it should start.
    function parts.boost_window(p, cancel, flags)
        -- Right after a draw there is no cancel window, only the draw motion's _WpOnBoostAction track, with ATTACK_00,
        -- ATTACK_SP_B and ATTACK_01 held, or the keyboard key.
        if not wp.host and kit.in_window(flags, "Basic02_WpOnBoostAction", p.frame) and boost.available("ACTION")
            and (core.held("boost_action") or (core.keep(p, "KEEP_ATTACK_00") and core.keep(p, "KEEP_ATTACK_SP_B")
                and core.keep(p, "KEEP_ATTACK_01"))) then
            return true
        end

        if sheathe_hold(p, cancel) and boost.available("ACTION") then
            return true
        end

        local pre, open, starts = action_windows(p, cancel)
        return chord_taken(p, pre, open) and starts and boost.available("ACTION")
    end

    -- The chord is first in the beta's conflict groups (updateCommand 0x54cc680): where the action has a row for it, it
    -- drops the other presses on its buttons, also without enough gauge. Call it after boost_window. Returns true if it
    -- did.
    function parts.chord_first(p, cancel)
        local pre, open = action_windows(p, cancel)
        local near = pre or open or parts.on_action(p, table.unpack(STANCES))

        if not wp.latched and not (near and kit.press("BOOST_ACTION_SINGLE").pushed) then
            return false
        end

        masked.chord = true
        return true
    end

    -- The draw out of a step up (cWpStepOnJudge, beta 0xf70f60): with the chord buffered, the beta starts the Boost
    -- Action from the sheathed weapon. Returns true to refuse the draw.
    function parts.step_draw(p, work, drawing)
        if wp.step_frame == kit.frame then
            return true
        end

        local on = kit.commands(work)
        local press = on(DRAW_PRESS) or on(MOVING_DRAW_PRESS)
        local chord = kit.press("BOOST_ACTION_SINGLE")

        if press then
            wp.step_chord = nil
        end

        if chord.reported or core.pressed("boost_action") then
            wp.step_chord = kit.actions -- a new action drops the press
        end

        if not boost.available("BOOST") then
            wp.step_chord = nil
        end

        if press or not drawing or wp.step_chord ~= kit.actions or not boost.available("ACTION") then
            return false
        end

        wp.step_chord = nil

        if wp.host or not wp.start(p, spec.action) then
            return false
        end

        wp.step_frame = kit.frame
        return true
    end

    -- Rows the beta's tables of the whetstone and of the Evasion Mantle's dodge have and the base game's lack. Each
    -- returns the action it asks for, and what else the row does. `use`: the item request, `kind`: the type of an item
    -- whose button was just pressed.
    local late = {}
    local item = {} -- the press the judges keep while only the pre-cancel window is open

    -- cWpOffJudge (base game 0x9aefea0, beta 0xfb2450)
    function late.sheathe(p, use, kind)
        local pre, open = game_window(p, "CancelIndex_WpOff")
        local stay, move = parts.taken(p, "WEAPON_OFF", pre, open), parts.taken(p, "WEAPON_MOVE_OFF", pre, open)
        local held_stay, held_move = core.command(p, "WEAPON_OFF_DASH"), core.command(p, "WEAPON_MOVE_OFF_DASH")
        local dash_stay = parts.taken(p, "WEAPON_OFF_DASH", pre, open) or (open and held_stay)
        local dash_move = parts.taken(p, "WEAPON_MOVE_OFF_DASH", pre, open) or (open and held_move)

        if kind then
            item.sheathe = kind ~= WHETSTONE and kind ~= MANTLE and use:get_field("ItemID") ~= NEVER_SHEATHES
        end

        local by_item = item.sheathe == true
        local forced = p.hunter:call(API.info_holder):get_field("_ForceMoveTarget"):call(API.forced_move) == true
            or p.hunter:call(API.weapon_flag, SHEATHE_REQUEST) == true

        if by_item or forced then
            item.sheathe = by_item and pre and not open

            return open and (core.stick(p) and "cWpMoveOff" or "cWpOff") or nil, function()
                if by_item or kind then
                    use:set_field("IsWaitingWpOff", true) -- the item is used once the weapon is away
                end
            end
        end

        if parts.gesturing() and not parts.gesturing("boost_off")
            and (held_stay or held_move or core.keep(p, "KEEP_ATTACK_SP_B")) then
            return nil
        elseif core.command(p, "AIM") then
            dash_stay, dash_move = false, false
        end

        return (move or dash_move) and "cWpMoveOff" or (stay or dash_stay) and "cWpOff" or nil
    end

    -- cWpUseItemJudge (beta 0x1310620) and the whetstone's case (0x76bd4c0)
    function late.whetstone(p, use, kind)
        local pre, open = game_window(p, "CancelIndex_Item")

        if kind then
            local id = use:get_field("ItemID")
            local status = sdk.get_managed_singleton("app.GUIManager"):call(API.item_status, id)
            item.whetstone = kind == WHETSTONE and status == USABLE and id or nil
        end

        local id = item.whetstone
        item.whetstone = pre and not open and id or nil

        return open and id and "cUseItemToishi" or nil, function()
            local arg = p.hunter:call(API.context):call(API.next_arg)
            p.hunter:call(API.set_other_item, -1)
            p.hunter:call(API.set_item, id)
            arg:call(API.mark_value, 0, id)
            arg:call(API.mark_value, 1, -1)
            p.hunter:call(API.no_pickup)
        end
    end

    -- cSlingerShootJudge (base game 0x9775f00)
    function late.slinger(p)
        local pre, open = game_window(p, "CancelIndex_SlingerShoot")
        local taken = parts.taken(p, "WP_ON_SLINGER_SHOOT", pre, open)
        local ammo = p.hunter:call(API.slinger_ammo)

        return taken and open and core.command(p, "AIM") and not NO_SHOT[ammo:call(API.ammo_type)]
            and ammo:call(API.ammo_emote) ~= true and ammo:call(API.ammo_count) > 0 and "cSlingerShoot" or nil
    end

    -- cNoGroundToRequestAction (base game 0x9af01a0, beta 0xd2a7f0)
    function late.fall(p)
        local hunter, global = p.hunter, global_param()
        local ground = ground_below(p)

        if not global or not ground or hunter:call(API.stand_state) ~= ON_FOOT
            or hunter:call(API.character_flag, NO_GRAVITY) == true
            or hunter:call(API.hunter_flag, NO_STAND_FALL) == true then
            return nil
        elseif ground:get_field("Contact") ~= true then
            return "cFall"
        end

        local height = global:get_field(hunter:call(API.sand_peak) == true and "_SandPeakFallActionHeight"
            or "_FallActionHeight")
        local slope = hunter:get_field("_SlopeInfo"):get_field("<UnderCheckOffsetHeight>k__BackingField")
        return core.position(hunter).y - ground:get_field("Pos").y >= height + slope and "cFall" or nil
    end

    -- The aiming stance follows its sub action, which waits for its own window.
    function late.aim(p)
        local category, index = core.live_action(p.hunter, true)
        return category and category * 1000 + index == AIM_START and "cAimIdle" or nil
    end

    -- Asks for an action from a row the game's table does not have. `below`: the game's rows that come after it.
    function parts.ask_for(p, class, below)
        local action = data.actions[class]
        if not action or not core.request_action(p.hunter, action[1], action[2]) then
            return false
        end

        parts.claim(below or "walk step")
        return true
    end

    local kinds = {} -- key of BELOW by action

    for kind, names in pairs(BELOW) do
        for name in names:gmatch("%S+") do
            local action = data.actions[name]
            if action then
                kinds[action[1] * 1000 + action[2]] = kind
            end
        end
    end

    for index = 1, 3 do
        kinds[SHEATHED_DODGES[index] or -1] = "dodge"
    end

    -- The script has asked for an action in this frame. The game's table runs after it, reads the same input, and the last
    -- request wins, so its rows of these kinds are refused until the frame is over. All others come first, as in the beta.
    function parts.claim(below)
        wp.asked = { frame = kit.frame, kinds = kind_set(below) }
    end

    function parts.outranked(category, index)
        if category == 0 and wp.step_frame == kit.frame then -- the sheathed table goes on behind the refused draw
            return true
        end

        local claim = wp.asked
        return claim ~= nil and claim.frame == kit.frame
            and claim.kinds[category == 2 and "attack" or kinds[category * 1000 + index]] == true
    end

    -- `rows`: names of the rows above, in the order of the beta's table. `busy`: a row before them has asked already.
    -- Returns true if one asks for its action. Call it in every frame of the action, the presses are kept in between.
    function parts.late_rows(p, rows, busy, below)
        if not (API.cancel_pre and API.cancel_open and API.info_holder and API.forced_move and API.weapon_flag
            and API.item_type and API.item_status and API.set_item and API.set_other_item and API.mark_value
            and API.next_arg and API.no_pickup and API.slinger_ammo and API.ammo_type and API.ammo_count
            and API.ammo_emote and SHEATHE_REQUEST) then
            return false
        end

        if item.frame ~= kit.frame - 1 then
            item = {}
        end

        item.frame = kit.frame
        local use = p.hunter:call(API.info_holder):get_field("_UseItemRequest")
        if not use or not use:get_type_definition():is_a("app.HunterCharacter.cUseItemRequestInfo") then
            return false
        end

        local kind = use:get_field("IsActive") == true and sdk.find_type_definition("app.HunterItemActionTable")
            :get_method(API.item_type):call(nil, use:get_field("ItemID")) or nil
        local started = false

        for _, row in ipairs(rows) do
            local class, also = late[row](p, use, kind)

            if class and not busy and not started and parts.ask_for(p, class, below) then
                started = true

                if also then
                    also()
                end
            end
        end

        return started
    end

    -- Reads the held buttons of this frame. Call it before the weapon's rules.
    function parts.inputs(p)
        local held = core.keep(p, "KEEP_ATTACK_SP_B") or core.keep(p, "KEEP_ATTACK_SP_SP_B")
        wp.trigger_edge, wp.trigger_held, wp.trigger_frame = held and not wp.trigger_held, held, kit.frame

        local pair = core.keep(p, "KEEP_ATTACK_00") and core.keep(p, "KEEP_ATTACK_01")
        wp.pair_held = pair and (wp.pair_held or 0) + (p.seconds or 0) or nil -- seconds
    end

    -- The Boost off gesture when Boost runs out (cBoostOffActionSet, beta 0x1059ca0). In Focus Mode the beta only
    -- allows it over guards, whose table has cGuardStart there instead (Wp00Sub 0xb0917c), and that plays nothing
    -- without Boost.
    function parts.boost_over(p)
        local _, cancel = spec.tracks(p)
        local sub = sub_action(p)

        -- no command table runs in a cutscene, which can end Boost (updateCore, beta 0x543bd6b)
        local over = wp.boosted and not boost.active and not p.event

        if over and not standing_gesture() and not wp.gesture and p.drawn and not kit.aiming(p)
            and (not sub or SUB_AIM[sub]) and gesture_allowed(p)
            and (parts.on_action(p, "cIdle", "cIdleTurn", "cMove", "cMoveStop", "cMoveTurn")
                or parts.open(p, cancel, "BoostOff"))
            and parts.gesture(p, "boost_off") then
            gesture_started(false)
            kit.boost_commands_off()
        elseif over and not p.drawn and parts.sheathed_row(p) == "foot"
            and parts.sheathed_window(p) then -- nothing plays on the Seikret
            parts.sheathed(p, "boost_off", "foot")
        end

        wp.boosted = boost.active
    end

    -- The gauge flashes if there is not enough for a Boost Action.
    function parts.ask()
        if parts.chord() then
            boost.input("ACTION")
        end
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

    -- Category * 1000 + index of the root sub action of the current base action, or nil.
    local function root_sub(action)
        local root = action and action:get_field("_RootSubActionId")
        local id = root and root:get_field("_HasValue") == true and root:get_field("_Value")
        return id and id:get_field("_Category") * 1000 + id:get_field("_Index") or nil
    end

    -- The Boost rows the running sub action has with the weapon sheathed: "foot", "ride" or nil.
    function parts.sheathed_row(p)
        local category, index = core.live_action(p.hunter, true)
        if category ~= 0 then
            return nil
        end

        if FOOT_ROWS[index] then
            return "foot"
        end

        return RIDE_ROWS[index] and ROOTS.ride[root_sub(base_action(p))] and "ride" or nil
    end

    -- Two results: whether the window of those rows is open, and its pre-cancel window, which keeps a press.
    function parts.sheathed_window(p)
        local row = API.cancel_open and API.cancel_pre and parts.sheathed_row(p)
        if not row then
            return false, false
        end

        local index = cancel_index(row)
        local open = p.hunter:call(API.cancel_open, index, false) == true

        -- the beta's own flag for it on dodges, unless an item is in use
        if not open and row == "foot" then
            local _, sub = core.live_action(p.hunter, true)
            open = ROOTS.foot[sub] == true
                and kit.in_window(data.sheathed.windows[p.bank], p.motion_id, p.frame)
        end

        return open, p.hunter:call(API.cancel_pre, index) == true
    end

    -- Boost gestures with the weapon sheathed: one masked motion per sub layer. The beta's gesture is a sub action,
    -- which ends the running one and which the game can refuse. `row`: see sheathed_row.
    function parts.sheathed(p, name, row)
        local action, set = base_action(p), data.sheathed[name]
        if not action or not core.reset_sub(p.hunter, action, true) then
            return false
        end

        if wp.sheathed then
            parts.turn_on(wp.sheathed)
        end

        for i, part in ipairs(set.layers) do
            kit.sub_motion(p, i - 1, data.sheathed.bank, part.motion, { add = part.add, moving = 1.0, speed = set.speed,
                special = part.special, forced = true, connect = part.connect })
        end

        wp.sheathed = {
            name = name,
            set = set,
            bank = data.sheathed.bank,
            row = row,
            sub = root_sub(action),
            actions = kit.actions,
            ticks = 0,
            sounded = set.sound == nil,
        }

        adjust_body(p)
        return true
    end

    local function end_sheathed(p, s)
        wp.sheathed = nil

        for i, part in ipairs(s.set.layers) do
            kit.sub_end(p, i - 1, s.bank, part.motion, part.add)
        end

        parts.turn_on(s)
    end

    function parts.update_sheathed(p)
        local s = wp.sheathed
        if not s then
            return
        end

        local supporter = p.hunter:call(API.hunter_motion)
        s.ticks = s.ticks + 1

        -- The trigger flag of the head's motion, on for the one frame the beta's action reads it in (0x60aca0a). It
        -- turns Boost on whatever the cooldown the gesture started.
        if supporter:call(API.sub_seq):call(API.trigger_1) == true then
            parts.turn_on(s)
        end

        if s.ticks == 3 then
            for i, part in ipairs(s.set.layers) do
                kit.sub_ensure(p, i - 1, s.bank, part.motion, part.add)
            end
        end

        adjust_body(p)

        if s.ticks > 3 and s.over then
            end_sheathed(p, s)
        end
    end

    -- From the weapon's update, right after the actions: another sub action ends the gesture, and a new base action
    -- unless its data lets the sub action go on.
    function parts.cut_sheathed(p)
        local s = wp.sheathed
        if not s then
            return
        end

        local category, index = core.live_action(p.hunter, true)
        local sub = category and category * 1000 + index
        local cut = s.ticks > 0 and sub ~= s.sub and not ROOTS[s.row][sub]
        s.sub = s.ticks > 0 and sub or s.sub

        if s.actions ~= kit.actions then
            local action = base_action(p)
            s.actions = kit.actions

            if not action or not GOES_ON[action:call(API.influence)] then
                cut = true

                -- started in the gesture's first frame, it makes the game refuse the beta's (changeActionRequest, beta
                -- 0x61797c)
                if s.ticks == 0 and s.name == "boost_on" then
                    s.requested, boost.interval = true, -1
                end
            end
        end

        if cut then
            end_sheathed(p, s)
        end
    end

    -- The motion's sound, in the frame the left arm's layer reaches it. Call it after the motions have moved on.
    function parts.late_sheathed(p)
        parts.cut_sheathed(p) -- where the weapon's update did not run

        if wp.ends_checked ~= kit.frame then
            parts.gestures_end(p)
        end

        local s, layer = wp.sheathed, kit.sub_layer(p, 0)

        if s and not s.sounded and s.ticks > 0 and layer:call(core.API.layer_bank) == s.bank
            and layer:call(core.API.layer_motion) == s.set.layers[1].motion
            and layer:call(core.API.layer_frame) >= s.set.sound[1] then
            s.sounded = true
            sound.trigger(p.hunter, s.set.sound[2])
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

        if parts.on_action(p, table.unpack(SHEATHES)) then -- the gesture replaces the sheathe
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

        kit.sub_motion(p, 1, data.bank, upper - 1,
            { moving = 0.0, speed = 2.0, connect = connect[upper - 1], start = from })
        clear_sub(p)
        core.guard("gesture posture", posture, p)
        local cue = spec.sounds[name]

        wp.gesture = {
            name = name,
            motion = upper,
            host = wp.host,
            born = from and 0 or kit.frame,
            frame = from or 0,
            time = 0,
            rate = 1.0,
            ticks = 0,
            requested = requested,
            sounded = cue == nil or (from ~= nil and from >= cue[1]),
        }

        return true
    end

    function parts.gesture_off(p, g)
        wp.gesture = nil
        kit.sub_end(p, 0, data.bank, g.motion)
        kit.sub_end(p, 1, data.bank, g.motion - 1)
    end

    -- Frame of the gesture's upper body motion, nil while its layer does not play it.
    local function gesture_frame(p, g)
        local layer = kit.sub_layer(p, 0)
        return layer and layer:call(core.API.layer_bank) == data.bank and layer:call(core.API.layer_motion) == g.motion
            and layer:call(core.API.layer_frame) or nil
    end

    -- After the motions: the sound track of the gesture's motion, and the Boost on of a gesture that a new action did not
    -- let start (updateBoostOnInAction, after the actions).
    function parts.late_gesture(p)
        local g = wp.gesture
        local cue = g and spec.sounds[g.name]

        if cue and not g.sounded and (gesture_frame(p, g) or -1) >= cue[1] then
            g.sounded = true
            sound.trigger(p.hunter, cue[2])
        end

        if wp.refused then
            local _, _, flags = spec.tracks(p)
            wp.refused = false
            boost.interval = -1 -- the cooldown starts with the gesture, which did not
            parts.in_action(p, flags)
        end
    end

    function parts.update_gesture(p, dt)
        local aim, host = kit.aiming(p), standing_gesture()
        if host and hold_gesture(p, host, aim) then
            parts.turn_on(host)
            host.taken = true
        end

        local g = wp.gesture
        if not g then
            return
        end

        local taken = hold_gesture(p, g, aim)
        core.guard("gesture posture", posture, p)

        local m = data.motions[g.motion]
        g.time, g.ticks = g.time + dt, g.ticks + 1
        local playing = gesture_frame(p, g)

        if playing and playing > g.frame + dt * 60 + 2 then -- the layer still shows the last run of the same motion
            playing = nil
        end

        g.frame = playing or math.min(g.frame + dt * 60, m.frames)
        local frame = g.frame

        if g.ticks == 3 and not taken then
            kit.sub_ensure(p, 0, data.bank, g.motion)
            kit.sub_ensure(p, 1, data.bank, g.motion - 1)
        end

        if g.name == "boost_on" and not g.requested and m.trigger and frame >= m.trigger.ActionTrg1[1] then
            g.requested = true -- _ActionTrg1 turns Boost on, whatever the cooldown the gesture started
            kit.switch_on(true)
        end

        -- While moving, the upper body layer fades out from the motion's _OverwriteMovingBlendRate_3 key. Standing
        -- brings it back, and the gesture plays to its end (cHunterSubMotionWatcherCustomizer.updateMain). The full
        -- body layer does the same by itself.
        local global, rule = global_param(), gesture_rule(p)
        local speed = global and global:get_field("_SubMotion_MovingBlendRateSpeed")
        local target = (m.fade and frame >= m.fade and rule and rule.moving) and 0 or 1

        if speed and g.rate ~= target and not taken then
            g.rate = target < g.rate and math.max(target, g.rate - speed * dt) or math.min(target, g.rate + speed * dt)
            kit.sub_rate(p, 0, g.rate)
        end

        -- In Focus Mode the beta goes to cAimStart once the motion is in PHASE_1. A motion without phase keys, the off
        -- gesture's, is in PHASE_1 throughout.
        local over = g.over
        if taken or not p.drawn or over
            or (aim and (kit.phase_now(m, frame) or "PHASE_1") == "PHASE_1") then
            parts.gesture_off(p, g)
            parts.turn_on(g)

            -- aiming is a sub action too, so request it again
            if aim and not taken and p.drawn then
                core.request_sub(p.hunter, "app.WpCommonSubAction.SetID", "AIM_START")
            elseif over and not taken and p.drawn and not wp.host then
                core.guard("gesture end", back_to_root, p)
            end
        end
    end

    -- The gestures end in their own update at the end of the motion (cBoostOnOffSubBase.doUpdate beta 0xe57ba1,
    -- cBoostOn.doUpdate 0x60aca3b), and the sub table takes the next sub action in the frame after (cIsActionEnd). Call
    -- it from the weapon's update.
    function parts.gestures_end(p)
        local g, s = wp.gesture, wp.sheathed
        wp.ends_checked = kit.frame

        if g and g.ticks > 0 then
            local playing = gesture_frame(p, g)
            g.over = kit.sub_over(p, 0, data.bank, g.motion) or not playing and g.frame >= data.motions[g.motion].frames
        end

        if s and s.ticks > 3 then
            s.over = p.hunter:call(API.hunter_motion):call(API.sub_over, 0) == true
        end
    end

    -- Starts a drawn gesture in place of the one that runs. `stand`: on the base layer.
    local function begin(p, name, stand)
        local g = wp.gesture or standing_gesture()
        if g then
            if wp.gesture then
                parts.gesture_off(p, g)
            end

            parts.turn_on(g)
        end

        if not stand then
            if not parts.gesture(p, name) then
                return false
            end
        elseif not wp.start(p, name) then
            return false
        else
            clear_sub(p)
            wp.host.born = kit.frame
        end

        if name == "boost_on" then
            gesture_started(true)
            kit.boost_commands_off()
        end

        return true
    end

    -- Boost on in the middle of an action (updateBoostOnInAction, beta 0x2df6a0). The gauge must reach the amount to
    -- turn on even when boosted.
    function parts.in_action(p, flags)
        if not p.drawn or kit.in_window(flags, "Basic02_BoostOnDisableInAction", p.frame)
            or (spec.after_trigger and spec.after_trigger(p)) or boost.gauge < boost.need() or boost.interval >= 0 then
            return false
        end

        kit.in_handling(function()
            if boost.gauge < boost.need() or boost.interval >= 0 then
                return
            end

            kit.switch_on()
            kit.boost_commands_off(boost.rules.param.CancelConflictedCommandSecond) -- doBoostOn 0xaac4e20
            wp.switched = true -- _IsExecutedBoostOnOffInAction, the Great Sword clears it when an action starts
        end)

        return true
    end

    -- The drawn slinger shot has a row of its own: in its _BoostOn windows the held chord is enough, and the shot goes
    -- to the aiming stance with the on gesture (WpCommon_Pack table_32eb7482, beta 0x75c960 and 0x103d760).
    local function slinger_row(p, cancel)
        local stance = data.actions.cAimIdle
        return core.held("boost_toggle") and not wp.host and p.drawn and parts.on_action(p, "cSlingerShoot")
            and kit.in_window(cancel, "BoostOn", p.frame) and boost.available("BOOST") and not boost.halted
            and core.request_action(p.hunter, stance[1], stance[2]) and begin(p, "boost_on")
    end

    -- Boost on (the beta's BOOST_ONOFF_TRIGGER). Its keys wait kit.boost_lag, like the beta's BOOST_ONOFF_L/R, but the
    -- windows count from the press.
    function parts.boost_on(p)
        local _, cancel, flags = spec.tracks(p)

        if slinger_row(p, cancel) then
            return
        end

        -- without enough gauge the Boost Action breaks the sheathe off into the failed gesture (table_dd0194aa)
        if sheathe_hold(p, cancel) and not boost.available("ACTION") and not wp.gesture then
            begin(p, "boost_failed", not kit.steering(p))
            return
        end

        local pressed, press = toggle_pressed(), wp.boost_press

        if not pressed and not press then
            wp.boost_asked = false
            return
        end

        -- The Boost rows belong to the empty and the aiming sub actions, and to a drawn on or off gesture
        -- (cBoostOnSub, cBoostOffSub), not to the failed one. The sheathes have a row of their own.
        local host, sub = wp.host, sub_action(p)
        local g = wp.gesture or standing_gesture()
        local free = p.drawn and not (g and g.name == "boost_failed")
        local rows = free and (not sub or SUB_AIM[sub] == true)

        local standing = free and not host and (parts.on_action(p, "cWpOff", "cWpDodgeOff")
            or (rows and parts.on_action(p, "cIdle", "cIdleTurn")))

        -- Focus Mode counts as moving: the base action returns to the aiming stance and the sub layers keep the gesture
        local moving = free and not host and (parts.on_action(p, "cWpMoveOff")
            or (rows and parts.on_action(p, "cMove", "cMoveStop", "cMoveTurn", "cAimIdle", "cAimWalk", "cAimWalkStop")))

        -- the weapon's own Boost on row, which cuts the action short (spec.recovery)
        local cuts = spec.recovery and spec.recovery(p)
        local rule = gesture_rule(p)
        local section = 0

        if not p.drawn then
            local open, pre = parts.sheathed_window(p)
            section = open and 2 or pre and 1 or 0
        elseif standing or moving or cuts or (rows and g) then -- a gesture's own motion has the window throughout
            section = 2
        elseif rows and rule and rule.starts then
            local pre, open = parts.pre_open(p, cancel, "BoostOn"), parts.open(p, cancel, "BoostOn")
            section = open and 2 or pre and 1 or 0
        end

        if not press then
            press = { section = section, due = os.clock() + (kit.boost_lag or 0), actions = kit.actions }
            wp.boost_press = press
        end

        press.moved = press.actions ~= kit.actions
        press.cuts = cuts or (press.cuts and not press.moved)
        local on, taken, over = step_toggle(press, section, os.clock() >= press.due)

        if over then
            wp.boost_press = nil
        end

        if section > 0 then
            kit.toggle_hides()
        end

        -- the gauge flashes on the first frame of the press that could turn Boost on in an action
        local asked = on and not kit.in_window(flags, "Basic02_BoostOnDisableInAction", p.frame)
        if asked and not wp.boost_asked then
            boost.input("BOOST")
        end

        wp.boost_asked = asked

        if not on or (spec.trigger and spec.trigger(p)) then
            return
        end

        -- The dash button usually comes in first and starts a sheathe. The beta cancels that into the gesture.
        if not p.drawn then
            local row = taken and parts.sheathed_row(p)
            if row and boost.available("BOOST") and not boost.halted and parts.sheathed(p, "boost_on", row) then
                gesture_started(true)
                kit.boost_commands_off()
            end

            return
        end

        -- in an action's _BoostOn window the gesture plays over that action (the rows of sub cNothing), and always over
        -- the standing gesture
        local above = taken and rows and (standing_gesture() ~= nil or gesture_allowed(p))

        -- the gesture rows' judge also refuses where Boost would end at once (cWpBoostAvailableCheck, beta 0x1ba73e)
        local available = boost.available("BOOST") and not boost.halted

        if taken and available and ((standing and begin(p, "boost_on", true)) or (moving and begin(p, "boost_on"))
            or (press.cuts and begin(p, "boost_on", true)) or (above and begin(p, "boost_on"))) then
            return
        end

        -- not during an on or off gesture, the beta's attribute BOOST_ONOFF
        if (not g or g.name == "boost_failed") and parts.in_action(p, flags) then
            return
        end

        if taken and not available and not parts.boost_row() then -- the failed gesture
            if standing then
                begin(p, "boost_failed", true)
            elseif moving or above then
                begin(p, "boost_failed")
            end
        end
    end

    return parts
end

-- The beta's draw judge draws nothing when the draw press comes with R1 held and Circle pressed, whatever the gauge: it
-- returns BOOST_ACTION, which no draw row takes (cWpOnJudge::judge, beta 0x815e47).
local function boost_chord(work)
    local on, result = kit.commands(work)
    return (on(DRAW_PRESS) or on(MOVING_DRAW_PRESS)) and result:call(API.held, HELD_R1) == true and on(CIRCLE)
end

local masking -- the command controller, from the pre to the post updateItemSlider hook
local dashing -- the controller entity, from the pre to the post updateToggleDash hook
kit.frame = 0

-- seconds: after a Boost on in the middle of an action, the flags stay on until that action ends or the time runs out
-- (_CancelConflictedCommandSecond).
function kit.boost_commands_off(seconds)
    if seconds then
        masked.timer, masked.from = seconds, kit.frame + 1
    else
        masked.frame = kit.frame + 1
    end
end

-- L3 + R3 leads its conflict group: from the press until it is used up, on each frame in one of its windows, the others
-- are reset (updateCommand, beta 0x54cc769).
function kit.toggle_hides()
    masked.toggle = true
end

-- Both attack buttons, where only the script has a row for them. Else the game's own rows take the single presses.
function kit.pair_hides()
    masked.pair = true
end

-- An action starts, before its doEnter. A new action ends the timer (doBaseActionEnter, beta 0xa6d520). `key`: its
-- category * 1000 + index, nil when a move restarts its carrier.
function kit.action_changed(key)
    presses.entered = true
    masked.timer = nil
    kit.actions = kit.actions + 1

    if kit.current then
        core.guard("gesture end", kit.current.action_started, key)
    end
end

-- Once a frame, before the game's update. The timer counts the hunter's own seconds
-- (cHunterWeaponHandlingBase.updateBoost, beta 0x2df5b0).
function kit.tick(p)
    kit.frame = kit.frame + 1
    presses.next = {}
    local timed = false

    if masked.timer and kit.frame >= masked.from then
        masked.timer = masked.timer - (p.seconds or 0)
        timed = masked.timer >= 0

        if not timed then
            masked.timer = nil
        end
    end

    masked.on = timed or masked.frame == kit.frame
    masked.toggle, masked.chord, masked.pair, masked.slinger = false, false, false, false

    if (core.buttons or 0) & (core.cfg.pad_boost_toggle or 0) == 0 then
        toggle_from = nil
    elseif not toggle_from then
        toggle_from = os.clock()
    end
end

local function is_ours(controller)
    local p = core.player
    local owner = controller:get_field("<Character>k__BackingField")
    return p ~= nil and owner ~= nil and owner:get_address() == p.hunter:get_address()
end

-- Resets commands of the controller. Held buttons still count as held (cPlayerCommandInput.resetForNext, base 0x9704680).
local function reset_commands(controller, commands)
    local holder = controller:get_field("_CommandHolder")
    local list = holder and holder:get_type_definition():is_a("app.cRuntimePlayerCommandHolder")
        and holder:get_field("_CommandList")

    for _, command in ipairs(commands) do
        local input = list and command < list:get_size() and list:get_element(command)
        if input then
            input:call(API.command_reset)
        end
    end
end

-- Right after updateItemSlider, like applyButtonMaskForCharacter (beta 0x17c160).
local function mask_commands(controller)
    if masked.on and is_ours(controller) then
        reset_commands(controller, MASKED)
    end
end

-- True if the game's command table is about to start the row of one of these commands: pressed or kept, window open.
function kit.accepted(p, ...)
    local result = p.hunter:call(API.context):call(API.command_result):get_field("_CommandResultCancel")

    for _, command in ipairs({ ... }) do
        if result:call(API.bit_on, command) == true then
            return true
        end
    end

    return false
end

-- Takes commands out of the result the command table is about to read, so that its rows for them do nothing.
function kit.take_out(p, commands)
    local result = p.hunter:call(API.context):call(API.command_result)
    local normal, cancel = result:get_field("_CommandResultNormal"), result:get_field("_CommandResultCancel")

    for _, command in ipairs(commands) do
        normal:call(API.bit_off, command)
        cancel:call(API.bit_off, command)
    end
end

-- The beta's conflict groups drop what a chord hides while the commands run. Here they have run, and the command table is
-- about to read their result, so the commands are taken out of it too.
local function hide_commands(p)
    -- the first of these lists has all of the second
    local commands = masked.chord and BELOW_CHORD or masked.toggle and BELOW_TOGGLE or nil

    local sets = { commands or {}, masked.pair and BELOW_PAIR or {}, masked.slinger and BELOW_SLINGER or {} }

    for _, set in ipairs(sets) do
        if #set > 0 and p.commands and p.commands:get_type_definition():is_a("app.cPlayerCommandController") then
            reset_commands(p.commands, set)
            kit.take_out(p, set)
        end
    end
end

-- While a press of the drawn slinger waits in a window of a row that registers it, the beta resets the commands below it
-- in its conflict group (updateCommand, beta 0x54cc9ac), the base game has it in no group.
local function drawn_slinger(p)
    local holder = p.commands and p.commands:get_type_definition():is_a("app.cPlayerCommandController")
        and p.commands:get_field("_CommandHolder")
    local list = holder and holder:get_type_definition():is_a("app.cRuntimePlayerCommandHolder")
        and holder:get_field("_CommandList")
    local input = list and DRAWN_SLINGER < list:get_size() and list:get_element(DRAWN_SLINGER)
    if not input or input:get_field("<PushToSuccess>k__BackingField") ~= true then
        return
    end

    for slot = 0, 1 do -- the full body scan, then the sub layer's
        local entry = p.commands:call(API.command_index, DRAWN_SLINGER, slot)
        local index = entry and entry:get_type_definition():is_a("app.cPlayerCommandController.CANCEL_INDEX")
            and entry:get_field("_CancelIndex")

        if index and index:get_field("_CancelIndex") >= 0 then
            local watched = entry:get_field("_WatchCancel") == true
            masked.slinger = watched and (p.hunter:call(API.cancel_open, index, false) == true
                or p.hunter:call(API.cancel_pre, index) == true)
            return
        end
    end
end

-- The weapon's rules for this frame. `decide`: the weapon's update.
function kit.decide(decide, p, dt)
    presses.now, presses.next = presses.next, {}
    kit.entered, presses.entered = presses.entered, false
    kit.deciding = true
    core.guard("weapon", decide, p, dt)
    kit.deciding = false

    if kit.current then
        core.guard("near the ground", kit.current.near_ground, p)
    end

    if API.command_index and API.cancel_open and API.cancel_pre then
        core.guard("drawn slinger", drawn_slinger, p)
    end

    core.guard("command masks", hide_commands, p)
end

local lagged = {} -- key address -> { key, base game delay, delay written }

local function lag(key, value)
    if not key or key:get_type_definition():get_full_name() ~= "app.cLaggedKey" then
        return
    end

    local at, now = key:get_address(), key:read_float(LAG_TIME)
    local saved = lagged[at]
    if not saved then
        saved = { key = key:add_ref(), base = now }
        lagged[at] = saved
    elseif saved.wrote and math.abs(now - saved.wrote) > 0.0001 then
        saved.base = now -- the base game set the keys again (a new weapon)
    end

    if math.abs(now - value) > 0.0001 then
        key:write_float(LAG_TIME, value)
    end

    saved.wrote = value
end

local function keys_of(input)
    local all = input and input:get_type_definition():is_a("ace.cGameInput") and input:get_field("_Keys")

    return function(index)
        return all and index and index < all:get_size() and all:get_element(index) or nil
    end
end

-- Reads the keys in the command update, with the rules of the game's checkers (base 2Trigger 0x496cf70, 1Keep1Trigger
-- 0x5623130, 1Keep2Trigger 0x5d37180): the buttons of a pair go down within one key delay, in any order.
local function read_presses(controller)
    if not is_ours(controller) then
        return
    end

    local key_at = keys_of(controller:get_field("_MergedVirtualInput"))

    -- went down in this update, in its delay, down at all
    local function state(index)
        local key = key_at(index)
        if not key or key:get_type_definition():get_full_name() ~= "app.cLaggedKey" then
            return false, false, false
        end

        local down, late = key:get_field("_OnTrigger") == true, key:get_field("_OnReserve") == true
        return down, late, down or late or key:get_field("_On") == true
    end

    for command, keys in pairs(PRESSES) do
        local first, first_late = state(keys[1])
        local second, second_late = first, first_late
        local hold, hold_late, held = false, false, true

        if keys[2] then
            second, second_late = state(keys[2])
        end

        if keys.held then
            hold, hold_late, held = state(keys.held)
        end

        local near = (first or first_late) and (second or second_late) and held
        local pushed = near and (first or second or hold or (keys.held ~= nil and not keys[2]))
        local waiting = first_late or second_late or hold_late
        local started = presses.started[command] or pushed

        presses.next[command] = { pushed = pushed, waiting = waiting, reported = keys.new and started and not waiting }
        presses.started[command] = started and waiting
    end
end

-- The beta's key delays for the weapon in hand where they differ from the base game's: pad input in
-- cHunterExtendPlayer.systemInputSetting (beta 0xdb6b810), the merged mouse and keyboard input in
-- cPlayerCommandController.systemMergedInputSetting (0xaacef20). A key no rule sets keeps its delay, as in the beta.
function kit.key_lags(p)
    local manager = sdk.get_managed_singleton("app.GameInputManager")
    local global, catalog = global_param()
    local param = catalog and catalog:call(API.weapon_param, p.weapon)

    if not manager or not global or not param
        or not param:get_type_definition():is_a("app.user_data.WpActionParamBase") then
        return
    end

    local attack, sp = global:get_field("_KeyLagTime_Attack"), param:get_field("_Attack_SP_KeyLag")
    local off = math.max(common.key_lag.weapon_off, 0)
    local style, weapon = manager:get_field("_DeviceStyle"), p.weapon

    local pads = {}
    local list = manager:get_field("_PadPlayerInput")

    for i = 0, (list and list:get_size() or 0) - 1 do
        table.insert(pads, keys_of(list:get_element(i)))
    end

    table.insert(pads, keys_of(manager:get_field("_EmptyPlayerInput")))

    local function both(key)
        lag(key(KEY_WEAPON_OFF), weapon == SWORD_AND_SHIELD and math.max(sp, off) or off)
        lag(key(KEY_SIT), weapon == INSECT_GLAIVE and sp or 0)

        if weapon == GREAT_SWORD then
            lag(key(KEY_SLINGER), attack)
        end

        -- the beta's option "Evasion Input Settings for Weapons", Type 2 (setupDodgeKeyLagTime 0xaacf580, 0xdb6c8a0)
        if weapon == LONG_SWORD then
            lag(key(KEY_DODGE), core.cfg.evade_input == 1 and 0 or sp)
        end
    end

    local function bowgun_draw(pad, from)
        local source = (weapon == HEAVY_BOWGUN or weapon == LIGHT_BOWGUN) and from(KEY_ATTACK_01)
        local lagged_source = source and source:get_type_definition():get_full_name() == "app.cLaggedKey"
        lag(pad(KEY_WEAPON_SP_ON), lagged_source and source:read_float(LAG_TIME) or 0)
    end

    if style ~= MOUSE_STYLE and style ~= MONGOLIAN_STYLE then
        for _, key in ipairs(pads) do
            both(key)
            lag(key(KEY_CAMERA_LOCK), off)
            lag(key(KEY_DRAWN_SLINGER), off)
            bowgun_draw(key, key)
        end

        kit.boost_lag = common.key_lag.weapon_off -- BOOST_ONOFF_L/R
    else
        local merged = keys_of(p.commands and p.commands:get_type_definition():is_a("app.cPlayerCommandController")
            and p.commands:get_field("_MergedVirtualInput") or nil)
        both(merged)

        for _, key in ipairs(pads) do
            bowgun_draw(key, merged) -- the beta writes the pad input's key here
        end

        kit.boost_lag = common.key_lag.boost_weapon_off
    end
end

-- Restores the keys' base game delays.
function kit.restore_lags()
    for at, saved in pairs(lagged) do
        if not saved.wrote or math.abs(saved.key:read_float(LAG_TIME) - saved.wrote) < 0.0001 then
            saved.key:write_float(LAG_TIME, saved.base)
        end

        lagged[at] = nil
    end

    kit.boost_lag = nil
end

-- The beta's lock-on (cMasterPlayerControllerEntity.updateCameraLock, beta 0x691df0): letting go of the held
-- CAMERA_LOCK_CHANGE toggles the lock-on, unless CAMERA_LOCK_RELEASE (a hold of BOOST_ONOFF_L) came on during the hold
-- or an event plays. The camera operator acts on it two updates later (0x55c210). The long hold that drops the target
-- needs two quest targets in preview, which the base game does not have (DISABLE_CAMERA_LOCK_TARGET_RELEASE,
-- cCameraLockTargetSelector.updatePreviewTarget 0x33c8c2).
local lock = { input = false, disabled = false, due = nil }
local lock_operator, kept_target

function kit.lock_on(operator, p)
    if lock.due then
        lock.due = lock.due - 1

        if lock.due == 0 then
            lock.due = nil
            operator:set_field("_CommandTarget", true)
        end
    end

    -- the beta skips it without health (requestCameraUpdate 0x691140)
    if type(p.health_left) == "number" and p.health_left <= 0 then
        return
    end

    local manager = sdk.get_managed_singleton("app.GameInputManager")
    local style = manager and manager:get_field("_DeviceStyle")
    local merged = style == MOUSE_STYLE or style == MONGOLIAN_STYLE
    local commands = p.commands and p.commands:get_type_definition():is_a("app.cPlayerCommandController") and p.commands
    local input = commands and commands:get_field(merged and "_MergedVirtualInput" or "_VirtualInput") or nil
    local key = keys_of(input)(KEY_CAMERA_LOCK)
    local held = key ~= nil and key:get_type_definition():is_a("ace.cKeyBase") and key:get_field("_On") == true

    -- BOOST_ONOFF_L: the first button of the Boost on chord, and with mouse and keyboard also the Boost on key
    local pad = core.cfg.pad_boost_toggle or 0
    local first = pad & -pad
    local release = (first ~= 0 and (core.buttons or 0) & first ~= 0)
        or (merged and core.toggle_key == true)

    if not held then
        lock.disabled = false

        if release then
            lock.input, lock.disabled = false, true
        elseif lock.input then
            lock.input = false

            if not p.event then
                lock.due = 2
            end
        end
    elseif not lock.disabled then
        if release then
            lock.input, lock.disabled = false, true
        else
            lock.input = true
        end
    end
end

-- While the on or the failed gesture plays (hunter flag BOOST_ON_OFF_ACTION), the beta's judge refuses the dash
-- sheathes, and any sheathe with R1 held (cWpOffJudge::judge, beta 0xfb2544). A forced sheathe comes before that check.
local function no_sheathe(judge, work, kind)
    local p = core.player
    local low, held = kit.current.sheathe_held()
    local gesture = kit.current.gesturing() and not kit.current.gesturing("boost_off")

    if not gesture and not held and not (low and kind >= DASH_SHEATHE) then
        return false
    end

    local holder = p.hunter:call(API.info_holder)
    local move = holder:get_type_definition():is_a("app.HunterCharacter.cHunterInfoHolder")
        and holder:get_field("_ForceMoveTarget")

    if judge:get_field("_IsForcedWpOffUseItemReq") == true or (move and move:call(API.forced_move) == true)
        or p.hunter:call(API.weapon_flag, SHEATHE_REQUEST) == true then
        return false
    end

    if not gesture then
        return true
    end

    local result = work:call(API.work_context):call(API.command_result)
    local now = result:get_field("_CommandResultNormal")
    return result:call(API.held, HELD_R1) == true or now:call(API.bit_on, DASH_SHEATHES[1]) == true
        or now:call(API.bit_on, DASH_SHEATHES[2]) == true
end

-- While the single Boost Action key is held the beta presses ATTACK_00, WEAPON_ON, ATTACK_01 and ATTACK_SP_B with it,
-- sheathed only in the draw window and with the Boost Action available (updateBoostActionInput, beta 0x129da0). Its
-- story flag 1217 counts as cleared. Not with a pad, nothing clears the keyboard input then.
local function boost_action_key(entity)
    local p = core.player
    local manager = sdk.get_managed_singleton("app.GameInputManager")
    local style = manager and manager:get_field("_DeviceStyle")

    if not p or not core.held("boost_action") or p.hunter:call(API.riding) == true
        or (style ~= MOUSE_STYLE and style ~= MONGOLIAN_STYLE) then
        return
    end

    if not p.drawn then
        local draw = API.cancel_pre and API.cancel_open and cancel_index("draw")

        if not draw or not boost.available("ACTION") or (p.hunter:call(API.cancel_pre, draw) ~= true
            and p.hunter:call(API.cancel_open, draw, false) ~= true) then
            return
        end
    end

    local holder = entity:get_field("_ContextHolder")
    local context = holder and holder:get_field("<Pl>k__BackingField")
    local jack = context and context:get_field("NpcJack")

    if jack and API.jacked and jack:call(API.jacked) == true then -- the game just cleared the input (0x84304f6)
        return
    end

    local commands = p.commands and p.commands:get_type_definition():is_a("app.cPlayerCommandController") and p.commands
    local key_at = keys_of(commands and commands:get_field("_VirtualInputPc") or nil)

    for _, index in pairs(MKB_BOOST_ACTION) do
        local key = key_at(index)
        if key and key:get_type_definition():get_full_name() == "app.cLaggedKey" then
            key:call(API.add_input, core.pressed("boost_action"), false, true)
        end
    end
end

-- One hook per method, for whichever weapon is in hand.
function kit.install()
    if API.sheathe_judge and API.info_holder and API.forced_move and API.weapon_flag and API.work_context
        and API.command_result and API.held and API.bit_on and SHEATHE_REQUEST and HELD_R1 and DASH_SHEATHES[1]
        and DASH_SHEATHES[2] then
        local judge, work

        sdk.hook(sdk.find_type_definition("app.btable.PlCommand.cWpOffJudge"):get_method(API.sheathe_judge),
            function(args)
                judge, work = nil, nil
                local p = core.player
                if p and kit.current and core.cfg.enabled and not kit.not_ours(p, args[3]) then
                    judge, work = sdk.to_managed_object(args[2]), sdk.to_managed_object(args[3])
                end
            end, function(retval)

                local kind = sdk.to_int64(retval) & 0xFFFFFFFF
                local refused = work and kind ~= 0 and core.guard("sheathe judge", no_sheathe, judge, work, kind)
                judge, work = nil, nil

                if refused then
                    return sdk.to_ptr(0)
                end

                return retval
            end)
    end

    -- The beta's gesture actions lack the item row of the empty sub action, so no mantle is put on during a gesture
    -- (WpCommonSub_Pack table_a4d14fa0).
    if API.item_judge and LAYER_SUB then
        local skipped

        sdk.hook(sdk.find_type_definition("app.btable.PlCommand.cWpUseItemJudge"):get_method(API.item_judge),
            function(args)
                local p = core.player
                skipped = p and kit.current and core.cfg.enabled and kit.current.gesturing()
                    and sdk.to_managed_object(args[3]):get_field("<ActionLayer>k__BackingField") == LAYER_SUB
                    and not kit.not_ours(p, args[3])

                if skipped then
                    return sdk.PreHookResult.SKIP_ORIGINAL
                end
            end, function(retval)

                if skipped then
                    return sdk.to_ptr(0)
                end

                return retval
            end)
    end

    -- The whetstone and the mantles with the weapon drawn also call off a Seikret on its way (beta 0x76bd5a3).
    if API.item_success and API.no_pickup then
        local hunter

        sdk.hook(sdk.find_type_definition("app.btable.PlCommand.cWpUseItemJudgeCase"):get_method(API.item_success),
            function(args)
                local p = core.player
                hunter = p and kit.current and core.cfg.enabled and not kit.not_ours(p, args[3]) and p.hunter or nil
            end, function(retval)

                if hunter then
                    core.guard("item", hunter.call, hunter, API.no_pickup)
                    hunter = nil
                end

                return retval
            end)
    end

    -- Meat the hunter has no use for right now: the beta plays the same gesture as for pills (CommonSub_Pack
    -- table_8768d65a), the base game nothing.
    if API.any_item_judge and EAT_MEAT and TABLET then
        local ours

        sdk.hook(sdk.find_type_definition("app.btable.PlCommand.cUseItemJudge"):get_method(API.any_item_judge),
            function(args)
                local p = core.player
                ours = p and kit.current and core.cfg.enabled and not kit.not_ours(p, args[3])
                    and sdk.to_managed_object(args[2]):get_type_definition():is_a("app.btable.PlCommand.cNotUseItemJudge")
            end, function(retval)

                if ours and sdk.to_int64(retval) & 0xFFFFFFFF == EAT_MEAT then
                    return sdk.to_ptr(TABLET)
                end

                return retval
            end)
    end

    if API.draw_judge and API.work_context and API.command_result and API.held and API.bit_on and DRAW_PRESS
        and MOVING_DRAW_PRESS and CIRCLE and HELD_R1 then
        -- refuses(p, work, drawing): true to draw nothing
        local function judge(owner, method, refuses)
            local work

            sdk.hook(sdk.find_type_definition(owner):get_method(method), function(args)
                work = nil

                core.guard("draw judge", function()
                    local p = core.player
                    if p and kit.current and core.cfg.enabled and not kit.not_ours(p, args[3]) then
                        work = args[3]
                    end
                end)
            end, function(retval)

                local drawing = (sdk.to_int64(retval) & 0xFFFFFFFF) ~= 0
                local refused = work and core.guard("draw judge", refuses, core.player, work, drawing)
                work = nil

                if refused then
                    return sdk.to_ptr(0) -- FAILURE: no draw row runs
                end

                return retval
            end)
        end

        -- nor in the frame the Boost Action chord itself is reported (beta 0x815c1f)
        judge("app.btable.PlCommand.cWpOnJudge", API.draw_judge, function(_, work, drawing)
            return drawing and (boost_chord(work) or (boost.available("BOOST")
                and kit.press("BOOST_ACTION_SINGLE").reported == true))
        end)

        if API.step_judge then
            judge("app.btable.PlCommand.cWpStepOnJudge", API.step_judge, function(p, work, drawing)
                return not p.drawn and kit.current.step_draw(p, work, drawing)
            end)
        end
    end

    -- A hit on a small monster uses part of the sharpness (consumeKireajiFromAttack, beta 0xac9cfa; the rate is set for
    -- ZAKO monsters only, cEnemyExtendBase.adjustDamageParam_PreProcess 0x56fd00b).
    if API.sharpness_use and API.hit_damage and API.hit_target and API.component and API.enemy_em and API.is_zako
        and common.small_monster_sharpness then
        local enemy_type = sdk.typeof("app.EnemyCharacter")
        local using

        local function small_monster(info)
            local damage, owner = info:call(API.hit_damage), info:call(API.hit_target)
            local enemy = owner and owner:call(API.component, enemy_type)
            local holder = enemy and enemy:get_field("_Context")
            local em = holder and holder:call(API.enemy_em)
            return damage ~= nil and damage:get_type_definition():is_a("app.cDamageParamEm") and em ~= nil
                and em:call(API.is_zako) == true
        end

        local function rate(use)
            local used = use.sharpness:get_field("_RequestedConsumeKireaji") - use.before

            if used > 0 then
                use.sharpness:set_field("_RequestedConsumeKireaji",
                    use.before + math.max(1, math.floor(used * common.small_monster_sharpness + 0.5)))
            end
        end

        sdk.hook(sdk.find_type_definition("app.cHunterWeaponHandlingBase"):get_method(API.sharpness_use), function(args)
            using = nil
            local p = core.player

            if not (p and kit.current and core.cfg.enabled and core.same(sdk.to_managed_object(args[2]), p.handling)) then
                return
            end

            local sharpness = p.handling:get_field("_Kireaji")

            if sharpness and core.guard("small monster sharpness", small_monster, sdk.to_managed_object(args[3])) then
                using = { sharpness = sharpness, before = sharpness:get_field("_RequestedConsumeKireaji") }
            end
        end, function(retval)

            if using then
                core.guard("small monster sharpness", rate, using)
            end

            using = nil
            return retval
        end)
    end

    local controller = sdk.find_type_definition("app.cPlayerCommandController")

    if API.item_slider and API.command_reset and MASKED[1] and MASKED[2] and MASKED[3] then
        sdk.hook(controller:get_method(API.item_slider), function(args)
            masking = kit.current and core.cfg.enabled and args[2] or nil
        end, function(retval)

            if masking then
                core.guard("presses", read_presses, sdk.to_managed_object(masking))
                core.guard("command masks", mask_commands, sdk.to_managed_object(masking))
                masking = nil
            end

            return retval
        end)
    end

    if API.action_enter then
        sdk.hook(sdk.find_type_definition("app.HunterCharacter"):get_method(API.action_enter), function(args)
            core.guard("action change", function()
                local p = core.player
                if p and sdk.to_managed_object(args[2]):get_address() == p.hunter:get_address() then
                    kit.action_changed(sdk.get_native_field(args[3], ACTION_ID, "_Category") * 1000
                        + sdk.get_native_field(args[3], ACTION_ID, "_Index"))
                end
            end)
        end)
    end

    -- Runs between the command update and the command table (base game 0x818d55b), where the beta decides as well.
    if API.commands_done then
        sdk.hook(sdk.find_type_definition("app.cPlayerInputControllerEntity"):get_method(API.commands_done),
            function(args)
                local p = core.player
                if p and p.entity and kit.run
                    and sdk.to_managed_object(args[2]):get_address() == p.entity:get_address() then
                    kit.run()
                end
            end)
    end

    local entity = sdk.find_type_definition("app.cMasterPlayerControllerEntity")

    -- updateInput (base game 0x84304c0) calls it right after the copy of the keyboard input, where the beta adds its
    -- keys
    if API.aim_command and API.add_input and API.riding then
        sdk.hook(entity:get_method(API.aim_command), function(args)
            if kit.current and core.cfg.enabled then
                core.guard("keyboard Boost Action", function()
                    boost_action_key(sdk.to_managed_object(args[2]))
                end)
            end
        end)
    end

    -- while the dash sheathes are masked the beta also turns the toggled dash off (updateToggleDash, beta 0x12a69b)
    if API.toggle_dash then
        sdk.hook(entity:get_method(API.toggle_dash), function(args)
            dashing = kit.current and core.cfg.enabled and masked.on and args[2] or nil
        end, function(retval)

            if dashing then
                core.guard("toggle dash", function()
                    sdk.to_managed_object(dashing):set_field("_ToggleDash", false)
                end)

                dashing = nil
            end

            return retval
        end)
    end

    if entity and API.camera_update then
        sdk.hook(entity:get_method(API.camera_update), function(args)
            lock_operator = nil

            if kit.current then
                core.guard("lock-on", function()
                    local controller = sdk.to_managed_object(args[2])
                    local camera = controller and controller:get_field("<CameraController>k__BackingField")
                    local operator = camera and camera:get_type_definition():is_a("app.PlayerCameraController")
                        and camera:get_field("_CommandOperator")
                    lock_operator = operator and operator:get_type_definition():is_a("app.cPlayerCameraCommandOperator")
                        and operator or nil
                    kept_target = lock_operator and lock_operator:get_field("_CommandTarget") == true
                end)
            end
        end, function(retval)

            if lock_operator and core.player then
                core.guard("lock-on", function()
                    lock_operator:set_field("_CommandTarget", kept_target) -- drops the base game's toggle on the press
                    kit.lock_on(lock_operator, core.player)
                end)
            end

            lock_operator = nil
            return retval
        end)
    end
end

return kit
