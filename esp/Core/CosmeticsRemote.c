// Freestanding, position independent Unity main-thread callback. Build through
// build-cosmetics-remote.py: all instructions and literals share one signed page.
#include "CosmeticsRemote.h"
typedef void *P;
#define API(s,n,ret,...) ((ret(*)(__VA_ARGS__))((s)->api[n]))
static void copy(void *d,const void *v,size_t n){volatile uint8_t *a=d;const volatile uint8_t*b=v;while(n--)*a++=*b++;}
static int equal(const void*a,const void*b,size_t n){const uint8_t*x=a,*y=b;while(n--)if(*x++!=*y++)return 0;return 1;}
static int same(const char*a,const char*b){if(!a||!b)return 0;while(*a&&*a==*b){a++;b++;}return *a==*b;}
static P cls(CosState*s,P o){return o?API(s,C_OBJCLASS,P,P)(o):0;}
static P type(CosState*s,const char*ns,const char*name){
 size_t n=0;P d=API(s,C_DOMAIN,P,void)();P*a=API(s,C_ASSEMBLIES,P*,P,size_t*)(d,&n);
 if(!a||n>512)return 0;
 for(size_t i=0;i<n;i++){P im=API(s,C_IMAGE,P,P)(a[i]);P c=API(s,C_CLASS,P,P,const char*,const char*)(im,ns,name);if(c)return c;}return 0;
}
static P method(CosState*s,P c,const char*name,int count){
 for(unsigned i=0;c&&i<16;i++,c=API(s,C_PARENT,P,P)(c)){
  P m=API(s,C_METHOD,P,P,const char*,int)(c,name,count);if(m)return m;
 }return 0;
}
static P invoke(CosState*s,P c,P obj,const char*name,int n,P*args){
 P m=method(s,c,name,n),exception=0;if(!m){s->exception=1;return 0;}
 P value=API(s,C_INVOKE,P,P,P,P*,P*)(m,obj,args,&exception);if(exception)s->exception=1;return exception?0:value;
}
static P call(CosState*s,P o,const char*n,int count,P*args){if(!o)return 0;P c=cls(s,o);P self=API(s,C_VALUETYPE,uint8_t,P)(c)?API(s,C_UNBOX,P,P)(o):o;return invoke(s,c,self,n,count,args);}
static P typedMethod(CosState*s,P c,const char*name,int count,unsigned index,P actual){
 for(unsigned depth=0;c&&depth<16;depth++,c=API(s,C_PARENT,P,P)(c)){
  P iter=0,m;while((m=API(s,C_METHODS,P,P,P*)(c,&iter))){
   if(API(s,C_GENERIC,uint8_t,P)(m)||API(s,C_PARAMCOUNT,uint32_t,P)(m)!=(unsigned)count||!same(API(s,C_METHODNAME,const char*,P)(m),name))continue;
   P t=API(s,C_TYPECLASS,P,P)(API(s,C_PARAM,P,P,uint32_t)(m,index));
   if(t&&API(s,C_ASSIGNABLE,uint8_t,P,P)(t,actual))return m;
  }
 }return 0;
}
static P invokeMethod(CosState*s,P m,P o,P*a){P exception=0;if(!m)return 0;P result=API(s,C_INVOKE,P,P,P,P*,P*)(m,o,a,&exception);if(exception)s->exception=1;return exception?0:result;}
static uint32_t value(CosState*s,P boxed){P p=boxed?API(s,C_UNBOX,P,P)(boxed):0;uint32_t v=0;if(p)copy(&v,p,4);return v;}
static int boolean(CosState*s,P o,const char*n){P b=call(s,o,n,0,0);return b&&*(uint8_t*)API(s,C_UNBOX,P,P)(b);}
static P field(CosState*s,P o,const char*n){P c=cls(s,o);return c?API(s,C_FIELD,P,P,const char*)(c,n):0;}
static int get(CosState*s,P o,const char*n,void*out){P f=field(s,o,n);if(!f)return 0;API(s,C_GET,void,P,P,P)(o,f,out);return 1;}
static P ref(CosState*s,P o,const char*n){P v=0;get(s,o,n,&v);return v;}
static uint32_t number(CosState*s,P o,const char*n){uint32_t v=0;get(s,o,n,&v);return v;}
static uint8_t byte(CosState*s,P o,const char*n){uint8_t v=0;get(s,o,n,&v);return v;}
static P singleton(CosState*s,const char*ns,const char*n){P c=type(s,ns,n);return c?invoke(s,c,0,"get_instance",0,0):0;}
static uint32_t root(CosState*s,P o){return o?API(s,C_ROOT,uint32_t,P,uint8_t)(o,0):0;}
static P target(CosState*s,uint32_t h){return h?API(s,C_TARGET,P,uint32_t)(h):0;}
static void release(CosState*s,uint32_t*h){if(*h)API(s,C_FREE,void,uint32_t)(*h);*h=0;}
static P model(CosState*s,const char*name){P c=type(s,"COW",name);if(!c)return 0;P t=API(s,C_TYPEOBJECT,P,P)(API(s,C_CLASSTYPE,P,P)(c));P a[]={t};return call(s,singleton(s,"GCommon","UIModelManager"),"GetModel",1,a);}
static P parameterList(CosState*s,P method,unsigned index){P t=API(s,C_PARAM,P,P,uint32_t)(method,index);P c=t?API(s,C_TYPECLASS,P,P)(t):0;P o=c?API(s,C_NEW,P,P)(c):0;if(o)call(s,o,".ctor",0,0);return o;}
static void addResource(CosState*s,P list,uint32_t id){if(!id)return;P a[]={&id};call(s,list,"Add",1,a);}
static int assetsReady(CosState*s,P data){
 uint32_t id=number(s,data,"iID");if(!id)return 0;P downloader=model(s,"UIModelOptionalDownload");if(!downloader)return 0;
 unsigned i=0;for(;i<s->assetCount;i++)if(s->assets[i].id==id)break;
 if(i==s->assetCount){if(i>=64){i=id%64;release(s,&s->assets[i].root);}else ++s->assetCount;
  P m=method(s,cls(s,downloader),"DownloadMutileRes",4);if(!m)return 0;P list=parameterList(s,m,0);if(!list)return 0;
  P args[]={&id};P all=call(s,model(s,"UIModelWeaponSkinUpgrader"),"GetNeedDownloadResListBySkinId",1,args);uint32_t n=all?value(s,call(s,all,"get_Count",0,0)):0;
  if(n>256)return 0;for(uint32_t j=0;j<n;j++){P a[]={&j};addResource(s,list,value(s,call(s,all,"get_Item",1,a)));}
  #define RES(n) addResource(s,list,number(s,data,n))
  RES("inGameRes3P");RES("inGameRes1P");RES("BackRes");RES("ParticleRes");RES("FireEffect");RES("SecondFireEffect");RES("IngameKillEffect");RES("IngameHitEffect");RES("HUDHitEffect");
  #undef RES
  #define GETRES(n) addResource(s,list,value(s,call(s,data,n,0,0)))
  GETRES("get_inGameRes3PSecond");GETRES("get_ParticleResSecond");GETRES("get_PreviewMeleeRunEffect");GETRES("get_FireSound");
  #undef GETRES
  s->assets[i].id=id;s->assets[i].root=root(s,list);s->assets[i].sent=0;
 }
 P list=target(s,s->assets[i].root);uint32_t n=value(s,call(s,list,"get_Count",0,0));if(n>320)return 0;int missing=0;
 for(uint32_t j=0;j<n;j++){P a[]={&j};uint32_t res=value(s,call(s,list,"get_Item",1,a));P b[]={&res};P yes=call(s,downloader,"NeedDownloadRes",1,b);if(!yes)return 0;if(*(uint8_t*)API(s,C_UNBOX,P,P)(yes))missing=1;}
 if(missing&&!s->assets[i].sent){uint8_t no=0,yes=1,match=invoke(s,s->facadeClass,0,"CurrentMatch",0,0)!=0;P a[]={list,&no,&match,&yes};s->exception=0;call(s,downloader,"DownloadMutileRes",4,a);if(!s->exception)s->assets[i].sent=1;}
 return !missing;
}
static P skin(CosState*s,uint32_t id){P a[]={&id};return call(s,s->collection,"FindWeaponSkinDataById",1,a);}
static P cloth(CosState*s,uint32_t id){P a[]={&id};return call(s,s->wardrobe,"FindAvatarWardrobeDataById",1,a);}
static P local(CosState*s){return invoke(s,s->facadeClass,0,"GetLocalPlayerOrObServer",0,0);}
static P avatar(CosState*s,uint32_t*lobby){
 P match=invoke(s,s->facadeClass,0,"CurrentMatch",0,0);*lobby=!match;
 if(match){P p=local(s);if(!p||!boolean(s,p,"IsLocalPlayer"))return 0;return call(s,p,"GetAvatarManager",0,0);}
 P c=type(s,"COW","UIMaleAvatar");P o=invoke(s,c,0,"GetLocalAvatar",0,0);
 return o&&boolean(s,o,"get_IsAvatarReady")?o:0;
}
static void refresh(CosState*s){P p=local(s);P a=call(s,p,"GetAvatarManager",0,0);if(a){call(s,a,"RefreshWeaponModel",0,0);call(s,a,"RefreshBackMountWeapon",0,0);}}
static void undo(CosState*s,int category,uint32_t group){
 for(unsigned i=s->patchCount;i;i--){CosPatch*p=&s->patches[i-1];
  if(!p->used||(category>=0&&p->category!=category)||(group&&p->group!=group))continue;
  P obj=target(s,p->root);uint8_t v[16]={0};
  if(obj){API(s,C_GET,void,P,P,P)(obj,p->field,v);if(equal(v,p->after,p->size))API(s,C_SET,void,P,P,P)(obj,p->field,p->before);}
  release(s,&p->root);p->used=0;
 }
 while(s->patchCount&&!s->patches[s->patchCount-1].used)--s->patchCount;
}
static int patch(CosState*s,P obj,P source,const char*name,uint32_t group){
 P f=field(s,obj,name),sf=field(s,source,name);if(!f||!sf)return 0;
 P t=API(s,C_TYPECLASS,P,P)(API(s,C_FIELDTYPE,P,P)(f));
 P st=API(s,C_TYPECLASS,P,P)(API(s,C_FIELDTYPE,P,P)(sf));
 if(!t||t!=st||!API(s,C_VALUETYPE,uint8_t,P)(t))return 0;
 uint32_t align=0;int n=API(s,C_VALUESIZE,int,P,uint32_t*)(t,&align);
 if(n<=0||n>16)return 0;
 uint8_t current[16],wanted[16];API(s,C_GET,void,P,P,P)(obj,f,current);API(s,C_GET,void,P,P,P)(source,sf,wanted);if(equal(current,wanted,n))return 1;
 unsigned i=0;while(i<s->patchCount&&s->patches[i].used)++i;
 if(i==COS_PATCHES)return 0;if(i==s->patchCount)++s->patchCount;
 CosPatch*p=&s->patches[i];p->used=0;p->root=root(s,obj);if(!p->root)return 0;
 p->field=f;p->group=group;p->category=0;p->size=n;
 API(s,C_GET,void,P,P,P)(obj,f,p->before);API(s,C_GET,void,P,P,P)(source,sf,p->after);
 p->used=1;API(s,C_SET,void,P,P,P)(obj,f,p->after);return 1;
}
static int patchResource(CosState*s,P obj,const char*name,P source,const char*src,uint32_t group){
 // Both fields must be four-byte ResourceID values. Never copy object pointers.
 P f=field(s,obj,name),sf=field(s,source,src);if(!f||!sf)return 0;
 P t=API(s,C_TYPECLASS,P,P)(API(s,C_FIELDTYPE,P,P)(f));P st=API(s,C_TYPECLASS,P,P)(API(s,C_FIELDTYPE,P,P)(sf));
 uint32_t align=0;if(t!=st||!t||!API(s,C_VALUETYPE,uint8_t,P)(t)||API(s,C_VALUESIZE,int,P,uint32_t*)(t,&align)!=4)return 0;
 uint32_t current=0,wanted=0;API(s,C_GET,void,P,P,P)(obj,f,&current);API(s,C_GET,void,P,P,P)(source,sf,&wanted);if(current==wanted)return 1;
 unsigned i=0;while(i<s->patchCount&&s->patches[i].used)++i;if(i==COS_PATCHES)return 0;if(i==s->patchCount)++s->patchCount;
 CosPatch*p=&s->patches[i];p->root=root(s,obj);if(!p->root)return 0;p->field=f;p->group=group;p->category=0;p->size=4;
 API(s,C_GET,void,P,P,P)(obj,f,p->before);API(s,C_GET,void,P,P,P)(source,sf,p->after);p->used=1;API(s,C_SET,void,P,P,P)(obj,f,p->after);return 1;
}
static int gunStage(CosState*s,P selected,P wd,P original,uint32_t weapon){
 P base=ref(s,wd,"MHMGCLILKGJ");
 if(!base||!number(s,selected,"inGameRes3P"))return 0;
 if(!patchResource(s,base,"PCEHLBBMCPE",selected,"inGameRes3P",weapon)||
    !patchResource(s,base,"MCKPDFBBAHA",selected,"inGameRes3P",weapon)||
    (number(s,selected,"previewRes")&&!patchResource(s,base,"BNBJAEJAAGA",selected,"previewRes",weapon)))return 0;
 if(!original||original==selected)return 1;
 // Explicit visual allowlist. iID, WeaponID, level stats and ownership untouched.
 #define VISUAL(n) if(!patch(s,original,selected,n,weapon))return 0
 VISUAL("previewRes");VISUAL("inGameRes1P");VISUAL("inGameRes3P");VISUAL("PreviewBackRes");VISUAL("BackRes");VISUAL("ParticleRes");VISUAL("FireEffect");VISUAL("SecondFireEffect");VISUAL("IngameHitEffect");VISUAL("HUDHitEffect");VISUAL("IngameKillEffect");VISUAL("PreviewKillEffect");VISUAL("PreviewShootEffect");VISUAL("PreviewHitEffect");VISUAL("IngameSwitchGunFemale");VISUAL("IngameSwitchGunMale");VISUAL("FireSoundMuffler");VISUAL("SecondFireSound");VISUAL("KnockDownUIFXRes");VISUAL("HudKillNotiEmoteRes");
 #undef VISUAL
 return 1;
}
static P liveWeapon(CosState*s,uint32_t weapon){
 P held=call(s,local(s),"GetWeaponOnHand",0,0);P data=ref(s,held,"PIILKNEHNLB");
 if(!data||value(s,call(s,data,"GetId",0,0))!=weapon)return 0;
 uint32_t own=number(s,held,"IEBKOLOPAMP"),normal=number(s,data,"ENDGMIAMJMJ");return own&&own!=normal?0:held;
}
static int gun(CosState*s,uint32_t id){
 P selected=skin(s,id);uint32_t weapon=number(s,selected,"WeaponID");if(!selected||weapon<=1)return COS_UNSUPPORTED;
 if(!assetsReady(s,selected))return COS_RESOURCES;
 P args[]={&weapon};P wd=call(s,s->weapons,"BNEMDOBCFDJ",1,args);
 if(!wd||value(s,call(s,wd,"GetId",0,0))!=weapon)return COS_WAIT;
 P original=skin(s,number(s,wd,"ENDGMIAMJMJ"));
 undo(s,0,weapon);
 if(!gunStage(s,selected,wd,original,weapon))goto fail;
 P held=liveWeapon(s,weapon);
 if(held){P data=ref(s,held,"PIILKNEHNLB"),cached=ref(s,held,"AACBEDHIPMG");
  if((data!=wd||cached!=original)&&!gunStage(s,selected,data,cached,weapon))goto fail;
 }
 refresh(s);return COS_APPLIED;
 fail:undo(s,0,weapon);return COS_ERROR;
}
static void gunsTick(CosState*s){
 if(!s->gunCount)return;uint32_t id=s->gunIds[s->gunCursor++%s->gunCount];P selected=skin(s,id);uint32_t weapon=number(s,selected,"WeaponID"),res=number(s,selected,"inGameRes3P");
 P a[]={&weapon};P wd=call(s,s->weapons,"BNEMDOBCFDJ",1,a);P item=ref(s,wd,"MHMGCLILKGJ");
 int changed=item&&number(s,item,"MCKPDFBBAHA")!=res;
 P held=call(s,local(s),"GetWeaponOnHand",0,0),data=ref(s,held,"PIILKNEHNLB");
 if(data){uint32_t wid=value(s,call(s,data,"GetId",0,0));
  for(unsigned i=0;i<s->gunCount;i++){P sel=skin(s,s->gunIds[i]);if(number(s,sel,"WeaponID")!=wid||!liveWeapon(s,wid))continue;
   P liveItem=ref(s,data,"MHMGCLILKGJ"),cache=ref(s,held,"AACBEDHIPMG");uint32_t want=number(s,sel,"inGameRes3P");
   if((liveItem&&number(s,liveItem,"MCKPDFBBAHA")!=want)||(cache&&number(s,cache,"inGameRes3P")!=want)){gun(s,s->gunIds[i]);if(wid==weapon)changed=0;}break;
  }
 }
 if(changed)gun(s,id);
}
static P listCopy(CosState*s,P from){
 if(!from)return 0;P list=API(s,C_NEW,P,P)(cls(s,from));if(!list)return 0;
 call(s,list,".ctor",0,0);uint32_t n=value(s,call(s,from,"get_Count",0,0));if(n>64)return 0;
 for(uint32_t i=0;i<n;i++){P args[]={&i};uint32_t id=value(s,call(s,from,"get_Item",1,args));P a[]={&id};call(s,list,"Add",1,a);}return list;
}
static P defaults(CosState*s,uint32_t id){P a[]={&id};P suit=call(s,singleton(s,"COW","AvatarProfileDataManager"),"GetDefaultAvatarSuitDataByAvatarID",1,a);return call(s,suit,"GetClothesIDs",0,0);}
static int listEqual(CosState*s,P a,P b){
 if(!a||!b)return 0;uint32_t n=value(s,call(s,a,"get_Count",0,0));if(n>64||value(s,call(s,b,"get_Count",0,0))!=n)return 0;
 for(uint32_t i=0;i<n;i++){P ar[]={&i};uint32_t id=value(s,call(s,a,"get_Item",1,ar));P br[]={&id};
  P yes=call(s,b,"Contains",1,br);if(!yes||!*(uint8_t*)API(s,C_UNBOX,P,P)(yes))return 0;
 }return 1;
}
static P clothes(CosState*s,P owner,uint32_t lobby,uint32_t*avatarID){
 if(lobby){P st=call(s,owner,"GetCurrentState",0,0);if(!byte(s,st,"IsLocalAvatar"))return 0;*avatarID=number(s,st,"AvatarID");return ref(s,st,"Clothes");}
 if(byte(s,owner,"IsRecycled")||!boolean(s,owner,"get_DynamicAvatarReady"))return 0;
 P data=ref(s,owner,"m_PAvatarData");*avatarID=number(s,data,"OHCOPGAAJOE");return ref(s,data,"AILGCJDJFPE");
}
static int dress(CosState*s,P owner,uint32_t lobby,P list){
 s->exception=0;
 if(lobby){P st=call(s,owner,"GetCurrentState",0,0);P clone=st?API(s,C_NEW,P,P)(cls(s,st)):0;if(!clone)return 0;
  call(s,clone,".ctor",0,0);P a[]={clone};call(s,st,"CloneTo",1,a);uint64_t zero=0;uint8_t yes=1;P b[]={list,&zero,&yes};call(s,clone,"SetClothes",3,b);P c[]={clone};call(s,owner,"ForceUpdateState",1,c);
 }else{uint8_t no=0;P a[]={list,&no};call(s,owner,"ChangeAvatarCloth",2,a);}return !s->exception;
}
static void outfitRestore(CosState*s){
 P own=target(s,s->outfitOwner);if(own){uint32_t l=0,id=0;P current=avatar(s,&l);P cl=current?clothes(s,current,l,&id):0;
  if(current==own&&l==s->outfitLobby&&id==s->outfitAvatar&&listEqual(s,cl,target(s,s->outfitApplied)))dress(s,own,l,target(s,s->outfitOriginal));
 }
 release(s,&s->outfitOwner);release(s,&s->outfitOriginal);release(s,&s->outfitApplied);for(int i=0;i<22;i++)s->outfitSelected[i]=0;
}
static int recipeReady(CosState*s,P data,P owner,uint32_t lobby,uint32_t id){
 uint8_t female=boolean(s,owner,lobby?"IsCurrentModelFemale":"IsFemale");P a[]={&id,&female};
 uint32_t recipe=value(s,call(s,data,lobby?"GetLobbyRecipeForAvatar":"GetGameRecipeForAvatar",2,a));if(!recipe)return -1;
 uint8_t yes=1;P context=lobby?0:ref(s,owner,"INFLAFGHMLA");P b[]={&recipe,&yes,&yes,context};
 if(target(s,s->downloadOwner)!=owner){release(s,&s->downloadOwner);s->downloadOwner=root(s,owner);s->recipeCount=0;}
 unsigned i=0;for(;i<s->recipeCount;i++)if(s->recipes[i]==recipe)break;
 if(i==s->recipeCount){
  P m=method(s,s->modelClass,"GetRecipeResID",4);if(!m)return 0;P resources=parameterList(s,m,1);uint8_t no=0;P a[]={&recipe,&resources,&no,&yes};
  s->exception=0;invoke(s,s->modelClass,0,"GetRecipeResID",4,a);if(s->exception||!resources)return 0;
  P downloader=model(s,"UIModelOptionalDownload");if(!downloader)return 0;uint8_t match=!lobby;P d[]={resources,&no,&match,&yes};call(s,downloader,"DownloadMutileRes",4,d);if(s->exception)return 0;
  if(i<32)s->recipes[s->recipeCount++]=recipe;
 }
 P boxed=invoke(s,s->modelClass,0,"IsRecipeAbReady",4,b);return boxed&&*(uint8_t*)API(s,C_UNBOX,P,P)(boxed);
}
static int outfit(CosState*s,uint32_t selectedID){
 uint32_t lobby=0,av=0;P owner=avatar(s,&lobby);P old=owner?clothes(s,owner,lobby,&av):0;
 if(!owner||!old||!av)return COS_WAIT;
 if(!value(s,call(s,old,"get_Count",0,0))){P fallback=defaults(s,av);if(fallback)old=fallback;}
 P data=cloth(s,selectedID);uint8_t slot=byte(s,data,"wardrobeType");if(!data||slot>=22)return COS_UNSUPPORTED;
 int ready=recipeReady(s,data,owner,lobby,av);if(ready<0)return COS_UNSUPPORTED;if(!ready)return COS_RESOURCES;
 if(target(s,s->outfitOwner)!=owner||s->outfitAvatar!=av||s->outfitLobby!=lobby){
  uint32_t saved[22];copy(saved,s->outfitSelected,sizeof(saved));outfitRestore(s);copy(s->outfitSelected,saved,sizeof(saved));s->outfitOwner=root(s,owner);s->outfitOriginal=root(s,listCopy(s,old));s->outfitAvatar=av;s->outfitLobby=lobby;
 }
 if(!s->outfitOriginal||!s->outfitOwner)return COS_ERROR;
 uint32_t choices[22];copy(choices,s->outfitSelected,sizeof(choices));choices[slot]=selectedID;
 if(slot==12){choices[3]=choices[4]=choices[5]=0;}if(slot>=3&&slot<=5)choices[12]=0;
 // Build a new managed list, retaining all unaffected original slots.
 P original=target(s,s->outfitOriginal);P result=API(s,C_NEW,P,P)(cls(s,original));if(!result)return COS_ERROR;call(s,result,".ctor",0,0);
 uint32_t n=value(s,call(s,original,"get_Count",0,0));if(n>64)return COS_ERROR;
 for(uint32_t i=0;i<n;i++){P ar[]={&i};uint32_t id=value(s,call(s,original,"get_Item",1,ar));uint8_t os=byte(s,cloth(s,id),"wardrobeType");
  if(os>=22||choices[os]||(choices[12]&&(os==3||os==4||os==5||os==12))||((choices[3]||choices[4]||choices[5])&&os==12))continue;
  P add[]={&id};call(s,result,"Add",1,add);
 }
 for(unsigned i=0;i<22;i++)if(choices[i]){P d=cloth(s,choices[i]);if(recipeReady(s,d,owner,lobby,av)!=1)return COS_RESOURCES;P a[]={&choices[i]};call(s,result,"Add",1,a);}
 if((choices[3]||choices[4]||choices[5])&&!choices[12]){P def=defaults(s,av);uint32_t count=def?value(s,call(s,def,"get_Count",0,0)):0;if(count>64)return COS_ERROR;
  for(uint32_t i=0;i<count;i++){P a[]={&i};uint32_t id=value(s,call(s,def,"get_Item",1,a));uint8_t slot=byte(s,cloth(s,id),"wardrobeType");if(slot<3||slot>5||choices[slot])continue;
   // Only add a default part when no retained original has that slot.
   uint32_t size=value(s,call(s,result,"get_Count",0,0));int found=0;for(uint32_t j=0;j<size;j++){P b[]={&j};uint32_t existing=value(s,call(s,result,"get_Item",1,b));if(byte(s,cloth(s,existing),"wardrobeType")==slot)found=1;}
   if(!found){P b[]={&id};call(s,result,"Add",1,b);}
  }
 }
 if(!dress(s,owner,lobby,result))return COS_ERROR;
 uint64_t settle=s->nextTick+s->frequency*2;if(s->outfitSettle<settle)s->outfitSettle=settle;
 release(s,&s->outfitApplied);s->outfitApplied=root(s,result);copy(s->outfitSelected,choices,sizeof(choices));return COS_APPLIED;
}

