#import <Foundation/Foundation.h>
#import <os/lock.h>
#import <sys/stat.h>
#import <fcntl.h>
#import <unistd.h>

class Vvector3 {
public:
    float x;
    float y;
    float z;
    Vvector3() : x(0), y(0), z(0) {}
    Vvector3(float x1, float y1, float z1) : x(x1), y(y1), z(z1) {}
    Vvector3(const Vvector3 &v);
    ~Vvector3();
};
Vvector3::Vvector3(const Vvector3 &v) : x(v.x), y(v.y), z(v.z) {}
Vvector3::~Vvector3() {}

struct PlayerID {
    uint32_t m_Value;   // 0x00
    uint32_t m_ID;      // 0x04
    uint8_t  m_TeamID;  // 0x08
    uint8_t  m_ShortID; // 0x09
    uint8_t  _pad[0x10 - 0x0A];
    uint64_t m_IDMask;  // 0x10
};

static inline void* RD(void* base, uintptr_t off) {
    return *(void**)((uintptr_t)base + off);
}
static inline bool RDbool(void* base, uintptr_t off) {
    return *(bool*)((uintptr_t)base + off);
}

typedef void message_CHDLJFJCPFN_o;
struct message_DEACEIFBHJK_o;
struct message_CHDLJFJCPFN_o2 {
    void *klass;
    void *monitor;
    bool UDPClientMessageBase_m_GetFromPool;
    uint32_t ALFINFGBOBE;
    uint16_t ECDBFHHNPMI;
    uint16_t EKCONDDBKFO;
    uint32_t BJBPPEBIPFA;
    uint32_t LIIGLCNGOHG;
    int32_t PIAMIOFEBKF;
    uint32_t HCMIEJEBKAL;
    uint8_t ODCJPCEJHPK;
    uint32_t CEDJCPLOLNE;
    message_DEACEIFBHJK_o* CNEICNJFGLM;
    message_DEACEIFBHJK_o* PGDEDHFOMCN;
    monoList<float*> * AALHLOAJLEE;
    uint32_t HOBOHHJNDNH;
    float AILHIPMKJKJ;
    uint64_t LHGGPCFJNOO;
    int8_t ACAKHEABPEJ;
    bool MJIHLDJNHLF;
    bool MBGCAHPACOH;
    monoList<int*> * FIKOAMIDEHL;
    float IOGIIEFAALP;
    bool HDEJLJKNLCI;
};

struct COW_GamePlay_IHAAMHPPLMG_o {
 uint32_t NBPDJAAAFBH;
 uint32_t JEDDPHIHGKL;
 uint8_t IOICFFEKAIL;
 uint8_t PHAFNFOFFDB;
 uint64_t BNFAIDHEHOM;
};

struct DamageInfo2_o{
    void *klass;
    void *monitor;
    int32_t DBLBLKADCNP;
    int32_t KENBMOOEHBG;
    monoString* JANPNJIFOJJ;
    bool NNNADMOFPIE;
    COW_GamePlay_IHAAMHPPLMG_o DHGCIEKPBFA;
    void* GPBDEDFKJNA;
    int32_t PIAMIOFEBKF;
    Vector3 CNEICNJFGLM;
    Vector3 HECJHKEDFEB;
    Vector3 JNLGFLFLBHO;
    uint8_t ACAKHEABPEJ;
    bool MJIHLDJNHLF;
    int32_t LOKIMAEAPCB;
    Dictionary<uint8_t*, void **> *FHLFLAHCIBN;
};

struct DamageInfo_o{

    void *klass;
    void *monitor;
    int32_t DBLBLKADCNP;
    int32_t KENBMOOEHBG;
    monoString* JANPNJIFOJJ;
    bool NNNADMOFPIE;
    COW_GamePlay_IHAAMHPPLMG_o DHGCIEKPBFA;
    void* GPBDEDFKJNA;
    int32_t PIAMIOFEBKF;
    Vector3 CNEICNJFGLM;
    Vector3 HECJHKEDFEB;
    Vector3 JNLGFLFLBHO;
    uint8_t ACAKHEABPEJ;
    bool MJIHLDJNHLF;
    int32_t LOKIMAEAPCB;
    Dictionary<uint8_t*, void **> *FHLFLAHCIBN;
};

