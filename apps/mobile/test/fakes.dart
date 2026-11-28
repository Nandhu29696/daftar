import 'dart:async';

import 'package:daftar/data/api.dart';
import 'package:daftar/data/auth.dart';
import 'package:daftar/data/location.dart';
import 'package:daftar/data/models.dart';
import 'package:daftar/data/push.dart';
import 'package:flutter/foundation.dart';

class FakeAuth extends ChangeNotifier implements AuthService {
  FakeAuth({this.signedIn = true, this.confirmEmail = true});
  bool signedIn;

  /// Like the hosted project: new accounts must open an emailed link first.
  bool confirmEmail;
  bool recovering = false;
  String password = 'right';
  final resetEmailsSentTo = <String>[];
  final registered = <({String name, String email})>[];

  @override
  bool get isSignedIn => signedIn;

  @override
  String? get accessToken => signedIn ? 'token' : null;

  @override
  String? get email => signedIn ? 'aisha@example.test' : null;

  @override
  bool get isRecoveringPassword => recovering && signedIn;

  @override
  Future<void> signIn(String email, String password) async {
    if (password != this.password) {
      throw const SignInException("That email and password don't match.");
    }
    signedIn = true;
    notifyListeners();
  }

  @override
  bool googleAvailable = false;
  int googleSignIns = 0;

  @override
  Future<void> signInWithGoogle() async {
    googleSignIns++;
    signedIn = true;
    notifyListeners();
  }

  @override
  Future<void> signOut() async {
    signedIn = false;
    mfaVerified = false;
    recovering = false;
    notifyListeners();
  }

  @override
  Future<RegisterResult> register({
    required String name,
    required String email,
    required String password,
  }) async {
    registered.add((name: name, email: email));
    if (confirmEmail) return RegisterResult.checkEmail;
    signedIn = true;
    notifyListeners();
    return RegisterResult.signedIn;
  }

  @override
  Future<void> sendPasswordReset(String email) async =>
      resetEmailsSentTo.add(email);

  /// What opening the emailed link does.
  void openResetLink() {
    signedIn = true;
    recovering = true;
    notifyListeners();
  }

  @override
  Future<void> setNewPassword(String password) async {
    this.password = password;
    recovering = false;
    notifyListeners();
  }

  // Two-step sign-in. The right code is always 123456.
  bool authenticatorOn = false;
  bool mfaVerified = false;
  String? pendingFactor;
  final cancelledFactors = <String>[];

  @override
  bool get needsMfaCode => signedIn && authenticatorOn && !mfaVerified;

  void _checkCode(String code) {
    if (code != '123456') {
      throw const SignInException("That code didn't work.");
    }
  }

  @override
  Future<void> verifyMfaCode(String code) async {
    _checkCode(code);
    mfaVerified = true;
    notifyListeners();
  }

  @override
  Future<bool> hasAuthenticator() async => authenticatorOn;

  @override
  Future<MfaEnrolment> startMfaEnrolment() async {
    pendingFactor = 'f1';
    return const MfaEnrolment(
      factorId: 'f1',
      qrSvg: '<svg xmlns="http://www.w3.org/2000/svg" width="10" height="10"></svg>',
      secret: 'SECRET',
      uri: 'otpauth://totp/Daftar?secret=SECRET',
    );
  }

  @override
  Future<void> finishMfaEnrolment(String factorId, String code) async {
    _checkCode(code);
    pendingFactor = null;
    authenticatorOn = true;
    mfaVerified = true;
  }

  @override
  Future<void> cancelMfaEnrolment(String factorId) async {
    cancelledFactors.add(factorId);
    pendingFactor = null;
  }

  @override
  Future<void> removeAuthenticator() async {
    authenticatorOn = false;
    notifyListeners();
  }

  @override
  Future<void> changePassword({
    required String current,
    required String next,
  }) async {
    if (current != password) {
      throw const SignInException('Your current password is not right.');
    }
    password = next;
  }
}

/// Fictional sample data (Aisha Rahman), as in eval/fixtures and the design canvas.
class FakeLocation implements LocationService {
  FakeLocation({this.state = LocationAccess.notAsked, this.where});

