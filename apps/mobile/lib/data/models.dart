/// Shapes returned by the Daftar API (services/api/app/models.py).
library;

DateTime? _date(Object? v) => v == null ? null : DateTime.parse(v as String);

class Me {
  const Me({
    required this.id,
    required this.language,
    required this.consentServerProcessing,
    required this.consentFamilyData,
    this.autoApprove = const {},
  });

  final String id;
  final String language;
  final bool consentServerProcessing;
  final bool consentFamilyData;

  /// E-020: step kinds that go ahead without asking (reminder, checklist, calendar_event).
  final Set<String> autoApprove;

  factory Me.fromJson(Map<String, dynamic> j) => Me(
    id: j['id'] as String,
    language: j['language'] as String,
    consentServerProcessing: j['consent_server_processing'] as bool,
    consentFamilyData: j['consent_family_data'] as bool,
    autoApprove: {
      for (final k in (j['auto_approve'] as List?) ?? const []) '$k',
    },
  );
}

class Person {
  const Person({required this.id, required this.name, required this.relation});

  final String id;
  final String name;
  final String relation;

  bool get isSelf => relation == 'self';

  factory Person.fromJson(Map<String, dynamic> j) => Person(
    id: j['id'] as String,
    name: j['name'] as String,
    relation: j['relation'] as String,
  );
}

enum DocType {
  emiratesId('emirates_id', 'Emirates ID'),
  residenceVisa('residence_visa', 'Residence visa'),
  tenancyContract('tenancy_contract', 'Tenancy contract'),
  healthInsurance('health_insurance', 'Health insurance'),
  passport('passport', 'Passport'),
  other('other', 'Other document');

  const DocType(this.api, this.label);
  final String api;
  final String label;

  static DocType fromApi(String value) => DocType.values.firstWhere(
    (t) => t.api == value,
    orElse: () => DocType.other,
  );
}

class Document {
  const Document({
    required this.id,
    required this.personId,
    required this.type,
    required this.status,
    required this.expiryDate,
    required this.issueDate,
    required this.needsConfirming,
    this.fields = const {},
    this.confidence = const {},
    this.match,
  });

  final String id;
  final String personId;
  final DocType type;
  final String status;
  final DateTime? expiryDate;
  final DateTime? issueDate;
  final List<String> needsConfirming;

  /// What the Reader read (id_number, name_en, ...), shown on the confirm screen.
  final Map<String, dynamic> fields;

  /// 0..1 per field; a date below 0.8 must be confirmed by the user.
  final Map<String, double> confidence;

  bool get needsConfirmation => status == 'needs_confirmation';

  /// D-052: an "other" card the user said has no expiry date. Never in the plan.
  bool get hasNoExpiry => status == 'confirmed' && expiryDate == null;

  /// What to call it: an "other" document by the title read from it (Library card).
  String get name {
    final title = '${fields['title'] ?? ''}'.trim();
    return type == DocType.other && title.isNotEmpty ? title : type.label;
  }

  /// D-053: disagrees with another copy; out of the plan until the user keeps one.
  bool get inConflict => status == 'conflict';

  /// Set on the answer to a save: this repeated, renewed or disagreed with a saved one.
  final DocumentMatch? match;

  factory Document.fromJson(Map<String, dynamic> j) => Document(
    id: j['id'] as String,
    personId: j['person_id'] as String,
    type: DocType.fromApi(j['type'] as String),
    status: j['status'] as String,
    expiryDate: _date(j['expiry_date']),
    issueDate: _date(j['issue_date']),
    needsConfirming: [
      for (final f in (j['needs_confirming'] as List? ?? [])) f as String,
    ],
    fields: (j['fields'] as Map<String, dynamic>?) ?? const {},
    confidence: {
      for (final e in ((j['confidence'] as Map?) ?? const {}).entries)
        '${e.key}': (e.value as num).toDouble(),
    },
    match: j['match'] == null
        ? null
        : DocumentMatch.fromJson(j['match'] as Map<String, dynamic>),
  );
}

