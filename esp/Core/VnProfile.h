#pragma once
#include <cstdint>

namespace VnProfile {
// UnityFramework UUID for Free Fire VN 1.135.1 (build 2019121493).
inline constexpr uint8_t UnityUUID[16] = {
    0x0f, 0x7b, 0x57, 0x39, 0x9a, 0xa6, 0x32, 0x00,
    0xa4, 0x3a, 0x28, 0xe9, 0x2b, 0x19, 0xb1, 0x04
};

constexpr uint64_t Rva(uint64_t baseline) {
    switch (baseline) {
        case 0xBB46A50: return 0xB9FB3C0; // GameFacade_TypeInfo in CurrentMatch
        case 0xB9FB3C0: return 0xB9FB3C0; // Pass-through from offset.h
        case 0x5616118: return 0x5AF55B0; // COW.GamePlay.Player$$GetWeaponOnHand
        case 0x56182FC: return 0x5AF9340; // COW.GamePlay.Player$$get_RootTransform
        case 0x561C7C8: return 0x5AFF0F0; // COW.GamePlay.Player$$get_IsParachuting
        case 0x561CA30: return 0x5AFF358; // COW.GamePlay.Player$$IsInVehicle
        case 0x561CAE4: return 0x5AFF40C; // COW.GamePlay.Player$$IsOnStrop
        case 0x5624488: return 0x5B05628; // COW.GamePlay.Player$$IsInMovePlatform
        case 0x5624820: return 0x5B059C4; // COW.GamePlay.Player$$IsInCatapult
        case 0x5624920: return 0x5B05AC4; // COW.GamePlay.Player$$IsInCannon
        case 0x5624A20: return 0x5B05BC4; // COW.GamePlay.Player$$IsOnRailStrop
        case 0x56268B4: return 0x5B07A48; // COW.GamePlay.Player$$get_UsePhysicalCharacterController
        case 0x562B3D4: return 0x5B0C924; // COW.GamePlay.Player$$IsOnChair
        case 0x562B488: return 0x5B0C9D8; // COW.GamePlay.Player$$IsOnLevelSwing
        case 0x562B53C: return 0x5B0CA8C; // COW.GamePlay.Player$$IsOnSeesaw
        case 0x5631D28: return 0x5B1261C; // COW.GamePlay.Player$$get_CharacterController
        case 0x5636E60: return 0x5B17FD8; // COW.GamePlay.Player$$get_InSwapWeaponCD
        case 0x5636F20: return 0x5B18098; // COW.GamePlay.Player$$get_WaitForForceSync
        case 0x5639C90: return 0x5B1B89C; // COW.GamePlay.Player$$get_BoneRootTransform
        case 0x5660700: return 0x5B43EEC; // COW.GamePlay.Player$$OnUpdate
        case 0x569C1E4: return 0x5B80FA8; // COW.GamePlay.Player$$PostUpdate
        case 0x56A5F94: return 0x5B8B244; // COW.GamePlay.Player$$get_AimStartPostion
        case 0x56AA7C8: return 0x5B8FB50; // COW.GamePlay.Player$$get_CurHP
        case 0x56AC3A8: return 0x5B91E60; // COW.GamePlay.Player$$PlayFireEffect
        case 0x56B4EB4: return 0x5B9AEB4; // COW.GamePlay.Player$$SwapWeapon
        case 0x57C0B2C: return 0x5CC8498; // COW.GamePlay.Player$$GetSyncStatePos
        case 0x591B898: return 0x5DB3C60; // COW.GameFacade$$CurrentMatch
        case 0x5A4BEC0: return 0x5F6D860; // COW.GamePlay.PlayerNetwork$$OnUpdate
        case 0x5A4C690: return 0x5F6E020; // COW.GamePlay.PlayerNetwork$$ComputePosition
        case 0x5A5C9D4: return 0x5F7F3BC; // COW.GamePlay.PlayerNetwork$$SwapWeapon
        case 0x5A9A654: return 0x5F054DC; // COW.MatchGame$$OnLateUpdate
        case 0x5AC970C: return 0x5FCB538; // Weapon manager getter (LGDPEFPFOBK MGOBLEFPFMI)
        case 0x5C14594: return 0x611AC60; // COW.GamePlay.LLKBKJNHFAO$$PBJJDBLNOCK
        case 0x5C179E8: return 0x611F5E0; // COW.GamePlay.LLKBKJNHFAO$$AKPFNCCDCGK
        case 0x5C222EC: return 0x6129788; // COW.GamePlay.LLKBKJNHFAO$$GIGAANJAJLK
        case 0x5C22FA8: return 0x612A4CC; // COW.GamePlay.LLKBKJNHFAO$$GDKCKHPFAIJ
        case 0x5C23B54: return 0x612B0A8; // COW.GamePlay.LLKBKJNHFAO$$HOODDIALOPM
        case 0x5C59B94: return 0x616548C; // Common fire (MMEKAHLMNPB::AILMANIELEA), virtual slot 18
        case 0x5C5D36C: return 0x6168F88; // Direction modifier (OIMHMHBKIHL::MJGFIIOFACL), virtual slot 11
        case 0x5C5D370: return 0x6168F8C; // Modifier fingerprint starts after first instruction
        case 0x646B648: return 0x69F7F38; // COW.GamePlay.PhysicalCCT$$ForceSetPosition
        case 0x6482AA0: return 0x6A0FB9C; // NoRecoil (PlayerAttributes$$GetSpeedByType branch)
        case 0x6483C7C: return 0x6A10D78; // COW.GamePlay.PlayerAttributes$$get_IsAmmoFree
        case 0x6483C84: return 0x6A10D80; // COW.GamePlay.PlayerAttributes$$set_IsAmmoFree
        case 0x6B4964C: return 0x714963C; // GCommon.TransformNode$$get_transform
        case 0x6B49C14: return 0x7149C04; // GCommon.Entity$$get_CachedTransform
        case 0x6B49D04: return 0x7149CF4; // GCommon.Entity$$get_Position
        case 0x6B49E10: return 0x7149E00; // GCommon.Entity$$set_Position
        case 0x6B4A924: return 0x714A914; // GCommon.Entity$$get_UniqueID
        case 0x8CDCAF4: return 0x8D112A8; // UnityEngine.Animator$$get_speed
        case 0x8CDCB44: return 0x8D112F8; // UnityEngine.Animator$$set_speed
        case 0x8D58C18: return 0x8D89900; // UnityEngine.Behaviour$$get_enabled
        case 0x8D58C68: return 0x8D89950; // UnityEngine.Behaviour$$set_enabled
        case 0x8D59C2C: return 0x8D8A914; // UnityEngine.Component$$get_transform
        case 0x8D6C38C: return 0x8D982CC; // UnityEngine.Transform$$get_localPosition
        case 0x8D6C454: return 0x8D983FC; // UnityEngine.Transform$$set_localPosition
        case 0x8D6C5B4: return 0x8D9A120; // UnityEngine.Transform$$get_rotation
        case 0x8D6C68C: return 0x8D9A1F8; // UnityEngine.Transform$$set_rotation
        case 0x8D6C788: return 0x8D9A2F4; // UnityEngine.Transform$$get_localRotation
        case 0x8D6C860: return 0x8D9A3CC; // UnityEngine.Transform$$set_localRotation
        case 0x8D6E900: return 0x8D9C42C; // UnityEngine.Transform$$get_childCount
        case 0x8D6ECE0: return 0x8D9C80C; // UnityEngine.Transform$$IsChildOf
        case 0x8D6EEB0: return 0x8D9C9DC; // UnityEngine.Transform$$GetChild
        case 0x8DE4904: return 0x8E02784; // UnityEngine.Physics$$Raycast
        case 0x8DE4A80: return 0x8E02900; // UnityEngine.PhysicsScene$$Raycast
        case 0x8DF0730: return 0x8E0EDBC; // UnityEngine.RaycastHit$$get_collider
        default: return 0;
    }
}

constexpr uint32_t Hash(uint32_t baseline) {
    switch (baseline) {
        case 0xC5E012EE: return 0x4A0F092B;
        case 0x93FD3984: return 0x08478D89;
        case 0xDFE8FAC6: return 0x728A33FE;
        case 0xA1643E14: return 0x2EACEDFD;
        case 0x10B69D75: return 0x4D20F05C;
        default: return 0;
    }
}

constexpr uint32_t Word(uint32_t baseline) {
    switch (baseline) {
        case 0xBD43CA80: return 0xBD43D280;
        case 0x39465000: return 0x39465000;
        case 0xD65F03C0: return 0xD65F03C0;
        case 0x39065001: return 0x39065001;
        case 0x1E202008: return 0x1E202008;
        case 0x5400036C: return 0x5400036C;
        default: return 0;
    }
}
}
