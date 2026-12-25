// Executes the production remote C helpers with a fake IL2CPP field/GC API.
// Tests restoration and catalog bounds without requiring an iPhone or Unity.
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <assert.h>
#include "../esp/Core/CosmeticsRemote.c"
typedef struct {int size,reference;} MockType;
typedef struct {const char*name;size_t offset;MockType*type;} MockField;
typedef struct {MockField*fields;int count;} MockClass;
typedef struct {MockClass*c;uint32_t mesh,id,weapon;uint8_t slot,level;void*entries;} MockObj;
static MockType u4={4,0},u1={1,0},reference={8,1},vec={12,0};
static MockField fields[]={
 {"mesh",offsetof(MockObj,mesh),&u4},{"iID",offsetof(MockObj,id),&u4},
 {"WeaponID",offsetof(MockObj,weapon),&u4},{"wardrobeType",offsetof(MockObj,slot),&u1},
 {"SkinLevel",offsetof(MockObj,level),&u1},{"entries",offsetof(MockObj,entries),&reference},
 {"m_dictIdToWardrobeData",offsetof(MockObj,entries),&reference}
};
static MockClass c={fields,7};static void*roots[8192];static uint32_t handles=0,sets=0;
static P objclass(P o){return o?((MockObj*)o)->c:0;}
static P getfield(P klass,const char*name){MockClass*k=klass;for(int i=0;i<k->count;i++)if(!strcmp(k->fields[i].name,name))return &k->fields[i];return 0;}
static void fieldget(P o,P f,P v){MockField*m=f;memcpy(v,(char*)o+m->offset,m->type->size);}
static void fieldset(P o,P f,P v){MockField*m=f;memcpy((char*)o+m->offset,v,m->type->size);++sets;}
static P fieldtype(P f){return ((MockField*)f)->type;}
static P typeclass(P t){return t;}
static uint8_t isvalue(P t){return !((MockType*)t)->reference;}
static int valuesize(P t,uint32_t*a){*a=4;return ((MockType*)t)->size;}
static uint32_t newroot(P o,uint8_t pinned){(void)pinned;assert(handles+1<8192);roots[++handles]=o;return handles;}
static P getroot(uint32_t h){assert(h<=handles);return roots[h];}
static void freeroot(uint32_t h){assert(h<=handles);roots[h]=0;}
typedef struct {int32_t hash,next;uint32_t key,pad;MockObj*value;} Entry;
typedef struct {uint64_t header[3];size_t length;Entry items[3];} Array;
static size_t length(P a){return ((Array*)a)->length;}
static void initMock(CosState*s){memset(s,0,sizeof(*s));s->magic=COS_MAGIC;
 s->api[C_OBJCLASS]=objclass;s->api[C_FIELD]=getfield;s->api[C_GET]=fieldget;s->api[C_SET]=fieldset;
 s->api[C_FIELDTYPE]=fieldtype;s->api[C_TYPECLASS]=typeclass;s->api[C_VALUETYPE]=isvalue;s->api[C_VALUESIZE]=valuesize;
 s->api[C_ROOT]=newroot;s->api[C_TARGET]=getroot;s->api[C_FREE]=freeroot;s->api[C_LENGTH]=length;
}
static uint64_t fakeTime=10;static int originals=0;
static uint64_t clockMock(void){return fakeTime;}
static void originalMock(P o,P i){(void)o;(void)i;++originals;}
int main(void){
 static CosState state;CosState*s=&state;initMock(s);MockObj a={&c,11,100,42,3,7,0},b={&c,99,200,42,3,7,0};
 assert(patch(s,&a,&b,"mesh",42));assert(a.mesh==99&&a.id==100&&a.weapon==42);assert(s->patchCount==1);
 undo(s,0,42);assert(a.mesh==11&&s->patchCount==0);puts("PASS visual value write and exact restore; IDs unchanged");
 assert(patch(s,&a,&b,"mesh",42));a.mesh=555;undo(s,0,42);assert(a.mesh==555);puts("PASS restore preserves a newer game write");
 a.mesh=11;assert(patch(s,&a,&b,"mesh",42));MockObj other={&c,13,101,43,4,2,0};assert(patch(s,&other,&b,"mesh",43));
 undo(s,0,42);assert(a.mesh==11&&other.mesh==99);undo(s,0,43);assert(other.mesh==13);puts("PASS independent weapon groups restore separately");
 unsigned before=sets;assert(!patch(s,&a,&b,"entries",42));assert(!patch(s,&a,&b,"missing",42));assert(sets==before);puts("PASS managed references and unknown fields rejected");
 initMock(s);s->original=(uintptr_t)originalMock;s->clock=(uintptr_t)clockMock;s->deadline=0;s->expired=1;
 CosmeticsRemoteDispatch(0,0,s);assert(originals==1&&s->output.ticks==0);s->deadline=20;s->nextTick=30;CosmeticsRemoteDispatch(0,0,s);assert(originals==2&&s->output.ticks==0);puts("PASS original game update preserved on expiry and throttling");
 assert(sizeof(CosState)<=COS_STATE_SIZE);printf("PASS state size %zu <= %u bytes\n",sizeof(CosState),COS_STATE_SIZE);
 return 0;
}
