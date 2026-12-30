import 'package:material_ui/material_ui.dart';

import '../../../../domain/models/enums.dart';
import '../../../../domain/validations/validators.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/neu_widgets.dart';
import '../view_models/transactions_view_model.dart';

Future<void> showCategoryManagerSheet({
  required BuildContext context,
  required TransactionsViewModel viewModel,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: AppColors.bg,
    builder: (ctx) => _CategoryManagerSheet(viewModel: viewModel),
  );
}

class _CategoryManagerSheet extends StatefulWidget {
  const _CategoryManagerSheet({required this.viewModel});

  final TransactionsViewModel viewModel;

  @override
  State<_CategoryManagerSheet> createState() => _CategoryManagerSheetState();
}

class _CategoryManagerSheetState extends State<_CategoryManagerSheet> {
  final _nameCtrl = TextEditingController();
  TransactionType _newType = TransactionType.expense;
  String? _nameError;
  String? _actionError;
  bool _adding = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _addCategory() async {
    final err = Validators.validateCategoryName(_nameCtrl.text);
    setState(() {
      _nameError = err;
      _actionError = null;
    });
    if (err != null) return;

    setState(() => _adding = true);
    final res = await widget.viewModel.createCategory(
      name: _nameCtrl.text.trim(),
      type: _newType,
    );
    if (!mounted) return;
    setState(() {
      _adding = false;
      if (res != null) {
        _actionError = res;
      } else {
        _nameCtrl.clear();
      }
    });
  }

  Future<void> _deleteCategory(String id) async {
    setState(() => _actionError = null);
    final res = await widget.viewModel.deleteCategory(id);
    if (!mounted) return;
    if (res != null) {
      setState(() => _actionError = res);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.78,
      minChildSize: 0.5,
      maxChildSize: 0.92,
      builder: (ctx, scrollCtrl) {
        return ListenableBuilder(
          listenable: widget.viewModel,
          builder: (context, _) {
            final expenseCats = widget.viewModel.categories
                .where((c) => c.type == TransactionType.expense)
                .toList();
            final incomeCats = widget.viewModel.categories
                .where((c) => c.type == TransactionType.income)
                .toList();

            return Padding(
              padding: EdgeInsets.fromLTRB(20, 14, 20, bottomInset + 18),
              child: ListView(
                controller: scrollCtrl,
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
                  Row(
                    children: <Widget>[
                      const Expanded(
                        child: Text(
                          'Kelola Kategori',
                          style: TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: AppColors.text,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  NeuCard(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        const Text(
                          'Tambah Kategori Baru',
                          style: TextStyle(
                            fontFamily: AppTheme.fontFamily,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.text,
                          ),
                        ),
                        const SizedBox(height: 10),
                        NeuTextField(
                          label: 'Nama Kategori',
                          controller: _nameCtrl,
                          hintText: 'Contoh: Langganan Software',
                          errorText: _nameError,
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: <Widget>[
                            ChoiceChip(
                              label: const Text('Pengeluaran'),
                              selected: _newType == TransactionType.expense,
                              onSelected: (_) => setState(
                                () => _newType = TransactionType.expense,
                              ),
                            ),
                            ChoiceChip(
                              label: const Text('Pemasukan'),
                              selected: _newType == TransactionType.income,
                              onSelected: (_) => setState(
                                () => _newType = TransactionType.income,
                              ),
                            ),
                            NeuButton(
                              label: 'Tambah',
                              size: NeuButtonSize.sm,
                              isLoading: _adding,
                              onPressed: _addCategory,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (_actionError != null) ...<Widget>[
                    const SizedBox(height: 12),
                    ErrorBanner(message: _actionError!),
                  ],
                  const SizedBox(height: 18),
                  const Text(
                    'Kategori Pengeluaran',
                    style: TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.text,
                    ),
                  ),
                  const SizedBox(height: 8),
                  for (final cat in expenseCats)
                    _CategoryRow(
                      name: cat.name,
                      isDefault: cat.isDefault,
                      onDelete: cat.isDefault
                          ? null
                          : () => _deleteCategory(cat.id),
                    ),
                  const SizedBox(height: 16),
                  const Text(
                    'Kategori Pemasukan',
                    style: TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.text,
                    ),
                  ),
                  const SizedBox(height: 8),
                  for (final cat in incomeCats)
                    _CategoryRow(
                      name: cat.name,
                      isDefault: cat.isDefault,
                      onDelete: cat.isDefault
                          ? null
                          : () => _deleteCategory(cat.id),
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _CategoryRow extends StatelessWidget {
  const _CategoryRow({
    required this.name,
    required this.isDefault,
    this.onDelete,
  });

  final String name;
  final bool isDefault;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: NeuRaisedSmall(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Text(
                name,
                style: const TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.text,
                ),
              ),
            ),
            if (isDefault)
              const StatusBadge(
                label: 'Bawaan',
                variant: StatusBadgeVariant.neutral,
                compact: true,
              )
            else
              NeuIconButton(
                icon: Icons.delete_outline_rounded,
                tooltip: 'Hapus kategori $name',
                color: AppColors.danger,
                size: 36,
                onPressed: onDelete,
              ),
          ],
        ),
      ),
    );
  }
}
