import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'core/l10n/app_localizations.dart';
import 'core/theme/app_theme.dart';
import 'state/phasecue_store.dart';
import 'ui/screens/splash_screen.dart';
import 'ui/widgets/app_shell.dart';

class PhaseCueApp extends StatefulWidget {
  const PhaseCueApp({
    super.key,
    required this.store,
    this.skipSplash = false,
  });

  final PhaseCueStore store;
  final bool skipSplash;

  @override
  State<PhaseCueApp> createState() => _PhaseCueAppState();
}

class _PhaseCueAppState extends State<PhaseCueApp> {
  late bool _showSplash;

  @override
  void initState() {
    super.initState();
    _showSplash = !widget.skipSplash;
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<PhaseCueStore>.value(
      value: widget.store,
      child: Consumer<PhaseCueStore>(
        builder: (context, store, _) {
          return MaterialApp(
            title: 'PhaseCue',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: store.settings.themeMode,
            locale: store.settings.locale,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            builder: (context, child) {
              final mq = MediaQuery.of(context);
              final clampedScale =
                  mq.textScaler.scale(1.0).clamp(0.85, 1.35);
              return MediaQuery(
                data: mq.copyWith(
                  textScaler: TextScaler.linear(clampedScale),
                ),
                child: child ?? const SizedBox.shrink(),
              );
            },
            home: AnimatedSwitcher(
              duration: const Duration(milliseconds: 420),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              child: _showSplash
                  ? SplashScreen(
                      key: const ValueKey('phasecue_splash'),
                      l10n: store.l10n,
                      onContinue: () {
                        if (mounted && _showSplash) {
                          setState(() => _showSplash = false);
                        }
                      },
                    )
                  : const AppShell(key: ValueKey('phasecue_shell')),
            ),
          );
        },
      ),
    );
  }
}
