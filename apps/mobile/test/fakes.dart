import 'package:daftar/data/api.dart';
import 'package:daftar/data/auth.dart';
import 'package:daftar/data/models.dart';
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
  Future<void> signOut() async {
    signedIn = false;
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
class FakeApi implements DaftarApi {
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
  }) async {
    updates.add({
      'language': language,
      'server': consentServerProcessing,
      'family': consentFamilyData,
    });
    me = Me(
      id: me.id,
      language: language ?? me.language,
      consentServerProcessing:
          consentServerProcessing ?? me.consentServerProcessing,
      consentFamilyData: consentFamilyData ?? me.consentFamilyData,
    );
    return me;
  }

  @override
  Future<void> deleteMe() async {}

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

  @override
  Future<Document> saveDocument(DocumentDraft draft) async {
    saved.add(draft);
    return documents.first;
  }

  @override
  Future<Document> confirmDocument(
    String id, {
    required DateTime expiryDate,
    DateTime? issueDate,
  }) async => documents.first;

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

  @override
  Future<Plan?> getPlan() async => plan;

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
