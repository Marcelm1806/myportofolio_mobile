import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:myportofolio_mobile/models/education.dart';
import 'package:myportofolio_mobile/navigation/portfolio_page.dart';
import 'package:myportofolio_mobile/screens/education_detail_screen.dart';
import 'package:myportofolio_mobile/screens/education_form.dart';
import 'package:myportofolio_mobile/services/api_client.dart';
import 'package:myportofolio_mobile/widgets/auth_guard.dart';
import 'package:myportofolio_mobile/widgets/left_drawer.dart';

class EducationListScreen extends StatefulWidget {
  const EducationListScreen({super.key});
  @override
  State<EducationListScreen> createState() => _EducationListScreenState();
}

class _EducationListScreenState extends State<EducationListScreen> {
  late Future<List<Education>> _entries;
  @override
  void initState() {
    super.initState();
    _entries = context.read<ApiClient>().getEducation();
  }

  Future<void> _refresh() async {
    final next = context.read<ApiClient>().getEducation();
    setState(() {
      _entries = next;
    });
    try {
      await next;
    } on ApiException {
      /* FutureBuilder displays the retry state. */
    }
  }

  Future<void> _add() async {
    if (!await ensureLoggedIn(context) || !mounted) return;
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => const EducationFormPage(returnToList: true),
      ),
    );
    if (saved == true && mounted) await _refresh();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Education'),
      actions: [
        IconButton(
          tooltip: 'Refresh education',
          icon: const Icon(Icons.refresh),
          onPressed: _refresh,
        ),
        IconButton(
          tooltip: 'Add education record',
          icon: const Icon(Icons.add),
          onPressed: _add,
        ),
      ],
    ),
    drawer: const LeftDrawer(currentPage: PortfolioPage.education),
    body: SafeArea(
      child: RefreshIndicator(
        onRefresh: _refresh,
        child: FutureBuilder<List<Education>>(
          future: _entries,
          builder: (context, snapshot) {
            final rows = snapshot.data ?? const <Education>[];
            late final Widget content;
            if (snapshot.connectionState == ConnectionState.waiting) {
              content = const Center(
                child: CircularProgressIndicator(
                  semanticsLabel: 'Loading education',
                ),
              );
            } else if (snapshot.hasError) {
              content = Column(
                children: [
                  Text(snapshot.error.toString(), textAlign: TextAlign.center),
                  TextButton.icon(
                    onPressed: _refresh,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Retry'),
                  ),
                ],
              );
            } else if (rows.isEmpty) {
              content = const Text(
                'No education records yet.',
                textAlign: TextAlign.center,
              );
            } else {
              return ListView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                itemCount: rows.length,
                itemBuilder: (context, index) {
                  final e = rows[index];
                  return Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 680),
                      child: Card(
                        child: ListTile(
                          leading: const Icon(Icons.school_outlined),
                          title: Text(e.institution),
                          subtitle: Text('${e.degree}\n${e.period}'),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute<void>(
                              builder: (_) => EducationDetailScreen(entry: e),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              );
            }
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(32),
              children: [content],
            );
          },
        ),
      ),
    ),
  );
}