namespace Save {
    extern void* DamageInfo;
    extern clock_t AimDelay;
    extern const clock_t AimFPS; // 15 FPS = 1 shot every ~66ms
    const clock_t AimFPS_V6 = CLOCKS_PER_SEC / 20;
}
namespace Save {
    extern void* DamageInfo;
    extern clock_t AimDelay;
    extern const clock_t AimFPS;
     clock_t AimDelayV6 = 0;
}
void* Save::DamageInfo = nullptr;

void DamageInfoHook(void* Player) {
    Save::DamageInfo = Player;
}

std::string monoStringToStdString(monoString* mStr) {
    if (mStr == nullptr) return "";
    return std::string(mStr->toCString());
}

void* get_main() {
    static void* (*func)() = (void *(*)())getRealOffset(Offsets::get_main);
    return func();
}

void* get_transform(void* obj) {
    if (!obj || !Offsets::get_transform) return nullptr;
    static void* (*func)(void*) = (void *(*)(void *))getRealOffset(Offsets::get_transform);
    return func ? func(obj) : nullptr;
}

void* get_transformNode(void* obj) {
    if (!obj || !Offsets::get_transformNode) return nullptr;
    static void* (*func)(void*) = (void *(*)(void *))getRealOffset(Offsets::get_transformNode);
    return func ? func(obj) : nullptr;
}

Vector3 WorldToViewpoint(void* cam, Vector3 pos, int eye) {
    if (!cam || !Offsets::WorldToViewpoint) return Vector3::Zero();
    static Vector3 (*func)(void*, Vector3, int) = (Vector3(*)(void *, Vector3, int))getRealOffset(Offsets::WorldToViewpoint);
    return func ? func(cam, pos, eye) : Vector3::Zero();
}

Vector3 get_position(void* obj) {
    if (!obj || !Offsets::get_position) return Vector3::Zero();
    static Vector3 (*func)(void*) = (Vector3(*)(void *))getRealOffset(Offsets::get_position);
    return func ? func(obj) : Vector3::Zero();
}

bool IsTeammate(void* player) {
    if (!player || !Offsets::Team) return false;
    static bool (*func)(void*, bool) = (bool (*)(void *, bool))getRealOffset(Offsets::Team);
    return func ? func(player, false) : false;
}

static auto IsFalling(void *player) {
    auto (*_IsFalling)(void *player) = (bool (*)(void *))getRealOffset(Offsets::IsFalling);
    return _IsFalling(player);
}

bool get_IsDieing(void* player) {
    static bool (*func)(void*) = (bool (*)(void*))getRealOffset(Offsets::get_IsDieing);
    return player ? func(player) : false;
}

bool get_IsVisible(void* player) {
    static bool (*func)(void*) = (bool (*)(void*))getRealOffset(Offsets::get_IsVisible);
    return player ? func(player) : false;
}

void* GetLocalPlayer(void* game) {
    static void* (*func)(void*) = (void* (*)(void*))getRealOffset(Offsets::GetLocalPlayer);
    return func(game);
}

void* Curent_Match() {
    static void* (*func)(void*) = (void* (*)(void*))getRealOffset(Offsets::CurrentMatch);
    return func(nullptr);
}

void* Camera_main() {
    static void* (*func)(void*) = (void* (*)(void*))getRealOffset(Offsets::Camera_main);
    return func(nullptr);
}

Quaternion GetRotation(void* player) {
    static Quaternion (*func)(void*) = (Quaternion (*)(void*))getRealOffset(Offsets::GetRotation);
    return player ? func(player) : Quaternion();
}

bool get_isLocalTeam(void* player) {
    if (!player || !Offsets::get_isLocalTeam) return false;
    static bool (*func)(void*, bool) = (bool (*)(void*, bool))getRealOffset(Offsets::get_isLocalTeam);
    return func ? func(player, false) : false;
}

bool get_IsSighting(void* player) {
    static bool (*func)(void*) = (bool (*)(void*))getRealOffset(Offsets::get_IsSighting);
    return player ? func(player) : false;
}

