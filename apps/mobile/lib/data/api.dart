import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import '../app/l10n.dart' show appLanguage;
import 'models.dart';

/// A refusal from the API, with its code (e.g. `consent_required`) and a message for the user.
class ApiException implements Exception {
  const ApiException(this.status, this.code, this.message, {this.consent});

  final int status;
  final String code;
  final String message;
  final String? consent;

  bool get needsConsent => code == 'consent_required';

  @override
  String toString() => 'ApiException($status, $code)';
}

/// Everything the app asks of the backend. Screens depend on this, so tests can fake it.
abstract class DaftarApi {
  Future<Me> getMe();
  Future<Me> updateMe({
    String? language,
    bool? consentServerProcessing,
    bool? consentFamilyData,
    Set<String>? autoApprove,
  });
  Future<void> deleteMe();
  Future<List<Person>> listPeople();
  Future<Person> addPerson(String name, String relation);
  Future<List<Document>> listDocuments();
  Future<Document> saveDocument(DocumentDraft draft);

  /// [expiryDate] null with [noExpiry]: an "other" document with no expiry at all (D-052).
  Future<Document> confirmDocument(
    String id, {
    required DateTime? expiryDate,
    DateTime? issueDate,
    bool noExpiry = false,
  });
  Future<ReadResult> readOnServer(
    String personId,
    Uint8List bytes,
    String filename,
    String mimeType,
  );

  /// D-053: of two copies that disagree, this one is right; the other is archived.
  Future<Document> keepDocument(String id);

  /// D-054: a question about the user's own documents and plan.
  Future<AskReply> ask(String message);

  /// E-011: what Daftar and the user did, newest first.
  Future<List<ActivityEvent>> listActivity();

  /// E-015: official fees for renewals due in the next [days] days.
  Future<CostEstimate> costs({int days = 90});

  /// E-012: the official form's answers for this document's renewal, ready to copy.
  Future<FormPack> formPack(String documentId);

  /// E-014: will everyone's documents still work for a trip? Most serious first.
  Future<List<TripFinding>> tripCheck(DateTime depart, DateTime back);

  /// E-022: weather now + 7 days; without a position, Dubai.
  Future<WeatherReport> weather({double? lat, double? lon});

  /// E-023: trip plans. Nothing is booked; a plan is a draft until approved.
  Future<List<Place>> places(String query);
  Future<List<TripPlan>> listTrips();
  Future<TripPlan> createTrip({
    required Place destination,
    required DateTime depart,
    required DateTime back,
    List<String> people = const [],
    String? purpose,
  });
  Future<TripPlan> getTrip(String id);
  Future<TripPlan> reviseTrip(String id, String feedback);
  Future<TripPlan> approveTrip(String id);
  Future<void> deleteTrip(String id);
  Future<Plan?> getPlan();

  /// Plans again now (D-035). Cheap on the server when nothing changed.
  Future<Plan?> refreshPlan();
  Future<PlanAction> approve(String actionId);
  Future<PlanAction> reject(String actionId);

  /// D-041: change a proposed action before approving it. Null fields stay as they are.
  Future<PlanAction> editAction(
    String actionId, {
    String? title,
    DateTime? date,
    String? subject,
    String? body,
    List<String>? items,
  });

  // The Doer (D-036): approved actions only.
  Future<PlanAction> markDone(String actionId);
  Future<PlanAction> saveChecklist(String actionId, Set<int> checked);

  // Push reminders (D-087).
  Future<void> registerDevice({
    required String token,
    required String platform,
  });
  Future<void> removeDevice(String token);
  Future<int> deviceCount();
  Future<void> sendTestReminder();
}

class HttpDaftarApi implements DaftarApi {
  HttpDaftarApi({
    required this.baseUrl,
    required this.accessToken,
    http.Client? client,
  }) : _client = client ?? http.Client();

  final String baseUrl;
  final String? Function() accessToken;
  final http.Client _client;

  Map<String, String> get _headers => {
    'Content-Type': 'application/json',
    if (accessToken() != null) 'Authorization': 'Bearer ${accessToken()}',
  };

  Uri _uri(String path) => Uri.parse('$baseUrl$path');

