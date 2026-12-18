# clb_app

A new Flutter project.

## Cấu hình môi trường

Giá trị cấu hình đọc lúc biên dịch qua `--dart-define-from-file`. Chúng nằm trong bản build và đọc ngược được, nên các file này chỉ chứa dữ liệu không bí mật. Mật khẩu không đặt ở đây.

| Biến | Mặc định trong code | Ý nghĩa |
|---|---|---|
| `APP_ENV` | `dev` | Tên môi trường (`dev` hoặc `prod`) |
| `LIBRARY_URL` | `https://thuviennhovietnhat.jp/` | URL thư viện mở từ app |

| File | Dùng khi |
|---|---|
| `config/dev.json` | Chạy máy local |
| `config/prod.json` | Build web, iOS, Android phát hành |
| `lib/core/config/app_config.dart` | Đọc biến trên, có giá trị mặc định nếu không truyền file |
| `android/key.properties.example` | Mẫu khóa ký Android. Copy thành `android/key.properties` (không commit) |

Chạy local:

```bash
flutter run --dart-define-from-file=config/dev.json
```

Build phát hành:

```bash
flutter build web --release --dart-define-from-file=config/prod.json
flutter build ios --release --dart-define-from-file=config/prod.json
flutter build appbundle --release --dart-define-from-file=config/prod.json
```

### Khóa ký Android (Play Store)

Release dùng `android/key.properties` khi file đó tồn tại. Chưa có file thì bản release vẫn ký bằng khóa debug, để `flutter run --release` chạy được.

Tạo keystore trên máy (không commit file `.jks`):

```bash
keytool -genkey -v -keystore ~/upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

Copy mẫu và điền mật khẩu thật, đường dẫn tuyệt đối tới file `.jks`:

```bash
cp android/key.properties.example android/key.properties
```

`android/key.properties`, `*.jks` và `*.keystore` đã nằm trong `.gitignore`.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
