import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../../domain/agent/state_machine.dart';
import '../../domain/finance/budget_calculations.dart';
import '../../domain/finance/transaction_summary.dart';
import '../../domain/models/agent_models.dart';
import '../../domain/models/budget.dart';
import '../../domain/models/category.dart';
import '../../domain/models/dashboard_data.dart';
import '../../domain/models/enums.dart';
import '../../domain/models/transaction.dart';
import '../../domain/models/user_profile.dart';
import '../../domain/utils/currency.dart';
import '../../domain/utils/date_utils.dart';
import 'service_exception.dart';
import 'smartspend_repository.dart';

/// Offline-first persistent repository backed by SharedPreferences.
/// Enforces the same integrity constraints as SmartSpend's PostgreSQL schema.
class LocalSmartSpendRepository implements SmartSpendRepository {
  LocalSmartSpendRepository({required this._prefs});

  static const String storageKey = 'smartspend_local_store_v1';
  static const String demoUserId = '00000000-0000-4000-8000-000000000001';
  static const String demoEmail = 'budi@mahasiswa.ac.id';

  static const List<({String name, TransactionType type})> defaultCategories =
      <({String name, TransactionType type})>[
        (name: 'Uang Saku', type: TransactionType.income),
        (name: 'Beasiswa', type: TransactionType.income),
        (name: 'Kerja Paruh Waktu', type: TransactionType.income),
        (name: 'Pemasukan Lainnya', type: TransactionType.income),
        (name: 'Makan & Minum', type: TransactionType.expense),
        (name: 'Transportasi', type: TransactionType.expense),
        (name: 'Kost & Tempat Tinggal', type: TransactionType.expense),
        (name: 'Kebutuhan Kuliah', type: TransactionType.expense),
        (name: 'Hiburan', type: TransactionType.expense),
        (name: 'Kesehatan', type: TransactionType.expense),
        (name: 'Pengeluaran Lainnya', type: TransactionType.expense),
      ];

  final SharedPreferences _prefs;
  final Uuid _uuid = const Uuid();

  String? _currentUserId;
  List<Map<String, dynamic>> _accounts = <Map<String, dynamic>>[];
  List<UserProfile> _users = <UserProfile>[];
  List<CategoryModel> _categories = <CategoryModel>[];
  List<TransactionModel> _transactions = <TransactionModel>[];
  List<BudgetModel> _budgets = <BudgetModel>[];
  List<AgentSession> _sessions = <AgentSession>[];
  List<AgentAction> _actions = <AgentAction>[];
  bool _loaded = false;

  @override
  bool get isCloudMode => false;

