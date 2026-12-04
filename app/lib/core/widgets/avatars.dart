import 'package:material_ui/material_ui.dart';

import '../theme/app_palette.dart';
import '../utils/local_images.dart';

String _initialOf(String name) {
  final trimmed = name.trim();
  return trimmed.isEmpty ? '?' : trimmed.characters.first;
}

/// ユーザーのプロフィール画像。画像がなければ名前の1文字目を出す。
class UserAvatar extends StatelessWidget {
  const UserAvatar({
    super.key,
    required this.name,
    this.imageUrl,
    this.size = 40,
  });

  final String name;
  final String? imageUrl;
  final double size;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final image = LocalImages.providerFor(imageUrl);
    return Semantics(
      label: name,
      image: true,
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: palette.surfaceMuted,
          image: image == null
              ? null
              : DecorationImage(image: image, fit: BoxFit.cover),
        ),
        child: image == null
            ? ExcludeSemantics(
                child: Text(
                  _initialOf(name),
                  style: TextStyle(
                    fontSize: size * 0.4,
                    fontWeight: FontWeight.w700,
                    color: palette.textSecondary,
                    height: 1,
                  ),
                ),
              )
            : null,
      ),
    );
  }
}

/// ルームのアイコン。角丸の四角で、画像がなければルーム名の1文字目を出す。
class RoomIcon extends StatelessWidget {
  const RoomIcon({
    super.key,
    required this.name,
    this.imageUrl,
    this.size = 48,
  });

  final String name;
  final String? imageUrl;
  final double size;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final image = LocalImages.providerFor(imageUrl);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.3),
        color: palette.surfaceMuted,
        image: image == null
            ? null
            : DecorationImage(image: image, fit: BoxFit.cover),
      ),
      child: image == null
          ? Text(
              _initialOf(name),
              style: TextStyle(
                fontSize: size * 0.42,
                fontWeight: FontWeight.w800,
                color: palette.text,
                height: 1,
              ),
            )
          : null,
    );
  }
}
