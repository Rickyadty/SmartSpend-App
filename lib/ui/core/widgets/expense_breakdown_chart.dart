import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../domain/models/budget.dart';
import '../../../domain/utils/currency.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'neu_widgets.dart';

class ExpenseBreakdownChart extends StatefulWidget {
  const ExpenseBreakdownChart({super.key, required this.items});

  final List<CategoryExpenseBreakdownItem> items;

  @override
  State<ExpenseBreakdownChart> createState() => _ExpenseBreakdownChartState();
}

class _ExpenseBreakdownChartState extends State<ExpenseBreakdownChart> {
  String? _selectedCategoryId;

  @override
  Widget build(BuildContext context) {
    final items = widget.items;
    if (items.isEmpty) {
      return const EmptyStateBox(
        icon: Icons.bar_chart_rounded,
        message: 'Belum ada pengeluaran pada periode ini.',
      );
    }

    final maxAmount = items.fold<double>(
      0,
      (prev, item) => math.max(prev, item.totalAmount),
    );
    final safeMax = maxAmount <= 0 ? 1.0 : maxAmount;

    CategoryExpenseBreakdownItem? selectedItem;
    if (_selectedCategoryId != null) {
      for (final item in items) {
        if (item.categoryId == _selectedCategoryId) {
          selectedItem = item;
          break;
        }
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (selectedItem != null) ...<Widget>[
          NeuRaisedSmall(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            borderColor: AppColors.border,
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    '${selectedItem.categoryName}: '
                    '${formatRupiah(selectedItem.totalAmount)} '
                    '(${formatPercentId(selectedItem.percentage)})',
                    style: AppTheme.tabularStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                InkWell(
                  onTap: () => setState(() => _selectedCategoryId = null),
                  child: const Icon(
                    Icons.close_rounded,
                    size: 16,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        Semantics(
          label: 'Grafik batang pengeluaran per kategori dalam Rupiah',
          child: Column(
            children: <Widget>[
              for (final item in items)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => setState(() {
                      _selectedCategoryId =
                          _selectedCategoryId == item.categoryId
                          ? null
                          : item.categoryId;
                    }),
                    child: Row(
                      children: <Widget>[
                        SizedBox(
                          width: 108,
                          child: Text(
                            item.categoryName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: AppTheme.fontFamily,
                              fontSize: 12.5,
                              fontWeight: _selectedCategoryId == item.categoryId
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: AppColors.text,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Stack(
                            alignment: Alignment.centerLeft,
                            children: <Widget>[
                              CustomPaint(
                                size: const Size(double.infinity, 24),
                                painter: _DashedGridPainter(),
                              ),
                              TweenAnimationBuilder<double>(
                                tween: Tween<double>(
                                  begin: 0,
                                  end: (item.totalAmount / safeMax).clamp(
                                    0.0,
                                    1.0,
                                  ),
                                ),
                                duration: const Duration(milliseconds: 480),
                                curve: Curves.easeOutCubic,
                                builder: (context, factor, _) {
                                  return FractionallySizedBox(
                                    widthFactor: factor,
                                    child: Container(
                                      height: 22,
                                      decoration: BoxDecoration(
                                        color:
                                            _selectedCategoryId ==
                                                item.categoryId
                                            ? const Color(0xFF1A3A7A)
                                            : AppColors.text,
                                        borderRadius:
                                            const BorderRadius.horizontal(
                                              right: Radius.circular(8),
                                            ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        SizedBox(
                          width: 52,
                          child: Text(
                            formatAxisCompact(item.totalAmount),
                            textAlign: TextAlign.right,
                            style: AppTheme.tabularStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Padding(
          padding: const EdgeInsets.only(left: 116, right: 60),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Text(
                '0',
                style: AppTheme.tabularStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textMuted,
                ),
              ),
              Text(
                formatAxisCompact(safeMax / 2),
                style: AppTheme.tabularStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textMuted,
                ),
              ),
              Text(
                formatAxisCompact(safeMax),
                style: AppTheme.tabularStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const Divider(color: AppColors.divider, height: 1),
        const SizedBox(height: 14),
        const Text(
          'Ringkasan Pengeluaran per Kategori',
          style: TextStyle(
            fontFamily: AppTheme.fontFamily,
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: AppColors.text,
          ),
        ),
        const SizedBox(height: 8),
        for (final item in items)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: RichText(
                    overflow: TextOverflow.ellipsis,
                    text: TextSpan(
                      style: const TextStyle(
                        fontFamily: AppTheme.fontFamily,
                        fontSize: 13.5,
                        color: AppColors.text,
                      ),
                      children: <TextSpan>[
                        TextSpan(
                          text: item.categoryName,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        TextSpan(
                          text: ' (${item.transactionCount} transaksi)',
                          style: const TextStyle(color: AppColors.textMuted),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${formatRupiah(item.totalAmount)} (${formatPercentId(item.percentage)})',
                  style: AppTheme.tabularStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _DashedGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.divider
      ..strokeWidth = 1;

    for (final fraction in const <double>[0.0, 0.5, 1.0]) {
      final x = size.width * fraction;
      var y = 0.0;
      while (y < size.height) {
        canvas.drawLine(
          Offset(x, y),
          Offset(x, math.min(y + 3, size.height)),
          paint,
        );
        y += 6;
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
