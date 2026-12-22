# CLB App — Hướng dẫn cho Claude Code

## Tổng quan dự án

Ứng dụng Flutter đa nền tảng quản lý câu lạc bộ võ thuật (Karate), bao gồm: lịch tập, đăng ký thành viên, thông báo, và quản lý quỹ.

- **Backend:** Firebase (Firestore, Auth, FCM) + Cloud Functions (Node.js 20)
- **Ngôn ngữ:** Dart 3.11.5+, Flutter stable
- **State management:** Flutter Riverpod 2.5.0
- **Navigation:** GoRouter 14.0.0

---

## Tech Stack

| Thành phần | Thư viện / Phiên bản |
|---|---|
| UI | Flutter + Material Design 3 + google_fonts (Be Vietnam Pro) |
| State management | flutter_riverpod 2.5.0 |
| Navigation | go_router 14.0.0 |
| Database | cloud_firestore 5.0.0 |
| Auth | firebase_auth 5.0.0 |
| Push notifications | firebase_messaging 15.0.0 |
| Calendar | table_calendar 3.1.0 |
| Localization | intl 0.19.0 (vi_VN) |
| Local storage | shared_preferences 2.3.0 |

---

## Kiến trúc

**Clean Architecture với Repository Pattern.** Mỗi feature có 3 lớp:

```
lib/
├── core/
│   ├── router/app_router.dart       # GoRouter — toàn bộ routing tập trung đây
│   ├── theme/app_tokens.dart        # Token màu, chữ, khoảng cách KAVIJA
│   └── theme/app_theme.dart         # Material 3 theme từ token
├── features/
│   ├── auth/                        # Login, Google Sign-In, onboarding, profile, RBAC providers
│   ├── schedule/                    # Lịch tập (calendar, session CRUD)
│   ├── registration/                # Đăng ký thành viên (admin)
│   ├── groups/                      # Quản lý nhóm
│   ├── announcements/               # Thông báo
│   ├── clubs/                       # Quản lý câu lạc bộ và tài khoản HLV
│   ├── coach/                       # Màn hình HLV (nhóm, thành viên, đăng ký)
│   ├── guest/                       # View công khai (không cần login)
│   ├── fund/                        # Quản lý quỹ/học phí
│   └── notifications/               # FCM service
├── shared/
│   └── widgets/                     # AppDrawer, LoadingWidget
└── main.dart
```

- `*_model.dart` — Data class với `fromFirestore()` / `toFirestore()`
- `*_repository.dart` — Tương tác Firestore
- `*_provider.dart` — Riverpod providers (StreamProvider, StateProvider, etc.)

**Provider chain mẫu (Schedule):**
`sessionStream` → `filteredSessions` → `filteredSessionsByDate` → `selectedDaySessions`

Lịch tập có hai mục **Phong trào** / **Thi đấu** (`selectedSessionTypeProvider`), lọc theo `sessions.type`: `phong_trao` | `thi_dau`. Buổi cũ không có `type`: tên chứa "thi đấu" thì vào Thi đấu, còn lại là Phong trào.

---

## Bốn vai trò người dùng

### Role values (Firestore `users/{uid}.role`)

| Role | Giá trị | Mô tả |
|---|---|---|
| Guest | `null` (chưa đăng nhập) | Xem công khai |
| Thành viên | `'member_user'` | Xem lịch/thông báo của CLB và nhóm mình |
| Huấn luyện viên | suy ra từ CLB | `'coach'` khi `coachClubsProvider` không rỗng. Hồ sơ `users.role` có thể vẫn là `'member_user'` hoặc `'coach'` cũ |
| Quản trị viên | `'admin'` | Toàn quyền. Luôn là admin, không phụ thuộc danh sách CLB |

Không còn mặc định admin: nếu user đã đăng nhập nhưng chưa có doc trong `users`, `userRoleProvider` trả `null` và router chuyển tới `/onboarding`, trừ HLV đã xác minh email (tự tạo hồ sơ tối thiểu).

Role `'coach'` cũ mà không còn CLB nào thì `userRoleProvider` trả `'member_user'`. Đang tải profile hoặc danh sách CLB thì role chưa sẵn sàng (`roleReadyProvider` = false) để menu/router không nháy.

### RBAC Providers (`lib/features/auth/auth_provider.dart`)

```dart
userProfileProvider       // StreamProvider<Map<String,dynamic>?> — Firestore users/{uid}; null nếu chưa có hồ sơ
hasProfileProvider        // Provider<bool> — true khi profile đã load và doc users/{uid} tồn tại
roleReadyProvider         // Provider<bool> — false khi đang tải profile hoặc CLB (trừ admin)
userRoleProvider          // Provider<String?> — 'admin' | 'coach' | 'member_user' | null
isAdminProvider           // Provider<bool>
isCoachProvider           // Provider<bool>
isMemberProvider          // Provider<bool>
isGuestProvider           // Provider<bool> — true khi chưa đăng nhập
isAuthenticatedProvider   // Provider<bool>
coachClubsProvider        // CLB có coachEmails chứa email đã xác minh, cộng CLB cũ coachUid == uid
selectedClubIdProvider    // CLB HLV đang chọn, nhớ shared_preferences theo uid
currentUserClubIdProvider // HLV: CLB đang chọn; thành viên: clubId trên hồ sơ
currentUserRegionIdProvider // HLV: region của CLB đang chọn; thành viên: regionId trên hồ sơ
currentUserClubNameProvider // tên CLB tương ứng currentUserClubIdProvider
myClubMembershipProvider  // StreamProvider — club-members theo userId: none | pending | active
effectiveClubMembershipProvider // membership hiệu lực; fallback clubId cũ trên users/{uid}
```

