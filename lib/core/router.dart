import 'package:flutter/foundation.dart' show ValueNotifier;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/accounts/accounts_page.dart';
import '../features/auth/auth_controller.dart';
import '../features/auth/login_page.dart';
import '../features/auth/signup_page.dart';
import '../features/auth/splash_page.dart';
import '../features/catalog/categories/categories_list_page.dart';
import '../features/catalog/categories/category.dart';
import '../features/catalog/categories/category_form_page.dart';
import '../features/catalog/products/product_detail_page.dart';
import '../features/catalog/products/product_form_page.dart';
import '../features/catalog/products/products_list_page.dart';
import '../features/catalog/tax_rates/tax_rate.dart';
import '../features/catalog/tax_rates/tax_rate_form_page.dart';
import '../features/catalog/tax_rates/tax_rates_list_page.dart';
import '../features/catalog/warehouses/warehouse.dart';
import '../features/catalog/warehouses/warehouse_form_page.dart';
import '../features/catalog/warehouses/warehouses_list_page.dart';
import '../features/contacts/contacts_page.dart';
import '../features/customers/customer_detail_page.dart';
import '../features/customers/customer_form_page.dart';
import '../features/home/home_page.dart';
import '../features/more/more_page.dart';
import '../features/more/profile_page.dart';
import '../features/organizations/add_member_page.dart';
import '../features/organizations/create_organization_page.dart';
import '../features/organizations/members_page.dart';
import '../features/organizations/organization_settings_page.dart';
import '../features/organizations/organization_picker_page.dart';
import '../features/sales/invoices/invoice_detail_page.dart';
import '../features/sales/invoices/invoice.dart';
import '../features/sales/invoices/invoice_form_page.dart';
import '../features/sales/payments/payment.dart';
import '../features/sales/payments/payment_detail_page.dart';
import '../features/sales/payments/payment_form_page.dart';
import '../features/sales/sales_page.dart';
import '../features/shell/app_shell.dart';
import '../features/stock/adjust_stock_page.dart';
import '../features/stock/stock_level.dart';
import '../features/stock/stock_levels_page.dart';
import '../features/stock/stock_movements_page.dart';
import '../features/suppliers/supplier_detail_page.dart';
import '../features/suppliers/supplier_form_page.dart';