  LocationAccess state;
  Position2? where;
  int asked = 0;

  @override
  Future<LocationAccess> access() async => state;

  @override
  Future<Position2?> locate({bool ask = false}) async {
    if (ask && state == LocationAccess.notAsked) {
      asked++;
      state = LocationAccess.granted;
      where ??= (lat: 25.2, lon: 55.27);
    }
    return state == LocationAccess.granted ? where : null;
  }
}

class FakeApi implements DaftarApi {
  final createdTrips = <TripPlan>[];
  final tripFeedback = <String>[];
  List<TripPlan> trips = [];

  static Map<String, dynamic> tripJson({
    String id = 'trip-1',
    String status = 'draft',
    String verdict = 'stop',
    int revision = 1,
    String summary = 'A week in London. Renew the visa before you go.',
    String wordedBy = 'model',
  }) => {
    'id': id,
    'destination': {
      'name': 'London',
      'region': 'England',
      'country': 'United Kingdom',
      'country_code': 'GB',
      'latitude': 51.5,
      'longitude': -0.12,
    },
    'depart': '2026-12-20',
    'back': '2027-01-20',
    'status': status,
    'verdict': verdict,
    'findings': [
      {
        'person': 'Aisha Rahman',
        'level': verdict,
        'text': 'Residence visa expires on 15 Jan 2027, before you are back.',
        'source': 'https://icp.gov.ae/',
      },
      {
        'person': 'Aisha Rahman',
        'level': 'ok',
        'text': 'Passport valid until 1 May 2030.',
        'source': null,
      },
    ],
    'weather': {
      'covered': false,
      'from': '2026-12-05',
      'days': <Map<String, dynamic>>[],
    },
    'plan': {
      'summary': summary,
      'days': [
        {
          'date': '2026-12-20',
          'title': 'Travel day',
          'items': ['Leave for the airport by 07:00'],
        },
      ],
      'packing': ['Passport for everyone', 'Warm coat'],
      'todos': ['Tell the school the dates'],
    },
    'worded_by': wordedBy,
    'revision': revision,
  };

  @override
  Future<List<Place>> places(String query) async => [
    if (query.toLowerCase().startsWith('lon'))
      const Place(
        name: 'London',
        region: 'England',
        country: 'United Kingdom',
        countryCode: 'GB',
        latitude: 51.5,
        longitude: -0.12,
      ),
  ];

  @override
  Future<List<TripPlan>> listTrips() async => trips;

  @override
  Future<TripPlan> createTrip({
    required Place destination,
    required DateTime depart,
    required DateTime back,
    List<String> people = const [],
    String? purpose,
  }) async {
    final t = TripPlan.fromJson(tripJson());
    createdTrips.add(t);
    trips = [t];
    return t;
  }

  @override
  Future<TripPlan> getTrip(String id) async =>
      trips.firstWhere((t) => t.id == id);

  @override
  Future<TripPlan> reviseTrip(String id, String feedback) async {
    tripFeedback.add(feedback);
    final t = TripPlan.fromJson(
      tripJson(revision: 2, summary: 'A calmer week in London.'),
    );
    trips = [t];
    return t;
  }

  @override
  Future<TripPlan> approveTrip(String id) async {
    final t = TripPlan.fromJson(tripJson(status: 'approved'));
    trips = [t];
    return t;
  }

  @override
  Future<void> deleteTrip(String id) async =>
      trips = trips.where((t) => t.id != id).toList();
  final weatherCalls = <({double? lat, double? lon})>[];
  bool weatherDown = false;