### Màn hình theo vai trò

**Guest:**
- `/` — Lịch tập công khai (`/guest/schedules` redirect về `/`)
- `/login` — Đăng nhập (email/mật khẩu; Google Sign-In khi `ENABLE_GOOGLE_SIGN_IN=true`). Web dùng logo KAVIJA Akabane qua `ClubLogo`.
- `/signup` — Đăng ký tài khoản (`/guest/register` redirect về `/signup`)
- `/logged-out` — Màn sau khi đăng xuất; nút Đóng về `/`
- `/coach-invite` — Lời mời HLV (không cần đăng nhập để vào). Mở từ email link; xác nhận Đồng ý / Từ chối

**Đã đăng nhập nhưng chưa có hồ sơ `users/{uid}`:**
- `/onboarding` — Hoàn tất hồ sơ tài khoản (sau Google Sign-In hoặc tài khoản chưa có doc). Có thể chọn CLB không bắt buộc, giống `/signup`.
- HLV lần đầu: email nằm trong `coachEmails` và `emailVerified == true` thì tự tạo hồ sơ tối thiểu (`fullName` từ tên trong CLB, email, role `member_user`, `createdAt`) và bỏ qua `/onboarding`.
- `/coach-invite` vẫn vào được khi chưa có hồ sơ, để người được mời Đồng ý / Từ chối trước. Sau khi chấp nhận, bootstrap HLV tạo hồ sơ nếu email đã nằm trong `coachEmails`.

**Thành viên (`member_user`):**
- `/` — Lịch tập. Đã vào CLB: lịch công khai vùng + lịch nhóm. Chưa vào CLB / chờ duyệt: lịch công khai như khách + banner
- `/announcements` — Thông báo (CLB của mình + nhóm của mình, chỉ đọc). Chưa vào CLB: thông báo công khai
- `/club/join` — Đăng ký vào CLB (tạo `club-members` status=`pending`)
- `/groups/pick` — Nhóm của tôi (khi đã vào CLB)
- `/profile` — Thông tin cá nhân (xem/sửa từng mục)
- Lời mời HLV pending (email đã xác minh): thẻ Đồng ý / Từ chối ở đầu lịch tập và `/profile`

**Huấn luyện viên (`coach`):**
- `/` — Lịch tập (lịch công khai + lịch toàn CLB, có thể tạo/sửa/xóa trong CLB đang chọn)
- `/announcements` — Thông báo CLB đang chọn (tạo/sửa/xóa)
- `/coach/groups` — Quản lý nhóm CLB đang chọn
- `/coach/members` — Thành viên CLB đang chọn
- `/coach/registrations` — Duyệt đăng ký thành viên (pending `club-members`)
- `/groups/pick` — Nhóm của tôi
- `/profile` — Thông tin cá nhân; mục Câu lạc bộ liệt kê mọi CLB đang đứng
- Menu nhóm Câu lạc bộ: dòng `CLB đang chọn: <tên>` chỉ khi đứng từ 2 CLB

**Quản trị viên (`admin`):**
- `/` — Calendar view lịch tập (tạo/sửa/xóa session)
- `/announcements` — Thông báo (tạo/sửa, target theo nhóm)
- `/register` — Danh sách đăng ký thành viên
- `/admin/clubs` — Danh sách CLB (tên, khu vực, số HLV). Tạo CLB bằng sheet Tên + Khu vực, không tạo tài khoản Auth cho HLV
- `/admin/clubs/:id` — Đổi tên/khu vực, thêm HLV từ thành viên đã duyệt của CLB hoặc mời bằng email, sửa/gỡ HLV (kể cả đổi email), xoá CLB. Chọn từ thành viên: `club-members` status=`active` của CLB đó (`clubMembersStreamProvider`), ẩn email đã có trong `coachEmails`; xác nhận rồi gọi `addCoach` (email trim + lowercase, tên lấy `memberName`). Nhập email: tạo `coachInvites/{clubId}_{email}` status=`pending` rồi `sendSignInLinkToEmail`; không ghi `coaches`/`coachEmails`. Dưới danh sách HLV, mục **Đang chờ xác nhận** liệt kê lời mời pending (tên, email, ngày mời) với **Gửi lại email** và **Huỷ lời mời**
- `/admin/groups` — Quản lý nhóm
- `/admin/club-members` — Thành viên CLB (toàn hệ thống)
- `/admin/registrations` — Duyệt đăng ký (filter theo khu vực + CLB; data source: `club-members` status=`pending`; client-side filtering)
- `/fund` — Quản lý quỹ và học phí
- `/profile` — Thông tin cá nhân (xem/sửa từng mục)

