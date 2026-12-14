import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../app/theme/app_typography.dart';
import '../../../core/money/money.dart';
import '../../../core/time/business_date.dart';

String calendarMoney(int minor, String currency) =>
    decimalMoney(minor, currency);

// Show only exact amounts. If the number cannot fit even without trailing
// decimal zeros, show its direction and leave the full value on selection.
String _cellLabel(
  BuildContext context,
  String value,
  String sign,
  double width,
) {
  final painter = TextPainter(
    textDirection: TextDirection.ltr,
    textScaler: MediaQuery.textScalerOf(context),
    maxLines: 1,
  );
  final style = DefaultTextStyle.of(context).style
      .merge(AppTypography.calendarAmount);
  try {
    final compact = value.contains('.')
        ? value.replaceFirst(RegExp(r'\.?0+$'), '')
        : value;
    for (final label in {value, compact}) {
      painter.text = TextSpan(text: '$sign$label', style: style);
      painter.layout();
      if (painter.width <= width) return '$sign$label';
    }
    return sign;
  } finally {
    painter.dispose();
  }
}

class LedgerCalendar extends StatelessWidget {
  const LedgerCalendar({
    super.key,
    required this.month,
    required this.currency,
    required this.daily,
    required this.selected,
    required this.onSelected,
  });
  final DateTime month;
  final String currency;
  final Map<String, Map<String, int>> daily;
  final String? selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final scaler = MediaQuery.textScalerOf(context);
    final offset = month.weekday - 1;
    final count = DateTime(month.year, month.month + 1, 0).day;
    final maximum = daily.values.fold<int>(
      0,
      (v, d) => math.max(v, ((d['income'] ?? 0) - (d['expense'] ?? 0)).abs()),
    );
    final todayKey = dateKey(DateTime.now());
    return LayoutBuilder(
      builder: (context, constraints) {
        final side = constraints.maxWidth / 7;
        // Keep text at the system size. Disclose fewer rows when it cannot fit;
        // the selected date and tooltip always retain exact income and expense.
        final dateHeight = scaler.scale(13) * 1.2;
        final amountHeight = scaler.scale(10) * 1.2;
        final inset = ((side - dateHeight - 4) / 2).clamp(0.0, 4.0);
        final available = side - 4 - 2 * inset;
        final showBoth = dateHeight + amountHeight * 2 <= available;
        final showNet = dateHeight + amountHeight <= available;
        Widget buildDay(int index) {
          if (index < offset || index >= offset + count) {
            return const SizedBox.shrink();
          }
          final date = dateKey(
            DateTime(month.year, month.month, index - offset + 1),
          );
          final inc = daily[date]?['income'] ?? 0,
              out = daily[date]?['expense'] ?? 0;
          final net = inc - out;
          final today = date == todayKey;
          final incomeColor = calendarIncomeColor(colors.brightness);
          final expenseColor = calendarExpenseColor(colors.brightness);
          final direction = net == 0
              ? colors.onSurface
              : net < 0
              ? expenseColor
              : incomeColor;
          final description =
              '$date${today ? '，今天' : ''}，$currency，收入 ${decimalMoney(inc, currency)}，支出 ${decimalMoney(out, currency)}，净额 ${decimalMoney(net, currency)}';
          Widget amount(int value, String sign, Color color) => Text(
            _cellLabel(
              context,
              calendarMoney(value, currency),
              sign,
              side - 10,
            ),
            softWrap: false,
            maxLines: 1,
            overflow: TextOverflow.clip,
            textAlign: TextAlign.center,
            style: AppTypography.calendarAmount.copyWith(color: color),
          );
          return Semantics(
            key: ValueKey('calendar-$date'),
            label: description,
            selected: selected == date,
            button: true,
            onTap: () => onSelected(date),
            excludeSemantics: true,
            child: Tooltip(
              message: description,
              child: InkWell(
                onTap: () => onSelected(date),
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  margin: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    color: calendarHeatColor(colors, inc, out, maximum),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  foregroundDecoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: selected == date
                          ? colors.primary
                          : today
                          ? colors.onSurfaceVariant
                          : Colors.transparent,
                      width: selected == date
                          ? 3
                          : today
                          ? 1
                          : 0,
                    ),
                  ),
                  padding: EdgeInsets.symmetric(vertical: inset, horizontal: 3),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(3),
                      border: today && selected == date
                          ? Border.all(color: colors.onSurfaceVariant)
                          : null,
                    ),
                    child: Stack(
                      children: [
                        Column(
                          mainAxisAlignment: MainAxisAlignment.start,
                          children: [
                            SizedBox(
                              width: double.infinity,
                              child: Text(
                                '${index - offset + 1}',
                                textAlign: TextAlign.center,
                                softWrap: false,
                                maxLines: 1,
                                style: TextStyle(
                                  fontSize: 13,
                                  height: 1.2,
                                  fontWeight: today
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                ),
                              ),
                            ),
                            if (showBoth) ...[
                              if (out != 0) amount(out, '-', expenseColor),
                              if (inc != 0) amount(inc, '+', incomeColor),
                            ] else if (showNet && (inc != 0 || out != 0))
                              amount(
                                net.abs(),
                                net == 0
                                    ? ''
                                    : net < 0
                                    ? '-'
                                    : '+',
                                direction,
                              ),
                          ],
                        ),
                        if (!showNet && net != 0)
                          Positioned(
                            bottom: 0,
                            right: 0,
                            child: Icon(
                              net > 0 ? Icons.add : Icons.remove,
                              size: 10,
                              color: direction,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        }

        return Column(
          key: const ValueKey('calendar-grid'),
          children: [
            Row(
              children: [
                for (final label in ['一', '二', '三', '四', '五', '六', '日'])
                  Expanded(child: Center(child: Text(label))),
              ],
            ),
            for (var week = 0; week < (offset + count + 6) ~/ 7; week++)
              Row(
                children: [
                  for (var day = 0; day < 7; day++)
                    Expanded(
                      child: SizedBox(
                        height: side,
                        child: buildDay(week * 7 + day),
                      ),
                    ),
                ],
              ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Wrap(
                spacing: 16,
                runSpacing: 4,
                alignment: WrapAlignment.center,
                children: [
                  for (final income in [false, true])
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          income ? '+ 净收入' : '− 净支出',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: income
                                    ? calendarIncomeColor(colors.brightness)
                                    : calendarExpenseColor(colors.brightness),
                              ),
                        ),
                        const SizedBox(width: 6),
                        for (final n in [1, 12, 45, 100])
                          Container(
                            width: 11,
                            height: 9,
                            margin: const EdgeInsets.only(right: 2),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(2),
                              color: calendarHeatColor(
                                colors,
                                income ? n : 0,
                                income ? 0 : n,
                                100,
                              ),
                            ),
                          ),
                      ],
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

Color calendarIncomeColor(Brightness brightness) =>
    brightness == Brightness.dark
    ? const Color(0xFFD1F5DD)
    : const Color(0xFF0C4825);
Color calendarExpenseColor(Brightness brightness) =>
    brightness == Brightness.dark
    ? const Color(0xFFFFE4DE)
    : const Color(0xFF7A1712);

Color calendarHeatColor(
  ColorScheme colors,
  int income,
  int expense,
  int maximumNet,
) {
  final net = income - expense;
  if (income == 0 && expense == 0) return colors.surface;
  if (net == 0 || maximumNet <= 0) return colors.surfaceContainerHighest;
  final dark = colors.brightness == Brightness.dark;
  final accent = net > 0
      ? (dark ? const Color(0xFF81C995) : const Color(0xFF237A43))
      : (dark ? const Color(0xFFF28B82) : const Color(0xFFB3261E));
  final strength = math.sqrt((net.abs() / maximumNet).clamp(0, 1));
  return Color.lerp(
    dark ? colors.surfaceContainerLow : colors.surface,
    accent,
    (dark ? .10 : .08) + strength * (dark ? .28 : .30),
  )!;
}
