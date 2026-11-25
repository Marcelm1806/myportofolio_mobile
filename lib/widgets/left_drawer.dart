import 'package:flutter/material.dart';
import 'package:myportofolio_mobile/navigation/portfolio_page.dart';

import 'package:provider/provider.dart';
import 'package:myportofolio_mobile/services/auth_state.dart';
import 'package:myportofolio_mobile/widgets/auth_guard.dart';

class LeftDrawer extends StatelessWidget {
  const LeftDrawer({super.key, required this.currentPage});

  final PortfolioPage currentPage;

  Future<void> _navigate(BuildContext context, PortfolioPage page) async {
    final pageContext = Scaffold.of(context).context;
    final navigator = Navigator.of(context);
    // Close the drawer first. Choosing the current entry needs no new route.
    navigator.pop();
    if (page == PortfolioPage.addProject &&
        !await ensureLoggedIn(pageContext)) {
      return;
    }
    if (!navigator.mounted || !pageContext.mounted || page == currentPage) {
      return;
    }
    // Only Home pushes a form. If it is underneath, reuse the original Home
    // (and its scroll position) instead of stacking a second copy of it.
    if (page == PortfolioPage.home && navigator.canPop()) {
      navigator.popUntil((route) => route.isFirst);
      return;
    }
    navigator.pushReplacement(page.route());
  }

  @override
  Widget build(BuildContext context) {
    final isLoggedIn = context.watch<AuthState>().isLoggedIn;
    final colors = Theme.of(context).colorScheme;
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          DrawerHeader(
            decoration: BoxDecoration(color: colors.primary),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'MyPortfolio',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: colors.onPrimary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Marcel Mikula',
                    style: TextStyle(color: colors.onPrimary),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Projects and education',
                    style: TextStyle(color: colors.onPrimary),
                  ),
                ],
              ),
            ),
          ),
          for (final page in PortfolioPage.values)
            ListTile(
              leading: Icon(page.icon),
              title: Text(page.label),
              selected: page == currentPage,
              onTap: () => _navigate(context, page),
            ),
          ListTile(
            leading: Icon(isLoggedIn ? Icons.logout : Icons.login),
            title: Text(isLoggedIn ? 'Logout' : 'Login'),
            onTap: () {
              final pageContext = Scaffold.of(context).context;
              Navigator.pop(context);
              toggleSession(pageContext);
            },
          ),
        ],
      ),
    );
  }
}