Menu trái: hàng đầu chỉ gồm chip trạng thái CLB (nếu có) và nút đóng, ô **Thư Viện Nhỏ Việt Nhật**, nhóm Chung / Câu lạc bộ / Quản lý hoặc Quản trị / Tài khoản (Thông tin cá nhân, Đăng xuất). Đã đăng nhập mà hồ sơ hoặc role chưa tải xong vẫn hiện Tài khoản với Đăng xuất.

### Form đăng ký tài khoản (`/signup`)

**Validation rules:**

| Field | Rule |
|---|---|
| Họ và tên | Bắt buộc, không được trống |
| Email | Regex `^[\w.+-]+@([\w-]+\.)+[a-zA-Z]{2,}$` — hỗ trợ multi-level domain (`vti.com.vn`, `co.jp`) |
| Số điện thoại | Không bắt buộc. Để trống thì hợp lệ. Nếu nhập: Regex `^\d{11}$` — 11 chữ số Nhật. Dùng `FilteringTextInputFormatter.digitsOnly`, `maxLength: 11`, `counterText: ''` |
| Địa chỉ | Bắt buộc, không được trống |
| Loại visa | `DropdownButtonFormField<String>` — 5 lựa chọn cố định: Du học sinh, Kĩ sư, Thực tập sinh, Gino, Vĩnh trú |
| Thời hạn visa | Date picker, bắt buộc, validate riêng ngoài `Form.validate()` |
| Mục đích tập luyện | Không bắt buộc. `DropdownButtonFormField` có mục `Chưa chọn` (null). Để trống thì không ghi field |
| Thời gian đã tập luyện | Không bắt buộc. `DropdownButtonFormField` có mục `Chưa chọn` (null). Để trống thì không ghi field |
| Mật khẩu | Tối thiểu 6 ký tự |
| Xác nhận mật khẩu | Phải khớp với mật khẩu |
| Câu lạc bộ | Không bắt buộc. Switch `Đăng ký vào câu lạc bộ ngay`, mặc định bật, chọn sẵn Kanto + Akabane. Vẫn tắt được. Bật thì chọn khu vực + CLB (`ClubPickerFields`). Danh sách CLB chưa tải xong hoặc không có Akabane thì để trống CLB. Bật mà chưa chọn CLB thì không submit |

**Tab navigation:** Tất cả `TextFormField` có `textInputAction: TextInputAction.next` + `onFieldSubmitted: (_) => FocusScope.of(context).nextFocus()`. Field cuối (`Xác nhận mật khẩu`) dùng `TextInputAction.done`.

### Google Sign-In

Bật theo `ENABLE_GOOGLE_SIGN_IN` (`AppConfig.enableGoogleSignIn`). Dev và prod đều bật. App iOS/Android prod còn thiếu OAuth client.

1. Màn `/login`: nút **Đăng nhập bằng Google** (OutlinedButton) dưới form email/mật khẩu.
2. Web: `FirebaseAuth.signInWithPopup(GoogleAuthProvider())`. Android/iOS: `google_sign_in` lấy idToken → `GoogleAuthProvider.credential` → `signInWithCredential`. User huỷ thì không hiện lỗi.
3. Đăng xuất gọi thêm `GoogleSignIn.instance.signOut()` trên mobile.
4. Nếu `users/{uid}` chưa tồn tại → `/onboarding`, trừ HLV đã xác minh email nằm trong `coachEmails` (tự tạo hồ sơ tối thiểu).
5. Onboarding dùng chung field/validation với `/signup` (tên điền sẵn từ Google, email chỉ đọc, không mật khẩu). Có khối CLB không bắt buộc giống `/signup`. Submit ghi `users/{uid}` role=`member_user` (không clubId); nếu đã chọn CLB thì tạo `club-members` pending.
6. Nếu email đã có trong `club-members` → thông báo "Email này đã có hồ sơ. Hãy đăng nhập bằng mật khẩu." rồi đăng xuất, không tạo trùng.

### Luồng tài khoản và vào CLB

1. **Đăng ký tài khoản** tại `/signup` (link từ `/login`) và hoàn tất hồ sơ tại `/onboarding` (Google Sign-In):
   - Điền thông tin cá nhân, visa, mật khẩu (`/signup`). Cuối form, trước nút submit: khối **Câu lạc bộ (không bắt buộc)** (`OptionalClubPicker`).
   - Switch `Đăng ký vào câu lạc bộ ngay`, mặc định **bật**, chọn sẵn Kanto + Akabane giống `/club/join`. Vẫn tắt được. Danh sách CLB chưa tải xong hoặc không có Akabane thì để trống CLB. Bật mà chưa chọn CLB thì báo lỗi, không submit. Tắt thì không kiểm tra CLB.
   - Submit: tạo Firebase Auth user (chỉ `/signup`) → ghi `users/{uid}` (role=`member_user`, **không** clubId — rules cấm). Nếu đã chọn CLB thì tạo `club-members` status=`pending` cho chính mình bằng `requestPendingClubJoin` / `ClubMemberRepository.requestPendingJoin` (cùng hàm với `/club/join`; tên/email lấy từ hồ sơ vừa tạo, `userId` = uid).
   - Tắt switch: không tạo `club-members`. Vào app ở trạng thái **Chưa vào CLB**.
   - Gửi CLB thành công: SnackBar `Đã tạo tài khoản và gửi đăng ký vào <tên CLB>. Chờ HLV duyệt.`
   - Lỗi bước CLB: tài khoản vẫn giữ; SnackBar `Đã tạo tài khoản, nhưng chưa gửi được đăng ký CLB. Bạn có thể đăng ký lại ở mục Vào CLB.`; vẫn vào app.
   - **Lưu ý**: `createUserWithEmailAndPassword` tự đăng nhập user mới.

