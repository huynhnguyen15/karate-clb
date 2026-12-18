import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../guest/guest_user_model.dart';

final accountEmailRegex = RegExp(r'^[\w.+-]+@([\w-]+\.)+[a-zA-Z]{2,}$');
final accountJpPhoneRegex = RegExp(r'^\d{11}$');

class AccountSectionLabel extends StatelessWidget {
  final String title;
  const AccountSectionLabel(this.title, {super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(width: 8),
        const Expanded(child: Divider()),
      ],
    );
  }
}

/// Field hồ sơ dùng chung cho /signup và /onboarding.
class AccountProfileFormFields extends StatelessWidget {
  final TextEditingController nameCtrl;
  final TextEditingController emailCtrl;
  final TextEditingController phoneCtrl;
  final TextEditingController addressCtrl;
  final TextEditingController? passwordCtrl;
  final TextEditingController? confirmPasswordCtrl;
  final bool emailReadOnly;
  final bool includePassword;
  final bool obscurePassword;
  final bool obscureConfirm;
  final VoidCallback? onToggleObscurePassword;
  final VoidCallback? onToggleObscureConfirm;
  final String? selectedVisa;
  final DateTime? visaExpiredDate;
  final GuestTrainingPurpose purpose;
  final GuestTrainingExperience experience;
  final ValueChanged<String?> onVisaChanged;
  final VoidCallback onPickVisaDate;
  final ValueChanged<GuestTrainingPurpose> onPurposeChanged;
  final ValueChanged<GuestTrainingExperience> onExperienceChanged;

