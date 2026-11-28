import 'package:flutter/material.dart' hide Text;

import 'text.dart';

import '../app/l10n.dart';
import '../app/services.dart';
import '../app/theme.dart';
import '../data/api.dart';
import '../data/models.dart';

enum Urgency { overdue, now, soon, check, later, ok }

/// How urgent a document is, from its expiry date. Matches the design's pills.
Urgency urgencyOf(Document d, DateTime today) {
  if (d.needsConfirmation || d.inConflict) return Urgency.check;
  final expiry = d.expiryDate;
  if (expiry == null) return d.hasNoExpiry ? Urgency.ok : Urgency.check;
  final days = DateUtils.dateOnly(expiry)
      .difference(DateUtils.dateOnly(today))
      .inDays;
  if (days < 0) return Urgency.overdue;
  if (days <= 30) return Urgency.now;
  if (days <= 60) return Urgency.soon;
  if (days <= 180) return Urgency.later;
  return Urgency.ok;
}

class StatusPill extends StatelessWidget {
  const StatusPill(this.label, {super.key, required this.fg, required this.bg});

  factory StatusPill.forUrgency(Urgency u, {Key? key}) => switch (u) {
    Urgency.overdue => StatusPill(
      'Expired',
      key: key,
      fg: Palette.red,
      bg: Palette.redSoft,
    ),
    Urgency.now => StatusPill(
      'Renew now',
      key: key,
      fg: Palette.red,
      bg: Palette.redSoft,
    ),
    Urgency.soon => StatusPill(
      'Due soon',
      key: key,
      fg: Palette.amber,
      bg: Palette.amberSoft,
    ),
    Urgency.check => StatusPill(
      'Check date',
      key: key,
      fg: Palette.amber,
      bg: Palette.amberSoft,
    ),
    Urgency.later => StatusPill(
      'Coming up',
      key: key,
      fg: Palette.grey,
      bg: Palette.greySoft,
    ),
    Urgency.ok => StatusPill(
      'All good',
      key: key,
      fg: Palette.green,
      bg: Palette.greenSoft,
    ),
  };

  final String label;
  final Color fg;
  final Color bg;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text(
      label,
      style: TextStyle(color: fg, fontSize: 13, fontWeight: FontWeight.w600),
    ),
  );
}

const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// "20 Jan 2027". Day first, as on UAE documents.
String formatDate(DateTime d) => isArabic
    ? '${d.day} ${_arMonths[d.month - 1]} ${d.year}'
    : '${d.day} ${_months[d.month - 1]} ${d.year}';

/// D-058: UAE Arabic month names (as on ICP and GDRFA pages).
const _arMonths = [
  'يناير',
  'فبراير',
  'مارس',
  'أبريل',
  'مايو',
  'يونيو',
  'يوليو',
  'أغسطس',
  'سبتمبر',
  'أكتوبر',
  'نوفمبر',
  'ديسمبر',
];

String monthShort(DateTime d) =>
    isArabic ? _arMonths[d.month - 1] : _months[d.month - 1];

const _weekdays = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];
const _monthsLong = [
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

/// "Tuesday 1 December", as on the design's Home.
String longDate(DateTime d) => isArabic
    ? '${_arWeekdays[d.weekday - 1]} ${d.day} ${_arMonths[d.month - 1]}'
    : '${_weekdays[d.weekday - 1]} ${d.day} ${_monthsLong[d.month - 1]}';

const _arWeekdays = [
  'الاثنين',
  'الثلاثاء',
  'الأربعاء',
  'الخميس',
  'الجمعة',
  'السبت',
  'الأحد',
];

String greeting(DateTime now) => now.hour < 12
    ? 'Good morning'
    : now.hour < 17
    ? 'Good afternoon'
    : 'Good evening';

/// "expires in 14 days", "expires today", "expired 3 days ago", or the date when far off.
String relativeExpiry(DateTime expiry, DateTime today) {
  final days = DateUtils.dateOnly(expiry)
      .difference(DateUtils.dateOnly(today))
      .inDays;
  if (days < -1) return 'expired ${-days} days ago';
  if (days == -1) return 'expired yesterday';
  if (days == 0) return 'expires today';
  if (days == 1) return 'expires tomorrow';
  if (days <= 60) return 'expires in $days days';
  return 'expires ${formatDate(expiry)}';
}

/// Loads data once, shows a spinner, an error with Retry, or the content.
class LoadView<T> extends StatefulWidget {
  const LoadView({super.key, required this.load, required this.builder});

  final Future<T> Function() load;
  final Widget Function(
    BuildContext context,
    T data,
    Future<void> Function() reload,
  )
  builder;

  @override
  State<LoadView<T>> createState() => _LoadViewState<T>();
}

class _LoadViewState<T> extends State<LoadView<T>> {
  late Future<T> _future = widget.load();

  Future<void> _reload() async {
    final next = widget.load();
    setState(() {
      _future = next;
    });
    try {
      await next;
    } on Object {
      // Shown by the FutureBuilder with a Try again button.
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<T>(
    future: _future,
    builder: (context, snap) {
      if (snap.connectionState != ConnectionState.done) {
        return const Center(child: CircularProgressIndicator());
      }
      if (snap.hasError) {
        final error = snap.error;
        // Signed in on the phone, but the server refused the session: say so plainly and
        // offer a way out instead of a loop of "Sign in to continue".
        final rejected = error is ApiException && error.status == 401;
        final message = rejected
            ? "Daftar's server couldn't confirm your sign-in. Try again, or sign "
                  'out and sign in again.'
            : error is ApiException
            ? error.message
            : "Can't reach Daftar. Check your connection and try again.";
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  rejected
                      ? Icons.lock_clock_outlined
                      : Icons.cloud_off_outlined,
                  size: 40,
                  color: Palette.muted,
                ),
                const SizedBox(height: 12),
                Text(message, textAlign: TextAlign.center),
                const SizedBox(height: 16),
                OutlinedButton(
                  onPressed: _reload,
                  child: const Text('Try again'),
                ),
                if (rejected)
                  TextButton(
                    onPressed: () => Services.of(context).auth.signOut(),
                    child: const Text('Sign out'),
                  ),
              ],
            ),
          ),
        );
      }
      return widget.builder(context, snap.data as T, _reload);
    },
  );
}

void showMessage(BuildContext context, String message) =>
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(tr(message))));
