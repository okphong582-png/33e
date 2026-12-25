#pragma once
#include <stdint.h>

#define RVA_Camera_get_main                    0x8D444B8
#define RVA_Camera_WorldToScreenPoint          0x8D43DC4
#define RVA_Camera_WorldToViewportPoint        0x8D43E38
#define RVA_Camera_get_pixelWidth              0x8D432F0
#define RVA_Camera_get_pixelHeight             0x8D43340

#define RVA_Player_get_CurHP                   0x5B93E38
#define RVA_Player_get_MaxHP                   0x5AF5B4C
#define RVA_Player_IsDieing                    0x5B03378
#define RVA_Player_IsVisible                   0x5B21214
#define RVA_Player_IsLocalTeammate             0x5B3D6FC
#define RVA_Player_get_IsSighting              0x5B0F4BC
#define RVA_Player_IsFiring                    0x5B05490
#define RVA_Player_get_NickName                0x5B15AF4
#define RVA_Player_SetAimRotation              0x5B1C3E0
#define RVA_Player_get_HeadCollider            0x5B1A3A8
#define RVA_Player_GetActiveWeapon             0x5AF9498
#define RVA_Entity_IsDead                      0x5DE7440
#define RVA_Player_TakeDamage_Void             0x5B92280
#define RVA_Player_TakeDamage_V2               0x5B923DC
#define RVA_PlayerNetwork_TakeDamage           0x5F81390
#define RVA_PlayerNetwork_StartFiring          0x5F82510
#define RVA_MatchGame_CanTakeDamage            0x5F11350
#define RVA_GameFacade_CurrentMatch            0x5DB7F50
#define RVA_UIHudDetector_GetLocalPlayer       0x34CE240

#define RVA_Component_get_transform            0x8D9AA20
#define RVA_Component_get_gameObject           0x8D9AA70
#define RVA_Transform_get_position             0x8DA9F3C
#define RVA_Transform_get_position_Injected    0x8DA9FA0
#define RVA_Transform_get_forward              0x8DAA85C

#define RVA_Player_GetHeadTF                   0x5BB5D34
#define RVA_Player_GetHipTF                    0x5BB5EE4
#define RVA_Player_GetLeftAnkleTF              0x5BB632C
#define RVA_Player_GetRightAnkleTF             0x5BB6438
#define RVA_Player_GetLeftToeTF                0x5BB6544
#define RVA_Player_GetRightToeTF               0x5BB665C
#define RVA_Player_get_LeftHandTF              0x5B1B378
#define RVA_Player_get_RightHandTF             0x5B1B47C
#define RVA_Player_get_LeftForeArmTF           0x5B1B580
#define RVA_Player_get_RightForeArmTF          0x5B1B684

#define RVA_Physics_Raycast                    0x696008C

#define OFFSET_Player_PlayerID                 0x480
#define OFFSET_Player_IsClientBot              0x518
#define OFFSET_Player_ActiveWeapon             0x678
#define OFFSET_Player_LocalHitObject           0xF18
#define OFFSET_Player_SwapWeaponTime           0x808
#define OFFSET_Player_Attributes               0x7E8
#define OFFSET_Player_MainCameraTransform      0x460
#define OFFSET_Player_IsDieingOnParachute      0x25F0
#define OFFSET_Player_IsPlayExecutorCamera     0x19E9
#define OFFSET_Player_lockCameraRotationUpdate 0x22F8

#define OFFSET_Attributes_OwnerPlayer          0x20
#define OFFSET_Attributes_ForceSetRunAndDash   0x3D0
#define OFFSET_Attributes_DamageModule         0x320
#define OFFSET_Attributes_ReloadScale          0x17C
#define OFFSET_Attributes_DamageAdditionScale  0x15C
#define OFFSET_Attributes_BuffWeaponDamageScale 0x178

