import 'dart:async';

import 'package:flutter/material.dart' hide Text;
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/l10n.dart';
import '../../app/services.dart';
import '../../app/theme.dart';
import '../../data/api.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';
import '../../widgets/text.dart';
import '../weather/weather_widgets.dart';

/// E-023: trips. Plan a trip: Daftar checks everyone's documents for the dates (code, official
/// rules), shows the weather there, and writes a day-by-day plan to approve. Nothing is booked.

String tripDates(TripPlan t) =>
    '${formatDate(t.depart)} – ${formatDate(t.back)} · ${t.nights} ${tr(t.nights == 1 ? 'night' : 'nights')}';

/// What the document check means, in a few words, with its colour and icon.
({String title, String body, Color color, Color soft, IconData icon}) verdictOf(
  String verdict,
) => switch (verdict) {
  'stop' => (
    title: "Don't travel yet",
    body: 'Sort out the item marked in red first.',
    color: Palette.red,
    soft: Palette.redSoft,
    icon: Icons.block,
  ),
  'warn' => (
    title: 'Check before you go',
    body: 'Your documents allow the trip, but look at the warnings.',
    color: Palette.amber,
    soft: Palette.amberSoft,
    icon: Icons.warning_amber_rounded,
  ),
  _ => (
    title: 'Ready to travel',
    body: 'Everyone’s documents cover the whole trip.',
    color: Palette.green,
    soft: Palette.greenSoft,
    icon: Icons.check_circle_outline,
  ),
};

class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.approved});
  final bool approved;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: approved ? Palette.greenSoft : Palette.goldSoft,
      borderRadius: BorderRadius.circular(99),
    ),
    child: Text(
      approved ? 'Approved' : 'Waiting for your approval',
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: approved ? Palette.green : Palette.goldText,
      ),
    ),
  );
}

// --- Trips list -------------------------------------------------------------------------------

class TripsScreen extends StatelessWidget {
  const TripsScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Trips')),
    bottomNavigationBar: SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
        child: FilledButton.icon(
          key: const Key('trip-new'),
          onPressed: () => context.push('/trip/new'),
          icon: const Icon(Icons.flight_takeoff),
          label: const Text('Plan a trip'),
        ),
      ),
    ),
    body: LoadView<List<TripPlan>>(
      load: () => Services.of(context).api.listTrips(),
      builder: (context, trips, reload) => RefreshIndicator(
        onRefresh: reload,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          children: [
            const _HowItWorks(),
            const SizedBox(height: 16),
            if (trips.isEmpty)
              const Text(
                'No trips yet. Tap Plan a trip to start.',
                style: TextStyle(color: Palette.muted, fontSize: 15),
              )
            else
              for (final t in trips) TripCard(trip: t, onChanged: reload),
          ],
        ),
      ),
    ),
  );
}

class _HowItWorks extends StatelessWidget {
  const _HowItWorks();

  @override
  Widget build(BuildContext context) => const Card(
    child: Padding(
      padding: EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'How trip plans work',
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
          ),
          SizedBox(height: 8),
          _Step(
            Icons.badge_outlined,
            'Daftar checks everyone’s visa, passport and Emirates ID for your dates, using the official rules.',
          ),
          _Step(
            Icons.wb_sunny_outlined,
            'It shows the weather at your destination.',
          ),
          _Step(
            Icons.list_alt,
            'It writes a day-by-day plan, a packing list and things to do before you leave.',
          ),
          _Step(
            Icons.verified_outlined,
            'You approve it or ask for changes. Nothing is booked or paid.',
          ),
        ],
      ),
    ),
  );
}

class _Step extends StatelessWidget {
  const _Step(this.icon, this.text);
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: Palette.primary),
        const SizedBox(width: 10),
        Expanded(
          child: Text(text, style: const TextStyle(fontSize: 14, height: 1.35)),
        ),
      ],
    ),
  );
}

