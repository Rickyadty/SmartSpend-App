import 'package:material_ui/material_ui.dart';

import '../../../../domain/models/category.dart';
import '../../../../domain/models/enums.dart';
import '../../../../domain/models/transaction.dart';
import '../../../../domain/utils/currency.dart';
import '../../../../domain/utils/date_utils.dart';
import '../../../../domain/validations/validators.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/neu_widgets.dart';

Future<void> showTransactionFormSheet({
  required BuildContext context,
  required List<CategoryModel> categories,
  required Future<String?> Function({
    required TransactionType type,
    required String categoryId,
    required double amount,
    required String description,
    required String transactionDate,
  })
  onSave,
  TransactionModel? existing,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: AppColors.bg,
    builder: (ctx) {
      return _TransactionFormSheet(
        categories: categories,
        existing: existing,
        onSave: onSave,
      );
    },
  );
}

class _TransactionFormSheet extends StatefulWidget {
  const _TransactionFormSheet({
    required this.categories,
    required this.onSave,
    this.existing,
  });

  final List<CategoryModel> categories;
  final TransactionModel? existing;
  final Future<String?> Function({
    required TransactionType type,
    required String categoryId,
    required double amount,
    required String description,
    required String transactionDate,
  })
  onSave;

  @override
  State<_TransactionFormSheet> createState() => _TransactionFormSheetState();
}

class _TransactionFormSheetState extends State<_TransactionFormSheet> {
  late TransactionType _type;
  String? _selectedCategoryId;
  late final TextEditingController _amountCtrl;
  late final TextEditingController _descCtrl;
  late final TextEditingController _dateCtrl;

  String? _amountError;
  String? _categoryError;
  String? _descError;
  String? _dateError;
  String? _serverError;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final ex = widget.existing;
    _type = ex?.type ?? TransactionType.expense;
    _selectedCategoryId = ex?.categoryId;
    _amountCtrl = TextEditingController(
      text: ex != null ? ex.amount.round().toString() : '',
    );
    _descCtrl = TextEditingController(text: ex?.description ?? '');
    _dateCtrl = TextEditingController(
      text: ex?.transactionDate ?? getTodayIsoDate(),
    );
    _ensureCategoryMatchesType();
  }

  void _ensureCategoryMatchesType() {
    final matching = widget.categories.where((c) => c.type == _type).toList();
    if (matching.isEmpty) {
      _selectedCategoryId = null;
      return;
    }
    if (_selectedCategoryId == null ||
        !matching.any((c) => c.id == _selectedCategoryId)) {
      _selectedCategoryId = matching.first.id;
    }
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _descCtrl.dispose();
    _dateCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final initial = parseIsoDate(_dateCtrl.text) ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null) {
      setState(() => _dateCtrl.text = formatIsoDate(picked));
    }
  }

  Future<void> _submit() async {
    final amountErr = Validators.validatePositiveAmount(_amountCtrl.text);
    final descErr = Validators.validateDescription(_descCtrl.text);
    final dateErr = Validators.validateIsoDate(_dateCtrl.text);
    final catErr = _selectedCategoryId == null
        ? 'Pilih kategori yang valid.'
        : null;

    setState(() {
      _amountError = amountErr;
      _descError = descErr;
      _dateError = dateErr;
      _categoryError = catErr;
      _serverError = null;
    });

    if (amountErr != null ||
        descErr != null ||
        dateErr != null ||
        catErr != null) {
      return;
    }

    final amount = parseRupiahInput(_amountCtrl.text)!;
    setState(() => _saving = true);
    final error = await widget.onSave(
      type: _type,
      categoryId: _selectedCategoryId!,
      amount: amount,
      description: _descCtrl.text.trim(),
      transactionDate: _dateCtrl.text.trim(),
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
    final matchingCats = widget.categories
        .where((c) => c.type == _type)
        .toList();
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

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
              widget.existing == null ? 'Tambah Transaksi' : 'Ubah Transaksi',
              style: const TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColors.text,
              ),
            ),
            const SizedBox(height: 14),
            // Type segmented toggle
            NeuInsetContainer(
              padding: const EdgeInsets.all(4),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: _TypeOption(
                      label: 'Pengeluaran',
                      selected: _type == TransactionType.expense,
                      activeColor: AppColors.danger,
                      onTap: () => setState(() {
                        _type = TransactionType.expense;
                        _ensureCategoryMatchesType();
                      }),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: _TypeOption(
                      label: 'Pemasukan',
                      selected: _type == TransactionType.income,
                      activeColor: AppColors.success,
                      onTap: () => setState(() {
                        _type = TransactionType.income;
                        _ensureCategoryMatchesType();
                      }),
                    ),
                  ),
                ],
              ),
            ),
            if (_serverError != null) ...<Widget>[
              const SizedBox(height: 12),
              ErrorBanner(message: _serverError!),
            ],
            const SizedBox(height: 14),
            const Text(
              'Kategori',
              style: TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: AppColors.text,
              ),
            ),
            const SizedBox(height: 6),
            DropdownButtonFormField<String>(
              key: ValueKey<String>('cat-${_type.value}-$_selectedCategoryId'),
              isExpanded: true,
              initialValue: matchingCats.any((c) => c.id == _selectedCategoryId)
                  ? _selectedCategoryId
                  : null,
              decoration: InputDecoration(errorText: _categoryError),
              dropdownColor: AppColors.bg,
              items: matchingCats
                  .map(
                    (c) => DropdownMenuItem<String>(
                      value: c.id,
                      child: Text(c.name, overflow: TextOverflow.ellipsis),
                    ),
                  )
                  .toList(),
              onChanged: (val) => setState(() => _selectedCategoryId = val),
            ),
            const SizedBox(height: 14),
            NeuTextField(
              label: 'Nominal (Rupiah)',
              controller: _amountCtrl,
              hintText: '50000',
              prefixText: 'Rp ',
              errorText: _amountError,
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 14),
            NeuTextField(
              label: 'Tanggal Transaksi',
              controller: _dateCtrl,
              readOnly: true,
              errorText: _dateError,
              suffixIcon: IconButton(
                icon: const Icon(Icons.calendar_today_rounded, size: 18),
                onPressed: _pickDate,
              ),
              onTap: _pickDate,
            ),
            const SizedBox(height: 14),
            NeuTextField(
              label: 'Catatan (opsional)',
              controller: _descCtrl,
              hintText: 'Contoh: Makan siang di kantin',
              errorText: _descError,
              maxLines: 2,
            ),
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
                    label: widget.existing == null ? 'Simpan' : 'Perbarui',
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

class _TypeOption extends StatelessWidget {
  const _TypeOption({
    required this.label,
    required this.selected,
    required this.activeColor,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color activeColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          alignment: Alignment.center,
          decoration: selected
              ? BoxDecoration(
                  color: AppColors.bg,
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: AppColors.raisedSm,
                  border: Border.all(color: activeColor),
                )
              : null,
          child: Text(
            label,
            style: TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: selected ? activeColor : AppColors.textMuted,
            ),
          ),
        ),
      ),
    );
  }
}
