import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../firebase_options.dart';
import 'club_model.dart';
import 'club_provider.dart';

const _kChihoList = [
  {'id': 'hokkaido', 'name': 'Hokkaido'},
  {'id': 'tohoku', 'name': 'Tohoku'},
  {'id': 'kanto', 'name': 'Kanto'},
  {'id': 'chubu', 'name': 'Chubu'},
  {'id': 'kinki', 'name': 'Kinki'},
  {'id': 'chugoku_shikoku', 'name': 'Chugoku-Shikoku'},
  {'id': 'kyushu', 'name': 'Kyushu'},
];

class AdminClubScreen extends ConsumerStatefulWidget {
  const AdminClubScreen({super.key});

  @override
  ConsumerState<AdminClubScreen> createState() => _AdminClubScreenState();
}

class _AdminClubScreenState extends ConsumerState<AdminClubScreen> {
  final _formKey = GlobalKey<FormState>();
  final _clubNameCtrl = TextEditingController();
  final _coachEmailCtrl = TextEditingController();
  final _coachNameCtrl = TextEditingController();
  Map<String, String>? _selectedChiho;
  bool _isLoading = false;

  @override
  void dispose() {
    _clubNameCtrl.dispose();
    _coachEmailCtrl.dispose();
    _coachNameCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedChiho == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng chọn khu vực')),
      );
      return;
    }
    setState(() => _isLoading = true);
    try {
      // Tạo tài khoản HLV qua secondary app để không sign-out admin hiện tại
      final secondaryApp = await Firebase.initializeApp(
        name: 'secondary_${DateTime.now().millisecondsSinceEpoch}',
        options: DefaultFirebaseOptions.currentPlatform,
      );
      final secondaryAuth = FirebaseAuth.instanceFor(app: secondaryApp);
      final cred = await secondaryAuth.createUserWithEmailAndPassword(
        email: _coachEmailCtrl.text.trim(),
        password: 'karate123',
      );
      final coachUid = cred.user!.uid;
      await secondaryApp.delete();

      final club = ClubModel(
        id: '',
        name: _clubNameCtrl.text.trim(),
        regionId: _selectedChiho!['id']!,
        regionName: _selectedChiho!['name']!,
        coachEmail: _coachEmailCtrl.text.trim(),
        coachName: _coachNameCtrl.text.trim(),
        coachUid: coachUid,
        createdAt: DateTime.now(),
      );
      await ref.read(clubRepositoryProvider).addClub(club);

      _formKey.currentState!.reset();
      _clubNameCtrl.clear();
      _coachEmailCtrl.clear();
      _coachNameCtrl.clear();
      setState(() => _selectedChiho = null);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tạo câu lạc bộ thành công')),
        );
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        final msg = e.code == 'email-already-in-use'
            ? 'Email HLV đã được sử dụng'
            : 'Lỗi tạo tài khoản: ${e.message}';
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(msg)));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Lỗi: $e')));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final clubsAsync = ref.watch(clubsStreamProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Quản lý Câu lạc bộ')),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── Form tạo CLB ────────────────────────────────────────────────
          Card(
            margin: const EdgeInsets.all(12),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Tạo câu lạc bộ mới',
                        style: theme.textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<Map<String, String>>(
                      initialValue: _selectedChiho,
                      decoration: const InputDecoration(
                        labelText: 'Khu vực *',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.location_on),
                      ),
                      items: _kChihoList
                          .map((chiho) => DropdownMenuItem(
                                value: chiho,
                                child: Text(chiho['name']!),
                              ))
                          .toList(),
                      onChanged: (val) => setState(() => _selectedChiho = val),
                      validator: (val) => val == null ? 'Bắt buộc' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _clubNameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Tên câu lạc bộ *',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.sports_martial_arts),
                      ),
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'Bắt buộc' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _coachEmailCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Email HLV *',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.email_outlined),
                      ),
                      keyboardType: TextInputType.emailAddress,
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) return 'Bắt buộc';
                        if (!v.contains('@')) return 'Email không hợp lệ';
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _coachNameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Tên HLV *',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'Bắt buộc' : null,
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: _isLoading ? null : _submit,
                      child: _isLoading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white),
                            )
                          : const Text('Tạo câu lạc bộ'),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // ── Header danh sách ────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Text(
              'Danh sách câu lạc bộ',
              style: theme.textTheme.titleSmall?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),

          // ── Danh sách CLB ───────────────────────────────────────────────
          Expanded(
            child: clubsAsync.when(
              loading: () =>
                  const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Lỗi: $e')),
              data: (clubs) => clubs.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.sports_martial_arts,
                              size: 64, color: Colors.grey.shade300),
                          const SizedBox(height: 16),
                          Text('Chưa có câu lạc bộ nào',
                              style: theme.textTheme.bodyMedium),
                        ],
                      ),
                    )
                  : ListView.builder(
                      itemCount: clubs.length,
                      itemBuilder: (context, i) {
                        final club = clubs[i];
                        return ListTile(
                          leading: CircleAvatar(
                            backgroundColor:
                                theme.colorScheme.primaryContainer,
                            child: Text(
                              club.name[0].toUpperCase(),
                              style: TextStyle(
                                color: theme.colorScheme.primary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          title: Text(club.name,
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold)),
                          subtitle: Text(club.coachName),
                          trailing: _RegionChip(club.regionName),
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RegionChip extends StatelessWidget {
  final String label;
  const _RegionChip(this.label);

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Text(
        label,
        style: TextStyle(
            color: color, fontSize: 11, fontWeight: FontWeight.bold),
      ),
    );
  }
}
