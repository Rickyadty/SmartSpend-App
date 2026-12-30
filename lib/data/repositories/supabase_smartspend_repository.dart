import 'package:supabase_flutter/supabase_flutter.dart';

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
import '../../domain/utils/date_utils.dart';
import 'service_exception.dart';
import 'smartspend_repository.dart';

/// Cloud repository implementing SmartSpend's exact Supabase tables and RPCs
/// defined in `supabase/migrations/20261224000001_initial_schema.sql`.
class SupabaseSmartSpendRepository implements SmartSpendRepository {
  SupabaseSmartSpendRepository({required this._client});

  final SupabaseClient _client;

  @override
  bool get isCloudMode => true;

  User _requireAuthUser() {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw const ServiceException(
        'Pengguna belum terautentikasi. Silakan masuk terlebih dahulu.',
        statusCode: 401,
      );
    }
    return user;
  }

  Future<UserProfile> _getOrCreateProfile(User user) async {
    final existing = await _client
        .from('users')
        .select()
        .eq('id', user.id)
        .maybeSingle();

    if (existing != null) {
      return UserProfile.fromJson(existing, email: user.email);
    }

    final metaName = user.userMetadata?['full_name'];
    final defaultName = metaName is String ? metaName.trim() : '';

    final created = await _client
        .from('users')
        .upsert(<String, dynamic>{
          'id': user.id,
          'full_name': defaultName,
          'monthly_allowance': 0,
          'onboarding_completed': false,
        }, onConflict: 'id')
        .select()
        .single();

    try {
      await _client.rpc<void>(
        'seed_default_categories_for_user',
        params: <String, dynamic>{'p_user_id': user.id},
      );
    } catch (_) {
      // Categories may already have been seeded by auth trigger.
    }

    return UserProfile.fromJson(created, email: user.email);
  }

  @override
  Future<UserProfile?> getCurrentUserProfile() async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return null;
    }
    try {
      return await _getOrCreateProfile(user);
    } on PostgrestException catch (error) {
      throw ServiceException(
        _mapPostgrestError(
          error,
          'Gagal memuat profil pengguna: ${error.message}',
        ),
        statusCode: 500,
      );
    }
  }

  @override
  Future<UserProfile> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
      final user = response.user;
      if (user == null) {
        throw const ServiceException(
          'Gagal masuk. Periksa email dan kata sandi Anda.',
          statusCode: 401,
        );
      }
      return await _getOrCreateProfile(user);
    } on AuthException catch (error) {
      throw ServiceException(_mapAuthError(error.message), statusCode: 401);
    } on PostgrestException catch (error) {
      throw ServiceException(
        _mapPostgrestError(error, 'Gagal memuat profil: ${error.message}'),
      );
    }
  }

  @override
  Future<UserProfile> signUp({
    required String fullName,
    required String email,
    required String password,
  }) async {
    try {
      final response = await _client.auth.signUp(
        email: email.trim(),
        password: password,
        data: <String, dynamic>{'full_name': fullName.trim()},
      );
      final user = response.user;
      if (user == null) {
        throw const ServiceException(
          'Pendaftaran gagal. Silakan coba beberapa saat lagi.',
          statusCode: 400,
        );
      }
      if (response.session == null) {
        throw const ServiceException(
          'Akun berhasil dibuat. Periksa email Anda untuk verifikasi sebelum masuk.',
          statusCode: 202,
          code: 'EMAIL_CONFIRMATION_REQUIRED',
        );
      }
      return await _getOrCreateProfile(user);
    } on AuthException catch (error) {
      throw ServiceException(_mapAuthError(error.message), statusCode: 400);
    } on PostgrestException catch (error) {
      throw ServiceException(
        _mapPostgrestError(error, 'Gagal membuat profil: ${error.message}'),
      );
    }
  }

  @override
  Future<UserProfile> signInDemo() {
    throw const ServiceException(
      'Mode demo hanya tersedia saat menggunakan penyimpanan lokal.',
      statusCode: 400,
    );
  }

  @override
  Future<void> signOut() async {
    try {
      await _client.auth.signOut();
    } on AuthException catch (error) {
      throw ServiceException('Gagal keluar dari akun: ${error.message}');
    }
  }

  @override
  Future<UserProfile> updateProfile({
    required String fullName,
    required double monthlyAllowance,
  }) async {
    final user = _requireAuthUser();
    try {
      final data = await _client
          .from('users')
          .upsert(<String, dynamic>{
            'id': user.id,
            'full_name': fullName.trim(),
            'monthly_allowance': monthlyAllowance,
            'onboarding_completed': true,
          }, onConflict: 'id')
          .select()
          .single();
      return UserProfile.fromJson(data, email: user.email);
    } on PostgrestException catch (error) {
      throw ServiceException(
        _mapPostgrestError(
          error,
          'Gagal menyimpan profil pengguna: ${error.message}',
        ),
      );
    }
  }

  @override
  Future<void> resetDemoData() {
    throw const ServiceException(
      'Reset data demo hanya tersedia pada mode lokal.',
      statusCode: 400,
    );
  }

  @override
  Future<List<CategoryModel>> listCategories({TransactionType? type}) async {
    final user = _requireAuthUser();
    try {
      var query = _client.from('categories').select().eq('user_id', user.id);
      if (type != null) {
        query = query.eq('type', type.value);
      }
      final rows = await query
          .order('is_default', ascending: false)
          .order('name', ascending: true);
      return rows.map(CategoryModel.fromJson).toList();
    } on PostgrestException catch (error) {
      throw ServiceException(
        _mapPostgrestError(error, 'Gagal memuat daftar kategori.'),
      );
    }
  }

  @override
  Future<CategoryModel> createCategory({
    required String name,
    required TransactionType type,
  }) async {
    final user = _requireAuthUser();
    try {
      final data = await _client
          .from('categories')
          .insert(<String, dynamic>{
            'user_id': user.id,
            'name': name.trim(),
            'type': type.value,
            'is_default': false,
          })
          .select()
          .single();
      return CategoryModel.fromJson(data);
    } on PostgrestException catch (error) {
      if (error.code == '23505') {
        throw const ServiceException(
          'Kategori dengan nama dan jenis yang sama sudah ada.',
          statusCode: 409,
        );
      }
      throw const ServiceException('Gagal menambahkan kategori.');
    }
  }

  @override
  Future<void> deleteCategory(String categoryId) async {
    final user = _requireAuthUser();
    try {
      final existing = await _client
          .from('categories')
          .select('id, is_default')
          .eq('id', categoryId)
          .eq('user_id', user.id)
          .maybeSingle();
      if (existing == null) {
        throw const ServiceException(
          'Kategori tidak ditemukan.',
          statusCode: 404,
        );
      }
      if (existing['is_default'] == true) {
        throw const ServiceException(
          'Kategori bawaan tidak dapat dihapus.',
          statusCode: 409,
        );
      }
      await _client
          .from('categories')
          .delete()
          .eq('id', categoryId)
          .eq('user_id', user.id);
    } on PostgrestException catch (error) {
      if (error.code == '23503') {
        throw const ServiceException(
          'Kategori masih digunakan oleh transaksi atau budget dan tidak dapat dihapus.',
          statusCode: 409,
        );
      }
      throw const ServiceException('Gagal menghapus kategori.');
    }
  }

  Future<CategoryModel> _verifyOwnedCategory(
    String userId,
    String categoryId,
    TransactionType expectedType,
  ) async {
    final row = await _client
        .from('categories')
        .select()
        .eq('id', categoryId)
        .eq('user_id', userId)
        .maybeSingle();
    if (row == null) {
      throw const ServiceException(
        'Kategori tidak ditemukan pada akun Anda.',
        statusCode: 404,
      );
    }
    final category = CategoryModel.fromJson(row);
    if (category.type != expectedType) {
      throw ServiceException(
        expectedType == TransactionType.expense
            ? 'Budget hanya dapat dibuat untuk kategori pengeluaran.'
            : 'Jenis kategori tidak sesuai dengan jenis transaksi.',
        statusCode: 400,
      );
    }
    return category;
  }

  @override
  Future<({List<TransactionModel> transactions, TransactionSummary summary})>
  listTransactions(TransactionFilter filter) async {
    final user = _requireAuthUser();
    try {
      final categories = await listCategories();
      final catMap = <String, CategoryModel>{
        for (final cat in categories) cat.id: cat,
      };

      var query = _client.from('transactions').select().eq('user_id', user.id);
      if (filter.type != null) {
        query = query.eq('type', filter.type!.value);
      }
      if (filter.categoryId != null) {
        query = query.eq('category_id', filter.categoryId!);
      }
      if (filter.startDate != null) {
        query = query.gte('transaction_date', filter.startDate!);
      }
      if (filter.endDate != null) {
        query = query.lte('transaction_date', filter.endDate!);
      }

      final rows = await query
          .order('transaction_date', ascending: false)
          .order('created_at', ascending: false);

      var items = rows.map((row) {
        final catId = row['category_id'] as String?;
        final cat = catId != null ? catMap[catId] : null;
        return TransactionModel.fromJson(
          row,
          categoryName: cat?.name ?? 'Tanpa Kategori',
          categoryType: cat?.type,
        );
      }).toList();

      final q = filter.query?.trim().toLowerCase() ?? '';
      if (q.isNotEmpty) {
        items = items.where((tx) {
          return tx.description.toLowerCase().contains(q) ||
              tx.categoryName.toLowerCase().contains(q);
        }).toList();
      }

      final summary = summarizeTransactions(items);
      final limit = filter.limit;
      if (limit != null && items.length > limit) {
        items = items.sublist(0, limit);
      }
      return (transactions: items, summary: summary);
    } on PostgrestException catch (error) {
      throw ServiceException(
        _mapPostgrestError(error, 'Gagal memuat daftar transaksi.'),
      );
    }
  }

  @override
  Future<TransactionModel> createTransaction({
    required TransactionType type,
    required String categoryId,
    required double amount,
    required String description,
    required String transactionDate,
  }) async {
    final user = _requireAuthUser();
    try {
      final category = await _verifyOwnedCategory(user.id, categoryId, type);
      final data = await _client
          .from('transactions')
          .insert(<String, dynamic>{
            'user_id': user.id,
            'category_id': category.id,
            'amount': amount,
            'type': type.value,
            'description': description.trim(),
            'transaction_date': transactionDate,
          })
          .select()
          .single();
      return TransactionModel.fromJson(
        data,
        categoryName: category.name,
        categoryType: category.type,
      );
    } on ServiceException {
      rethrow;
    } on PostgrestException catch (_) {
      throw const ServiceException('Gagal menyimpan transaksi.');
    }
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
    final user = _requireAuthUser();
    try {
      final category = await _verifyOwnedCategory(user.id, categoryId, type);
      final data = await _client
          .from('transactions')
          .update(<String, dynamic>{
            'category_id': category.id,
            'amount': amount,
            'type': type.value,
            'description': description.trim(),
            'transaction_date': transactionDate,
          })
          .eq('id', id)
          .eq('user_id', user.id)
          .select()
          .maybeSingle();
      if (data == null) {
        throw const ServiceException(
          'Transaksi tidak ditemukan.',
          statusCode: 404,
        );
      }
      return TransactionModel.fromJson(
        data,
        categoryName: category.name,
        categoryType: category.type,
      );
    } on ServiceException {
      rethrow;
    } on PostgrestException catch (_) {
      throw const ServiceException('Gagal memperbarui transaksi.');
    }
  }

  @override
  Future<void> deleteTransaction(String id) async {
    final user = _requireAuthUser();
    try {
      final deleted = await _client
          .from('transactions')
          .delete()
          .eq('id', id)
          .eq('user_id', user.id)
          .select('id');
      if (deleted.isEmpty) {
        throw const ServiceException(
          'Transaksi tidak ditemukan.',
          statusCode: 404,
        );
      }
    } on ServiceException {
      rethrow;
    } on PostgrestException catch (_) {
      throw const ServiceException('Gagal menghapus transaksi.');
    }
  }

  @override
  Future<({List<BudgetUsageItem> items, BudgetOverviewSummary summary})>
  listBudgetsWithUsage(String? period) async {
    final user = _requireAuthUser();
    try {
      var budgetQuery = _client.from('budgets').select().eq('user_id', user.id);
      if (period != null && period.trim().isNotEmpty) {
        final range = getMonthDateRange(period.trim());
        if (range == null) {
          throw const ServiceException(
            'Format periode harus YYYY-MM yang valid.',
            statusCode: 400,
          );
        }
        budgetQuery = budgetQuery
            .lte('period_start', range.endDate)
            .gte('period_end', range.startDate);
      }

      final budgetRows = await budgetQuery;
      final cats = await listCategories(type: TransactionType.expense);
      final budgets = budgetRows.map(BudgetModel.fromJson).toList();
      if (budgets.isEmpty) {
        return calculateBudgetUsage(
          const <BudgetModel>[],
          const <TransactionModel>[],
          cats,
        );
      }

      var minStart = budgets.first.periodStart;
      var maxEnd = budgets.first.periodEnd;
      for (final b in budgets) {
        if (b.periodStart.compareTo(minStart) < 0) minStart = b.periodStart;
        if (b.periodEnd.compareTo(maxEnd) > 0) maxEnd = b.periodEnd;
      }

      final txRows = await _client
          .from('transactions')
          .select()
          .eq('user_id', user.id)
          .eq('type', 'expense')
          .gte('transaction_date', minStart)
          .lte('transaction_date', maxEnd);

      final txs = txRows.map(TransactionModel.fromJson).toList();
      return calculateBudgetUsage(budgets, txs, cats);
    } on ServiceException {
      rethrow;
    } on PostgrestException catch (error) {
      throw ServiceException(
        _mapPostgrestError(error, 'Gagal memuat daftar budget.'),
      );
    }
  }

  Future<BudgetUsageItem> _hydrateBudget(
    String userId,
    BudgetModel budget,
    CategoryModel category,
  ) async {
    final txRows = await _client
        .from('transactions')
        .select()
        .eq('user_id', userId)
        .eq('type', 'expense')
        .eq('category_id', budget.categoryId)
        .gte('transaction_date', budget.periodStart)
        .lte('transaction_date', budget.periodEnd);
    final txs = txRows.map(TransactionModel.fromJson).toList();
    return calculateBudgetUsage(
      <BudgetModel>[budget],
      txs,
      <CategoryModel>[category],
    ).items.first;
  }

  @override
  Future<BudgetUsageItem> createBudget({
    required String categoryId,
    required double limitAmount,
    required String periodStart,
    required String periodEnd,
  }) async {
    final user = _requireAuthUser();
    try {
      final category = await _verifyOwnedCategory(
        user.id,
        categoryId,
        TransactionType.expense,
      );
      final data = await _client
          .from('budgets')
          .insert(<String, dynamic>{
            'user_id': user.id,
            'category_id': category.id,
            'limit_amount': limitAmount,
            'period_start': periodStart,
            'period_end': periodEnd,
          })
          .select()
          .single();
      return await _hydrateBudget(
        user.id,
        BudgetModel.fromJson(data),
        category,
      );
    } on ServiceException {
      rethrow;
    } on PostgrestException catch (error) {
      if (error.code == '23505') {
        throw const ServiceException(
          'Budget untuk kategori dan periode ini sudah ada. '
          'Ubah budget yang sudah ada untuk memperbarui batasnya.',
          statusCode: 409,
        );
      }
      throw const ServiceException('Gagal menyimpan budget baru.');
    }
  }

  @override
  Future<BudgetUsageItem> updateBudget({
    required String id,
    required double limitAmount,
    required String periodStart,
    required String periodEnd,
  }) async {
    final user = _requireAuthUser();
    try {
      final existing = await _client
          .from('budgets')
          .select()
          .eq('id', id)
          .eq('user_id', user.id)
          .maybeSingle();
      if (existing == null) {
        throw const ServiceException(
          'Budget tidak ditemukan.',
          statusCode: 404,
        );
      }
      final categoryId = existing['category_id'] as String;
      final category = await _verifyOwnedCategory(
        user.id,
        categoryId,
        TransactionType.expense,
      );

      final data = await _client
          .from('budgets')
          .update(<String, dynamic>{
            'limit_amount': limitAmount,
            'period_start': periodStart,
            'period_end': periodEnd,
          })
          .eq('id', id)
          .eq('user_id', user.id)
          .select()
          .single();
      return await _hydrateBudget(
        user.id,
        BudgetModel.fromJson(data),
        category,
      );
    } on ServiceException {
      rethrow;
    } on PostgrestException catch (error) {
      if (error.code == '23505') {
        throw const ServiceException(
          'Sudah ada budget lain untuk kategori dan periode yang sama.',
          statusCode: 409,
        );
      }
      throw const ServiceException('Gagal memperbarui budget.');
    }
  }

  @override
  Future<void> deleteBudget(String id) async {
    final user = _requireAuthUser();
    try {
      final deleted = await _client
          .from('budgets')
          .delete()
          .eq('id', id)
          .eq('user_id', user.id)
          .select('id');
      if (deleted.isEmpty) {
        throw const ServiceException(
          'Budget tidak ditemukan.',
          statusCode: 404,
        );
      }
    } on ServiceException {
      rethrow;
    } on PostgrestException catch (_) {
      throw const ServiceException('Gagal menghapus budget.');
    }
  }

  @override
  Future<DashboardData> getDashboardSummary(String period) async {
    final user = _requireAuthUser();
    final range = getMonthDateRange(period);
    if (range == null) {
      throw const ServiceException(
        'Format periode harus YYYY-MM yang valid.',
        statusCode: 400,
      );
    }

    try {
      final profile = await _getOrCreateProfile(user);
      final categories = await listCategories();
      final catMap = <String, CategoryModel>{
        for (final cat in categories) cat.id: cat,
      };

      final budgetRows = await _client
          .from('budgets')
          .select()
          .eq('user_id', user.id)
          .lte('period_start', range.endDate)
          .gte('period_end', range.startDate);
      final budgets = budgetRows.map(BudgetModel.fromJson).toList();

      var minDate = range.startDate;
      var maxDate = range.endDate;
      for (final b in budgets) {
        if (b.periodStart.compareTo(minDate) < 0) minDate = b.periodStart;
        if (b.periodEnd.compareTo(maxDate) > 0) maxDate = b.periodEnd;
      }

      final txRows = await _client
          .from('transactions')
          .select()
          .eq('user_id', user.id)
          .gte('transaction_date', minDate)
          .lte('transaction_date', maxDate)
          .order('transaction_date', ascending: false)
          .order('created_at', ascending: false);

      final allTxs = txRows.map((row) {
        final catId = row['category_id'] as String?;
        final cat = catId != null ? catMap[catId] : null;
        return TransactionModel.fromJson(
          row,
          categoryName: cat?.name ?? 'Tanpa Kategori',
          categoryType: cat?.type,
        );
      }).toList();

      final periodTxs = allTxs.where((tx) {
        return tx.transactionDate.compareTo(range.startDate) >= 0 &&
            tx.transactionDate.compareTo(range.endDate) <= 0;
      }).toList();

      final summary = summarizeTransactions(periodTxs);
      final budgetResult = calculateBudgetUsage(budgets, allTxs, categories);
      final expenseBreakdown = calculateExpenseBreakdown(periodTxs, categories);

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
    } on ServiceException {
      rethrow;
    } on PostgrestException catch (error) {
      throw ServiceException(
        _mapPostgrestError(error, 'Gagal memuat ringkasan dashboard.'),
      );
    }
  }

  @override
  Future<AgentSession> createAgentSession(String instruction) async {
    final user = _requireAuthUser();
    try {
      final data = await _client
          .from('agent_sessions')
          .insert(<String, dynamic>{
            'user_id': user.id,
            'user_instruction': instruction.trim(),
            'status': 'running',
          })
          .select()
          .single();
      return AgentSession.fromJson(data);
    } on PostgrestException catch (_) {
      throw const ServiceException('Gagal memulai sesi SmartSpend AI.');
    }
  }

  @override
  Future<void> updateAgentSession({
    required String sessionId,
    required AgentSessionStatus status,
    required String response,
  }) async {
    final user = _requireAuthUser();
    try {
      await _client
          .from('agent_sessions')
          .update(<String, dynamic>{
            'status': status.value,
            'assistant_response': response,
          })
          .eq('id', sessionId)
          .eq('user_id', user.id);
    } on PostgrestException catch (_) {
      // Non-fatal logging update.
    }
  }

  @override
  Future<AgentAction> createPendingBudgetProposal({
    required String sessionId,
    required BudgetProposalPayload payload,
  }) async {
    final user = _requireAuthUser();
    try {
      final data = await _client
          .from('agent_actions')
          .insert(<String, dynamic>{
            'session_id': sessionId,
            'user_id': user.id,
            'action_type': 'propose_budget',
            'payload': payload.toJson(),
            'status': 'pending',
          })
          .select()
          .single();
      return AgentAction.fromJson(data);
    } on PostgrestException catch (_) {
      throw const ServiceException('Gagal menyimpan proposal budget.');
    }
  }

  @override
  Future<List<AgentAction>> listAgentActions({ActionStatus? status}) async {
    final user = _requireAuthUser();
    try {
      var query = _client.from('agent_actions').select().eq('user_id', user.id);
      if (status != null) {
        query = query.eq('status', status.value);
      }
      final rows = await query.order('created_at', ascending: false).limit(50);
      return rows.map(AgentAction.fromJson).toList();
    } on PostgrestException catch (error) {
      throw ServiceException(
        _mapPostgrestError(error, 'Gagal memuat daftar proposal Agent.'),
      );
    }
  }

  @override
  Future<AgentAction?> getAgentActionById(String id) async {
    final user = _requireAuthUser();
    try {
      final row = await _client
          .from('agent_actions')
          .select()
          .eq('id', id)
          .eq('user_id', user.id)
          .maybeSingle();
      if (row == null) {
        return null;
      }
      return AgentAction.fromJson(row);
    } on PostgrestException catch (_) {
      return null;
    }
  }

  @override
  Future<({AgentAction action, int appliedCount})> approveAgentBudgetAction(
    String actionId,
  ) async {
    final user = _requireAuthUser();
    try {
      final action = await getAgentActionById(actionId);
      if (action == null) {
        throw const ServiceException(
          'Proposal tidak ditemukan pada akun Anda.',
          statusCode: 404,
        );
      }
      if (action.status != ActionStatus.pending ||
          !canTransitionActionStatus(action.status, ActionStatus.approved)) {
        throw ServiceException(
          'Proposal sudah berstatus "${action.status.value}" dan tidak dapat dijalankan ulang.',
          statusCode: 409,
          code: 'ALREADY_PROCESSED',
        );
      }

      // Revalidate ownership & budget snapshot before calling atomic RPC.
      final expenseCats = await listCategories(type: TransactionType.expense);
      final validExpenseIds = expenseCats.map((c) => c.id).toSet();

      final currentBudgetRows = await _client
          .from('budgets')
          .select('category_id, limit_amount')
          .eq('user_id', user.id)
          .eq('period_start', action.payload.periodStart)
          .eq('period_end', action.payload.periodEnd);

      final currentLimits = <String, double>{
        for (final row in currentBudgetRows)
          row['category_id'] as String: parseNumeric(row['limit_amount']),
      };

      final staleCheck = isProposalStale(
        payload: action.payload,
        createdAt: action.createdAt,
        currentBudgetsByCategory: currentLimits,
        validExpenseCategoryIds: validExpenseIds,
      );
      if (staleCheck.stale) {
        throw ServiceException(
          staleCheck.reason ??
              'Proposal sudah usang. Silakan susun ulang proposal.',
          statusCode: 409,
          code: 'STALE_PROPOSAL',
        );
      }

      final rpcResult = await _client.rpc<Map<String, dynamic>>(
        'approve_and_apply_budget_action',
        params: <String, dynamic>{'p_action_id': actionId},
      );
      final actionJson = rpcResult['action'] as Map<String, dynamic>;
      final appliedCount = (rpcResult['applied_count'] as num?)?.toInt() ?? 0;

      return (
        action: AgentAction.fromJson(actionJson),
        appliedCount: appliedCount,
      );
    } on ServiceException {
      rethrow;
    } on PostgrestException catch (error) {
      if (error.code == '55000') {
        throw const ServiceException(
          'Proposal sudah diproses sebelumnya dan tidak dijalankan dua kali.',
          statusCode: 409,
          code: 'ALREADY_PROCESSED',
        );
      }
      if (error.code == '42501') {
        throw const ServiceException(
          'Kategori pada proposal tidak valid atau bukan milik Anda.',
          statusCode: 403,
        );
      }
      throw ServiceException(
        'Gagal menerapkan proposal budget: ${error.message}',
      );
    }
  }

  @override
  Future<AgentAction> rejectAgentBudgetAction(String actionId) async {
    final user = _requireAuthUser();
    try {
      final action = await getAgentActionById(actionId);
      if (action == null) {
        throw const ServiceException(
          'Proposal tidak ditemukan pada akun Anda.',
          statusCode: 404,
        );
      }
      if (action.status != ActionStatus.pending ||
          !canTransitionActionStatus(action.status, ActionStatus.rejected)) {
        throw ServiceException(
          'Proposal sudah berstatus "${action.status.value}" dan tidak dapat ditolak.',
          statusCode: 409,
          code: 'ALREADY_PROCESSED',
        );
      }

      final updated = await _client
          .from('agent_actions')
          .update(<String, dynamic>{'status': 'rejected'})
          .eq('id', actionId)
          .eq('user_id', user.id)
          .eq('status', 'pending')
          .select()
          .single();
      return AgentAction.fromJson(updated);
    } on ServiceException {
      rethrow;
    } on PostgrestException catch (_) {
      throw const ServiceException('Gagal menolak proposal.');
    }
  }

  String _mapPostgrestError(PostgrestException error, String fallback) {
    if (error.code == 'PGRST205') {
      return 'Tabel database SmartSpend belum ditemukan di Supabase (PGRST205). '
          'Jalankan file supabase/migrations/20261224000001_initial_schema.sql '
          'di SQL Editor Supabase terlebih dahulu.';
    }
    return fallback;
  }

  String _mapAuthError(String message) {
    final lower = message.toLowerCase();
    if (lower.contains('invalid login credentials')) {
      return 'Email atau kata sandi tidak cocok.';
    }
    if (lower.contains('email not confirmed')) {
      return 'Email belum diverifikasi. Periksa kotak masuk Anda.';
    }
    if (lower.contains('already registered') ||
        lower.contains('user already exists')) {
      return 'Email sudah terdaftar. Silakan masuk dengan akun tersebut.';
    }
    return message;
  }
}
