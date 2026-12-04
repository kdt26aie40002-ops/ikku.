import 'key_value_store.dart';

/// Web 以外では、いまはメモリに置くだけ（アプリを閉じると消える）。
KeyValueStore createPlatformKeyValueStore() => MemoryKeyValueStore();
