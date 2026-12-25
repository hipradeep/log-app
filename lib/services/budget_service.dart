import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart' hide Transaction;
import 'package:flutter/foundation.dart';
import '../models/budget.dart';
import 'notification_service.dart';

class BudgetService {
  final CollectionReference _budgetsCollection =
      FirebaseFirestore.instance.collection('budgets');

  final CollectionReference _transactionsCollection =
      FirebaseFirestore.instance.collection('transactions');

  final DocumentReference _budgetSettingsDoc =
      FirebaseFirestore.instance.collection('metadata').doc('budget_settings');

  // ==================== BUDGET OPERATIONS ====================

  Stream<double> getSalaryStream() {
    return _budgetSettingsDoc.snapshots().map((snapshot) {
      if (snapshot.exists) {
        final data = snapshot.data() as Map<String, dynamic>? ?? {};
        return (data['monthlySalary'] as num?)?.toDouble() ?? 3000.0;
      }
      return 3000.0;
    });
  }

  Future<void> updateSalary(double salary) async {
    await _budgetSettingsDoc.set({'monthlySalary': salary}, SetOptions(merge: true));
  }

  Stream<List<Budget>> getBudgetsStream() {
    return _budgetsCollection.snapshots().map((snapshot) {
      final list = snapshot.docs.map((doc) => Budget.fromFirestore(doc)).toList();
      list.sort((a, b) {
        final aDate = a.createdAt ?? a.startDate ?? DateTime.fromMillisecondsSinceEpoch(0);
        final bDate = b.createdAt ?? b.startDate ?? DateTime.fromMillisecondsSinceEpoch(0);
        return bDate.compareTo(aDate);
      });
      return list;
    });
  }

  Stream<List<Transaction>> getTransactionsStream() {
    return _transactionsCollection.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) => Transaction.fromFirestore(doc)).toList();
    });
  }


  Future<void> createBudget(
    String name,
    String categoryName,
    double limit,
    String period, {
    String description = '',
    DateTime? startDate,
    DateTime? endDate,
    List<int> repeatDays = const [1, 2, 3, 4, 5, 6, 7],
    String? scheduledTime,
    bool repeat = true,
    bool isActive = true,
    bool alertEnabled = true,
    double alertThreshold = 0.7,
  }) async {
    final newItem = Budget(
      id: '',
      name: name,
      categoryName: categoryName,
      limit: limit,
      period: period,
      description: description,
      startDate: startDate,
      endDate: endDate,
      repeatDays: repeatDays,
      scheduledTime: scheduledTime,
      repeat: repeat,
      isActive: isActive,
      alertEnabled: alertEnabled,
      alertThreshold: alertThreshold,
    );
    await _budgetsCollection.add(newItem.toFirestore());
  }

  Future<void> updateBudget(
    String budgetId, {
    String? name,
    String? categoryName,
    double? limit,
    String? period,
    String? description,
    DateTime? startDate,
    DateTime? endDate,
    List<int>? repeatDays,
    String? scheduledTime,
    bool? repeat,
    bool? isActive,
    bool? alertEnabled,
    double? alertThreshold,
  }) async {
    final Map<String, dynamic> updates = {};
    if (name != null) {
      updates['name'] = name;
    }
    if (categoryName != null) {
      updates['categoryName'] = categoryName;
    }
    if (limit != null) updates['limit'] = limit;
    if (period != null) updates['period'] = period;
    if (description != null) updates['description'] = description;
    if (startDate != null) updates['startDate'] = Timestamp.fromDate(startDate);
    if (endDate != null) updates['endDate'] = Timestamp.fromDate(endDate);
    if (repeatDays != null) updates['repeatDays'] = repeatDays;
    if (scheduledTime != null) updates['scheduledTime'] = scheduledTime;
    if (repeat != null) updates['repeat'] = repeat;
    if (isActive != null) {
      updates['isActive'] = isActive;
    }
    if (alertEnabled != null) updates['alertEnabled'] = alertEnabled;
    if (alertThreshold != null) updates['alertThreshold'] = alertThreshold;
    await _budgetsCollection.doc(budgetId).update(updates);
  }

  Future<void> toggleBudget(String budgetId, bool isActive) async {
    await _budgetsCollection.doc(budgetId).update({'isActive': isActive});
  }

  Future<void> deleteBudget(String budgetId) async {
    await _budgetsCollection.doc(budgetId).delete();
  }

  // ==================== TRANSACTION OPERATIONS ====================

  Future<void> addTransaction(String budgetId, String tag, String description, double amount, {DateTime? timestamp, String paymentMethod = 'Cash'}) async {
    final expenseTime = timestamp ?? DateTime.now();
    await _transactionsCollection.add({
      'budgetId': budgetId,
      'tag': tag,
      'description': description,
      'amount': amount,
      'entryDate': Timestamp.fromDate(DateTime.now()),
      'expenseDate': Timestamp.fromDate(expenseTime),
      'isValidated': true,
      'rawBody': null,
      'paymentMethod': paymentMethod,
    });

    if (amount > 0) {
      await _checkBudgetAlert(budgetId, amount);
    }
  }

  Future<void> _checkBudgetAlert(String budgetId, double addedAmount) async {
    try {
      final budgetDoc = await _budgetsCollection.doc(budgetId).get();
      if (!budgetDoc.exists) return;
      final budget = Budget.fromFirestore(budgetDoc);
      if (!budget.alertEnabled || !budget.isActive || budget.limit <= 0) {
        return;
      }

      final txSnap = await _transactionsCollection
          .where('budgetId', isEqualTo: budgetId)
          .get();
      final txs = txSnap.docs
          .map((d) => Transaction.fromFirestore(d))
          .toList(growable: false);
      final newSpent = budget.spentForCurrentPeriod(txs);
      final previousSpent = newSpent - addedAmount;
      if (newSpent <= previousSpent) return;

      final thresholdAmount = budget.limit * budget.alertThreshold;
      final notifId = 800000 + (budgetId.hashCode.abs() % 100000);

      if (previousSpent < budget.limit && newSpent >= budget.limit) {
        await NotificationService.showSimpleInstantNotification(
          id: notifId,
          title: 'Budget Limit Reached: ${budget.name}',
          body:
              'Spent ₹${newSpent.toStringAsFixed(0)} of ₹${budget.limit.toStringAsFixed(0)} limit.',
        );
      } else if (previousSpent < thresholdAmount &&
          newSpent >= thresholdAmount) {
        final pct = (budget.alertThreshold * 100).round();
        await NotificationService.showSimpleInstantNotification(
          id: notifId,
          title: 'Budget Alert ($pct%): ${budget.name}',
          body:
              'Spent ₹${newSpent.toStringAsFixed(0)} of ₹${budget.limit.toStringAsFixed(0)} limit.',
        );
      }
    } catch (e) {
      debugPrint('BudgetService _checkBudgetAlert error: $e');
    }
  }

  Future<void> deleteTransaction(String transactionId) async {
    await _transactionsCollection.doc(transactionId).delete();
  }

  Future<void> updateTransaction(Transaction updatedTransaction) async {
    await _transactionsCollection.doc(updatedTransaction.id).update(updatedTransaction.toMap());
  }

  Future<void> moveTransaction({
    required String destBudgetId,
    required Transaction transaction,
  }) async {
    final Map<String, dynamic> data = transaction.toMap();
    data['budgetId'] = destBudgetId;
    await _transactionsCollection.doc(transaction.id).update(data);
  }
}
