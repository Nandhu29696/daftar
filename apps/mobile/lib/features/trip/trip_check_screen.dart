import 'package:flutter/material.dart' hide Text;
import 'package:url_launcher/url_launcher.dart';

import '../../widgets/text.dart';

import '../../app/services.dart';
import '../../app/theme.dart';
import '../../data/api.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';
import '../../app/l10n.dart';

/// E-014: before travel, will everyone's documents still work while away and on return?
/// Checked from the family's own documents; nothing is saved or booked.
class TripCheckScreen extends StatefulWidget {
  const TripCheckScreen({super.key});

  @override
  State<TripCheckScreen> createState() => _TripCheckScreenState();
}

class _TripCheckScreenState extends State<TripCheckScreen> {
  DateTime? _depart;
  DateTime? _back;
  List<TripFinding>? _found;
  String? _error;
  bool _busy = false;

  Future<void> _pick(bool depart) async {
    final now = Services.of(context).now();
    final first = depart ? now : (_depart ?? now);
    final picked = await showDatePicker(
      context: context,
      initialDate: (depart ? _depart : _back) ?? first,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 3),
      helpText: depart ? 'Leaving on' : 'Back on',
    );
    if (picked == null) return;
    setState(() {
      if (depart) {
        _depart = picked;
        if (_back != null && _back!.isBefore(picked)) _back = null;
      } else {
        _back = picked;
      }
      _found = null;
    });
  }

  Future<void> _check() async {
    if (_depart == null || _back == null) {
      setState(() => _error = 'Choose when you leave and when you are back.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final found = await Services.of(context).api.tripCheck(_depart!, _back!);
      if (mounted) setState(() => _found = found);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final found = _found;
    return Scaffold(
      appBar: AppBar(title: const Text('Trip check')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        children: [
          const Text(
            'Before you travel: are passports, visas and IDs valid for the whole trip, '
            'and is the time away within the rules?',
            style: TextStyle(color: Palette.muted, fontSize: 15, height: 1.4),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _DateButton(
                  key: const Key('trip-depart'),
                  label: 'Leaving',
                  date: _depart,
                  onTap: () => _pick(true),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _DateButton(
                  key: const Key('trip-back'),
                  label: 'Back',
                  date: _back,
                  onTap: () => _pick(false),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          FilledButton(
            key: const Key('trip-check'),
            onPressed: _busy ? null : _check,
            child: Text(_busy ? 'Checking…' : 'Check my trip'),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(_error!, style: const TextStyle(color: Palette.red)),
            ),
          if (found != null) ...[
            const SizedBox(height: 20),
            for (final f in found) _FindingCard(finding: f),
          ],
        ],
      ),
    );
  }
}

class _DateButton extends StatelessWidget {
  const _DateButton({
    super.key,
    required this.label,
    required this.date,
    required this.onTap,
  });

  final String label;
  final DateTime? date;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => OutlinedButton(
    style: OutlinedButton.styleFrom(
      minimumSize: const Size(0, 60),
      alignment: AlignmentDirectional.centerStart,
    ),
    onPressed: onTap,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: Palette.muted)),
        Text(
          date == null ? 'Choose date' : formatDate(date!),
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ],
    ),
  );
}

class _FindingCard extends StatelessWidget {
  const _FindingCard({required this.finding});
  final TripFinding finding;

  @override
  Widget build(BuildContext context) {
    final (icon, color) = switch (finding.level) {
      'stop' => (Icons.block, Palette.red),
      'warn' => (Icons.warning_amber_rounded, Palette.amber),
      _ => (Icons.check_circle_outline, Palette.green),
    };
    return Card(
      child: ListTile(
        leading: Icon(icon, color: color),
        title: Text(finding.text, style: const TextStyle(height: 1.35)),
        subtitle: Text(finding.person),
        trailing: finding.source == null
            ? null
            : IconButton(
                tooltip: tr('Official source'),
                icon: const Icon(Icons.open_in_new, size: 20),
                onPressed: () => launchUrl(
                  Uri.parse(finding.source!),
                  mode: LaunchMode.externalApplication,
                ),
              ),
      ),
    );
  }
}
