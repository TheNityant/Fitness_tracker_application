import 'dart:convert';
import 'dart:js_interop';

@JS('repVoice.prepare')
external JSPromise<JSAny?> _prepare();
@JS('repVoice.prepareMicrophone')
external JSPromise<JSAny?> _prepareMicrophone();
@JS('repVoice.start')
external JSPromise<JSAny?> _start(JSString config, JSFunction callback);
@JS('repVoice.stop')
external void _stop();

class VoiceSession {
  bool get supported => true;
  Future<void> prepare() async {
    await _prepare().toDart;
  }

  Future<void> prepareMicrophone() async {
    await _prepareMicrophone().toDart;
  }

  Future<void> start(
    Map<String, dynamic> config,
    void Function(Map<String, dynamic>) callback,
  ) async {
    await _start(
      jsonEncode(config).toJS,
      ((JSString event) => callback(
        Map<String, dynamic>.from(jsonDecode(event.toDart) as Map),
      )).toJS,
    ).toDart;
  }

  void stop() => _stop();
}
