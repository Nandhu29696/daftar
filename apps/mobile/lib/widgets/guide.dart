import 'package:flutter/material.dart' hide Text;
import 'package:shared_preferences/shared_preferences.dart';

import '../app/theme.dart';
import 'text.dart';

/// E-024: "How Daftar works" in three cards. Shown once after the first sign-in on a phone,
/// and any time from the ? on Home.
const _guideSeenKey = 'guide_seen_v1';

Future<bool> guideSeen() async {
  try {
    return (await SharedPreferences.getInstance()).getBool(_guideSeenKey) ??
        false;
  } on Exception {
    return true; // storage unavailable: don't nag
  }
}

Future<void> markGuideSeen() async {
  try {
    await (await SharedPreferences.getInstance()).setBool(_guideSeenKey, true);
  } on Exception {
    // A guide shown twice is harmless.
  }
}

Future<void> showGuide(BuildContext context) async {
  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const GuideDialog(),
  );
  await markGuideSeen();
}

class _Card {
  const _Card(this.icon, this.title, this.body);
  final IconData icon;
  final String title;
  final String body;
}

const _cards = [
  _Card(
    Icons.document_scanner_outlined,
    'Add your documents',
    'Photograph your Emirates ID, visa, passport, tenancy contract or insurance card. '
        'Daftar reads the dates and asks you when it isn’t sure.',
  ),
  _Card(
    Icons.format_list_numbered,
    'Get a plan in the right order',
    'Daftar orders your renewals by the official rules (for example, the visa before the '
        'Emirates ID) and reminds you before each deadline. Planning a trip? It checks your '
        'documents and the weather there.',
  ),
  _Card(
    Icons.verified_user_outlined,
    'You stay in control',
    'Nothing is added to your calendar, sent or shared until you approve it. Daftar never '
        'pays, signs or applies for anything: you do that on the official sites.',
  ),
];

class GuideDialog extends StatefulWidget {
  const GuideDialog({super.key});

  @override
  State<GuideDialog> createState() => _GuideDialogState();
}

class _GuideDialogState extends State<GuideDialog> {
  final _pages = PageController();
  int _page = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final last = _page == _cards.length - 1;
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 40),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'How Daftar works',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.6,
                color: Palette.goldText,
              ),
            ),
            SizedBox(
              height: 300,
              child: PageView(
                controller: _pages,
                onPageChanged: (i) => setState(() => _page = i),
                children: [
                  for (final c in _cards)
                    SingleChildScrollView(
                      child: Column(
                        children: [
                          const SizedBox(height: 12),
                          CircleAvatar(
                            radius: 34,
                            backgroundColor: Palette.primarySoft,
                            child: Icon(
                              c.icon,
                              size: 34,
                              color: Palette.primary,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            c.title,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            c.body,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 15,
                              height: 1.45,
                              color: Palette.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < _cards.length; i++)
                  Container(
                    width: i == _page ? 18 : 8,
                    height: 8,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    decoration: BoxDecoration(
                      color: i == _page ? Palette.primary : Palette.line,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                TextButton(
                  key: const Key('guide-skip'),
                  style: TextButton.styleFrom(minimumSize: const Size(64, 44)),
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Skip'),
                ),
                const Spacer(),
                FilledButton(
                  key: const Key('guide-next'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(120, 44),
                  ),
                  onPressed: () => last
                      ? Navigator.pop(context)
                      : _pages.nextPage(
                          duration: const Duration(milliseconds: 250),
                          curve: Curves.easeOut,
                        ),
                  child: Text(last ? 'Get started' : 'Next'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Wraps Home: shows the guide once, after the first frame, on a phone that hasn't seen it.
class GuideOnFirstRun extends StatefulWidget {
  const GuideOnFirstRun({super.key, required this.child});
  final Widget child;

  @override
  State<GuideOnFirstRun> createState() => _GuideOnFirstRunState();
}

class _GuideOnFirstRunState extends State<GuideOnFirstRun> {
  @override
  void initState() {
    super.initState();
    guideSeen().then((seen) {
      if (!seen && mounted) showGuide(context);
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
