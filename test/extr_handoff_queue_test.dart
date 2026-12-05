import 'dart:io';

import 'package:extr_system_core/extr_system_core.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Core handoff queue round-trips and removes envelopes', () async {
    final root = Directory.systemTemp.createTempSync('core-handoff-');
    addTearDown(() => root.deleteSync(recursive: true));
    final queue = ExtrHandoffQueue(
      directory: root,
      security: ExtrSecurityEngine(
        moduleId: 'extr-handoff',
        keyStore: MemoryExtrKeyStore(),
      ),
    );
    const envelope = ExtrHandoffEnvelope(
      source: 'calendar',
      target: 'notepad',
      type: 'text',
      payload: <String, Object?>{'value': 'hello'},
    );

    await queue.send(envelope);
    expect((await queue.load()).single.payload['value'], 'hello');
    await queue.removeWhere((item) => item.target == 'notepad');
    expect(await queue.load(), isEmpty);
  });
}
