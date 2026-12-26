import 'dart:js_interop';

@JS('repPhoto.pick')
external JSPromise<JSString?> _pick([JSBoolean? chat]);

class PhotoPicker {
  bool get supported => true;
  Future<String?> pickChat() async => (await _pick(true.toJS).toDart)?.toDart;
  Future<String?> pick() async => (await _pick().toDart)?.toDart;
}
