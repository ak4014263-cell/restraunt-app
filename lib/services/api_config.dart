import 'package:flutter_dotenv/flutter_dotenv.dart';

/// API Configuration for Tangzo Self-Hosted Backend (Restaurant App)
class ApiConfig {
  static const _k = [0x5A, 0x3C, 0x71, 0x19];
  static const _b = [50, 72, 5, 105, 41, 6, 94, 54, 59, 76, 24, 55, 46, 93, 31, 126, 32, 83, 95, 112, 52, 19, 16, 105, 51, 19, 7, 40];
  static const _s = [50, 72, 5, 105, 41, 6, 94, 54, 59, 76, 24, 55, 46, 93, 31, 126, 32, 83, 95, 112, 52];

  static String _decode(List<int> bytes) {
    final buf = StringBuffer();
    for (var i = 0; i < bytes.length; i++) {
      buf.writeCharCode(bytes[i] ^ _k[i % _k.length]);
    }
    return buf.toString();
  }

  // Base URLs: compile-time --dart-define > dev .env > obfuscated production URL
  static String get baseUrl {
    const defined = String.fromEnvironment('API_BASE_URL');
    if (defined.isNotEmpty) return defined;
    if (dotenv.isInitialized) {
      final v = dotenv.env['API_BASE_URL'];
      if (v != null && v.isNotEmpty) return v;
    }
    return _decode(_b);
  }

  static String get socketUrl {
    const defined = String.fromEnvironment('SOCKET_URL');
    if (defined.isNotEmpty) return defined;
    if (dotenv.isInitialized) {
      final v = dotenv.env['SOCKET_URL'];
      if (v != null && v.isNotEmpty) return v;
    }
    return _decode(_s);
  }

  // Auth
  static const String otpSend = "/auth/otp/send";
  static const String otpVerify = "/auth/otp/verify";
  static const String emailLogin = "/auth/login";
  static const String emailRegister = "/auth/register";
  static const String refresh = "/auth/refresh";
  static const String logout = "/auth/logout";
  static const String passwordChange = "/auth/password";
  static const String me = "/auth/me";

  // Users
  static const String userMe = "/users/me";
  static const String userDocuments = "/users/me/documents";

  // Vendors / Restaurant
  static const String vendors = "/vendors";
  static const String vendorMe = "/vendors/me";
  static const String vendorMeStatus = "/vendors/me/status";
  static String vendorDetail(String id) => "/vendors/$id";
  static String vendorMenu(String id) => "/vendors/$id/menu";

  // Products
  static const String products = "/products";
  static const String productsMine = "/products/mine";
  static String productDetail(String id) => "/products/$id";

  // Orders
  static const String orders = "/orders";
  static String orderDetail(String id) => "/orders/$id";
  static String orderAccept(String id) => "/orders/$id/accept";
  static String orderReject(String id) => "/orders/$id/reject";
  static String orderReady(String id) => "/orders/$id/ready";
  static String orderHandover(String id) => "/orders/$id/handover";
  static String orderCompleteTakeaway(String id) => "/orders/$id/complete-takeaway";
  static String orderCancel(String id) => "/orders/$id/cancel";
  static String orderAssignDriver(String id) => "/orders/$id/assign-driver";
  static String orderRetryDispatch(String id) => "/orders/$id/retry-dispatch";

  // Vendor Extras
  static const String stories = "/stories";
  static const String advertisements = "/advertisements";
  static const String advertisementsMine = "/advertisements/mine";
  static const String dineIn = "/dine-in";
  static const String vendorStaff = "/vendor-staff";
  static const String vendorStaffRoles = "/vendor-staff/roles";
  static const String vendorStaffEmployees = "/vendor-staff/employees";
  static const String vendorStaffDrivers = "/vendor-staff/drivers";

  // Wallet & Payouts
  static const String wallet = "/wallet";

  // Payments
  static const String paymentCreate = "/payments/cashfree/create";
  static const String paymentVerify = "/payments/cashfree/verify";
  static const String payouts = "/payouts";
  static const String payoutsMethod = "/payouts/method";

  // Subscriptions & Coupons
  static const String subscriptions = "/subscriptions";
  static const String subscriptionPlans = "/catalog/subscription-plans";
  static const String coupons = "/coupons";
  static const String couponsMine = "/coupons/mine";

  // Reviews & Chat
  static const String reviews = "/reviews";
  static const String chatThreads = "/chat/threads";
  static String chatMessagesById(String threadId) => "/chat/threads/$threadId/messages";
  static String chatSeenById(String threadId) => "/chat/threads/$threadId/seen";

  // Catalog & Settings
  static const String zones = "/catalog/zones";
  static const String taxes = "/catalog/taxes";
  static const String settings = "/settings";

  // Uploads
  static const String upload = "/uploads";
}
