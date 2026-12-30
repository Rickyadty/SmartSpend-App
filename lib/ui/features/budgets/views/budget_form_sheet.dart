import 'package:material_ui/material_ui.dart';

import '../../../../domain/models/budget.dart';
import '../../../../domain/models/category.dart';
import '../../../../domain/utils/currency.dart';
import '../../../../domain/utils/date_utils.dart';
import '../../../../domain/validations/validators.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/neu_widgets.dart';

Future<void> showBudgetFormSheet({
  required BuildContext context,
  required List<CategoryModel> expenseCategories,
  required String defaultPeriod,
  required Future<String?> Function({
    required String categoryId,
    required double limitAmount,
    required String periodStart,
    required String periodEnd,
  })
  onSave,
  BudgetUsageItem? existing,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: AppColors.bg,
    builder: (ctx) => _BudgetFormSheet(
      expenseCategories: expenseCategories,
      defaultPeriod: defaultPeriod,
      existing: existing,
      onSave: onSave,
    ),
  );
}

class _BudgetFormSheet extends StatefulWidget {
  const _BudgetFormSheet({
    required this.expenseCategories,
    required this.defaultPeriod,
    required this.onSave,
    this.existing,
  });

  final List<CategoryModel> expenseCategories;
  final String defaultPeriod;
  final BudgetUsageItem? existing;
  final Future<String?> Function({
    required String categoryId,
    required double limitAmount,
    required String periodStart,
    required String periodEnd,
  })
  onSave;

  @override
  State<_BudgetFormSheet> createState() => _BudgetFormSheetState();
}

class _BudgetFormSheetState extends State<_BudgetFormSheet> {
  String? _categoryId;
  late final TextEditingController _limitCtrl;
  late final TextEditingController _startCtrl;
  late final TextEditingController _endCtrl;

  String? _categoryError;
  String? _limitError;
  String? _dateError;
  String? _serverError;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final ex = widget.existing;
    final range =
        getMonthDateRange(widget.defaultPeriod) ??
        getMonthDateRange(getCurrentMonthValue())!;
    _categoryId =
        ex?.categoryId ??
        (widget.expenseCategories.isNotEmpty
            ? widget.expenseCategories.first.id
            : null);
    _limitCtrl = TextEditingController(
      text: ex != null ? ex.limitAmount.round().toString() : '',
    );
    _startCtrl = TextEditingController(
      text: ex?.periodStart ?? range.startDate,
    );
    _endCtrl = TextEditingController(text: ex?.periodEnd ?? range.endDate);
  }

  @override
  void dispose() {
    _limitCtrl.dispose();
    _startCtrl.dispose();
    _endCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate(TextEditingController ctrl) async {
    final initial = parseIsoDate(ctrl.text) ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null) {
      setState(() => ctrl.text = formatIsoDate(picked));
    }
  }

  Future<void> _submit() async {
    final catErr = _categoryId == null ? 'Pilih kategori pengeluaran.' : null;
    final limitErr = Validators.validatePositiveAmount(
      _limitCtrl.text,
      label: 'Batas budget',
    );
    final dateErr = Validators.validateDateRange(
      _startCtrl.text.trim(),
      _endCtrl.text.trim(),
    );

    setState(() {
      _categoryError = catErr;
      _limitError = limitErr;
      _dateError = dateErr;
      _serverError = null;
    });

    if (catErr != null || limitErr != null || dateErr != null) {
      return;
    }

    final limitAmount = parseRupiahInput(_limitCtrl.text)!;
    setState(() => _saving = true);
    final error = await widget.onSave(
      categoryId: _categoryId!,
      limitAmount: limitAmount,
      periodStart: _startCtrl.text.trim(),
      periodEnd: _endCtrl.text.trim(),
    );
    if (!mounted) return;
    if (error != null) {
      setState(() {
        _saving = false;
        _serverError = error;
      });
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final isEdit = widget.existing != null;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 14, 20, bottomInset + 24),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              isEdit ? 'Ubah Budget Kategori' : 'Tambah Budget Kategori',
              style: const TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColors.text,
              ),
            ),
            if (_serverError != null) ...<Widget>[
              const SizedBox(height: 12),
              ErrorBanner(message: _serverError!),
            ],
            const SizedBox(height: 14),
            const Text(
              'Kategori Pengeluaran',
              style: TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: AppColors.text,
              ),
            ),
            const SizedBox(height: 6),
            DropdownButtonFormField<String>(
              isExpanded: true,
              initialValue:
                  widget.expenseCategories.any((c) => c.id == _categoryId)
                  ? _categoryId
                  : null,
              decoration: InputDecoration(errorText: _categoryError),
              dropdownColor: AppColors.bg,
              items: widget.expenseCategories
                  .map(
                    (c) => DropdownMenuItem<String>(
                      value: c.id,
                      child: Text(c.name, overflow: TextOverflow.ellipsis),
                    ),
                  )
                  .toList(),
              onChanged: isEdit
                  ? null
                  : (val) => setState(() => _categoryId = val),
            ),
            const SizedBox(height: 14),
            NeuTextField(
              label: 'Batas Budget (Rupiah)',
              controller: _limitCtrl,
              hintText: '600000',
              prefixText: 'Rp ',
              errorText: _limitError,
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 14),
            Row(
              children: <Widget>[
                Expanded(
                  child: NeuTextField(
                    label: 'Tanggal Mulai',
                    controller: _startCtrl,
                    readOnly: true,
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.calendar_today_rounded, size: 17),
                      onPressed: () => _pickDate(_startCtrl),
                    ),
                    onTap: () => _pickDate(_startCtrl),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: NeuTextField(
                    label: 'Tanggal Akhir',
                    controller: _endCtrl,
                    readOnly: true,
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.calendar_today_rounded, size: 17),
                      onPressed: () => _pickDate(_endCtrl),
                    ),
                    onTap: () => _pickDate(_endCtrl),
                  ),
                ),
              ],
            ),
            if (_dateError != null) ...<Widget>[
              const SizedBox(height: 6),
              Text(
                _dateError!,
                style: const TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 12,
                  color: AppColors.danger,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
            const SizedBox(height: 20),
            Row(
              children: <Widget>[
                Expanded(
                  child: NeuButton(
                    label: 'Batal',
                    variant: NeuButtonVariant.secondary,
                    onPressed: _saving
                        ? null
                        : () => Navigator.of(context).pop(),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: NeuButton(
                    label: isEdit ? 'Perbarui' : 'Simpan',
                    isLoading: _saving,
                    onPressed: _submit,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
