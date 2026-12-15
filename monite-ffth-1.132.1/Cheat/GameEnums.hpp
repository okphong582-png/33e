// GameEnums.hpp
#pragma once

#ifdef __cplusplus
namespace COW { namespace GamePlay {

    enum class EColliderType : int {
        None                   = 0,
        Head                   = 1,
        Body                   = 2,
        Limb                   = 3,
        Vehicle                = 4,
        Protection             = 5,
        UAV                    = 6,
        Shoal                  = 7,
        OilDrum                = 8,
        IceWall                = 9,
        Landmine               = 10,
        MiniSentry             = 11,
        Shield                 = 12,
        SniperExtension        = 13,
        Dummy                  = 14,
        ShootingTarget         = 15,
        ShootingTargetHead     = 16,
        WeaponShield           = 17,
        Reactor                = 18,
        EscortBossUpper        = 19,
        EscortBossLower        = 20,
        HayatoProtection       = 21,
        VehicleShield          = 22,
        TeleportMachine        = 23,
        MusicElement           = 24,
        SpaceShield            = 25,
        BoxingMachine          = 26,
        Tree                   = 27,
        Warehouse              = 28,
        DestructiblePart       = 29,
        TeleportDoor           = 30,
        DWShield               = 31,
        Football               = 32,
        SantinoDummy           = 33,
        MetropolisPoint        = 34,
        UGCAimAssistPart       = 35,
        TransparentBoxAimOff   = 36,
        KnockDownShield        = 37,
        ArcShield              = 38,
        CSRoundDragon          = 39,
        DragonLeftHead         = 46,
        DragonRightHead        = 47,
        DragonLeftClaw         = 48,
        DragonRightClaw        = 49,
        DragonCombineHead      = 50,
        DragonWeakness         = 51,
        SAPGiftBox             = 52,
        IceDestructible        = 53,
        TechBuildPoint         = 54,
        DynamicCollider        = 55,
        Scout                  = 60,
        HitAndExplodeGiftBox   = 61,
    };

        enum class EHitGroup : int {
        None             = 0,
        Head             = 1,
        Body             = 2,
    };

}} // namespace COW::GamePlay

using EColliderType = COW::GamePlay::EColliderType;
using EHitGroup = COW::GamePlay::EHitGroup;

#endif // __cplusplus
