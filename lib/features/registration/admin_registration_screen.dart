import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'registration_model.dart';
import 'registration_provider.dart';

class AdminRegistrationScreen extends ConsumerWidget {
  const AdminRegistrationScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final registrationsAsync = ref.watch(registrationsStreamProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Danh sách đăng ký')),
      body: registrationsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Lỗi: $e')),
        data: (list) => list.isEmpty
            ? const Center(child: Text('Chưa có đăng ký nào'))
            : ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: list.length,
                itemBuilder: (context, i) =>
                    _RegistrationCard(r: list[i], ref: ref),
              ),
      ),
    );
  }
}

class _RegistrationCard extends StatelessWidget {
  final RegistrationModel r;
  final WidgetRef ref;

  const _RegistrationCard({required this.r, required this.ref});

  @override
  Widget build(BuildContext context) {
    final visaColor = r.isVisaExpired
        ? Colors.red
        : r.isVisaExpiringSoon
            ? Colors.orange
            : Colors.green;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ExpansionTile(
        leading: CircleAvatar(
          backgroundColor: Theme.of(context).colorScheme.primaryContainer,
          child: Text(
            r.fullName[0].toUpperCase(),
            style: TextStyle(
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.bold),
          ),
        ),
        title: Text(r.fullName,
            style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(r.email,
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
            Text(
              'Visa hết hạn: ${DateFormat('dd/MM/yyyy').format(r.visaExpiry)}',
              style: TextStyle(color: visaColor, fontSize: 12),
            ),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (r.isVisaExpired)
              const _Badge('Hết hạn', Colors.red)
            else if (r.isVisaExpiringSoon)
              const _Badge('Sắp hết', Colors.orange),
            const Icon(Icons.expand_more),
          ],
        ),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Column(
              children: [
                const Divider(),
                _InfoRow(Icons.person_outline, 'Họ tên', r.fullName),
                _InfoRow(Icons.email_outlined, 'Email', r.email),
                _InfoRow(Icons.phone_outlined, 'SĐT', r.phone),
                _InfoRow(Icons.home_outlined, 'Địa chỉ', r.address),
                _InfoRow(
                  Icons.event_available_outlined,
                  'Visa hết hạn',
                  DateFormat('dd/MM/yyyy').format(r.visaExpiry),
                  valueColor: visaColor,
                ),
                _InfoRow(Icons.flag_outlined, 'Mục đích',
                    r.trainingPurpose.label),
                _InfoRow(Icons.timer_outlined, 'Kinh nghiệm',
                    r.trainingDuration.label),
                _InfoRow(Icons.schedule_outlined, 'Ngày đăng ký',
                    DateFormat('dd/MM/yyyy HH:mm').format(r.createdAt)),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    style: TextButton.styleFrom(
                        foregroundColor: Colors.red),
                    icon: const Icon(Icons.delete_outline, size: 18),
                    label: const Text('Xóa'),
                    onPressed: () => _confirmDelete(context),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Xóa đăng ký?'),
        content: Text('Xóa đăng ký của "${r.fullName}"?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Hủy')),
          FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Xóa')),
        ],
      ),
    );
    if (confirmed == true) {
      await ref
          .read(registrationRepositoryProvider)
          .deleteRegistration(r.id);
    }
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;
  const _InfoRow(this.icon, this.label, this.value, {this.valueColor});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: Colors.grey),
          const SizedBox(width: 8),
          Text('$label: ',
              style: const TextStyle(
                  fontWeight: FontWeight.w600, fontSize: 13)),
          Expanded(
              child: Text(value,
                  style: TextStyle(fontSize: 13, color: valueColor))),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final String label;
  final Color color;
  const _Badge(this.label, this.color);

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(right: 4),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Text(label,
          style: TextStyle(
              color: color, fontSize: 10, fontWeight: FontWeight.bold)),
    );
  }
}
