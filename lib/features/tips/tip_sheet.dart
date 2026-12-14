import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/colors.dart';
import '../../l10n/app_localizations.dart';
import '../fun/fun_palette.dart';
import 'tip.dart';
import 'tip_cards.dart';

/// Ali sme aplikacija odpreti [url] vira: samo `https` na domeni iz
/// [kTipDomains] (brez ali s `www.`).
bool isAllowedTipUrl(String url) {
  final uri = Uri.tryParse(url);
  if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) return false;
  return kTipDomains.any((d) => uri.host == d || uri.host == 'www.$d');
}

/// Odpre kratek članek nasveta v spodnjem listu.
Future<void> showTipSheet(BuildContext context, Tip tip) {
  final c = Theme.of(context).extension<RitemColors>()!;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: c.surface,
    builder: (_) => TipSheet(tip: tip),
  );
}

/// Članek: glava v barvi kartice, naslov, oznaka, odstavki, alineje, opomba
/// o zdravniku (ob `seeDoctor`), vir in splošno opozorilo.
class TipSheet extends StatelessWidget {
  const TipSheet({super.key, required this.tip});

  final Tip tip;

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.sizeOf(context).height * 0.85;
    // List je visok kot vsebina (največ 85 % zaslona). Lasten
    // ScaffoldMessenger s prozornim Scaffoldom čez vsebino: obvestilo o
    // napaki se pokaže na listu in ne pod njim. Scaffold ne lovi dotikov.
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: ScaffoldMessenger(
        child: Stack(
          children: [
            _TipArticle(tip: tip),
            const Positioned.fill(
              child: IgnorePointer(
                child: Scaffold(
                  backgroundColor: Colors.transparent,
                  body: SizedBox.shrink(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TipArticle extends StatelessWidget {
  const _TipArticle({required this.tip});

  final Tip tip;

  Future<void> _openSource(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final failed = AppLocalizations.of(context)!.tipLinkFailed;
    var ok = false;
    if (isAllowedTipUrl(tip.source.url)) {
      try {
        ok = await launchUrl(
          Uri.parse(tip.source.url),
          mode: LaunchMode.externalApplication,
        );
      } catch (e) {
        if (kDebugMode) debugPrint('launchUrl(${tip.source.url}) failed: $e');
      }
    }
    if (ok || !messenger.mounted) return;
    messenger.showSnackBar(SnackBar(content: Text(failed)));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final c = Theme.of(context).extension<RitemColors>()!;
    final body = TextStyle(fontSize: 14.5, height: 1.5, color: c.text);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 0, 22, 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 120,
            decoration: BoxDecoration(
              color: tipCardColor(tip),
              borderRadius: BorderRadius.circular(18),
            ),
            alignment: Alignment.center,
            child: TipIllustration(tip: tip, size: 70),
          ),
          const SizedBox(height: 16),
          Semantics(
            header: true,
            child: Text(
              tip.title,
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.w800,
                color: c.text,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(tip.tag, style: TextStyle(fontSize: 12, color: c.textSecondary)),
          const SizedBox(height: 14),
          for (final p in tip.paragraphs)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(p, style: body),
            ),
          if (tip.bullets.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final b in tip.bullets)
                    MergeSemantics(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ExcludeSemantics(child: Text('•  ', style: body)),
                          Expanded(child: Text(b, style: body)),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          if (tip.seeDoctor)
            Container(
              margin: const EdgeInsets.symmetric(vertical: 8),
              padding: const EdgeInsets.only(left: 10),
              decoration: const BoxDecoration(
                border: Border(
                  left: BorderSide(color: FunPalette.turquoise, width: 3),
                ),
              ),
              child: Text(
                l.tipSeeDoctor,
                style: TextStyle(fontSize: 13, color: c.textSecondary),
              ),
            ),
          const SizedBox(height: 8),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: MergeSemantics(
              child: Semantics(
                hint: l.tipOpensBrowser,
                child: TextButton.icon(
                  style: TextButton.styleFrom(
                    foregroundColor: c.accentText,
                    minimumSize: const Size(48, 48),
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    textStyle: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  iconAlignment: IconAlignment.end,
                  icon: const Icon(Icons.north_east, size: 14),
                  onPressed: () => _openSource(context),
                  label: Text(l.tipSource(tip.source.name, tip.source.title)),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            l.tipDisclaimer,
            style: TextStyle(fontSize: 12, color: c.textSecondary),
          ),
        ],
      ),
    );
  }
}
