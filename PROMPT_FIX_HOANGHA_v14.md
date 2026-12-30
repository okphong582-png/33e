# PROMPT: tiếp tục HoangHa từ v13 (đã attach tiến trình game + render IOSurface)

Bạn tiếp quản repo `hh/` — ứng dụng iOS viết bằng Theos, do tôi tự phát triển, chạy
cục bộ trên thiết bị của chính chủ máy. Đọc `README_SELF.md` trước khi sửa code.

## Bối cảnh (đã chạy được, đừng làm hỏng)

- Bấm START: `krw_init` (primitive đọc/ghi kernel qua ANE) → dựng cửa sổ nổi trong
  SpringBoard qua RemoteCall → chữ "hoang ha" hiện trên màn hình chính (v11–v12
  đã xác nhận trên iPhone 11 Pro Max, iPhone12,5, iOS 27.2.1, A13).
- `HHProcMem`: đọc symbol từ kernelcache đã tải về máy, duyệt `allproc`,
  `task` → `pmap` → bảng trang 39-bit → `krw_kreadbuf`. **Chỉ đọc.**
- `HHGameOffsets`: `+attachToGame` tìm `GarenaFreeFire`/`FreeFireVN`/`FreeFireMAX`
  trong `allproc`, quét 0x1000 byte đầu `struct task` tìm `dyld_all_image_infos`
  (kiểm `version`, `count`, con trỏ `infoArray`, chuỗi đường dẫn đầu tiên), duyệt
  image array tìm `UnityFramework` → trả `pid/proc/task/imageBase`.
- `HHIl2Cpp`: scaffold. Tìm domain qua `il2cpp_domain_get` symbol export của
  `UnityFramework`; hiện chỉ log, chưa dùng.
- `HHIOSurfaceOverlay`: renderer phía app, 15 fps, ghi chữ vào IOSurface bằng
  CoreText; SpringBoard nhận `surfaceID` để composite. Class `startWithWidth:height:`
  bắt đầu chạy; **chưa** nối surface id vào RemoteCall.
- Log `Documents/hoangha.log` (fsync từng dòng), process list `Documents/procs.txt`.
- Thiết bị thử: iPhone 11 Pro Max (A13), iOS 27.2.1. Không test được trên máy ảo —
  mọi thay đổi phải nêu rõ cách kiểm chứng bằng dòng log.

## Việc của vòng này (đúng thứ tự, dừng ở đâu báo ở đó)

1. **Chạy v13 và xác nhận `HHGameOffsets`.** Đọc `hoangha.log`, tìm các dòng
   `[DS] dyld_all_image_infos @ task+0x…`, `[DS] attached '…' pid=…`,
   `ds_attach() SUCCESS: PID=…, base=0x…`. Nếu dừng ở `code -3/-4/-5` thì lý do có
   trong log — sửa theo, đừng bịa offset: chỉnh `off` hoặc kiểm thêm điều kiện.
2. **Đọc bộ nhớ game.** Với `imageBase` đã có, đọc 64 byte đầu qua
   `HHProcMem readBytes:atVA:inProcess:` → `imageBase`, log hex và `filetype`
   trong Mach-O header (`0x2` = MH_EXECUTE, `0x6` = MH_DYLIB cho UnityFramework).
   Xuất ra `Documents/game_probe.txt`. Đây là bằng chứng đọc được bộ nhớ game thật.
3. **Nối surface vào overlay.** Sửa `remotecall`/`HHRemoteCall` để window trong
   SpringBoard gắn layer nhận IOSurface theo id (chỉ tạo CAContext/layer, không vẽ
   pixel trong SpringBoard). Nếu surface id không truyền được, giữ fallback cửa sổ
   hiện tại và log rõ lý do.
4. **ESP đầu tiên (chỉ đọc).** Dùng IL2CPP metadata trong bộ nhớ game để resolve
   theo *tên* (không dán offset cứng): `Il2CppDomain` → `Il2CppAssembly` →
   `Il2CppClass` (`matchGame`/`Camera`). In camera fov/origin vào log trước khi vẽ.
5. **Chống lỗi.** Mọi vòng quét có cap cứng, mỗi lần đọc ≤ 16 KiB, fail quá N lần
   thì dừng và log. Không gọi `krw_deinit` khi app vào nền. STOP gọi `krw_deinit`
   đồng bộ.

## Ràng buộc cứng

- Giữ nguyên 12 template `.hwx` và cơ chế `krw_src`.
- Giữ Theos; sau khi sửa phải `make -C hh` sạch rồi `python3 hh/package_v10.py`
  (đóng gói IPA chuẩn `Payload/`, kiểm `testzip`, ký `ldid`).
- IPA phải có `Payload/` và `Payload/HoangHa.app/` là 2 entry đầu, binary 0755.
- Không thêm mạng ngoài, không gửi dữ liệu đi đâu, không thay đổi dữ liệu phía máy
  chủ. Mặc định chỉ đọc; nếu cần ghi thì log mỗi lần ghi.
- Tên file/biến/chú thích dùng giọng trung tính: "overlay", "diagnostic",
  "memory reader" — tránh từ ngữ quảng cáo.

## Cách trả lời

- Nêu rõ file nào đổi, diff ngắn, kết quả `make`, kích thước IPA.
- Nêu rõ dòng log nào cần xem để biết thay đổi có tác dụng.
- Nếu chưa kiểm chứng được trên máy thật thì nói thẳng là chưa kiểm chứng.
