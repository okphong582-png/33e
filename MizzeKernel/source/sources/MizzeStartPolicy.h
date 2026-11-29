#pragma once
namespace MizzeStartPolicy {
constexpr double LaunchTimeout=30;
constexpr double HostingTimeout=24;
constexpr double StableReadySeconds=1;
struct ReadyGate {
 double since=-1;
 bool Sample(bool ready,double now){
  if(!ready||!(now>=0)){since=-1;return false;}
  if(since<0||now<since){since=now;return false;}
  return now-since>=StableReadySeconds;
 }
};
inline bool RetryWithoutAccess(bool inFlight,bool retryable,bool online,bool checkingIntegrity){
 return online&&(inFlight||retryable||checkingIntegrity);
}
}
