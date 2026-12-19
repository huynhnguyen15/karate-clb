import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../shared/widgets/app_page_header.dart';
import '../clubs/club_provider.dart';
import '../guest/guest_user_model.dart';
import 'account_profile_validators.dart';
import 'auth_provider.dart';
import 'profile_repository.dart';

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  return ProfileRepository();
});

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(userProfileProvider);
    final isAdmin = ref.watch(isAdminProvider);
    final isCoach = ref.watch(isCoachProvider);
    final membership = ref.watch(effectiveClubMembershipProvider);
    final user = ref.watch(authStateProvider).valueOrNull;
    final hasPassword = ref.watch(hasPasswordLoginProvider);

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppPageHeader(
              title: 'Thông tin cá nhân',
              closeTooltip: 'Đóng',
              onClose: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go('/');
                }
              },
            ),
            Expanded(
              child: profileAsync.when(
                loading: () =>
                    const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(child: Text('Lỗi: $e')),
                data: (profile) {
                  if (profile == null) {
                    return const Center(child: Text('Chưa có hồ sơ'));
                  }
                  return ListView(
                    padding: const EdgeInsets.only(bottom: 24),
                    children: [
                      _ProfileField(
                        label: 'Họ và tên',
                        value: _displayName(profile, user),
                        actionLabel: 'Đổi',
                        actionSemantics: 'Đổi họ và tên',
                        onAction: () => _editName(context, ref, profile),
                      ),
                      if (!isAdmin)
                        _ClubField(
                          isCoach: isCoach,
                          membership: membership,
                          profile: profile,
                        ),
                      _ProfileField(
                        label: 'Số điện thoại',
                        value: _textOrEmpty(profile['phoneNumber']),
                        actionLabel: 'Đổi',
                        actionSemantics: 'Đổi số điện thoại',
                        onAction: () => _editPhone(context, ref, profile),
                      ),
                      _ProfileField(
                        label: 'Email',
                        value: _textOrEmpty(
                          profile['email'] ?? user?.email,
                        ),
                      ),
                      if (hasPassword)
                        _ProfileField(
                          label: 'Mật khẩu',
                          value: '********',
                          actionLabel: 'Đổi',
                          actionSemantics: 'Đổi mật khẩu',
                          onAction: () => _editPassword(context, ref),
                        ),
                      _ProfileField(
                        label: 'Địa chỉ',
                        value: _textOrEmpty(profile['address']),
                        actionLabel: 'Đổi',
                        actionSemantics: 'Đổi địa chỉ',
                        onAction: () => _editAddress(context, ref, profile),
                      ),
                      if (_showVisa(profile, isCoach: isCoach, isAdmin: isAdmin))
                        _ProfileField(
                          label: 'Loại visa',
                          value: _textOrEmpty(profile['visa']),
                          secondLabel: 'Thời hạn',
                          secondValue: _formatVisaDate(profile['visaExpiredDate']),
                          actionLabel: 'Đổi',
                          actionSemantics: 'Đổi thông tin visa',
                          onAction: () => _editVisa(context, ref, profile),
                        ),
                      if (_showTraining(profile,
                          isCoach: isCoach, isAdmin: isAdmin))
                        _ProfileField(
                          label: 'Mục đích tập',
                          value: _purposeLabel(profile['trainingPurpose']),
                          secondLabel: 'Đã tập',
                          secondValue:
                              _experienceLabel(profile['trainingExperience']),
                          actionLabel: 'Đổi',
                          actionSemantics: 'Đổi mục đích và thời gian tập',
                          onAction: () => _editTraining(context, ref, profile),
                        ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _displayName(Map<String, dynamic> profile, User? user) {
    final fullName = (profile['fullName'] as String?)?.trim();
    if (fullName != null && fullName.isNotEmpty) return fullName;
    final display = user?.displayName?.trim();
    if (display != null && display.isNotEmpty) return display;
    return 'Chưa cập nhật';
  }

  String _textOrEmpty(dynamic value) {
    final text = value?.toString().trim() ?? '';
    return text.isEmpty ? 'Chưa cập nhật' : text;
  }

  DateTime? _visaDate(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }

  String _formatVisaDate(dynamic value) {
    final date = _visaDate(value);
    if (date == null) return 'Chưa cập nhật';
    return DateFormat('dd/MM/yyyy').format(date);
  }

  String _purposeLabel(dynamic value) {
    final raw = value?.toString().trim() ?? '';
    if (raw.isEmpty) return 'Chưa cập nhật';
    return GuestTrainingPurpose.fromString(raw).label;
  }

  String _experienceLabel(dynamic value) {
    final raw = value?.toString().trim() ?? '';
    if (raw.isEmpty) return 'Chưa cập nhật';
    return GuestTrainingExperience.fromString(raw).label;
  }

  bool _hasVisaData(Map<String, dynamic> profile) {
    final visa = (profile['visa'] as String?)?.trim() ?? '';
    return visa.isNotEmpty || _visaDate(profile['visaExpiredDate']) != null;
  }

  bool _hasTrainingData(Map<String, dynamic> profile) {
    final purpose = (profile['trainingPurpose'] as String?)?.trim() ?? '';
    final experience =
        (profile['trainingExperience'] as String?)?.trim() ?? '';
    return purpose.isNotEmpty || experience.isNotEmpty;
  }

  bool _showVisa(Map<String, dynamic> profile,
      {required bool isCoach, required bool isAdmin}) {
    if (isCoach || isAdmin) return _hasVisaData(profile);
    return true;
  }

  bool _showTraining(Map<String, dynamic> profile,
      {required bool isCoach, required bool isAdmin}) {
    if (isCoach || isAdmin) return _hasTrainingData(profile);
    return true;
  }

  Future<void> _editName(
    BuildContext context,
    WidgetRef ref,
    Map<String, dynamic> profile,
  ) async {
    final initial = () {
      final fullName = (profile['fullName'] as String?)?.trim();
      if (fullName != null && fullName.isNotEmpty) return fullName;
      return ref.read(authStateProvider).valueOrNull?.displayName?.trim() ?? '';
    }();
    await _showEditSheet(
      context: context,
      title: 'Đổi họ và tên',
      builder: (sheetContext, formKey, saving, setSaving, error, setError) {
        return _NameEditor(
          formKey: formKey,
          initial: initial,
          saving: saving,
          error: error,
          onClearError: () => setError(null),
          onSave: (name) => _save(
            context: context,
            sheetContext: sheetContext,
            setSaving: setSaving,
            setError: setError,
            action: () {
              final uid = ref.read(currentUidProvider);
              if (uid == null) {
                throw StateError('Phiên đăng nhập đã hết. Hãy đăng nhập lại.');
              }
              return ref.read(profileRepositoryProvider).updateFullName(uid, name);
            },
          ),
        );
      },
    );
  }

  Future<void> _editPhone(
    BuildContext context,
    WidgetRef ref,
    Map<String, dynamic> profile,
  ) async {
    await _showEditSheet(
      context: context,
      title: 'Đổi số điện thoại',
      builder: (sheetContext, formKey, saving, setSaving, error, setError) {
        return _PhoneEditor(
          formKey: formKey,
          initial: (profile['phoneNumber'] as String?) ?? '',
          saving: saving,
          error: error,
          onClearError: () => setError(null),
          onSave: (phone) => _save(
            context: context,
            sheetContext: sheetContext,
            setSaving: setSaving,
            setError: setError,
            action: () => _updateFields(ref, {'phoneNumber': phone}),
          ),
        );
      },
    );
  }

  Future<void> _editAddress(
    BuildContext context,
    WidgetRef ref,
    Map<String, dynamic> profile,
  ) async {
    await _showEditSheet(
      context: context,
      title: 'Đổi địa chỉ',
      builder: (sheetContext, formKey, saving, setSaving, error, setError) {
        return _AddressEditor(
          formKey: formKey,
          initial: (profile['address'] as String?) ?? '',
          saving: saving,
          error: error,
          onClearError: () => setError(null),
          onSave: (address) => _save(
            context: context,
            sheetContext: sheetContext,
            setSaving: setSaving,
            setError: setError,
            action: () => _updateFields(ref, {'address': address}),
          ),
        );
      },
    );
  }

  Future<void> _editVisa(
    BuildContext context,
    WidgetRef ref,
    Map<String, dynamic> profile,
  ) async {
    await _showEditSheet(
      context: context,
      title: 'Đổi thông tin visa',
      builder: (sheetContext, formKey, saving, setSaving, error, setError) {
        return _VisaEditor(
          formKey: formKey,
          initialVisa: profile['visa'] as String?,
          initialDate: _visaDate(profile['visaExpiredDate']),
          saving: saving,
          error: error,
          onClearError: () => setError(null),
          onSave: (visa, date) => _save(
            context: context,
            sheetContext: sheetContext,
            setSaving: setSaving,
            setError: setError,
            action: () => _updateFields(ref, {
              'visa': visa,
              'visaExpiredDate': Timestamp.fromDate(date),
            }),
          ),
        );
      },
    );
  }

  Future<void> _editTraining(
    BuildContext context,
    WidgetRef ref,
    Map<String, dynamic> profile,
  ) async {
    final purposeRaw = profile['trainingPurpose'] as String?;
    final experienceRaw = profile['trainingExperience'] as String?;
    await _showEditSheet(
      context: context,
      title: 'Đổi mục đích tập luyện',
      builder: (sheetContext, formKey, saving, setSaving, error, setError) {
        return _TrainingEditor(
          formKey: formKey,
          initialPurpose: purposeRaw == null || purposeRaw.isEmpty
              ? GuestTrainingPurpose.fitness
              : GuestTrainingPurpose.fromString(purposeRaw),
          initialExperience: experienceRaw == null || experienceRaw.isEmpty
              ? GuestTrainingExperience.lessThan6m
              : GuestTrainingExperience.fromString(experienceRaw),
          saving: saving,
          error: error,
          onClearError: () => setError(null),
          onSave: (purpose, experience) => _save(
            context: context,
            sheetContext: sheetContext,
            setSaving: setSaving,
            setError: setError,
            action: () => _updateFields(ref, {
              'trainingPurpose': purpose.name,
              'trainingExperience': experience.name,
            }),
          ),
        );
      },
    );
  }

  Future<void> _editPassword(BuildContext context, WidgetRef ref) async {
    await _showEditSheet(
      context: context,
      title: 'Đổi mật khẩu',
      builder: (sheetContext, formKey, saving, setSaving, error, setError) {
        return _PasswordEditor(
          formKey: formKey,
          saving: saving,
          error: error,
          onClearError: () => setError(null),
          onSave: (current, next) => _save(
            context: context,
            sheetContext: sheetContext,
            setSaving: setSaving,
            setError: setError,
            errorMapper: _passwordError,
            action: () => ref.read(authRepositoryProvider).changePassword(
                  currentPassword: current,
                  newPassword: next,
                ),
          ),
        );
      },
    );
  }

  String _passwordError(Object error) {
    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'wrong-password':
        case 'invalid-credential':
        case 'invalid-login-credentials':
        case 'user-mismatch':
          return 'Mật khẩu hiện tại không đúng';
        case 'weak-password':
          return 'Mật khẩu quá yếu (tối thiểu 6 ký tự)';
        case 'network-request-failed':
          return 'Mất kết nối mạng. Vui lòng thử lại.';
        case 'too-many-requests':
          return 'Thử quá nhiều lần. Vui lòng đợi rồi thử lại.';
        case 'requires-recent-login':
          return 'Phiên đăng nhập đã hết. Hãy đăng nhập lại.';
        case 'no-current-user':
          return 'Phiên đăng nhập đã hết. Hãy đăng nhập lại.';
      }
    }
    final text = error.toString().toLowerCase();
    if (text.contains('network') || text.contains('socket')) {
      return 'Mất kết nối mạng. Vui lòng thử lại.';
    }
    return 'Không đổi được mật khẩu. Vui lòng thử lại.';
  }

  Future<void> _updateFields(WidgetRef ref, Map<String, dynamic> fields) {
    final uid = ref.read(currentUidProvider);
    if (uid == null) {
      throw StateError('Phiên đăng nhập đã hết. Hãy đăng nhập lại.');
    }
    return ref.read(profileRepositoryProvider).updateFields(uid, fields);
  }

  Future<void> _save({
    required BuildContext context,
    required BuildContext sheetContext,
    required void Function(bool) setSaving,
    required void Function(String?) setError,
    required Future<void> Function() action,
    String Function(Object error)? errorMapper,
  }) async {
    setError(null);
    setSaving(true);
    try {
      await action();
      if (sheetContext.mounted) Navigator.of(sheetContext).pop();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Đã lưu')),
        );
      }
    } catch (e) {
      setSaving(false);
      final message = e is TimeoutException
          ? 'Mạng chậm hoặc mất kết nối. Thay đổi có thể được lưu khi có mạng lại.'
          : (errorMapper?.call(e) ?? 'Không lưu được. Vui lòng thử lại.');
      setError(message);
    }
  }

  Future<void> _showEditSheet({
    required BuildContext context,
    required String title,
    required Widget Function(
      BuildContext sheetContext,
      GlobalKey<FormState> formKey,
      bool saving,
      void Function(bool) setSaving,
      String? error,
      void Function(String?) setError,
    ) builder,
  }) {
    final locked = ValueNotifier(false);
    final navigator = Navigator.of(context);
    final localizations = MaterialLocalizations.of(context);
    return navigator
        .push<void>(
          _ProfileEditSheetRoute(
            builder: (sheetContext) {
              return _EditSheetScaffold(
                title: title,
                locked: locked,
                builder: builder,
              );
            },
            locked: locked,
            capturedThemes: InheritedTheme.capture(
              from: context,
              to: navigator.context,
            ),
            isScrollControlled: true,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
            ),
            barrierLabel: localizations.scrimLabel,
            barrierOnTapHint: localizations.scrimOnTapHint(
              localizations.bottomSheetLabel,
            ),
            modalBarrierColor:
                Theme.of(context).bottomSheetTheme.modalBarrierColor,
          ),
        )
        .whenComplete(locked.dispose);
  }
}

