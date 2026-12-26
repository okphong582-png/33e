#include "KabraxHide.h"
#pragma once
#include "../Core/GameOffsets.h"

#define kGameFacadeTypeInfo      OFF64(GameOffsets::Rva(0xBB46A50))
#define kCurrentGame             OFF64(0x0)
#define kCurrentMatchGame        OFF64(0x8)
#define kMatch                   OFF64(0x90)
#define kMatchLocalPlayer        OFF64(0xD8)
#define kCameraControllerManager OFF64(0xE0)

#define kMainCamera              OFF64(0x20)
#define kCameraInner            OFF64(0x10)

#define kViewMatrixOff          OFF64(0x80)
#define kProjMatrixOff          OFF64(0xC0)
#define kBodyPartTransNode       OFF64(0x10)
#define kHeadNode               OFF64(0x720)//
#define kHipNode                OFF64(0x728)
#define kLeftAnkleNode           OFF64(0x758)
#define kRightAnkleNode          OFF64(0x760)
#define kRightToeNode            OFF64(0x768)
#define kLeftToeNode             OFF64(0x780)
#define kLeftShoulderNode        OFF64(0x788)
#define kRightShoulderNode       OFF64(0x790)
#define kLeftHandNode            OFF64(0x778)
#define kRightHandNode           OFF64(0x718)
#define kLeftElbowNode           OFF64(0x7B0)
#define kRightElbowNode          OFF64(0x7A8)
#define kPlayerIDStruct         OFF64(MIZZE_PLAYER_2D0)
#define kPlayerID               OFF64(0x480)
#define kUserID                 OFF64(0x480)
#define kIsClientBot            OFF64(0x518)
#define kDataPool               0x70
#define kDataPoolInner          0x10
#define kDataPoolEntriesBase    0x20
#define kDataPoolEntryStride    0x8
#define kDataPoolValue          0x18
#define kAimRotation            OFF64(0x68C)
#define kAimRotationAux         OFF64(MIZZE_PLAYER_628)
#define kAvatarManager          OFF64(0x7F0)

#define kVisibleObj             MIZZE_PLAYER_A50
#define kVisibleObjFlags        0x10
#define kISVisibleCamera        0x1
#define kISVisibleDynamicPVS    0x100000
#define kISVisibleFPPMask       0xFFFBFFFF

#define _0x27276BC kAvatarManager

#define _0x28726BD OFF64(0x138)// internal IUmaAvatar m_Avatar; // 0x118 internal IUmaAvatar EEAGBKBMBLD; // 0x128

#define _0x2872DCF OFF64(0x109)// private bool IsVisible; // 0x109


#define kMainCameraTransform    OFF64(0x460)
#define kMyPhysXData            OFF64(MIZZE_PLAYER_1D48)
#define kPhxNpeononogeo         OFF64(0x20)
#define kGhgState               OFF64(0x10)
#define kKnocked                 OFF64(0x13C8)
#define kMatchPlayerDict        0x148
#define kDictEntries            0x18
#define kDictCount              0x20
#define kIl2CppArrayMaxLength   0x18
#define kIl2CppArrayItems       0x20
#define kDictEntryStrideBytePlayer   24
#define kDictEntryValueOffByte       16
#define kTransformInner         0x10
#define kTransformMatrix        0x38
#define kTransformIndex         0x40
#define kMatrixList             0x18
#define kMatrixIndices          0x20
#define kNickname               0x508
#define kStringFirstChar        0x14


// Legacy aliases only; active weapon reads use SilentAimWeapon::OnHand.
// +0x690 is FollowCamera, and +0x7B9 has no verified ammo meaning.
#define kWeaponOnHand           OFF64(0x710)
#define kWeaponCostAmmo         0x7B9
#define kPlayerAttributes       MIZZE_PLAYER_768
#define kShootNoReload          0x111
#define kFastFireOff            0x258 // PlayerAttributes.FireIntervalScale (float)

#define kLastAimingInfoFromWeapon         OFF64(0xF18)
#define kLastAimingInfoFromWeaponBackup   OFF64(0xF20)
#define kLastAimingInfoFromWeaponAdjusted OFF64(0xF28)
#define kLastAimingTargetFromWeapon       OFF64(0xF30)
#define kPlayerViewHitInfo                OFF64(0xBB8)
#define kPlayerTouchHitInfo               OFF64(0xBC8)
#define kHitObjectInfo_HitObject          OFF64(0x18)
#define kHitObjectInfo_HitCollider        OFF64(0x20)
#define kHitObjectInfo_ViewBlocked        OFF64(0x71)
#define kHeadCollider                     OFF64(0x7B8)
#define kRayDir                           OFF64(0x40)
#define kStartPosition                    OFF64(0x4C)
