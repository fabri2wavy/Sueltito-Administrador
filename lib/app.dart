import 'package:flutter/material.dart';
import 'core/router/app_router.dart';
import 'package:sueltito_shared/sueltito_shared.dart';

class AppAdmin extends StatelessWidget {
  const AppAdmin({super.key});

  @override
  Widget build(BuildContext context) {
    final router = AppRouter.router;

    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      routerConfig: router,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: SueltitoColors.backgroundGreen,
        colorScheme: ColorScheme.fromSeed(seedColor: SueltitoColors.primaryGreen),
      ),
    );
  }
}
