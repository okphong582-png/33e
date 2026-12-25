#pragma once
#include <stdint.h>
#include <string>
#include <vector>
#include "CosmeticsRemote.h"
struct CosmeticsSnapshot {unsigned status=0,selected[3]={},ack=0;uint64_t ticks=0;std::string detail;std::vector<CosRow> rows;std::vector<CosName> names;std::vector<CosItemName> itemNames;};
void CosmeticsNames(const std::vector<unsigned>&ids);
void CosmeticsOpen();
void CosmeticsSelect(unsigned category,unsigned id);
void CosmeticsRestore(unsigned category);
void CosmeticsReload();
void CosmeticsPoll(uint64_t module);
CosmeticsSnapshot CosmeticsRead();
