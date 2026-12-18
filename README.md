# Ascendance backport (`0.0.4_IGFixed` Fork)

> Forked from [LumineBot/Ascendance](https://github.com/LumineBot/Ascendance) with Insect Glaive (`Wp10`) bug fixes & gameplay polish.  
> 基于原项目 [LumineBot/Ascendance](https://github.com/LumineBot/Ascendance) (`0.0.3`) 的操虫棍修复分支（已向原仓库提交 [PR #1](https://github.com/LumineBot/Ascendance/pull/1)。）

Backports content from the *Monster Hunter Wilds: Ascendance* beta client to the base game as a
REFramework mod.  
Current status:
- Boost system (gauge, Boost Bracer, HUD, sounds, effects).
- Great Sword (Wp00) moves.
- Long Sword (Wp03) moves.
- Insect Glaive (Wp10) moves (**with `0.0.4_IGFixed` fixes below**).

## `0.0.4_IGFixed` Insect Glaive Fixes / 操虫棍修复内容

1. **Merged Powder Invisibility Fix (`wp10.lua`, `wp10_powder.lua`) / 合并粉尘隐身修复**  
   Renders Lv2–Lv5 merged element clouds (`11_it10_520/521/522.efx`) and upgraded ignite VFX (`11_it10_530/531/532.efx`) directly via `fx.play` with element color & 10s decay, resolving missing `EffectParam/Wp10Dust*.user` in the base game.
2. **Scar-Area Powder Anchor & Anti-Hide (`wp10_powder.lua`) / 伤口附近粉尘防隐藏**  
   Anchors clouds hitting `EnemyScarCollider` (`DamageJointA == nil`) or stalled mesh queries to the nearest monster joint and blocks `mcShellMeshAttachBase.invisible()`.
3. **Midair Just Dodge Mechanism Fix (`wp10_evade.lua`) / 空中 J 回机制修复**  
   Spawns `Wp10Mikiri` (3m capsule, `R = 1.5m`, `offsetZ = 0.5`) at frame 0, syncs its transform every frame, triggers `0.5s` Hyper Armor with 0-frame delay on hit, and negates the triggering `(AttackOwner, HitID)` after normal i-frames end.
4. **Midair Just Dodge VFX & SFX (`wp10.lua`, `sound.lua`, `wp10_evade.lua`) / 空中 J 回视听反馈**  
   Plays Bow (`Wp11`) Just Dodge flash (`11_it11_050.efx`, `Group_0`) and crisp "ding" SFX (`wp_bow_efx_mikiri_success`, trigger `2882888191`) on successful trigger with no lingering body aura.
5. **Native Parry 20-Frame Hyper Armor (`wp10_air.lua`) / 相杀成功 20 帧霸体保护**  
   Grants 20 frames (`20 / 60.0s`) of `startHyperArmorTimer` + `HYPER_ARMOR` immediately on `CollisionLayer == 18` clash and `onParrySuccess` / `onParryHit` (`HIT`, `SUCCESS`, `RECOIL`).
6. **Vault / Inverted Slash / Rising Slash Standing-Pose Teleport Fix (`wp10_air.lua`) / 撑杆跳・逆飞圆・飞天翔突站立瞬移修复**  
   Fixes `cSelfJump.doEnter()` failing to intercept `rise`/`inverted` (which left the reused `cSelfJump` instance dirty) and verifies Layer 0 `(bank, motion_id)` before `motions.over(p)` advances jump phases.
7. **Kinsect Drill Trail Scale & Origin-Stretch Fix (`fx.lua`, `wp10_kinsect.lua`) / 蓄力放虫拖尾 60 倍放大与原点拉丝修复**  
   Syncs world position before `set_Parent`, applies `set_LocalScale` after `set_Parent` (fixing 100x scale inversion with mods like `DynamicKinsectResizer.lua`), and defers `START` by 1 frame for `11_it10_510.efx`.
8. **Tornado / Inverted Powder Detonation & Sound Auto-Reload (`wp10_powder.lua`, `sound.lua`, `ascendance.lua`) / 飞圆斩引爆粉尘与音库自动恢复**  
   Prevents vanilla `evDmgPreProcess` from rejecting valid `powder_hits` (including `940` sensor and scar-anchored clouds), sets `_IsSetupSuccessed = true` on anchored clouds, adds `Motion 47` 2.0m sweep parity, and makes `sound.lua` isolate `pcall` loads and re-verify banks on weapon/handling changes.

9. **Focus-Mode Jump Ownership Fix (`wp10.lua`, `wp10_air.lua`) / 集中模式起跳所有权修复**
   Adds one-shot request tokens and source-action matching for custom `rise`/`inverted` jumps, preventing reused `cSelfJump` instances from hijacking native Focus Mode jumps or inheriting stale direction/state.


1. Install [REFramework](https://github.com/praydog/REFramework/releases) (Select _MHWILDS.zip_) and make sure the Loose File Loader is enabled (press _Insert_ key to toggle REFramework menu inside the game).
Download the latest release from [Latsukisan/Ascendance Releases](https://github.com/Latsukisan/Ascendance/releases/latest) (`Ascendance_0.0.4_IGFixed_Full.zip`) or download the dev branch [here](https://github.com/Latsukisan/Ascendance/archive/refs/heads/main.zip). Alternatively, clone the repository.
3. Extract the content and copy the `natives` and `reframework` folders into the base game folder (`MonsterHunterWilds`), merge the folders if prompted.
4. Settings are under *Script Generated UI → Ascendance* in the REFramework menu. Make sure it is enabled.

Alternatively, use [Fluffy Mod Manager](https://www.fluffyquack.com/) to install/uninstall the mod if you prefer it.  
Tested with Game Ver. 1.043.00.00. The mod may or may not break with other version.

## Uninstall

Delete the files listed in `ascendance_files.txt` from the game folder, along with
`reframework/data/ascendance.json`.

Alternatively, Disable the mod from *Script Generated UI → Ascendance* in the REFramework menu, or turn off the REFramework completely to disable all mods.

## Controls

| Action | Input |
| --- | --- |
| Boost on | L3 + R3 together (keyboard: `G`) |
| Boost Action | hold R1, press Triangle + Circle (keyboard: `Z`) |
| Boost Trigger | R1 while the boost bracer sparkles and Boost is off |

Boost has no manual off in the beta: it ends when its timer runs out.  
These buttons can be re-mapped from the REFramework menu: *Script Generated UI → Ascendance*.

## License

Public domain.
