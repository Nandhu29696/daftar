import 'package:flutter/material.dart' hide Text;
import 'package:go_router/go_router.dart';

import '../../widgets/text.dart';

import '../../app/services.dart';
import '../../app/theme.dart';
import '../../data/api.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';
import '../../app/l10n.dart';

/// Reads a date the way UAE documents print it: day first. Accepts 20/01/2027, 20-1-2027,
/// 20.01.2027 and Arabic-Indic digits. Null if it isn't a real date between 2000 and 2100.
DateTime? parseDayFirst(String input) {
  const arabic = '٠١٢٣٤٥٦٧٨٩';
  const persian = '۰۱۲۳۴۵۶۷۸۹';
  final latin = StringBuffer();
  for (final ch in input.trim().split('')) {
    final a = arabic.indexOf(ch);
    final p = persian.indexOf(ch);
    latin.write(a >= 0 ? '$a' : (p >= 0 ? '$p' : ch));
  }
  final m = RegExp(r'^(\d{1,2})\s*[/.\-]\s*(\d{1,2})\s*[/.\-]\s*(\d{4})$')
      .firstMatch(latin.toString());
  if (m == null) return null;
  final day = int.parse(m[1]!),
      month = int.parse(m[2]!),
      year = int.parse(m[3]!);
  if (year < 2000 || year > 2100 || month < 1 || month > 12 || day < 1) {
    return null;
  }
  final date = DateTime(year, month, day);
  // DateTime rolls 31/02 over to March; a real date comes back unchanged.
  return date.month == month && date.day == day ? date : null;
}

