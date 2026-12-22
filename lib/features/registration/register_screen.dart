import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../shared/widgets/club_logo.dart';
import '../auth/account_profile_validators.dart';
import 'registration_model.dart';
import 'registration_provider.dart';

// Regex SĐT Việt Nam: 10 số, đầu 03x/05x/07x/08x/09x
final _vnPhoneRegex = RegExp(r'^(0[35789]\d{8})$');
final _emailRegex = RegExp(r'^[\w.+-]+@[\w-]+\.[a-zA-Z]{2,}$');

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();

  DateTime? _visaExpiry;
  TrainingPurpose? _purpose;
  TrainingDuration? _duration;
  bool _isLoading = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickVisaExpiry() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(now.year + 1),
      firstDate: now,
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _visaExpiry = picked);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_visaExpiry == null) {
      _showError('Vui lòng chọn thời hạn visa');
      return;
    }

    setState(() => _isLoading = true);
    try {
      await ref.read(registrationRepositoryProvider).addRegistration(
            RegistrationModel(
              id: '',
              fullName: _nameCtrl.text.trim(),
              email: _emailCtrl.text.trim(),
              phone: _phoneCtrl.text.trim(),
              address: _addressCtrl.text.trim(),
              visaExpiry: _visaExpiry!,
              trainingPurpose: _purpose,
              trainingDuration: _duration,
              createdAt: DateTime.now(),
            ),
          );
      if (mounted) _showSuccessDialog();
    } catch (e) {
      if (mounted) _showError('Lỗi: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.mark_email_read_outlined,
            color: Colors.green, size: 52),
        title: const Text('Đăng ký thành công!'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Thông tin của bạn đã được ghi nhận.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            // AC5: hiển thị thông báo xác nhận email
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.blue.shade200),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline,
                      color: Colors.blue.shade700, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Email xác nhận đã được gửi đến ${_emailCtrl.text.trim()}. Vui lòng kiểm tra hộp thư.',
                      style: TextStyle(
                          fontSize: 12, color: Colors.blue.shade800),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              context.pop();
            },
            child: const Text('Về trang chủ'),
          ),
        ],
      ),
    );
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Đăng ký thành viên')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Hero banner
            Container(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Column(
                children: [
                  const ClubLogo(height: 96, patchSize: 56, beltWidth: 96),
                  const SizedBox(height: 12),
                  Text('CLB Karate',
                      style: theme.textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.bold)),
                  Text('Điền thông tin để đăng ký tham gia',
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(color: Colors.grey.shade600)),
                ],
              ),
            ),

            _SectionHeader('Thông tin cá nhân'),
            const SizedBox(height: 12),

            // 1. Họ tên
            TextFormField(
              controller: _nameCtrl,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Họ và tên *',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.person_outline),
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Vui lòng nhập họ tên'
                  : null,
            ),
            const SizedBox(height: 16),

            // 2. Email (AC2: validate định dạng)
            TextFormField(
              controller: _emailCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Email *',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.email_outlined),
                hintText: 'example@email.com',
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) {
                  return 'Vui lòng nhập email';
                }
                if (!_emailRegex.hasMatch(v.trim())) {
                  return 'Email không đúng định dạng';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // 3. SĐT (AC3: số VN hợp lệ)
            TextFormField(
              controller: _phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Số điện thoại',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.phone_outlined),
                hintText: '09x xxxx xxxx',
                helperText: 'Số điện thoại Việt Nam 10 chữ số',
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) {
                  return null;
                }
                final digits = v.trim().replaceAll(RegExp(r'\s'), '');
                if (!_vnPhoneRegex.hasMatch(digits)) {
                  return 'SĐT không hợp lệ (VD: 0912345678)';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // 4. Địa chỉ
            TextFormField(
              controller: _addressCtrl,
              decoration: const InputDecoration(
                labelText: 'Địa chỉ *',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.home_outlined),
                helperText: kAccountAddressPrivacyHelper,
                helperMaxLines: 2,
              ),
              maxLines: 2,
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Vui lòng nhập địa chỉ'
                  : null,
            ),
            const SizedBox(height: 24),

            _SectionHeader('Thông tin Visa'),
            const SizedBox(height: 12),

            // 5. Thời hạn visa
            InkWell(
              onTap: _pickVisaExpiry,
              borderRadius: BorderRadius.circular(4),
              child: InputDecorator(
                decoration: InputDecoration(
                  labelText: 'Thời hạn visa (đến ngày) *',
                  border: const OutlineInputBorder(),
                  prefixIcon: const Icon(Icons.event_available_outlined),
                  errorText: null,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _visaExpiry == null
                            ? 'Chọn ngày hết hạn'
                            : DateFormat('dd/MM/yyyy').format(_visaExpiry!),
                        style: TextStyle(
                          color: _visaExpiry == null
                              ? Colors.grey.shade500
                              : _visaExpiry!.isBefore(DateTime.now()
                                      .add(const Duration(days: 30)))
                                  ? Colors.orange.shade700
                                  : null,
                        ),
                      ),
                    ),
                    if (_visaExpiry != null &&
                        _visaExpiry!.isBefore(
                            DateTime.now().add(const Duration(days: 30))))
                      Icon(Icons.warning_amber_outlined,
                          color: Colors.orange.shade700, size: 18),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            _SectionHeader('Kinh nghiệm tập luyện'),
            const SizedBox(height: 12),

            // 6. Mục đích tập luyện (select box – AC4)
            DropdownButtonFormField<TrainingPurpose?>(
              initialValue: _purpose,
              decoration: const InputDecoration(
                labelText: 'Mục đích tập luyện',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.flag_outlined),
              ),
              items: [
                const DropdownMenuItem<TrainingPurpose?>(
                  value: null,
                  child: Text('Chưa chọn'),
                ),
                ...TrainingPurpose.values.map(
                  (p) => DropdownMenuItem<TrainingPurpose?>(
                    value: p,
                    child: Text(p.label),
                  ),
                ),
              ],
              onChanged: (v) => setState(() => _purpose = v),
            ),
            const SizedBox(height: 16),

            // 7. Thời gian đã tập luyện (select)
            DropdownButtonFormField<TrainingDuration?>(
              initialValue: _duration,
              decoration: const InputDecoration(
                labelText: 'Thời gian đã tập luyện',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.timer_outlined),
              ),
              items: [
                const DropdownMenuItem<TrainingDuration?>(
                  value: null,
                  child: Text('Chưa chọn'),
                ),
                ...TrainingDuration.values.map(
                  (d) => DropdownMenuItem<TrainingDuration?>(
                    value: d,
                    child: Text(d.label),
                  ),
                ),
              ],
              onChanged: (v) => setState(() => _duration = v),
            ),
            const SizedBox(height: 32),

            FilledButton.icon(
              onPressed: _isLoading ? null : _submit,
              icon: _isLoading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.how_to_reg),
              label: const Text('Gửi đăng ký'),
              style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14)),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader(this.title);

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(title,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: Theme.of(context).colorScheme.primary,
                  fontWeight: FontWeight.bold,
                )),
        const SizedBox(width: 8),
        const Expanded(child: Divider()),
      ],
    );
  }
}
