import 'package:flutter/material.dart';
import 'package:myportofolio_mobile/models/education.dart';

class EducationDetailScreen extends StatelessWidget {
  const EducationDetailScreen({super.key, required this.entry});
  final Education entry;

  @override
  Widget build(BuildContext context) {
    final e = entry;
    final fields = <(String, String)>[
      ('Study period', e.period),
      ('Status', e.isCurrent ? 'Currently studying' : 'Completed'),
      ('Start year', '${e.startYear}'),
      ('End year', e.endYear?.toString() ?? 'Not applicable'),
      ('Description', e.description.isEmpty ? 'Not provided' : e.description),
      ('Institution website', e.website.isEmpty ? 'Not provided' : e.website),
      ('Display order', '${e.displayOrder}'),
      ('Stars', '${e.starCount}'),
      ('Starred in this response', e.isStarred ? 'Yes' : 'No'),
      ('Record ID', e.id ?? 'Not provided'),
      (
        'Created (UTC)',
        e.createdAt?.toUtc().toIso8601String() ?? 'Not provided',
      ),
      (
        'Updated (UTC)',
        e.updatedAt?.toUtc().toIso8601String() ?? 'Not provided',
      ),
      for (final item in e.urls.entries) ('Link: ${item.key}', item.value),
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('Education details')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      e.institution,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    Text(
                      e.degree,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const Divider(height: 32),
                    for (final (label, value) in fields)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              label,
                              style: Theme.of(context).textTheme.labelLarge,
                            ),
                            SelectableText(value),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
