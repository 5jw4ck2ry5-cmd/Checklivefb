# ♞ Cờ Vua Pro (ChessPro)

App cờ vua iOS viết bằng SwiftUI, build IPA tự động bằng GitHub Actions.

## Tính năng

- Đấu với máy (3 mức độ: Dễ / Trung bình / Khó) hoặc 2 người chơi
- Engine cờ vua tự viết: alpha-beta pruning + quiescence search, bảng điểm vị trí quân
- **Đánh giá thế cờ** theo thời gian thực (thanh eval + điểm số)
- **Gợi ý nước đi tốt nhất** kèm mũi tên trên bàn cờ và diễn biến dự kiến
- Animation tùm lum: kéo-thả quân, quân nảy khi đáp xuống, hiệu ứng nổ khi ăn quân, confetti khi phong cấp/chiếu hết, mũi tên gợi ý chạy nét đứt, nền chuyển động với quân cờ bay, 4 theme bàn cờ
- Đầy đủ luật: nhập thành, bắt tốt qua đường, phong cấp, chiếu hết, hòa
- Lịch sử nước đi, quân đã ăn, chênh lệch vật chất, đi lại (undo), lật bàn

## Build IPA

Mỗi lần push lên nhánh `main`, workflow **Build IPA** sẽ chạy trên macOS,
build bản Release không ký và đăng file `ChessPro-unsigned.ipa` ở mục Releases.

IPA chưa ký nên cần cài bằng AltStore, SideStore hoặc ESign
(các công cụ này sẽ ký lại bằng Apple ID của bạn).

> Lưu ý: nếu GitHub Actions không kiếm được runner macOS (lỗi hạ tầng), cứ push lại hoặc bấm Re-run để build lại.

Bản web chơi thử: https://5jw4ck2ry5-cmd.github.io/Checklivefb/