class _ProfileEditSheetRoute<T> extends ModalBottomSheetRoute<T> {
  _ProfileEditSheetRoute({
    required super.builder,
    required this.locked,
    super.capturedThemes,
    super.isScrollControlled,
    super.shape,
    super.barrierLabel,
    super.barrierOnTapHint,
    super.modalBarrierColor,
  });

  final ValueNotifier<bool> locked;

  @override
  bool get barrierDismissible => !locked.value;
}

class _ClubField extends StatelessWidget {
  final bool isCoach;
  final MyClubMembership membership;
  final Map<String, dynamic> profile;

  const _ClubField({
    required this.isCoach,
    required this.membership,
    required this.profile,
  });

  @override
  Widget build(BuildContext context) {
    if (isCoach) {
      final name = (profile['clubName'] as String?)?.trim();
      return _ProfileField(
        label: 'Câu lạc bộ',
        value: (name == null || name.isEmpty) ? 'Chưa cập nhật' : name,
      );
    }
    if (membership.isPending) {
      return _ProfileField(
        label: 'Câu lạc bộ',
        chip: 'Chờ duyệt: ${membership.clubName ?? 'CLB'}',
      );
    }
    if (membership.isActive) {
      final name = (membership.clubName ?? profile['clubName'] as String?)
          ?.trim();
      return _ProfileField(
        label: 'Câu lạc bộ',
        value: (name == null || name.isEmpty) ? 'Chưa cập nhật' : name,
      );
    }
    return _ProfileField(
      label: 'Câu lạc bộ',
      chip: 'Chưa vào CLB',
      actionLabel: 'Đăng ký',
      actionSemantics: 'Đăng ký vào câu lạc bộ',
      onAction: () => context.push('/club/join'),
    );
  }
}

