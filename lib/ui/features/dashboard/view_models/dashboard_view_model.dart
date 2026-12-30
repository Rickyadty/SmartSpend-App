import 'package:flutter/foundation.dart';

import '../../../../data/repositories/service_exception.dart';
import '../../../../data/repositories/smartspend_repository.dart';
import '../../../../domain/models/dashboard_data.dart';
import '../../../../domain/utils/date_utils.dart';

class DashboardViewModel extends ChangeNotifier {
  DashboardViewModel({required this._repository})
    : _period = getCurrentMonthValue();

  final SmartSpendRepository _repository;

  String _period;
  String get period => _period;

  DashboardData? _data;
  DashboardData? get data => _data;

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
      _data = await _repository.getDashboardSummary(_period);
    } on ServiceException catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      _errorMessage = 'Gagal memuat ringkasan dashboard.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void clear() {
    _data = null;
    _errorMessage = null;
    _period = getCurrentMonthValue();
    notifyListeners();
  }
}
