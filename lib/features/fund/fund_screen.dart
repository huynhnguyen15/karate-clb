import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/auth_provider.dart';
import '../../shared/widgets/app_drawer.dart';
import '../../shared/widgets/app_shell.dart';
import '../../shared/widgets/stream_error_view.dart';
import 'fund_model.dart';
import 'fund_provider.dart';

const double _nameColW = 110;
const double _monthColW = 44;
const double _totalColW = 72;
const double _rowH = 44.0;

class FundScreen extends ConsumerStatefulWidget {
  const FundScreen({super.key});

  @override
  ConsumerState<FundScreen> createState() => _FundScreenState();
}

class _FundScreenState extends ConsumerState<FundScreen> {
  final ScrollController _headerScroll = ScrollController();
  final ScrollController _bodyScroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _headerScroll.addListener(() {
      if (_bodyScroll.offset != _headerScroll.offset) {
        _bodyScroll.jumpTo(_headerScroll.offset);
      }
    });
    _bodyScroll.addListener(() {
      if (_headerScroll.offset != _bodyScroll.offset) {
        _headerScroll.jumpTo(_bodyScroll.offset);
      }
    });
  }

  @override
  void dispose() {
    _headerScroll.dispose();
    _bodyScroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final year = ref.watch(selectedFundYearProvider);
    final membersAsync = ref.watch(fundMembersStreamProvider);
    final expensesAsync = ref.watch(fundExpensesStreamProvider);
    final isAdmin = ref.watch(isAdminProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Quản lý quỹ'),
        actions: [
          IconButton(
            icon: const Icon(Icons.chevron_left),
            onPressed: () =>
                ref.read(selectedFundYearProvider.notifier).state = year - 1,
          ),
          TextButton(
            onPressed: null,
            child: Text('$year',
                style: const TextStyle(
                    fontWeight: FontWeight.bold, fontSize: 16)),
          ),
          IconButton(
            icon: const Icon(Icons.chevron_right),
            onPressed: () =>
                ref.read(selectedFundYearProvider.notifier).state = year + 1,
          ),
          if (isAdmin)
            IconButton(
              icon: const Icon(Icons.person_add_outlined),
              tooltip: 'Thêm thành viên',
              onPressed: () => _showAddMemberDialog(context),
            ),
        ],
      ),
      drawer: isWideLayout(context) ? null : const AppDrawer(),
      body: membersAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => StreamErrorView(error: e),
        data: (members) => expensesAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => StreamErrorView(error: e),
          data: (expenses) => _buildTable(
              context, year, members, expenses, isAdmin),
        ),
      ),
    );
  }

  Widget _buildTable(
    BuildContext context,
    int year,
    List<FundMember> members,
    List<FundExpense> expenses,
    bool isAdmin,
  ) {
    final expMap = <String, Map<int, int>>{};
    for (final e in expenses.where((e) => e.year == year)) {
      expMap.putIfAbsent(e.category, () => {})[e.month] = e.amount;
    }

    final headerBg = Theme.of(context).colorScheme.primaryContainer;
    final summaryBg = Theme.of(context).colorScheme.surfaceContainerHighest;

    return Column(
      children: [
        // Header row
        _buildHeaderRow(context, year, headerBg),
        const Divider(height: 1),
        // Summary rows
        _buildExpenseRow(context, 'Sân', 'san', year, expMap, summaryBg, isAdmin),
        _buildExpenseRow(context, 'Khác', 'khac', year, expMap, summaryBg, isAdmin),
        _buildExpenseRow(
            context, 'Sinh hoạt', 'sinhhoat', year, expMap, summaryBg, isAdmin),
        _buildTotalExpenseRow(context, year, expMap, summaryBg),
        const Divider(height: 1, thickness: 2),
        // Members
        Expanded(
          child: ListView.separated(
            itemCount: members.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, i) =>
                _buildMemberRow(context, members[i], year, isAdmin),
          ),
        ),
      ],
    );
  }

  Widget _buildHeaderRow(BuildContext context, int year, Color bg) {
    return Container(
      color: bg,
      height: _rowH,
      child: Row(
        children: [
          _cell('Họ và tên', _nameColW, bold: true),
          _divider(),
          _cell('Tổng', _totalColW, bold: true),
          _divider(),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              controller: _headerScroll,
              child: Row(
                children: [
                  for (int m = 1; m <= 12; m++) ...[
                    _cell('T$m', _monthColW, bold: true),
                    if (m < 12) _divider(),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExpenseRow(
    BuildContext context,
    String label,
    String category,
    int year,
    Map<String, Map<int, int>> expMap,
    Color bg,
    bool isAdmin,
  ) {
    final catMap = expMap[category] ?? {};
    final total = catMap.values.fold(0, (a, b) => a + b);

    return Container(
      color: bg,
      height: _rowH,
      child: Row(
        children: [
          _cell(label, _nameColW,
              style: const TextStyle(fontSize: 12, color: Colors.black87)),
          _divider(),
          _cell(_fmt(total), _totalColW,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
          _divider(),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              controller: _bodyScroll,
              physics: const NeverScrollableScrollPhysics(),
              child: Row(
                children: [
                  for (int m = 1; m <= 12; m++) ...[
                    GestureDetector(
                      onTap: isAdmin
                          ? () => _editExpense(context, category, year, m,
                              catMap[m] ?? 0)
                          : null,
                      child: SizedBox(
                        width: _monthColW,
                        height: _rowH,
                        child: Center(
                          child: Text(
                            catMap.containsKey(m)
                                ? _fmtShort(catMap[m]!)
                                : '—',
                            style: const TextStyle(fontSize: 10),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    ),
                    if (m < 12) _divider(),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTotalExpenseRow(
    BuildContext context,
    int year,
    Map<String, Map<int, int>> expMap,
    Color bg,
  ) {
    final monthlyTotal = <int, int>{};
    for (final catMap in expMap.values) {
      for (final entry in catMap.entries) {
        monthlyTotal[entry.key] =
            (monthlyTotal[entry.key] ?? 0) + entry.value;
      }
    }
    final grandTotal = monthlyTotal.values.fold(0, (a, b) => a + b);

    return Container(
      color: bg,
      height: _rowH,
      child: Row(
        children: [
          _cell('Tổng chi', _nameColW,
              bold: true,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
          _divider(),
          _cell(_fmt(grandTotal), _totalColW,
              style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: Colors.red)),
          _divider(),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              controller: _bodyScroll,
              physics: const NeverScrollableScrollPhysics(),
              child: Row(
                children: [
                  for (int m = 1; m <= 12; m++) ...[
                    SizedBox(
                      width: _monthColW,
                      height: _rowH,
                      child: Center(
                        child: Text(
                          monthlyTotal.containsKey(m)
                              ? _fmtShort(monthlyTotal[m]!)
                              : '—',
                          style: const TextStyle(
                              fontSize: 10, fontWeight: FontWeight.bold),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                    if (m < 12) _divider(),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMemberRow(
    BuildContext context,
    FundMember member,
    int year,
    bool isAdmin,
  ) {
    final total = member.totalPaidInYear(year);
    final isZero = total == 0;

    return Container(
      color: isZero ? Colors.yellow.shade50 : null,
      height: _rowH,
      child: Row(
        children: [
          GestureDetector(
            onLongPress: isAdmin
                ? () => _showMemberOptions(context, member)
                : null,
            child: _cell(member.name, _nameColW,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: isZero ? Colors.orange.shade800 : null,
                )),
          ),
          _divider(),
          _cell(
            total > 0 ? '¥${_fmt(total)}' : '—',
            _totalColW,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: total > 0 ? Colors.green.shade700 : Colors.grey,
            ),
          ),
          _divider(),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              controller: _bodyScroll,
              physics: const NeverScrollableScrollPhysics(),
              child: Row(
                children: [
                  for (int m = 1; m <= 12; m++) ...[
                    _buildCheckCell(member, year, m, isAdmin),
                    if (m < 12) _divider(),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCheckCell(
      FundMember member, int year, int month, bool isAdmin) {
    final paid = member.isPaid(year, month);
    return SizedBox(
      width: _monthColW,
      height: _rowH,
      child: Center(
        child: GestureDetector(
          onTap: isAdmin
              ? () {
                  ref
                      .read(fundRepositoryProvider)
                      .setPayment(member.id, year, month, !paid);
                }
              : null,
          child: Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: paid ? Colors.green.shade400 : Colors.grey.shade200,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(
                color: paid ? Colors.green.shade600 : Colors.grey.shade400,
              ),
            ),
            child: paid
                ? const Icon(Icons.check, size: 14, color: Colors.white)
                : null,
          ),
        ),
      ),
    );
  }

  Widget _cell(String text, double width,
      {bool bold = false, TextStyle? style}) {
    return SizedBox(
      width: width,
      height: _rowH,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            text,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: style ??
                TextStyle(
                  fontSize: 12,
                  fontWeight: bold ? FontWeight.bold : FontWeight.normal,
                ),
          ),
        ),
      ),
    );
  }

  Widget _divider() => const VerticalDivider(width: 1, thickness: 1);

  String _fmt(int n) {
    if (n == 0) return '0';
    final s = n.abs().toString();
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write(',');
      buf.write(s[i]);
    }
    return n < 0 ? '-${buf.toString()}' : buf.toString();
  }

  String _fmtShort(int n) {
    if (n >= 10000) return '${(n / 1000).round()}k';
    if (n >= 1000) return '${(n / 1000).toStringAsFixed(1)}k';
    return n.toString();
  }

  Future<void> _editExpense(BuildContext context, String category, int year,
      int month, int current) async {
    final ctrl = TextEditingController(text: current > 0 ? '$current' : '');
    final label = {'san': 'Sân', 'khac': 'Khác', 'sinhhoat': 'Sinh hoạt'}[category]!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('$label — T$month/$year'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
              labelText: 'Số tiền (¥)', prefixText: '¥ '),
          autofocus: true,
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Hủy')),
          FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Lưu')),
        ],
      ),
    );
    if (confirmed == true) {
      final amount = int.tryParse(ctrl.text.trim()) ?? 0;
      final repo = ref.read(fundRepositoryProvider);
      // Find existing expense to get its id
      final existing = ref
          .read(fundExpensesStreamProvider)
          .valueOrNull
          ?.where((e) =>
              e.category == category && e.year == year && e.month == month)
          .firstOrNull;
      await repo.upsertExpense(FundExpense(
        id: existing?.id ?? '',
        category: category,
        year: year,
        month: month,
        amount: amount,
      ));
    }
    ctrl.dispose();
  }

  Future<void> _showAddMemberDialog(BuildContext context) async {
    final nameCtrl = TextEditingController();
    final feeCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Thêm thành viên'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Họ và tên'),
              autofocus: true,
            ),
            const SizedBox(height: 8),
            TextField(
              controller: feeCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                  labelText: 'Phí hàng tháng (¥)', prefixText: '¥ '),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Hủy')),
          FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Thêm')),
        ],
      ),
    );
    if (confirmed == true && nameCtrl.text.trim().isNotEmpty) {
      final members =
          ref.read(fundMembersStreamProvider).valueOrNull ?? [];
      await ref.read(fundRepositoryProvider).addMember(FundMember(
            id: '',
            name: nameCtrl.text.trim(),
            monthlyFee: int.tryParse(feeCtrl.text.trim()) ?? 0,
            payments: {},
            order: members.length,
          ));
    }
    nameCtrl.dispose();
    feeCtrl.dispose();
  }

  Future<void> _showMemberOptions(
      BuildContext context, FundMember member) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: const Text('Sửa thông tin'),
              onTap: () => Navigator.pop(sheetContext, 'edit'),
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline, color: Colors.red),
              title: const Text('Xóa', style: TextStyle(color: Colors.red)),
              onTap: () => Navigator.pop(sheetContext, 'delete'),
            ),
          ],
        ),
      ),
    );
    if (action == 'delete' && context.mounted) {
      await _confirmDelete(context, member);
    } else if (action == 'edit' && context.mounted) {
      await _showEditMemberDialog(context, member);
    }
  }

  Future<void> _confirmDelete(BuildContext context, FundMember member) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Xóa thành viên?'),
        content: Text('Xóa "${member.name}" khỏi danh sách quỹ?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Hủy')),
          FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Xóa')),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(fundRepositoryProvider).deleteMember(member.id);
    }
  }

  Future<void> _showEditMemberDialog(
      BuildContext context, FundMember member) async {
    final nameCtrl = TextEditingController(text: member.name);
    final feeCtrl = TextEditingController(text: '${member.monthlyFee}');
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Sửa thành viên'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Họ và tên'),
              autofocus: true,
            ),
            const SizedBox(height: 8),
            TextField(
              controller: feeCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                  labelText: 'Phí hàng tháng (¥)', prefixText: '¥ '),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Hủy')),
          FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Lưu')),
        ],
      ),
    );
    if (confirmed == true && nameCtrl.text.trim().isNotEmpty) {
      await ref.read(fundRepositoryProvider).updateMember(FundMember(
            id: member.id,
            name: nameCtrl.text.trim(),
            monthlyFee: int.tryParse(feeCtrl.text.trim()) ?? member.monthlyFee,
            payments: member.payments,
            order: member.order,
          ));
    }
    nameCtrl.dispose();
    feeCtrl.dispose();
  }
}
