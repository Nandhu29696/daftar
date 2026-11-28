import 'package:flutter/material.dart' hide Text;
import 'package:url_launcher/url_launcher.dart';

import '../../widgets/text.dart';

import '../../app/services.dart';
import '../../app/theme.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';

/// E-015: official government fees for renewals due in the next 90 days. A fee is shown
/// only with its official page; anything else says [To validate].
class CostsScreen extends StatelessWidget {
  const CostsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final api = Services.of(context).api;
    return Scaffold(
      appBar: AppBar(title: const Text('Renewal fees')),
      body: LoadView<CostEstimate>(
        load: () => api.costs(),
        builder: (context, est, _) => ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          children: [
            Text(
              est.items.isEmpty
                  ? 'Nothing is due in the next ${est.days} days.'
                  : 'About AED ${est.totalAed} in official fees in the next '
                        '${est.days} days',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
            ),
            if (est.toValidate > 0)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  '+ ${est.toValidate} fee${est.toValidate == 1 ? '' : 's'} '
                  'Daftar has no official figure for yet.',
                  style: const TextStyle(color: Palette.muted),
                ),
              ),
            const SizedBox(height: 14),
            for (final i in est.items)
              Card(
                child: ListTile(
                  title: Text(
                    '${i.document}${i.person.isEmpty ? '' : ' · ${i.person}'}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      'Due ${formatDate(i.due)}. ${i.detail}',
                      style: const TextStyle(height: 1.35),
                    ),
                  ),
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        i.amountAed == null ? '—' : 'AED ${i.amountAed}',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      if (i.source != null)
                        InkWell(
                          onTap: () => launchUrl(
                            Uri.parse(i.source!),
                            mode: LaunchMode.externalApplication,
                          ),
                          child: const Text(
                            'Source',
                            style: TextStyle(
                              color: Palette.primary,
                              decoration: TextDecoration.underline,
                              fontSize: 13,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 10),
            Text(
              est.excludes,
              style: const TextStyle(
                color: Palette.muted,
                fontSize: 13,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
