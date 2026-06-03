import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:go_router/go_router.dart";

import "../features/auth/login_page.dart";
import "../features/auth/signup_page.dart";
import "../features/invite/invite_lookup_page.dart";
import "../features/invite/invite_redeem_page.dart";
import "../features/landlord/dashboard_page.dart";
import "../features/landlord/inventory_page.dart";
import "../features/landlord/properties_page.dart";
import "../features/landlord/quotes_page.dart";
import "../features/landlord/reminders_page.dart";
import "../features/landlord/requests_page.dart";
import "../features/root/root_page.dart";
import "../features/tenant/new_tenant_request_page.dart";
import "../features/tenant/tenant_requests_page.dart";

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: "/",
    routes: [
      GoRoute(path: "/", builder: (context, state) => const RootPage()),
      GoRoute(path: "/login", builder: (context, state) => const LoginPage()),
      GoRoute(path: "/signup", builder: (context, state) => const SignupPage()),
      GoRoute(
        path: "/invite",
        builder: (context, state) => const InviteLookupPage(),
      ),
      GoRoute(
        path: "/invite/:code",
        builder: (context, state) =>
            InviteRedeemPage(code: state.pathParameters["code"] ?? ""),
      ),
      GoRoute(
        path: "/landlord",
        builder: (context, state) => const LandlordDashboardPage(),
      ),
      GoRoute(
        path: "/landlord/properties",
        builder: (context, state) => const LandlordPropertiesPage(),
      ),
      GoRoute(
        path: "/landlord/requests",
        builder: (context, state) => const LandlordRequestsPage(),
      ),
      GoRoute(
        path: "/landlord/reminders",
        builder: (context, state) => const LandlordRemindersPage(),
      ),
      GoRoute(
        path: "/landlord/inventory",
        builder: (context, state) => const LandlordInventoryPage(),
      ),
      GoRoute(
        path: "/landlord/quotes",
        builder: (context, state) => const LandlordQuotesPage(),
      ),
      GoRoute(
        path: "/tenant/requests",
        builder: (context, state) => const TenantRequestsPage(),
      ),
      GoRoute(
        path: "/tenant/requests/new",
        builder: (context, state) => const NewTenantRequestPage(),
      ),
    ],
  );
});
