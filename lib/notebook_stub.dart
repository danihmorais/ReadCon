void mountNotebook(
  Object frame,
  String config,
  void Function(String) receive,
) {}
void flushNotebook(Object frame) {}
void enableNotebook(Object frame, bool enabled) {}

void mountGemini(
  Object frame,
  String config,
  Future<bool> Function(String) link,
  Future<String> Function() materials,
) {}
