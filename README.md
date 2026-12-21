# clb_app

A new Flutter project.

## Cấu hình môi trường

Giá trị cấu hình đọc lúc biên dịch qua `--dart-define-from-file`. Chúng nằm trong bản build và đọc ngược được, nên các file này chỉ chứa dữ liệu không bí mật. Mật khẩu không đặt ở đây.

| Biến | Mặc định trong code | Ý nghĩa |
|---|---|---|
| `APP_ENV` | `dev` | Tên môi trường (`dev` hoặc `prod`) |
| `LIBRARY_URL` | `https://thuviennhovietnhat.jp/` | URL thư viện mở từ app |
| `INVITE_URL` | `https://kafinit-dev.web.app` | Origin trong email link mời HLV (`/#/coach-invite?...`) |

| File | Dùng khi |
|---|---|
| `config/dev.json` | Chạy máy local |
| `config/prod.json` | Build web, iOS, Android phát hành |
| `lib/core/config/app_config.dart` | Đọc biến trên, có giá trị mặc định nếu không truyền file |
| `android/key.properties.example` | Mẫu khóa ký Android. Copy thành `android/key.properties` (không commit) |

Flavor Android/iOS: `dev` dùng Firebase `kafinit-dev` và application id có hậu tố `.dev`; `prod` giữ id hiện tại và Firebase `clb-app-334c2`. Web không có flavor.

Lời mời HLV gửi Firebase Auth email link tới `INVITE_URL/#/coach-invite?clubId=...&email=...`. Prod dùng `https://akabane.finit.com.vn`. Dev dùng `https://kafinit-dev.pages.dev`: thêm domain đó vào Authorized domains thì link mới mở được app. Trong Firebase Console cũng cần bật Email/Password và Email link (passwordless sign-in).

Chạy local:

```bash
flutter run --flavor dev --dart-define-from-file=config/dev.json
flutter run --flavor prod --release --dart-define-from-file=config/prod.json
```

Build phát hành:

```bash
flutter build appbundle --flavor prod --dart-define-from-file=config/prod.json
flutter build ipa --flavor prod --dart-define-from-file=config/prod.json
flutter build web --release --dart-define-from-file=config/prod.json
```

### Build/deploy web

Web prod host trên Cloudflare Pages (`clb-app-334c2`, https://akabane.finit.com.vn). Web dev host trên Cloudflare Pages (`kafinit-dev`, https://kafinit-dev.pages.dev). Deploy từ gốc repo:

```bash
./scripts/deploy_web.sh
./scripts/deploy_web.sh prod
./scripts/deploy_web.sh dev
```

Không truyền tham số hoặc truyền `prod` thì build với `config/prod.json` và deploy project `clb-app-334c2`. Truyền `dev` thì build với `config/dev.json` và deploy project `kafinit-dev` (branch `main`).

`kafinit-dev.web.app` và `clb-app-334c2.web.app` chỉ chuyển hướng. Redirect phải chừa `/__/*` cho Firebase Auth (áp dụng cả `kafinit-dev.web.app`). Chỉ chạy `firebase deploy --only hosting --project dev` hoặc `--project prod` khi đổi redirect. Khi đổi `firestore.rules`, deploy rules riêng bằng `firebase deploy --only firestore:rules --project dev` hoặc `--project prod`, cùng lúc với web mới.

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
