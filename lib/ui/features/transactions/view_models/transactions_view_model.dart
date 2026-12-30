import 'package:flutter/foundation.dart';

import '../../../../data/repositories/service_exception.dart';
import '../../../../data/repositories/smartspend_repository.dart';
import '../../../../domain/models/category.dart';
import '../../../../domain/models/dashboard_data.dart';
import '../../../../domain/models/enums.dart';
import '../../../../domain/models/transaction.dart';
import '../../../../domain/utils/date_utils.dart';

class TransactionsViewModel extends ChangeNotifier {
  TransactionsViewModel({
    required this._repository,
    required this._onDataMutated,
  }) : _period = getCurrentMonthValue();

  final SmartSpendRepository _repository;
  final Future<void> Function() _onDataMutated;

  String _period;
  String get period => _period;

  TransactionType? _typeFilter;
  TransactionType? get typeFilter => _typeFilter;

  String? _categoryFilterId;
  String? get categoryFilterId => _categoryFilterId;

  String _searchQuery = '';
  String get searchQuery => _searchQuery;

  List<TransactionModel> _transactions = const <TransactionModel>[];
  List<TransactionModel> get transactions => _transactions;

  TransactionSummary _summary = const TransactionSummary.empty();
  TransactionSummary get summary => _summary;

  List<CategoryModel> _categories = const <CategoryModel>[];
  List<CategoryModel> get categories => _categories;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  Future<void> load() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final range = getMonthDateRange(_period);
      final cats = await _repository.listCategories();
      final result = await _repository.listTransactions(
        TransactionFilter(
          type: _typeFilter,
          categoryId: _categoryFilterId,
          startDate: range?.startDate,
          endDate: range?.endDate,
          query: _searchQuery.trim().isEmpty ? null : _searchQuery.trim(),
        ),
      );
      _categories = cats;
      _transactions = result.transactions;
      _summary = result.summary;
    } on ServiceException catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      _errorMessage = 'Gagal memuat transaksi.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> setPeriod(String nextPeriod) async {
    if (nextPeriod == _period) return;
    _period = nextPeriod;
    await load();
  }

  Future<void> setTypeFilter(TransactionType? type) async {
    _typeFilter = type;
    if (_categoryFilterId != null && type != null) {
      final match = _categories.where(
        (c) => c.id == _categoryFilterId && c.type == type,
      );
      if (match.isEmpty) {
        _categoryFilterId = null;
      }
    }
    await load();
  }

  Future<void> setCategoryFilter(String? categoryId) async {
    _categoryFilterId = categoryId;
    await load();
  }

  Future<void> setSearchQuery(String query) async {
    _searchQuery = query;
    await load();
  }

  Future<String?> createTransaction({
    required TransactionType type,
    required String categoryId,
    required double amount,
    required String description,
    required String transactionDate,
  }) async {
    try {
      await _repository.createTransaction(
        type: type,
        categoryId: categoryId,
        amount: amount,
        description: description,
        transactionDate: transactionDate,
      );
      if (transactionDate.length >= 7) {
        _period = transactionDate.substring(0, 7);
      }
      await _onDataMutated();
      return null;
    } on ServiceException catch (e) {
      return e.message;
    } catch (_) {
      return 'Gagal menyimpan transaksi.';
    }
  }

  Future<String?> updateTransaction({
    required String id,
    required TransactionType type,
    required String categoryId,
    required double amount,
    required String description,
    required String transactionDate,
  }) async {
    try {
      await _repository.updateTransaction(
        id: id,
        type: type,
        categoryId: categoryId,
        amount: amount,
        description: description,
        transactionDate: transactionDate,
      );
      await _onDataMutated();
      return null;
    } on ServiceException catch (e) {
      return e.message;
    } catch (_) {
      return 'Gagal memperbarui transaksi.';
    }
  }

  Future<String?> deleteTransaction(String id) async {
    try {
      await _repository.deleteTransaction(id);
      await _onDataMutated();
      return null;
    } on ServiceException catch (e) {
      return e.message;
    } catch (_) {
      return 'Gagal menghapus transaksi.';
    }
  }

  Future<String?> createCategory({
    required String name,
    required TransactionType type,
  }) async {
    try {
      await _repository.createCategory(name: name, type: type);
      await _onDataMutated();
      return null;
    } on ServiceException catch (e) {
      return e.message;
    } catch (_) {
      return 'Gagal menambah kategori.';
    }
  }

  Future<String?> deleteCategory(String categoryId) async {
    try {
      await _repository.deleteCategory(categoryId);
      if (_categoryFilterId == categoryId) {
        _categoryFilterId = null;
      }
      await _onDataMutated();
      return null;
    } on ServiceException catch (e) {
      return e.message;
    } catch (_) {
      return 'Gagal menghapus kategori.';
    }
  }

  void clear() {
    _transactions = const <TransactionModel>[];
    _categories = const <CategoryModel>[];
    _summary = const TransactionSummary.empty();
    _typeFilter = null;
    _categoryFilterId = null;
    _searchQuery = '';
    _errorMessage = null;
    _period = getCurrentMonthValue();
    notifyListeners();
  }
}