  Future<dynamic> _send(Future<http.Response> request) async {
    final http.Response response;
    try {
      response = await request;
    } on Exception {
      throw const ApiException(
        0,
        'offline',
        "Can't reach Daftar. Check your connection.",
      );
    }
    if (response.statusCode == 204) return null;
    final body = response.body.isEmpty
        ? null
        : jsonDecode(utf8.decode(response.bodyBytes));
    if (response.statusCode >= 400) {
      final detail = body is Map ? body['detail'] : null;
      if (detail is Map) {
        throw ApiException(
          response.statusCode,
          detail['code'] as String? ?? 'error',
          detail['message'] as String? ?? 'Something went wrong.',
          consent: detail['consent'] as String?,
        );
      }
      throw ApiException(
        response.statusCode,
        'error',
        'Something went wrong. Try again.',
      );
    }
    return body;
  }

  Future<dynamic> _get(String path) =>
      _send(_client.get(_uri(path), headers: _headers));
  Future<dynamic> _post(String path, [Object? body]) => _send(
    _client.post(_uri(path), headers: _headers, body: jsonEncode(body ?? {})),
  );

  @override
  Future<Me> getMe() async => Me.fromJson(await _get('/me'));

  @override
  Future<void> registerDevice({
    required String token,
    required String platform,
  }) => _send(
    _client.put(
      _uri('/devices'),
      headers: _headers,
      body: jsonEncode({'token': token, 'platform': platform}),
    ),
  );

  @override
  Future<void> removeDevice(String token) => _send(
    _client.delete(
      _uri('/devices/${Uri.encodeComponent(token)}'),
      headers: _headers,
    ),
  );

  @override
  Future<int> deviceCount() async =>
      ((await _get('/devices')) as Map)['count'] as int;

  @override
  Future<void> sendTestReminder() => _post('/devices/test');

  @override
  Future<Me> updateMe({
    String? language,
    bool? consentServerProcessing,
    bool? consentFamilyData,
    Set<String>? autoApprove,
  }) async {
    final body = {
      'language': ?language,
      'consent_server_processing': ?consentServerProcessing,
      'consent_family_data': ?consentFamilyData,
      'auto_approve': ?autoApprove?.toList(),
    };
    return Me.fromJson(
      await _send(
        _client.patch(_uri('/me'), headers: _headers, body: jsonEncode(body)),
      ),
    );
  }

  @override
  Future<void> deleteMe() =>
      _send(_client.delete(_uri('/me'), headers: _headers));

  @override
  Future<List<Person>> listPeople() async => [
    for (final p in await _get('/people') as List) Person.fromJson(p),
  ];

  @override
  Future<Person> addPerson(String name, String relation) async =>
      Person.fromJson(
        await _post('/people', {'name': name, 'relation': relation}),
      );

  @override
  Future<List<Document>> listDocuments() async => [
    for (final d in await _get('/documents') as List) Document.fromJson(d),
  ];

  @override
  Future<Document> saveDocument(DocumentDraft draft) async =>
      Document.fromJson(await _post('/documents', draft.toJson()));

  @override
  Future<Document> confirmDocument(
    String id, {
    required DateTime? expiryDate,
    DateTime? issueDate,
    bool noExpiry = false,
  }) async => Document.fromJson(
    await _post('/documents/$id/confirm', {
      if (expiryDate != null) 'expiry_date': isoDate(expiryDate),
      if (issueDate != null) 'issue_date': isoDate(issueDate),
      if (noExpiry) 'no_expiry': true,
    }),
  );

  @override
  Future<List<TripFinding>> tripCheck(DateTime depart, DateTime back) async {
    final body = await _post('/trip-check', {
      'depart': isoDate(depart),
      'back': isoDate(back),
    }) as Map<String, dynamic>;
    return [
      for (final f in body['findings'] as List)
        TripFinding.fromJson(f as Map<String, dynamic>),
    ];
  }

  @override
  Future<WeatherReport> weather({double? lat, double? lon}) async {
    final where = lat == null || lon == null
        ? ''
        : '?lat=${lat.toStringAsFixed(2)}&lon=${lon.toStringAsFixed(2)}';
    return WeatherReport.fromJson(
      await _get('/weather$where') as Map<String, dynamic>,
    );
  }

  String _day(DateTime d) => d.toIso8601String().substring(0, 10);

  @override
  Future<List<Place>> places(String query) async {
    final q = Uri.encodeQueryComponent(query.trim());
    final lang = appLanguage.value == 'ar' ? 'ar' : 'en';
    final body = await _get('/places?q=$q&lang=$lang') as Map;
    return [
      for (final p in body['places'] as List)
        Place.fromJson(p as Map<String, dynamic>),
    ];
  }

  @override
  Future<List<TripPlan>> listTrips() async {
    final body = await _get('/trip-plans') as Map;
    return [
      for (final t in body['trips'] as List)
        TripPlan.fromJson(t as Map<String, dynamic>),
    ];
  }