bool get_IsFiring(void* player) {
    static bool (*func)(void*) = (bool (*)(void*))getRealOffset(Offsets::get_IsFiring);
    return player ? func(player) : false;
}

bool get_IsWalking(void* player) {
    static bool (*func)(void*) = (bool (*)(void*))getRealOffset(Offsets::get_IsWalking);
    return player ? func(player) : false;
}

bool get_IsCrouching(void* player) {
    static bool (*func)(void*) = (bool (*)(void*))getRealOffset(Offsets::get_IsCrouching);
    return player ? func(player) : false;
}

bool get_InPhysicFreeze(void* player) {
    static bool (*func)(void*) = (bool (*)(void*))getRealOffset(Offsets::get_InPhysicFreeze);
    return player ? func(player) : false;
}

bool IsInVehicle(void* player) {
    static bool (*func)(void*) = (bool (*)(void*))getRealOffset(Offsets::IsInVehicle);
    return player ? func(player) : false;
}

Vector3 WorldToScreenPoint(void* worldCam, Vector3 worldPos) {
    static Vector3 (*func)(void*, Vector3) = (Vector3 (*)(void*, Vector3))getRealOffset(Offsets::WorldToScreenPoint);
    return func(worldCam, worldPos);
}

void* GetHeadPositions(void* player) {
    static void* (*func)(void*) = (void* (*)(void*))getRealOffset(Offsets::GetHeadPositions);
    return player ? func(player) : nullptr;
}

void* Component_GetTransform(void* component) {
    static void* (*func)(void*) = (void *(*)(void*))getRealOffset(Offsets::Component_GetTransform);
    return component ? func(component) : nullptr;
}

Quaternion GetRotationToTheLocation(Vector3 Target, float Height, Vector3 MyEnemy) {
    return Quaternion::LookRotation((Target + Vector3(0, Height, 0)) - MyEnemy, Vector3(0, 1, 0));
}

monoString* get_Nickname(void* player) {
    if (!player || !Offsets::GetNickname) return nullptr;
    static monoString* (*func)(void*) = (monoString* (*)(void*))getRealOffset(Offsets::GetNickname);
    return func ? func(player) : nullptr;
}

Vector3 get_Position(void *player)
{
    if (!player || !Offsets::get_position) return Vector3::Zero();
    return ((Vector3 (*)(void *))getRealOffset(Offsets::get_position))(player);
}

static void* Player_GetHeadCollider(void* player) {
    if (!player || !Offsets::Player_GetHeadCollider) return nullptr;
    typedef void* (*tPlayer_GetHeadCollider)(void*);
    static tPlayer_GetHeadCollider fn = (tPlayer_GetHeadCollider)getRealOffset(Offsets::Player_GetHeadCollider);
    return fn ? fn(player) : nullptr;
}

static Vector3 Transform_GetPosition(void* tf) {
    return get_position(tf);
}

static void* GetTransform(void* player) {
    if (!player || !Offsets::Component_GetTransform) return nullptr;

    typedef void* (*tGetTransform)(void*);
    static tGetTransform fn = (tGetTransform)getRealOffset(Offsets::Component_GetTransform);
    return fn ? fn(player) : nullptr;
}

static void* GetAnimator(void* player) {
    if (!player || !Offsets::Player_AnimSystem) return nullptr;
    return *(void**)((uintptr_t)player + Offsets::Player_AnimSystem);
}

struct UnityRaycastHit1132 {
    float point[3];
    float normal[3];
    uint32_t faceID;
    float distance;
    float uv[2];
    int32_t collider;
    uint8_t pad[8];
};

static inline void* RaycastHit_GetCollider(UnityRaycastHit1132* hit) {
    if (!hit || !Offsets::RaycastHit_GetCollider) return nullptr;
    typedef void* (*tGetCollider)(UnityRaycastHit1132*);
    static tGetCollider fn = (tGetCollider)getRealOffset(Offsets::RaycastHit_GetCollider);
    return fn ? fn(hit) : nullptr;
}