class _ProfileField extends StatelessWidget {
  final String label;
  final String? value;
  final String? secondLabel;
  final String? secondValue;
  final String? chip;
  final String? actionLabel;
  final String? actionSemantics;
  final VoidCallback? onAction;

  const _ProfileField({
    required this.label,
    this.value,
    this.secondLabel,
    this.secondValue,
    this.chip,
    this.actionLabel,
    this.actionSemantics,
    this.onAction,
  });

  static const _buttonWidth = 88.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 9, 16, 9),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          children: [
            Expanded(
              child: Row(
                children: [
                  Expanded(
                    child: _ValueBlock(
                      label: label,
                      value: value,
                      chip: chip,
                    ),
                  ),
                  if (secondLabel != null) ...[
                    const SizedBox(width: 16),
                    Expanded(
                      child: _ValueBlock(
                        label: secondLabel!,
                        value: secondValue,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 12),
            SizedBox(
              width: _buttonWidth,
              height: 48,
              child: onAction == null
                  ? const SizedBox.shrink()
                  : Semantics(
                      button: true,
                      label: actionSemantics ?? actionLabel,
                      excludeSemantics: true,
                      onTap: onAction,
                      child: OutlinedButton(
                        onPressed: onAction,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: colorScheme.primary,
                          side: BorderSide(color: colorScheme.primary),
                          shape: const StadiumBorder(),
                          padding: EdgeInsets.zero,
                          minimumSize: const Size(_buttonWidth, 48),
                        ),
                        child: Text(actionLabel ?? 'Đổi'),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ValueBlock extends StatelessWidget {
  final String label;
  final String? value;
  final String? chip;

  const _ValueBlock({required this.label, this.value, this.chip});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 4),
        if (chip != null)
          AppStatusChip(label: chip!)
        else
          Text(
            value ?? 'Chưa cập nhật',
            style: theme.textTheme.bodyLarge?.copyWith(
              fontWeight: FontWeight.w600,
              color: colorScheme.onSurface,
            ),
          ),
      ],
    );
  }
}

class _EditSheetScaffold extends StatefulWidget {
  final String title;
  final ValueNotifier<bool> locked;
  final Widget Function(
    BuildContext sheetContext,
    GlobalKey<FormState> formKey,
    bool saving,
    void Function(bool) setSaving,
    String? error,
    void Function(String?) setError,
  ) builder;

  const _EditSheetScaffold({
    required this.title,
    required this.locked,
    required this.builder,
  });

  @override
  State<_EditSheetScaffold> createState() => _EditSheetScaffoldState();
}

class _EditSheetScaffoldState extends State<_EditSheetScaffold> {
  final _formKey = GlobalKey<FormState>();
  bool _saving = false;
  String? _error;

  void _setSaving(bool value) {
    if (!mounted) return;
    setState(() => _saving = value);
    widget.locked.value = value;
    ModalRoute.of(context)?.changedInternalState();
  }

  void _setError(String? value) {
    if (!mounted) return;
    setState(() => _error = value);
  }

  @override
  Widget build(BuildContext context) {
    final sheet = Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              widget.title,
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            widget.builder(
              context,
              _formKey,
              _saving,
              _setSaving,
              _error,
              _setError,
            ),
          ],
        ),
      ),
    );

    return PopScope(
      canPop: !_saving,
      child: _saving ? _BlockSheetDrag(child: sheet) : sheet,
    );
  }
}

