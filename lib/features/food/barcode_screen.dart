import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../l10n/app_strings.dart';
import '../../services/barcode_lookup.dart';
import '../../theme.dart';
import 'meal_form_screen.dart';

/// Scans a packaged product and opens the meal form with its values per 100 g.
/// When the product is not in Open Food Facts, or there is no connection, it
/// offers to type the numbers from the pack instead.
class BarcodeScreen extends StatefulWidget {
  const BarcodeScreen({super.key, this.service});

  /// Injected in tests; defaults to the real Open Food Facts lookup.
  final BarcodeLookupService? service;

  @override
  State<BarcodeScreen> createState() => _BarcodeScreenState();
}

class _BarcodeScreenState extends State<BarcodeScreen> {
  final MobileScannerController _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
    formats: const [
      BarcodeFormat.ean13,
      BarcodeFormat.ean8,
      BarcodeFormat.upcA,
      BarcodeFormat.upcE,
      BarcodeFormat.code128,
    ],
  );
  late final BarcodeLookupService _service =
      widget.service ?? BarcodeLookupService();

  bool _busy = false;
  bool _torch = false;
  bool _notFound = false;
  bool _cameraIssue = false;
  String? _code;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_busy || _notFound || _error != null || _cameraIssue) return;
    String? raw;
    for (final barcode in capture.barcodes) {
      final value = barcode.rawValue;
      if (value != null && BarcodeLookupService.looksLikeBarcode(value)) {
        raw = value;
        break;
      }
    }
    if (raw == null) return;

    setState(() {
      _busy = true;
      _code = raw;
    });
    try {
      await _controller.stop();
    } catch (_) {}

    try {
      final product = await _service.lookup(raw);
      if (!mounted) return;
      if (product == null) {
        setState(() {
          _busy = false;
          _notFound = true;
        });
        return;
      }
      await Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => MealFormScreen(
          initialFood: product.toFood(),
          source: 'barcode',
        ),
      ));
      if (!mounted) return;
      setState(() {
        _busy = false;
        _code = null;
      });
      await _controller.start();
    } on BarcodeException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e.kind == BarcodeError.network
            ? S.t('barcodeNoNet')
            : S.t('barcodeServer');
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = S.t('barcodeServer');
      });
    }
  }

  Future<void> _again() async {
    setState(() {
      _notFound = false;
      _error = null;
      _cameraIssue = false;
      _code = null;
    });
    try {
      await _controller.start();
    } catch (_) {
      if (mounted) setState(() => _cameraIssue = true);
    }
  }

  void _typeIt() {
    Navigator.of(context).pushReplacement(MaterialPageRoute<void>(
      builder: (_) => const MealFormScreen(source: 'barcode'),
    ));
  }

  Future<void> _toggleTorch() async {
    try {
      await _controller.toggleTorch();
      if (mounted) setState(() => _torch = !_torch);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final showCard = _notFound || _error != null || _cameraIssue;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(S.t('barcodeTitle')),
        actions: [
          IconButton(
            tooltip: S.t('barcodeTitle'),
            icon: Icon(_torch ? Icons.flash_on : Icons.flash_off),
            onPressed: _toggleTorch,
          ),
        ],
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: _onDetect,
            onDetectError: (error, stack) {
              if (mounted) setState(() => _cameraIssue = true);
            },
          ),
          if (!showCard) ...[
            IgnorePointer(
              child: Center(
                child: Container(
                  width: 260,
                  height: 170,
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.white70, width: 2),
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
              ),
            ),
            Positioned(
              left: Gap.xl,
              right: Gap.xl,
              top: Gap.xl,
              child: Text(
                S.t('barcodeHint'),
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(color: Colors.white),
              ),
            ),
          ],
          if (_busy)
            ColoredBox(
              color: Colors.black54,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(),
                    const SizedBox(height: Gap.m),
                    Text(S.t('barcodeSearching'),
                        style: theme.textTheme.bodyMedium
                            ?.copyWith(color: Colors.white)),
                  ],
                ),
              ),
            ),
          if (showCard)
            Positioned(
              left: Gap.l,
              right: Gap.l,
              bottom: Gap.xl,
              child: BarcodeMessageCard(
                title: _cameraIssue
                    ? S.t('barcodeErrorTitle')
                    : (_notFound
                        ? S.t('barcodeNotFoundTitle')
                        : S.t('barcodeErrorTitle')),
                body: _cameraIssue
                    ? S.t('barcodeNoCamera')
                    : (_error ??
                        S.t('barcodeNotFoundBody')
                            .replaceAll('{code}', _code ?? '')),
                primaryLabel: S.t('barcodeTypeIt'),
                onPrimary: _typeIt,
                secondaryLabel: _cameraIssue ? null : S.t('barcodeScanAgain'),
                onSecondary: _cameraIssue ? null : _again,
              ),
            ),
        ],
      ),
    );
  }
}

/// Card shown over the camera when a scan cannot go straight to the form.
class BarcodeMessageCard extends StatelessWidget {
  const BarcodeMessageCard({
    super.key,
    required this.title,
    required this.body,
    required this.primaryLabel,
    required this.onPrimary,
    this.secondaryLabel,
    this.onSecondary,
  });

  final String title;
  final String body;
  final String primaryLabel;
  final VoidCallback onPrimary;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: scheme.primaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(Icons.qr_code_scanner, size: 19, color: scheme.primary),
            ),
            const SizedBox(width: Gap.m),
            Expanded(
                child: Text(title, style: theme.textTheme.titleSmall)),
          ]),
          const SizedBox(height: Gap.m),
          Text(body, style: theme.textTheme.bodyMedium),
          const SizedBox(height: Gap.l),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: onPrimary,
              child: Text(primaryLabel),
            ),
          ),
          if (secondaryLabel != null) ...[
            const SizedBox(height: Gap.s),
            SizedBox(
              width: double.infinity,
              child: TextButton(
                onPressed: onSecondary,
                child: Text(secondaryLabel!),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