#define RVA_GameVarDef_TypeInfo                0xBB4D1F8ULL
#define OFFSET_GameVarDef_TypeInfoStatics      0xB8ULL
#define OFFSET_GameVarDef_RunSpeed                         0x10C
#define OFFSET_GameVarDef_SwitchWeaponInterval             0x4B0
#define OFFSET_GameVarDef_SwapWeaponCD                     0x5D0
#define OFFSET_GameVarDef_TakeDamageStartFireIntervalCheck 0x3550
#define OFFSET_GameVarDef_CheckFireIntervalForAllWeapons   0x34C9
#define OFFSET_GameVarDef_CheckFireIntervalForSniper       0x34CA
#define OFFSET_GameVarDef_TeleportGunCheckFireThrough      0x3EC9
#define OFFSET_GameVarDef_ReloadTimeHUDSwitch              0x3A41
#define OFFSET_GameVarDef_HitDamageRatioHead               0x3C8
#define OFFSET_GameVarDef_HitDamageRatioBody               0x3CC
#define OFFSET_GameVarDef_HitDamageRatioLimb               0x3D0
#define OFFSET_GameVarDef_HitDamageRatioVehicle            0x3D4
#define OFFSET_GameVarDef_ActiveSkillCameraFOV             0x148
#define OFFSET_GameVarDef_StropDashChangeCameraOffset      0x178
#define OFFSET_GameVarDef_FollowEmoteFreeCameraInheritAimRotation 0x1C8
#define OFFSET_GameVarDef_FixHitFlyLandingCameraPull       0x3A2
#define OFFSET_GameVarDef_SkyDivingCameraUpOffset          0x3DC
#define OFFSET_GameVarDef_SkyDivingCameraBackOffset        0x3E0
#define OFFSET_GameVarDef_OnBoardCameraUpOffset            0x3E4
#define OFFSET_GameVarDef_OnBoardCameraBackOffset          0x3E8
#define OFFSET_GameVarDef_SkySurfingCameraUpOffset         0x3EC
#define OFFSET_GameVarDef_SkySurfingCameraBackOffset       0x3F0
#define OFFSET_GameVarDef_ParachutingCameraUpOffset        0x3F4
#define OFFSET_GameVarDef_ParachutingCameraBackOffset      0x3F8
#define OFFSET_GameVarDef_SkyDivingCameraShakeFactor       0x3FC
#define OFFSET_GameVarDef_ParachutingCameraShakeDuring     0x400
#define OFFSET_GameVarDef_ParachutingCameraShakeFactor     0x404
#define OFFSET_GameVarDef_LandingCameraShakeDuration       0x408
#define OFFSET_GameVarDef_LandingCameraShakeFactor         0x40C

#define OFFSET_Weapon_SwitchTimer              0x6CULL
#define OFFSET_Weapon_SwitchOutDelay           0x104ULL
#define OFFSET_Weapon_SwitchInDelay            0x108ULL
#define OFFSET_Weapon_WeaponID                 0x4FCULL
#define OFFSET_Weapon_ReloadTime               0x44ULL
#define OFFSET_Weapon_ReloadScale              0x17CULL
#define OFFSET_Weapon_BaseDamage               0xA8ULL

#define OFFSET_HitObject_HitGameObject         0x18ULL
#define OFFSET_HitObject_HitCollider           0x20ULL
#define OFFSET_HitObject_HitLocation           0x28ULL
#define OFFSET_HitObject_HitNormal             0x34ULL
#define OFFSET_HitObject_RayDir                0x40ULL
#define OFFSET_HitObject_BulletOrigin          0x4CULL
#define OFFSET_HitObject_HitGroup              0x58ULL
#define OFFSET_HitObject_Distance              0x5CULL
#define OFFSET_HitObject_Damage                0x60ULL
#define OFFSET_HitObject_BulletOrigin2         0x74ULL

#define OFFSET_GDBBM_INBDALGGDLH               0x10ULL
#define OFFSET_GDBBM_BDOKDIAJGMP               0x18ULL
#define OFFSET_GDBBM_CCKJDJEMBPM               0x38ULL
#define OFFSET_GDBBM_DEIEPNCLBFE               0x40ULL
#define OFFSET_GDBBM_FFDDBCAKLJP               0x48ULL