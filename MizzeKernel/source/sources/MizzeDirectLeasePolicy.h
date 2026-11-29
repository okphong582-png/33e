#pragma once
namespace MizzeDirectLeasePolicy {
// Each HTTPS server timestamp is paired with the monotonic start of its own
// request. Earlier record/binding latency must not be subtracted from a newly
// issued session a second time. Both observations still expire within 12 s.
inline double Remaining(double now,double issued,double expiry,double recordNow,double recordElapsed,double leaseElapsed){
 if(!(now>0&&now<1e16&&issued>0&&issued<1e16&&expiry>0&&expiry<1e16&&recordNow>0&&recordNow<1e16&&recordElapsed>=0&&recordElapsed<12&&leaseElapsed>=0&&leaseElapsed<12))return 0;
 if(issued>now+2000)return 0;
 const double age=now>issued?(now-issued)/1000:0;
 double left=12-age-leaseElapsed;
 const double recordLeft=(expiry-recordNow)/1000-recordElapsed;
 const double leaseLeft=(expiry-now)/1000-leaseElapsed;
 if(recordLeft<left)left=recordLeft;if(leaseLeft<left)left=leaseLeft;
 return left>0&&left<=12?left:0;
}
inline double Remaining(double now,double issued,double expiry,double recordNow,double elapsed){
 return Remaining(now,issued,expiry,recordNow,elapsed,elapsed);
}
}
