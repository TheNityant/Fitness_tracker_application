class VoiceSession {
  bool get supported => false;
  Future<void> prepare() async => throw UnsupportedError(
    'Live voice is available in the web preview only.',
  );
  Future<void> prepareMicrophone() async => throw UnsupportedError(
    'Microphone is available in the web preview only.',
  );
  Future<void> start(
    Map<String, dynamic> config,
    void Function(Map<String, dynamic>) callback,
  ) async => throw UnsupportedError(
    'Live voice is available in the web preview only.',
  );
  void stop() {}
}
