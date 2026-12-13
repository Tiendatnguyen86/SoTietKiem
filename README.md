# Sổ Tiết Kiệm (iOS Native via xtool)

Ứng dụng iOS thuần SwiftUI theo dõi tiết kiệm theo từng ngày trong tuần (`T2` đến `CN`), thống kê **Tiền vào / Tiền ra / Tiền tài khoản** theo từng ngân hàng, **Sổ nợ**, và tự động phân tích **thông báo biến động số dư** từ ngân hàng.

Dự án được tổ chức theo cấu trúc SwiftPM của [`xtool-org/xtool`](https://github.com/xtool-org/xtool) và thiết kế theo chuẩn giao diện Apple HIG của [`unslop-anything`](https://github.com/erkamyaman/unslop-anything) (`ios-native`) và [`unslop`](https://github.com/heydamir/unslop).

## Tính năng chính

- **Tổng quan tuần (`Tuần này`)**: Dải trạng thái 7 ngày `T2`–`CN`, tiến độ mục tiêu tiết kiệm ngày/tuần, biểu đồ `Charts` so sánh Tiền vào / Tiền ra từng ngày, chạm từng ngày để lọc nhanh giao dịch.
- **Tài khoản ngân hàng (`Tài khoản`)**: Theo dõi số dư nhiều ngân hàng (MB, TPBank, VCB, Techcombank, ACB...), xem dòng tiền vào/ra tuần của từng tài khoản và số dư khả dụng sau khi cộng trừ nợ.
- **Bắt thông báo biến động số dư (`BankNotificationParser` + `AppIntents`)**:
  - Hỗ trợ dán nhanh thông báo SMS/Email/Push từ MB Bank, TPBank, Vietcombank, Techcombank, ACB, BIDV, VPBank, MoMo... tự tách số tiền cộng/trừ, số dư mới và nội dung giao dịch.
  - Tích hợp `LogBankNotificationIntent` và URL scheme `sotietkiem://parse?text=...` để kết nối **Apple Shortcuts (Phím tắt) -> Tự động hóa**, tự ghi vào sổ ngay khi nhận SMS/Email biến động số dư mà không cần mở app.
- **Sổ nợ (`Sổ nợ`)**: Phân tách `Họ nợ mình`, `Mình nợ họ`, `Đã xong`, hỗ trợ thu/trả một phần hoặc toàn bộ và tự động cộng/trừ vào tài khoản ngân hàng khi tất toán.
- **Đơn vị & sao lưu (`Cài đặt`)**: Chuyển đổi hiển thị gọn theo nghìn (`50k`) hoặc đầy đủ (`50.000 ₫`), sao chép bảng tổng hợp tuần, xuất/sao lưu JSON và xóa dữ liệu mẫu chỉ với một chạm.

## Cấu trúc dự án

- `Package.swift` & `xtool.yml`: Cấu hình SwiftPM + xtool single-library product (`SoTietKiem`) kèm `SoTietKiemCore` thuần `Foundation`.
- `Support/Info.plist` & `Resources/AppIcon.png`: Metadata ứng dụng, URL scheme `sotietkiem`, biểu tượng `1024x1024`.
- `Sources/SoTietKiemCore/`: Models, lịch tuần Việt Nam (`T2`–`CN`), bộ định dạng tiền tệ `k`/`₫`, bộ phân tích thông báo ngân hàng, máy tính tổng hợp và lưu trữ JSON nguyên tử.
- `Sources/SoTietKiem/`: Giao diện SwiftUI thuần iOS 17+ (`NavigationStack`, `TabView`, `Charts`, `List(.insetGrouped)`, `AppIntents`).
- `Tests/SoTietKiemCoreTests/`: Unit tests cho parser thông báo ngân hàng và logic kế toán tuần.
- `.github/workflows/build-ios-xtool.yml`: GitHub Actions tự động chạy test và build file `.ipa` bằng `xtool`.

## Cách build và cài lên iPhone bằng xtool

### Trên macOS hoặc Linux / WSL

1. Cài `xtool` theo hướng dẫn tại [xtool.sh](https://xtool.sh) và đăng nhập Apple ID (`xtool setup`).
2. Chạy unit test cho core:
   ```bash
   swift test --filter SoTietKiemCoreTests
   ```
3. Build và cài trực tiếp lên iPhone qua cáp USB:
   ```bash
   xtool dev
   ```
   Hoặc đóng gói file `.ipa`:
   ```bash
   xtool dev build -c release --ipa
   ```

### Khi làm việc trên Windows

Nếu không dùng WSL + Darwin SDK cục bộ, đẩy thư mục dự án lên GitHub và chạy workflow **Build iOS IPA with xtool** (`.github/workflows/build-ios-xtool.yml`) trên runner `macos-15` để tải về artifact `SoTietKiem.ipa`.
