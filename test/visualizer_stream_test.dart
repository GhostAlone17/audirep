import 'package:audi_rep/core/native/audio_native_bridge.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('detener y reanudar conserva el mismo stream de las ondas', () async {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    for (final name in ['audi_rep/audio', 'audi_rep/visualizer']) {
      final channel = MethodChannel(name);
      messenger.setMockMethodCallHandler(channel, (_) async => null);
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    }
    final bridge = AudioNativeBridge();
    addTearDown(bridge.dispose);

    await bridge.startVisualizer();
    final first = bridge.visualizerStream;
    await bridge.stopVisualizer();
    await bridge.startVisualizer();

    expect(identical(bridge.visualizerStream, first), isTrue);
  });
}
