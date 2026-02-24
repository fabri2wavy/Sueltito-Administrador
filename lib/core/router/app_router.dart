import 'package:go_router/go_router.dart';

import '../../features/admin_home/presentation/pages/admin_home_page.dart';
import '../../features/admin_home/nfc/presentation/pages/nfc_register_page.dart';
import '../../features/admin_home/negocio/presentation/pages/negocio_check_tag_page.dart';
import '../../features/admin_home/negocio/presentation/pages/negocio_register_page.dart';
import '../../features/admin_home/nfc/presentation/pages/tag_list_page.dart';

class AppRouter {
  static final router = GoRouter(
    initialLocation: '/home',
    routes: [
      GoRoute(path: '/home', builder: (_, __) => const AdminHomePage()),
      GoRoute(
        path: '/nfc/register',
        builder: (_, __) => const NfcRegisterPage(),
      ),
      GoRoute(
        path: '/negocio/check-tag',
        builder: (_, __) => const NegocioCheckTagPage(),
      ),
      GoRoute(
        path: '/negocio/register',
        builder: (context, state) {
          final tagUid = state.uri.queryParameters['tag_uid'] ?? '';
          final idTag = state.uri.queryParameters['id_tag'] ?? '';

          return NegocioRegisterPage(tagUid: tagUid, idTag: idTag);
        },
      ),
      GoRoute(
        path: '/nfc/list', // Ruta más coherente con tu estructura
        builder: (context, state) => const TagListPage(),
      ),
    ],
  );
}
