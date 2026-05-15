import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'fund_model.dart';
import 'fund_repository.dart';

final fundRepositoryProvider = Provider<FundRepository>((ref) {
  return FundRepository();
});

final fundMembersStreamProvider = StreamProvider<List<FundMember>>((ref) {
  return ref.watch(fundRepositoryProvider).membersStream();
});

final fundExpensesStreamProvider = StreamProvider<List<FundExpense>>((ref) {
  return ref.watch(fundRepositoryProvider).expensesStream();
});

// Năm đang xem
final selectedFundYearProvider = StateProvider<int>((ref) {
  return DateTime.now().year;
});

// Tổng thu trong năm = sum của tất cả thành viên đã đóng
final totalCollectedProvider = Provider.family<int, int>((ref, year) {
  final members = ref.watch(fundMembersStreamProvider).valueOrNull ?? [];
  return members.fold(0, (sum, m) => sum + m.totalPaidInYear(year));
});

// Tổng chi trong năm theo category
final totalExpenseProvider =
    Provider.family<Map<String, int>, int>((ref, year) {
  final expenses = ref.watch(fundExpensesStreamProvider).valueOrNull ?? [];
  final yearExpenses = expenses.where((e) => e.year == year);
  final Map<String, int> result = {'san': 0, 'khac': 0, 'sinhhoat': 0};
  for (final e in yearExpenses) {
    result[e.category] = (result[e.category] ?? 0) + e.amount;
  }
  return result;
});