class _BlockSheetDrag extends StatelessWidget {
  final Widget child;
  const _BlockSheetDrag({required this.child});

  @override
  Widget build(BuildContext context) {
    return RawGestureDetector(
      behavior: HitTestBehavior.opaque,
      gestures: <Type, GestureRecognizerFactory>{
        VerticalDragGestureRecognizer:
            GestureRecognizerFactoryWithHandlers<VerticalDragGestureRecognizer>(
          VerticalDragGestureRecognizer.new,
          (instance) {
            instance
              ..onStart = (_) {}
              ..onUpdate = (_) {}
              ..onEnd = (_) {};
          },
        ),
      },
      child: child,
    );
  }
}

class _SheetSaveError extends StatelessWidget {
  final String? message;
  const _SheetSaveError({required this.message});

  @override
  Widget build(BuildContext context) {
    if (message == null || message!.isEmpty) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        message!,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.error,
            ),
      ),
    );
  }
}

class _SheetActions extends StatelessWidget {
  final bool saving;
  final VoidCallback onSave;

  const _SheetActions({required this.saving, required this.onSave});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: saving ? null : () => Navigator.of(context).pop(),
            child: const Text('Huỷ'),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: FilledButton(
            onPressed: saving ? null : onSave,
            child: saving
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Lưu'),
          ),
        ),
      ],
    );
  }
}

