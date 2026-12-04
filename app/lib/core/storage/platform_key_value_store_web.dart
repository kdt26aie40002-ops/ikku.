import 'package:web/web.dart' as web;

import 'key_value_store.dart';

KeyValueStore createPlatformKeyValueStore() => _BrowserKeyValueStore();

/// ブラウザの localStorage（全タブ共有）と sessionStorage（タブごと）。
class _BrowserKeyValueStore implements KeyValueStore {
  _BrowserKeyValueStore()
    : changes = web.EventStreamProviders.storageEvent
          .forTarget(web.window)
          .map((event) => event.key)
          .asBroadcastStream();

  /// storage イベントは、ほかのタブで変更されたときだけ届く。
  @override
  final Stream<String?> changes;

  @override
  String? read(String key) => web.window.localStorage.getItem(key);

  @override
  void write(String key, String value) =>
      web.window.localStorage.setItem(key, value);

  @override
  void remove(String key) => web.window.localStorage.removeItem(key);

  @override
  String? readSession(String key) => web.window.sessionStorage.getItem(key);

  @override
  void writeSession(String key, String? value) {
    if (value == null) {
      web.window.sessionStorage.removeItem(key);
    } else {
      web.window.sessionStorage.setItem(key, value);
    }
  }
}