2. **Đăng ký vào CLB** tại `/club/join`:
   - Chọn khu vực + CLB (auto-select Kanto + Akabane)
   - Tạo `club-members` status=`pending` bằng `requestPendingJoin` (tên/email lấy từ hồ sơ)
   - Không gửi lại nếu đã có bản ghi pending/active

3. **Admin/HLV duyệt** tại `/admin/registrations` hoặc `/coach/registrations`:
   - Filter: Khu vực (từ `kChihoList`) + Câu lạc bộ (từ `clubsStreamProvider`, lọc theo khu vực)
   - Data source admin: `allClubMembersStreamProvider`. HLV: `clubMembersStreamProvider(clubId)` với `where clubId == CLB đang chọn`. Collection `club-members` — **không** phải `registrations`
   - Approve: `club-members.status=active` và `update` `clubId/clubName/regionId/regionName` vào `users/{userId}` (HLV không đọc users) | Reject: `deleteMember(id)`
   - Mỗi card hiển thị: tên, email, badge CLB (primary color), badge khu vực (orange), ngày đăng ký

Thành viên cũ đã có `clubId` + `club-members` active giữ nguyên.

### Xoá tài khoản (App Store 5.1.1(v))

- `/profile` cuối màn: **Xoá tài khoản** chữ đỏ. Admin không tự xoá; hiện "Liên hệ quản trị viên khác để xoá".
- Sheet nói rõ xoá hồ sơ, đăng ký CLB, tài khoản đăng nhập; không khôi phục được. HLV: email vẫn trong `coachEmails`, admin gỡ sau.
- Xác thực lại: mật khẩu, hoặc Google nếu tài khoản Google. Nút đỏ xác nhận.
- Thứ tự: xác thực lại → gỡ uid khỏi `groups.memberIds` → xoá `club-members` của mình → xoá `users/{uid}` → xoá Auth user → `/logged-out`.
- Lỗi giữa chừng: báo trong sheet, bấm lại chạy tiếp (mỗi bước idempotent). `accountDeletionInProgressProvider` giữ router/bootstrap không đẩy `/onboarding` và không tự tạo lại `users/{uid}`.

### Scoping dữ liệu

Các model sau có `clubId` và/hoặc `regionId` để phân quyền dữ liệu theo CLB:

| Model | Trường thêm |
|---|---|
| `SessionModel` | `clubId?`, `regionId?` |
| `AnnouncementModel` | `clubId?` |
| `GroupModel` | `clubId?` |
| `RegistrationModel` | `clubId?`, `clubName?` |
| `ClubMemberModel` | `clubId` (existing) |

Khi HLV tạo session/announcement/group, `clubId`/`regionId` tự điền từ `currentUserClubIdProvider`/`currentUserRegionIdProvider` (CLB đang chọn). Sửa/xoá session, thông báo, nhóm của CLB khác CLB đang chọn bị chặn trên client.

### Dữ liệu CLB và HLV

`clubs/{id}`:

| Trường | Ý nghĩa |
|---|---|
| `name`, `regionId`, `regionName` | Tên và khu vực |
| `coaches` | `[{email, name}]` — email trim + lowercase, không trùng trong 1 CLB |
| `coachEmails` | `[email]` — luôn ghi cùng `coaches` |
| `coachEmail` / `coachName` / `coachUid` | Trường cũ, chỉ đọc. `ClubModel.fromFirestore` dựng 1 HLV nếu chưa có `coaches` |
| `createdAt` | Thời điểm tạo |

- 1 CLB có nhiều HLV, 1 HLV đứng nhiều CLB.
- Không tạo tài khoản Auth / mật khẩu / email đặt mật khẩu khi thêm HLV.
- Admin thêm HLV từ `/admin/clubs/:id`: chọn thành viên đã duyệt thì gọi `addCoach` ngay. Nhập email thì tạo lời mời `coachInvites/{clubId}_{emailLower}` `{clubId, clubName, email, name, invitedBy, invitedAt, status: pending}` và gửi Firebase Auth email link (`INVITE_URL/#/coach-invite?clubId=...&email=...`). Email đã là HLV thì không mời. Đã có lời mời pending thì gửi lại email.
- Người được mời mở `/coach-invite` (email link hoặc đã đăng nhập đúng email đã xác minh, kể cả Google). Đồng ý: transaction thêm `{email, name}` vào `coaches`/`coachEmails` và xoá lời mời. Từ chối: xoá lời mời. Chưa có `users/{uid}` thì bootstrap HLV hiện có tạo hồ sơ tối thiểu sau khi email đã nằm trong `coachEmails`.
- Thêm/sửa/gỡ HLV dùng transaction. Lần đầu sửa danh sách HLV của CLB cũ thì ghi `coaches`/`coachEmails` và xoá 3 trường cũ.
- Đổi tên/khu vực CLB cập nhật `clubName`/`regionId`/`regionName` trên `club-members` và `users` cùng `clubId`, batch tối đa 500 thao tác.
- Quyền HLV theo `coachEmails` chỉ khi `emailVerified == true`. Gỡ khỏi CLB thì mất quyền ngay, không cần sửa `users/{uid}`.

