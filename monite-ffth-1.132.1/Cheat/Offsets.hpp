// Offsets.hpp
#pragma once
#include <cstdint>

struct Offsets {
    static uintptr_t get_main;
    static uintptr_t get_transform;
    static uintptr_t get_transformNode;
    static uintptr_t WorldToViewpoint;
    static uintptr_t get_position;
    static uintptr_t Team;
    static uintptr_t Local;
    static uintptr_t get_HP;
    static uintptr_t get_maxHP;
    static uintptr_t get_IsDieing;
    static uintptr_t get_IsVisible;
    static uintptr_t GetLocalPlayer;
    static uintptr_t CurrentMatch;
    static uintptr_t Camera_main;
    static uintptr_t GetRotation;
    static uintptr_t get_isLocalTeam;
    static uintptr_t get_IsSighting;
    static uintptr_t get_IsFiring;
    static uintptr_t WorldToScreenPoint;
    static uintptr_t GetHeadPositions;
    static uintptr_t Component_GetTransform;
    static uintptr_t GetForward;
    static uintptr_t Player_GetHeadCollider;
    static uintptr_t Transform_GetPosition;
    static uintptr_t GetAnimator;
    static uintptr_t Physics_Raycast;
    static uintptr_t set_aim;
    static uintptr_t HipPosition;
    static uintptr_t LeftShoulderPosition;
    static uintptr_t RightShoulderPosition;
    static uintptr_t LeftAnklePosition;
    static uintptr_t RightAnklePosition;
    static uintptr_t LeftToePosition;
    static uintptr_t RightToePosition;
    static uintptr_t LeftHandPosition;
    static uintptr_t RightHandPosition;
    static uintptr_t RightForeArmPosition;
    static uintptr_t LeftForeArmPosition;
    static uintptr_t CameraMain;
    static uintptr_t IsClientBot;
    static uintptr_t IsAvatarInit;
    static uintptr_t MatchPlayers;
    static uintptr_t Transform_INTERNAL_SetPosition;
    static uintptr_t get_IsWalking;
    static uintptr_t get_IsCrouching;
    static uintptr_t get_InPhysicFreeze;
    static uintptr_t IsInVehicle;
    static uintptr_t LocalPlayerID;
    static uintptr_t TracePlayerID;
    static uintptr_t LocalPlayer;
    static uintptr_t LocalObserver;
    static uintptr_t LocalSpectator;
    static uintptr_t ObserverIsInited;
    static uintptr_t SpectatorIsInited;
    static uintptr_t IsObserverTarget;
    static uintptr_t IsPendingRevive;

    static uintptr_t IsFiringPlayer;
    static uintptr_t GetWeaponOnHand;
    static uintptr_t Alloc;
    static uintptr_t AllocCopyFrom;
    static uintptr_t GetItemDataID;
    static uintptr_t GetDamage;
    static uintptr_t GetplayerID;
    static uintptr_t TransformNode;
    static uintptr_t get_gameObject;
    static uintptr_t get_HeadCollider;
    static uintptr_t get_sharedMaterial;
    static uintptr_t GenerateCheckParams;
    static uintptr_t GetAimingAttackableEntity;
    static uintptr_t Player_TakeDamage;
    static uintptr_t GameFacade_Send;
    static uintptr_t PlayerID_op_Implicit;
    static uintptr_t CurrentGameSimulationTimer;
    static uintptr_t GetCheckData;
    static uintptr_t PackVector3Pos;
    static uintptr_t get_CurHP;
    static uintptr_t DPPPFBHIHJA;
    static uintptr_t get_realtimeSinceStartup;

    static uintptr_t Class_RUDP_CHANGE_INVENTORY_ON_HAND_c;
    static uintptr_t ChangeInventoryOnHand;

    static uintptr_t Class_message_StartFiring_c;
    static uintptr_t Player_StartFiring_Internal;

    static uintptr_t Message_Common_Ctor;

    static uintptr_t List_Add_Float;
    static uintptr_t List_Add_RuntimeType;
    static uintptr_t List_Clear_Float;
    static uintptr_t List_Clear_RuntimeType;

    static uintptr_t Weapon_GetScatterNum;
    static uintptr_t Weapon_InitWarmup;
    static uintptr_t DamageMessage_Ctor;
    static uintptr_t StopFire;

    static uintptr_t Player_AimQuaternion;
    static uintptr_t Player_AimCounter;

    static uintptr_t Match_State;
    static uintptr_t HeadPosition;
    static uintptr_t Weapon_CheckParams;

    static uintptr_t LocalPlayer_PlayerAttributes;
    static uintptr_t PlayerAttributes_DamageModule;

    static uintptr_t GetHipTF;
    static uintptr_t Weapon_GetType;
    static uintptr_t LocalPlayer_PlayerID2;
    static uintptr_t IsFalling;
    static uintptr_t get_CurrentLocalPlayer;
    static uintptr_t Transform_INTERNAL_GetPosition;

    // FFTH 1.132.1 additions
    static uintptr_t GetNickname;
    static uintptr_t NeckPosition;
    static uintptr_t Player_AnimSystem;
    static uintptr_t RaycastHit_GetCollider;
    static uintptr_t IsLocalObservered;
    static uintptr_t SilentAim_VTableMethod;
};