  const AccountProfileFormFields({
    super.key,
    required this.nameCtrl,
    required this.emailCtrl,
    required this.phoneCtrl,
    required this.addressCtrl,
    this.passwordCtrl,
    this.confirmPasswordCtrl,
    this.emailReadOnly = false,
    this.includePassword = false,
    this.obscurePassword = true,
    this.obscureConfirm = true,
    this.onToggleObscurePassword,
    this.onToggleObscureConfirm,
    required this.selectedVisa,
    required this.visaExpiredDate,
    required this.purpose,
    required this.experience,
    required this.onVisaChanged,
    required this.onPickVisaDate,
    required this.onPurposeChanged,
    required this.onExperienceChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const AccountSectionLabel('Thông tin cá nhân'),
        const SizedBox(height: 12),
        TextFormField(
          controller: nameCtrl,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
          onFieldSubmitted: (_) => FocusScope.of(context).nextFocus(),
          decoration: const InputDecoration(
            labelText: 'Họ và tên *',
            border: OutlineInputBorder(),
            prefixIcon: Icon(Icons.person_outline),
          ),
          validator: (v) =>
              (v == null || v.trim().isEmpty) ? 'Vui lòng nhập họ tên' : null,
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: emailCtrl,
          readOnly: emailReadOnly,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          onFieldSubmitted: (_) => FocusScope.of(context).nextFocus(),
          decoration: InputDecoration(
            labelText: 'Email *',
            border: const OutlineInputBorder(),
            prefixIcon: const Icon(Icons.email_outlined),
            hintText: emailReadOnly ? null : 'example@email.com',
          ),
          validator: (v) {
            if (v == null || v.trim().isEmpty) {
              return 'Vui lòng nhập email';
            }
            if (!accountEmailRegex.hasMatch(v.trim())) {
              return 'Email không đúng định dạng';
            }
            return null;
          },
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: phoneCtrl,
          keyboardType: TextInputType.phone,
          maxLength: 11,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          textInputAction: TextInputAction.next,
          onFieldSubmitted: (_) => FocusScope.of(context).nextFocus(),
          decoration: const InputDecoration(
            labelText: 'Số điện thoại *',
            border: OutlineInputBorder(),
            prefixIcon: Icon(Icons.phone_outlined),
            hintText: '09012345678',
            helperText: 'Số điện thoại Nhật 11 chữ số',
            counterText: '',
          ),
          validator: (v) {
            if (v == null || v.trim().isEmpty) {
              return 'Vui lòng nhập số điện thoại';
            }
            if (!accountJpPhoneRegex.hasMatch(v.trim())) {
              return 'SĐT không hợp lệ — cần đúng 11 chữ số (VD: 09012345678)';
            }
            return null;
          },
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: addressCtrl,
          maxLines: 2,
          textInputAction: TextInputAction.next,
          onFieldSubmitted: (_) => FocusScope.of(context).nextFocus(),
          decoration: const InputDecoration(
            labelText: 'Địa chỉ *',
            border: OutlineInputBorder(),
            prefixIcon: Icon(Icons.home_outlined),
          ),
          validator: (v) =>
              (v == null || v.trim().isEmpty) ? 'Vui lòng nhập địa chỉ' : null,
        ),
        const SizedBox(height: 24),
        const AccountSectionLabel('Thông tin Visa'),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          initialValue: selectedVisa,
          decoration: const InputDecoration(
            labelText: 'Loại visa *',
            border: OutlineInputBorder(),
            prefixIcon: Icon(Icons.credit_card_outlined),
          ),
          items: const [
            DropdownMenuItem(value: 'Du học sinh', child: Text('Du học sinh')),
            DropdownMenuItem(value: 'Kĩ sư', child: Text('Kĩ sư')),
            DropdownMenuItem(
                value: 'Thực tập sinh', child: Text('Thực tập sinh')),
            DropdownMenuItem(value: 'Gino', child: Text('Gino')),
            DropdownMenuItem(value: 'Vĩnh trú', child: Text('Vĩnh trú')),
          ],
          onChanged: onVisaChanged,
          validator: (v) => v == null ? 'Vui lòng chọn loại visa' : null,
        ),
        const SizedBox(height: 16),
        InkWell(
          onTap: onPickVisaDate,
          borderRadius: BorderRadius.circular(4),
          child: InputDecorator(
            decoration: const InputDecoration(
              labelText: 'Thời hạn đến *',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.event_available_outlined),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    visaExpiredDate == null
                        ? 'Chọn ngày hết hạn'
                        : DateFormat('dd/MM/yyyy').format(visaExpiredDate!),
                    style: TextStyle(
                      color:
                          visaExpiredDate == null ? Colors.grey.shade500 : null,
                    ),
                  ),
                ),
                const Icon(Icons.calendar_today_outlined, size: 18),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        const AccountSectionLabel('Kinh nghiệm tập luyện'),
        const SizedBox(height: 12),
        DropdownButtonFormField<GuestTrainingPurpose>(
          initialValue: purpose,
          decoration: const InputDecoration(
            labelText: 'Mục đích tập luyện *',
            border: OutlineInputBorder(),
            prefixIcon: Icon(Icons.flag_outlined),
          ),
          items: GuestTrainingPurpose.values
              .map((p) => DropdownMenuItem(
                    value: p,
                    child: Text(p.label),
                  ))
              .toList(),
          onChanged: (v) {
            if (v != null) onPurposeChanged(v);
          },
        ),
        const SizedBox(height: 16),
        DropdownButtonFormField<GuestTrainingExperience>(
          initialValue: experience,
          decoration: const InputDecoration(
            labelText: 'Thời gian đã tập luyện *',
            border: OutlineInputBorder(),
            prefixIcon: Icon(Icons.timer_outlined),
          ),
          items: GuestTrainingExperience.values
              .map((e) => DropdownMenuItem(
                    value: e,
                    child: Text(e.label),
                  ))
              .toList(),
          onChanged: (v) {
            if (v != null) onExperienceChanged(v);
          },
        ),
        if (includePassword) ...[
          const SizedBox(height: 24),
          const AccountSectionLabel('Tạo mật khẩu'),
          const SizedBox(height: 12),
          TextFormField(
            controller: passwordCtrl,
            obscureText: obscurePassword,
            textInputAction: TextInputAction.next,
            onFieldSubmitted: (_) => FocusScope.of(context).nextFocus(),
            decoration: InputDecoration(
              labelText: 'Mật khẩu *',
              border: const OutlineInputBorder(),
              prefixIcon: const Icon(Icons.lock_outline),
              suffixIcon: IconButton(
                icon: Icon(obscurePassword
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined),
                onPressed: onToggleObscurePassword,
              ),
            ),
            validator: (v) => (v == null || v.length < 6)
                ? 'Mật khẩu tối thiểu 6 ký tự'
                : null,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: confirmPasswordCtrl,
            obscureText: obscureConfirm,
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(
              labelText: 'Xác nhận mật khẩu *',
              border: const OutlineInputBorder(),
              prefixIcon: const Icon(Icons.lock_outline),
              suffixIcon: IconButton(
                icon: Icon(obscureConfirm
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined),
                onPressed: onToggleObscureConfirm,
              ),
            ),
            validator: (v) => v != passwordCtrl?.text
                ? 'Mật khẩu xác nhận không khớp'
                : null,
          ),
        ],
      ],
    );
  }
}