---

## Firebase / Backend

**Prod Project ID:** `clb-app-334c2` | **Dev Project ID:** `kafinit-dev` | Config: `lib/core/config/firebase_env.dart` (`lib/firebase_options_dev.dart`, `lib/firebase_options_prod.dart`) | Rules: `firestore.rules` | `.firebaserc` aliases: `dev`, `prod` (default `prod`)

Rules mặc định **cấm**. `myEmail()` chỉ có giá trị khi `email_verified == true`. `isCoachOf(clubId)`: `coachEmails` chứa `myEmail()` hoặc CLB cũ `coachUid == uid`.

| Collection | Đọc | Ghi |
|---|---|---|
| `sessions` | Public | Admin; hoặc HLV của `clubId` trên document cũ **và** mới. Không có `clubId`: chỉ admin |
| `groups` | Public | Như `sessions`. Thành viên chỉ được tự xoá uid của mình khỏi `memberIds` |
| `announcements` | Public | Như `sessions` |
| `clubs` | Public | Admin. Người được mời chỉ update `coaches`/`coachEmails` khi còn `coachInvites/{clubId}_{myEmail()}` pending: thêm đúng `myEmail()` và `invite.name`. Document: `coaches[{email,name}]`, `coachEmails[]`; trường cũ `coachEmail`/`coachName`/`coachUid` chỉ đọc |
| `coachInvites` | Admin, hoặc `email == myEmail()` | Create/update/delete: admin. Delete: người được mời (`email == myEmail()`) |
| `users` | Chính mình, admin | Create: chính mình, `role=member_user`, không có clubId/clubName/regionId/regionName. Update: chính mình không đổi role/email/CLB/createdAt; admin mọi trường; HLV chỉ 4 trường CLB khi duyệt vào CLB mình đứng. Delete: chính mình, admin |
| `club-members` | Chính mình (`userId` hoặc `memberEmail==myEmail()`), admin, HLV của `clubId` | Create: đã đăng nhập, `userId==uid`, `status=pending`. Update: admin; HLV của clubId (không đổi clubId/userId); chính mình chỉ `memberName`. Delete: admin, HLV của clubId, chính mình |
| `registrations` | Admin | Create: public. Update/Delete: admin. ⚠️ Legacy |
| `fund_members`, `fund_expenses` | Admin | Admin |

List query phải tự thoả rules (Firestore không lọc hộ). Admin: `club-members` `orderBy joinedAt`; `users`/`club-members` `where clubId`; `coachInvites` `where clubId`. HLV: `club-members` `where clubId == CLB đang chọn` (`membersStream` / `clubMembersStreamProvider`). Thành viên: `where userId == uid`; `findByEmail` chỉ khi email đã xác minh. Người được mời: `coachInvites` `where email == myEmail()`.

**Cloud Functions** (`functions/index.js`):
- `notifyOnSessionChange` — FCM tới topic `schedule_updates` khi session thay đổi
- `notifyOnAnnouncement` — FCM tới topic `group_${id}` hoặc `all` khi có thông báo mới

---

## Design System

### Theme gốc

```dart
// lib/core/theme/app_tokens.dart + lib/core/theme/app_theme.dart
ThemeData(
  useMaterial3: true,
  colorScheme: ColorScheme( // khai báo rõ, không dùng fromSeed
    primary: AppTokens.primary,       // #C8102E
    onPrimary: AppTokens.onPrimary,   // #FFFFFF
    surface: AppTokens.paper,         // #FAF7F2
    onSurface: AppTokens.ink,         // #1C1917
    // ...
  ),
)
```

Màu, chữ, khoảng cách lấy từ `AppTokens`. Font **Be Vietnam Pro** qua `google_fonts`. Không rải hex trong màn hình.

---

### Màu sắc

#### Token KAVIJA

| Token | Hex | Dùng |
|---|---|---|
| `primary` | `#C8102E` | Nút chính, ngày CN, tab đang chọn, điểm nhấn |
| `onPrimary` | `#FFFFFF` | Chữ trên nền đỏ |
| `ink` | `#1C1917` | Chữ chính, hôm nay, đầu menu |
| `ink2` | `#57534E` | Chữ phụ |
| `muted` | `#A8A29E` | Chữ mờ, tab chưa chọn |
| `paper` | `#FAF7F2` | Nền màn, AppBar |
| `card` | `#FFFFFF` | Thẻ, ô nhập, tab bar |
| `line` | `#E7E2DA` | Viền |
| `redSoft` | `#FBE9EC` | Tag, lưu ý |
| `warning` | `#B45309` | Cảnh báo, visa sắp hết |

