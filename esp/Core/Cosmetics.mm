#import <QuartzCore/QuartzCore.h>
#include "Cosmetics.h"
#include "CosmeticsProfiles.h"
#include "SilentAimRemoteMapping.h"
#include "KernelMemory.h"
#include "GameLogic.h"
#include "GameOffsets.h"
#include "MizzeGameProfile.h"
#include "MizzeLeaseAccess.h"
#include <mach/mach_time.h>
#include <dlfcn.h>
#include <cstring>
#include <mutex>
#include <array>
#include <algorithm>
#include <memory>
extern "C" const unsigned char CosmeticsRemoteStart[],CosmeticsRemoteEnd[];
namespace {
std::recursive_mutex lock;
mach_port_t task=0;
uint64_t identity=0,module=0,master=0;
double nextPoll=0,nextRead=0;
bool wanted=false,verified=false;
uint32_t sequence=0,serial=0;
CosCommand command{};
CosmeticsSnapshot snapshot;
struct Binding{uint64_t slot,allocation,original;};
std::vector<Binding> bindings;
bool read(uint64_t p,void*v,size_t n){mach_vm_size_t got=0;return task&&p>0x100000000ull&&mach_vm_read_overwrite(task,p,n,(mach_vm_address_t)v,&got)==KERN_SUCCESS&&got==n;}
template<class T>bool read(uint64_t p,T&v){return read(p,&v,sizeof(v));}
bool write(uint64_t p,const void*v,size_t n){return task&&p>0x100000000ull&&mach_vm_write(task,p,(pointer_t)v,(mach_msg_type_number_t)n)==KERN_SUCCESS;}
template<class T>bool write(uint64_t p,const T&v){return write(p,&v,sizeof(v));}
uint32_t hash(const uint8_t*v,size_t n){uint32_t h=0x811c9dc5;while(n--)h=(h^*v++)*0x01000193u;return h;}
bool match(const CosmeticsProfiles::Sig&s,uint64_t address){std::array<uint8_t,32>b{};return address==module+s.rva&&read(address,b)&&hash(b.data(),b.size())==s.hash;}
void forget(){
 uint64_t off=0;if(master)write(master+offsetof(CosState,deadline),off);
 // A game thread may already have fetched the callback. Keep the signed
 // mapping alive. Expired callbacks restore their own managed resources.
 if(task)mach_port_deallocate(mach_task_self(),task);
 task=0;master=0;bindings.clear();verified=false;sequence=0;snapshot={};nextRead=0;
}
uint64_t clockAddress(){
 const void*p=(const void*)&mach_absolute_time;Dl_info d{};if(!dladdr(p,&d)||!d.dli_fbase||!d.dli_fname)return 0;
 const char*n=std::strrchr(d.dli_fname,'/');uint64_t base=get_image_base_address(task,n?n+1:d.dli_fname);
 std::array<uint8_t,32>b{};uint64_t address=base+((uintptr_t)p-(uintptr_t)d.dli_fbase);
 return base&&read(address,b)&&!std::memcmp(b.data(),p,b.size())?address:0;
}
const CosmeticsProfiles::Sig*apis(){return MizzeGameProfile::Global()?CosmeticsProfiles::THAPI:CosmeticsProfiles::VNAPI;}
bool verify(){
 if(verified)return true;
 for(unsigned i=0;i<C_API_COUNT;i++)if(!match(apis()[i],module+apis()[i].rva)){snapshot.detail="Bản game chưa khớp dữ liệu FFVN / FFTH";return false;}
 return verified=true;
}
bool supported(uint64_t address){const auto*p=MizzeGameProfile::Global()?CosmeticsProfiles::THLate:CosmeticsProfiles::VNLate;for(unsigned i=0;i<8;i++)if(match(p[i],address))return true;return false;}
bool publish(){
 if(!master)return false;uint32_t odd=(sequence+1)|1;sequence=odd+1;
 return write(master+offsetof(CosState,inputSequence),odd)&&write(master+offsetof(CosState,command),command)&&write(master+offsetof(CosState,inputSequence),sequence);
}
bool adopt(uint64_t slot,uint64_t code){
 if(!code||code%COS_PAGE)return false;
 std::array<unsigned char,COS_CODE_SIZE> bytes{};
 if(!read(code,bytes)||std::memcmp(bytes.data(),CosmeticsRemoteStart,bytes.size()))return false;
 auto entry=std::make_unique<CosState>();if(!read(code+COS_CODE_SIZE,entry.get(),sizeof(*entry))||entry->magic!=COS_MAGIC||!supported(entry->original))return false;
 uint64_t shared=entry->shared?entry->shared:code+COS_CODE_SIZE;
 if(master&&shared!=master)return false;
 auto state=std::make_unique<CosState>();
 if(!read(shared,state.get(),sizeof(*state))||state->magic!=COS_MAGIC||state->shared||!supported(state->original)||state->clock!=clockAddress())return false;
 if(!read(shared-COS_CODE_SIZE,bytes)||std::memcmp(bytes.data(),CosmeticsRemoteStart,bytes.size()))return false;
 for(unsigned i=0;i<C_API_COUNT;i++)if((uintptr_t)state->api[i]!=module+apis()[i].rva)return false;
 if(state->output.count>COS_ROWS||state->patchCount>COS_PATCHES||state->nameCount>128)return false;
 master=shared;sequence=state->inputSequence&~1u;
 serial=std::max(serial,state->output.ack)+1;command.serial=serial;
 bindings.push_back({slot,code,entry->original});return publish();
}
bool install(uint64_t game){
 uint64_t klass=0,current=0;if(!read(game,klass)||!read(klass+0x138+18*16,current))return false;
 const uint64_t slot=klass+0x138+18*16;
 for(const auto&b:bindings)if(b.slot==slot){if(current==b.allocation)return true;snapshot.detail="Nhịp game đã đổi; mở lại game";return false;}
 if(!supported(current)){if(adopt(slot,current))return true;snapshot.detail="Nhịp game chưa khớp · đóng rồi mở lại game";return false;}
 if(bindings.size()>=16)return false;
 uint64_t clock=clockAddress();if(!clock){snapshot.detail="Chưa đọc được đồng hồ game";return false;}
 const auto mapping=SilentAimMapping::Map(task,CosmeticsRemoteStart,CosmeticsRemoteEnd,COS_STATE_SIZE,COS_CODE_SIZE);
 if(!mapping.address){snapshot.detail=mapping.operation;return false;}
 auto state=std::make_unique<CosState>();state->magic=COS_MAGIC;state->original=current;state->shared=master;state->clock=clock;
 mach_timebase_info_data_t tb{};mach_timebase_info(&tb);state->frequency=1000000000ull*tb.denom/tb.numer;
 state->gameFacade=module+GameOffsets::Rva(0xBB46A50);
 for(unsigned i=0;i<C_API_COUNT;i++)state->api[i]=(void*)(module+apis()[i].rva);
 if(!write(mapping.address+COS_CODE_SIZE,state.get(),sizeof(*state))){mach_vm_deallocate(task,mapping.address,COS_CODE_SIZE+COS_STATE_SIZE);return false;}
 // Publish only the verified virtual pointer while the target is suspended.
 bool ok=false;if(task_suspend(task)==KERN_SUCCESS){uint64_t live=0;ok=read(slot,live)&&live==current&&write(slot,mapping.address);task_resume(task);}
 if(!ok){mach_vm_deallocate(task,mapping.address,COS_CODE_SIZE+COS_STATE_SIZE);snapshot.detail="Chưa gắn được nhịp dựng skin";return false;}
 bindings.push_back({slot,mapping.address,current});if(!master){master=mapping.address+COS_CODE_SIZE;publish();}return true;
}
const char*statusText(unsigned value){switch(value){
 case COS_READY:return "Đã đọc danh mục · chọn skin để áp dụng";
 case COS_APPLIED:return "Đã gọi dựng model · kiểm tra hình trong game";
 case COS_RESOURCES:return "Chờ model / tài nguyên · tải gói đồ trong game nếu thiếu";
 case COS_UNSUPPORTED:return "Món này chưa có model phù hợp nhân vật";
 case COS_RESTORED:return "Đã gửi khôi phục hình gốc";
 case COS_ERROR:return "Chưa áp dụng được · thử khôi phục mục này";
 case COS_EXPIRED:return "Đang chờ xác minh key và kết nối game";
 case COS_BUSY:return "Đang dựng model";
 case COS_LOADING:return "Đang đọc danh mục skin của game";
 default:return "Mở game và chờ nhân vật tải xong";}}
}
void CosmeticsOpen(){std::lock_guard<std::recursive_mutex>g(lock);wanted=true;}
void CosmeticsSelect(unsigned category,unsigned id){std::lock_guard<std::recursive_mutex>g(lock);if(category>2||!id)return;wanted=true;command={++serial,2,category,id};publish();snapshot.detail="Đã gửi lựa chọn · chờ game xử lý";}
void CosmeticsRestore(unsigned category){std::lock_guard<std::recursive_mutex>g(lock);wanted=true;command={++serial,4,category,0};publish();}
void CosmeticsReload(){std::lock_guard<std::recursive_mutex>g(lock);wanted=true;command={++serial,1,0,0};publish();}
void CosmeticsNames(const std::vector<unsigned>&ids){
 std::lock_guard<std::recursive_mutex>g(lock);if(!master)return;
 uint32_t odd=(sequence+1)|1;sequence=odd+1;uint32_t values[12]={};
 for(unsigned i=0;i<ids.size()&&i<12;i++)values[i]=ids[i];
 write(master+offsetof(CosState,namesSequence),odd);
 write(master+offsetof(CosState,nameIds),values);
 write(master+offsetof(CosState,namesSequence),sequence);
}
void CosmeticsPoll(uint64_t base){
 std::lock_guard<std::recursive_mutex>g(lock);if(!wanted)return;
 double now=CACurrentMediaTime();if(now<nextPoll)return;nextPoll=now+.05;
 MizzeLeaseAccess access{};MizzeLicenseCopyAccess(MizzeMenu|MizzeKernel,&access);
 if(!MizzeAccessValid(access,MizzeMenu|MizzeKernel,MizzeLeaseNow())){uint64_t off=0;if(master)write(master+offsetof(CosState,deadline),off);snapshot.detail=statusText(COS_EXPIRED);return;}
 if(!base||base==UINT64_MAX)return;
 uint64_t currentID=KernelProcessIdentity();
 if(task&&(identity!=currentID||module!=base))forget();
 if(!task){kern_return_t error=0;task=KernelCopyTaskPort(base,&error);if(!task){snapshot.detail="Chờ kết nối kernel với game";return;}identity=currentID;module=base;}
 if(!verify())return;
 uint64_t facade=0,fields=0,game=0;
 if(!read(base+GameOffsets::Rva(0xBB46A50),facade)||!read(facade+0xB8,fields)||!read(fields,game)||!game){snapshot.detail="Chờ game khởi tạo";return;}
 if(!install(game))return;
 mach_timebase_info_data_t tb{};mach_timebase_info(&tb);
 double seconds=std::min(1.5,std::max(0.0,access.deadline-MizzeLeaseNow()));
 uint64_t deadline=mach_absolute_time()+(uint64_t)(seconds*1e9*tb.denom/tb.numer);
 if(!write(master+offsetof(CosState,deadline),deadline)){snapshot.detail="Mất kết nối với game";return;}
 if(now<nextRead)return;nextRead=now+.15;
 CosOutput out{};uint32_t seq=0;
 if(!read(master+offsetof(CosState,output),out)||(out.sequence&1)||out.count>COS_ROWS)return;
 std::vector<CosRow> rows(out.count);
 if(out.count&&!read(master+offsetof(CosState,rows),rows.data(),rows.size()*sizeof(CosRow)))return;
 uint32_t nameCount=0;if(!read(master+offsetof(CosState,nameCount),nameCount)||nameCount>128)return;
 std::vector<CosName> names(nameCount);if(nameCount&&!read(master+offsetof(CosState,names),names.data(),names.size()*sizeof(CosName)))return;
 uint32_t itemCount=0;if(!read(master+offsetof(CosState,itemNameCount),itemCount)||itemCount>128)return;
 std::vector<CosItemName> itemNames(itemCount);if(itemCount&&!read(master+offsetof(CosState,itemNames),itemNames.data(),itemNames.size()*sizeof(CosItemName)))return;
 if(!read(master+offsetof(CosState,output)+offsetof(CosOutput,sequence),seq)||seq!=out.sequence)return;
 snapshot.status=out.status;snapshot.ack=out.ack;snapshot.ticks=out.ticks;for(int i=0;i<3;i++)snapshot.selected[i]=out.selected[i];snapshot.rows=std::move(rows);snapshot.names=std::move(names);snapshot.itemNames=std::move(itemNames);snapshot.detail=statusText(out.status);
}
CosmeticsSnapshot CosmeticsRead(){std::lock_guard<std::recursive_mutex>g(lock);return snapshot;}