/// One trip: where, when, the verdict and whether it is approved. Also used on Home.
class TripCard extends StatelessWidget {
  const TripCard({super.key, required this.trip, this.onChanged, this.label});
  final TripPlan trip;
  final Future<void> Function()? onChanged;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final v = verdictOf(trip.verdict);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Palette.surface,
        elevation: 1.5,
        shadowColor: const Color(0x2214284B),
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          key: Key('trip-${trip.id}'),
          borderRadius: BorderRadius.circular(16),
          onTap: () async {
            await context.push('/trip/${trip.id}', extra: trip);
            await onChanged?.call();
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (label != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      tr(label!)
                          .toUpperCase(), // translate first: Arabic has no case
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.6,
                        color: Palette.goldText,
                      ),
                    ),
                  ),
                Row(
                  children: [
                    const Icon(Icons.flight_takeoff, color: Palette.primary),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        trip.destination.name,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  tripDates(trip),
                  style: const TextStyle(color: Palette.muted, fontSize: 14),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 10,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(v.icon, size: 18, color: v.color),
                        const SizedBox(width: 6),
                        Text(
                          v.title,
                          style: TextStyle(
                            color: v.color,
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                    StatusChip(approved: trip.approved),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// --- New trip ---------------------------------------------------------------------------------

class NewTripScreen extends StatefulWidget {
  const NewTripScreen({super.key});

  @override
  State<NewTripScreen> createState() => _NewTripScreenState();
}

class _NewTripScreenState extends State<NewTripScreen> {
  final _search = TextEditingController();
  final _purpose = TextEditingController();
  Timer? _debounce;
  List<Place> _results = const [];
  bool _searching = false;
  Place? _place;
  DateTime? _depart;
  DateTime? _back;
  List<Person>? _people;
  final Set<String> _going = {};
  String? _error;
  bool _busy = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_people == null) {
      _people = const [];
      Services.of(context).api.listPeople().then((people) {
        if (!mounted) return;
        setState(() {
          _people = people;
          _going.addAll(people.map((p) => p.id));
        });
      }).ignore();
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    _purpose.dispose();
    super.dispose();
  }

  void _onSearch(String text) {
    _debounce?.cancel();
    if (text.trim().length < 2) {
      setState(() => _results = const []);
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 350), () async {
      setState(() => _searching = true);
      try {
        final found = await Services.of(context).api.places(text);
        if (mounted && _search.text == text) setState(() => _results = found);
      } on ApiException catch (e) {
        if (mounted) setState(() => _error = e.message);
      } finally {
        if (mounted) setState(() => _searching = false);
      }
    });
  }

  Future<void> _pick(bool depart) async {
    final now = Services.of(context).now();
    final today = DateTime(now.year, now.month, now.day);
    final first = depart ? today : (_depart ?? today);
    final picked = await showDatePicker(
      context: context,
      initialDate: (depart ? _depart : _back) ?? first,
      firstDate: first,
      lastDate: DateTime(now.year + 2),
      helpText: tr(depart ? 'Leaving on' : 'Back on'),
    );
    if (picked == null) return;
    setState(() {
      if (depart) {
        _depart = picked;
        if (_back != null && _back!.isBefore(picked)) _back = null;
      } else {
        _back = picked;
      }
    });
  }

  Future<void> _make() async {
    if (_place == null) {
      setState(() => _error = 'Choose where you are going.');
      return;
    }
    if (_depart == null || _back == null) {
      setState(() => _error = 'Choose when you leave and when you are back.');
      return;
    }
    if (_going.isEmpty) {
      setState(() => _error = 'Choose who is travelling.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final everyone = _going.length == (_people?.length ?? 0);
    try {
      final trip = await Services.of(context).api.createTrip(
        destination: _place!,
        depart: _depart!,
        back: _back!,
        people: everyone ? const [] : _going.toList(),
        purpose: _purpose.text,
      );
      if (mounted) context.pushReplacement('/trip/${trip.id}', extra: trip);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final people = _people ?? const [];
    return Scaffold(
      appBar: AppBar(title: const Text('Plan a trip')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: [
          const _Label('1. Where are you going?'),
          if (_place == null) ...[
            TextField(
              key: const Key('trip-search'),
              controller: _search,
              onChanged: _onSearch,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: tr('City, e.g. London'),
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searching
                    ? const Padding(
                        padding: EdgeInsets.all(14),
                        child: SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : null,
              ),
            ),
            for (final p in _results)
              ListTile(
                key: Key('place-${p.name}-${p.countryCode}'),
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.place_outlined),
                title: Text(p.name),
                subtitle: Text(p.detail),
                onTap: () => setState(() {
                  _place = p;
                  _results = const [];
                  _error = null;
                }),
              ),
          ] else
            Card(
              child: ListTile(
                leading: const Icon(Icons.place, color: Palette.primary),
                title: Text(_place!.name),
                subtitle: Text(_place!.detail),
                trailing: TextButton(
                  onPressed: () => setState(() {
                    _place = null;
                    _search.clear();
                  }),
                  child: const Text('Change'),
                ),
              ),
            ),
          const SizedBox(height: 18),
          const _Label('2. When?'),
          Row(
            children: [
              Expanded(
                child: DateButton(
                  key: const Key('trip-depart'),
                  label: 'Leaving',
                  date: _depart,
                  onTap: () => _pick(true),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DateButton(
                  key: const Key('trip-back'),
                  label: 'Back',
                  date: _back,
                  onTap: () => _pick(false),
                ),
              ),
            ],
          ),
          if (people.length > 1) ...[
            const SizedBox(height: 18),
            const _Label('3. Who is travelling?'),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final p in people)
                  FilterChip(
                    label: Text(p.isSelf ? tr('You') : p.name.split(' ').first),
                    selected: _going.contains(p.id),
                    onSelected: (on) => setState(
                      () => on ? _going.add(p.id) : _going.remove(p.id),
                    ),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 18),
          _Label(
            people.length > 1
                ? '4. What is the trip for? (optional)'
                : '3. What is the trip for? (optional)',
          ),
          TextField(
            key: const Key('trip-purpose'),
            controller: _purpose,
            maxLength: 120,
            decoration: InputDecoration(
              hintText: tr('e.g. family visit, holiday, work'),
            ),
          ),
          const SizedBox(height: 8),
          FilledButton.icon(
            key: const Key('trip-make'),
            onPressed: _busy ? null : _make,
            icon: const Icon(Icons.auto_awesome),
            label: Text(
              _busy ? 'Checking documents and weather…' : 'Make my trip plan',
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Daftar never books or pays for anything. You approve the plan or ask for changes.',
            style: TextStyle(color: Palette.muted, fontSize: 13),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(_error!, style: const TextStyle(color: Palette.red)),
            ),
        ],
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      text,
      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
    ),
  );
}

class DateButton extends StatelessWidget {
  const DateButton({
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

// --- One trip plan ----------------------------------------------------------------------------

class TripPlanScreen extends StatefulWidget {
  const TripPlanScreen({super.key, required this.tripId, this.initial});
  final String tripId;
  final TripPlan? initial;

  @override
  State<TripPlanScreen> createState() => _TripPlanScreenState();
}

class _TripPlanScreenState extends State<TripPlanScreen> {
  late TripPlan? _trip = widget.initial;
  String? _error;
  bool _busy = false;
  final Set<int> _packed = {};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_trip == null && _error == null) _load();
  }

  Future<void> _load() async {
    try {
      final t = await Services.of(context).api.getTrip(widget.tripId);
      if (mounted) setState(() => _trip = t);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _run(Future<TripPlan> Function() call, String done) async {
    setState(() => _busy = true);
    try {
      final t = await call();
      if (!mounted) return;
      setState(() {
        _trip = t;
        _packed.clear();
      });
      showMessage(context, tr(done));
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _askForChanges() async {
    final controller = TextEditingController();
    final feedback = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('What should change?'),
        content: TextField(
          key: const Key('trip-feedback'),
          controller: controller,
          autofocus: true,
          maxLength: 300,
          maxLines: 3,
          decoration: InputDecoration(
            hintText: tr(
              'e.g. fewer activities, more time with family, a day trip',
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const Key('trip-feedback-send'),
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Rewrite plan'),
          ),
        ],
      ),
    );
    if (feedback == null || feedback.length < 2 || !mounted) return;
    final api = Services.of(context).api;
    await _run(
      () => api.reviseTrip(widget.tripId, feedback),
      'Plan rewritten. Approve it when it looks right.',
    );
  }

  Future<void> _delete() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this trip?'),
        content: const Text('The plan is removed from Daftar.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    try {
      await Services.of(context).api.deleteTrip(widget.tripId);
      if (mounted) context.pop();
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = _trip;
    final api = Services.of(context).api;
    return Scaffold(
      appBar: AppBar(
        title: Text(t?.destination.name ?? tr('Trip')),
        actions: [
          if (t != null)
            IconButton(
              tooltip: tr('Delete trip'),
              icon: const Icon(Icons.delete_outline),
              onPressed: _delete,
            ),
        ],
      ),
      bottomNavigationBar: t == null
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        key: const Key('trip-revise'),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 50),
                        ),
                        onPressed: _busy ? null : _askForChanges,
                        child: const Text('Ask for changes'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        key: const Key('trip-approve'),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 50),
                        ),
                        onPressed: _busy || t.approved
                            ? null
                            : () => _run(
                                () => api.approveTrip(widget.tripId),
                                'Trip plan approved. Nothing has been booked.',
                              ),
                        child: Text(t.approved ? 'Approved' : 'Approve plan'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
      body: t == null
          ? Center(
              child: _error != null
                  ? Text(_error!)
                  : const CircularProgressIndicator(),
            )
          : Stack(
              children: [
                _TripBody(
                  trip: t,
                  packed: _packed,
                  onPack: (i) => setState(
                    () => _packed.contains(i)
                        ? _packed.remove(i)
                        : _packed.add(i),
                  ),
                ),
                if (_busy) const LinearProgressIndicator(),
              ],
            ),
    );
  }
}

class _TripBody extends StatelessWidget {
  const _TripBody({
    required this.trip,
    required this.packed,
    required this.onPack,
  });

  final TripPlan trip;
  final Set<int> packed;
  final void Function(int) onPack;

  @override
  Widget build(BuildContext context) {
    final v = verdictOf(trip.verdict);
    final problems = [
      for (final f in trip.findings)
        if (f.level != 'ok') f,
    ];
    final fine = trip.findings.length - problems.length;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      children: [
        Text(
          tripDates(trip),
          style: const TextStyle(color: Palette.muted, fontSize: 14),
        ),
        const SizedBox(height: 6),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: StatusChip(approved: trip.approved),
        ),
        const SizedBox(height: 14),
        // 1. Can we go? (code, official rules)
        Container(
          key: const Key('trip-verdict'),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: v.soft,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(v.icon, color: v.color, size: 28),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      v.title,
                      style: TextStyle(
                        color: v.color,
                        fontWeight: FontWeight.w700,
                        fontSize: 17,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(v.body, style: const TextStyle(height: 1.35)),
                  ],
                ),
              ),
            ],
          ),
        ),
        for (final f in problems) _Finding(finding: f),
        if (fine > 0)
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 4),
            child: Text(
              '${tr('Documents that are fine for this trip:')} $fine',
              style: const TextStyle(color: Palette.green, fontSize: 13),
            ),
          ),
        const SizedBox(height: 18),
        // 2. Weather there
        _Section(
          icon: Icons.wb_sunny_outlined,
          title: '${tr('Weather in')} ${trip.destination.name}',
        ),
        if (trip.forecastCovered && trip.forecast.isNotEmpty) ...[
          for (final d in trip.forecast.take(7)) DayRow(day: d),
          if (trip.forecast.length > 7 ||
              trip.nights + 1 > trip.forecast.length)
            const Text(
              'More days appear as the trip gets closer.',
              style: TextStyle(color: Palette.muted, fontSize: 13),
            ),
          const WeatherCredit(),
        ] else
          Text(
            trip.forecastFrom == null
                ? tr('The forecast is not available right now.')
                : '${tr('The forecast is available from')} ${formatDate(trip.forecastFrom!)}.',
            style: const TextStyle(color: Palette.muted),
          ),
        const SizedBox(height: 18),
        // 3. The plan (model, or code)
        const _Section(icon: Icons.route_outlined, title: 'Your plan'),
        if (trip.summary.isNotEmpty)
          Text(trip.summary, style: const TextStyle(fontSize: 15, height: 1.4)),
        const SizedBox(height: 8),
        for (final d in trip.days) _DayTile(day: d),
        if (trip.wordedBy == 'code')
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              'A short plan written from your documents and the forecast. For a day-by-day plan, turn on server processing in Privacy, then tap Ask for changes.',
              style: const TextStyle(
                color: Palette.muted,
                fontSize: 13,
                height: 1.35,
              ),
            ),
          ),
        const SizedBox(height: 18),
        // 4. Packing
        const _Section(icon: Icons.luggage_outlined, title: 'Packing list'),
        for (var i = 0; i < trip.packing.length; i++)
          CheckboxListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: packed.contains(i),
            onChanged: (_) => onPack(i),
            title: Text(trip.packing[i]),
          ),
        if (trip.todos.isNotEmpty) ...[
          const SizedBox(height: 18),
          const _Section(icon: Icons.checklist, title: 'Before you leave'),
          for (final t in trip.todos)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 6),
                    child: Icon(Icons.circle, size: 7, color: Palette.muted),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(t, style: const TextStyle(height: 1.35)),
                  ),
                ],
              ),
            ),
        ],
        const SizedBox(height: 16),
        const Text(
          'Daftar never books or pays for anything.',
          style: TextStyle(color: Palette.muted, fontSize: 12),
        ),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.icon, required this.title});
  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      children: [
        Icon(icon, size: 20, color: Palette.primary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );
}

class _Finding extends StatelessWidget {
  const _Finding({required this.finding});
  final TripFinding finding;

  @override
  Widget build(BuildContext context) {
    final v = verdictOf(finding.level);
    return Card(
      margin: const EdgeInsets.only(top: 8),
      child: ListTile(
        leading: Icon(v.icon, color: v.color),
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

class _DayTile extends StatelessWidget {
  const _DayTile({required this.day});
  final TripDay day;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 52,
          padding: const EdgeInsets.symmetric(vertical: 6),
          decoration: BoxDecoration(
            color: Palette.primarySoft,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            children: [
              Text(
                '${day.date.day}',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 17,
                ),
              ),
              Text(
                weekdayShort(day.date),
                style: const TextStyle(fontSize: 11, color: Palette.muted),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                day.title,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              for (final i in day.items)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    '• $i',
                    style: const TextStyle(color: Palette.muted, height: 1.35),
                  ),
                ),
            ],
          ),
        ),
      ],
    ),
  );
}