#### Bảng màu 10 màu (Club / Group)

#### Bảng màu 10 màu (Club / Group)

Dùng nhất quán cho tất cả CLB và nhóm:

```dart
static const _kPresetColors = [
  Color(0xFFE53935),  // Đỏ
  Color(0xFFFF6D00),  // Cam
  Color(0xFFFFD600),  // Vàng
  Color(0xFF43A047),  // Xanh lá
  Color(0xFF00ACC1),  // Teal
  Color(0xFF1E88E5),  // Xanh dương
  Color(0xFF5E35B1),  // Tím
  Color(0xFFD81B60),  // Hồng
  Color(0xFF6D4C41),  // Nâu
  Color(0xFF546E7A),  // Xám xanh
];
```

#### Màu chữ trên nền động (tính theo luminance)

```dart
color.computeLuminance() > 0.4 ? Colors.black : Colors.white
```

#### Màu ngữ nghĩa (Semantic colors)

| Trạng thái | Màu |
|---|---|
| Xóa / Nguy hiểm | `AppTokens.danger` (`#C8102E`) |
| Đã thanh toán | `Colors.green.shade400` / `.shade700` |
| Cảnh báo / Visa sắp hết | `AppTokens.warning` (`#B45309`) |
| Visa hết hạn | `AppTokens.primary` |
| Thông tin | `AppTokens.ink2` |
| Tag "Tất cả" | `AppTokens.primary` trên `AppTokens.redSoft` |
| Tag "Nhóm" | `AppTokens.primary` trên `AppTokens.redSoft` |

#### Màu nền badge / tag (pattern)

```dart
Container(
  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
  decoration: BoxDecoration(
    color: color.withValues(alpha: 0.15),
    borderRadius: BorderRadius.circular(6),
    border: Border.all(color: color.withValues(alpha: 0.5)),
  ),
  child: Text(label, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.bold)),
)
```

#### Màu theo màn hình

| Feature | Element | Màu |
|---|---|---|
| Schedule | Session chip | `clubColor` (dynamic), chữ theo luminance |
| Schedule | Calendar today | nền `AppTokens.ink`, chữ trắng |
| Schedule | Ngày đang chọn | viền `AppTokens.primary` |
| Schedule | Chủ nhật | số `AppTokens.primary` |
| Fund | Paid cell | `Colors.green.shade400` bg |
| Fund | Unpaid row | `Colors.yellow.shade50` bg, text `Colors.orange.shade800` |
| Fund | Header | `colorScheme.primaryContainer` |
| Registration | Avatar | `colorScheme.primaryContainer` bg |
| Drawer | Header | nền `AppTokens.ink`, vòng tròn `AppTokens.primary` góc phải |
| Drawer | Selected item | chữ `AppTokens.primary`, ô icon nền đỏ |
| AppBar | Nền / chữ / vạch | `paper` / `ink` / vạch mực 1px |
| Tab dưới | Mục đang chọn | `AppTokens.primary` |
| Admin | Delete action | `AppTokens.danger` |

---

### Typography

Font: **Be Vietnam Pro** (`GoogleFonts.beVietnamProTextTheme`). Dùng `Theme.of(context).textTheme.*`.

| Cấp | Size / weight | Dùng ở đâu |
|---|---|---|
| Tiêu đề màn | 20 / 800 | AppBar, `.titleLarge` |
| Tiêu đề thẻ | 15–16 / 700 | `.titleSmall` / `.titleMedium` |
| Nội dung | 14–15 / 400–500 | `.bodyMedium` / `.bodyLarge` |
| Phụ | 12–13 | `.bodySmall` / `.labelMedium` |
| `.headlineSmall` | 24 / 800 | Hero đăng nhập |
| `.labelSmall` | 11 / 700 in hoa | Nhóm mục drawer |

**Hardcoded font size** (chỉ dùng ở các component đặc biệt):

| Component | Size | Weight |
|---|---|---|
| Club badge trong session | 11 | bold |
| Calendar event chip | 10.5 | bold |
| Announcement title | 15–16 | bold |
| Badge/tag text | 11 | bold |
| Fund table header | 12 | bold |
| Fund table cell | 12 | regular |
| Club name chip | 13 | bold |
| Số tháng trên lịch | 34 | 800, màu primary |

---

### Spacing

#### Padding chuẩn

| Value | Dùng ở đâu |
|---|---|
| `EdgeInsets.all(12)` | List item, card padding |
| `EdgeInsets.all(16)` | Form screens, drawer indent |
| `EdgeInsets.all(24)` | Login, session detail sheet, group form |
| `EdgeInsets.symmetric(horizontal: 8, vertical: 2)` | Tag/badge |
| `EdgeInsets.symmetric(horizontal: 10, vertical: 4)` | Club name chip |

#### Gap chuẩn (SizedBox)

