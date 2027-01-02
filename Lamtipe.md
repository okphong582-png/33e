# Lamtipe — Tổng hợp trạng thái hiện tại (Mizze / Minhduchehe-main)

Tài liệu này ghi nhận chính xác những gì đã có sẵn trong gói ZIP (`Mizze-Terminus-WIP.zip`) và các phần còn đang ở trạng thái gốc của commit `23beec7` để bạn tự tiếp tục hoàn thiện.

---

## 1. Những gì đã làm xong trong gói này

### A. Tài nguyên & mã nguồn đã giải nén từ `Terminus-main.zip`
- Thư mục `terminus/` (`42` file, chưa nối vào `Makefile.app`):
  - `terminus/krw/` (`hwx_layout.*`, `krw.*`, `krw_ane_read.m`, `krw_ane_write.m`, `krw_api.m`, `krw_api_internal.h`, `krw_bulk.m`, `krw_internal.h`, `krw_private.*`, `krw_socket.m`, `krw_util.*`, `target.*`, `transport.*`)
  - `terminus/kaslr/` (`kaslr_log.h`, `kaslr_slide.*`, `kernel_layout.*`, `leak.*`)
  - `terminus/demo/` (`demo_target.*`, `bulk_session_lease.*`)
  - `terminus/third_party/` (`libgrabkernel2/`, `partial/`)
- Thư mục `app/layout/Resources/`:
  - `12` file template `.hwx` từ `Terminus-main.zip` (`read_*_template.hwx`, `write_*_template.hwx`, `zero_*_template.hwx`).
  - `kernelcache.iPhone14,3-24B156.im4p` (`21,269,765` bytes).

### B. Sửa hàm tìm kernelcache offline
- Trong `terminus/krw/krw.m` (`bundledKernelcachePathForMachine:build:`, dòng 436–483):
  - Bổ sung kiểm tra tên file có đuôi `.im4p` và dạng không đuôi (`kernelcache.<machine>-<build>.im4p`, `kernelcache.<machine>-<build>`, bản viết thường, `kernelcache.im4p`, `kernelcache`).
  - Kiểm tra cả `[NSBundle bundleForClass:self.class]`, `NSBundle.mainBundle`, `bundle.resourcePath` trực tiếp và `Documents/`, kèm điều kiện kích thước `>= 1 MB` và log `KASLR bundled kernelcache hit: ...`.

### C. Đổi tên thương hiệu `MINHDUC` → `Mizze` (`8` file)
- `Makefile.app`: `APPLICATION_NAME := Mizze`
- `app/layout/Resources/Info.plist`: `CFBundleExecutable` → `Mizze`, thêm URL scheme `mizze` và giữ `minhduc` làm fallback (giữ nguyên `CFBundleIdentifier` là `com.tranminhduc.ff` để tương thích kiểm tra gói của `vendor/APIClient/libAPIClient.a`).
- `app/BootLogPopup.m`: `@"@Mizze"`
- `app/sources/MDLicenseGate.mm`: `@"Mizze"`
- `app/sources/MDLogView.mm`: `@"@Mizze"`
- `app/sources/SettingsViewController.mm`: `handle = @"mizze"`
- `esp/esp/esp.mm`: `customDefault = @"@Mizze"`
- `esp/hud/HUDMainApplicationDelegate.mm`: `@".mizze_hud_parked"`

### D. Backup đã tạo trên máy
- `C:\Users\A thuy SG\Desktop\New folder (18)\backups\minhduchehe-before-terminus-merge-20270102-195126.zip` (`252` file, `2,749,956` bytes)
- `C:\Users\A thuy SG\Desktop\New folder (18)\backups\minhduchehe-before-mizze-rename-20270102-201848.zip` (`10` file, `129,395` bytes)

---

## 2. Phần chưa làm (bạn tự hoàn thiện tiếp)

1. **Cấu hình build (`Makefile.app` & `.github/workflows/build.yml`)**:
   - Hiện `Makefile.app` chưa biên dịch các file trong `terminus/`. Nếu tự tích hợp vào build Theos, cần bổ sung đường dẫn header:
     `-Iterminus/krw -Iterminus/kaslr -Iterminus/demo -Iterminus/third_party/libgrabkernel2/include -Iterminus/third_party/partial/include`
     cùng các file `.m`/`.c` tương ứng trong `terminus/` (và rà lại cờ `-fobjc-arc`, thư viện `z`, `compression` đã có sẵn trong `Makefile.app`).
   - Lưu ý `.github/workflows/build.yml` đang chạy `make -f Makefile.app package FINALPACKAGE=1` trên `macos-14` với `iPhoneOS18.6.sdk`.

2. **Các module lõi hiện vẫn nguyên trạng theo commit `23beec7`**:
   - `kexploit/*`, `sandbox_escape.m`, `platformize.m`
   - `remote/*` (`RemoteCall.m`, `Thread.m`, `VM.m`, `SpringBoardOverlay.m`, v.v.)
   - `app/KernelBoot.m`, `app/sources/MDLog.mm`, `app/sources/GameViewController.mm`
   - `esp/DSMemory.m`, `esp/esp/GameOffsets.mm`, `esp/esp/esp.mm` (trừ dòng `customDefault` đã đổi tên ở mục 1C)

3. **Quản lý Git & Release**:
   - Toàn bộ thay đổi trên chưa được `git commit` hay `git push` lên GitHub.
   - Sau khi tự hoàn thiện và kiểm tra biên dịch, bạn tự quyết định việc `git add` / `git commit` / `git push`. Lưu ý file `app/layout/Resources/kernelcache.iPhone14,3-24B156.im4p` nặng ~`21.2 MB` (không bị ignore trong `.gitignore`).