  @override
  Future<TripPlan> createTrip({
    required Place destination,
    required DateTime depart,
    required DateTime back,
    List<String> people = const [],
    String? purpose,
  }) async => TripPlan.fromJson(
    await _post('/trip-plans', {
      'destination': destination.toJson(),
      'depart': _day(depart),
      'back': _day(back),
      'people': people,
      if (purpose != null && purpose.trim().isNotEmpty)
        'purpose': purpose.trim(),
    }) as Map<String, dynamic>,
  );

  @override
  Future<TripPlan> getTrip(String id) async =>
      TripPlan.fromJson(await _get('/trip-plans/$id') as Map<String, dynamic>);

  @override
  Future<TripPlan> reviseTrip(String id, String feedback) async =>
      TripPlan.fromJson(
        await _post('/trip-plans/$id/revise', {'feedback': feedback})
            as Map<String, dynamic>,
      );

  @override
  Future<TripPlan> approveTrip(String id) async => TripPlan.fromJson(
    await _post('/trip-plans/$id/approve') as Map<String, dynamic>,
  );

  @override
  Future<void> deleteTrip(String id) =>
      _send(_client.delete(_uri('/trip-plans/$id'), headers: _headers));

  @override
  Future<FormPack> formPack(String documentId) async => FormPack.fromJson(
    await _get('/documents/$documentId/form-pack') as Map<String, dynamic>,
  );

  @override
  Future<CostEstimate> costs({int days = 90}) async => CostEstimate.fromJson(
    await _get('/costs?days=$days') as Map<String, dynamic>,
  );

  @override
  Future<List<ActivityEvent>> listActivity() async => [
    for (final e in await _get('/activity') as List)
      ActivityEvent.fromJson(e as Map<String, dynamic>),
  ];

  @override
  Future<AskReply> ask(String message) async =>
      AskReply.fromJson(await _post('/ask', {'message': message}));

  @override
  Future<Document> keepDocument(String id) async =>
      Document.fromJson(await _post('/documents/$id/keep', const {}));

  @override
  Future<ReadResult> readOnServer(
    String personId,
    Uint8List bytes,
    String filename,
    String mimeType,
  ) async {
    final request = http.MultipartRequest('POST', _uri('/documents/read'))
      ..headers.addAll({
        if (accessToken() != null) 'Authorization': 'Bearer ${accessToken()}',
      })
      ..fields['person_id'] = personId
      ..files.add(
        http.MultipartFile.fromBytes(
          'file',
          bytes,
          filename: filename,
          contentType: MediaType.parse(mimeType),
        ),
      );
    return ReadResult.fromJson(
      await _send(_client.send(request).then(http.Response.fromStream))
          as Map<String, dynamic>,
    );
  }

  @override
  Future<Plan?> getPlan() async {
    final body = await _get('/plan');
    return body == null ? null : Plan.fromJson(body);
  }

  @override
  Future<PlanAction> editAction(
    String actionId, {
    String? title,
    DateTime? date,
    String? subject,
    String? body,
    List<String>? items,
  }) async {
    final changes = {
      'title': ?title,
      if (date != null)
        'date':
            '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}',
      'subject': ?subject,
      'body': ?body,
      'items': ?items,
    };
    return PlanAction.fromJson(
      await _send(
        _client.patch(
          _uri('/actions/$actionId'),
          headers: _headers,
          body: jsonEncode(changes),
        ),
      ),
    );
  }

  @override
  Future<PlanAction> markDone(String actionId) async =>
      PlanAction.fromJson(await _post('/actions/$actionId/done'));

  @override
  Future<PlanAction> saveChecklist(String actionId, Set<int> checked) async =>
      PlanAction.fromJson(
        await _send(
          _client.put(
            _uri('/actions/$actionId/checklist'),
            headers: _headers,
            body: jsonEncode({'checked': checked.toList()..sort()}),
          ),
        ),
      );

  @override
  Future<Plan?> refreshPlan() async {
    final body = await _post('/plan/refresh');
    return body == null ? null : Plan.fromJson(body);
  }

  @override
  Future<PlanAction> approve(String actionId) async =>
      PlanAction.fromJson(await _post('/actions/$actionId/approve'));

  @override
  Future<PlanAction> reject(String actionId) async =>
      PlanAction.fromJson(await _post('/actions/$actionId/reject'));
}

/// After a document is saved or confirmed: replan in the background. Never blocks or fails the
/// screen; Home and the Watcher pick up the result.
void refreshPlanQuietly(DaftarApi api) {
  api.refreshPlan().then((_) {}, onError: (Object _) {});
}