  @override
  Future<WeatherReport> weather({double? lat, double? lon}) async {
    weatherCalls.add((lat: lat, lon: lon));
    if (weatherDown) {
      throw const ApiException(503, 'weather_unavailable', 'Weather is down.');
    }
    return WeatherReport.fromJson({
      'place': lat == null ? 'Dubai' : 'Dubai',
      'located': lat != null,
      'current': {
        'temperature_c': 27,
        'feels_like_c': 29,
        'humidity_pct': 56,
        'wind_kmh': 11,
        'condition': 'Clear sky',
        'icon': 'clear',
        'is_day': true,
      },
      'days': [
        for (var i = 0; i < 7; i++)
          {
            'date': DateTime(
              2026,
              12,
              1,
            ).add(Duration(days: i)).toIso8601String().substring(0, 10),
            'condition': i == 3 ? 'Rain showers' : 'Clear sky',
            'icon': i == 3 ? 'rain' : 'clear',
            'temp_max_c': 30 + i % 2,
            'temp_min_c': 22,
            'rain_chance_pct': i == 3 ? 60 : 0,
            'uv_index_max': 6.0,
          },
      ],
      'advice': ['A good day for errands.'],
    });
  }

  Me me = const Me(
    id: 'u1',
    language: 'en',
    consentServerProcessing: false,
    consentFamilyData: false,
  );
  final people = [
    const Person(id: 'p1', name: 'Aisha Rahman', relation: 'self'),
  ];
  final documents = <Document>[
    Document(
      id: 'd1',
      personId: 'p1',
      type: DocType.healthInsurance,
      status: 'confirmed',
      expiryDate: DateTime(2026, 12, 15),
      issueDate: DateTime(2025, 12, 16),
      needsConfirming: const [],
    ),
    Document(
      id: 'd2',
      personId: 'p1',
      type: DocType.passport,
      status: 'confirmed',
      expiryDate: DateTime(2030, 5, 1),
      issueDate: DateTime(2020, 5, 2),
      needsConfirming: const [],
    ),
    Document(
      id: 'd3',
      personId: 'p1',
      type: DocType.emiratesId,
      status: 'needs_confirmation',
      expiryDate: DateTime(2027, 1, 20),
      issueDate: DateTime(2024, 1, 21),
      needsConfirming: const ['expiry_date'],
    ),
  ];
  Plan? plan = const Plan(
    id: 'plan1',
    summary: 'Renew your visa first, then your Emirates ID.',
    actions: [
      PlanAction(
        id: 'a1',
        stepOrder: 1,
        kind: 'calendar_event',
        title: 'Start visa renewal',
        status: 'proposed',
      ),
      PlanAction(
        id: 'a2',
        stepOrder: 2,
        kind: 'checklist',
        title: 'Emirates ID checklist',
        status: 'proposed',
      ),
    ],
  );

  final approved = <String>[];
  final rejected = <String>[];
  final updates = <Map<String, Object?>>[];
  final saved = <DocumentDraft>[];

  @override
  Future<Me> getMe() async => me;

  @override
  Future<Me> updateMe({
    String? language,
    bool? consentServerProcessing,
    bool? consentFamilyData,
    Set<String>? autoApprove,
  }) async {
    updates.add({
      'language': language,
      'server': consentServerProcessing,
      'family': consentFamilyData,
      'auto': ?autoApprove,
    });
    me = Me(
      id: me.id,
      language: language ?? me.language,
      consentServerProcessing:
          consentServerProcessing ?? me.consentServerProcessing,
      consentFamilyData: consentFamilyData ?? me.consentFamilyData,
      autoApprove: autoApprove ?? me.autoApprove,
    );
    return me;
  }

  @override
  Future<void> deleteMe() async {}

  final devices = <String>{};
  int testReminders = 0;

  @override
  Future<void> registerDevice({
    required String token,
    required String platform,
  }) async => devices.add(token);

  @override
  Future<void> removeDevice(String token) async => devices.remove(token);

  @override
  Future<int> deviceCount() async => devices.length;

  @override
  Future<void> sendTestReminder() async => testReminders++;

  @override
  Future<List<Person>> listPeople() async => people;

  @override
  Future<Person> addPerson(String name, String relation) async {
    if (!me.consentFamilyData) {
      throw const ApiException(
        403,
        'consent_required',
        'Adding family members needs your permission first.',
        consent: 'family_data',
      );
    }
    final p = Person(
      id: 'p${people.length + 1}',
      name: name,
      relation: relation,
    );
    people.add(p);
    return p;
  }

  @override
  Future<List<Document>> listDocuments() async => documents;

  final kept = <String>[];