class _NameEditor extends StatefulWidget {
  final GlobalKey<FormState> formKey;
  final String initial;
  final bool saving;
  final String? error;
  final VoidCallback onClearError;
  final ValueChanged<String> onSave;

  const _NameEditor({
    required this.formKey,
    required this.initial,
    required this.saving,
    required this.error,
    required this.onClearError,
    required this.onSave,
  });

  @override
  State<_NameEditor> createState() => _NameEditorState();
}

class _NameEditorState extends State<_NameEditor> {
  late final TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.initial);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: widget.formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextFormField(
            controller: _ctrl,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.done,
            decoration: const InputDecoration(
              labelText: 'Họ và tên *',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.person_outline),
            ),
            validator: validateAccountFullName,
          ),
          const SizedBox(height: 16),
          _SheetSaveError(message: widget.error),
          _SheetActions(
            saving: widget.saving,
            onSave: () {
              widget.onClearError();
              if (!widget.formKey.currentState!.validate()) return;
              widget.onSave(_ctrl.text.trim());
            },
          ),
        ],
      ),
    );
  }
}

class _PhoneEditor extends StatefulWidget {
  final GlobalKey<FormState> formKey;
  final String initial;
  final bool saving;
  final String? error;
  final VoidCallback onClearError;
  final ValueChanged<String> onSave;

