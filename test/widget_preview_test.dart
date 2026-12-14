import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Renders the home-screen widget design at the proportions the phone reports,
/// so the layout can be reviewed without a launcher. This mirrors
/// res/layout/widget_mufasa.xml (wide) and widget_mufasa_small.xml (compact),
/// with the same colours as res/values/colors.xml.
Future<void> _font(String family, List<String> paths) async {
  final loader = FontLoader(family);
  for (final path in paths) {
    final bytes = File(path).readAsBytesSync();
    loader.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  await loader.load();
}

class _Palette {
  const _Palette({
    required this.surface,
    required this.stroke,
    required this.ink,
    required this.ink2,
    required this.primary,
    required this.onPrimary,
    required this.track,
    required this.protein,
    required this.carb,
    required this.fat,
    required this.ground,
  });

  final Color surface, stroke, ink, ink2, primary, onPrimary, track;
  final Color protein, carb, fat, ground;

  static const light = _Palette(
    surface: Color(0xFFFFFDF8),
    stroke: Color(0xFFE2D6BF),
    ink: Color(0xFF2B231A),
    ink2: Color(0xFF6E6153),
    primary: Color(0xFF8A5A16),
    onPrimary: Color(0xFFFFFFFF),
    track: Color(0xFFEFE6D5),
    protein: Color(0xFFA8434B),
    carb: Color(0xFFAE7420),
    fat: Color(0xFF4F7695),
    ground: Color(0xFFEDE3D2),
  );

  static const dark = _Palette(
    surface: Color(0xFF1D1915),
    stroke: Color(0xFF3A332A),
    ink: Color(0xFFECE3D5),
    ink2: Color(0xFFA89A86),
    primary: Color(0xFFE9B96A),
    onPrimary: Color(0xFF2A1C05),
    track: Color(0xFF2E2820),
    protein: Color(0xFFDE9298),
    carb: Color(0xFFE3B769),
    fat: Color(0xFF93B6D2),
    ground: Color(0xFF0D0B09),
  );
}

class _Ring extends CustomPainter {
  _Ring(this.palette, this.ratio);
  final _Palette palette;
  final double ratio;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.shortestSide * 0.11;
    final rect = Rect.fromCircle(
      center: size.center(Offset.zero),
      radius: (size.shortestSide - stroke) / 2,
    );
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = palette.track;
    canvas.drawArc(rect, 0, 6.2832, false, track);
    if (ratio > 0) {
      final arc = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..color = palette.primary;
      canvas.drawArc(rect, -1.5708, 6.2832 * ratio, false, arc);
    }
  }

  @override
  bool shouldRepaint(_Ring old) => old.ratio != ratio || old.palette != palette;
}

class _WidgetMock extends StatelessWidget {
  const _WidgetMock({
    required this.palette,
    required this.arabic,
    required this.compact,
    required this.width,
    required this.height,
  });

  final _Palette palette;
  final bool arabic;
  final bool compact;
  final double width, height;