/// Routes and guards.
/// Not signed in -> sign-in. Signed in with no organization chosen -> the
/// picker (or Create organization if they have none). Otherwise the tabs.
final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.listen(authControllerProvider, (previous, next) => refresh.value++);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: refresh,
    redirect: (context, state) {
      final auth = ref.read(authControllerProvider);
      final location = state.matchedLocation;

      // Checking the saved session (or it failed): stay on the splash screen.
      if (auth.isLoading || auth.hasError) {
        return location == '/splash' ? null : '/splash';
      }
      final onAuthPage = location == '/login' || location == '/signup';
      final account = accountOf(auth);
      if (account == null) return onAuthPage ? null : '/login';

      final needsOrganization = account.current == null;
      final organizationHome = account.organizations.isEmpty
          ? '/organizations/new'
          : '/organizations';
      if (onAuthPage || location == '/splash') {
        return needsOrganization ? organizationHome : '/home';
      }
      if (needsOrganization && !location.startsWith('/organizations')) {
        return organizationHome;
      }
      if (needsOrganization &&
          account.organizations.isEmpty &&
          location == '/organizations') {
        return '/organizations/new';
      }
      return null;
    },
    routes: [
      GoRoute(path: '/splash', builder: (context, state) => const SplashPage()),
      GoRoute(
        path: '/login',
        builder: (context, state) =>
            LoginPage(initialEmail: state.extra as String?),
      ),
      GoRoute(path: '/signup', builder: (context, state) => const SignupPage()),
      GoRoute(
        path: '/organizations',
        builder: (context, state) => const OrganizationPickerPage(),
      ),
      GoRoute(
        path: '/organizations/new',
        builder: (context, state) => const CreateOrganizationPage(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AppShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                builder: (context, state) => const HomePage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/sales',
                builder: (context, state) => const SalesPage(),
                routes: [
                  // 'new' must come before ':id' or it is read as an id.
                  // extra: a draft's InvoiceDetail, for "Edit as new draft".
                  GoRoute(
                    path: 'new',
                    builder: (context, state) =>
                        InvoiceFormPage(prefill: state.extra as InvoiceDetail?),
                  ),
                  // Payments. extra: a PaymentPreset when opened from an invoice.
                  GoRoute(
                    path: 'payments/new',
                    builder: (context, state) =>
                        PaymentFormPage(preset: state.extra as PaymentPreset?),
                  ),
                  GoRoute(
                    path: 'payments/:id',
                    builder: (context, state) =>
                        PaymentDetailPage(id: state.pathParameters['id']!),
                  ),
                  GoRoute(
                    path: ':id',
                    builder: (context, state) =>
                        InvoiceDetailPage(id: state.pathParameters['id']!),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/stock',
                builder: (context, state) => const StockLevelsPage(),
                routes: [
                  GoRoute(
                    path: 'adjust',
                    builder: (context, state) => const AdjustStockPage(),
                  ),
                  // The ids come from the path; the level (if passed) gives the title.
                  GoRoute(
                    path: 'movements/:productId/:warehouseId',
                    builder: (context, state) => StockMovementsPage(
                      productId: state.pathParameters['productId']!,
                      warehouseId: state.pathParameters['warehouseId']!,
                      level: state.extra as StockLevel?,
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/contacts',
                builder: (context, state) => const ContactsPage(),
                routes: [
                  // 'new' must come before ':id' or it would be read as an id.
                  GoRoute(
                    path: 'customers/new',
                    builder: (context, state) => const CustomerFormPage(),
                  ),
                  GoRoute(
                    path: 'customers/:id',
                    builder: (context, state) =>
                        CustomerDetailPage(id: state.pathParameters['id']!),
                    routes: [
                      GoRoute(
                        path: 'edit',
                        builder: (context, state) => CustomerFormPage(
                          id: state.pathParameters['id'],
                        ),
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'suppliers/new',
                    builder: (context, state) => const SupplierFormPage(),
                  ),
                  GoRoute(
                    path: 'suppliers/:id',
                    builder: (context, state) =>
                        SupplierDetailPage(id: state.pathParameters['id']!),
                    routes: [
                      GoRoute(
                        path: 'edit',
                        builder: (context, state) => SupplierFormPage(
                          id: state.pathParameters['id'],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/more',
                builder: (context, state) => const MorePage(),
                routes: [
                  GoRoute(
                    path: 'profile',
                    builder: (context, state) => const ProfilePage(),
                  ),
                  GoRoute(
                    path: 'accounts',
                    builder: (context, state) => const AccountsPage(),
                  ),
                  GoRoute(
                    path: 'members',
                    builder: (context, state) => const MembersPage(),
                    routes: [
                      GoRoute(
                        path: 'new',
                        builder: (context, state) => const AddMemberPage(),
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'organization',
                    builder: (context, state) => const OrganizationSettingsPage(),
                  ),
                  // Products. 'new' must come before ':id' or it is read as an id.
                  GoRoute(
                    path: 'products',
                    builder: (context, state) => const ProductsListPage(),
                    routes: [
                      GoRoute(
                        path: 'new',
                        builder: (context, state) => const ProductFormPage(),
                      ),
                      GoRoute(
                        path: ':id',
                        builder: (context, state) =>
                            ProductDetailPage(id: state.pathParameters['id']!),
                        routes: [
                          GoRoute(
                            path: 'edit',
                            builder: (context, state) => ProductFormPage(
                              id: state.pathParameters['id'],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  // Categories, tax rates and warehouses: edit receives the row
                  // the user tapped in the list as `extra`.
                  GoRoute(
                    path: 'categories',
                    builder: (context, state) => const CategoriesListPage(),
                    routes: [
                      GoRoute(
                        path: 'new',
                        builder: (context, state) => const CategoryFormPage(),
                      ),
                      GoRoute(
                        path: 'edit',
                        builder: (context, state) =>
                            CategoryFormPage(initial: state.extra as Category?),
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'tax-rates',
                    builder: (context, state) => const TaxRatesListPage(),
                    routes: [
                      GoRoute(
                        path: 'new',
                        builder: (context, state) => const TaxRateFormPage(),
                      ),
                      GoRoute(
                        path: 'edit',
                        builder: (context, state) =>
                            TaxRateFormPage(initial: state.extra as TaxRate?),
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'warehouses',
                    builder: (context, state) => const WarehousesListPage(),
                    routes: [
                      GoRoute(
                        path: 'new',
                        builder: (context, state) => const WarehouseFormPage(),
                      ),
                      GoRoute(
                        path: 'edit',
                        builder: (context, state) => WarehouseFormPage(
                          initial: state.extra as Warehouse?,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );
});
