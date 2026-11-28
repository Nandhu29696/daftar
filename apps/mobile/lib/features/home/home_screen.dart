import 'package:flutter/material.dart' hide Text;
import 'package:go_router/go_router.dart';

import '../../widgets/text.dart';

import '../../app/l10n.dart';
import '../../app/services.dart';
import '../../app/theme.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';
import '../../widgets/guide.dart';
import '../trip/trip_screens.dart';
import '../weather/weather_widgets.dart';

class HomeData {
  const HomeData(
    this.plan,
    this.documents,
    this.people, [
    this.trips = const [],
  ]);
  final Plan? plan;
  final List<Document> documents;
  final List<Person> people;
  final List<TripPlan> trips;
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final services = Services.of(context);
    return LoadView<HomeData>(
      load: () async {
        services.api
            .getMe()
            .then((me) => appLanguage.value = me.language)
            .ignore();
        // Trips are extra: if they can't load, Home still shows.
        final trips = services.api.listTrips().catchError(
          (Object _) => <TripPlan>[],
        );
        final results = await Future.wait([
          services.api.getPlan(),
          services.api.listDocuments(),
          services.api.listPeople(),
        ]);
        return HomeData(
          results[0] as Plan?,
          results[1] as List<Document>,
          results[2] as List<Person>,
          await trips,
        );
      },
      builder: (context, data, reload) => GuideOnFirstRun(
        child: RefreshIndicator(
          onRefresh: reload,
          child: _HomeBody(data: data, today: services.now()),
        ),
      ),
    );
  }
}

class _HomeBody extends StatelessWidget {
  const _HomeBody({required this.data, required this.today});

  final HomeData data;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final names = {for (final p in data.people) p.id: p};
    final self = data.people.where((p) => p.isSelf).firstOrNull;
    final sorted = [...data.documents]
      ..sort(
        (a, b) => (a.expiryDate ?? DateTime(9999)).compareTo(
          b.expiryDate ?? DateTime(9999),
        ),
      );
    final comingUp = [
      for (final d in sorted)
        if ({
          Urgency.overdue,
          Urgency.now,
          Urgency.soon,
          Urgency.check,
        }.contains(urgencyOf(d, today)))
          d,
    ];
    final fine = [
      for (final d in sorted)
        if (!comingUp.contains(d)) d,
    ];
    final nextTrip = data.trips
        .where((t) => !t.back.isBefore(today))
        .firstOrNull;

    return ListView(
      // Room at the bottom so the last card can scroll above the docked + button.
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 72),
      children: [
        Text(
          self == null
              ? greeting(today)
              : '${greeting(today)}, ${self.name.split(' ').first}',
          style: const TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.2,
          ),
        ),
        Text(
          longDate(today),
          style: const TextStyle(fontSize: 15, color: Palette.muted),
        ),
        const SizedBox(height: 14),
        const WeatherCard(),
        const SizedBox(height: 14),
        _PlanCard(plan: data.plan),
        const SizedBox(height: 12),
        Row(
          children: [
            _QuickAction(
              key: const Key('open-ask'),
              icon: Icons.chat_bubble_outline,
              label: 'Ask Daftar',
              onTap: () => context.push('/ask'),
            ),
            const SizedBox(width: 8),
            _QuickAction(
              key: const Key('open-trip'),
              icon: Icons.flight_takeoff,
              label: 'Trips',
              onTap: () => context.push('/trip'),
            ),
            const SizedBox(width: 8),
            _QuickAction(
              key: const Key('open-costs'),
              icon: Icons.payments_outlined,
              label: 'Renewal fees',
              onTap: () => context.push('/costs'),
            ),
          ],
        ),
        if (nextTrip != null) ...[
          const SizedBox(height: 14),
          TripCard(trip: nextTrip, label: 'Next trip'),
        ],
        const SizedBox(height: 22),
        if (data.documents.isEmpty)
          const _EmptyDocuments()
        else ...[
          if (comingUp.isNotEmpty) ...[
            const _SectionTitle('Coming up', 'Renew or check these soon.'),
            for (final d in comingUp)
              _DocumentRow(doc: d, person: names[d.personId], today: today),
          ],
          if (fine.isNotEmpty) ...[
            const SizedBox(height: 8),
            const _SectionTitle('All good', 'Nothing to do for these yet.'),
            _FineGrid(docs: fine, people: names),
          ],
        ],
      ],
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({required this.plan});
  final Plan? plan;

  @override
  Widget build(BuildContext context) {
    final p = plan;
    final title = p == null
        ? 'No plan yet'
        : p.pending == 0
        ? 'Your plan · all decided'
        : 'Your plan · ${p.pending} ${p.pending == 1 ? 'action' : 'actions'} to approve';
    final body =
        p?.summary ??
        'Add your documents and Daftar will work out what to renew, and in what order.';
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Palette.primary, Color(0xFF223D6B)],
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [
          BoxShadow(
            color: Color(0x3314284B),
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr(title).toUpperCase(),
            style: const TextStyle(
              color: Palette.goldLight,
              fontSize: 13,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            body,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 19,
              height: 1.35,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            p == null
                ? 'Daftar orders renewals by the official rules.'
                : 'Nothing happens until you approve it.',
            style: const TextStyle(color: Palette.goldLight, fontSize: 13),
          ),
          const SizedBox(height: 12),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Palette.gold,
              foregroundColor: Palette.primary,
              minimumSize: const Size(0, 46),
            ),
            onPressed: () =>
                p == null ? context.push('/add') : context.push('/plan'),
            child: Text(p == null ? 'Add a document' : 'Review plan'),
          ),
        ],
      ),
    );
  }
}

