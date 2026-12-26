import 'package:flutter_test/flutter_test.dart';
import 'package:readcon/l10n/active_messages.dart';
import 'package:readcon/main.dart';

void main() {
  test('errors never expose technical English prefixes', () {
    final s = appMessages;
    expect(errorText(StateError('Falhou')), 'Falhou');
    expect(errorText(Exception('Falhou')), 'Falhou');
    expect(errorText(StateError('No element')), s.errorUnexpected);
    expect(
      errorText(StateError('Failed to open document: FPDF_ERR_FORMAT (3)')),
      s.errorInvalidFile,
    );
    expect(errorText(ArgumentError('x')), s.errorUnexpected);
    expect(errorText(const FormatException('ZIP: a')), s.errorInvalidFile);
    expect(
      errorText(const FormatException('Unexpected character', '{', 0)),
      s.errorInvalidFile,
    );
  });
}
