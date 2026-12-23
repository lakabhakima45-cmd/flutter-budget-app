import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Une catégorie est enregistrée en base par son nom (`logement`, `courses`...).
/// Ne pas renommer une valeur déjà utilisée, sinon les anciennes lignes
/// passeront dans « Autre ».
enum ExpenseCategory {
  logement('Logement', Icons.home_outlined, Color(0xFF3D5A80)),
  courses('Courses', Icons.shopping_basket_outlined, Color(0xFF2A9D8F)),
  transport('Transport', Icons.directions_bus_outlined, Color(0xFFE09F3E)),
  etudes('Études', Icons.menu_book_outlined, Color(0xFF7B5EA7)),
  loisirs('Loisirs', Icons.local_movies_outlined, Color(0xFFD1495B)),
  sante('Santé', Icons.favorite_outline, Color(0xFF00798C)),
  autre('Autre', Icons.more_horiz, Color(0xFF6C757D));

  const ExpenseCategory(this.label, this.icon, this.color);

  final String label;
  final IconData icon;
  final Color color;

  static ExpenseCategory fromName(String? name) => ExpenseCategory.values.firstWhere(
        (c) => c.name == name,
        orElse: () => ExpenseCategory.autre,
      );
}

/// Une dépense ou un revenu. Le montant est en centimes (entier) pour éviter
/// les erreurs d'arrondi des nombres à virgule.
class Operation {
  const Operation({
    this.id,
    required this.title,
    required this.cents,
    required this.isIncome,
    required this.category,
    required this.date,
  });

  final int? id;
  final String title;
  final int cents;
  final bool isIncome;
  final ExpenseCategory category;
  final DateTime date;

  Map<String, Object?> toMap() => {
        'id': id,
        'title': title,
        'cents': cents,
        'is_income': isIncome ? 1 : 0,
        'category': category.name,
        'date': dayKey(date),
      };

  factory Operation.fromMap(Map<String, Object?> map) => Operation(
        id: map['id'] as int?,
        title: map['title'] as String,
        cents: map['cents'] as int,
        isIncome: map['is_income'] == 1,
        category: ExpenseCategory.fromName(map['category'] as String?),
        date: DateTime.parse(map['date'] as String),
      );
}

/// Totaux calculés à partir des opérations d'un mois.
class MonthSummary {
  MonthSummary(List<Operation> operations) {
    for (final op in operations) {
      if (op.isIncome) {
        income += op.cents;
      } else {
        expenses += op.cents;
        byCategory[op.category] = (byCategory[op.category] ?? 0) + op.cents;
      }
    }
  }

  int income = 0;
  int expenses = 0;
  final Map<ExpenseCategory, int> byCategory = {};

  int get balance => income - expenses;

  /// Catégories de la plus dépensière à la moins dépensière.
  List<MapEntry<ExpenseCategory, int>> get sortedCategories =>
      byCategory.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
}

/// Lit un montant saisi (« 12 », « 12,5 », « 1 250.90 ») et le convertit en
/// centimes. Renvoie null si le texte n'est pas un montant valide.
int? parseCents(String input) {
  final text = input.replaceAll(RegExp(r'[\s€]'), '').replaceAll(',', '.');
  final match = RegExp(r'^(\d{1,7})(?:\.(\d{1,2}))?$').firstMatch(text);
  if (match == null) return null;
  final euros = int.parse(match.group(1)!);
  final decimals = (match.group(2) ?? '').padRight(2, '0');
  return euros * 100 + int.parse(decimals);
}

/// Texte à remettre dans un champ de saisie, par exemple « 12,50 ».
String centsToInput(int cents) =>
    '${cents ~/ 100},${(cents % 100).toString().padLeft(2, '0')}';

String formatEuros(int cents) =>
    NumberFormat.currency(locale: 'fr_FR', symbol: '€').format(cents / 100);

/// Clés utilisées en base : « 2026-12-23 » et « 2026-12 ».
String dayKey(DateTime d) => '${monthKey(d)}-${d.day.toString().padLeft(2, '0')}';

String monthKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}';
