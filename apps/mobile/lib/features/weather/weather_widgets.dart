import 'package:flutter/material.dart' hide Text;
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/l10n.dart';
import '../../app/services.dart';
import '../../app/theme.dart';
import '../../data/location.dart';
import '../../data/models.dart';
import '../../widgets/text.dart';

/// E-022: Open-Meteo's icon names to Material icons.
IconData weatherIcon(String icon, {bool isDay = true}) => switch (icon) {
  'clear' => isDay ? Icons.wb_sunny_rounded : Icons.nightlight_round,
  'partly' => isDay ? Icons.wb_cloudy_outlined : Icons.nights_stay_outlined,
  'cloudy' => Icons.cloud_rounded,
  'fog' => Icons.foggy,
  'rain' => Icons.umbrella_rounded,
  'snow' => Icons.ac_unit_rounded,
  'storm' => Icons.thunderstorm_rounded,
  _ => Icons.cloud_outlined,
};

Color weatherTint(String icon) => switch (icon) {
  'clear' || 'partly' => const Color(0xFFC8871A),
  'rain' || 'storm' => const Color(0xFF2F6DB5),
  _ => Palette.grey,
};

const _weekdaysEn = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _weekdaysAr = [
  'الإثنين',
  'الثلاثاء',
  'الأربعاء',
  'الخميس',
  'الجمعة',
  'السبت',
  'الأحد',
];

String weekdayShort(DateTime d) =>
    (isArabic ? _weekdaysAr : _weekdaysEn)[d.weekday - 1];

/// Numbers that must read left to right inside Arabic text ("23°–30°", not "°30–°23").
String ltr(String s) => '\u2066$s\u2069';

String placeLabel(WeatherReport w) => w.place != null
    ? tr(w.place!)
    : w.located
    ? tr('Your location')
    : tr('Dubai');

/// Loads the weather for Home: the phone's position when the user has allowed it, else Dubai.
Future<WeatherReport> loadWeather(
  BuildContext context, {
  bool askForLocation = false,
}) async {
  final services = Services.of(context);
  final where = await services.location.locate(ask: askForLocation);
  return services.api.weather(lat: where?.lat, lon: where?.lon);
}

/// Home's weather card. Loads on its own, so a weather outage never blocks Home.
class WeatherCard extends StatefulWidget {
  const WeatherCard({super.key});

  @override
  State<WeatherCard> createState() => _WeatherCardState();
}

class _WeatherCardState extends State<WeatherCard> {
  WeatherReport? _weather;
  LocationAccess? _access;
  bool _failed = false;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _load();
    }
  }

  Future<void> _load({bool ask = false}) async {
    final location = Services.of(context).location;
    try {
      final w = await loadWeather(context, askForLocation: ask);
      final access = await location.access();
      if (!mounted) return;
      setState(() {
        _weather = w;
        _access = access;
        _failed = false;
      });
    } on Exception {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final w = _weather;
    if (w == null) {
      return _Shell(
        child: Row(
          children: [
            const Icon(Icons.cloud_outlined, color: Palette.muted),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                _failed ? "Weather isn't available right now." : 'Weather…',
                style: const TextStyle(color: Palette.muted, fontSize: 14),
              ),
            ),
          ],
        ),
      );
    }
    final today = w.today;
    return _Shell(
      onTap: () => context.push('/weather', extra: w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                weatherIcon(w.icon, isDay: w.isDay),
                size: 40,
                color: weatherTint(w.icon),
              ),
              const SizedBox(width: 12),
              Text(
                '${w.temperature}°',
                key: const Key('weather-temp'),
                style: const TextStyle(
                  fontSize: 34,
                  fontWeight: FontWeight.w700,
                  height: 1,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Short lines that may wrap: the phone's width and font size vary.
                    Text(
                      w.condition,
                      key: const Key('weather-condition'),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      placeLabel(w),
                      style: const TextStyle(
                        fontSize: 13,
                        color: Palette.muted,
                      ),
                    ),
                    Text(
                      [
                        '${tr('Feels like')} ${w.feelsLike}°',
                        if (today?.high != null && today?.low != null)
                          ltr('${today!.low}°–\u2060${today.high}°'),
                      ].join(' · '),
                      style: const TextStyle(
                        fontSize: 13,
                        color: Palette.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: Palette.muted),
            ],
          ),
          if (w.advice.isNotEmpty) ...[
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.tips_and_updates_outlined,
                  size: 18,
                  color: Palette.goldText,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    w.advice.first,
                    style: const TextStyle(fontSize: 13.5, height: 1.35),
                  ),
                ),
              ],
            ),
          ],
          if (!w.located && _access == LocationAccess.notAsked)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                key: const Key('weather-use-location'),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  minimumSize: const Size(0, 36),
                ),
                onPressed: () => _load(ask: true),
                icon: const Icon(Icons.my_location, size: 18),
                label: const Text('Use my location'),
              ),
            ),
        ],
      ),
    );
  }
}

