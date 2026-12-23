import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../database.dart';
import '../models.dart';

/// Formulaire d'ajout, ou de modification si [operation] est fournie.
class OperationForm extends StatefulWidget {
  const OperationForm({super.key, this.operation, required this.month});

  final Operation? operation;

  /// Mois affiché à l'accueil, pour proposer une date dans ce mois.
  final DateTime month;

  @override
  State<OperationForm> createState() => _OperationFormState();
}

class _OperationFormState extends State<OperationForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _amount;
  late bool _isIncome;
  late ExpenseCategory _category;
  late DateTime _date;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final op = widget.operation;
    final now = DateTime.now();
    final isCurrentMonth =
        widget.month.year == now.year && widget.month.month == now.month;
    _title = TextEditingController(text: op?.title ?? '');
    _amount =
        TextEditingController(text: op == null ? '' : centsToInput(op.cents));
    _isIncome = op?.isIncome ?? false;
    _category = op?.category ?? ExpenseCategory.courses;
    _date = op?.date ??
        (isCurrentMonth ? DateTime(now.year, now.month, now.day) : widget.month);
  }

  @override
  void dispose() {
    _title.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) setState(() => _date = picked);
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await BudgetDatabase.instance.save(Operation(
        id: widget.operation?.id,
        title: _title.text.trim(),
        cents: parseCents(_amount.text)!,
        isIncome: _isIncome,
        category: _isIncome ? ExpenseCategory.autre : _category,
        date: _date,
      ));
      if (mounted) Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text("L'opération n'a pas été enregistrée. Réessaie."),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.operation == null
            ? 'Nouvelle opération'
            : "Modifier l'opération"),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: false, label: Text('Dépense')),
                ButtonSegment(value: true, label: Text('Revenu')),
              ],
              selected: {_isIncome},
              onSelectionChanged: (s) => setState(() => _isIncome = s.first),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _amount,
              autofocus: widget.operation == null,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Montant',
                suffixText: '€',
                border: OutlineInputBorder(),
              ),
              validator: (value) => (parseCents(value ?? '') ?? 0) > 0
                  ? null
                  : 'Entre un montant, par exemple 12,50',
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _title,
              maxLength: 60,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Description',
                border: OutlineInputBorder(),
              ),
              validator: (value) => (value ?? '').trim().isEmpty
                  ? 'Ajoute une description'
                  : null,
            ),
            if (!_isIncome) ...[
              const SizedBox(height: 8),
              const Text('Catégorie'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  for (final category in ExpenseCategory.values)
                    ChoiceChip(
                      label: Text(category.label),
                      selected: _category == category,
                      onSelected: (_) => setState(() => _category = category),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 8),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.calendar_today_outlined),
              title: Text(DateFormat.yMMMMd('fr_FR').format(_date)),
              trailing: const Text('Changer'),
              onTap: _pickDate,
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: const Text('Enregistrer'),
            ),
          ],
        ),
      ),
    );
  }
}
