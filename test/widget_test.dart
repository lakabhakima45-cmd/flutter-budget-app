import 'package:budget_etudiant/models.dart';
import 'package:flutter_test/flutter_test.dart';

Operation op(int cents, {bool income = false, ExpenseCategory c = ExpenseCategory.courses}) =>
    Operation(
      title: 'Test',
      cents: cents,
      isIncome: income,
      category: c,
      date: DateTime(2026, 1, 5),
    );

void main() {
  test('parseCents lit les montants français', () {
    expect(parseCents('12'), 1200);
    expect(parseCents('12,5'), 1250);
    expect(parseCents('1 250.90 €'), 125090);
    expect(parseCents('0,07'), 7);
  });

  test('parseCents refuse les saisies invalides', () {
    for (final text in ['', 'abc', '-5', '1,234', '1,2,3']) {
      expect(parseCents(text), isNull, reason: text);
    }
  });

  test('MonthSummary calcule les totaux', () {
    final s = MonthSummary([
      op(80000, income: true),
      op(51000, c: ExpenseCategory.logement),
      op(2550),
      op(1000),
    ]);
    expect(s.income, 80000);
    expect(s.expenses, 54550);
    expect(s.balance, 25450);
    expect(s.sortedCategories.first.key, ExpenseCategory.logement);
    expect(s.byCategory[ExpenseCategory.courses], 3550);
  });

  test('Une opération survit à un aller-retour en base', () {
    final copy = Operation.fromMap(op(1299).toMap());
    expect(copy.cents, 1299);
    expect(copy.date, DateTime(2026, 1, 5));
    expect(copy.category, ExpenseCategory.courses);
  });
}
