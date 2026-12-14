import 'package:flutter/material.dart';

/// Shared sizes; amounts never shrink independently of their neighbours.
abstract final class AppTypography {
  static const amount = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    fontFeatures: [FontFeature.tabularFigures()],
  );
  static const summary = TextStyle(
    fontSize: 21,
    fontWeight: FontWeight.w600,
    fontFeatures: [FontFeature.tabularFigures()],
  );
  static const calendarAmount = TextStyle(
    fontSize: 10,
    height: 1.2,
    fontFeatures: [FontFeature.tabularFigures()],
  );
}

class MoneySummary extends StatelessWidget {
  const MoneySummary({
    super.key,
    required this.values,
    this.amountStyle = AppTypography.summary,
  });
  final TextStyle amountStyle;
  final List<({String label, String amount, Color? color})> values;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      var needed = 0.0;
      for (final value in values) {
        final painter = TextPainter(
          text: TextSpan(
            text: value.amount,
            style: DefaultTextStyle.of(context).style.merge(amountStyle),
          ),
          textDirection: TextDirection.ltr,
          textScaler: MediaQuery.textScalerOf(context),
        )..layout();
        needed = needed < painter.width ? painter.width : needed;
        painter.dispose();
      }
      final columns = values.length;
      final width = (constraints.maxWidth - (columns - 1) * 12) / columns;
      if (needed > width) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final value in values)
              Wrap(
                spacing: 8,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    value.label,
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  Text(
                    value.amount,
                    style: amountStyle.copyWith(color: value.color),
                    textAlign: TextAlign.end,
                  ),
                ],
              ),
          ],
        );
      }
      return Wrap(
        spacing: 12,
        runSpacing: 8,
        children: [
          for (final value in values)
            SizedBox(
              width: width,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value.label,
                    style: Theme.of(context).textTheme.labelMedium,
                  ),
                  Text(
                    value.amount,
                    style: amountStyle.copyWith(color: value.color),
                  ),
                ],
              ),
            ),
        ],
      );
    },
  );
}
