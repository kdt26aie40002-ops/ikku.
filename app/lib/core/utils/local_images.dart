import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

/// 画像 URL から表示用の [ImageProvider] を作る。
///
/// デモ版ではサーバーに画像を置けないので、選んだ画像を data URL（画像そのものを
/// 文字列にしたもの）にして保存する。
abstract final class LocalImages {
  static final _decoded = <String, MemoryImage>{};

  /// 画像を data URL にする。
  static String encode(Uint8List bytes) =>
      Uri.dataFromBytes(bytes, mimeType: mimeTypeOf(bytes)).toString();

  static ImageProvider? providerFor(String? url) {
    if (url == null || url.isEmpty) return null;
    if (url.startsWith('data:')) {
      // 同じ画像を何度も変換しないよう、変換結果を使い回す
      return _decoded.putIfAbsent(
        url,
        () => MemoryImage(UriData.parse(url).contentAsBytes()),
      );
    }
    return NetworkImage(url);
  }

  /// 画像の先頭のバイトから種類を判定する。
  static String mimeTypeOf(Uint8List bytes) {
    bool startsWith(List<int> signature) {
      if (bytes.length < signature.length) return false;
      for (var i = 0; i < signature.length; i++) {
        if (bytes[i] != signature[i]) return false;
      }
      return true;
    }
    if (startsWith([0x89, 0x50, 0x4E, 0x47])) return 'image/png';
    if (startsWith([0x47, 0x49, 0x46])) return 'image/gif';
    if (startsWith([0x52, 0x49, 0x46, 0x46])) return 'image/webp';
    return 'image/jpeg';
  }
}