  const _PhoneEditor({
    required this.formKey,
    required this.initial,
    required this.saving,
    required this.error,
    required this.onClearError,
    required this.onSave,
  });

  @override
  State<_PhoneEditor> createState() => _PhoneEditorState();
}

class _PhoneEditorState extends State<_PhoneEditor> {
  late final TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.initial);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: widget.formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            controller: _ctrl,
            keyboardType: TextInputType.phone,
            maxLength: 11,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            textInputAction: TextInputAction.done,
            decoration: const InputDecoration(
              labelText: 'Số điện thoại',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.phone_outlined),
              hintText: '09012345678',
              helperText: 'Số điện thoại Nhật 11 chữ số',
              counterText: '',
            ),
            validator: validateAccountPhone,
          ),
          const SizedBox(height: 16),
          _SheetSaveError(message: widget.error),
          _SheetActions(
            saving: widget.saving,
            onSave: () {
              widget.onClearError();
              if (!widget.formKey.currentState!.validate()) return;
              widget.onSave(_ctrl.text.trim());
            },
          ),
        ],
      ),
    );
  }
}

class _AddressEditor extends StatefulWidget {
  final GlobalKey<FormState> formKey;
  final String initial;
  final bool saving;
  final String? error;
  final VoidCallback onClearError;
  final ValueChanged<String> onSave;

  const _AddressEditor({
    required this.formKey,
    required this.initial,
    required this.saving,
    required this.error,
    required this.onClearError,
    required this.onSave,
  });

  @override
  State<_AddressEditor> createState() => _AddressEditorState();
}

