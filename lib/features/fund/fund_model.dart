import 'package:cloud_firestore/cloud_firestore.dart';

class FundMember {
  final String id;
  final String name;
  final int monthlyFee;
  final Map<String, bool> payments; // key: "YYYY-MM", value: isPaid
  final int order;

  const FundMember({
    required this.id,
    required this.name,
    required this.monthlyFee,
    required this.payments,
    required this.order,
  });

  bool isPaid(int year, int month) {
    final key = '$year-${month.toString().padLeft(2, '0')}';
    return payments[key] ?? false;
  }

  // Tổng tiền đã đóng trong năm
  int totalPaidInYear(int year) {
    int total = 0;
    for (int m = 1; m <= 12; m++) {
      if (isPaid(year, m)) total += monthlyFee;
    }
    return total;
  }

  // Số tháng đã đóng trong năm
  int paidMonthsInYear(int year) {
    int count = 0;
    for (int m = 1; m <= 12; m++) {
      if (isPaid(year, m)) count++;
    }
    return count;
  }

  factory FundMember.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final rawPayments = data['payments'] as Map<String, dynamic>? ?? {};
    return FundMember(
      id: doc.id,
      name: data['name'] as String,
      monthlyFee: data['monthlyFee'] as int? ?? 0,
      payments: rawPayments.map((k, v) => MapEntry(k, v as bool)),
      order: data['order'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toFirestore() => {
        'name': name,
        'monthlyFee': monthlyFee,
        'payments': payments,
        'order': order,
      };

  FundMember withPayment(int year, int month, bool paid) {
    final key = '$year-${month.toString().padLeft(2, '0')}';
    final updated = Map<String, bool>.from(payments)..[key] = paid;
    return FundMember(
      id: id,
      name: name,
      monthlyFee: monthlyFee,
      payments: updated,
      order: order,
    );
  }
}

class FundExpense {
  final String id;
  final String category; // 'san', 'khac', 'sinhhoat'
  final int year;
  final int month;
  final int amount;

  const FundExpense({
    required this.id,
    required this.category,
    required this.year,
    required this.month,
    required this.amount,
  });

  factory FundExpense.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return FundExpense(
      id: doc.id,
      category: data['category'] as String,
      year: data['year'] as int,
      month: data['month'] as int,
      amount: data['amount'] as int,
    );
  }

  Map<String, dynamic> toFirestore() => {
        'category': category,
        'year': year,
        'month': month,
        'amount': amount,
      };
}
