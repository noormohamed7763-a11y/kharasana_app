/// مسارات التطبيق.
///
/// كلّ ثابت هنا يقابله `GoRoute` في [buildRouter].
class AppRoutes {
  AppRoutes._();

  // ============================================================
  // Auth Routes
  // ============================================================
  static const splash = '/';
  static const login = '/login';
  static const register = '/register';

  // ============================================================
  // Client Routes
  // ============================================================
  static const clientHome = '/client/home';
  static const clientFactories = '/client/factories';
  static const clientFactoryDetails = '/client/factories/:id';
  static const clientOrders = '/client/orders';
  static const clientOrderCreate = '/client/orders/create';
  static const clientOrderSuccess = '/client/orders/success';
  static const clientOrderDetails = '/client/orders/:id';
  static const clientOrderTracking = '/client/orders/:id/tracking';
  static const clientOrderAddPayment = '/client/orders/:id/payments/add';
  static const clientStatement = '/client/statement';
  static const clientProfile = '/client/profile';

  // ============================================================
  // Driver Routes
  // ============================================================
  static const driverHome = '/driver/home';
  static const driverOrderDetails = '/driver/orders/:id';
  static const driverProfile = '/driver/profile';
}
