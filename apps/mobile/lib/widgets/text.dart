import 'package:flutter/material.dart' as m;
import 'package:flutter/widgets.dart';

import '../app/l10n.dart';

/// D-058: the app's Text. Same as Flutter's, but shows the Arabic for a known UI string
/// when the app is in Arabic, so `const Text('Sign in')` stays const everywhere.
class Text extends StatelessWidget {
  const Text(
    this.data, {
    super.key,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
    this.softWrap,
  });

  final String data;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;
  final bool? softWrap;

  @override
  Widget build(BuildContext context) {
    // Depend on the locale, so text on screens that stay alive (the tabs) is redrawn in the
    // new language when the user switches it, not only text drawn afterwards.
    Localizations.maybeLocaleOf(context);
    return m.Text(
      tr(data),
      style: style,
      textAlign: textAlign,
      maxLines: maxLines,
      overflow: overflow,
      softWrap: softWrap,
    );
  }
}
