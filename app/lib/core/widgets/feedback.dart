import 'package:material_ui/material_ui.dart';

/// 画面下に短いメッセージを出す。
void showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
