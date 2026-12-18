import 'package:material_ui/material_ui.dart';

import '../customers/customers_list_page.dart';
import '../suppliers/suppliers_list_page.dart';

/// The Contacts tab: Customers and Suppliers as two sub-tabs.
class ContactsPage extends StatelessWidget {
  const ContactsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      // Reduced motion: switch tabs without the slide.
      animationDuration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : null,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Contacts'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Customers'),
              Tab(text: 'Suppliers'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [CustomersListPage(), SuppliersListPage()],
        ),
      ),
    );
  }
}
