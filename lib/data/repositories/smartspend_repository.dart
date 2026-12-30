import '../../domain/models/agent_models.dart';
import '../../domain/models/budget.dart';
import '../../domain/models/category.dart';
import '../../domain/models/dashboard_data.dart';
import '../../domain/models/enums.dart';
import '../../domain/models/transaction.dart';
import '../../domain/models/user_profile.dart';

/// Single source of truth contract implemented by Local and Supabase backends.
abstract class SmartSpendRepository {
  bool get isCloudMode;

  Future<UserProfile?> getCurrentUserProfile();

  Future<UserProfile> signIn({required String email, required String password});

  Future<UserProfile> signUp({
    required String fullName,
    required String email,
    required String password,
  });

  Future<UserProfile> signInDemo();

  Future<void> signOut();

  Future<UserProfile> updateProfile({
    required String fullName,
    required double monthlyAllowance,
  });

  Future<void> resetDemoData();

  Future<List<CategoryModel>> listCategories({TransactionType? type});

  Future<CategoryModel> createCategory({
    required String name,
    required TransactionType type,
  });

  Future<void> deleteCategory(String categoryId);

  Future<({List<TransactionModel> transactions, TransactionSummary summary})>
  listTransactions(TransactionFilter filter);

  Future<TransactionModel> createTransaction({
    required TransactionType type,
    required String categoryId,
    required double amount,
    required String description,
    required String transactionDate,
  });

  Future<TransactionModel> updateTransaction({
    required String id,
    required TransactionType type,
    required String categoryId,
    required double amount,
    required String description,
    required String transactionDate,
  });

  Future<void> deleteTransaction(String id);

  Future<({List<BudgetUsageItem> items, BudgetOverviewSummary summary})>
  listBudgetsWithUsage(String? period);

  Future<BudgetUsageItem> createBudget({
    required String categoryId,
    required double limitAmount,
    required String periodStart,
    required String periodEnd,
  });

  Future<BudgetUsageItem> updateBudget({
    required String id,
    required double limitAmount,
    required String periodStart,
    required String periodEnd,
  });

  Future<void> deleteBudget(String id);

  Future<DashboardData> getDashboardSummary(String period);

  Future<AgentSession> createAgentSession(String instruction);

  Future<void> updateAgentSession({
    required String sessionId,
    required AgentSessionStatus status,
    required String response,
  });

  Future<AgentAction> createPendingBudgetProposal({
    required String sessionId,
    required BudgetProposalPayload payload,
  });

  Future<List<AgentAction>> listAgentActions({ActionStatus? status});

  Future<AgentAction?> getAgentActionById(String id);

  Future<({AgentAction action, int appliedCount})> approveAgentBudgetAction(
    String actionId,
  );

  Future<AgentAction> rejectAgentBudgetAction(String actionId);
}