static bool Physics_RaycastDir(Vector3 origin, Vector3 dir, UnityRaycastHit1132* hit, float maxDist, int32_t layerMask) {
    if (!hit || !Offsets::Physics_Raycast) return false;
    typedef bool (*tPhysics_Raycast)(Vector3, Vector3, UnityRaycastHit1132*, float, int32_t);
    static tPhysics_Raycast fn = (tPhysics_Raycast)getRealOffset(Offsets::Physics_Raycast);
    return fn ? fn(origin, dir, hit, maxDist, layerMask) : false;
}

bool IsVisible(void* player) {
    if (!player) return false;
    void* cam = Camera_main();
    void* headCol = Player_GetHeadCollider(player);
    if (!cam || !headCol) return true;

    void* camTF = Component_GetTransform(cam);
    void* headTF = GetHeadPositions(player);
    if (!camTF) return true;

    Vector3 cameraLocation = get_position(camTF);
    Vector3 headLocation = headTF ? get_position(headTF) : get_position(Component_GetTransform(headCol));
    Vector3 delta = headLocation - cameraLocation;
    float dist = sqrtf(delta.x * delta.x + delta.y * delta.y + delta.z * delta.z);
    if (!std::isfinite(dist) || dist <= 0.05f) return true;

    Vector3 dir(delta.x / dist, delta.y / dist, delta.z / dist);
    UnityRaycastHit1132 hit{};
    if (Physics_RaycastDir(cameraLocation, dir, &hit, dist, 12)) {
        void* hitCollider = RaycastHit_GetCollider(&hit);
        if (hitCollider && hitCollider != headCol) {
            return false;
        }
    }
    return true;
}

bool IsClientBot(void* player) {
    return *(bool*)((uintptr_t)player + Offsets::IsClientBot);
}

bool IsAvatar(void* player) {
    return *(bool*)((uintptr_t)player + Offsets::IsAvatarInit);
}

Vector3 GetBonePositionSafe(void* player, uintptr_t fieldOffset) {
    if (!player || !fieldOffset) return Vector3::Zero();
    void* ITF = *(void**)((uintptr_t)player + fieldOffset);
    if (!ITF) return Vector3::Zero();
    void* TF = get_transformNode(ITF);
    return TF ? get_position(TF) : Vector3::Zero();
}

Vector3 GetHipPosition(void* player) { return GetBonePositionSafe(player, Offsets::HipPosition); }
Vector3 GetLeftShoulderPosition(void* player) { return GetBonePositionSafe(player, Offsets::LeftShoulderPosition); }
Vector3 GetRightShoulderPosition(void* player) { return GetBonePositionSafe(player, Offsets::RightShoulderPosition); }
Vector3 GetLeftAnklePosition(void* player) { return GetBonePositionSafe(player, Offsets::LeftAnklePosition); }
Vector3 GetRightAnklePosition(void* player) { return GetBonePositionSafe(player, Offsets::RightAnklePosition); }
Vector3 GetLeftToePosition(void* player) { return GetBonePositionSafe(player, Offsets::LeftToePosition); }
Vector3 GetRightToePosition(void* player) { return GetBonePositionSafe(player, Offsets::RightToePosition); }
Vector3 GetLeftHandPosition(void* player) { return GetBonePositionSafe(player, Offsets::LeftHandPosition); }
Vector3 GetRightHandPosition(void* player) { return GetBonePositionSafe(player, Offsets::RightHandPosition); }
Vector3 GetRightForeArmPosition(void* player) { return GetBonePositionSafe(player, Offsets::RightForeArmPosition); }
Vector3 GetLeftForeArmPosition(void* player) { return GetBonePositionSafe(player, Offsets::LeftForeArmPosition); }

static Vector3 CameraMain(void* player) {
    if (!player || !Offsets::CameraMain) return Vector3::Zero();
    void* tf = *(void**)((uintptr_t)player + Offsets::CameraMain);
    return tf ? get_position(tf) : Vector3::Zero();
}

Vector3 getPosition(void *transform) {
    return transform ? get_position(Component_GetTransform(transform)) : Vector3::Zero();
}