class _AddressEditorState extends State<_AddressEditor> {
  late final TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.initial);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: widget.formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextFormField(
            controller: _ctrl,
            maxLines: 2,
            textInputAction: TextInputAction.done,
            decoration: const InputDecoration(
              labelText: 'Địa chỉ *',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.home_outlined),
            ),
            validator: validateAccountAddress,
          ),
          const SizedBox(height: 16),
          _SheetSaveError(message: widget.error),
          _SheetActions(
            saving: widget.saving,
            onSave: () {
              widget.onClearError();
              if (!widget.formKey.currentState!.validate()) return;
              widget.onSave(_ctrl.text.trim());
            },
          ),
        ],
      ),
    );
  }
}

class _VisaEditor extends StatefulWidget {
  final GlobalKey<FormState> formKey;
  final String? initialVisa;
  final DateTime? initialDate;
  final bool saving;
  final String? error;
  final VoidCallback onClearError;
  final void Function(String visa, DateTime date) onSave;

  const _VisaEditor({
    required this.formKey,
    required this.initialVisa,
    required this.initialDate,
    required this.saving,
    required this.error,
    required this.onClearError,
    required this.onSave,
  });

  @override
  State<_VisaEditor> createState() => _VisaEditorState();
}

class _VisaEditorState extends State<_VisaEditor> {
  late String? _visa;
  DateTime? _date;
  String? _dateError;

  @override
  void initState() {
    super.initState();
    final raw = widget.initialVisa?.trim();
    _visa = (raw == null || raw.isEmpty) ? null : raw;
    _date = widget.initialDate;
  }

  Future<void> _pickDate() async {
    final picked = await pickAccountVisaDate(
      context,
      current: _date,
      allowPast: true,
    );
    if (picked != null) {
      setState(() {
        _date = picked;
        _dateError = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: widget.formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DropdownButtonFormField<String>(
            initialValue: _visa,
            decoration: const InputDecoration(
              labelText: 'Loại visa *',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.credit_card_outlined),
            ),
            items: accountVisaDropdownItems(_visa),
            onChanged: widget.saving
                ? null
                : (v) => setState(() => _visa = v),
            validator: validateAccountVisa,
          ),
          const SizedBox(height: 16),
          InkWell(
            onTap: widget.saving ? null : _pickDate,
            borderRadius: BorderRadius.circular(4),
            child: InputDecorator(
              decoration: InputDecoration(
                labelText: 'Thời hạn đến *',
                border: const OutlineInputBorder(),
                prefixIcon: const Icon(Icons.event_available_outlined),
                errorText: _dateError,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _date == null
                          ? 'Chọn ngày hết hạn'
                          : DateFormat('dd/MM/yyyy').format(_date!),
                    ),
                  ),
                  const Icon(Icons.calendar_today_outlined, size: 18),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          _SheetSaveError(message: widget.error),
          _SheetActions(
            saving: widget.saving,
            onSave: () {
              widget.onClearError();
              final valid = widget.formKey.currentState!.validate();
              if (_date == null) {
                setState(() => _dateError = 'Vui lòng chọn thời hạn visa');
              }
              if (!valid || _date == null || _visa == null) return;
              widget.onSave(_visa!, _date!);
            },
          ),
        ],
      ),
    );
  }
}

class _TrainingEditor extends StatefulWidget {
  final GlobalKey<FormState> formKey;
  final GuestTrainingPurpose initialPurpose;
  final GuestTrainingExperience initialExperience;
  final bool saving;
  final String? error;
  final VoidCallback onClearError;
  final void Function(
    GuestTrainingPurpose purpose,
    GuestTrainingExperience experience,
  ) onSave;

  const _TrainingEditor({
    required this.formKey,
    required this.initialPurpose,
    required this.initialExperience,
    required this.saving,
    required this.error,
    required this.onClearError,
    required this.onSave,
  });

  @override
  State<_TrainingEditor> createState() => _TrainingEditorState();
}

class _TrainingEditorState extends State<_TrainingEditor> {
  late GuestTrainingPurpose _purpose;
  late GuestTrainingExperience _experience;

