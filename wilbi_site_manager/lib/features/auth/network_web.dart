import 'dart:async';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

Stream<void> onlineEvents() {
  final events = StreamController<void>();
  final listener = ((web.Event _) => events.add(null)).toJS;
  events.onListen = () => web.window.addEventListener('online', listener);
  events.onCancel = () => web.window.removeEventListener('online', listener);
  return events.stream;
}