/// D-053: how a saved document relates to one the user saved before.
class DocumentMatch {
  const DocumentMatch({required this.kind, required this.message});

  /// duplicate, replaced, older or conflict.
  final String kind;

  /// What happened, in words for the user (from the server).
  final String message;

  bool get isConflict => kind == 'conflict';

  factory DocumentMatch.fromJson(Map<String, dynamic> j) =>
      DocumentMatch(kind: j['kind'] as String, message: j['message'] as String);
}

/// E-011: one line of the activity feed (from the audit log; no document contents).
class ActivityEvent {
  const ActivityEvent({
    required this.at,
    required this.who,
    required this.kind,
    required this.text,
  });

  final DateTime at;

  /// you, daftar or system.
  final String who;
  final String kind;
  final String text;

  factory ActivityEvent.fromJson(Map<String, dynamic> j) => ActivityEvent(
    at: DateTime.parse(j['at'] as String).toLocal(),
    who: j['who'] as String,
    kind: j['kind'] as String,
    text: j['text'] as String,
  );
}

/// E-012: what the official renewal form asks for, copied from the person's own documents.
/// Daftar never fills in or submits the form.
class FormPack {
  const FormPack({
    required this.service,
    required this.fields,
    this.links = const [],
    this.haveReady = const [],
    this.callScript,
    this.notes = const [],
    this.never = '',
  });

  final String service;
  final List<({String label, String? value})> fields;
  final List<({String label, String url, bool verified})> links;
  final List<String> haveReady;
  final String? callScript;
  final List<String> notes;
  final String never;

  factory FormPack.fromJson(Map<String, dynamic> j) => FormPack(
    service: j['service'] as String,
    fields: [
      for (final f in j['fields'] as List)
        (label: f['label'] as String, value: f['value'] as String?),
    ],
    links: [
      for (final l in (j['links'] as List?) ?? const [])
        (
          label: l['label'] as String,
          url: l['url'] as String,
          verified: l['verified'] as bool? ?? false,
        ),
    ],
    haveReady: [for (final h in (j['have_ready'] as List?) ?? const []) '$h'],
    callScript: j['call_script'] as String?,
    notes: [for (final n in (j['notes'] as List?) ?? const []) '$n'],
    never: j['never'] as String? ?? '',
  );
}

/// E-014: one result of a trip check. level: stop, warn or ok.
class TripFinding {
  const TripFinding({
    required this.person,
    required this.level,
    required this.text,
    this.source,
  });

  final String person;
  final String level;
  final String text;
  final String? source;

  factory TripFinding.fromJson(Map<String, dynamic> j) => TripFinding(
    person: j['person'] as String,
    level: j['level'] as String,
    text: j['text'] as String,
    source: j['source'] as String?,
  );
}

/// E-015: official fees for renewals due soon. amountAed null = no official figure yet.
class CostItem {
  const CostItem({
    required this.person,
    required this.document,
    required this.due,
    required this.amountAed,
    required this.detail,
    this.source,
  });

  final String person;
  final String document;
  final DateTime due;
  final int? amountAed;
  final String detail;
  final String? source;

  factory CostItem.fromJson(Map<String, dynamic> j) => CostItem(
    person: j['person'] as String? ?? '',
    document: j['document'] as String,
    due: DateTime.parse(j['due'] as String),
    amountAed: j['amount_aed'] as int?,
    detail: j['detail'] as String,
    source: j['source'] as String?,
  );
}

class CostEstimate {
  const CostEstimate({
    required this.days,
    required this.totalAed,
    required this.toValidate,
    required this.items,
    this.excludes = '',
  });

  final int days;
  final int totalAed;
  final int toValidate;
  final List<CostItem> items;
  final String excludes;

  factory CostEstimate.fromJson(Map<String, dynamic> j) => CostEstimate(
    days: j['days'] as int,
    totalAed: j['total_aed'] as int,
    toValidate: j['to_validate'] as int,
    items: [
      for (final i in j['items'] as List)
        CostItem.fromJson(i as Map<String, dynamic>),
    ],
    excludes: j['excludes'] as String? ?? '',
  );
}

