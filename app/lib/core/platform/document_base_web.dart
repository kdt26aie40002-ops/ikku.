import 'package:web/web.dart' as web;

/// アプリが置かれている場所（index.html の `<base href>`）。
///
/// GitHub Pages では `https://<ユーザー>.github.io/<リポジトリ名>/` のように、
/// サイトのルートではなくフォルダの中に置かれる。
Uri? documentBaseUri() => Uri.tryParse(web.document.baseURI);
