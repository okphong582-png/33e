// HHGameOffsets_Dump.h -- offsets verified from dump.cs (FFVN, Build 2026-12)
// Nguon: dump.cs (Il2CppDumper, 64.7 MB, 32402 class). Chi ghi nhung offset DOC TRUC TIEP tu dump.
// KHONG doan. Muc nao chua co trong dump thi ghi "UNKNOWN" va phai resolve runtime theo ten.

#ifndef HH_GAME_OFFSETS_DUMP_H
#define HH_GAME_OFFSETS_DUMP_H

// ---- COW.GameFacade (statics) -------------------------------------------
// CurrentMatchGame la STATIC field -> offset trong static_fields object
#define OFF_FACADE__CURRENTMATCHGAME        0x8
#define OFF_FACADE__CURRENTGAME             0x0
#define OFF_FACADE__LOCALPLAYERUSERID       0x58
#define OFF_FACADE__ISPCClient              0x50
#define OFF_FACADE__ISGAMEADMIN             0x140
#define OFF_FACADE__ISOBSERVER              0x15B
#define OFF_FACADE__GAMESERVERMATCHID       0xA8

// ---- COW.MatchGame -----------------------------------------------------
#define OFF_MATCHGAME__M_MATCH              0x90   // COW.GamePlay.HGLGCJPLLHH
#define OFF_MATCHGAME__M_CAMERAMODEMANAGER  0xA8
#define OFF_MATCHGAME__M_CAMERACONTROLLERMGR 0xE0
#define OFF_MATCHGAME__M_LEVELOBJECTMANAGER 0xB0
#define OFF_MATCHGAME__M_ZONEOBJECTMANAGER  0xB8
#define OFF_MATCHGAME__M_METAMANAGER        0xC0
#define OFF_MATCHGAME__M_ISMESSAGENTGEN     0xEE   // m_isSendMsg

// ---- COW.GamePlay.HGLGCJPLLHH (tran dau) -------------------------------
#define OFF_MATCH__LOCALPLAYER              0xD8   // COW.GamePlay.Player (local)
#define OFF_MATCH__PLAYERLIST_A             0x158  // List<Player>
#define OFF_MATCH__PLAYERLIST_B             0x160  // List<Player>
#define OFF_MATCH__PLAYERDICT_ID            0x150  // Dictionary<HMGPJFPFGNN, Player>
#define OFF_MATCH__PLAYERDICT_ID2           0x128
#define OFF_MATCH__PLAYERDICT_ID3           0x130
#define OFF_MATCH__PLAYERDICT_ID4           0x140
#define OFF_MATCH__PLAYERDICT_TEAM          0x180  // Dictionary<byte, MatchTeam>
#define OFF_MATCH__PLAYERDICT_BYTE          0x148  // Dictionary<byte, Player>
#define OFF_MATCH__PLAYERDICT_STRING        0x120  // Dictionary<HMGPJFPFGNN, string> (ten)
#define OFF_MATCH__AIPAWNDICT               0x168  // Dictionary<id, NetworkAIPawn>
#define OFF_MATCH__PLAYER_IDS               0x118  // Dictionary<id, int>

// ---- COW.GamePlay.Player ----------------------------------------------
#define OFF_PLAYER__ORIGINALNICKNAME        0x510  // string
#define OFF_PLAYER__ISCLIENTBOT             0x518  // bool
#define OFF_PLAYER__MAINCAMERATRANSFORM     0x460  // UnityEngine.Transform
#define OFF_PLAYER__TRANSFORMOBJECT         0x13F8 // UnityEngine.GameObject
#define OFF_PLAYER__PLAYERATTRIBUTES        0x7E8  // COW.GamePlay.PlayerAttributes
#define OFF_PLAYER__TEAMMODEID              0x4AC  // uint
#define OFF_PLAYER__SPEED                   0x5D8  // float
#define OFF_PLAYER__TEAMMAPMARK             0x5A4  // Vector3
#define OFF_PLAYER__ISDIEINGONPARACHUTE     0x25F0 // bool
#define OFF_PLAYER__GETINVEHICLE            0x570  // bool m_GetInVehicle

// Player co property get_CurHP/set_CurHP/get_MaxHP/set_MaxHP (method co trong dump)
// nhung backing field da bi doi ten -> CHUA XAC DINH tu dump.cs.
#define OFF_PLAYER__CURHP                   UNKNOWN
#define OFF_PLAYER__MAXHP                   UNKNOWN
#define OFF_PLAYER__POSITION                UNKNOWN

// ---- UnityEngine.Camera ------------------------------------------------
// viewProj khong nam trong dump (native +0xDC) -> giu offset cu, phai kiem bang log.
#define OFF_CAMERA__VIEWPROJ_NATIVE         0xDC   // CHUA XAC MINH BOI DUMP

// ---- Ten class (dung cho il2cpp_class_from_name) ----------------------
#define CLS_FACADE   "COW.GameFacade"
#define CLS_MATCHGAME "COW.MatchGame"
#define CLS_MATCH    "COW.GamePlay.HGLGCJPLLHH"
#define CLS_PLAYER   "COW.GamePlay.Player"
#define CLS_CAMERA   "UnityEngine.Camera"

#endif