/// D-054: Daftar's reply to a typed question. A decline names the official channel to use.
class AskReply {
  const AskReply({
    required this.kind,
    required this.text,
    this.category,
    this.channelName,
    this.channelUrls = const [],
  });

  /// answer or decline.
  final String kind;
  final String text;
  final String? category;
  final String? channelName;
  final List<String> channelUrls;

  bool get declined => kind == 'decline';

  factory AskReply.fromJson(Map<String, dynamic> j) {
    final channel = j['channel'] as Map<String, dynamic>?;
    return AskReply(
      kind: j['kind'] as String,
      text: j['text'] as String,
      category: j['category'] as String?,
      channelName: channel?['name'] as String?,
      channelUrls: [
        for (final u in (channel?['urls'] as List? ?? [])) u as String,
      ],
    );
  }
}

/// What server reading found (POST /documents/read).
class ReadResult {
  const ReadResult({
    required this.document,
    required this.suspiciousText,
    this.ownerMismatch = false,
  });

  final Document document;

  /// The document had text aimed at an AI. Daftar ignored it.
  final bool suspiciousText;

  /// D-060: the name on it doesn't match the person it was added to.
  final bool ownerMismatch;

  factory ReadResult.fromJson(Map<String, dynamic> j) => ReadResult(
    document: Document.fromJson(j['document'] as Map<String, dynamic>),
    suspiciousText: j['suspicious_text'] as bool? ?? false,
    ownerMismatch: j['owner_mismatch'] as bool? ?? false,
  );
}

class PlanAction {
  const PlanAction({
    required this.id,
    required this.stepOrder,
    required this.kind,
    required this.title,
    required this.status,
    this.payload = const {},
  });

  final String id;
  final int stepOrder;
  final String kind;
  final String title;
  final String status;

  /// What the Planner (D-035) wrote: step, step_title, why, date, items, to/subject/body,
  /// doc_type, due_date, simulated, official_channel. Older plans have none of it.
  final Map<String, dynamic> payload;

  bool get isProposed => status == 'proposed';

  /// The plan step this action belongs to (1, 2, ...). Falls back to the action's own order.
  int get step => (payload['step'] as int?) ?? stepOrder;
  String? get stepTitle => payload['step_title'] as String?;
  String? get why => payload['why'] as String?;
  DateTime? get date => DateTime.tryParse((payload['date'] as String?) ?? '');
  List<String> get items => [
    for (final i in (payload['items'] as List?) ?? const []) '$i',
  ];
  String? get draftTo => payload['to'] as String?;
  String? get draftSubject => payload['subject'] as String?;
  String? get draftBody => payload['body'] as String?;
  bool get simulated => payload['simulated'] == true;
  String? get officialChannel => payload['official_channel'] as String?;
  String? get documentId => payload['document_id'] as String?;

  /// E-013: an appointment to book (medical_fitness, biometrics), its note and the
  /// official booking links. The user books it; Daftar only says when and where.
  String? get appointment => payload['appointment'] as String?;
  String? get note => payload['note'] as String?;
  List<({String label, String url, bool verified})> get links => [
    for (final l in (payload['links'] as List?) ?? const [])
      (
        label: l['label'] as String,
        url: l['url'] as String,
        verified: l['verified'] as bool? ?? false,
      ),
  ];
  String? get docType => payload['doc_type'] as String?;
  Set<int> get checked => {
    for (final i in (payload['checked'] as List?) ?? const []) i as int,
  };
  bool get isApproved => status == 'approved';
  bool get edited => payload['edited'] == true;

  /// E-020: approved by Daftar under the user's own setting.
  bool get autoApproved => payload['auto_approved'] == true;
  bool get isDone => status == 'done';

  PlanAction withStatus(String s) => PlanAction(
    id: id,
    stepOrder: stepOrder,
    kind: kind,
    title: title,
    status: s,
    payload: payload,
  );

