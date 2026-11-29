import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../design/bv_colors.dart';
import '../../../design/bv_layout.dart';
import '../../../design/bv_icons.dart';
import '../../../design/bv_text.dart';
import '../../../design/widgets/bv_nav_bar.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../data/legal_document.dart';
import '../data/legal_markdown.dart';

/// Shows a bundled legal text in the app's language (English fallback),
/// with a link to the online version.
class LegalDocumentScreen extends StatefulWidget {
  /// Creates the screen for [document].
  const LegalDocumentScreen({super.key, required this.document});

  /// Which text.
  final LegalDocument document;

  @override
  State<LegalDocumentScreen> createState() => _LegalDocumentScreenState();
}

class _LegalDocumentScreenState extends State<LegalDocumentScreen> {
  Future<String>? _text;
  String? _language;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final language = Localizations.localeOf(context).languageCode;
    if (language != _language) {
      _language = language;
      _text = widget.document.load(language);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final title = switch (widget.document) {
      LegalDocument.privacy => l10n.settingsPrivacyPolicy,
      LegalDocument.imprint => l10n.settingsLegalInfo,
    };
    return Scaffold(
      appBar: BvNavBar(title: title),
      body: FutureBuilder<String>(
        future: _text,
        builder: (context, snapshot) {
          final text = snapshot.data;
          if (text == null) {
            return const Center(child: CircularProgressIndicator());
          }
          final blocks = parseLegalMarkdown(text);
          return ListView(
            padding: BvLayout.horizontal(context, BvLayout.readable, min: 20)
                .copyWith(
                  top: 4,
                  bottom: 24 + MediaQuery.paddingOf(context).bottom,
                ),
            children: [
              for (final block in blocks) _block(context, block),
              const SizedBox(height: 20),
              Center(
                child: TextButton.icon(
                  onPressed: () => launchUrl(
                    widget.document.onlineUrl(_language ?? 'en'),
                    mode: LaunchMode.externalApplication,
                  ),
                  icon: BvIcon(
                    BvIcons.drive,
                    size: 20,
                    color: context.bv.primaryText,
                  ),
                  label: Text(l10n.legalViewOnline),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _block(BuildContext context, LegalBlock block) {
    final c = context.bv;
    switch (block) {
      case LegalHeading(:final level, :final text):
        final style = switch (level) {
          1 => BvText.title(context, weight: FontWeight.w700),
          2 => BvText.rowTitle(context).copyWith(fontSize: 18),
          _ => BvText.rowTitle(context),
        };
        return Padding(
          padding: EdgeInsets.only(top: level == 1 ? 4 : 18, bottom: 8),
          child: _rich(context, text, style),
        );
      case LegalParagraph(:final text):
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _rich(context, text, BvText.callout(context)),
        );
      case LegalBullet(:final text):
        return Padding(
          padding: const EdgeInsets.only(bottom: 6, left: 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 9, right: 10),
                child: Container(
                  width: 5,
                  height: 5,
                  decoration: BoxDecoration(
                    color: c.secure,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              Expanded(child: _rich(context, text, BvText.callout(context))),
            ],
          ),
        );
      case LegalRule():
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Divider(height: 1, color: c.border),
        );
    }
  }

  Widget _rich(BuildContext context, String text, TextStyle style) => Text.rich(
    TextSpan(
      style: style,
      children: [
        for (final (segment, bold) in splitBold(text))
          TextSpan(
            text: segment,
            style: bold ? const TextStyle(fontWeight: FontWeight.w700) : null,
          ),
      ],
    ),
  );
}
