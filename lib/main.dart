import 'package:material_ui/material_ui.dart';
import 'package:svoido/l10n/strings.dart';

void main() => runApp(const SvoiDoApp());

class SvoiDoApp extends StatelessWidget {
  const SvoiDoApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    onGenerateTitle: (context) => Strings.of(context)!.appTitle,
    localizationsDelegates: Strings.localizationsDelegates,
    supportedLocales: Strings.supportedLocales,
    theme: ThemeData(colorSchemeSeed: const Color(0xff386657)),
    home: const _Welcome(),
  );
}

class _Welcome extends StatelessWidget {
  const _Welcome();

  @override
  Widget build(BuildContext context) {
    final strings = Strings.of(context)!;
    final type = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(strings.appTitle, style: type.displayMedium),
              Text(strings.tagline, style: type.titleMedium),
            ],
          ),
        ),
      ),
    );
  }
}
