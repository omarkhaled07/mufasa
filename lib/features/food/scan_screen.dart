import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_strings.dart';
import '../../services/vision_service.dart';
import '../../state/app_state.dart';
import 'meal_form_screen.dart';

/// Runs the photo analysis with a visible progress state and a readable,
/// specific error screen. Also used to retry after a failure.
class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key, required this.imagePath});

  final String imagePath;

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  bool _running = false;
  ScanException? _error;
  bool _imageMissing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _run());
  }

  Future<void> _run() async {
    final settings = context.read<SettingsState>().settings;
    setState(() {
      _running = true;
      _error = null;
      _imageMissing = false;
    });

    final file = File(widget.imagePath);
    if (!await file.exists()) {
      if (!mounted) return;
      setState(() {
        _running = false;
        _imageMissing = true;
      });
      return;
    }

    if (!settings.hasApiKey) {
      setState(() {
        _running = false;
        _error = ScanException(ScanErrorKind.noKey);
      });
      return;
    }

    try {
      final bytes = await file.readAsBytes();
      final estimate = await VisionService(
        apiKey: settings.geminiApiKey,
        models: VisionService.parseModels(settings.visionModels),
      ).estimateMeal(bytes);
      if (!mounted) return;
      Navigator.of(context).pushReplacement(MaterialPageRoute<void>(
        builder: (_) => MealFormScreen(
          estimate: estimate,
          photoPath: widget.imagePath,
          source: 'camera',
        ),
      ));
    } on ScanException catch (e) {
      if (!mounted) return;
      setState(() {
        _running = false;
        _error = e;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _running = false;
        _error = ScanException(ScanErrorKind.unknown, cause: '$e');
      });
    }
  }

  void _enterManually() {
    Navigator.of(context).pushReplacement(MaterialPageRoute<void>(
      builder: (_) => MealFormScreen(
        photoPath: File(widget.imagePath).existsSync() ? widget.imagePath : null,
        source: 'camera',
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(S.scanTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (!_imageMissing)
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.file(
                File(widget.imagePath),
                height: 220,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const SizedBox.shrink(),
              ),
            ),
          const SizedBox(height: 20),
          if (_running) ...[
            const Center(child: CircularProgressIndicator()),
            const SizedBox(height: 16),
            Center(child: Text(S.scanAnalyzing, textAlign: TextAlign.center)),
            const SizedBox(height: 8),
            Center(
              child: Text(S.scanHint,
                  textAlign: TextAlign.center, style: theme.textTheme.bodySmall),
            ),
          ] else if (_imageMissing) ...[
            Text(S.photoLost, style: theme.textTheme.titleMedium),
            const SizedBox(height: 12),
            FilledButton(onPressed: _enterManually, child: Text(S.scanManual)),
          ] else if (_error != null)
            _ErrorCard(
              error: _error!,
              onRetry: _run,
              onManual: _enterManually,
              onSettings: () => Navigator.of(context).pop(),
            ),
        ],
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({
    required this.error,
    required this.onRetry,
    required this.onManual,
    required this.onSettings,
  });

  final ScanException error;
  final VoidCallback onRetry;
  final VoidCallback onManual;
  final VoidCallback onSettings;

  String get _title => switch (error.kind) {
        ScanErrorKind.noKey => S.errNoKey,
        ScanErrorKind.invalidKey => S.errInvalidKey,
        ScanErrorKind.network => S.errNetwork,
        ScanErrorKind.timeout => S.errTimeout,
        ScanErrorKind.quota => S.errQuota,
        ScanErrorKind.modelNotFound => S.errModel,
        ScanErrorKind.emptyResponse => S.errEmpty,
        ScanErrorKind.server => S.errServer,
        ScanErrorKind.badRequest => S.errBadRequest,
        ScanErrorKind.blocked => S.errBlocked,
        ScanErrorKind.unknown => S.errUnknown,
      };

  String get _body => switch (error.kind) {
        ScanErrorKind.noKey => S.errNoKeyBody,
        ScanErrorKind.invalidKey => S.errInvalidKeyBody,
        ScanErrorKind.network => S.errNetworkBody,
        ScanErrorKind.timeout => S.errTimeoutBody,
        ScanErrorKind.quota => S.errQuotaBody,
        ScanErrorKind.modelNotFound => S.errModelBody,
        ScanErrorKind.emptyResponse => S.errEmptyBody,
        ScanErrorKind.server => S.errServerBody,
        ScanErrorKind.badRequest => S.errBadRequestBody,
        ScanErrorKind.blocked => S.errBlockedBody,
        ScanErrorKind.unknown => S.errUnknownBody,
      };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.error_outline, color: theme.colorScheme.error),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(S.scanErrorTitle,
                      style: theme.textTheme.titleMedium),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(_title, style: theme.textTheme.titleSmall),
            const SizedBox(height: 6),
            Text(_body),
            const SizedBox(height: 12),
            if (error.details.isNotEmpty)
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: Text(S.scanDetails, style: theme.textTheme.bodySmall),
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: SelectableText(
                      error.details,
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: onRetry,
                    icon: const Icon(Icons.refresh),
                    label: Text(S.retry),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: onManual,
                    child: Text(S.scanManual),
                  ),
                ),
              ],
            ),
            if (error.kind == ScanErrorKind.noKey ||
                error.kind == ScanErrorKind.invalidKey)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: TextButton(
                    onPressed: onSettings, child: Text(S.openSettings)),
              ),
          ],
        ),
      ),
    );
  }
}