  List<ActivityEvent> activity = [
    ActivityEvent(
      at: DateTime(2026, 12, 1, 9, 30),
      who: 'you',
      kind: 'approved',
      text: "You approved: Renew Mariam's insurance",
    ),
    ActivityEvent(
      at: DateTime(2026, 12, 1, 6, 0),
      who: 'daftar',
      kind: 'proposed',
      text: 'Daftar proposed 17 steps for your approval',
    ),
    ActivityEvent(
      at: DateTime(2026, 11, 30, 18, 5),
      who: 'daftar',
      kind: 'declined',
      text: 'Daftar declined a request outside what it does',
    ),
  ];

  @override
  Future<List<ActivityEvent>> listActivity() async => activity;

  /// E-015: what the fee estimate returns.
  CostEstimate estimate = CostEstimate(
    days: 90,
    totalAed: 300,
    toValidate: 1,
    items: [
      CostItem(
        person: 'Aisha',
        document: 'Emirates ID',
        due: DateTime(2027, 1, 20),
        amountAed: 300,
        detail: 'AED 100 x 2 year(s) + AED 100 smart application fee.',
        source: 'https://icp.gov.ae/x',
      ),
      CostItem(
        person: 'Aisha',
        document: 'Health insurance',
        due: DateTime(2026, 12, 15),
        amountAed: null,
        detail: '[To validate] Set by your insurer or employer.',
      ),
    ],
    excludes: 'Official government fees only.',
  );

  @override
  Future<CostEstimate> costs({int days = 90}) async => estimate;

  /// E-014: trips checked, and what a check returns.
  final tripChecks = <(DateTime, DateTime)>[];
  List<TripFinding> tripFindings = const [
    TripFinding(
      person: 'Aisha',
      level: 'stop',
      text: 'Residence visa expires on 15 Jan 2027, before you are back.',
      source: 'https://icp.gov.ae/x',
    ),
    TripFinding(
      person: 'Aisha',
      level: 'ok',
      text: 'Passport valid until 1 May 2030.',
    ),
  ];

  @override
  Future<List<TripFinding>> tripCheck(DateTime depart, DateTime back) async {
    tripChecks.add((depart, back));
    return tripFindings;
  }

  /// E-012: packs asked for, and what one returns.
  final packsAsked = <String>[];
  FormPack pack = const FormPack(
    service: 'Renew a residence visa',
    fields: [
      (label: 'Passport number', value: 'N1234567'),
      (label: 'Emirates ID number', value: null),
    ],
    links: [
      (
        label: 'ICP: renew residence',
        url: 'https://icp.gov.ae/en/services-details',
        verified: true,
      ),
    ],
    haveReady: ['Valid health insurance'],
    callScript: 'Hello, I am Aisha. My visa expires on 2027-01-15.',
    never: 'Daftar never fills in or submits the form.',
  );

  @override
  Future<FormPack> formPack(String documentId) async {
    packsAsked.add(documentId);
    return pack;
  }

  /// Questions asked, and what the next one gets back (an AskReply or an exception).
  final asked = <String>[];
  Object askReply = const AskReply(
    kind: 'answer',
    text: 'Renew your residence visa first: the Emirates ID needs it.',
  );

  @override
  Future<AskReply> ask(String message) async {
    asked.add(message);
    final r = askReply;
    if (r is Exception) throw r;
    return r as AskReply;
  }

  @override
  Future<Document> keepDocument(String id) async {
    kept.add(id);
    final d = documents.firstWhere((x) => x.id == id);
    final keptDoc = Document(
      id: d.id,
      personId: d.personId,
      type: d.type,
      status: 'confirmed',
      expiryDate: d.expiryDate,
      issueDate: d.issueDate,
      needsConfirming: const [],
    );
    final at = documents.indexOf(d);
    documents[at] = keptDoc;
    documents.removeWhere(
      (x) => x.inConflict && x.type == d.type && x.personId == d.personId,
    );
    return keptDoc;
  }

  @override
  Future<Document> saveDocument(DocumentDraft draft) async {
    saved.add(draft);
    return documents.first;
  }

