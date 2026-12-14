import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/currency_button.dart';
import '../../../app/providers/providers.dart';
import '../../../app/widgets.dart';
import '../../../core/money/money.dart';
import '../domain/debt_relationship.dart';
import '../domain/entry_kind.dart';
import 'accounts_page.dart';
import 'entry_form.dart';

// Preserve the existing route entry while folding people into debt accounts.
class PeopleDebtsPage extends ConsumerStatefulWidget {
  const PeopleDebtsPage({super.key, this.initialCurrency = 'CNY'});
  final String initialCurrency;
  @override
  ConsumerState<PeopleDebtsPage> createState() => _DebtAccountsState();
}

class _DebtAccountsState extends ConsumerState<PeopleDebtsPage> {
  late String currency = widget.initialCurrency;
  @override
  Widget build(BuildContext context) {
    final hidden = ref.watch(assetAmountsHiddenProvider);
    String display(int amount) =>
        hidden ? '••••' : decimalMoney(amount, currency);
    return Scaffold(
      appBar: AppBar(
        title: const Text('债务'),
        actions: [
          IconButton(
            tooltip: hidden ? '显示金额' : '隐藏金额',
            icon: Icon(
              hidden
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
            ),
            onPressed: () =>
                ref.read(assetAmountsHiddenProvider.notifier).toggle(),
          ),
          CurrencyButton(
            key: const ValueKey('debt-currency'),
            value: currency,
            onChanged: (v) => setState(() => currency = v),
          ),
        ],
      ),
      body: DataView(
        builder: (data) {
          final balances = ref.watch(balancesProvider).value ?? {};
          final accounts = data.activeAccounts
              .where(
                (a) =>
                    a.kind == '债务' &&
                    a.channel != '报销' &&
                    a.currency == currency,
              )
              .toList();
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              for (final side in ['应付款', '应收款']) ...[
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    side,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  subtitle: Text(
                    '余额合计 ${display(accounts.where((a) => a.channel == side).fold<int>(0, (sum, a) => sum + (balances[a.id] ?? a.openingBalance)))}',
                  ),
                  trailing: IconButton(
                    tooltip: '新增$side账户',
                    icon: const Icon(Icons.add),
                    onPressed: () => openForm(
                      context,
                      AccountForm(
                        initialCurrency: currency,
                        initialKind: '债务',
                        initialChannel: side,
                      ),
                    ),
                  ),
                ),
                for (final account in accounts.where((a) => a.channel == side))
                  Card(
                    borderOnForeground: false,
                    child: ExpansionTile(
                      title: Text(account.name),
                      subtitle: Text(
                        '${side == '应付款' ? '待偿还' : '待收回'} ${display(balances[account.id] ?? account.openingBalance)}',
                      ),
                      children: [
                        TextButton(
                          onPressed: () =>
                              openForm(context, AccountForm(account: account)),
                          child: const Text('编辑账户'),
                        ),
                        TextButton(
                          onPressed: () => openForm(
                            context,
                            EntryForm(
                              initialKind: side == '应付款'
                                  ? EntryKind.borrow
                                  : EntryKind.lend,
                              initialCurrency: currency,
                              initialDebtAccountId: account.id,
                            ),
                          ),
                          child: Text(side == '应付款' ? '新增借入' : '新增借出 / 待收'),
                        ),
                        for (final debt in data.entries.where(
                          (e) =>
                              e.debtAccountId == account.id &&
                              ['borrow', 'lend'].contains(e.kind),
                        ))
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  title: Text(
                                    '${debt.kind == 'borrow' ? '借入' : '借出'} ${display(debt.amount)}',
                                  ),
                                  subtitle: ParameterText(
                                    '${debt.date} · 剩余 ${display(debtRemaining(debt, data.entries))}',
                                  ),
                                  onTap: () =>
                                      openForm(context, EntryForm(entry: debt)),
                                ),
                                if (debtRemaining(debt, data.entries) > 0)
                                  TextButton(
                                    onPressed: () => openForm(
                                      context,
                                      EntryForm(
                                        initialKind: debt.kind == 'borrow'
                                            ? EntryKind.repay
                                            : EntryKind.collect,
                                        initialDebt: debt,
                                      ),
                                    ),
                                    child: Text(
                                      debt.kind == 'borrow' ? '偿还借入' : '收回借出',
                                    ),
                                  ),
                                for (final payment in data.entries.where(
                                  (e) => e.debtId == debt.id,
                                ))
                                  ListTile(
                                    title: ParameterText(
                                      '${payment.date} · ${display(payment.amount)}',
                                    ),
                                    subtitle: Text(
                                      data.account(payment.accountId).name,
                                    ),
                                    onTap: () => openForm(
                                      context,
                                      EntryForm(entry: payment),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ],
          );
        },
      ),
    );
  }
}
