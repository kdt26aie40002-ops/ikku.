import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'platform_key_value_store_stub.dart'
    if (dart.library.js_interop) 'platform_key_value_store_web.dart';

/// 端末（ブラウザ）に小さなデータを保存する場所。
///
/// Web では、ブラウザ全体で共有される localStorage と、タブ（ウィンドウ）ごとに
/// 分かれる sessionStorage を使う。ほかのタブで保存された変更は [changes] で届く。
abstract interface class KeyValueStore {
  String? read(String key);

  /// 保存できなかった（容量不足など）ときは例外になる。
  void write(String key, String value);

  void remove(String key);

  /// タブ（ウィンドウ）ごとに分かれた保存場所から読む。
  String? readSession(String key);

  /// タブ（ウィンドウ）ごとに分かれた保存場所に書く。null なら消す。
  void writeSession(String key, String? value);

  /// ほかのタブ（ウィンドウ）で変わったキー。どのキーか分からないときは null。
  Stream<String?> get changes;
}

final keyValueStoreProvider = Provider<KeyValueStore>(
  (ref) => createPlatformKeyValueStore(),
);

/// メモリ上の保存場所（テスト用・Web 以外用。アプリを閉じると消える）。
///
/// 同じ [MemoryStorageArea] を渡した複数のインスタンスは、別々のタブのようにふるまう。
class MemoryKeyValueStore implements KeyValueStore {
  MemoryKeyValueStore([MemoryStorageArea? area])
    : _area = area ?? MemoryStorageArea() {
    _subscription = _area._changes.stream.listen((change) {
      if (!identical(change.source, this)) _changes.add(change.key);
    });
  }

  final MemoryStorageArea _area;
  final _session = <String, String>{};
  final _changes = StreamController<String?>.broadcast();
  late final StreamSubscription<_AreaChange> _subscription;

  @override
  String? read(String key) => _area._values[key];

  @override
  void write(String key, String value) {
    if (_area._values[key] == value) return;
    _area._values[key] = value;
    _area._changes.add((source: this, key: key));
  }

  @override
  void remove(String key) {
    if (_area._values.remove(key) != null) {
      _area._changes.add((source: this, key: key));
    }
  }

  @override
  String? readSession(String key) => _session[key];

  @override
  void writeSession(String key, String? value) {
    if (value == null) {
      _session.remove(key);
    } else {
      _session[key] = value;
    }
  }

  @override
  Stream<String?> get changes => _changes.stream;

  void dispose() {
    _subscription.cancel();
    _changes.close();
  }
}

/// [MemoryKeyValueStore] どうしで共有する保存領域（ブラウザの localStorage に相当）。
class MemoryStorageArea {
  final _values = <String, String>{};
  final _changes = StreamController<_AreaChange>.broadcast();
}

typedef _AreaChange = ({Object source, String key});
