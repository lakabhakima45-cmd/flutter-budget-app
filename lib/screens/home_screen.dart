import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../database.dart';
import '../models.dart';
import 'operation_form.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _db = BudgetDatabase.instance;

  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  List<Operation> _operations = [];
  int _budget = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final month = _month;
    final operations = await _db.operationsOf(month);
    final budget = await _db.budgetOf(month);
    // L'écran a pu être fermé ou le mois changé pendant la lecture.
    if (!mounted || month != _month) return;
    setState(() {
      _operations = operations;
      _budget = budget;
      _loading = false;
    });
  }

  void _changeMonth(int delta) {
    setState(() {
      _month = DateTime(_month.year, _month.month + delta);
      _loading = true;
    });
    _load();
  }

  Future<void> _openForm([Operation? operation]) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => OperationForm(operation: operation, month: _month),
      ),
    );
    if (saved == true) await _load();
  }

  Future<void> _delete(Operation op) async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _operations = _operations.where((o) => o.id != op.id).toList();
    });
    await _db.delete(op.id!);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(
      content: Text('« ${op.title} » supprimée'),
      action: SnackBarAction(
        label: 'Annuler',
        onPressed: () async {
          await _db.save(op);
          await _load();
        },
      ),
    ));
  }

  Future<void> _editBudget() async {
    final cents = await showDialog<int>(
      context: context,
      builder: (_) => _BudgetDialog(initial: _budget),
    );
    if (cents == null) return;
    await _db.setBudget(_month, cents);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final summary = MonthSummary(_operations);
    final monthLabel =
        toBeginningOfSentenceCase(DateFormat.yMMMM('fr_FR').format(_month));

    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: Text('$monthLabel'),
        leading: IconButton(
          tooltip: 'Mois précédent',
          icon: const Icon(Icons.chevron_left),
          onPressed: () => _changeMonth(-1),
        ),
        actions: [
          IconButton(
            tooltip: 'Mois suivant',
            icon: const Icon(Icons.chevron_right),
            onPressed: () => _changeMonth(1),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add),
        label: const Text('Ajouter'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              children: [
                _BudgetCard(
                  budget: _budget,
                  summary: summary,
                  onEdit: _editBudget,
                ),
                if (summary.expenses > 0) ...[
                  const _SectionTitle('Dépenses par catégorie'),
                  for (final entry in summary.sortedCategories)
                    _CategoryBar(
                      category: entry.key,
                      cents: entry.value,
                      total: summary.expenses,
                    ),
                ],
                const _SectionTitle('Opérations'),
                if (_operations.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Text(
                      'Aucune opération ce mois-ci.\n'
                      'Touche « Ajouter » pour noter une dépense ou un revenu.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                for (final op in _operations)
                  Dismissible(
                    key: ValueKey(op.id),
                    direction: DismissDirection.endToStart,
                    background: Container(
                      color: Theme.of(context).colorScheme.errorContainer,
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.only(right: 20),
                      child: Icon(
                        Icons.delete_outline,
                        color: Theme.of(context).colorScheme.onErrorContainer,
                      ),
                    ),
                    onDismissed: (_) => _delete(op),
                    child: _OperationTile(op, onTap: () => _openForm(op)),
                  ),
              ],
            ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 24, bottom: 8),
        child: Text(text, style: Theme.of(context).textTheme.titleMedium),
      );
}

class _BudgetCard extends StatelessWidget {
  const _BudgetCard({
    required this.budget,
    required this.summary,
    required this.onEdit,
  });

  final int budget;
  final MonthSummary summary;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasBudget = budget > 0;
    final left = budget - summary.expenses;
    final over = hasBudget && left < 0;

    final String label;
    final int amount;
    if (!hasBudget) {
      label = 'Dépensé ce mois-ci';
      amount = summary.expenses;
    } else if (over) {
      label = 'Budget dépassé de';
      amount = -left;
    } else {
      label = 'Reste à dépenser';
      amount = left;
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label),
            Text(
              formatEuros(amount),
              style: theme.textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: over ? theme.colorScheme.error : null,
              ),
            ),
            if (hasBudget) ...[
              const SizedBox(height: 12),
              LinearProgressIndicator(
                value: (summary.expenses / budget).clamp(0.0, 1.0).toDouble(),
                minHeight: 8,
                color: over ? theme.colorScheme.error : null,
              ),
              const SizedBox(height: 8),
              Text('${formatEuros(summary.expenses)} dépensés '
                  'sur ${formatEuros(budget)}'),
            ],
            const Divider(height: 24),
            Text('Revenus : ${formatEuros(summary.income)}'),
            Text('Solde du mois : ${formatEuros(summary.balance)}'),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: onEdit,
                child:
                    Text(hasBudget ? 'Modifier le budget' : 'Définir un budget'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryBar extends StatelessWidget {
  const _CategoryBar({
    required this.category,
    required this.cents,
    required this.total,
  });

  final ExpenseCategory category;
  final int cents;
  final int total;

  @override
  Widget build(BuildContext context) {
    final share = cents / total;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        children: [
          Row(
            children: [
              Icon(category.icon, size: 20),
              const SizedBox(width: 8),
              Expanded(child: Text(category.label)),
              Text('${formatEuros(cents)} (${(share * 100).round()} %)'),
            ],
          ),
          const SizedBox(height: 4),
          LinearProgressIndicator(
            value: share,
            minHeight: 6,
            color: category.color,
          ),
        ],
      ),
    );
  }
}

class _OperationTile extends StatelessWidget {
  const _OperationTile(this.op, {required this.onTap});

  final Operation op;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final date = DateFormat('d MMM', 'fr_FR').format(op.date);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      onTap: onTap,
      leading: Icon(op.isIncome ? Icons.south_west : op.category.icon),
      title: Text(op.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text('$date, ${op.isIncome ? 'Revenu' : op.category.label}'),
      trailing: Text(
        '${op.isIncome ? '+' : '-'}${formatEuros(op.cents)}',
        style: Theme.of(context).textTheme.titleSmall,
      ),
    );
  }
}

class _BudgetDialog extends StatefulWidget {
  const _BudgetDialog({required this.initial});

  final int initial;

  @override
  State<_BudgetDialog> createState() => _BudgetDialogState();
}

class _BudgetDialogState extends State<_BudgetDialog> {
  late final _controller = TextEditingController(
    text: widget.initial > 0 ? centsToInput(widget.initial) : '',
  );
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final cents = parseCents(_controller.text);
    if (cents == null) {
      setState(() => _error = 'Entre un montant, par exemple 600');
      return;
    }
    Navigator.of(context).pop(cents);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Budget du mois'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(
          labelText: 'Montant à ne pas dépasser',
          suffixText: '€',
          errorText: _error,
        ),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Annuler'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Enregistrer')),
      ],
    );
  }
}
