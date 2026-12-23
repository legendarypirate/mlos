/// Shared SaaS API + per-tenant identity for white-label store builds.
///
/// All tenants use the same backend:
///   --dart-define=API_URL=https://api.rcos.mn
///
/// Each App Store / Play Store binary identifies its tenant (domain registered
/// in admin.rcos.mn — primary `domain` or `{slug}.rcos.mn`):
///   --dart-define=TENANT_DOMAIN=teensclub.mn
///
/// Do NOT store a different API URL per tenant in admin — only domain/slug.
class AppConfig {
  static const String apiBaseUrl = String.fromEnvironment(
    'API_URL',
    defaultValue: 'https://api.mlos.mn',
  );

  /// rest_sk public API — meal menus & orders (`/api/v1`).
  /// Override: `--dart-define=KITCHEN_API_URL=http://localhost:5050/api/v1`
  /// Android emulator: `--dart-define=KITCHEN_API_URL=http://10.0.2.2:5050/api/v1`
  static const String kitchenApiBaseUrl = String.fromEnvironment(
    'KITCHEN_API_URL',
    defaultValue: 'https://food.khongorbeestrans.mn/api/v1',
  );

  /// Must match `tenants.subdomain` / `customDomain` / `code` in logistic_saas.
  /// Local ACME web is at acme.localhost:3030; send the tenant slug `acme`
  /// (not the browser URL / port).
  static const String tenantDomain = String.fromEnvironment(
    'TENANT_DOMAIN',
    defaultValue: 'khongor',
  );

  static const String playStoreUrl =
      'https://play.google.com/store/apps/details?id=com.hbcust.customer';
  static const String appStoreUrl =
      'https://apps.apple.com/us/app/hbt-worker/id6757063683';

  static Map<String, String> tenantHeaders({bool json = false}) {
    final headers = <String, String>{
      'X-Tenant-Domain': tenantDomain,
    };
    if (json) headers['Content-Type'] = 'application/json';
    return headers;
  }
}
