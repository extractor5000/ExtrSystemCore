import 'dart:io';

import 'package:extr_system_core/extr_system_core.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('generates portrait and landscape multi-page visual samples', () async {
    final output = Directory(
      '${Directory.systemTemp.path}${Platform.pathSeparator}extr-core-pdf-phase3',
    );
    await output.create(recursive: true);
    final theme = await ExtrPdfEngine.defaultTheme();
    final lines = <String>[
      'Árvíztűrő tükörfúrógép – hosszú PDF vizuális regressziós minta',
      for (var index = 1; index <= 120; index++)
        'Tartalmi sor $index: magyar ékezetek őűáéíóöü, stabil tördelés és oldalszám.',
    ];

    final portrait = await ExtrPdfEngine.report(
      title: 'PDF vizuális regresszió – álló',
      moduleId: 'phase3-portrait',
      lines: lines,
      template: ExtrPdfTemplate.nodepadNotes,
      profile: ExtrPdfProfile.standard,
      orientation: ExtrPdfOrientation.portrait,
      theme: theme,
    );
    final landscape = await ExtrPdfEngine.report(
      title: 'PDF vizuális regresszió – fekvő',
      moduleId: 'phase3-landscape',
      lines: lines,
      template: ExtrPdfTemplate.calcReport,
      profile: ExtrPdfProfile.compact,
      orientation: ExtrPdfOrientation.landscape,
      theme: theme,
    );

    final portraitFile = File('${output.path}/portrait-multipage.pdf');
    final landscapeFile = File('${output.path}/landscape-multipage.pdf');
    await portraitFile.writeAsBytes(portrait, flush: true);
    await landscapeFile.writeAsBytes(landscape, flush: true);

    expect(portrait.sublist(0, 4), <int>[37, 80, 68, 70]);
    expect(landscape.sublist(0, 4), <int>[37, 80, 68, 70]);
    expect(await portraitFile.length(), greaterThan(1000));
    expect(await landscapeFile.length(), greaterThan(1000));
  });
}
