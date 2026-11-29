#pragma once
namespace MizzeCredentialStorage {
enum class ReadState { Found, Missing, Failed };

// Update in place. A failed update must never delete the working credential.
// A concurrent creator can win the add race; retry update once in that case.
template<class Update, class Add>
int Upsert(Update update, Add add, int success, int missing, int duplicate) {
 int result=update();
 if(result!=missing)return result;
 result=add();
 return result==duplicate?update():result;
}

// The canonical item contains the complete UID/refresh pair. Never fall back
// from a damaged/inaccessible canonical item to potentially stale legacy data.
template<class Store>
bool RestoreIdentity(Store &store) {
 ReadState current=store.canonical();
 if(current==ReadState::Found)return store.activateCanonical();
 if(current!=ReadState::Missing)return false;
 ReadState uid=store.legacyUid(),refresh=store.legacyRefresh();
 if(uid==ReadState::Missing&&refresh==ReadState::Missing){store.activateEmpty();return true;}
 if(uid!=ReadState::Found||refresh!=ReadState::Found)return false;
 if(!store.commitLegacy())return false;
 store.activateLegacy();
 store.eraseLegacy();
 return true;
}
}