  factory PlanAction.fromJson(Map<String, dynamic> j) => PlanAction(
    id: j['id'] as String,
    stepOrder: j['step_order'] as int,
    kind: j['kind'] as String,
    title: j['title'] as String,
    status: j['status'] as String,
    payload: (j['payload'] as Map<String, dynamic>?) ?? const {},
  );
}

class Plan {
  const Plan({required this.id, required this.summary, required this.actions});

  final String id;
  final String? summary;
  final List<PlanAction> actions;

  int get pending => actions.where((a) => a.isProposed).length;

  factory Plan.fromJson(Map<String, dynamic> j) => Plan(
    id: j['id'] as String,
    summary: j['summary'] as String?,
    actions: [
      for (final a in j['actions'] as List)
        PlanAction.fromJson(a as Map<String, dynamic>),
    ],
  );
}

/// What the user typed or the on-device Reader produced, ready to save.
class DocumentDraft {
  const DocumentDraft({
    required this.personId,
    required this.type,
    this.issueDate,
    this.expiryDate,
    this.confidence = const {},
  });

  final String personId;
  final DocType type;
  final DateTime? issueDate;
  final DateTime? expiryDate;
  final Map<String, double> confidence;

  Map<String, dynamic> toJson() => {
    'person_id': personId,
    'type': type.api,
    if (issueDate != null) 'issue_date': _iso(issueDate!),
    if (expiryDate != null) 'expiry_date': _iso(expiryDate!),
    'confidence': confidence,
  };
}

