import 'package:material_ui/material_ui.dart';

/// ログイン状態を確かめている間に出す画面。
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Text('一句。', style: Theme.of(context).textTheme.displaySmall),
      ),
    );
  }
}