  @override
  Widget build(BuildContext context) {
    String t(String en, String ar) => arabic ? ar : en;
    const left = 1030;
    const eaten = 1170;
    const goal = 2200;
    final macros = [
      (t('Protein', 'بروتين'), 70, 150, palette.protein),
      (t('Carbs', 'كارب'), 148, 220, palette.carb),
      (t('Fat', 'دهون'), 31, 70, palette.fat),
    ];
    final ratio = (eaten / goal).clamp(0.0, 1.0);

    Widget ring(double font) => Stack(
      alignment: Alignment.center,
      children: [
        Positioned.fill(child: CustomPaint(painter: _Ring(palette, ratio))),
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '$left',
              style: TextStyle(
                fontSize: font,
                fontWeight: FontWeight.w700,
                color: palette.ink,
              ),
            ),
            Text(
              t('left', 'متبقي'),
              style: TextStyle(fontSize: compact ? 8 : 10, color: palette.ink2),
            ),
          ],
        ),
      ],
    );

    Widget macroLine((String, int, int, Color) m) => Padding(
      padding: EdgeInsets.only(top: compact ? 2 : 3),
      child: Row(
        children: [
          Expanded(
            child: Text(
              m.$1,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: compact ? 9 : 10, color: palette.ink2),
            ),
          ),
          if (!compact) ...[
            SizedBox(
              width: 52,
              height: 5,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: LinearProgressIndicator(
                  value: (m.$2 / m.$3).clamp(0.0, 1.0),
                  minHeight: 5,
                  backgroundColor: palette.track,
                  valueColor: AlwaysStoppedAnimation<Color>(m.$4),
                ),
              ),
            ),
            const SizedBox(width: 6),
          ],
          Directionality(
            textDirection: TextDirection.ltr,
            child: Text(
              '${m.$2} / ${m.$3}',
              style: TextStyle(fontSize: compact ? 9 : 10, color: palette.ink2),
            ),
          ),
        ],
      ),
    );

    final body = Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(flex: 100, child: ring(compact ? 15 : 24)),
        SizedBox(width: compact ? 8 : 14),
        Expanded(
          flex: compact ? 100 : 145,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Directionality(
                textDirection: TextDirection.ltr,
                child: Text(
                  compact
                      ? '$eaten / $goal'
                      : '$eaten / $goal ${t('kcal', 'سعرات')}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: compact ? 9 : 10,
                    color: palette.ink2,
                  ),
                ),
              ),
              ...macros.map(macroLine),
            ],
          ),
        ),
      ],
    );

    return Directionality(
      textDirection: arabic ? TextDirection.rtl : TextDirection.ltr,
      child: Container(
        width: width,
        height: height,
        padding: EdgeInsets.all(compact ? 10 : 12),
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: palette.stroke),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Image.asset(
                  'assets/logo.png',
                  width: compact ? 14 : 18,
                  height: compact ? 14 : 18,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    t('Mufasa', 'موفاسا'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: compact ? 11 : 13,
                      fontWeight: FontWeight.w700,
                      color: palette.ink,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: compact ? 4 : 6),
            Expanded(child: body),
            if (!compact) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Container(
                      height: 32,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: palette.primary,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        t('Add meal', 'أكلة جديدة'),
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: palette.onPrimary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Container(
                      height: 32,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: palette.stroke),
                      ),
                      child: Text(
                        t('Start workout', 'ابدأ تمرين'),
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: palette.ink,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

void main() {
  const mf = '/tmp/flutter/bin/cache/artifacts/material_fonts';
  setUpAll(() async {
    await _font('Roboto', [
      '$mf/Roboto-Regular.ttf',
      '$mf/Roboto-Medium.ttf',
      '$mf/Roboto-Bold.ttf',
    ]);
    await _font('MaterialIcons', ['$mf/MaterialIcons-Regular.otf']);
    const n = '/usr/share/fonts/truetype/noto/NotoSansArabic-';
    await _font('NotoArabic', [
      '${n}Regular.ttf',
      '${n}SemiBold.ttf',
      '${n}Bold.ttf',
    ]);
  });

  Future<void> shoot(WidgetTester tester, String name) async {
    await tester.pumpAndSettle();
    final boundary = tester.firstRenderObject<RenderRepaintBoundary>(
      find.byKey(const ValueKey('shot')),
    );
    await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 2.4);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      File('/tmp/shots/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
    });
  }

  Widget harness({
    required _Palette palette,
    required bool arabic,
    required bool compact,
    required double width,
    required double height,
  }) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      useMaterial3: true,
      fontFamily: 'Roboto',
      fontFamilyFallback: const ['NotoArabic'],
      scaffoldBackgroundColor: palette.ground,
    ),
    home: Scaffold(
      body: Center(
        child: RepaintBoundary(
          key: const ValueKey('shot'),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: _WidgetMock(
              palette: palette,
              arabic: arabic,
              compact: compact,
              width: width,
              height: height,
            ),
          ),
        ),
      ),
    ),
  );

  // The size the vivo launcher gave it: about 334 x 168 dp.
  const wideW = 334.0;
  const wideH = 168.0;

  testWidgets('wide ar dark', (tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 220));
    await tester.pumpWidget(
      harness(
        palette: _Palette.dark,
        arabic: true,
        compact: false,
        width: wideW,
        height: wideH,
      ),
    );
    await shoot(tester, 'widget_ar_dark');
  });

  testWidgets('wide ar light', (tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 220));
    await tester.pumpWidget(
      harness(
        palette: _Palette.light,
        arabic: true,
        compact: false,
        width: wideW,
        height: wideH,
      ),
    );
    await shoot(tester, 'widget_ar_light');
  });

  testWidgets('wide en light', (tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 220));
    await tester.pumpWidget(
      harness(
        palette: _Palette.light,
        arabic: false,
        compact: false,
        width: wideW,
        height: wideH,
      ),
    );
    await shoot(tester, 'widget_en_light');
  });

  testWidgets('compact ar dark', (tester) async {
    await tester.binding.setSurfaceSize(const Size(220, 180));
    await tester.pumpWidget(
      harness(
        palette: _Palette.dark,
        arabic: true,
        compact: true,
        width: 160,
        height: 110,
      ),
    );
    await shoot(tester, 'widget_compact_ar_dark');
  });
}
