import 'package:extr_system_core/extr_system_core.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'external test protocol returns a machine-readable Core report',
    () async {
      final report = await ExtrTestProtocol.runCore(
        moduleId: 'protocol-test',
        version: '0.0.0',
        moduleProbe: () async => 'module hook rendben',
        includeStorage: false,
      );

      expect(report.protocolVersion, 1);
      expect(report.uiContract, ExtrUiContract.v150);
      expect(report.coreVersion, ExtrUiContract.coreVersion);
      expect(report.passed, isTrue, reason: report.encodeJson());
      expect(report.toJson()['checks'], hasLength(8));
      expect(report.encodeJson(), contains('"passed":true'));
    },
  );

  test('external test flags are parsed without guessing', () {
    expect(ExtrTestProtocol.requested(['--extr-test', '--json']), isTrue);
    expect(ExtrTestProtocol.jsonRequested(['--json']), isTrue);
    expect(ExtrTestProtocol.requested(['--help']), isFalse);
  });
}
