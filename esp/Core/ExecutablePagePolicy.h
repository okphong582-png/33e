#pragma once
namespace ExecutablePagePolicy {
inline bool CurrentReadExecute(int current,int maximum,int read,int write,int execute){
 const int rx=read|execute;
 return (current&(rx|write))==rx&&(maximum&rx)==rx;
}
}
