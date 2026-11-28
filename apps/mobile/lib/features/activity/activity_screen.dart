import 'package:flutter/material.dart' hide Text;

import '../../widgets/text.dart';

import '../../app/services.dart';
import '../../app/theme.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';

/// E-011: what Daftar and you did, and when. From the audit log: who acted, on which kind of
/// document or step; never the contents of a document.
class ActivityScreen extends StatelessWidget {
  const ActivityScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final services = Services.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Activity')),
      body: LoadView<List<ActivityEvent>>(
        load: services.api.listActivity,
        builder: (context, events, reload) => RefreshIndicator(
          onRefresh: reload,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            children: [
              const Text(
                'Everything Daftar did for you, and every step you approved. '
                'Document contents are never shown here.',
                style: TextStyle(
                  color: Palette.muted,
                  fontSize: 15,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 12),
              if (events.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 24),
                  child: Text(
                    'Nothing yet.',
                    style: TextStyle(color: Palette.muted),
                  ),
                ),
              for (final (i, e) in events.indexed) ...[
                if (i == 0 || !_sameDay(events[i - 1].at, e.at))
                  _DayHeader(_dayLabel(e.at, services.now())),
                _EventRow(e),
              ],
            ],
          ),
        ),
      ),
    );
  }

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static String _dayLabel(DateTime d, DateTime now) {
    final today = DateUtils.dateOnly(now);
    final days = today.difference(DateUtils.dateOnly(d)).inDays;
    if (days == 0) return 'Today';
    if (days == 1) return 'Yesterday';
    return formatDate(d);
  }
}

class _DayHeader extends StatelessWidget {
  const _DayHeader(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 14, bottom: 6),
    child: Text(
      text.toUpperCase(),
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: Palette.muted,
        letterSpacing: 0.6,
      ),
    ),
  );
}

class _EventRow extends StatelessWidget {
  const _EventRow(this.event);
  final ActivityEvent event;

  static const _icons = {
    'added_document': Icons.note_add_outlined,
    'confirmed_date': Icons.event_available_outlined,
    'conflict': Icons.warning_amber_rounded,
    'archived': Icons.archive_outlined,
    'kept': Icons.check_circle_outline,
    'planned': Icons.route_outlined,
    'proposed': Icons.playlist_add_check,
    'approved': Icons.thumb_up_alt_outlined,
    'rejected': Icons.block,
    'done': Icons.task_alt,
    'edited': Icons.edit_outlined,
    'added_person': Icons.person_add_alt,
    'privacy': Icons.shield_outlined,
    'read': Icons.document_scanner_outlined,
    'read_failed': Icons.error_outline,
    'answered': Icons.chat_bubble_outline,
    'declined': Icons.do_not_disturb_on_outlined,
    'reset': Icons.restart_alt,
  };

  @override
  Widget build(BuildContext context) {
    final e = event;
    final (fg, bg) = switch (e.who) {
      'daftar' => (Palette.goldText, Palette.goldSoft),
      'you' => (Palette.primary, Palette.primarySoft),
      _ => (Palette.grey, Palette.greySoft),
    };
    final time =
        '${e.at.hour.toString().padLeft(2, '0')}:${e.at.minute.toString().padLeft(2, '0')}';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
            child: Icon(
              _icons[e.kind] ?? Icons.circle_outlined,
              size: 19,
              color: fg,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  e.text,
                  style: const TextStyle(fontSize: 15, height: 1.35),
                ),
                const SizedBox(height: 2),
                Text(
                  '${switch (e.who) {
                    'daftar' => 'Daftar',
                    'you' => 'You',
                    _ => 'System',
                  }} · $time',
                  style: const TextStyle(fontSize: 13, color: Palette.muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
