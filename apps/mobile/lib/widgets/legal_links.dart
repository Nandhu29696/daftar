import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:url_launcher/url_launcher.dart';

import 'text.dart';

import '../app/config.dart';
import '../app/theme.dart';

/// Where the privacy policy and terms live: web/privacy.html and web/terms.html, served with
/// the web app (D-086). The web build uses its own address; phone builds need WEB_BASE_URL.
Uri? legalUrl(String page) {
  final base = kIsWeb ? Uri.base.origin : AppConfig.webBaseUrl;
  if (base.isEmpty) return null;
  return Uri.parse(base.endsWith('/') ? '$base$page' : '$base/$page');
}

Future<void> _open(Uri url) =>
    launchUrl(url, mode: LaunchMode.externalApplication);

/// "Privacy policy · Terms of use". Hidden when the build has no WEB_BASE_URL.
class LegalLinks extends StatelessWidget {
  const LegalLinks({super.key});

  @override
  Widget build(BuildContext context) {
    final privacy = legalUrl('privacy.html');
    final terms = legalUrl('terms.html');
    if (privacy == null || terms == null) return const SizedBox.shrink();
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        TextButton(
          onPressed: () => _open(privacy),
          child: const Text('Privacy policy'),
        ),
        const Text('·', style: TextStyle(color: Palette.muted)),
        TextButton(
          onPressed: () => _open(terms),
          child: const Text('Terms of use'),
        ),
      ],
    );
  }
}

/// Under the Create account button.
class AgreeNote extends StatelessWidget {
  const AgreeNote({super.key});

  @override
  Widget build(BuildContext context) => const Column(
    children: [
      SizedBox(height: 12),
      Text(
        'By creating an account you agree to the Terms of use and the '
        'Privacy policy.',
        textAlign: TextAlign.center,
        style: TextStyle(color: Palette.muted, fontSize: 13),
      ),
      LegalLinks(),
    ],
  );
}