| Height | Dùng ở đâu |
|---|---|
| `4` | Khoảng tối thiểu |
| `8` | Separator nhỏ, giữa các section |
| `12` | Giữa form fields |
| `16` | Standard gap |
| `20` | Admin action section |
| `24` | Giữa các section lớn |
| `32` | Hero spacing |

| Width | Dùng ở đâu |
|---|---|
| `4` | Icon-to-text |
| `8` | Tag inline |
| `12` | Nút hành động |
| `16` | Khoảng ngang lớn |

#### BorderRadius chuẩn

| Value | Dùng ở đâu |
|---|---|
| `circular(6)` | Badge, tag, club chip nhỏ, ô giờ trên lịch |
| `circular(8)` | Ô icon drawer, filter dropdown, switch tile |
| `circular(12)` | Search bar, ngày hôm nay trên lịch |
| `circular(14)` | Ô nhập, nút chính / phụ |
| `circular(16)`–`18` | Thẻ, lịch tháng |
| `vertical(top: Radius.circular(16))` | Modal bottom sheet |
| `BoxShape.circle` | Color picker dots (36×36px), nút ‹ › tháng |

---

### Components

#### Screen structure chuẩn

```dart
Scaffold(
  appBar: AppBar(title: const Text('Title')),
  drawer: const AppDrawer(),  // nếu cần
  body: asyncData.when(
    loading: () => const Center(child: CircularProgressIndicator()),
    error: (e, _) => Center(child: Text('Lỗi: $e')),
    data: (list) => list.isEmpty
      ? _emptyState()
      : ListView.builder(...),
  ),
  floatingActionButton: (isAdmin || isCoach) ? FloatingActionButton(onPressed: _add, child: const Icon(Icons.add)) : null,
)
```

#### Form screen structure

```dart
Scaffold(
  appBar: AppBar(title: Text(isEditing ? 'Sửa X' : 'Thêm X')),
  body: Form(
    key: _formKey,
    child: ListView(
      padding: const EdgeInsets.all(16),
      children: [/* fields, SizedBox(height:16) separators, submit button */],
    ),
  ),
)
```

#### TextFormField chuẩn

```dart
TextFormField(
  decoration: const InputDecoration(
    labelText: 'Label *',
    border: OutlineInputBorder(),
    prefixIcon: Icon(Icons.icon),
  ),
  textInputAction: TextInputAction.next,
  onFieldSubmitted: (_) => FocusScope.of(context).nextFocus(),
  validator: (v) => (v == null || v.trim().isEmpty) ? 'Bắt buộc' : null,
)
```

Ô nhập: nền trắng, viền 1.5 `AppTokens.line`, focus viền mực, bo 14, cao ~50. Nhãn luôn hiện (`floatingLabelBehavior.always`).

**Tab navigation:** Mỗi `TextFormField` PHẢI có `textInputAction: TextInputAction.next` và `onFieldSubmitted: (_) => FocusScope.of(context).nextFocus()` để Tab/Enter chuyển sang field tiếp theo. Field cuối dùng `TextInputAction.done`.

#### Form row — 2 component trên 1 dòng

Dùng khi 2 field liên quan và đủ ngắn để đặt song song (ví dụ: ngày + giờ, tỉnh + quận, học phí + đơn vị).

```dart
Row(
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
    Expanded(
      child: TextFormField(
        decoration: const InputDecoration(labelText: 'Field A *', border: OutlineInputBorder()),
        textInputAction: TextInputAction.next,
        onFieldSubmitted: (_) => FocusScope.of(context).nextFocus(),
      ),
    ),
    const SizedBox(width: 12),
    Expanded(
      child: TextFormField(  // hoặc DropdownButtonFormField
        decoration: const InputDecoration(labelText: 'Field B *', border: OutlineInputBorder()),
        textInputAction: TextInputAction.next,
        onFieldSubmitted: (_) => FocusScope.of(context).nextFocus(),
      ),
    ),
  ],
)
```

- Khoảng cách giữa 2 field: `SizedBox(width: 12)`
- `crossAxisAlignment: CrossAxisAlignment.start` để error text không đẩy lệch nhau
- `DropdownButtonFormField` trong row không cần `textInputAction` — Tab tự chuyển qua focus traversal

#### FilledButton chuẩn

```dart
// Primary — đỏ, cao 52, bo 14, chữ 16/700 (theme)
FilledButton(
  onPressed: _isLoading ? null : _submit,
  child: _isLoading
    ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
    : const Text('Lưu'),
)

// Phụ
OutlinedButton(
  onPressed: _secondary,
  child: const Text('Huỷ'),
)

// Delete
FilledButton(
  style: FilledButton.styleFrom(backgroundColor: AppTokens.danger),
  child: const Text('Xóa'),
)
```

#### Modal Bottom Sheet chuẩn

```dart
showModalBottomSheet(
  context: context,
  isScrollControlled: true,
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
  ),
  builder: (_) => Padding(
    padding: EdgeInsets.only(
      left: 24, right: 24, top: 16,
      bottom: MediaQuery.of(context).viewInsets.bottom + 24,
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Center(child: Container(
          width: 40, height: 4,
          decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2)),
        )),
        const SizedBox(height: 16),
        // content
      ],
    ),
  ),
)
```

