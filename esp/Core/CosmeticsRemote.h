#pragma once
#include <stdint.h>
#include <stddef.h>
#define COS_PAGE 16384u
#define COS_CODE_SIZE 32768u
#define COS_STATE_SIZE (1024u*1024u)
#define COS_MAGIC UINT64_C(0x4d5a434f53323231)
#define COS_ROWS 32768u
#define COS_PATCHES 2048u
enum CosAPI { C_DOMAIN,C_ASSEMBLIES,C_IMAGE,C_CLASS,C_PARENT,C_METHOD,C_OBJCLASS,C_FIELD,
 C_GET,C_SET,C_FIELDTYPE,C_TYPECLASS,C_VALUETYPE,C_VALUESIZE,C_NEW,C_UNBOX,C_INVOKE,
 C_ROOT,C_TARGET,C_FREE,C_LENGTH,C_OFFSET,C_CLASSTYPE,C_TYPEOBJECT,C_PARAM,C_METHODS,C_ASSIGNABLE,C_GENERIC,C_CLASSNAME,C_METHODNAME,C_PARAMCOUNT,C_API_COUNT };
enum CosStatus { COS_WAIT=0,COS_READY=1,COS_APPLIED=2,COS_RESOURCES=3,COS_UNSUPPORTED=4,
 COS_RESTORED=5,COS_ERROR=6,COS_EXPIRED=7,COS_BUSY=8,COS_LOADING=9 };
typedef struct { uint32_t id,weapon; uint8_t category,slot,level,reserved; } CosRow;
typedef struct { uint32_t serial,action,category,id; } CosCommand;
typedef struct {uint32_t weapon;uint16_t text[48];} CosName;
typedef struct {uint32_t id;uint16_t text[96];} CosItemName;
typedef struct {uint32_t original,clone,parent,resource,weapon,renderers;uint8_t before[64];} CosVisual;
typedef struct {uint32_t id,root,sent;} CosAssets;
typedef struct { uint32_t sequence,status,ack,count; uint32_t selected[3],detail; uint64_t ticks; } CosOutput;
typedef struct { void *field;uint32_t root,group;uint8_t size,category,used,reserved;
 uint8_t before[16],after[16]; } CosPatch;
typedef struct CosState {
 uint64_t magic,original,shared,clock,frequency,gameFacade;
 void *api[C_API_COUNT];
 volatile uint64_t deadline;
 volatile uint32_t inputSequence;
 CosCommand command;
 CosOutput output;
 uint64_t nextTick;
 uint32_t busy,expired,exception,patchCount;
 void *collection,*wardrobe,*weapons,*facadeClass,*modelClass;
 CosPatch patches[COS_PATCHES];
 uint32_t catalogPhase,catalogCursor,catalogRoot,catalogCapacity;
 uint32_t pendingId,pendingCategory,pendingAttempts;
 uint32_t gunIds[64],gunCount,gunCursor;
 uint32_t nameCount,assetCount,downloadOwner,recipeCount,recipes[32];
 CosName names[128];
 CosAssets assets[64];
 uint32_t fistOwner,fistProps,fistChoice,fistBuilt;
 uint32_t outfitOwner,outfitOriginal,outfitApplied,outfitAvatar,outfitLobby;
 uint32_t outfitSelected[22];
 uint64_t outfitSettle;
 uint32_t outfitRebinds,fistAvatar;
 uint32_t enumRoot,itemNameCount,itemNameCursor;
 volatile uint32_t namesSequence;
 uint32_t nameIds[12];
 CosItemName itemNames[128];
 CosVisual back[8],hands[2];
 uint32_t visualOwner;
 CosRow rows[COS_ROWS];
} CosState;
#if defined(__cplusplus)
static_assert(sizeof(CosState)<=COS_STATE_SIZE,"cosmetics state overflow");
#endif
