import 'dart:js_interop';

@JS('window.location.reload')
external void _reload();

void reloadWebApp() {
  try {
    _reload();
  } catch (_) {}
}