static Vector3 GetForward(void* player) {
    if (!player || !Offsets::GetForward) return Vector3::Zero();
    static Vector3 (*func)(void*) = (Vector3 (*)(void*))getRealOffset(Offsets::GetForward);
    return func ? func(player) : Vector3::Zero();
}

std::string getPlayerNickname(void* player) {
    if (player == nullptr) return "";
    monoString* mStr = get_Nickname(player);
    return monoStringToStdString(mStr);
}

static Vector3 GetHeadPosition(void* player) {
    if (!player) return Vector3::Zero();
    Vector3 b = GetBonePositionSafe(player, Offsets::HeadPosition);
    if (b.x != 0 || b.y != 0 || b.z != 0) return b;
    void* tf = GetHeadPositions(player);
    return tf ? get_position(tf) : Vector3::Zero();
}

Vector3 GetNeckPosition(void* player) {
    if (!player) return Vector3::Zero();
    Vector3 neck = GetBonePositionSafe(player, Offsets::NeckPosition);
    if (std::isfinite(neck.x) && std::isfinite(neck.y) && std::isfinite(neck.z) &&
        (neck.x != 0 || neck.y != 0 || neck.z != 0)) {
        return neck;
    }
    Vector3 head = GetHeadPosition(player);
    Vector3 hip = GetHipPosition(player);
    if (hip.x == 0 && hip.y == 0 && hip.z == 0) {
        return Vector3(head.x, head.y - 0.14f, head.z);
    }
    return head + (hip - head) * 0.25f;
}

Vector3 GetChestPosition(void* player) {
    Vector3 head = GetHeadPosition(player);
    Vector3 foot = get_position(Component_GetTransform(player));

    if (foot == Vector3(0, 0, 0)) {
        foot = Vector3(head.x, head.y - 1.0f, head.z);
    }

    float proportion = 0.75f;
    return head + (foot - head) * proportion;
}

int get_HP(void* player) {
    static int (*func)(void*) = (int (*)(void*))getRealOffset(Offsets::get_HP);
    return func(player);
}

int get_maxHP(void* player) {
    static int (*func)(void*) = (int (*)(void*))getRealOffset(Offsets::get_maxHP);
    return func(player);
}

bool IsLocalPlayer(void* player) {
    static bool (*func)(void*) = (bool (*)(void *))getRealOffset(Offsets::Local);
    return player ? func(player) : false;
}

bool IsMatchRunning(void* match) {
    if (!match) return false;
    return *(int*)((uintptr_t)match + Offsets::Match_State) == 1;
}

static int32_t TakeDamage(void *_this, int32_t KOCMLPLOILD,PlayerID HLJDHPGGODB, void* JIIJIFKKCCB, int32_t BOEIBGAABDL, Vector3 NJMFBKNHMBP, Vector3 DOBOBMFMKBJ, monoList<float *> *NBKBEBFNDBE, void* damagerWeaponDynamicInfo, uint32_t damagerVehicleID) {
    return ((int32_t (*)(void*, int32_t, PlayerID, void*, int32_t, Vector3, Vector3, monoList<float *> *, void*, uint32_t))getRealOffset(Offsets::Player_TakeDamage))(_this, KOCMLPLOILD, HLJDHPGGODB, JIIJIFKKCCB, BOEIBGAABDL, NJMFBKNHMBP, DOBOBMFMKBJ, NBKBEBFNDBE, damagerWeaponDynamicInfo, damagerVehicleID);

}

void* GetHeadTF(void *player)
{
    return ((void* (*)(void *))getRealOffset(Offsets::GetHeadPositions))(player); //public virtual Transform GetHeadTF() { } // okk
}

void* GetHipTF(void *player)
{
    return ((void* (*)(void *))getRealOffset(Offsets::GetHipTF)) (player); //public virtual Transform GetHeadTF() { } // okk
}

void *get_gameObject(void *Pthis)
{
    return ((void* (*)(void *))getRealOffset(Offsets::get_gameObject))(Pthis);//public GameObject get_gameObject() { }->component // okkk
}

void *get_HeadCollider(void *pthis)
{
    return ((void* (*)(void *))getRealOffset(Offsets::get_HeadCollider))(pthis); // okk
}