  Future<void> _ensureLoaded() async {
    if (_loaded) {
      return;
    }
    _loaded = true;
    final raw = _prefs.getString(storageKey);
    if (raw == null || raw.isEmpty) {
      return;
    }
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      _currentUserId = decoded['current_user_id'] as String?;
      _accounts = (decoded['accounts'] as List<dynamic>? ?? <dynamic>[])
          .whereType<Map<String, dynamic>>()
          .toList();
      _users = (decoded['users'] as List<dynamic>? ?? <dynamic>[])
          .whereType<Map<String, dynamic>>()
          .map(UserProfile.fromJson)
          .toList();
      _categories = (decoded['categories'] as List<dynamic>? ?? <dynamic>[])
          .whereType<Map<String, dynamic>>()
          .map(CategoryModel.fromJson)
          .toList();
      _transactions = (decoded['transactions'] as List<dynamic>? ?? <dynamic>[])
          .whereType<Map<String, dynamic>>()
          .map(TransactionModel.fromJson)
          .toList();
      _budgets = (decoded['budgets'] as List<dynamic>? ?? <dynamic>[])
          .whereType<Map<String, dynamic>>()
          .map(BudgetModel.fromJson)
          .toList();
      _sessions = (decoded['sessions'] as List<dynamic>? ?? <dynamic>[])
          .whereType<Map<String, dynamic>>()
          .map(AgentSession.fromJson)
          .toList();
      _actions = (decoded['actions'] as List<dynamic>? ?? <dynamic>[])
          .whereType<Map<String, dynamic>>()
          .map(AgentAction.fromJson)
          .toList();
    } catch (_) {
      // Corrupted cache: start cleanly.
      _currentUserId = null;
      _accounts = <Map<String, dynamic>>[];
      _users = <UserProfile>[];
      _categories = <CategoryModel>[];
      _transactions = <TransactionModel>[];
      _budgets = <BudgetModel>[];
      _sessions = <AgentSession>[];
      _actions = <AgentAction>[];
    }
  }

  Future<void> _persist() async {
    final payload = <String, dynamic>{
      'current_user_id': _currentUserId,
      'accounts': _accounts,
      'users': _users.map((u) => u.toJson()).toList(),
      'categories': _categories.map((c) => c.toJson()).toList(),
      'transactions': _transactions.map((t) => t.toJson()).toList(),
      'budgets': _budgets.map((b) => b.toJson()).toList(),
      'sessions': _sessions.map((s) => s.toJson()).toList(),
      'actions': _actions.map((a) => a.toJson()).toList(),
    };
    await _prefs.setString(storageKey, jsonEncode(payload));
  }

  String _requireUserId() {
    final userId = _currentUserId;
    if (userId == null) {
      throw const ServiceException(
        'Pengguna belum masuk. Silakan login terlebih dahulu.',
        statusCode: 401,
      );
    }
    return userId;
  }

  String _nowIso() => DateTime.now().toUtc().toIso8601String();

  void _seedDefaultCategories(String userId) {
    final now = _nowIso();
    for (final item in defaultCategories) {
      final exists = _categories.any(
        (c) =>
            c.userId == userId &&
            c.type == item.type &&
            c.name.toLowerCase() == item.name.toLowerCase(),
      );
      if (!exists) {
        _categories.add(
          CategoryModel(
            id: _uuid.v4(),
            userId: userId,
            name: item.name,
            type: item.type,
            isDefault: true,
            createdAt: now,
          ),
        );
      }
    }
  }

  void _seedDemoDataForUser(String userId) {
    // Clear existing data belonging to the demo user.
    _categories.removeWhere((c) => c.userId == userId);
    _transactions.removeWhere((t) => t.userId == userId);
    _budgets.removeWhere((b) => b.userId == userId);
    _sessions.removeWhere((s) => s.userId == userId);
    _actions.removeWhere((a) => a.userId == userId);

    final now = _nowIso();
    final today = DateTime.now();
    final month = getCurrentMonthValue(today);
    final range = getMonthDateRange(month)!;
    String dayStr(int d) {
      final maxDay = int.parse(range.endDate.split('-')[2]);
      final safeDay = d.clamp(1, maxDay);
      return '$month-${safeDay.toString().padLeft(2, '0')}';
    }

    _seedDefaultCategories(userId);
    CategoryModel findCat(String name) =>
        _categories.firstWhere((c) => c.userId == userId && c.name == name);

    final catUangSaku = findCat('Uang Saku');
    final catKerja = findCat('Kerja Paruh Waktu');
    final catMakan = findCat('Makan & Minum');
    final catTransport = findCat('Transportasi');
    final catKost = findCat('Kost & Tempat Tinggal');
    final catKuliah = findCat('Kebutuhan Kuliah');
    final catHiburan = findCat('Hiburan');
    final catKesehatan = findCat('Kesehatan');

    TransactionModel makeTx({
      required CategoryModel cat,
      required double amount,
      required String description,
      required int day,
    }) {
      return TransactionModel(
        id: _uuid.v4(),
        userId: userId,
        categoryId: cat.id,
        amount: amount,
        type: cat.type,
        description: description,
        transactionDate: dayStr(day),
        createdAt: now,
        updatedAt: now,
        categoryName: cat.name,
        categoryType: cat.type,
      );
    }

    _transactions.addAll(<TransactionModel>[
      makeTx(
        cat: catUangSaku,
        amount: 2500000,
        description: 'Transfer uang saku bulanan',
        day: 1,
      ),
      makeTx(
        cat: catKerja,
        amount: 450000,
        description: 'Honor asisten praktikum',
        day: 10,
      ),
      makeTx(
        cat: catKost,
        amount: 850000,
        description: 'Sewa kost bulan berjalan',
        day: 2,
      ),
      makeTx(
        cat: catMakan,
        amount: 280000,
        description: 'Belanja makan minggu ke-1',
        day: 4,
      ),
      makeTx(
        cat: catMakan,
        amount: 315000,
        description: 'Makan kantin & warteg',
        day: 11,
      ),
      makeTx(
        cat: catMakan,
        amount: 185000,
        description: 'Makan & kopi belajar',
        day: 18,
      ),
      makeTx(
        cat: catTransport,
        amount: 110000,
        description: 'Isi bensin & parkir kampus',
        day: 5,
      ),
      makeTx(
        cat: catTransport,
        amount: 115000,
        description: 'Ojek online saat hujan',
        day: 15,
      ),
      makeTx(
        cat: catKuliah,
        amount: 145000,
        description: 'Print modul & buku referensi',
        day: 7,
      ),
      makeTx(
        cat: catHiburan,
        amount: 175000,
        description: 'Nonton & nongkrong akhir pekan',
        day: 12,
      ),
      makeTx(
        cat: catHiburan,
        amount: 110000,
        description: 'Langganan musik & game',
        day: 16,
      ),
      makeTx(
        cat: catKesehatan,
        amount: 55000,
        description: 'Vitamin & obat flu ringan',
        day: 9,
      ),
    ]);

    BudgetModel makeBudget(CategoryModel cat, double limit) {
      return BudgetModel(
        id: _uuid.v4(),
        userId: userId,
        categoryId: cat.id,
        limitAmount: limit,
        periodStart: range.startDate,
        periodEnd: range.endDate,
        createdAt: now,
        updatedAt: now,
      );
    }

    // Covers all 3 visual statuses: safe (<80%), warning (>=80%), over (>100%).
    _budgets.addAll(<BudgetModel>[
      makeBudget(catKost, 850000), // 100% -> warning
      makeBudget(catMakan, 850000), // 91.8% -> warning
      makeBudget(catTransport, 250000), // 90% -> warning
      makeBudget(catKuliah, 300000), // 48.3% -> safe
      makeBudget(catHiburan, 200000), // 142.5% -> over
    ]);

    final sessionId = _uuid.v4();
    _sessions.add(
      AgentSession(
        id: sessionId,
        userId: userId,
        userInstruction: 'Analisis pengeluaran saya bulan ini dan usulkan penyesuaian budget agar lebih aman.',
        assistantResponse:
            'Kategori Hiburan telah melebihi batas bulan ini. Saya menyusun '
            'proposal penyesuaian budget sebagai status menunggu persetujuan. '
            'Silakan tinjau kartu proposal dan tekan Setujui jika sudah sesuai.',
        status: AgentSessionStatus.completed,
        createdAt: now,
        updatedAt: now,
      ),
    );

    _actions.add(
      AgentAction(
        id: _uuid.v4(),
        sessionId: sessionId,
        userId: userId,
        actionType: 'propose_budget',
        status: ActionStatus.pending,
        createdAt: now,
        updatedAt: now,
        payload: BudgetProposalPayload(
          periodStart: range.startDate,
          periodEnd: range.endDate,
          summary:
              'Menyesuaikan batas Hiburan agar tidak lagi defisit dan merapikan '
              'alokasi Makan & Minum serta Transportasi berdasarkan pemakaian aktual.',
          assumptions: const <String>[
            'Berdasarkan transaksi tercatat pada periode bulan berjalan.',
            'Dana cadangan 30% dari surplus disisakan untuk kebutuhan tak terduga.',
          ],
          items: <BudgetProposalItem>[
            BudgetProposalItem(
              categoryId: catMakan.id,
              categoryName: catMakan.name,
              currentLimit: 850000,
              proposedLimit: 900000,
              difference: 50000,
              reason: 'Pemakaian sudah mencapai 91,8% sebelum akhir bulan.',
            ),
            BudgetProposalItem(
              categoryId: catHiburan.id,
              categoryName: catHiburan.name,
              currentLimit: 200000,
              proposedLimit: 250000,
              difference: 50000,
              reason: 'Realisasi mencapai Rp285.000; tetap dibatasi agar lebih hemat.',
            ),
            BudgetProposalItem(
              categoryId: catKuliah.id,
              categoryName: catKuliah.name,
              currentLimit: 300000,
              proposedLimit: 200000,
              difference: -100000,
              reason: 'Masih tersisa cukup banyak sehingga dapat dialihkan.',
            ),
          ],
        ),
      ),
    );
  }

  @override
  Future<UserProfile?> getCurrentUserProfile() async {
    await _ensureLoaded();
    if (_currentUserId == null) {
      return null;
    }
    try {
      return _users.firstWhere((u) => u.id == _currentUserId);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<UserProfile> signIn({
    required String email,
    required String password,
  }) async {
    await _ensureLoaded();
    final normalized = email.trim().toLowerCase();
    Map<String, dynamic>? account;
    for (final item in _accounts) {
      if ((item['email'] as String).toLowerCase() == normalized) {
        account = item;
        break;
      }
    }
    if (account == null || account['password'] != password) {
      throw const ServiceException(
        'Email atau kata sandi tidak cocok.',
        statusCode: 401,
      );
    }
    final userId = account['user_id'] as String;
    _currentUserId = userId;
    await _persist();
    return _users.firstWhere((u) => u.id == userId);
  }

  @override
  Future<UserProfile> signUp({
    required String fullName,
    required String email,
    required String password,
  }) async {
    await _ensureLoaded();
    final normalized = email.trim().toLowerCase();
    final exists = _accounts.any(
      (a) => (a['email'] as String).toLowerCase() == normalized,
    );
    if (exists) {
      throw const ServiceException(
        'Email sudah terdaftar. Silakan masuk dengan akun tersebut.',
        statusCode: 409,
      );
    }

    final now = _nowIso();
    final userId = _uuid.v4();
    final profile = UserProfile(
      id: userId,
      fullName: fullName.trim(),
      monthlyAllowance: 0,
      onboardingCompleted: false,
      email: normalized,
      createdAt: now,
      updatedAt: now,
    );

    _accounts.add(<String, dynamic>{
      'email': normalized,
      'password': password,
      'user_id': userId,
    });
    _users.add(profile);
    _seedDefaultCategories(userId);
    _currentUserId = userId;
    await _persist();
    return profile;
  }

  @override
  Future<UserProfile> signInDemo() async {
    await _ensureLoaded();
    final existingIdx = _users.indexWhere((u) => u.id == demoUserId);
    final now = _nowIso();
    final demoProfile = UserProfile(
      id: demoUserId,
      fullName: 'Budi Santoso',
      monthlyAllowance: 2500000,
      onboardingCompleted: true,
      email: demoEmail,
      createdAt: now,
      updatedAt: now,
    );

    if (existingIdx == -1) {
      _users.add(demoProfile);
      _seedDemoDataForUser(demoUserId);
    } else if (!_categories.any((c) => c.userId == demoUserId)) {
      _seedDemoDataForUser(demoUserId);
    }

    _currentUserId = demoUserId;
    await _persist();
    return _users.firstWhere((u) => u.id == demoUserId);
  }

  @override
  Future<void> signOut() async {
    await _ensureLoaded();
    _currentUserId = null;
    await _persist();
  }

  @override
  Future<UserProfile> updateProfile({
    required String fullName,
    required double monthlyAllowance,
  }) async {
    await _ensureLoaded();
    final userId = _requireUserId();
    final index = _users.indexWhere((u) => u.id == userId);
    if (index == -1) {
      throw const ServiceException('Profil tidak ditemukan.', statusCode: 404);
    }
    final updated = _users[index].copyWith(
      fullName: fullName.trim(),
      monthlyAllowance: monthlyAllowance,
      onboardingCompleted: true,
      updatedAt: _nowIso(),
    );
    _users[index] = updated;
    await _persist();
    return updated;
  }

  @override
  Future<void> resetDemoData() async {
    await _ensureLoaded();
    final userId = _requireUserId();
    if (userId == demoUserId) {
      final idx = _users.indexWhere((u) => u.id == demoUserId);
      final now = _nowIso();
      if (idx != -1) {
        _users[idx] = _users[idx].copyWith(
          fullName: 'Budi Santoso',
          monthlyAllowance: 2500000,
          onboardingCompleted: true,
          updatedAt: now,
        );
      }
      _seedDemoDataForUser(demoUserId);
      await _persist();
    } else {
      _transactions.removeWhere((t) => t.userId == userId);
      _budgets.removeWhere((b) => b.userId == userId);
      _sessions.removeWhere((s) => s.userId == userId);
      _actions.removeWhere((a) => a.userId == userId);
      _categories.removeWhere((c) => c.userId == userId && !c.isDefault);
      _seedDefaultCategories(userId);
      await _persist();
    }
  }

  @override
  Future<List<CategoryModel>> listCategories({TransactionType? type}) async {
    await _ensureLoaded();
    final userId = _requireUserId();
    final list = _categories.where((c) {
      if (c.userId != userId) return false;
      if (type != null && c.type != type) return false;
      return true;
    }).toList();
    list.sort((a, b) {
      final defaultDiff = (b.isDefault ? 1 : 0).compareTo(a.isDefault ? 1 : 0);
      if (defaultDiff != 0) return defaultDiff;
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
    return list;
  }

  @override
  Future<CategoryModel> createCategory({
    required String name,
    required TransactionType type,
  }) async {
    await _ensureLoaded();
    final userId = _requireUserId();
    final trimmed = name.trim();
    final duplicate = _categories.any(
      (c) =>
          c.userId == userId &&
          c.type == type &&
          c.name.toLowerCase() == trimmed.toLowerCase(),
    );
    if (duplicate) {
      throw const ServiceException(
        'Kategori dengan nama dan jenis yang sama sudah ada.',
        statusCode: 409,
      );
    }

    final created = CategoryModel(
      id: _uuid.v4(),
      userId: userId,
      name: trimmed,
      type: type,
      isDefault: false,
      createdAt: _nowIso(),
    );
    _categories.add(created);
    await _persist();
    return created;
  }

  @override
  Future<void> deleteCategory(String categoryId) async {
    await _ensureLoaded();
    final userId = _requireUserId();
    final idx = _categories.indexWhere(
      (c) => c.id == categoryId && c.userId == userId,
    );
    if (idx == -1) {
      throw const ServiceException(
        'Kategori tidak ditemukan.',
        statusCode: 404,
      );
    }
    final cat = _categories[idx];
    if (cat.isDefault) {
      throw const ServiceException(
        'Kategori bawaan tidak dapat dihapus.',
        statusCode: 409,
      );
    }
    final usedInTx = _transactions.any(
      (t) => t.userId == userId && t.categoryId == categoryId,
    );
    final usedInBudget = _budgets.any(
      (b) => b.userId == userId && b.categoryId == categoryId,
    );
    if (usedInTx || usedInBudget) {
      throw const ServiceException(
        'Kategori masih digunakan oleh transaksi atau budget dan tidak dapat dihapus.',
        statusCode: 409,
      );
    }
    _categories.removeAt(idx);
    await _persist();
  }

  CategoryModel _verifyOwnedCategory(
    String userId,
    String categoryId,
    TransactionType expectedType,
  ) {
    for (final cat in _categories) {
      if (cat.id == categoryId && cat.userId == userId) {
        if (cat.type != expectedType) {
          throw ServiceException(
            expectedType == TransactionType.expense
                ? 'Budget hanya dapat dibuat untuk kategori pengeluaran.'
                : 'Jenis kategori tidak sesuai dengan jenis transaksi.',
            statusCode: 400,
          );
        }
        return cat;
      }
    }
    throw const ServiceException(
      'Kategori tidak ditemukan pada akun Anda.',
      statusCode: 404,
    );
  }

  List<TransactionModel> _hydrateTransactions(
    String userId,
    List<TransactionModel> rows,
  ) {
    final map = <String, CategoryModel>{
      for (final cat in _categories.where((c) => c.userId == userId))
        cat.id: cat,
    };
    return rows.map((tx) {
      final cat = map[tx.categoryId];
      return tx.copyWith(
        categoryName: cat?.name ?? 'Tanpa Kategori',
        categoryType: cat?.type ?? tx.type,
      );
    }).toList();
  }

  @override
  Future<({List<TransactionModel> transactions, TransactionSummary summary})>
  listTransactions(TransactionFilter filter) async {
    await _ensureLoaded();
    final userId = _requireUserId();
    final queryLower = filter.query?.trim().toLowerCase() ?? '';

    var filtered = _transactions.where((tx) {
      if (tx.userId != userId) return false;
      if (filter.type != null && tx.type != filter.type) return false;
      if (filter.categoryId != null && tx.categoryId != filter.categoryId) {
        return false;
      }
      if (filter.startDate != null &&
          tx.transactionDate.compareTo(filter.startDate!) < 0) {
        return false;
      }
      if (filter.endDate != null &&
          tx.transactionDate.compareTo(filter.endDate!) > 0) {
        return false;
      }
      return true;
    }).toList();

    filtered = _hydrateTransactions(userId, filtered);

    if (queryLower.isNotEmpty) {
      filtered = filtered.where((tx) {
        return tx.description.toLowerCase().contains(queryLower) ||
            tx.categoryName.toLowerCase().contains(queryLower);
      }).toList();
    }

    filtered.sort((a, b) {
      final dateDiff = b.transactionDate.compareTo(a.transactionDate);
      if (dateDiff != 0) return dateDiff;
      return b.createdAt.compareTo(a.createdAt);
    });

    final summary = summarizeTransactions(filtered);
    final limit = filter.limit;
    if (limit != null && filtered.length > limit) {
      filtered = filtered.sublist(0, limit);
    }

    return (transactions: filtered, summary: summary);
  }

  @override
  Future<TransactionModel> createTransaction({
    required TransactionType type,
    required String categoryId,
    required double amount,
    required String description,
    required String transactionDate,
  }) async {
    await _ensureLoaded();
    final userId = _requireUserId();
    final category = _verifyOwnedCategory(userId, categoryId, type);
    final now = _nowIso();

    final created = TransactionModel(
      id: _uuid.v4(),
      userId: userId,
      categoryId: category.id,
      amount: amount,
      type: type,
      description: description.trim(),
      transactionDate: transactionDate,
      createdAt: now,
      updatedAt: now,
      categoryName: category.name,
      categoryType: category.type,
    );
    _transactions.add(created);
    await _persist();
    return created;
  }

  @override
  Future<TransactionModel> updateTransaction({
    required String id,
    required TransactionType type,
    required String categoryId,
    required double amount,
    required String description,
    required String transactionDate,
  }) async {
    await _ensureLoaded();
    final userId = _requireUserId();
    final idx = _transactions.indexWhere(
      (t) => t.id == id && t.userId == userId,
    );
    if (idx == -1) {
      throw const ServiceException(
        'Transaksi tidak ditemukan.',
        statusCode: 404,
      );
    }
    final category = _verifyOwnedCategory(userId, categoryId, type);
    final updated = _transactions[idx].copyWith(
      type: type,
      categoryId: category.id,
      amount: amount,
      description: description.trim(),
      transactionDate: transactionDate,
      updatedAt: _nowIso(),
      categoryName: category.name,
      categoryType: category.type,
    );
    _transactions[idx] = updated;
    await _persist();
    return updated;
  }

  @override
  Future<void> deleteTransaction(String id) async {
    await _ensureLoaded();
    final userId = _requireUserId();
    final before = _transactions.length;
    _transactions.removeWhere((t) => t.id == id && t.userId == userId);
    if (_transactions.length == before) {
      throw const ServiceException(
        'Transaksi tidak ditemukan.',
        statusCode: 404,
      );
    }
    await _persist();
  }

  @override
  Future<({List<BudgetUsageItem> items, BudgetOverviewSummary summary})>
  listBudgetsWithUsage(String? period) async {
    await _ensureLoaded();
    final userId = _requireUserId();
    final userCats = _categories.where((c) => c.userId == userId).toList();
    final userTxs = _transactions.where((t) => t.userId == userId).toList();

    var userBudgets = _budgets.where((b) => b.userId == userId).toList();
    if (period != null && period.trim().isNotEmpty) {
      final range = getMonthDateRange(period.trim());
      if (range == null) {
        throw const ServiceException(
          'Format periode harus YYYY-MM yang valid.',
          statusCode: 400,
        );
      }
      userBudgets = userBudgets.where((b) {
        return b.periodStart.compareTo(range.endDate) <= 0 &&
            b.periodEnd.compareTo(range.startDate) >= 0;
      }).toList();
    }

    return calculateBudgetUsage(userBudgets, userTxs, userCats);
  }

  BudgetUsageItem _hydrateSingleBudget(
    String userId,
    BudgetModel budget,
    CategoryModel category,
  ) {
    final userTxs = _transactions.where((t) => t.userId == userId).toList();
    final result = calculateBudgetUsage(
      <BudgetModel>[budget],
      userTxs,
      <CategoryModel>[category],
    );
    return result.items.first;
  }

  @override
  Future<BudgetUsageItem> createBudget({
    required String categoryId,
    required double limitAmount,
    required String periodStart,
    required String periodEnd,
  }) async {
    await _ensureLoaded();
    final userId = _requireUserId();
    final category = _verifyOwnedCategory(
      userId,
      categoryId,
      TransactionType.expense,
    );

    final duplicate = _budgets.any(
      (b) =>
          b.userId == userId &&
          b.categoryId == category.id &&
          b.periodStart == periodStart &&
          b.periodEnd == periodEnd,
    );
    if (duplicate) {
      throw const ServiceException(
        'Budget untuk kategori dan periode ini sudah ada. '
        'Ubah budget yang sudah ada untuk memperbarui batasnya.',
        statusCode: 409,
      );
    }

    final now = _nowIso();
    final created = BudgetModel(
      id: _uuid.v4(),
      userId: userId,
      categoryId: category.id,
      limitAmount: limitAmount,
      periodStart: periodStart,
      periodEnd: periodEnd,
      createdAt: now,
      updatedAt: now,
    );
    _budgets.add(created);
    await _persist();
    return _hydrateSingleBudget(userId, created, category);
  }

  @override
  Future<BudgetUsageItem> updateBudget({
    required String id,
    required double limitAmount,
    required String periodStart,
    required String periodEnd,
  }) async {
    await _ensureLoaded();
    final userId = _requireUserId();
    final idx = _budgets.indexWhere((b) => b.id == id && b.userId == userId);
    if (idx == -1) {
      throw const ServiceException('Budget tidak ditemukan.', statusCode: 404);
    }
    final existing = _budgets[idx];
    final category = _verifyOwnedCategory(
      userId,
      existing.categoryId,
      TransactionType.expense,
    );

    final duplicate = _budgets.any(
      (b) =>
          b.id != id &&
          b.userId == userId &&
          b.categoryId == existing.categoryId &&
          b.periodStart == periodStart &&
          b.periodEnd == periodEnd,
    );
    if (duplicate) {
      throw const ServiceException(
        'Sudah ada budget lain untuk kategori dan periode yang sama.',
        statusCode: 409,
      );
    }

    final updated = existing.copyWith(
      limitAmount: limitAmount,
      periodStart: periodStart,
      periodEnd: periodEnd,
      updatedAt: _nowIso(),
    );
    _budgets[idx] = updated;
    await _persist();
    return _hydrateSingleBudget(userId, updated, category);
  }

  @override
  Future<void> deleteBudget(String id) async {
    await _ensureLoaded();
    final userId = _requireUserId();
    final before = _budgets.length;
    _budgets.removeWhere((b) => b.id == id && b.userId == userId);
    if (_budgets.length == before) {
      throw const ServiceException('Budget tidak ditemukan.', statusCode: 404);
    }
    await _persist();
  }

  @override
  Future<DashboardData> getDashboardSummary(String period) async {
    await _ensureLoaded();
    final userId = _requireUserId();
    final range = getMonthDateRange(period);
    if (range == null) {
      throw const ServiceException(
        'Format periode harus YYYY-MM yang valid.',
        statusCode: 400,
      );
    }

    final profile = _users.firstWhere((u) => u.id == userId);
    final userCats = _categories.where((c) => c.userId == userId).toList();
    final userBudgets = _budgets.where((b) {
      return b.userId == userId &&
          b.periodStart.compareTo(range.endDate) <= 0 &&
          b.periodEnd.compareTo(range.startDate) >= 0;
    }).toList();

    final userTxs = _transactions.where((t) => t.userId == userId).toList();
    final periodTxs = _hydrateTransactions(
      userId,
      userTxs.where((tx) {
        return tx.transactionDate.compareTo(range.startDate) >= 0 &&
            tx.transactionDate.compareTo(range.endDate) <= 0;
      }).toList(),
    );
    periodTxs.sort((a, b) {
      final dateDiff = b.transactionDate.compareTo(a.transactionDate);
      if (dateDiff != 0) return dateDiff;
      return b.createdAt.compareTo(a.createdAt);
    });

    final summary = summarizeTransactions(periodTxs);
    final budgetResult = calculateBudgetUsage(userBudgets, userTxs, userCats);
    final expenseBreakdown = calculateExpenseBreakdown(periodTxs, userCats);

    return DashboardData(
      period: period,
      periodStart: range.startDate,
      periodEnd: range.endDate,
      profile: DashboardProfileSummary(
        fullName: profile.fullName,
        monthlyAllowance: profile.monthlyAllowance,
      ),
      summary: summary,
      budgetItems: budgetResult.items,
      budgetSummary: budgetResult.summary,
      expenseBreakdown: expenseBreakdown,
      recentTransactions: periodTxs.take(5).toList(),
    );
  }

  @override
  Future<AgentSession> createAgentSession(String instruction) async {
    await _ensureLoaded();
    final userId = _requireUserId();
    final now = _nowIso();
    final session = AgentSession(
      id: _uuid.v4(),
      userId: userId,
      userInstruction: instruction.trim(),
      status: AgentSessionStatus.running,
      createdAt: now,
      updatedAt: now,
    );
    _sessions.add(session);
    await _persist();
    return session;
  }

  @override
  Future<void> updateAgentSession({
    required String sessionId,
    required AgentSessionStatus status,
    required String response,
  }) async {
    await _ensureLoaded();
    final userId = _requireUserId();
    final idx = _sessions.indexWhere(
      (s) => s.id == sessionId && s.userId == userId,
    );
    if (idx != -1) {
      _sessions[idx] = _sessions[idx].copyWith(
        status: status,
        assistantResponse: response,
        updatedAt: _nowIso(),
      );
      await _persist();
    }
  }

  @override
  Future<AgentAction> createPendingBudgetProposal({
    required String sessionId,
    required BudgetProposalPayload payload,
  }) async {
    await _ensureLoaded();
    final userId = _requireUserId();
    final now = _nowIso();
    final action = AgentAction(
      id: _uuid.v4(),
      sessionId: sessionId,
      userId: userId,
      actionType: 'propose_budget',
      payload: payload,
      status: ActionStatus.pending,
      createdAt: now,
      updatedAt: now,
    );
    _actions.add(action);
    await _persist();
    return action;
  }

  @override
  Future<List<AgentAction>> listAgentActions({ActionStatus? status}) async {
    await _ensureLoaded();
    final userId = _requireUserId();
    final list = _actions.where((a) {
      if (a.userId != userId) return false;
      if (status != null && a.status != status) return false;
      return true;
    }).toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list.take(50).toList();
  }

  @override
  Future<AgentAction?> getAgentActionById(String id) async {
    await _ensureLoaded();
    final userId = _requireUserId();
    for (final action in _actions) {
      if (action.id == id && action.userId == userId) {
        return action;
      }
    }
    return null;
  }

  @override
  Future<({AgentAction action, int appliedCount})> approveAgentBudgetAction(
    String actionId,
  ) async {
    await _ensureLoaded();
    final userId = _requireUserId();
    final idx = _actions.indexWhere(
      (a) => a.id == actionId && a.userId == userId,
    );
    if (idx == -1) {
      throw const ServiceException(
        'Proposal tidak ditemukan pada akun Anda.',
        statusCode: 404,
      );
    }

    final current = _actions[idx];
    if (current.status != ActionStatus.pending ||
        !canTransitionActionStatus(current.status, ActionStatus.approved)) {
      throw ServiceException(
        'Proposal sudah berstatus "${current.status.value}" dan tidak dapat dijalankan ulang.',
        statusCode: 409,
        code: 'ALREADY_PROCESSED',
      );
    }

    final payload = current.payload;
    if (payload.items.isEmpty) {
      throw const ServiceException(
        'Isi proposal tidak valid. Silakan susun ulang proposal.',
        statusCode: 400,
      );
    }

    final validExpenseCategoryIds = _categories
        .where((c) => c.userId == userId && c.type == TransactionType.expense)
        .map((c) => c.id)
        .toSet();

    final currentBudgetsByCategory = <String, double>{};
    for (final b in _budgets) {
      if (b.userId == userId &&
          b.periodStart == payload.periodStart &&
          b.periodEnd == payload.periodEnd) {
        currentBudgetsByCategory[b.categoryId] = b.limitAmount;
      }
    }

    final staleCheck = isProposalStale(
      payload: payload,
      createdAt: current.createdAt,
      currentBudgetsByCategory: currentBudgetsByCategory,
      validExpenseCategoryIds: validExpenseCategoryIds,
    );

    if (staleCheck.stale) {
      throw ServiceException(
        staleCheck.reason ??
            'Proposal sudah usang. Silakan susun ulang proposal.',
        statusCode: 409,
        code: 'STALE_PROPOSAL',
      );
    }

    // Validate all items before applying atomically.
    for (final item in payload.items) {
      if (toCents(item.proposedLimit) <= 0) {
        throw const ServiceException(
          'Batas budget yang diusulkan harus lebih besar dari nol.',
          statusCode: 400,
        );
      }
    }

    final now = _nowIso();
    // Atomic upsert of all proposed category limits.
    var appliedCount = 0;
    for (final item in payload.items) {
      final existingIdx = _budgets.indexWhere(
        (b) =>
            b.userId == userId &&
            b.categoryId == item.categoryId &&
            b.periodStart == payload.periodStart &&
            b.periodEnd == payload.periodEnd,
      );
      if (existingIdx != -1) {
        _budgets[existingIdx] = _budgets[existingIdx].copyWith(
          limitAmount: item.proposedLimit,
          updatedAt: now,
        );
      } else {
        _budgets.add(
          BudgetModel(
            id: _uuid.v4(),
            userId: userId,
            categoryId: item.categoryId,
            limitAmount: item.proposedLimit,
            periodStart: payload.periodStart,
            periodEnd: payload.periodEnd,
            createdAt: now,
            updatedAt: now,
          ),
        );
      }
      appliedCount += 1;
    }

    final executed = current.copyWith(
      status: ActionStatus.executed,
      approvedAt: now,
      executedAt: now,
      clearError: true,
      updatedAt: now,
      executionResult: AgentActionExecutionResult(
        appliedCount: appliedCount,
        periodStart: payload.periodStart,
        periodEnd: payload.periodEnd,
      ),
    );
    _actions[idx] = executed;
    await _persist();
    return (action: executed, appliedCount: appliedCount);
  }

  @override
  Future<AgentAction> rejectAgentBudgetAction(String actionId) async {
    await _ensureLoaded();
    final userId = _requireUserId();
    final idx = _actions.indexWhere(
      (a) => a.id == actionId && a.userId == userId,
    );
    if (idx == -1) {
      throw const ServiceException(
        'Proposal tidak ditemukan pada akun Anda.',
        statusCode: 404,
      );
    }

    final current = _actions[idx];
    if (current.status != ActionStatus.pending ||
        !canTransitionActionStatus(current.status, ActionStatus.rejected)) {
      throw ServiceException(
        'Proposal sudah berstatus "${current.status.value}" dan tidak dapat ditolak.',
        statusCode: 409,
        code: 'ALREADY_PROCESSED',
      );
    }

    final rejected = current.copyWith(
      status: ActionStatus.rejected,
      updatedAt: _nowIso(),
    );
    _actions[idx] = rejected;
    await _persist();
    return rejected;
  }
}