  @override
  void initState() {
    super.initState();
    _purpose = widget.initialPurpose;
    _experience = widget.initialExperience;
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: widget.formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DropdownButtonFormField<GuestTrainingPurpose>(
            initialValue: _purpose,
            decoration: const InputDecoration(
              labelText: 'Mục đích tập luyện *',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.flag_outlined),
            ),
            items: accountPurposeDropdownItems(),
            onChanged: widget.saving
                ? null
                : (v) {
                    if (v != null) setState(() => _purpose = v);
                  },
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<GuestTrainingExperience>(
            initialValue: _experience,
            decoration: const InputDecoration(
              labelText: 'Thời gian đã tập luyện *',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.timer_outlined),
            ),
            items: accountExperienceDropdownItems(),
            onChanged: widget.saving
                ? null
                : (v) {
                    if (v != null) setState(() => _experience = v);
                  },
          ),
          const SizedBox(height: 16),
          _SheetSaveError(message: widget.error),
          _SheetActions(
            saving: widget.saving,
            onSave: () {
              widget.onClearError();
              widget.onSave(_purpose, _experience);
            },
          ),
        ],
      ),
    );
  }
}

class _PasswordEditor extends StatefulWidget {
  final GlobalKey<FormState> formKey;
  final bool saving;
  final String? error;
  final VoidCallback onClearError;
  final void Function(String current, String next) onSave;

  const _PasswordEditor({
    required this.formKey,
    required this.saving,
    required this.error,
    required this.onClearError,
    required this.onSave,
  });

  @override
  State<_PasswordEditor> createState() => _PasswordEditorState();
}

class _PasswordEditorState extends State<_PasswordEditor> {
  final _currentCtrl = TextEditingController();
  final _nextCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _obscureCurrent = true;
  bool _obscureNext = true;
  bool _obscureConfirm = true;

  @override
  void dispose() {
    _currentCtrl.dispose();
    _nextCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: widget.formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextFormField(
            controller: _currentCtrl,
            obscureText: _obscureCurrent,
            textInputAction: TextInputAction.next,
            onFieldSubmitted: (_) => FocusScope.of(context).nextFocus(),
            decoration: InputDecoration(
              labelText: 'Mật khẩu hiện tại *',
              border: const OutlineInputBorder(),
              prefixIcon: const Icon(Icons.lock_outline),
              suffixIcon: IconButton(
                icon: Icon(_obscureCurrent
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined),
                onPressed: () =>
                    setState(() => _obscureCurrent = !_obscureCurrent),
              ),
            ),
            validator: (v) => (v == null || v.isEmpty)
                ? 'Vui lòng nhập mật khẩu hiện tại'
                : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _nextCtrl,
            obscureText: _obscureNext,
            textInputAction: TextInputAction.next,
            onFieldSubmitted: (_) => FocusScope.of(context).nextFocus(),
            decoration: InputDecoration(
              labelText: 'Mật khẩu mới *',
              border: const OutlineInputBorder(),
              prefixIcon: const Icon(Icons.lock_outline),
              suffixIcon: IconButton(
                icon: Icon(_obscureNext
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined),
                onPressed: () => setState(() => _obscureNext = !_obscureNext),
              ),
            ),
            validator: validateAccountPassword,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _confirmCtrl,
            obscureText: _obscureConfirm,
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(
              labelText: 'Nhập lại mật khẩu mới *',
              border: const OutlineInputBorder(),
              prefixIcon: const Icon(Icons.lock_outline),
              suffixIcon: IconButton(
                icon: Icon(_obscureConfirm
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined),
                onPressed: () =>
                    setState(() => _obscureConfirm = !_obscureConfirm),
              ),
            ),
            validator: (v) =>
                validateAccountPasswordConfirm(v, _nextCtrl.text),
          ),
          const SizedBox(height: 16),
          _SheetSaveError(message: widget.error),
          _SheetActions(
            saving: widget.saving,
            onSave: () {
              widget.onClearError();
              if (!widget.formKey.currentState!.validate()) return;
              widget.onSave(_currentCtrl.text, _nextCtrl.text);
            },
          ),
        ],
      ),
    );
  }
}