static void show(CosState*s,P obj,const char*name){uint8_t yes=1;P a[]={&yes};call(s,obj,name,1,a);}
static int alive(CosState*s,P o){uint64_t p=0;return o&&get(s,o,"m_CachedPtr",&p)&&p;}
static P renderers(CosState*s,P mesh){
 P c=type(s,"UnityEngine","Renderer"),tc=type(s,"System","Type");if(!c||!tc)return 0;
 P t=API(s,C_TYPEOBJECT,P,P)(API(s,C_CLASSTYPE,P,P)(c));uint8_t yes=1;P a[]={t,&yes};
 return invokeMethod(s,typedMethod(s,cls(s,mesh),"GetComponentsInChildren",2,0,tc),mesh,a);
}
static int meshReady(CosState*s,P mesh){
 if(!alive(s,mesh))return 0;show(s,mesh,"SetActive");P arr=renderers(s,mesh);if(!arr)return 0;size_t n=API(s,C_LENGTH,size_t,P)(arr);if(n>128)return 0;int visible=0;
 for(unsigned i=0;i<n;i++){P renderer=0;copy(&renderer,(uint8_t*)arr+32+i*8,8);if(!alive(s,renderer))continue;show(s,renderer,"set_enabled");visible=1;}return visible;
}
static void destroy(CosState*s,P obj){if(!alive(s,obj))return;P c=type(s,"UnityEngine","Object");P m=typedMethod(s,c,"Destroy",1,0,cls(s,obj));P a[]={obj};invokeMethod(s,m,0,a);}
static P instance(CosState*s,uint32_t resource,P parent,int left,int mirror){
 if(!resource||!alive(s,parent))return 0;P c=type(s,"GCommon","ResourceManager"),m=typedMethod(s,c,"InstantByResId",6,1,cls(s,parent));
 float position[3]={0},rotation[4]={0,0,0,1};uint8_t no=0;uint32_t quality=5;P a[]={&resource,parent,&no,position,rotation,&quality};
 P mesh=invokeMethod(s,m,0,a);if(!alive(s,mesh))return 0;P tf=call(s,mesh,"get_transform",0,0);if(left){rotation[1]=1;rotation[3]=0;}P b[]={rotation};call(s,tf,"set_localRotation",1,b);
 if(mirror){P boxed=call(s,tf,"get_localScale",0,0);P raw=boxed?API(s,C_UNBOX,P,P)(boxed):0;if(raw){float scale[3];copy(scale,raw,12);scale[0]=scale[0]>0?-scale[0]:scale[0];P d[]={scale};call(s,tf,"set_localScale",1,d);}}
 if(!meshReady(s,mesh)){destroy(s,mesh);return 0;}return mesh;
}
static void visualClear(CosState*s,CosVisual*v){
 P clone=target(s,v->clone);if(clone)destroy(s,clone);P arr=target(s,v->renderers);
 if(arr){size_t n=API(s,C_LENGTH,size_t,P)(arr);if(n<=64)for(unsigned i=0;i<n;i++){P r=0;copy(&r,(uint8_t*)arr+32+i*8,8);if(alive(s,r)&&v->before[i])show(s,r,"set_enabled");}}
 release(s,&v->original);release(s,&v->clone);release(s,&v->parent);release(s,&v->weapon);release(s,&v->renderers);v->resource=0;
}
static void visualKeep(CosState*s,CosVisual*v){
 P clone=target(s,v->clone);if(!alive(s,clone))return;show(s,clone,"SetActive");P arr=target(s,v->renderers);if(!arr)return;
 size_t n=API(s,C_LENGTH,size_t,P)(arr);if(n>64)return;
 for(unsigned i=0;i<n;i++){P renderer=0;copy(&renderer,(uint8_t*)arr+32+i*8,8);if(!alive(s,renderer))continue;
  const char*name=API(s,C_CLASSNAME,const char*,P)(cls(s,renderer));if(!same(name,"MeshRenderer")&&!same(name,"SkinnedMeshRenderer"))continue;
  uint8_t no=0;P a[]={&no};call(s,renderer,"set_enabled",1,a);
 }
}
static void fistClear(CosState*s){for(int i=0;i<2;i++)visualClear(s,&s->hands[i]);release(s,&s->fistOwner);s->fistBuilt=0;}
static P bone(CosState*s,P owner,int left){P b=call(s,owner,left?"get_WeaponSecondaryMountTF":"get_WeaponMountTF",0,0);if(!alive(s,b))b=call(s,owner,left?"get_LeftHandTF":"get_RightHandTF",0,0);return b;}
static int fist(CosState*s,uint32_t id){
 P d=skin(s,id);if(!d||number(s,d,"WeaponID")!=1)return COS_UNSUPPORTED;
 P match=invoke(s,s->facadeClass,0,"CurrentMatch",0,0),owner=match?local(s):0;
 if(match&&(!owner||!boolean(s,owner,"IsLocalPlayer")))return COS_WAIT;
 if(!match){owner=invoke(s,type(s,"COW","UIMaleAvatar"),0,"GetLocalAvatar",0,0);if(!owner||!boolean(s,owner,"get_IsAvatarReady"))return COS_WAIT;P st=call(s,owner,"GetCurrentState",0,0);if(!byte(s,st,"IsLocalAvatar"))return COS_WAIT;}
 P bones[2]={bone(s,owner,0),bone(s,owner,1)};if(!alive(s,bones[0])||!alive(s,bones[1]))return COS_WAIT;
 if(!assetsReady(s,d))return COS_RESOURCES;
 int changed=target(s,s->fistOwner)!=owner||s->fistBuilt!=id;
 for(int i=0;i<2;i++)if(!alive(s,target(s,s->hands[i].clone))||target(s,s->hands[i].parent)!=bones[i])changed=1;
 if(changed){fistClear(s);uint32_t primary=number(s,d,"inGameRes3P"),second=value(s,call(s,d,"get_inGameRes3PSecond",0,0));int mirror=!second;if(!second)second=primary;
  P right=instance(s,primary,bones[0],0,0);if(!right)return COS_RESOURCES;s->hands[0].clone=root(s,right);s->hands[0].parent=root(s,bones[0]);
  P left=instance(s,second,bones[1],1,mirror);if(!left){fistClear(s);return COS_RESOURCES;}s->hands[1].clone=root(s,left);s->hands[1].parent=root(s,bones[1]);s->fistOwner=root(s,owner);s->fistBuilt=id;
 }
 for(int i=0;i<2;i++)show(s,target(s,s->hands[i].clone),"SetActive");return COS_APPLIED;
}
static uint32_t chosen(CosState*s,uint32_t weapon){for(unsigned i=0;i<s->gunCount;i++)if(number(s,skin(s,s->gunIds[i]),"WeaponID")==weapon)return s->gunIds[i];return 0;}
static void backTick(CosState*s){
 P p=local(s);if(!p||!boolean(s,p,"IsLocalPlayer")){for(int i=0;i<8;i++)visualClear(s,&s->back[i]);return;}
 P avatar=call(s,p,"GetAvatarManager",0,0),inventory=call(s,call(s,p,"GetInventoryManager",0,0),"EIPOOHHKICN",0,0);uint32_t count=inventory?value(s,call(s,inventory,"get_Count",0,0)):0;if(count>16)return;
 P seen[8]={0};unsigned used=0;
 for(uint32_t i=0;i<count&&used<8;i++){
  P a[]={&i};P weapon=call(s,inventory,"get_Item",1,a);if(!weapon)continue;P owner=call(s,weapon,"DHNEEGMCLNO",0,0);if(owner&&owner!=p)continue;
  P wd=ref(s,weapon,"PIILKNEHNLB");uint32_t wid=value(s,call(s,wd,"GetId",0,0)),id=chosen(s,wid);if(!id)continue;
  seen[used++]=weapon;P data=skin(s,id);P cache=ref(s,weapon,"AACBEDHIPMG");P item=ref(s,wd,"MHMGCLILKGJ");uint32_t resource=number(s,data,"inGameRes3P");
  if((item&&number(s,item,"MCKPDFBBAHA")!=resource)||(cache&&number(s,cache,"inGameRes3P")!=resource))gunStage(s,data,wd,cache,wid);
  uint64_t uid=0;get(s,weapon,"ODFDGMOCJLL",&uid);P arg[]={&uid};P original=call(s,avatar,"GetBackWeaponGameObject",1,arg);if(!alive(s,original))continue;
  uint32_t back=number(s,data,"BackRes");if(!back)back=resource;
  unsigned index=0;for(;index<8;index++)if(target(s,s->back[index].weapon)==weapon)break;
  if(index==8)for(index=0;index<8&&s->back[index].weapon;index++);if(index==8)continue;
  CosVisual*v=&s->back[index];
  if(target(s,v->original)!=original||v->resource!=back||!alive(s,target(s,v->clone))){
   visualClear(s,v);P parent=call(s,original,"get_transform",0,0);P rs=renderers(s,original);size_t n=rs?API(s,C_LENGTH,size_t,P)(rs):0;if(!n||n>64)continue;
   P clone=instance(s,back,parent,0,0);if(!clone)continue;
   v->weapon=root(s,weapon);v->original=root(s,original);v->clone=root(s,clone);v->parent=root(s,parent);v->renderers=root(s,rs);v->resource=back;
   for(unsigned j=0;j<n;j++){P rend=0;copy(&rend,(uint8_t*)rs+32+j*8,8);v->before[j]=rend&&boolean(s,rend,"get_enabled");}
  }
  visualKeep(s,v);
 }
 for(int i=0;i<8;i++){P weapon=target(s,s->back[i].weapon);if(!weapon)continue;unsigned j=0;for(;j<used;j++)if(seen[j]==weapon)break;if(j==used)visualClear(s,&s->back[i]);}
}
static void namesTick(CosState*s){
 uint32_t seq=__atomic_load_n(&s->namesSequence,__ATOMIC_ACQUIRE),ids[12];copy(ids,s->nameIds,sizeof(ids));if(seq&1||seq!=__atomic_load_n(&s->namesSequence,__ATOMIC_ACQUIRE))return;
 for(int i=0;i<12;i++){uint32_t id=ids[i];if(!id)continue;unsigned j=0;for(;j<s->itemNameCount;j++)if(s->itemNames[j].id==id)break;if(j<s->itemNameCount)continue;
  P a[]={&id};P item=call(s,singleton(s,"COW","CSSharedItemDataManager"),"FindCSSharedItemDataById",1,a);P text=call(s,item,"get_name",0,0);int32_t n=text?*(int32_t*)((uint8_t*)text+16):0;if(n<=0||n>1024)continue;
  unsigned at=s->itemNameCount<128?s->itemNameCount++:(s->itemNameCursor++%128);CosItemName*name=&s->itemNames[at];name->id=id;unsigned len=n<95?n:95;copy(name->text,(uint8_t*)text+20,len*2);name->text[len]=0;
 }
}
static void restore(CosState*s,int category){
 if(category<0||category==0){for(int i=0;i<8;i++)visualClear(s,&s->back[i]);undo(s,0,0);refresh(s);s->output.selected[0]=0;s->gunCount=0;}
 if(category<0||category==1){fistClear(s);s->fistChoice=0;s->output.selected[1]=0;}
 if(category<0||category==2){outfitRestore(s);s->output.selected[2]=0;}
 s->pendingId=0;
 if(category<0){for(unsigned i=0;i<s->assetCount;i++)release(s,&s->assets[i].root);s->assetCount=0;release(s,&s->downloadOwner);s->recipeCount=0;}
}
static int init(CosState*s){
 if(!s->facadeClass)s->facadeClass=type(s,"COW","GameFacade");
 if(!s->modelClass)s->modelClass=type(s,"COW","UIModelAvatar");
 if(!s->collection)s->collection=singleton(s,"COW","CollectionDataManager");
 if(!s->wardrobe)s->wardrobe=singleton(s,"COW","AvatarWardrobeDataManager");
 if(!s->weapons)s->weapons=singleton(s,"COW.GamePlay","KFBMEEECGKD");
 return s->collection&&s->wardrobe&&s->weapons&&s->facadeClass&&s->modelClass;
}
static int catalog(CosState*s){
 if(s->catalogPhase>=2)return 1;
 if(s->catalogPhase==1){
  if(!s->enumRoot){P all=call(s,s->wardrobe,"FindAllAvatarWardrobeData",0,0);P it=call(s,all,"GetEnumerator",0,0);if(!it)return 0;s->enumRoot=root(s,it);}
  P it=target(s,s->enumRoot);for(unsigned step=0;step<128;step++){
   P boxed=call(s,it,"MoveNext",0,0);if(!boxed)return 0;int yes=*(uint8_t*)API(s,C_UNBOX,P,P)(boxed);
   if(!yes){release(s,&s->enumRoot);s->catalogPhase=2;return 1;}
   P data=call(s,it,"get_Current",0,0);uint32_t id=number(s,data,"iID");uint8_t slot=byte(s,data,"wardrobeType");if(!id||!slot||slot>14||slot==9||slot==10)continue;
   if(s->output.count>=COS_ROWS){s->output.detail=1;return 1;}CosRow*r=&s->rows[s->output.count++];r->id=id;r->weapon=0;r->slot=slot;r->category=2;r->level=0;
  }return 0;
 }
 if(!s->catalogRoot){P dict=s->catalogPhase?ref(s,s->wardrobe,"m_dictIdToWardrobeData"):call(s,s->collection,"GetAllWeaponSkinData",0,0);
  P entries=ref(s,dict,"entries");if(!entries)entries=ref(s,dict,"_entries");if(!entries)return 0;
  size_t n=API(s,C_LENGTH,size_t,P)(entries);if(n>131072)return -1;
  s->catalogRoot=root(s,entries);s->catalogCapacity=n;s->catalogCursor=0;
 }
 P arr=target(s,s->catalogRoot);if(!arr)return -1;
 unsigned stop=s->catalogCursor+256;if(stop>s->catalogCapacity)stop=s->catalogCapacity;
 for(;s->catalogCursor<stop;s->catalogCursor++){
  const uint8_t*e=(const uint8_t*)arr+32+s->catalogCursor*24;int32_t hash;uint32_t id;P obj;copy(&hash,e,4);copy(&id,e+8,4);copy(&obj,e+16,8);
  if(hash<0||!id||!obj||number(s,obj,"iID")!=id)continue;
  if(s->output.count==COS_ROWS){s->output.detail=1;break;}
  CosRow*r=&s->rows[s->output.count];r->id=id;r->weapon=s->catalogPhase?0:number(s,obj,"WeaponID");r->slot=s->catalogPhase?byte(s,obj,"wardrobeType"):0;
  r->category=s->catalogPhase?2:r->weapon==1?1:0;r->level=s->catalogPhase?0:byte(s,obj,"SkinLevel");
  if(r->category<2&&!number(s,obj,"inGameRes3P"))continue;
  if((r->category==0&&r->weapon<2)||(r->category==2&&(r->slot==0||r->slot>14||r->slot==9||r->slot==10)))continue;
  ++s->output.count;
  if(r->category==0&&s->nameCount<128){unsigned j=0;for(;j<s->nameCount;j++)if(s->names[j].weapon==r->weapon)break;
   if(j==s->nameCount){P m=model(s,"UIModelMatch");P a[]={&r->weapon};P text=call(s,m,"GetWeaponName",1,a);int32_t len=text?*(int32_t*)((uint8_t*)text+16):0;
    if(len>0&&len<512){CosName*name=&s->names[s->nameCount++];name->weapon=r->weapon;unsigned count=len<47?len:47;copy(name->text,(uint8_t*)text+20,count*2);name->text[count]=0;}
   }
  }
 }
 if(s->catalogCursor>=s->catalogCapacity||s->output.count==COS_ROWS){release(s,&s->catalogRoot);++s->catalogPhase;}
 return s->catalogPhase>=2;
}
void CosmeticsRemoteDispatch(P self,P info,CosState*entry){
 if(entry->original)((void(*)(P,P))(uintptr_t)entry->original)(self,info);
 CosState*s=entry->shared?(CosState*)(uintptr_t)entry->shared:entry;
 if(s->magic!=COS_MAGIC||!s->clock||s->busy)return;
 uint64_t now=((uint64_t(*)(void))(uintptr_t)s->clock)();
 uint64_t deadline=__atomic_load_n(&s->deadline,__ATOMIC_ACQUIRE);
 if(!deadline||now>=deadline){if(!s->expired){s->busy=1;__atomic_add_fetch(&s->output.sequence,1,__ATOMIC_RELEASE);restore(s,-1);s->output.status=COS_EXPIRED;__atomic_add_fetch(&s->output.sequence,1,__ATOMIC_RELEASE);s->expired=1;s->busy=0;}return;}
 if(now<s->nextTick){s->busy=1;if(s->gunCount)backTick(s);if(s->fistChoice)for(int i=0;i<2;i++)show(s,target(s,s->hands[i].clone),"SetActive");s->busy=0;return;}s->nextTick=now+s->frequency/10;s->busy=1;s->expired=0;++s->output.ticks;
 __atomic_add_fetch(&s->output.sequence,1,__ATOMIC_RELEASE);
 s->exception=0;
 if(!init(s)){s->output.status=COS_WAIT;goto done;}
 int loaded=catalog(s);if(loaded<0){s->output.status=COS_ERROR;goto done;}
 uint32_t seq=__atomic_load_n(&s->inputSequence,__ATOMIC_ACQUIRE);CosCommand command;copy(&command,&s->command,sizeof(command));
 if(!(seq&1)&&seq==__atomic_load_n(&s->inputSequence,__ATOMIC_ACQUIRE)&&command.serial!=s->output.ack){
  s->output.ack=command.serial;
  if(command.action==3||command.action==4){restore(s,command.action==3?-1:(int)command.category);s->output.status=COS_RESTORED;}
  else if(command.action==2&&command.category<3){s->pendingId=command.id;s->pendingCategory=command.category;s->pendingAttempts=0;if(command.category==2){s->recipeCount=0;s->outfitRebinds=0;}s->output.status=COS_BUSY;}
  else if(command.action==1){release(s,&s->catalogRoot);release(s,&s->enumRoot);s->catalogPhase=s->catalogCursor=s->output.count=0;s->output.status=COS_LOADING;}
 }
 if(s->pendingId){
  int result=s->pendingCategory==0?gun(s,s->pendingId):s->pendingCategory==1?fist(s,s->pendingId):outfit(s,s->pendingId);
  s->output.status=result;
  if(result==COS_APPLIED){s->output.selected[s->pendingCategory]=s->pendingId;
   if(s->pendingCategory==1)s->fistChoice=s->pendingId;
   if(s->pendingCategory==0){uint32_t w=number(s,skin(s,s->pendingId),"WeaponID");unsigned i=0;for(;i<s->gunCount;i++)if(number(s,skin(s,s->gunIds[i]),"WeaponID")==w)break;if(i<64){s->gunIds[i]=s->pendingId;if(i==s->gunCount)++s->gunCount;}}
   s->pendingId=0;
  }
  else if(result==COS_UNSUPPORTED||result==COS_ERROR||++s->pendingAttempts>=480)s->pendingId=0;
 }else if(s->fistChoice){int result=fist(s,s->fistChoice);if(result!=COS_APPLIED)s->output.status=result;}
 else if(s->output.status==COS_WAIT||s->output.status==COS_EXPIRED||s->output.status==COS_LOADING)s->output.status=loaded?COS_READY:COS_LOADING;
 namesTick(s);if(s->gunCount){gunsTick(s);backTick(s);}
 if(!s->pendingId&&s->output.selected[2]){uint32_t lobby=0,av=0;P own=avatar(s,&lobby);P current=own?clothes(s,own,lobby,&av):0;
  if(current&&!lobby){P actual=call(s,ref(s,own,"LHEDBMJJOLM"),"GetIds",0,0);if(actual)current=actual;}
  int changed=own!=target(s,s->outfitOwner)||lobby!=s->outfitLobby||av!=s->outfitAvatar;
  if(current&&(changed||(now>=s->outfitSettle&&!listEqual(s,current,target(s,s->outfitApplied))))){
   if(changed)s->outfitRebinds=0;else if(s->outfitRebinds<5)++s->outfitRebinds;
   s->outfitSettle=now+(s->frequency<<s->outfitRebinds);
   s->pendingId=s->output.selected[2];s->pendingCategory=2;s->pendingAttempts=0;
  }
 }
 done:__atomic_add_fetch(&s->output.sequence,1,__ATOMIC_RELEASE);s->busy=0;
}
