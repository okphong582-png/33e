# HoangHa v12 — bản đồ source để tự mò

Tài liệu này mô tả repo `hh/` sau v12: app Theos, bấm START → mở kernel r/w qua ANE
(Terminus) → dựng cửa sổ nổi trong SpringBoard → **đọc được bộ nhớ process khác
(read-only)**. Đây là nền để tự làm tiếp phần hiển thị (ESP).

## 1. Cây file

| File | Việc |
|---|---|
| `main.m`, `HHCrash.m` | mở `Documents/hoangha.log` trước khi UIKit chạy, bắt signal/exception + backtrace, `fsync` mỗi dòng |
| `HHAppDelegate.m` | nút START/STOP, thứ tự khởi động, gọi `HHProcMem runDiagnostics` sau khi có kernel, xử lý nền/foreground |
| `HHSceneDelegate.m`, `HHViewController.h` | scene lifecycle + màn hình log |
| `HHKernel.m` | bọc `krw_init` / `krw_deinit` / `krw_kreadbuf` / `krw_kwritebuf` |
| `HHKeepAlive.m` | giữ app sống khi ở nền (audio session playback + background task) |
| `HHRemoteCall.m`, `remotecall/` | RemoteCall (EXC_GUARD AST) để chạy code trong SpringBoard |
| `HHOverlay.m` | cửa sổ dự phòng vẽ trong app (khi RemoteCall fail) |
| `HHProcessList.m` | `sysctl KERN_PROC_ALL` → `Documents/procs.txt` |
| **`HHProcMem.m/.h`** | **đọc bộ nhớ process khác: symbol → allproc → task → pmap → page table** |
| **`HHKernelOffsets.h`** | các offset kernel đang dùng (đều là *ứng viên*, đọc log để xác nhận) |
| `krw_src/krw`, `krw_src/kaslr`, `krw_src/third_party` | primitive ANE + KASLR slide + tải kernelcache |
| `tools/dump_symbols.py` | xem symbol của kernelcache trên máy tính |

## 2. Đường đọc bộ nhớ (đang có)

```
krw_init()                       # ANE primitive, carrier socket
  → krw_info().kernelSlide       # slide của kernel
  → đọc Library/Caches/Kernelcaches/kernelcache.<machine>-<build>.im4p
      IMG4 → LZFSE → Mach-O fileset → LC_SYMTAB → tên → địa chỉ (unslid)
  → _allproc + slide             # head của danh sách process
  → proc->p_list.le_next         # đi tiếp
  → proc->task                   # kOffProcTask
  → task->pmap                   # kOffTaskPmap (fallback task->map->pmap)
  → pmap->ttep                   # bảng trang cấp 1 (39-bit VA, 16 KiB)
  → 3 cấp index: (va>>36)&0x7FF, (va>>25)&0x7FF, (va>>14)&0x3FFF-index
  → leaf: PA → physmap = PA - gPhysBase + gVirtBase
  → krw_kreadbuf(physmap | (va & 0x3FFF), buf, len)
```

API trong `HHProcMem.h`:

```objc
+ (BOOL)isReady;                                        // kernel + symbol sẵn sàng
+ (uint64_t)addressOfSymbol:(NSString *)name;           // tên → địa chỉ runtime
+ (NSArray<NSDictionary *> *)walkProcesses;             // proc/name/pid/task
+ (NSDictionary *)findProcessNamedAny:(NSArray<NSString *> *)names;
+ (NSData *)readBytes:(size_t)n atVA:(uint64_t)va inProcess:(NSDictionary *)p;
+ (NSArray<NSNumber *> *)scanBytes:(uint64_t)va length:(uint64_t)len
                           pattern:(NSData *)pat inProcess:(NSDictionary *)p
                           maxHits:(NSUInteger)n;
+ (void)runDiagnostics;                                 // tự chạy sau START
```

`HHProcMem` **chỉ đọc**, không ghi `krw_kwritebuf` ở đâu cả. Muốn ghi thì tự thêm và
nhớ ghi log từng lần.

## 3. Đọc log để biết offset đúng hay sai

`Documents/hoangha.log` sẽ có các dòng:

```
pmem: <file>.im4p -> N symbols parsed (lzfse)
pmem: _allproc unslid=0x… runtime=0x…
pmem: proc struct layout -> name@0x1b8 pid@0x150 (node=0x… SpringBoard pid=…)
pmem: proc 0x… GarenaFreeFire pid=… task=0x… ptrs[0x10=0x… 0x88=0x…]
pmem: gPhysBase=0x… gVirtBase=0x…
pmem: allproc walk -> N entries
pmem: target GarenaFreeFire pid=… proc=… task=… pmap=…
pmem: read 64 byte(s) at VA 0x… -> <hex>
```

