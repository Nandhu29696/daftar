import 'package:flutter/material.dart' hide Text;
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../widgets/text.dart';

import '../../app/services.dart';
import '../../app/theme.dart';
import '../../data/api.dart';
import '../../data/models.dart';
import '../../app/l10n.dart';

/// D-054: questions about the user's own documents and plan. Daftar explains; it never acts
/// from here. Payments, filings, legal advice, forged documents and other people's data are
/// declined with the official channel to use.
class AskScreen extends StatefulWidget {
  const AskScreen({super.key});

  static const suggestions = [
    'What should I renew first, and why?',
    'What do I need for my visa renewal?',
    'When does my Emirates ID expire?',
  ];

  @override
  State<AskScreen> createState() => _AskScreenState();
}

typedef _Turn = ({String question, AskReply? reply, String? error});

class _AskScreenState extends State<AskScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _turns = <_Turn>[];
  bool _busy = false;
  bool _needsConsent = false;

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _send([String? text]) async {
    final question = (text ?? _input.text).trim();
    if (question.isEmpty || _busy) return;
    _input.clear();
    setState(() {
      _busy = true;
      _needsConsent = false;
    });
    AskReply? reply;
    String? error;
    var needsConsent = false;
    try {
      reply = await Services.of(context).api.ask(question);
    } on ApiException catch (e) {
      error = e.message;
      needsConsent = e.needsConsent;
    }
    if (!mounted) return;
    setState(() {
      _turns.add((question: question, reply: reply, error: error));
      _needsConsent = needsConsent;
      _busy = false;
    });
    await Future<void>.delayed(Duration.zero);
    if (_scroll.hasClients) {
      await _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Ask Daftar')),
    body: Column(
      children: [
        Expanded(
          child: ListView(
            controller: _scroll,
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            children: [
              const Text(
                'Ask about your documents and renewals. Daftar explains; '
                'it only acts on steps you approve in your Plan.',
                style: TextStyle(color: Palette.muted, fontSize: 15),
              ),
              const SizedBox(height: 14),
              if (_turns.isEmpty)
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final s in AskScreen.suggestions)
                      ActionChip(label: Text(s), onPressed: () => _send(s)),
                  ],
                ),
              for (final t in _turns) ...[
                _Question(t.question),
                const SizedBox(height: 8),
                if (t.reply != null)
                  _ReplyCard(t.reply!)
                else
                  _ErrorCard(t.error ?? 'Something went wrong.'),
                const SizedBox(height: 16),
              ],
              if (_needsConsent)
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: () => context.go('/privacy'),
                    child: const Text('Open Privacy settings'),
                  ),
                ),
              if (_busy)
                const Padding(
                  padding: EdgeInsets.all(12),
                  child: Center(child: CircularProgressIndicator()),
                ),
            ],
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 8, 12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const Key('ask-input'),
                    controller: _input,
                    maxLength: 500,
                    minLines: 1,
                    maxLines: 4,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _send(),
                    decoration: InputDecoration(
                      hintText: tr('Type a question'),
                      counterText: '',
                    ),
                  ),
                ),
                IconButton(
                  key: const Key('ask-send'),
                  tooltip: tr('Send'),
                  icon: const Icon(Icons.send),
                  onPressed: _busy ? null : _send,
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

class _Question extends StatelessWidget {
  const _Question(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.centerEnd,
    child: Container(
      constraints: const BoxConstraints(maxWidth: 300),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Palette.primary,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(text, style: const TextStyle(color: Colors.white)),
    ),
  );
}

class _ReplyCard extends StatelessWidget {
  const _ReplyCard(this.reply);
  final AskReply reply;

  @override
  Widget build(BuildContext context) {
    final declined = reply.declined;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: declined ? Palette.amberSoft : Palette.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: declined ? Palette.amber : Palette.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (declined)
            const Padding(
              padding: EdgeInsets.only(bottom: 6),
              child: Text(
                'Not something Daftar does',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: Palette.amber,
                ),
              ),
            ),
          Text(reply.text, style: const TextStyle(height: 1.4)),
          if (declined && reply.channelUrls.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final url in reply.channelUrls)
                  TextButton.icon(
                    icon: const Icon(Icons.open_in_new, size: 18),
                    label: Text(Uri.parse(url).host.replaceFirst('www.', '')),
                    onPressed: () => launchUrl(
                      Uri.parse(url),
                      mode: LaunchMode.externalApplication,
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard(this.message);
  final String message;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Palette.redSoft,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Text(message, style: const TextStyle(color: Palette.red)),
  );
}