/// A section on Home, with one line on what it means.
class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text, [this.hint]);
  final String text;
  final String? hint;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          text,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
        if (hint != null)
          Text(
            hint!,
            style: const TextStyle(fontSize: 13, color: Palette.muted),
          ),
      ],
    ),
  );
}

/// A "Coming up" row: a date block, what and whose, and how urgent (design: Home).
class _DocumentRow extends StatelessWidget {
  const _DocumentRow({
    required this.doc,
    required this.person,
    required this.today,
  });

  final Document doc;
  final Person? person;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final who = person == null
        ? ''
        : (person!.isSelf ? 'You' : '${person!.name} (${person!.relation})');
    final expiry = doc.expiryDate;
    final detail = expiry == null
        ? 'Expiry date needed'
        : relativeExpiry(expiry, today);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Palette.surface,
        elevation: 1.5,
        shadowColor: const Color(0x2214284B),
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => context.go('/documents'),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                SizedBox(
                  width: 44,
                  child: expiry == null
                      ? const Icon(Icons.event_busy, color: Palette.amber)
                      : Column(
                          children: [
                            Text(
                              '${expiry.day}',
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                height: 1,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              monthShort(expiry).toUpperCase(),
                              style: const TextStyle(
                                fontSize: 12,
                                color: Palette.muted,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ],
                        ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        doc.name,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        who.isEmpty ? detail : '$who · $detail',
                        style: const TextStyle(
                          fontSize: 14,
                          color: Palette.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                StatusPill.forUrgency(urgencyOf(doc, today)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "All good": small tiles, two per row (design: Home).
class _FineGrid extends StatelessWidget {
  const _FineGrid({required this.docs, required this.people});

  final List<Document> docs;
  final Map<String, Person> people;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final width = (box.maxWidth - 10) / 2;
      return Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          for (final d in docs)
            SizedBox(
              width: width,
              child: Material(
                color: Palette.surface,
                elevation: 1.5,
                shadowColor: const Color(0x2214284B),
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => context.go('/documents'),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _tileTitle(d, people[d.personId]),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          d.expiryDate == null
                              ? 'No expiry date'
                              : 'Valid to ${monthShort(d.expiryDate!)} '
                                    '${d.expiryDate!.year}',
                          style: const TextStyle(
                            fontSize: 13,
                            color: Palette.green,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      );
    },
  );

  static String _tileTitle(Document d, Person? p) =>
      p == null || p.isSelf ? d.name : '${d.name} · ${p.name}';
}

class _EmptyDocuments extends StatelessWidget {
  const _EmptyDocuments();

  @override
  Widget build(BuildContext context) => const Card(
    child: Padding(
      padding: EdgeInsets.all(18),
      child: Text(
        'No documents yet. Tap + to photograph your Emirates ID, visa, tenancy contract '
        'or insurance card.',
        style: TextStyle(fontSize: 15, color: Palette.muted, height: 1.4),
      ),
    ),
  );
}

/// Ask, trip check and fees: one row so the documents stay in view.
class _QuickAction extends StatelessWidget {
  const _QuickAction({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Expanded(
    child: OutlinedButton(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 64),
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      ),
      onPressed: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 22),
          const SizedBox(height: 4),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13),
          ),
        ],
      ),
    ),
  );
}