- `name@0x1b8 pid@0x150` → nếu giá trị không giống `0x1b8/0x150`, sửa `kOffProcName`
  / `kOffProcPid` trong `HHKernelOffsets.h` theo số in ra.
- `task=0x…` phải là con trỏ dạng `0xffffffe…`; nếu `0x0` → `kOffProcTask` sai, xem
  `ptrs[...]` để đoán offset đúng (trỏ vào struct kernel, không phải `0x0`).
- `pmap invalid` → `kOffTaskPmap` sai, thử `kOffTaskMap` + `kOffPmapMap`.
- `translate 0x… failed` → sai cấp bảng; kiểm tra chip đời nào (A13 = 39-bit; A14+ có
  thể là 42-bit với `(va>>42)&3`, `(va>>30)&0x7FF`, `(va>>14)&0xFFFF`).
- `LZFSE decode failed` / `symbol table empty` → kernelcache tải lỗi; xoá
  `Library/Caches/Kernelcaches/` rồi bấm START lại (cần mạng).

## 4. Tự làm tiếp phần hiển thị (ESP) — thứ tự việc

1. **Lấy base của framework game trong process đích.**
   - Cách không cần IL2CPP: đọc `dyld_all_image_infos` của process. Symbol
     `_dyld_all_image_infos` là của `dyld_shared_cache` (không nằm trong kernel),
     nên phải đọc field `task->proc->p_dyld_all_image_infos` (một số bản xnu không có),
     hoặc đi `task->map` → duyệt `vm_map_entry` để tìm vùng có Mach-O header
     `MH_MAGIC_64` + `LC_ID_DYLIB` chứa `UnityFramework`.
   - Cách gọn hơn: r/MINDO đã làm — walk danh sách image trong target.
2. **Tìm dữ liệu trận đấu.** Hai đường:
   - IL2CPP: `UnityFramework` export `il2cpp_domain_get`, `il2cpp_domain_get_assemblies`,
     `il2cpp_assembly_get_image`, `il2cpp_class_from_name`, `il2cpp_class_get_field_from_name`,
     `il2cpp_field_get_offset`, `il2cpp_class_get_method_from_name`,
     `il2cpp_runtime_invoke`. Cần đọc bảng export của UnityFramework (tự parse `LC_SYMTAB`
     của image đó qua `readBytes:atVA:inProcess:`) để lấy địa chỉ các hàm này.
   - Hoặc dò pattern trong heap (chậm: 8 byte/lệnh ANE, 16 KiB mỗi lần).
3. **Đọc ma trận camera + vị trí.** Từ class camera lấy `viewMatrix`/`projectionMatrix`
   (16 float 4x4), từ danh sách entity lấy world position, HP, team.
4. **Vẽ.** Không vẽ trong app: tạo `UIWindow` trong SpringBoard (đã có ở `HHRemoteCall`)
   + `CALayer` nhận `IOSurface`; app render bằng CPU/CoreGraphics vào IOSurface rồi
   đẩy sang. Tốc độ mục tiêu 10–15 fps, đo bằng `CACurrentMediaTime()`.
   Dùng `krw_kreadbuf` theo lô: mỗi lần đọc ≤ 8 byte là rất chậm, nên đọc cả trang
   16 KiB rồi cache — nhưng nhớ chỉ đọc trang nào thật sự cần.

## 5. Giới hạn cần biết

- Mỗi lệnh ANE chỉ chuyển ≤ 8 byte trong một trang 16 KiB → đọc nhiều phải gom trang.
- Kernel session chết nếu carrier socket bị đóng: luôn bấm STOP trước khi thoát app.
- iOS 27.3+ đã vá đường ANE này.
- Đọc bộ nhớ không làm đổi trạng thái process đích: không có gì bị ghi, không có
  dylib nào bị chèn, nên không để lại dấu trong tiến trình game.

## 6. Kernelcache để soi offline

Trên máy: `~/Library/Caches/Kernelcaches/kernelcache.iPhone12,5-24B156.im4p`
(đường dẫn trong sandbox app). Dùng `python3 tools/dump_symbols.py <file> allproc physbase virtbase`
để xem symbol. Nếu máy tính chưa có `ipsw`, cài `brew install blacktop/tap/ipsw`
hoặc `lzfse`.
