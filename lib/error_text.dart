part of 'main.dart';

/// Texto de erro para o usuário: sem prefixos técnicos em inglês.
String errorText(Object error) {
  debugPrint('ReadCon: $error');
  final s = appMessages;
  if (error is String) return error;
  if (error is StorageFailure) return error.message;
  if (error is TimeoutException) return s.errorTimeout;
  if (error is http.ClientException) return s.errorNetwork;
  if (error is FormatException) {
    // Erros de leitura (JSON, ZIP, EPUB) trazem só detalhes técnicos.
    final technical =
        error.source != null ||
        error.message == 'PDF' || RegExp(r'^(ZIP|EPUB): ').hasMatch(error.message);
    return technical ? s.errorInvalidFile : error.message;
  }
  if (error is StateError) {
    if (error.message.contains('FPDF_ERR_FORMAT')) {
      return s.errorInvalidFile;
    }
    const internal = {
      'No element',
      'Too many elements',
      'Archive closed',
      'Painter',
    };
    return internal.contains(error.message) ? s.errorUnexpected : error.message;
  }
  const prefix = 'Exception: ';
  final text = error.toString();
  if (error is Exception && text.startsWith(prefix)) {
    return text.substring(prefix.length);
  }
  return s.errorUnexpected;
}
