import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:myportofolio_mobile/models/project.dart';
import 'package:myportofolio_mobile/navigation/portfolio_page.dart';
import 'package:myportofolio_mobile/services/api_client.dart';
import 'package:myportofolio_mobile/services/auth_state.dart';
import 'package:myportofolio_mobile/widgets/auth_guard.dart';
import 'package:myportofolio_mobile/widgets/left_drawer.dart';

class ProjectFormPage extends StatefulWidget {
  const ProjectFormPage({super.key});
  @override
  State<ProjectFormPage> createState() => _ProjectFormPageState();
}

class _ProjectFormPageState extends State<ProjectFormPage> {
  final _form = GlobalKey<FormState>();
  bool _busy = false;
  final _fields = <String, String>{};
  void _message(String message) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _submit() async {
    if (_busy || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final auth = context.read<AuthState>();
    final api = context.read<ApiClient>();
    setState(() => _busy = true);
    String? usedToken;
    try {
      if (!await ensureLoggedIn(context) || !mounted) return;
      usedToken = auth.token;
      if (usedToken == null) return;
      _form.currentState!.save();
      final saved = await api.createProject(
        Project(
          title: _fields['title']!,
          description: _fields['description']!,
          techStack: _fields['stack']!,
          projectUrl: _fields['url']!,
          projectImageUrl: _fields['image']!,
        ),
        token: usedToken,
      );
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (dialog) => AlertDialog(
          scrollable: true,
          title: const Text('Project added successfully!'),
          content: Text(
            '${saved.title}\n\nSaved to your portfolio. You can find it in View Projects.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialog).pop(),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      if (mounted) {
        _form.currentState!.reset();
        _fields.clear();
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.statusCode == 401 && usedToken != null) {
        auth.expireIfCurrent(usedToken);
        final loggedIn = await ensureLoggedIn(context);
        if (mounted) {
          _message(
            loggedIn
                ? 'Logged in again. Review your draft and tap Save.'
                : 'Your draft is still here. Log in to save it.',
          );
        }
      } else {
        _message(e.message);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _field(
    String key,
    String label, {
    bool url = false,
    bool optional = false,
    int? maxLength,
    int lines = 1,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: TextFormField(
      key: ValueKey('project-$key'),
      enabled: !_busy,
      maxLines: lines,
      maxLength: maxLength,
      keyboardType: url
          ? TextInputType.url
          : (lines > 1 ? TextInputType.multiline : TextInputType.text),
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
        hintText: url ? 'https://example.org/…' : null,
      ),
      onSaved: (value) => _fields[key] = (value ?? '').trim(),
      validator: (raw) {
        final value = (raw ?? '').trim();
        if (value.isEmpty) return optional ? null : 'This field is required.';
        if (url && !isWebUrl(value)) {
          return 'Enter a full http:// or https:// URL.';
        }
        return null;
      },
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Add Project'),
      actions: [
        if (Navigator.of(context).canPop())
          IconButton(
            tooltip: 'Back to portfolio',
            icon: const Icon(Icons.arrow_back),
            onPressed: () => Navigator.pop(context),
          ),
      ],
    ),
    drawer: const LeftDrawer(currentPage: PortfolioPage.addProject),
    body: SafeArea(
      child: Form(
        key: _form,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Publish a project',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Add your work to the public portfolio. Only the image is optional.',
                  ),
                  const SizedBox(height: 20),
                  _field('title', 'Title', maxLength: 255),
                  _field('description', 'Description', lines: 3),
                  _field('stack', 'Tech stack'),
                  _field('url', 'Project URL', url: true, maxLength: 500),
                  _field(
                    'image',
                    'Project image URL (optional)',
                    url: true,
                    optional: true,
                    maxLength: 500,
                  ),
                  FilledButton.icon(
                    onPressed: _busy ? null : _submit,
                    icon: const Icon(Icons.check),
                    label: Text(_busy ? 'Saving…' : 'Save'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
