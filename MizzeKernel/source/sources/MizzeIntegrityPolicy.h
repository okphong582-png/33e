#pragma once
namespace MizzeIntegrityPolicy {
enum Reason {Pending,ManifestMissing,ManifestInvalid,SignatureInvalid,BuildMismatch,ReadFailure,FileLayout,DependencyChanged,SectionChanged,MemoryUnavailable,MemoryChanged,Valid};
enum class Action {Allow,Block};
inline Action Decide(bool previouslyTrusted,bool ok,Reason reason){
 return ok?Action::Allow:Action::Block;
}
// Keep the launcher available to report failures. No failure grants authority;
// HUD children must still be fully verified before they start.
inline bool ContinueStartup(bool hud,bool ok,Reason reason){
 return !hud||ok;
}
}