  final confirmed =
      <({String id, DateTime? expiry, DateTime? issue, bool noExpiry})>[];

  @override
  Future<Document> confirmDocument(
    String id, {
    required DateTime? expiryDate,
    DateTime? issueDate,
    bool noExpiry = false,
  }) async {
    confirmed.add((
      id: id,
      expiry: expiryDate,
      issue: issueDate,
      noExpiry: noExpiry,
    ));
    return documents.first;
  }

  /// What the next server read returns, or throws.
  Object readResult = ReadResult(
    document: Document(
      id: 'd9',
      personId: 'p1',
      type: DocType.residenceVisa,
      status: 'confirmed',
      expiryDate: DateTime(2027, 2, 14),
      issueDate: DateTime(2025, 2, 15),
      needsConfirming: const [],
    ),
    suspiciousText: false,
  );
  final reads = <String>[];

  @override
  Future<ReadResult> readOnServer(
    String personId,
    Uint8List bytes,
    String filename,
    String mimeType,
  ) async {
    reads.add(filename);
    final result = readResult;
    if (result is ApiException) throw result;
    return result as ReadResult;
  }

  /// When set, the Home screen's loads fail with it (e.g. a 401 from the server).
  ApiException? failWith;

  @override
  Future<Plan?> getPlan() async {
    if (failWith case final e?) throw e;
    return plan;
  }

  int refreshes = 0;
  final done = <String>[];
  final edits = <String, Map<String, Object?>>{};

  @override
  Future<PlanAction> editAction(
    String actionId, {
    String? title,
    DateTime? date,
    String? subject,
    String? body,
    List<String>? items,
  }) async {
    edits[actionId] = {
      'title': title,
      'date': date,
      'subject': subject,
      'body': body,
      'items': items,
    };
    final a = _current(actionId);
    return PlanAction(
      id: a.id,
      stepOrder: a.stepOrder,
      kind: a.kind,
      title: title ?? a.title,
      status: a.status,
      payload: {
        ...a.payload,
        if (date != null) 'date': date.toIso8601String().substring(0, 10),
        'subject': ?subject,
        'body': ?body,
        'items': ?items,
        'edited': true,
      },
    );
  }

  final checklists = <String, Set<int>>{};

  PlanAction _current(String id) => plan!.actions.firstWhere((a) => a.id == id);

  @override
  Future<PlanAction> markDone(String actionId) async {
    done.add(actionId);
    return _current(actionId).withStatus('done');
  }

  @override
  Future<PlanAction> saveChecklist(String actionId, Set<int> checked) async {
    checklists[actionId] = checked;
    final a = _current(actionId);
    final all = checked.length == a.items.length;
    return PlanAction(
      id: a.id,
      stepOrder: a.stepOrder,
      kind: a.kind,
      title: a.title,
      status: all ? 'done' : 'approved',
      payload: {...a.payload, 'checked': checked.toList()},
    );
  }

  @override
  Future<Plan?> refreshPlan() async {
    refreshes++;
    return plan;
  }

  PlanAction _set(String id, String status) =>
      plan!.actions.firstWhere((a) => a.id == id).withStatus(status);

  @override
  Future<PlanAction> approve(String actionId) async {
    approved.add(actionId);
    return _set(actionId, 'approved');
  }

  @override
  Future<PlanAction> reject(String actionId) async {
    rejected.add(actionId);
    return _set(actionId, 'rejected');
  }
}

/// A phone whose user allows (or refuses) notifications.
class FakePush implements PushService {
  FakePush(this.api, {this.allow = true});
  final FakeApi api;
  bool allow;
  final open = StreamController<String>.broadcast();

  @override
  bool get available => true;
  @override
  Future<bool> isOn() async => api.devices.isNotEmpty;
  @override
  Future<bool> turnOn() async {
    if (!allow) return false;
    await api.registerDevice(token: 'phone-1', platform: 'android');
    return true;
  }

  @override
  Future<void> turnOff() => api.removeDevice('phone-1');
  @override
  Future<void> sendTest() => api.sendTestReminder();
  @override
  Stream<String> get whileOpen => open.stream;
}
