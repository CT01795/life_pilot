import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_widget_from_html_core/flutter_widget_from_html_core.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:url_launcher/url_launcher.dart';

class LegalDocumentDialog extends StatefulWidget {
  const LegalDocumentDialog({
    super.key,
    required this.assetPath,
    this.onReadComplete,
    this.bundle,
    this.allowExternalLinks = false,
  });

  final String assetPath;
  final VoidCallback? onReadComplete;
  final AssetBundle? bundle;
  final bool allowExternalLinks;

  @override
  State<LegalDocumentDialog> createState() => _LegalDocumentDialogState();
}

class _LegalDocumentDialogState extends State<LegalDocumentDialog> {
  final ScrollController _scrollController = ScrollController();
  late Future<String> _documentFuture;
  bool _hasReportedReadComplete = false;
  int _revision = 0;
  bool _documentReady = false;
  bool _resetScrollOnContent = true;

  void _loadDocument() {
    final revision = ++_revision;
    _documentReady = false;
    _resetScrollOnContent = true;
    _hasReportedReadComplete = false;
    _documentFuture = (widget.bundle ?? rootBundle)
        .loadString(widget.assetPath)
        .then((text) {
          if (mounted && revision == _revision) _documentReady = true;
          return text;
        });
  }

  @override
  void initState() {
    super.initState();
    _loadDocument();
    _scrollController.addListener(_checkReadComplete);
  }

  @override
  void didUpdateWidget(covariant LegalDocumentDialog oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.assetPath != widget.assetPath ||
        oldWidget.bundle != widget.bundle) {
      _loadDocument();
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _checkReadComplete() {
    if (!_documentReady ||
        _hasReportedReadComplete ||
        !_scrollController.hasClients) {
      return;
    }
    final position = _scrollController.position;
    if (position.pixels < position.maxScrollExtent - 8) return;
    _reportReadComplete();
  }

  void _checkFullyVisibleDocument() {
    if (!_documentReady || !_scrollController.hasClients) return;
    if (_scrollController.position.maxScrollExtent == 0) {
      _reportReadComplete();
    }
  }

  void _reportReadComplete() {
    if (_hasReportedReadComplete || !mounted) return;
    setState(() => _hasReportedReadComplete = true);
    widget.onReadComplete?.call();
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;

    return AlertDialog(
      titlePadding: const EdgeInsets.fromLTRB(24, 8, 8, 0),
      title: Align(
        alignment: Alignment.centerRight,
        child: IconButton(
          icon: const Icon(Icons.close),
          tooltip: loc.close,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720, maxHeight: 520),
        child: FutureBuilder<String>(
          future: _documentFuture,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(child: Text(loc.unableToLoadDocument));
            }
            if (!snapshot.hasData ||
                snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }

            final revision = _revision;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted && revision == _revision) {
                if (_resetScrollOnContent && _scrollController.hasClients) {
                  _resetScrollOnContent = false;
                  _scrollController.jumpTo(0);
                }
                _checkFullyVisibleDocument();
              }
            });
            return Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    controller: _scrollController,
                    child: HtmlWidget(
                      snapshot.data!,
                      onTapUrl: widget.allowExternalLinks
                          ? (url) async {
                              final uri = Uri.tryParse(url);
                              if (uri == null ||
                                  (uri.scheme != 'mailto' &&
                                      uri.scheme != 'https')) {
                                return false;
                              }
                              return launchUrl(
                                uri,
                                mode: LaunchMode.externalApplication,
                              );
                            }
                          : null,
                    ),
                  ),
                ),
                if (_hasReportedReadComplete)
                  Padding(
                    padding: Insets.directionalT6,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.check_circle,
                          color: Colors.green,
                          size: 20,
                        ),
                        Gaps.w8,
                        Flexible(
                          child: Text(
                            loc.legalDocumentReadComplete,
                            style: const TextStyle(
                              color: Colors.green,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(loc.close),
        ),
      ],
    );
  }
}
