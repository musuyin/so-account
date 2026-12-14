import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_account/app/app.dart';
import 'package:so_account/app/providers/providers.dart';
import 'package:so_account/core/time/business_date.dart';
import 'package:so_account/features/inventory/domain/new_purchase_item.dart';
import 'package:so_account/features/ledger/data/ledger_repository.dart';
import 'package:so_account/features/ledger/domain/entry_kind.dart';
import 'package:so_account/features/ledger/presentation/account_detail_page.dart';
import 'package:so_account/features/ledger/presentation/accounts_page.dart';
import 'package:so_account/features/ledger/presentation/entry_form.dart';
import 'package:so_account/features/ledger/presentation/home_page.dart';
import 'package:so_account/features/statistics/presentation/statistics_page.dart';

import 'compact_ui_flow_test.dart' show phone;
import 'current_value_calendar_sort_ui_test.dart' show fonts;
import 'exposed_accounts_ui_test.dart' as h;

void main() {
  setUp(fonts);

  Future<void> unmount(WidgetTester t) async {
    await t.pumpWidget(const SizedBox.shrink());
    await t.pump(const Duration(milliseconds: 1));
  }

  testWidgets('ledger keeps input focus, selections and month across tabs', (
    t,
  ) async {
    phone(t);
    final db = await h.seed(t);
    final boundary = GlobalKey();
    await t.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: RepaintBoundary(key: boundary, child: const SoAccountApp()),
      ),
    );
    await h.settle(t);
    await t.tap(find.byTooltip('收起月历'));
    await h.settle(t);
    await t.tap(h.key('filter-expense'));
    await h.settle(t);
    expect(find.text('筛选结果 4 笔'), findsOneWidget);
    expect(find.text('支出 50.00'), findsOneWidget);
    await t.tap(find.byType(TextField));
    await t.enterText(find.byType(TextField), '日常');
    await h.settle(t);
    expect(
      t.widget<EditableText>(find.byType(EditableText)).focusNode.hasFocus,
      isTrue,
    );
    t.testTextInput.enterText('日常现金');
    await h.settle(t);
    expect(find.text('筛选结果 4 笔'), findsOneWidget);
    await t.tap(find.text('账户').last);
    await h.settle(t);
    await t.tap(find.text('账本').last);
    await h.settle(t);
    expect(find.byTooltip('展开月历'), findsOneWidget);
    expect(
      t.widget<TextField>(find.byType(TextField)).controller!.text,
      '日常现金',
    );
    expect(find.text('支出 50.00'), findsOneWidget);
    await h.capture(t, boundary, 'experience-filtered');
    await t.tap(find.text('清除筛选'));
    await h.settle(t);
    await t.tap(h.key('choose-month'));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('上一年'));
    await t.pumpAndSettle();
    await h.capture(t, boundary, 'experience-month');
    await t.tap(find.text('9 月'));
    await h.settle(t);
    expect(find.text('${DateTime.now().year - 1}年9月'), findsOneWidget);
    expect(find.text('暂无账目'), findsOneWidget);
    await t.tap(h.key('choose-month'));
    await t.pumpAndSettle();
    await t.tap(find.text('回到本月'));
    await h.settle(t);
    expect(find.byType(EntryTile), findsWidgets);
    expect(t.takeException(), isNull);
    await unmount(t);
  });

  for (final brightness in Brightness.values) {
    testWidgets(
      'scoped categories search and switch kinds at 320px in $brightness',
      (t) async {
        phone(t, width: 320, scale: 1.5);
        final db = await h.seed(t);
        final boundary = GlobalKey();
        await h.mount(
          t,
          db,
          const HomePage(),
          brightness: brightness,
          boundary: boundary,
        );
        await h.capture(t, boundary, 'experience-home-${brightness.name}');
        await t.tap(find.byTooltip('收起月历'));
        await h.settle(t);
        await t.tap(h.key('filter-categories'));
        await t.pumpAndSettle();
        await h.capture(
          t,
          boundary,
          'experience-categories-${brightness.name}',
        );
        final search = find.descendant(
          of: find.byType(BottomSheet),
          matching: find.byType(TextField),
        );
        await t.enterText(search, '工资');
        await t.pumpAndSettle();
        expect(h.key('filter-category-expense-0'), findsNothing);
        await t.tap(h.key('filter-category-income-0'));
        await h.settle(t);
        expect(find.text('收入 140.00'), findsOneWidget);
        expect(find.text('筛选结果 2 笔'), findsOneWidget);
        await t.tap(h.key('filter-expense'));
        await h.settle(t);
        expect(find.text('全部分类'), findsOneWidget);
        expect(find.text('支出 50.00'), findsOneWidget);
        await t.tap(find.widgetWithText(ActionChip, '类型'));
        await t.pumpAndSettle();
        await t.tap(find.text('转账'));
        await h.settle(t);
        expect(find.text('筛选结果 0 笔'), findsOneWidget);
        await t.tap(find.text('清除筛选'));
        await h.settle(t);
        expect(find.text('筛选结果 0 笔'), findsNothing);
        expect(t.takeException(), isNull);
        await unmount(t);
      },
    );
  }

  testWidgets(
    'repeat opens a fresh editable draft with the original account and no purchase link',
    (t) async {
      phone(t);
      final db = await h.seed(t);
      final repo = LedgerRepository(db);
      final original = (await t.runAsync(() async {
        final wallet = (await db.select(db.accounts).get()).firstWhere(
          (a) => a.name == '零钱账户',
        );
        final id = await repo.saveEntry(
          accountId: wallet.id,
          kind: EntryKind.expense,
          amount: 3250,
          date: dateKey(DateTime(DateTime.now().year, DateTime.now().month, 1)),
          categoryId: 'expense-1',
          note: '合成样本订单',
          newItem: const NewPurchaseItem(name: '合成物品', category: '日用品'),
        );
        return (await db.select(db.entries).get()).singleWhere(
          (e) => e.id == id,
        );
      }))!;
      await h.mount(t, db, const HomePage());
      await t.tap(find.byTooltip('收起月历'));
      await h.settle(t);
      await t.enterText(find.byType(TextField), '合成样本订单');
      await h.settle(t);
      Future<void> repeat() async {
        await t.tap(find.byTooltip('账目操作'));
        await t.pumpAndSettle();
        await t.tap(find.text('再记一笔'));
        await h.settle(t);
        expect(t.widget<EntryForm>(find.byType(EntryForm)).entry, isNull);
        expect(find.text('零钱账户'), findsOneWidget);
        expect(find.text('合成样本订单'), findsOneWidget);
        expect(find.text('日期 今天'), findsOneWidget);
        expect(
          t.widget<TextField>(h.key('entry-amount')).controller!.text,
          '32.50',
        );
      }

      await repeat();
      await t.tap(find.byType(BackButton));
      await h.settle(t);
      expect(find.text('筛选结果 1 笔'), findsOneWidget);
      await repeat();
      await t.tap(find.text('保存'));
      await h.settle(t);
      final entries = (await t.runAsync(() => db.select(db.entries).get()))!;
      final copies = entries.where((e) => e.note == original.note);
      expect(copies, hasLength(2));
      expect(copies, contains(original));
      final copy = copies.singleWhere((e) => e.id != original.id);
      expect(copy.accountId, original.accountId);
      expect(copy.categoryId, original.categoryId);
      expect(copy.amount, original.amount);
      expect(copy.date, dateKey(DateTime.now()));
      final links = (await t.runAsync(
        () => db.select(db.purchaseLinks).get(),
      ))!;
      expect(links.single.entryId, original.id);
      expect(
        (await t.runAsync(() => db.select(db.items).get()))!,
        hasLength(1),
      );
      await unmount(t);
    },
  );

  testWidgets(
    'debt overview follows USD and privacy through search, details and prefilled forms',
    (t) async {
      phone(t, width: 320, scale: 1.4);
      final db = await h.seed(t);
      final repo = LedgerRepository(db);
      await t.runAsync(() async {
        final wallet = (await db.select(db.accounts).get()).firstWhere(
          (a) => a.currency == 'USD',
        );
        final id = await repo.saveAccount(
          name: '外币应收',
          kind: '债务',
          channel: '应收款',
          currency: 'USD',
          openingBalance: 0,
        );
        await repo.saveEntry(
          kind: EntryKind.lend,
          amount: 12345,
          accountId: wallet.id,
          debtAccountId: id,
          date: dateKey(DateTime.now()),
        );
      });
      await h.mount(t, db, const AccountsPage());
      await t.tap(h.key('asset-currency'));
      await t.pumpAndSettle();
      await t.tap(find.widgetWithText(ChoiceChip, 'USD'));
      await h.settle(t);
      await t.tap(find.byTooltip('隐藏金额'));
      await t.pumpAndSettle();
      await t.tap(find.text('债务').first);
      await h.settle(t);
      expect(find.text('USD'), findsOneWidget);
      expect(find.text('朋友往来'), findsNothing);
      await t.tap(find.text('外币应收'));
      await h.settle(t);
      expect(find.textContaining('123.45'), findsNothing);
      final semantics = t.ensureSemantics();
      expect(
        t.getSemantics(find.byType(Scaffold).first).toStringDeep(),
        isNot(contains('123.45')),
      );
      semantics.dispose();
      await t.tap(find.byType(BackButton));
      await h.settle(t);
      await t.tap(find.byTooltip('搜索账户'));
      await h.settle(t);
      await t.enterText(find.byType(TextField), '应收款');
      await h.settle(t);
      expect(find.text('美元钱包'), findsNothing);
      await t.tap(find.text('外币应收'));
      await h.settle(t);
      expect(find.byType(AccountDetailPage), findsOneWidget);
      expect(find.textContaining('123.45'), findsNothing);
      await t.tap(find.byTooltip('余额调整'));
      await h.settle(t);
      expect(find.textContaining('123.45'), findsNothing);
      await t.tap(find.text('显示资产金额并继续'));
      await h.settle(t);
      expect(find.textContaining('123.45'), findsWidgets);
      expect(t.takeException(), isNull);
      await unmount(t);
    },
  );

  testWidgets('asset visibility follows a loan across already open tabs', (
    t,
  ) async {
    phone(t);
    final db = await h.seed(t);
    await t.runAsync(() async {
      final accounts = await db.select(db.accounts).get();
      await LedgerRepository(db).saveEntry(
        kind: EntryKind.lend,
        accountId: accounts.firstWhere((a) => a.name == '日常现金').id,
        debtAccountId: accounts.firstWhere((a) => a.name == '朋友往来').id,
        amount: 12345,
        date: dateKey(DateTime.now()),
      );
    });
    await t.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: const SoAccountApp(),
      ),
    );
    await h.settle(t);
    Future<void> tab(String name) async {
      await t.tap(
        find
            .descendant(
              of: find.byType(NavigationBar),
              matching: find.text(name),
            )
            .last,
      );
      await h.settle(t);
    }

    await t.tap(find.byTooltip('收起月历'));
    await h.settle(t);
    await t.tap(find.widgetWithText(ActionChip, '类型'));
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(ChoiceChip, '借出'));
    await h.settle(t);
    expect(find.text('-123.45'), findsOneWidget);
    await tab('统计');
    expect(find.text('借出 123.45'), findsOneWidget);
    await tab('账户');
    await t.tap(find.byTooltip('隐藏金额'));
    await h.settle(t);
    final semantics = t.ensureSemantics();
    for (final name in ['账本', '统计']) {
      await tab(name);
      expect(find.textContaining('123.45'), findsNothing);
      expect(find.text('借出 ••••'), findsOneWidget);
      expect(
        t.getSemantics(find.byType(Scaffold).first).toStringDeep(),
        isNot(contains('123.45')),
      );
    }
    semantics.dispose();
    await tab('账本');
    expect(find.text('50.00'), findsOneWidget);
    await t.tap(find.byType(EntryTile));
    await h.settle(t);
    expect(find.text('显示资产金额并继续'), findsOneWidget);
    expect(find.textContaining('123.45'), findsNothing);
    await t.tap(find.byType(BackButton));
    await h.settle(t);
    await tab('账户');
    await t.tap(find.byTooltip('显示金额'));
    await h.settle(t);
    await tab('账本');
    expect(find.text('-123.45'), findsOneWidget);
    expect(t.takeException(), isNull);
    await unmount(t);
  });

  testWidgets('period detail displays the inclusive last day and full sums', (
    t,
  ) async {
    phone(t);
    final db = await h.seed(t);
    await h.mount(t, db, const StatisticsPage());
    await t.tap(find.widgetWithText(ChoiceChip, '年'));
    await h.settle(t);
    await t.tap(h.key('period-records'));
    await h.settle(t);
    final year = DateTime.now().year;
    expect(find.text('$year-01-01 至 $year-12-31'), findsOneWidget);
    expect(find.text('共 6 笔'), findsOneWidget);
    expect(find.text('收入 140.00'), findsOneWidget);
    expect(find.text('支出 50.00'), findsOneWidget);
    await unmount(t);
  });
}
