# ♞ Cờ Vua Pro (ChessPro)

App cờ vua iOS viết bằng SwiftUI, build IPA tự động bằng GitHub Actions.

## Tính năng

- Đấu với máy (3 mức độ: Dễ / Trung bình / Khó) hoặc 2 người chơi
- Engine cờ vua tự viết: alpha-beta pruning + quiescence search, bảng điểm vị trí quân
- **Đánh giá thế cờ** theo thời gian thực (thanh eval + điểm số)
- **Gợi ý nước đi tốt nhất** kèm mũi tên trên bàn cờ và diễn biến dự kiến
- Animation di chuyển quân mượt, highlight nước hợp lệ / nước vừa đi / chiếu
- Đầy đủ luật: nhập thành, bắt tốt qua đường, phong cấp, chiếu hết, hòa
- Lịch sử nước đi, quân đã ăn, chênh lệch vật chất, đi lại (undo), lật bàn

## Build IPA

Mỗi lần push lên nhánh `main`, workflow **Build IPA** sẽ chạy trên macOS,
build bản Release không ký và đăng file `ChessPro-unsigned.ipa` ở mục Releases.

IPA chưa ký nên cần cài bằng AltStore, SideStore hoặc ESign
(các công cụ này sẽ ký lại bằng Apple ID của bạn).
