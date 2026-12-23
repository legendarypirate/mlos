# Road (tenant mobile app)

White-label Flutter app for SaaS tenants. **One shared API** for everyone:

- API: `https://api.rcos.mn`
- Tenant identity: `X-Tenant-Domain` (domain registered in [admin.rcos.mn](https://admin.rcos.mn))

Do **not** configure a different backend URL per tenant in admin — only the tenant
`domain` / `{slug}.rcos.mn`.

## Build per tenant (App Store / Play Store)

```bash
flutter build apk \
  --dart-define=API_URL=https://api.rcos.mn \
  --dart-define=TENANT_DOMAIN=teensclub.mn

flutter build ios \
  --dart-define=API_URL=https://api.rcos.mn \
  --dart-define=TENANT_DOMAIN=teensclub.mn
```

Replace `TENANT_DOMAIN` with that tenant’s primary domain from admin (or
`{slug}.rcos.mn`). Defaults (if omitted): `API_URL=https://api.rcos.mn`,
`TENANT_DOMAIN=teensclub.mn`.

Also change `applicationId` / bundle id / branding assets per white-label binary.