String dayFirst(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

const _fieldLabels = {
  'id_number': 'ID number',
  'name_en': 'Name',
  'name_ar': 'Name (Arabic)',
  'nationality': 'Nationality',
  'file_number': 'File number',
  'sponsor': 'Sponsor',
  'profession': 'Profession',
  'passport_number': 'Passport number',
  'policy_number': 'Policy number',
  'member_name': 'Member',
  'insurer': 'Insurer',
  'contract_number': 'Contract number',
  'landlord': 'Landlord',
  'property': 'Property',
  'title': 'Title',
};

/// D-042: a date read below 80% (or not at all) is checked by the user, never guessed.
class ConfirmDateScreen extends StatefulWidget {
  const ConfirmDateScreen({super.key, required this.document, this.personName});

  final Document document;
  final String? personName;

  @override
  State<ConfirmDateScreen> createState() => _ConfirmDateScreenState();
}

class _ConfirmDateScreenState extends State<ConfirmDateScreen> {
  late final _expiry = TextEditingController(
    text: widget.document.expiryDate == null
        ? ''
        : dayFirst(widget.document.expiryDate!),
  );
  late final _issue = TextEditingController(
    text: widget.document.issueDate == null
        ? ''
        : dayFirst(widget.document.issueDate!),
  );
  bool _busy = false;
  String? _error;

  Document get d => widget.document;
  bool get _issueUnsure => d.needsConfirming.contains('issue_date');

  @override
  void dispose() {
    _expiry.dispose();
    _issue.dispose();
    super.dispose();
  }

  Future<void> _pick(TextEditingController c, String help) async {
    final current = parseDayFirst(c.text) ?? Services.of(context).now();
    final picked = await showDatePicker(
      context: context,
      helpText: help,
      initialDate: current,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => c.text = dayFirst(picked));
  }

  Future<void> _confirm() async {
    final expiry = parseDayFirst(_expiry.text);
    final issue = _issueUnsure ? parseDayFirst(_issue.text) : null;
    if (expiry == null) {
      setState(
        () => _error =
            'Enter the expiry date as day/month/year, e.g. 20/01/2027.',
      );
      return;
    }
    if (_issueUnsure && issue == null) {
      setState(() => _error = 'Enter the issue date as day/month/year.');
      return;
    }
    if (issue != null && !issue.isBefore(expiry)) {
      setState(() => _error = 'The issue date must be before the expiry date.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final api = Services.of(context).api;
    try {
      final saved = await api.confirmDocument(
        d.id,
        expiryDate: expiry,
        issueDate: issue,
      );
      refreshPlanQuietly(api);
      if (!mounted) return;
      final match = saved.match;
      showMessage(
        context,
        match?.message ??
            'Saved: your ${d.name} expires on ${formatDate(expiry)}. '
                'Updating your plan.',
      );
      context.go(match?.isConflict == true ? '/documents' : '/');
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// D-052: an "other" card (library, gym) may have no expiry at all. Only the user says so.
  Future<void> _noExpiry() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final api = Services.of(context).api;
    try {
      await api.confirmDocument(d.id, expiryDate: null, noExpiry: true);
      if (!mounted) return;
      showMessage(
        context,
        'Saved your ${d.name} with no expiry date. It stays out of your plan.',
      );
      context.go('/documents');
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final conf = d.confidence['expiry_date'];
    final read = d.expiryDate != null;
    final fields = [
      for (final e in d.fields.entries)
        if ('${e.value}'.trim().isNotEmpty)
          (_fieldLabels[e.key] ?? e.key.replaceAll('_', ' '), '${e.value}'),
      if (d.issueDate != null && !_issueUnsure)
        ('Issue date', formatDate(d.issueDate!)),
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('Check one date')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            Card(
              child: ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Palette.primarySoft,
                  child: Icon(Icons.badge_outlined, color: Palette.primary),
                ),
                title: Text(
                  d.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 16,
                  ),
                ),
                subtitle: Text(widget.personName ?? 'Your document'),
              ),
            ),
            if (fields.isNotEmpty) ...[
              const SizedBox(height: 14),
              const Text(
                'What we read',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
              ),
              const SizedBox(height: 6),
              Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 4,
                  ),
                  child: Column(
                    children: [
                      for (final (label, value) in fields)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Text(
                                  label,
                                  style: const TextStyle(
                                    color: Palette.muted,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Flexible(
                                flex: 2,
                                child: Text(
                                  value,
                                  textAlign: TextAlign.end,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Palette.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: Palette.amber, width: 2),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.error_outline, color: Palette.amber),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              read
                                  ? "We're not sure about the expiry date"
                                  : "We couldn't read the expiry date",
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              read && conf != null
                                  ? 'Read with ${(conf * 100).round()}% confidence. '
                                        'Check it against the document.'
                                  : 'Type it exactly as printed on the document.',
                              style: const TextStyle(
                                color: Palette.muted,
                                fontSize: 14,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _DateBox(
                    key: const Key('expiry'),
                    controller: _expiry,
                    label: 'Expiry date as printed (day / month / year)',
                    onPick: () =>
                        _pick(_expiry, 'Expiry date on the ${d.type.label}'),
                    onChanged: () => setState(() => _error = null),
                  ),
                  if (_issueUnsure) ...[
                    const SizedBox(height: 12),
                    _DateBox(
                      key: const Key('issue'),
                      controller: _issue,
                      label: 'Issue date as printed (day / month / year)',
                      onPick: () =>
                          _pick(_issue, 'Issue date on the ${d.type.label}'),
                      onChanged: () => setState(() => _error = null),
                    ),
                  ],
                  const SizedBox(height: 8),
                  const Text(
                    'UAE documents print the day first: 20/01/2027 is 20 January 2027.',
                    style: TextStyle(color: Palette.muted, fontSize: 13),
                  ),
                ],
              ),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  _error!,
                  style: const TextStyle(color: Palette.red),
                ),
              ),
            const SizedBox(height: 20),
            FilledButton(
              key: const Key('confirm-date'),
              onPressed: _busy ? null : _confirm,
              child: Text(_busy ? 'Saving…' : 'Confirm and update my plan'),
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: _busy ? null : () => context.go('/add'),
              child: const Text('Retake the photo'),
            ),
            if (d.type == DocType.other) ...[
              const SizedBox(height: 4),
              TextButton(
                key: const Key('no-expiry'),
                onPressed: _busy ? null : _noExpiry,
                child: const Text('This card has no expiry date'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DateBox extends StatelessWidget {
  const _DateBox({
    super.key,
    required this.controller,
    required this.label,
    required this.onPick,
    required this.onChanged,
  });

  final TextEditingController controller;
  final String label;
  final VoidCallback onPick;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final parsed = parseDayFirst(controller.text);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: controller,
          keyboardType: TextInputType.datetime,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
          ),
          decoration: InputDecoration(
            labelText: label,
            hintText: tr('DD/MM/YYYY'),
            suffixIcon: IconButton(
              tooltip: tr('Pick from a calendar'),
              icon: const Icon(Icons.calendar_month_outlined),
              onPressed: onPick,
            ),
          ),
          onChanged: (_) => onChanged(),
        ),
        const SizedBox(height: 4),
        Text(
          controller.text.trim().isEmpty
              ? ' '
              : parsed == null
              ? 'Not a valid date yet'
              : '= ${formatLong(parsed)}',
          style: TextStyle(
            fontSize: 13,
            color: parsed == null ? Palette.amber : Palette.green,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

const _months = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

String formatLong(DateTime d) => '${d.day} ${_months[d.month - 1]} ${d.year}';