#### Empty state chuẩn

```dart
Center(
  child: Column(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      Icon(Icons.event_busy, size: 64, color: Colors.grey.shade300),
      const SizedBox(height: 16),
      Text('Chưa có dữ liệu', style: theme.textTheme.bodyMedium),
      const SizedBox(height: 8),
      Text('Thử thay đổi bộ lọc', style: TextStyle(color: Colors.grey.shade400)),
    ],
  ),
)
```

#### Color picker (10 màu)

```dart
Wrap(
  spacing: 8, runSpacing: 8,
  children: _kPresetColors.map((color) {
    final isSelected = _selectedColor.toARGB32() == color.toARGB32();
    return GestureDetector(
      onTap: () => setState(() => _selectedColor = color),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: 36, height: 36,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: isSelected ? Border.all(color: Colors.black, width: 3) : null,
          boxShadow: isSelected ? [BoxShadow(color: color.withValues(alpha: 0.6), blurRadius: 6)] : null,
        ),
        child: isSelected
          ? Icon(Icons.check, size: 18, color: color.computeLuminance() > 0.4 ? Colors.black : Colors.white)
          : null,
      ),
    );
  }).toList(),
)
```

#### CircleAvatar chuẩn

```dart
// Club/Group — dùng màu động
CircleAvatar(
  backgroundColor: color,
  child: Text(name[0].toUpperCase(), style: TextStyle(color: textColor, fontWeight: FontWeight.bold)),
)

// Member — dùng colorScheme
CircleAvatar(
  backgroundColor: colorScheme.primaryContainer,
  child: Text(name[0].toUpperCase(), style: TextStyle(color: colorScheme.primary, fontWeight: FontWeight.bold)),
)
```

---

### Icons hay dùng

| Ngữ cảnh | Icon |
|---|---|
| App branding | `Icons.sports_martial_arts` |
| Email | `Icons.email_outlined` |
| Password | `Icons.lock_outline` |
| Tên / Người | `Icons.person_outline` |
| Điện thoại | `Icons.phone_outlined` |
| Địa chỉ | `Icons.home_outlined` |
| Ngày tháng | `Icons.calendar_today` |
| Giờ | `Icons.access_time` |
| Địa điểm | `Icons.location_on` |
| Ghi chú | `Icons.notes` |
| Nhóm | `Icons.groups` / `Icons.group_outlined` |
| Thêm mới (FAB) | `Icons.add` |
| Sửa | `Icons.edit` / `Icons.edit_outlined` |
| Xóa | `Icons.delete` / `Icons.delete_outline` |
| Tìm kiếm | `Icons.search` |
| Xóa search | `Icons.clear` |
| Thông báo | `Icons.notifications` |
| Lịch | `Icons.calendar_month` |
| Đăng xuất | `Icons.logout` |
| Success | `Icons.mark_email_read_outlined` (green, size 52) |
| Cảnh báo | `Icons.warning_amber_outlined` |

---

### Responsive

- Breakpoint rộng: `AppTokens.wideBreakpoint` = 900px
- Dưới 900px: thanh tab dưới (Lịch / Thông báo / Tôi hoặc Đăng nhập); HLV/admin vẫn mở drawer bằng ☰
- Từ 900px: drawer thành cột cố định bên trái, không tab dưới; màn Lịch chia 2 cột
- Form đăng nhập / đăng ký / hồ sơ: `maxWidth: AppTokens.formMaxWidth` (480), căn giữa
- Form screens: `ListView(padding: EdgeInsets.all(16))` + keyboard avoidance via `viewInsets.bottom`
- Time picker row: 2 `Expanded` trong `Row` — chia đều
- Filter row: 2 `Expanded` trong `Row` — chia đều
- Fund table: fixed column widths (`name: 110`, `month: 44`, `total: 72`), horizontal scroll
- Chạm tối thiểu 44×44; tương phản chữ ≥ 4.5:1

---

## Quy ước code

- Riverpod: dùng `ref.watch()` trong widget, không dùng `setState` cho data từ Firestore
- Firestore operations: đặt trong repository, không gọi trực tiếp từ screen
- Locale: Vietnamese (`vi_VN`) — dùng `intl` cho format ngày/tháng (`DateFormat('dd/MM/yyyy')`)
- Error message: hiển thị qua `SnackBar` hoặc validator field, không dùng dialog trừ action confirm

---

## Lệnh hay dùng

```bash
flutter pub get                      # Cài dependencies
flutter run --flavor dev --dart-define-from-file=config/dev.json
flutter run --flavor prod --release --dart-define-from-file=config/prod.json
flutter build appbundle --flavor prod --dart-define-from-file=config/prod.json
flutter build ipa --flavor prod --dart-define-from-file=config/prod.json
flutter build web --release --dart-define-from-file=config/prod.json   # web không có flavor
flutter analyze                      # Lint check
cd functions && npm run serve        # Emulator Cloud Functions
cd functions && npm run deploy       # Deploy Cloud Functions
```

<!-- SPECKIT START -->
For additional context about technologies to be used, project structure,
shell commands, and other important information, read the current plan
<!-- SPECKIT END -->
