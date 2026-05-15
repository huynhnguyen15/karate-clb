import 'package:cloud_firestore/cloud_firestore.dart';

import 'fund_model.dart';

class FundRepository {
  final _members = FirebaseFirestore.instance.collection('fund_members');
  final _expenses = FirebaseFirestore.instance.collection('fund_expenses');

  Stream<List<FundMember>> membersStream() {
    return _members
        .orderBy('order')
        .snapshots()
        .map((s) => s.docs.map(FundMember.fromFirestore).toList());
  }

  Stream<List<FundExpense>> expensesStream() {
    return _expenses
        .orderBy('year')
        .snapshots()
        .map((s) => s.docs.map(FundExpense.fromFirestore).toList());
  }

  Future<void> addMember(FundMember m) async {
    await _members.add(m.toFirestore());
  }

  Future<void> updateMember(FundMember m) async {
    await _members.doc(m.id).update(m.toFirestore());
  }

  Future<void> deleteMember(String id) async {
    await _members.doc(id).delete();
  }

  Future<void> setPayment(String memberId, int year, int month, bool paid) async {
    final key = '$year-${month.toString().padLeft(2, '0')}';
    await _members.doc(memberId).update({'payments.$key': paid});
  }

  Future<void> upsertExpense(FundExpense e) async {
    if (e.id.isEmpty) {
      await _expenses.add(e.toFirestore());
    } else {
      await _expenses.doc(e.id).set(e.toFirestore());
    }
  }
}
