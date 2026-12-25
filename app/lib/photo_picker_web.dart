import 'dart:js_interop';

@JS('repPhoto.pick')
external JSPromise<JSString?> _pick();

class PhotoPicker {
  bool get supported => true;
  Future<String?> pick() async => (await _pick().toDart)?.toDart;
}
