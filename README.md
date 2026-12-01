# Lords Mobile account manager (Flutter, Windows)

Một màn hình Windows để theo dõi nhiều tài khoản Lords Mobile cùng lúc: số liệu từng tài khoản, nhật ký, cảnh báo, và
cài đặt riêng cho từng tài khoản.

## Có gì trong đó

- Danh sách tài khoản, mỗi tài khoản một thẻ có số liệu, nút Khởi động / Dừng.
- Mỗi tài khoản có các tab: công trình, túi đồ, quân đội, nghiên cứu, thiên phú, anh hùng, bản đồ, báo cáo, thư, bang,
  Kho Báu, cảnh báo, cài đặt, log.
- Cảnh báo bằng dòng đỏ, nhật ký và âm thanh.
- Cài đặt riêng từng tài khoản, có Lưu và Bỏ thay đổi.
- Tự động hoá: mặc định chỉ ghi nhật ký những việc sẽ làm; bật công tắc "Gửi thật" trong cài đặt của tài khoản thì
  mới thực hiện.

## Cấu trúc

- `app/` — mã nguồn Flutter. Xem `app/README.md`.

## Build

```powershell
cd app
flutter pub get
flutter build windows
```

## Kiểm

```powershell
cd app
flutter analyze
flutter test
```
