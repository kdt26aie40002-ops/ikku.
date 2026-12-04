import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

/// 画像 URL から表示用の [ImageProvider] を作る。
///
/// 仮データモードではサーバーに画像を置けないので、選んだ画像をメモリに置き、
/// `memory://` で始まる URL として扱う。
abstract final class LocalImages {
  static const _scheme = 'memory://';
  static final _images = <String, Uint8List>{};
  static var _sequence = 0;

  /// 画像をメモリに置き、その URL を返す。
  static String put(Uint8List bytes) {
    final url = '$_scheme${++_sequence}';
    _images[url] = bytes;
    return url;
  }

  static ImageProvider? providerFor(String? url) {
    if (url == null || url.isEmpty) return null;
    if (url.startsWith(_scheme)) {
      final bytes = _images[url];
      return bytes == null ? null : MemoryImage(bytes);
    }
    return NetworkImage(url);
  }
}
