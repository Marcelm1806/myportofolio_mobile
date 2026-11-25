import 'package:flutter/material.dart';
import 'package:myportofolio_mobile/models/project.dart';

class ProjectDetailScreen extends StatelessWidget {
  const ProjectDetailScreen({super.key, required this.project});
  final Project project;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Project details')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'PORTFOLIO PROJECT',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SelectableText(
                    project.title,
                    style: theme.textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 16),
                  if (isWebUrl(project.projectImageUrl))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.network(
                          project.projectImageUrl,
                          height: 200,
                          fit: BoxFit.contain,
                          semanticLabel: 'Image for ${project.title}',
                          errorBuilder: (_, error, trace) => const Padding(
                            padding: EdgeInsets.all(16),
                            child: Text('Project image unavailable.'),
                          ),
                        ),
                      ),
                    ),
                  for (final (label, value) in [
                    ('Description', project.description),
                    ('Tech stack', project.techStack),
                    ('Project URL', project.projectUrl),
                    if (project.projectImageUrl.isNotEmpty)
                      ('Image URL', project.projectImageUrl),
                    if (project.id != null) ('Project ID', project.id!),
                  ]) ...[
                    Text(label, style: theme.textTheme.titleMedium),
                    const SizedBox(height: 4),
                    SelectableText(value.isEmpty ? 'Not provided' : value),
                    const SizedBox(height: 18),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