class _Shell extends StatelessWidget {
  const _Shell({required this.child, this.onTap});
  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Palette.surface,
    elevation: 1.5,
    shadowColor: const Color(0x2214284B),
    borderRadius: BorderRadius.circular(18),
    child: InkWell(
      key: const Key('weather-card'),
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 12, 12),
        child: child,
      ),
    ),
  );
}

/// The next 7 days, with the source credited (Open-Meteo, CC BY 4.0).
class WeatherScreen extends StatefulWidget {
  const WeatherScreen({super.key, this.initial});
  final WeatherReport? initial;

  @override
  State<WeatherScreen> createState() => _WeatherScreenState();
}

class _WeatherScreenState extends State<WeatherScreen> {
  late WeatherReport? _w = widget.initial;
  bool _failed = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_w == null && !_failed) _reload();
  }

  Future<void> _reload() async {
    try {
      final w = await loadWeather(context);
      if (mounted) setState(() => _w = w);
    } on Exception {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final w = _w;
    return Scaffold(
      appBar: AppBar(title: const Text('Weather')),
      body: w == null
          ? Center(
              child: _failed
                  ? const Text("Weather isn't available right now.")
                  : const CircularProgressIndicator(),
            )
          : RefreshIndicator(
              onRefresh: _reload,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                children: [
                  Text(
                    placeLabel(w),
                    style: const TextStyle(fontSize: 15, color: Palette.muted),
                  ),
                  Row(
                    children: [
                      Icon(
                        weatherIcon(w.icon, isDay: w.isDay),
                        size: 56,
                        color: weatherTint(w.icon),
                      ),
                      const SizedBox(width: 14),
                      Text(
                        '${w.temperature}°',
                        style: const TextStyle(
                          fontSize: 52,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              w.condition,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              '${tr('Feels like')} ${w.feelsLike}°',
                              style: const TextStyle(color: Palette.muted),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (w.humidity != null)
                        _Fact(
                          Icons.water_drop_outlined,
                          '${tr('Humidity')} ${w.humidity}%',
                        ),
                      _Fact(Icons.air, '${tr('Wind')} ${w.wind} ${tr('km/h')}'),
                      if (w.today?.uv != null)
                        _Fact(
                          Icons.wb_sunny_outlined,
                          '${tr('UV')} ${w.today!.uv!.round()}',
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  for (final a in w.advice)
                    Card(
                      color: Palette.goldSoft,
                      child: ListTile(
                        leading: const Icon(
                          Icons.tips_and_updates_outlined,
                          color: Palette.goldText,
                        ),
                        title: Text(a, style: const TextStyle(height: 1.35)),
                      ),
                    ),
                  const SizedBox(height: 12),
                  const Text(
                    'Next 7 days',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 6),
                  for (final d in w.days)
                    DayRow(day: d, today: w.days.first.date),
                  const SizedBox(height: 16),
                  const WeatherCredit(),
                ],
              ),
            ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact(this.icon, this.text);
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Chip(
    avatar: Icon(icon, size: 18),
    label: Text(text),
    visualDensity: VisualDensity.compact,
  );
}

/// One forecast day: weekday, icon, words, rain chance, low–high.
class DayRow extends StatelessWidget {
  const DayRow({super.key, required this.day, this.today});
  final DayWeather day;
  final DateTime? today;

  @override
  Widget build(BuildContext context) {
    final isToday = today != null && day.date == today;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          SizedBox(
            width: 64,
            child: Text(
              isToday ? tr('Today') : weekdayShort(day.date),
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          Icon(weatherIcon(day.icon), color: weatherTint(day.icon), size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              day.condition,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Palette.muted),
            ),
          ),
          if ((day.rainChance ?? 0) >= 20) ...[
            const Icon(Icons.water_drop, size: 14, color: Color(0xFF2F6DB5)),
            Text(
              '${day.rainChance}%',
              style: const TextStyle(fontSize: 13, color: Color(0xFF2F6DB5)),
            ),
            const SizedBox(width: 10),
          ],
          Text(
            ltr('${day.low ?? '–'}° / ${day.high ?? '–'}°'),
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class WeatherCredit extends StatelessWidget {
  const WeatherCredit({super.key});

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: () => launchUrl(
      Uri.parse('https://open-meteo.com/'),
      mode: LaunchMode.externalApplication,
    ),
    child: const Padding(
      padding: EdgeInsets.symmetric(vertical: 6),
      child: Text(
        'Weather data by Open-Meteo.com',
        style: TextStyle(
          fontSize: 12,
          color: Palette.muted,
          decoration: TextDecoration.underline,
        ),
      ),
    ),
  );
}
