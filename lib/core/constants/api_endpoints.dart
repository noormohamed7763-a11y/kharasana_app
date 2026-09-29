class ApiEndpoints {
  ApiEndpoints._();

  // ---- Auth ----
  static const String register = '/api/Auth/register';
  static const String login = '/api/Auth/login';

  // ---- Factories ----
  static const String factories = '/api/Factories';
  static String factoryById(int id) => '/api/Factories/$id';

  // ---- ConcreteTypes ----
  static const String concreteTypes = '/api/ConcreteTypes';

  // ---- Orders ----
  static const String orders = '/api/Orders';
  static String orderById(int id) => '/api/Orders/$id';
  static String startDelivery(int id) => '/api/Orders/$id/start-delivery';
  static String deliverOrder(int id) => '/api/Orders/$id/deliver';

  // ---- Users ----
  static String userById(int id) => '/api/Users/$id';
  static const String myProfile = '/api/Users/me';
  static String driverStatus(int id) => '/api/Users/$id/driver-status';
}