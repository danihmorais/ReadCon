import 'l10n/active_messages.dart';

void watchCardSelection(Object element, void Function(String)? listener) {}

void renderBlock(Object element, String text, bool math, double size) {}
Future<String> takeCardPhoto() async =>
    throw UnsupportedError(appMessages.browserCameraRequired);
Future<int> cardCache(bool clear) async =>
    throw UnsupportedError('Cache Storage');

void renderInlineFormula(Object element, String text, double size, int color,
    void Function(double, double) measure) {}
