import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'app_routes.dart';
import '../storage/secure_storage_service.dart';
import '../utils/api_enums.dart';
import '../../features/authentication/presentation/screens/splash_screen.dart';
import '../../features/authentication/presentation/screens/login_screen.dart';
import '../../features/authentication/presentation/screens/register_screen.dart';
import '../../features/client/presentation/screens/client_home_screen.dart';
import '../../features/client/presentation/screens/client_profile_screen.dart';
import '../../features/client/presentation/screens/client_statement_screen.dart';
import '../../features/driver/presentation/screens/driver_home_screen.dart';
import '../../features/driver/presentation/screens/driver_order_details_screen.dart';
import '../../features/driver/presentation/screens/driver_profile_screen.dart';
import '../../features/factories/presentation/screens/factories_list_screen.dart';
import '../../features/factories/presentation/screens/factory_details_screen.dart';
import '../../features/factories/data/models/factory_dto.dart';
import '../../features/orders/presentation/screens/create_order_screen.dart';
import '../../features/orders/presentation/screens/order_success_screen.dart';
import '../../features/orders/presentation/screens/order_details_screen.dart';
import '../../features/orders/presentation/screens/orders_list_screen.dart';
import '../../features/orders/presentation/screens/add_payment_screen.dart';
import '../../features/orders/presentation/screens/order_tracking_screen.dart';

/// قرار التوجيه بحسب الجلسة والدور.
@visibleForTesting
Future<String?> resolveAuthRedirect(
  SecureStorageService secureStorage,
  String matchedLocation,
) async {
  if (matchedLocation == AppRoutes.splash) return null;

  final hasSession = await secureStorage.hasActiveSession();
  final isAuthRoute = matchedLocation == AppRoutes.login ||
      matchedLocation == AppRoutes.register;

  if (!hasSession && !isAuthRoute) {
    return AppRoutes.login;
  }

  if (hasSession && isAuthRoute) {
    final role = await secureStorage.readRole();

    if (role == UserRole.driver.name) {
      return AppRoutes.driverHome;
    } else if (role == UserRole.client.name) {
      return AppRoutes.clientHome;
    } else {
      return null;
    }
  }

  if (hasSession) {
    final role = await secureStorage.readRole();
    final goingToDriver = matchedLocation.startsWith('/driver');
    final goingToClient = matchedLocation.startsWith('/client');

    if (role == UserRole.driver.name && goingToClient) {
      return AppRoutes.driverHome;
    }
    if (role == UserRole.client.name && goingToDriver) {
      return AppRoutes.clientHome;
    }

    if (role != UserRole.driver.name && role != UserRole.client.name) {
      if (goingToDriver || goingToClient) {
        return AppRoutes.login;
      }
    }
  }

  return null;
}

GoRouter buildRouter(SecureStorageService secureStorage) {
  return GoRouter(
    initialLocation: AppRoutes.splash,
    redirect: (context, state) =>
        resolveAuthRedirect(secureStorage, state.matchedLocation),
    routes: [
      // ============================================================
      // Auth Routes
      // ============================================================
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.register,
        builder: (context, state) => const RegisterScreen(),
      ),

      // ============================================================
      // Client Routes
      // ============================================================
      GoRoute(
        path: AppRoutes.clientHome,
        builder: (context, state) => const ClientHomeScreen(),
      ),
      GoRoute(
        path: AppRoutes.clientFactories,
        builder: (context, state) => const FactoriesListScreen(),
      ),
      GoRoute(
        path: AppRoutes.clientFactoryDetails,
        builder: (context, state) {
          final factory =
              state.extra is FactoryDto ? state.extra as FactoryDto : null;
          if (factory != null) {
            return FactoryDetailsScreen(factory: factory);
          }
          final idParam = state.pathParameters['id'];
          return FactoryDetailsScreen(
            factoryId: idParam != null ? int.tryParse(idParam) : null,
          );
        },
      ),
      GoRoute(
        path: AppRoutes.clientOrders,
        builder: (context, state) => const OrdersListScreen(),
      ),
      GoRoute(
        path: AppRoutes.clientOrderCreate,
        builder: (context, state) {
          final factoryIdParam = state.uri.queryParameters['factoryId'];
          return CreateOrderScreen(
            initialFactoryId:
                factoryIdParam != null ? int.tryParse(factoryIdParam) : null,
          );
        },
      ),
      GoRoute(
        path: AppRoutes.clientOrderSuccess,
        builder: (context, state) {
          final args = state.extra as Map<String, dynamic>?;
          return OrderSuccessScreen(
            orderId: args?['orderId'] as int? ?? 0,
            factoryName: args?['factoryName'] as String? ?? 'المصنع',
            concreteTypeName:
                args?['concreteTypeName'] as String? ?? 'خرسانة جاهزة',
            pouringDate: args?['pouringDate'] as DateTime?,
          );
        },
      ),
      GoRoute(
        path: AppRoutes.clientOrderDetails,
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '');
          if (id == null) {
            return const Scaffold(
              body: Center(child: Text('رقم طلب غير صالح')),
            );
          }
          return OrderDetailsScreen(orderId: id);
        },
      ),
      GoRoute(
        path: AppRoutes.clientOrderTracking,
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '');
          if (id == null) {
            return const Scaffold(
              body: Center(child: Text('رقم طلب غير صالح')),
            );
          }
          return OrderTrackingScreen(orderId: id);
        },
      ),
      GoRoute(
        path: AppRoutes.clientOrderAddPayment,
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '');
          if (id == null) {
            return const Scaffold(
              body: Center(child: Text('رقم طلب غير صالح')),
            );
          }
          return AddPaymentScreen(orderId: id);
        },
      ),
      GoRoute(
        path: AppRoutes.clientStatement,
        builder: (context, state) => const ClientStatementScreen(),
      ),
      GoRoute(
        path: AppRoutes.clientProfile,
        builder: (context, state) => const ClientProfileScreen(),
      ),

      // ============================================================
      // Driver Routes
      // ============================================================
      GoRoute(
        path: AppRoutes.driverHome,
        builder: (context, state) => const DriverHomeScreen(),
      ),
      GoRoute(
        path: AppRoutes.driverProfile,
        builder: (context, state) => const DriverProfileScreen(),
      ),
      GoRoute(
        path: AppRoutes.driverOrderDetails,
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '');
          if (id == null) {
            return const Scaffold(
              body: Center(child: Text('رقم طلب غير صالح')),
            );
          }
          return DriverOrderDetailsScreen(orderId: id);
        },
      ),
    ],
  );
}