void *GKHECDLGAJA(void *pthis, void* a1)
{
    return ((void* (*)(void *,void *))getRealOffset(Offsets::GetAimingAttackableEntity))(pthis,a1);
}

monoList<float *> *LCLHHHKFCFP(void *Weapon,void *CAGCICACKCF,void *HFBDJJDICLN,bool LDGHPOPPPNL,void* DamageInfo)
{
    return ((monoList<float *> * (*)(void*,void*,void*,bool,void*))getRealOffset(Offsets::GenerateCheckParams))(Weapon,CAGCICACKCF,HFBDJJDICLN,LDGHPOPPPNL,DamageInfo);// okk
}

static void StartFiring(void *Player, void *WeaponOnHand) {
    void (*_StartFiring)(void *, void *) = (void (*)(void *, void *))getRealOffset(Offsets::Player_StartFiring_Internal);//public override void StartFiring(Weapon weapon) { } // okk
    return _StartFiring(Player, WeaponOnHand);
}

int GetTypeWeapon(void *player)
{
    return ((int (*)(void *))getRealOffset(Offsets::Weapon_GetType))(player); //wrong
}

static void *GetWeaponOnHand1(void *local) {
    void *(*_GetWeaponOnHand1)(void *local) = (void *(*)(void *))getRealOffset(Offsets::GetWeaponOnHand);//public Weapon GetWeaponOnHand() { } //okk
    return _GetWeaponOnHand1(local);
}

static int GetWeapon(void* enemy) {
    int (*GetWeapon)(void *player) = (int(*)(void *))getRealOffset(Offsets::GetItemDataID);// public uint IDOGDPOPGAI() { },public uint GetItemDataID() { }-> class ItemBase

    return GetWeapon(enemy); 
}

static void SwapWeapon(void *player, int POFFNNMOOBM, bool GDKLMFLNNGM) {
    void (*_SwapWeapon)(void *player, int POFFNNMOOBM, bool GDKLMFLNNGM) = (void (*)(void *, int, bool))getRealOffset(Offsets::ChangeInventoryOnHand); // okk
    _SwapWeapon(player, POFFNNMOOBM, GDKLMFLNNGM);
}

void *Alloc()
{
    return ((void* (*)(void *))getRealOffset(Offsets::Alloc))(0);
}


void *AllocCopyFrom()
{
    return ((void* (*)(void *))getRealOffset(Offsets::AllocCopyFrom))(Alloc());
}

static void set_aim_manual(void* player, Quaternion look, bool needCount = true)
{
    if (!player)
        return;

    *(Quaternion*)((uintptr_t)player + Offsets::Player_AimQuaternion) = look;

    if (needCount)
    {
        (*(uint32_t*)((uintptr_t)player + Offsets::Player_AimCounter))++;
    }
}

static inline double NowSec() {
#ifdef __OBJC__
    return CACurrentMediaTime();
#else
    using namespace std::chrono;
    static const steady_clock::time_point t0 = steady_clock::now();
    return duration<double>(steady_clock::now() - t0).count();
#endif
}

static inline bool IsValidPlayerID(const PlayerID& id) {
    return (id.m_ID != 0u) || (id.m_Value != 0u) || (id.m_IDMask != 0ull);
}
static inline bool ReadPlayerID(void* base, uintptr_t off, PlayerID& out) {
    if (!base) return false;
    std::memcpy(&out, (void*)((uintptr_t)base + off), sizeof(PlayerID));
    return true;
}

static bool IsSpectating_ByIDs_Gated(void* match) {
    if (!match) return false;
    PlayerID localId{}, traceId{};
    if (!ReadPlayerID(match, Offsets::LocalPlayerID,  localId))  return false; 
    if (!ReadPlayerID(match, Offsets::TracePlayerID, traceId))  return false; 
    if (!IsValidPlayerID(localId) || !IsValidPlayerID(traceId)) return false;
    return std::memcmp(&localId, &traceId, sizeof(PlayerID)) != 0;
}

