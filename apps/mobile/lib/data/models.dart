/// Shapes returned by the Daftar API (services/api/app/models.py).
library;

DateTime? _date(Object? v) => v == null ? null : DateTime.parse(v as String);

class Me {
  const Me({
    required this.id,
    required this.language,
    required this.consentServerProcessing,
    required this.consentFamilyData,
  });

  final String id;
  final String language;
  final bool consentServerProcessing;
  final bool consentFamilyData;

  factory Me.fromJson(Map<String, dynamic> j) => Me(
    id: j['id'] as String,
    language: j['language'] as String,
    consentServerProcessing: j['consent_server_processing'] as bool,
    consentFamilyData: j['consent_family_data'] as bool,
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
  });

  final String id;
  final String personId;
  final DocType type;
  final String status;
  final DateTime? expiryDate;
  final DateTime? issueDate;
  final List<String> needsConfirming;

  bool get needsConfirmation => status == 'needs_confirmation';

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
  );
}

/// What server reading found (POST /documents/read).
class ReadResult {
  const ReadResult({required this.document, required this.suspiciousText});

  final Document document;

  /// The document had text aimed at an AI. Daftar ignored it.
  final bool suspiciousText;

  factory ReadResult.fromJson(Map<String, dynamic> j) => ReadResult(
    document: Document.fromJson(j['document'] as Map<String, dynamic>),
    suspiciousText: j['suspicious_text'] as bool? ?? false,
  );
}

class PlanAction {
  const PlanAction({
    required this.id,
    required this.stepOrder,
    required this.kind,
    required this.title,
    required this.status,
  });

  final String id;
  final int stepOrder;
  final String kind;
  final String title;
  final String status;

  bool get isProposed => status == 'proposed';

  PlanAction withStatus(String s) => PlanAction(
    id: id,
    stepOrder: stepOrder,
    kind: kind,
    title: title,
    status: s,
  );

  factory PlanAction.fromJson(Map<String, dynamic> j) => PlanAction(
    id: j['id'] as String,
    stepOrder: j['step_order'] as int,
    kind: j['kind'] as String,
    title: j['title'] as String,
    status: j['status'] as String,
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
