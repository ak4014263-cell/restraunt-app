import 'package:flutter_dotenv/flutter_dotenv.dart';

/// API Configuration for Tangzo Self-Hosted Backend (Restaurant App)
class ApiConfig {
  // Base URLs (loaded from .env, with localhost fallback)
  static String get baseUrl =>
      dotenv.env['API_BASE_URL'] ?? "http://localhost:4000/api/v1";

  static String get socketUrl =>
      dotenv.env['SOCKET_URL'] ?? "http://localhost:4000";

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
