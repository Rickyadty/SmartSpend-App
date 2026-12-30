import 'package:flutter/foundation.dart';

import '../../../../data/repositories/service_exception.dart';
import '../../../../data/repositories/smartspend_repository.dart';
import '../../../../domain/models/budget.dart';
import '../../../../domain/models/category.dart';
import '../../../../domain/models/enums.dart';
import '../../../../domain/utils/date_utils.dart';

class BudgetsViewModel extends ChangeNotifier {
  BudgetsViewModel({required this._repository, required this._onDataMutated})
    : _period = getCurrentMonthValue();

  final SmartSpendRepository _repository;
  final Future<void> Function() _onDataMutated;

  String _period;
  String get period => _period;

  List<BudgetUsageItem> _items = const <BudgetUsageItem>[];
  List<BudgetUsageItem> get items => _items;

  BudgetOverviewSummary _summary = const BudgetOverviewSummary.empty();
  BudgetOverviewSummary get summary => _summary;

  List<CategoryModel> _expenseCategories = const <CategoryModel>[];
  List<CategoryModel> get expenseCategories => _expenseCategories;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  Future<void> load({String? targetPeriod}) async {
    if (targetPeriod != null && targetPeriod.isNotEmpty) {
      _period = targetPeriod;
    }
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final cats = await _repository.listCategories(
        type: TransactionType.expense,
      );
      final data = await _repository.listBudgetsWithUsage(_period);
      _expenseCategories = cats;
      _items = data.items;
      _summary = data.summary;
    } on ServiceException catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      _errorMessage = 'Gagal memuat daftar budget.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<String?> createBudget({
    required String categoryId,
    required double limitAmount,
    required String periodStart,
    required String periodEnd,
  }) async {
    try {
      await _repository.createBudget(
        categoryId: categoryId,
        limitAmount: limitAmount,
        periodStart: periodStart,
        periodEnd: periodEnd,
      );
      if (periodStart.length >= 7) {
        _period = periodStart.substring(0, 7);
      }
      await _onDataMutated();
      return null;
    } on ServiceException catch (e) {
      return e.message;
    } catch (_) {
      return 'Gagal menyimpan budget baru.';
    }
  }

  Future<String?> updateBudget({
    required String id,
    required double limitAmount,
    required String periodStart,
    required String periodEnd,
  }) async {
    try {
      await _repository.updateBudget(
        id: id,
        limitAmount: limitAmount,
        periodStart: periodStart,
        periodEnd: periodEnd,
      );
      await _onDataMutated();
      return null;
    } on ServiceException catch (e) {
      return e.message;
    } catch (_) {
      return 'Gagal memperbarui budget.';
    }
  }

  Future<String?> deleteBudget(String id) async {
    try {
      await _repository.deleteBudget(id);
      await _onDataMutated();
      return null;
    } on ServiceException catch (e) {
      return e.message;
    } catch (_) {
      return 'Gagal menghapus budget.';
    }
  }

  void clear() {
    _items = const <BudgetUsageItem>[];
    _expenseCategories = const <CategoryModel>[];
    _summary = const BudgetOverviewSummary.empty();
    _errorMessage = null;
    _period = getCurrentMonthValue();
    notifyListeners();
  }
}