static inline void CollectMatchPlayers(void* match, std::vector<void*>& out) {
    out.clear();
    if (!match || !Offsets::MatchPlayers) return;
    uintptr_t dict = *(uintptr_t*)((uintptr_t)match + Offsets::MatchPlayers);
    if (!dict) return;
    int32_t count = *(int32_t*)(dict + 0x20);     // _count
    uintptr_t entries = *(uintptr_t*)(dict + 0x18); // _entries
    if (!entries) return;
    int32_t capacity = *(int32_t*)(entries + 0x18); // Il2CppArray max_length
    if (capacity <= 0 || capacity > 256 || count <= 0 || count > capacity) return;
    const uintptr_t items = entries + 0x20;
    for (int32_t i = 0; i < count; ++i) {
        const uintptr_t entry = items + (uintptr_t)i * 24;
        int32_t hash = *(int32_t*)(entry + 0);
        if (hash < 0) continue;
        void* p = *(void**)(entry + 16);
        if (p) out.push_back(p);
    }
}

static bool IsSpectating_Strong_Debounced(void* match) {
    if (!match) return false;
    void* owner = RD(match, Offsets::LocalPlayer);
    if (!owner) return false;
    const bool alive = (get_HP(owner) > 0) && !get_IsDieing(owner) && !RDbool(owner, Offsets::IsPendingRevive);
    if (alive) return false;
    if (Offsets::IsLocalObservered) {
        typedef bool (*tObs)(void*);
        static tObs fn = (tObs)getRealOffset(Offsets::IsLocalObservered);
        if (fn && fn(owner)) return true;
    }
    return false;
}

bool IsTargetInPlayerView(void* player, void* target) {
    if (!player || !target) return false;
    void* cam = Camera_main();
    if (!cam) return true;
    Vector3 playerForward = GetForward(Component_GetTransform(cam));
    Vector3 delta = GetHeadPosition(target) - CameraMain(player);
    float len = sqrtf(delta.x * delta.x + delta.y * delta.y + delta.z * delta.z);
    if (!std::isfinite(len) || len <= 0.01f) return false;
    Vector3 playerToTarget(delta.x / len, delta.y / len, delta.z / len);
    float dot = Vector3::Dot(playerForward, playerToTarget);
    return dot > 0.0f;
}

static void Transform_INTERNAL_SetPosition(void *player, Vvector3 inn) {
    void (*_Transform_INTERNAL_SetPosition)(void *transform, Vvector3 in) = (void (*)(void *, Vvector3))getRealOffset(Offsets::Transform_INTERNAL_SetPosition); // ATUALIZADA 100%
    _Transform_INTERNAL_SetPosition(player, inn); // private void set_position_Injected(ref Vector3 value) { }
}

static Vector3 Transform_INTERNAL_GetPosition(void *player) {
    Vector3 out = Vector3::Zero();
    void (*_Transform_INTERNAL_GetPosition)(void *transform, Vector3 * out) = (void (*)(void *, Vector3 *))getRealOffset(Offsets::Transform_INTERNAL_GetPosition);
    _Transform_INTERNAL_GetPosition(player, &out);
    return out;
}

bool IsWithinFOV(float x, float y, float centerX, float centerY, float fovRadius) {
    float dx = x - centerX;
    float dy = y - centerY;
    return (dx * dx + dy * dy) <= (fovRadius * fovRadius);
}

Quaternion GetRotationToLocation(Vector3 targetLocation, float y_bias, Vector3 myLoc) {
    Vector3 direction = (targetLocation + Vector3(0, y_bias, 0)) - myLoc;
    return Quaternion::LookRotation(direction, Vector3::Up());
}

static void set_aim(void* player, Quaternion look) {
    typedef void (*tSetAim)(void*, Quaternion);
    static tSetAim fn = (tSetAim)getRealOffset(Offsets::set_aim);
    if (fn && player)
        fn(player, look);
}

void *get_CurrentLocalPlayer() {
    void *(*_get_CurrentLocalPlayer)(void *player) = (void *(*)(void *))getRealOffset(Offsets::get_CurrentLocalPlayer);
    return _get_CurrentLocalPlayer(nullptr);
}