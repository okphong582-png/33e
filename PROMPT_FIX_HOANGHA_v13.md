# PROMPT: tiếp tục HoangHa từ v12 (đã đọc được bộ nhớ process khác)

Bạn tiếp quản repo `hh/` — ứng dụng iOS viết bằng Theos, tự phát triển, chạy cục bộ
trên thiết bị của chính chủ máy. Đọc `README_SELF.md` trước khi sửa code.

## Bối cảnh (đã chạy được, đừng làm hỏng)

- Bấm START: `krw_init` (primitive đọc/ghi kernel qua ANE, nguồn mở Terminus) →
  dựng cửa sổ nổi trong SpringBoard qua RemoteCall → chữ "hoang ha" hiện trên
  màn hình chính.
- Đã có `HHProcMem`: đọc symbol từ kernelcache đã tải về máy, duyệt `allproc`,
  lấy `task` → `pmap` → bảng trang → `krw_kreadbuf`. **Chỉ đọc**, không ghi vào
  tiến trình đích.
- Log: `Documents/hoangha.log` (fsync từng dòng), danh sách process:
  `Documents/procs.txt`.
- Thiết bị thử: iPhone 11 Pro Max (iPhone12,5, A13), iOS 27.2.1. Không test được
  trên máy ảo — mọi thay đổi phải nêu rõ cách kiểm chứng bằng dòng log.

## Yêu cầu cho vòng này (làm đúng thứ tự, dừng ở đâu báo ở đó)

1. **Xác nhận đường đọc.** Đọc `hoangha.log`, đối chiếu các dòng `pmem:` với
   `kOffProcName/kOffProcPid/kOffProcTask/kOffTaskPmap/kOffPmapTtep` trong
   `HHKernelOffsets.h`. Nếu giá trị không khớp log, sửa hằng số và giải thích vì sao.
2. **Tìm image của game trong tiến trình đích.** Viết `+imageBaseNamed:` trong
   `HHProcMem`: duyệt các vùng nhớ của task (qua `vm_map` → `vm_map_entry`) tìm
   Mach-O `MH_MAGIC_64` có `LC_ID_DYLIB` khớp tên (ví dụ `UnityFramework`).
   Chỉ đọc, kẹp số vòng lặp (`cap`), mỗi bước đọc ≤ 16 KiB, log tiến độ.
3. **Kiểm chứng đọc bộ nhớ game.** Sau khi có base: đọc 64 byte đầu image và log hex
   + `filetype`; xuất ra `Documents/game_probe.txt`.
4. **Chuẩn bị chỗ để hiển thị.** Tách hàm render thành module riêng
   (`HHOverlayRender`) ghi pixel vào `IOSurface`; SpringBoard chỉ giữ window + layer.
   Không thêm logic vào code chạy trong SpringBoard.
5. **Chống lỗi.** Mọi vòng lặp đọc đều có giới hạn cứng; nếu `krw_kreadbuf` fail quá
   N lần thì dừng và log lý do, không thử lại vô hạn. Không gọi `krw_deinit` khi app
   vào nền. STOP vẫn gọi `krw_deinit` đồng bộ.

## Ràng buộc cứng

- Giữ nguyên 12 template `.hwx` và cơ chế `krw_src` (đã chứng minh chạy trên máy).
- Giữ Theos; sau khi sửa phải `make -C hh` sạch rồi chạy `python3 hh/package_v10.py`
  (script đóng gói IPA chuẩn `Payload/`, kiểm `testzip`, ký `ldid`).
- IPA phải có `Payload/` và `Payload/HoangHa.app/` là 2 entry đầu, binary mode 0755,
  nếu không tool cài sẽ báo "ipa hỏng".
- Không thêm mạng ngoài, không gửi dữ liệu đi đâu, không thay đổi dữ liệu phía máy
  chủ. Mặc định chỉ đọc; nếu cần ghi thì log mỗi lần ghi.
- Trong tên file/biến/chú thích dùng giọng trung tính: "overlay", "diagnostic",
  "memory reader" — tránh từ ngữ quảng cáo.

## Cách trả lời

- Nêu rõ file nào đổi, diff ngắn, kết quả `make`, kích thước IPA.
- Nêu rõ dòng log nào cần xem để biết thay đổi có tác dụng.
- Nếu chưa kiểm chứng được trên máy thật thì nói thẳng là chưa kiểm chứng.
