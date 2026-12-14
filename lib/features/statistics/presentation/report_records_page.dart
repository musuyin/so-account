import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers/providers.dart';
import '../../../app/widgets.dart';
import '../../../core/time/business_date.dart';
import '../../../core/money/money.dart';
import '../../ledger/domain/entry_kind.dart';
import '../../../data/database/app_database.dart';
import '../../ledger/presentation/home_page.dart';

typedef ReportRecordsQuery = ({
  String start,
  String end,
  String currency,
  String? category,
  String? kind,
  int limit,
});
final reportRecordsProvider = StreamProvider.autoDispose
    .family<HomeLedgerView, ReportRecordsQuery>(
      (ref, q) => LedgerReadRepository(ref.watch(databaseProvider)).watchRange(
        (
          month: q.start.substring(0, 7),
          currency: q.currency,
          day: null,
          kind: q.kind,
          category: q.category,
          search: '',
          limit: q.limit,
        ),
        q.start,
        q.end,
      ),
    );

class ReportRecordsPage extends ConsumerStatefulWidget {
  const ReportRecordsPage({
    super.key,
    required this.start,
    required this.end,
    required this.currency,
    this.category,
    this.kind,
  });
  final String start, end, currency;
  final String? category, kind;
  @override
  ConsumerState<ReportRecordsPage> createState() => _ReportRecordsPageState();
}

class _ReportRecordsPageState extends ConsumerState<ReportRecordsPage> {
  int limit = 100;
  @override
  Widget build(BuildContext context) {
    final q = (
      start: widget.start,
      end: widget.end,
      currency: widget.currency,
      category: widget.category,
      kind: widget.kind,
      limit: limit,
    );
    return Scaffold(
      appBar: AppBar(
        title: const Text('统计明细'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(child: Text(widget.currency)),
          ),
        ],
      ),
      body: QueryView<HomeLedgerView>(
        value: ref.watch(reportRecordsProvider(q)),
        retry: () => ref.invalidate(reportRecordsProvider(q)),
        builder: (view, refreshing) {
          final last = parseDate(widget.end);
          final until = dateKey(DateTime(last.year, last.month, last.day - 1));
          final groups = <String, List<Entry>>{};
          for (final entry in view.data.entries) {
            (groups[entry.date] ??= []).add(entry);
          }
          return ListView(
            padding: const EdgeInsets.all(12),
            children: [
              OverviewCard(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.start == until
                            ? until
                            : '${widget.start} 至 $until',
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 12,
                        runSpacing: 4,
                        children: [
                          Text('共 ${view.count} 笔'),
                          for (final kind in [
                            EntryKind.expense,
                            EntryKind.income,
                          ])
                            if (widget.kind == null || widget.kind == kind.name)
                              Text(
                                '${kind.label} ${decimalMoney(view.matchingTotal(kind), widget.currency)}',
                                style: Theme.of(context).textTheme.titleSmall,
                              ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              if (groups.isEmpty)
                const EmptyState('没有匹配的账目', '可返回统计选择其他日期或分类。'),
              for (final group in groups.entries)
                EntryDayCard(
                  date: group.key,
                  entries: group.value,
                  data: view.data,
                  totals: view.filteredDaily[group.key] ?? {},
                  currency: widget.currency,
                  filtered: true,
                  partial:
                      view.count > view.data.entries.length &&
                      group.key == view.data.entries.last.date,
                ),
              if (refreshing)
                const LinearProgressIndicator()
              else if (view.count > view.data.entries.length)
                TextButton(
                  onPressed: () => setState(() => limit += 100),
                  child: const Text('显示更多记录'),
                ),
            ],
          );
        },
      ),
    );
  }
}