String _iso(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
String isoDate(DateTime d) => _iso(d);

/// E-022: one day of weather (Open-Meteo, via the API).
class DayWeather {
  const DayWeather({
    required this.date,
    required this.condition,
    required this.icon,
    this.high,
    this.low,
    this.rainChance,
    this.uv,
  });

  final DateTime date;
  final String condition;
  final String icon; // clear, partly, cloudy, fog, rain, snow, storm
  final int? high;
  final int? low;
  final int? rainChance;
  final double? uv;

  factory DayWeather.fromJson(Map<String, dynamic> j) => DayWeather(
    date: DateTime.parse(j['date'] as String),
    condition: j['condition'] as String,
    icon: j['icon'] as String,
    high: (j['temp_max_c'] as num?)?.round(),
    low: (j['temp_min_c'] as num?)?.round(),
    rainChance: (j['rain_chance_pct'] as num?)?.round(),
    uv: (j['uv_index_max'] as num?)?.toDouble(),
  );
}

/// E-022: weather now and the next days, for Home.
class WeatherReport {
  const WeatherReport({
    required this.place,
    required this.located,
    required this.temperature,
    required this.feelsLike,
    required this.condition,
    required this.icon,
    required this.isDay,
    required this.humidity,
    required this.wind,
    required this.days,
    required this.advice,
  });

  /// A UAE city near the phone, or null ("Your location").
  final String? place;
  final bool located;
  final int temperature;
  final int feelsLike;
  final String condition;
  final String icon;
  final bool isDay;
  final int? humidity;
  final int wind;
  final List<DayWeather> days;
  final List<String> advice;

  DayWeather? get today => days.isEmpty ? null : days.first;

  factory WeatherReport.fromJson(Map<String, dynamic> j) {
    final c = j['current'] as Map<String, dynamic>;
    return WeatherReport(
      place: j['place'] as String?,
      located: j['located'] as bool? ?? false,
      temperature: (c['temperature_c'] as num).round(),
      feelsLike: (c['feels_like_c'] as num).round(),
      condition: c['condition'] as String,
      icon: c['icon'] as String,
      isDay: c['is_day'] as bool? ?? true,
      humidity: (c['humidity_pct'] as num?)?.round(),
      wind: (c['wind_kmh'] as num? ?? 0).round(),
      days: [
        for (final d in j['days'] as List? ?? const [])
          DayWeather.fromJson(d as Map<String, dynamic>),
      ],
      advice: [for (final a in j['advice'] as List? ?? const []) a as String],
    );
  }
}

/// E-023: a city to travel to (from the API's place search).
class Place {
  const Place({
    required this.name,
    required this.latitude,
    required this.longitude,
    this.region,
    this.country,
    this.countryCode,
  });

  final String name;
  final String? region;
  final String? country;
  final String? countryCode;
  final double latitude;
  final double longitude;

  String get detail => [
    region,
    country,
  ].whereType<String>().where((s) => s.isNotEmpty).join(', ');

  factory Place.fromJson(Map<String, dynamic> j) => Place(
    name: j['name'] as String,
    region: j['region'] as String?,
    country: j['country'] as String?,
    countryCode: j['country_code'] as String?,
    latitude: (j['latitude'] as num).toDouble(),
    longitude: (j['longitude'] as num).toDouble(),
  );

  Map<String, dynamic> toJson() => {
    'name': name,
    'region': region,
    'country': country,
    'country_code': countryCode,
    'latitude': latitude,
    'longitude': longitude,
  };
}

class TripDay {
  const TripDay({required this.date, required this.title, required this.items});
  final DateTime date;
  final String title;
  final List<String> items;

  factory TripDay.fromJson(Map<String, dynamic> j) => TripDay(
    date: DateTime.parse(j['date'] as String),
    title: j['title'] as String,
    items: [for (final i in j['items'] as List? ?? const []) i as String],
  );
}

/// E-023: a trip plan. The document check is code; the forecast is Open-Meteo; the wording is
/// the planner model's (or code's, `wordedBy == 'code'`). Draft until the user approves it.
class TripPlan {
  const TripPlan({
    required this.id,
    required this.destination,
    required this.depart,
    required this.back,
    required this.status,
    required this.verdict,
    required this.findings,
    required this.forecastCovered,
    required this.forecast,
    required this.summary,
    required this.days,
    required this.packing,
    required this.todos,
    required this.wordedBy,
    required this.revision,
    this.forecastFrom,
    this.purpose,
  });

  final String id;
  final Place destination;
  final DateTime depart;
  final DateTime back;
  final String status; // draft, approved
  final String verdict; // stop, warn, ok
  final List<TripFinding> findings;
  final bool forecastCovered;
  final DateTime? forecastFrom;
  final List<DayWeather> forecast;
  final String summary;
  final List<TripDay> days;
  final List<String> packing;
  final List<String> todos;
  final String wordedBy;
  final int revision;
  final String? purpose;

  bool get approved => status == 'approved';
  int get nights => back.difference(depart).inDays;

  factory TripPlan.fromJson(Map<String, dynamic> j) {
    final weather = j['weather'] as Map<String, dynamic>? ?? const {};
    final plan = j['plan'] as Map<String, dynamic>? ?? const {};
    final from = weather['from'] as String?;
    return TripPlan(
      id: j['id'] as String,
      destination: Place.fromJson(j['destination'] as Map<String, dynamic>),
      depart: DateTime.parse(j['depart'] as String),
      back: DateTime.parse(j['back'] as String),
      status: j['status'] as String,
      verdict: j['verdict'] as String,
      findings: [
        for (final f in j['findings'] as List? ?? const [])
          TripFinding.fromJson(f as Map<String, dynamic>),
      ],
      forecastCovered: weather['covered'] as bool? ?? false,
      forecastFrom: from == null ? null : DateTime.parse(from),
      forecast: [
        for (final d in weather['days'] as List? ?? const [])
          DayWeather.fromJson(d as Map<String, dynamic>),
      ],
      summary: plan['summary'] as String? ?? '',
      days: [
        for (final d in plan['days'] as List? ?? const [])
          TripDay.fromJson(d as Map<String, dynamic>),
      ],
      packing: [
        for (final p in plan['packing'] as List? ?? const []) p as String,
      ],
      todos: [for (final p in plan['todos'] as List? ?? const []) p as String],
      wordedBy: j['worded_by'] as String? ?? 'code',
      revision: j['revision'] as int? ?? 1,
      purpose: j['purpose'] as String?,
    );
  }
}
