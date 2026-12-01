# app

Mã nguồn ứng dụng Flutter. Tổ chức theo tính năng: mỗi tính năng có `domain/` (thực thể, hợp đồng, quy tắc),
`data/` (đọc / ghi tệp, byte, mạng, mô hình) và `presentation/` (Cubit, trang, widget). Phần dùng chung ở `lib/core/`.

## Dữ liệu cục bộ

Ứng dụng đọc các thư mục và tệp sau trong thư mục gốc repo. Chúng không có trong repo:

- `local/` — tài khoản, cài đặt, nhật ký từng tài khoản;
- `captures/` — bản ghi gói tin;
- `data/*.tsv` — bảng tên và thông số;
- `il2cpp_out/tables/strings.tsv` — bảng chuỗi.

Thiếu tệp nào thì màn hình báo tên tệp đó.

## Kiểm

```powershell
dart format --set-exit-if-changed .
flutter analyze
flutter test
```
