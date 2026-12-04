import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_palette.dart';
import 'feedback.dart';
import 'pressable.dart';

enum ImageShape { circle, rounded }

/// 押すと端末の写真を選べる画像。プロフィール画像・ルームアイコンで使う。
class ImagePickerButton extends StatelessWidget {
  const ImagePickerButton({
    super.key,
    required this.placeholder,
    required this.onPicked,
    this.bytes,
    this.size = 88,
    this.shape = ImageShape.circle,
  });

  /// まだ画像を選んでいないときに出すもの（現在のアイコンなど）。
  final Widget placeholder;
  final ValueChanged<Uint8List> onPicked;

  /// 選んだ画像。
  final Uint8List? bytes;
  final double size;
  final ImageShape shape;

  Future<void> _pick(BuildContext context) async {
    try {
      // アイコンは小さく表示するだけなので、保存容量を節約するため小さくする
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 256,
        maxHeight: 256,
        imageQuality: 80,
      );
      if (file == null) return;
      onPicked(await file.readAsBytes());
    } on Exception {
      if (context.mounted) showMessage(context, '画像を読み込めませんでした');
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final radius = BorderRadius.circular(
      shape == ImageShape.circle ? size / 2 : size * 0.3,
    );
    final image = bytes == null
        ? placeholder
        : ClipRRect(
            borderRadius: radius,
            child: Image.memory(
              bytes!,
              width: size,
              height: size,
              fit: BoxFit.cover,
            ),
          );
    return Pressable(
      onTap: () => _pick(context),
      semanticLabel: '画像を選ぶ',
      child: SizedBox.square(
        dimension: size + 6,
        child: Stack(
          children: [
            Positioned(left: 0, top: 0, child: image),
            Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: palette.primary,
                  shape: BoxShape.circle,
                  border: Border.all(color: palette.surface, width: 2),
                ),
                child: Icon(
                  Icons.photo_camera_rounded,
                  size: 15,
                  color: palette.onPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
