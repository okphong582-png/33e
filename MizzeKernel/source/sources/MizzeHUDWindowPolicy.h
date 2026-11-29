#pragma once
namespace MizzeHUDWindowPolicy {
// Retain one registration for a real, stable compositor context. Rechecking
// authorization or repainting views must not create a new host registration.
struct Host {
 unsigned observed=0,registered=0;double observedAt=0;
 void Reset(){observed=registered=0;observedAt=0;}
 void Observe(unsigned context,double now){if(context!=observed){observed=context;observedAt=now;}}
 bool NeedsRegistration()const{return observed&&observed!=registered;}
 void DidRegister(){registered=observed;}
 bool Ready(bool authorized,bool contentAttached,double now)const{
  return observed&&observed==registered&&authorized&&contentAttached&&now>=observedAt&&now-observedAt>=.4;
 }
};
}
