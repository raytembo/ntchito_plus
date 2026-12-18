import 'package:material_ui/material_ui.dart';

import 'invoices/invoices_list_page.dart';
import 'payments/payments_list_page.dart';

/// The Sales tab: Invoices and Payments as two sub-tabs.
class SalesPage extends StatelessWidget {
  const SalesPage({super.key});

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
          title: const Text('Sales'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Invoices'),
              Tab(text: 'Payments'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [InvoicesListPage(), PaymentsListPage()],
        ),
      ),
    );
  }
}
