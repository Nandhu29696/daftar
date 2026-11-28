import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../widgets/text.dart';

import '../../app/services.dart';
import '../../app/theme.dart';
import '../../data/api.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';
import '../../app/l10n.dart';

enum ReadWhere { phone, server }

class AddDocumentScreen extends StatefulWidget {
  const AddDocumentScreen({super.key});

  @override
  State<AddDocumentScreen> createState() => _AddDocumentScreenState();
}

class _AddDocumentScreenState extends State<AddDocumentScreen> {
  String? _personId;
  ReadWhere _where = ReadWhere.phone;
  bool _busy = false;

  Future<void> _takePhoto() async {
    final photo = await ImagePicker().pickImage(
      source: ImageSource.camera,
      maxWidth: 2200,
      imageQuality: 85,
    );
    if (photo == null) return;
    await _read(
      await photo.readAsBytes(),
      photo.name,
      photo.mimeType ?? 'image/jpeg',
    );
  }

  Future<void> _pickPdf() async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
    );
    final file = files.singleOrNull;
    if (file == null) return;
    await _read(await file.readAsBytes(), file.name, 'application/pdf');
  }

  Future<void> _read(Uint8List bytes, String name, String mime) async {
    final personId = _personId!;
    if (_where == ReadWhere.phone) {
      // On-device reading arrives in D-072; until then the user enters the dates.
      _enterDates(
        personId,
        'Reading on the phone is coming soon. Enter the dates from the document.',
      );
      return;
    }
    setState(() => _busy = true);
    try {
      final result = await Services.of(context).api
          .readOnServer(personId, bytes, name, mime);
      if (mounted) _showResult(result);
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.needsConsent) {
        await _askConsent(e.message);
      } else if (e.code == 'reader_unavailable') {
        _enterDates(
          personId,
          "Reading isn't working right now. Enter the dates from the document.",
        );
      } else {
        // retake_needed says which part couldn't be read; the user stays here to retake.
        showMessage(context, e.message);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showResult(ReadResult result) {
    final doc = result.document;
    refreshPlanQuietly(Services.of(context).api);
    final warning = [
      if (result.ownerMismatch) " The name on it doesn't match this person: check it's the right person's document.",
      if (result.suspiciousText)
        ' It had text telling Daftar what to do, which was ignored.',
    ].join();
    if (doc.needsConfirmation) {
      if (warning.isNotEmpty) showMessage(context, warning.trim());
      context.go('/documents/confirm', extra: (document: doc, person: null));
    } else if (doc.match != null) {
      showMessage(context, '${doc.match!.message}$warning');
      context.go(doc.match!.isConflict ? '/documents' : '/');
    } else {
      final expiry = doc.expiryDate;
      showMessage(
        context,
        'Saved your ${doc.name}'
        '${expiry == null ? '' : ', valid until ${formatDate(expiry)}'}.$warning',
      );
      context.go('/');
    }
  }

  void _enterDates(String personId, String note) {
    context.push('/add/details', extra: (personId: personId, note: note));
  }

  Future<void> _askConsent(String message) => showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Your permission is needed'),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.pop(dialogContext);
            setState(() => _where = ReadWhere.phone);
          },
          child: const Text('Read on my phone'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
          onPressed: () {
            Navigator.pop(dialogContext);
            context.go('/privacy');
          },
          child: const Text('Open Privacy'),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final services = Services.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Add a document')),
      body: LoadView<List<Person>>(
        load: services.api.listPeople,
        builder: (context, people, _) {
          _personId ??=
              people.where((p) => p.isSelf).firstOrNull?.id ??
              people.firstOrNull?.id;
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            children: [
              const Text(
                'Who is this for?',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              RadioGroup<String>(
                groupValue: _personId,
                onChanged: (v) => setState(() => _personId = v),
                child: Column(
                  children: [
                    for (final p in people)
                      RadioListTile<String>(
                        value: p.id,
                        title: Text(
                          p.isSelf
                              ? '${p.name} (you)'
                              : '${p.name} (${p.relation})',
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Where should it be read?',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              RadioGroup<ReadWhere>(
                groupValue: _where,
                onChanged: (v) => setState(() => _where = v!),
                child: const Column(
                  children: [
                    RadioListTile<ReadWhere>(
                      value: ReadWhere.phone,
                      title: Text('On this phone'),
                      subtitle: Text('The photo never leaves your phone.'),
                    ),
                    RadioListTile<ReadWhere>(
                      value: ReadWhere.server,
                      title: Text("On Daftar's server"),
                      subtitle: Text(
                        'Faster and better with Arabic. Asks your permission first.',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _busy || _personId == null ? null : _takePhoto,
                icon: const Icon(Icons.photo_camera_outlined),
                label: Text(_busy ? 'Reading…' : 'Take photo'),
              ),
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: _busy || _personId == null ? null : _pickPdf,
                child: const Text('Upload a PDF instead'),
              ),
              const SizedBox(height: 10),
              TextButton(
                onPressed: _personId == null
                    ? null
                    : () => _enterDates(
                        _personId!,
                        'Enter the dates from the document.',
                      ),
                child: const Text('Type the details instead'),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Manual entry: what the user reads off the document. Saved as confirmed by the user.
class DocumentDetailsScreen extends StatefulWidget {
  const DocumentDetailsScreen({
    super.key,
    required this.personId,
    required this.note,
  });

  final String personId;
  final String note;

  @override
  State<DocumentDetailsScreen> createState() => _DocumentDetailsScreenState();
}

class _DocumentDetailsScreenState extends State<DocumentDetailsScreen> {
  DocType _type = DocType.emiratesId;
  DateTime? _issue;
  DateTime? _expiry;
  bool _busy = false;

  Future<DateTime?> _pick(String help, DateTime? current) => showDatePicker(
    context: context,
    helpText: help,
    initialDate: current ?? Services.of(context).now(),
    firstDate: DateTime(2000),
    lastDate: DateTime(2100),
  );

  Future<void> _save() async {
    setState(() => _busy = true);
    try {
      final doc = await Services.of(context).api.saveDocument(
        DocumentDraft(
          personId: widget.personId,
          type: _type,
          issueDate: _issue,
          expiryDate: _expiry,
          confidence: {
            if (_issue != null) 'issue_date': 1.0,
            if (_expiry != null) 'expiry_date': 1.0,
          },
        ),
      );
      if (!mounted) return;
      refreshPlanQuietly(Services.of(context).api);
      if (doc.match != null) showMessage(context, doc.match!.message);
      context.go(doc.match?.isConflict == true ? '/documents' : '/');
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Document details')),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      children: [
        Text(
          widget.note,
          style: const TextStyle(color: Palette.muted, fontSize: 15),
        ),
        const SizedBox(height: 16),
        DropdownButtonFormField<DocType>(
          isExpanded: true,
          initialValue: _type,
          decoration: InputDecoration(labelText: tr('Type of document')),
          items: [
            for (final t in DocType.values)
              DropdownMenuItem(value: t, child: Text(t.label)),
          ],
          onChanged: (t) => setState(() => _type = t!),
        ),
        const SizedBox(height: 12),
        _DateField(
          label: 'Issue date (optional)',
          value: _issue,
          onTap: () async {
            final d = await _pick('Issue date as printed', _issue);
            if (d != null) setState(() => _issue = d);
          },
        ),
        const SizedBox(height: 12),
        _DateField(
          label: 'Expiry date',
          value: _expiry,
          onTap: () async {
            final d = await _pick('Expiry date as printed', _expiry);
            if (d != null) setState(() => _expiry = d);
          },
        ),
        const SizedBox(height: 8),
        const Text(
          'UAE documents print the day first: 20/01/2027 is 20 January 2027.',
          style: TextStyle(fontSize: 13, color: Palette.muted),
        ),
        const SizedBox(height: 24),
        FilledButton(
          onPressed: _busy ? null : _save,
          child: Text(
            _expiry == null
                ? 'Save (I\'ll add the expiry later)'
                : 'Save document',
          ),
        ),
      ],
    ),
  );
}

class _DateField extends StatelessWidget {
  const _DateField({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final DateTime? value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(12),
    child: InputDecorator(
      decoration: InputDecoration(
        labelText: label,
        suffixIcon: const Icon(Icons.calendar_today_outlined),
      ),
      child: Text(value == null ? 'Choose a date' : formatDate(value!)),
    ),
  );
}
