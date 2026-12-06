class ApiEndpoints {
  ApiEndpoints._();

  // ---- Auth ----
  static const String register = '/Auth/register';
  static const String login = '/Auth/login';
  static const String activate = '/Auth/activate';
  static const String refreshToken = '/Auth/refresh-token';
  static const String revokeToken = '/Auth/revoke-token';

  // ---- Factories ----
  static const String factories = '/Factories';
  static String factoryById(int id) => '/Factories/$id';

  // ---- Favorites ----
  static const String favoriteFactories = '/Favorites/factories';
  static String favoriteFactoryById(int id) => '/Favorites/factories/$id';

  // ---- ConcreteTypes ----
  static const String concreteTypes = '/ConcreteTypes';

  // ---- Orders ----
  static const String orders = '/Orders';
  static String orderById(int id) => '/Orders/$id';
  static String startDelivery(int id) => '/Orders/$id/start-delivery';
  static String deliverOrder(int id) => '/Orders/$id/deliver';
  static String cancelOrder(int id) => '/Orders/$id/cancel';
  static String orderQuoteViewed(int id) => '/Orders/$id/quote/viewed';
  static String orderQuoteApprove(int id) => '/Orders/$id/quote/approve';
  static String orderQuoteReject(int id) => '/Orders/$id/quote/reject';
  static String paymentReceipt(int orderId) =>
      '/Orders/$orderId/payments/receipt';

  // ---- Users ----
  static String userById(int id) => '/Users/$id';
  static const String myProfile = '/Users/me';
  static const String myFcmToken = '/Users/me/fcm-token';
  static String driverStatus(int id) => '/Users/$id/driver-status';

  // ---- Trips ----
  static const String trips = '/Trips';
  static String tripsByOrder(int orderId) => '/Trips/orders/$orderId';
  static String createTrip(int orderId) => '/Trips/orders/$orderId/trips';
  static String createTripsBatch(int orderId) =>
      '/Trips/orders/$orderId/trips/batch';
  static String tripStatus(int tripId) => '/Trips/$tripId/status';
  static String tripById(int tripId) => '/Trips/$tripId';
}
