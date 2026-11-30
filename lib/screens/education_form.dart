import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:myportofolio_mobile/models/education.dart';
import 'package:myportofolio_mobile/services/api_client.dart';
import 'package:myportofolio_mobile/services/auth_state.dart';
import 'package:myportofolio_mobile/widgets/auth_guard.dart';
import 'package:myportofolio_mobile/models/education_rules.dart';
import 'package:myportofolio_mobile/navigation/portfolio_page.dart';
import 'package:myportofolio_mobile/widgets/left_drawer.dart';

class EducationFormPage extends StatefulWidget {
  const EducationFormPage({super.key, this.returnToList = false});
  final bool returnToList;

  @override
  State<EducationFormPage> createState() => _EducationFormPageState();
}

enum _Field {
  institution('Institution *'),
  degree('Degree / programme *'),
  start('Start year *'),
  end('End year *'),
  description('Description (optional)'),
  website('Institution website (optional)'),
  order('Display order *');

  const _Field(this.label);
  final String label;
}

class _EducationFormPageState extends State<EducationFormPage> {
  final _formKey = GlobalKey<FormState>();
  // The fields themselves own the text. Their keys let us read one snapshot
  // when saving and find the first invalid field in display order.
  final _keys = {
    for (final field in _Field.values)
      field: GlobalKey<FormFieldState<String>>(),
  };
  bool _current = false;
  bool _showErrors = false;
  bool _saving = false;

  String _read(_Field field) => _keys[field]!.currentState?.value?.trim() ?? '';

  Widget _input(
    _Field field, {
    required FormFieldValidator<String> validator,
    String? hint,
    String? initialValue,
    TextInputType? keyboard,
    TextInputAction action = TextInputAction.next,
    bool multiline = false,
    bool updatesPeriod = false,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: TextFormField(
      key: _keys[field],
      enabled: !_saving,
      initialValue: initialValue,
      decoration: InputDecoration(
        labelText: field.label,
        hintText: hint,
        errorMaxLines: 4,
        border: const OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
        ),
      ),
      textInputAction: multiline ? TextInputAction.newline : action,
      keyboardType: multiline ? TextInputType.multiline : keyboard,
      minLines: multiline ? 2 : 1,
      maxLines: multiline ? 5 : 1,
      validator: validator,
      onChanged: updatesPeriod ? (_) => setState(() {}) : null,
    ),
  );

  void _revealFirstError() {
    // Error text changes the layout. Scroll after it has been laid out.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      for (final key in _keys.values) {
        if (key.currentState?.hasError == true) {
          Scrollable.ensureVisible(
            key.currentContext!,
            alignment: 0.15,
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
          );
          break;
        }
      }
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) {
      setState(() => _showErrors = true);
      _revealFirstError();
      return;
    }
    final draft = Education(
      institution: _read(_Field.institution),
      degree: _read(_Field.degree),
      startYear: int.parse(_read(_Field.start)),
      endYear: _current ? null : int.parse(_read(_Field.end)),
      isCurrent: _current,
      description: _read(_Field.description),
      website: _read(_Field.website),
      displayOrder: int.parse(_read(_Field.order)),
    );
    final api = context.read<ApiClient>();
    final auth = context.read<AuthState>();
    String? token;
    setState(() => _saving = true);
    try {
      if (!await ensureLoggedIn(context) || !mounted) return;
      token = auth.token;
      if (token == null) return;
      final saved = await api.createEducation(draft, token: token);
      if (!mounted) return;
      await _confirm(saved);
      if (!mounted) return;
      if (widget.returnToList) {
        Navigator.of(context).pop(true);
      } else {
        Navigator.of(context).pushReplacement(PortfolioPage.education.route());
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(e.message)));
      if (e.statusCode == 401 && token != null) {
        auth.expireIfCurrent(token);
        if (!auth.isLoggedIn && await ensureLoggedIn(context) && mounted) {
          // The expiry notice has done its job; make Save immediately reachable.
          ScaffoldMessenger.of(context).removeCurrentSnackBar();
        }
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _confirm(Education saved) => showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Education saved'),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (label, value) in [
            ('Institution', saved.institution),
            ('Degree / programme', saved.degree),
            ('Start year', '${saved.startYear}'),
            ('End year', saved.endYear?.toString() ?? 'Not applicable'),
            ('Currently studying', saved.isCurrent ? 'Yes' : 'No'),
            ('Description', saved.description),
            ('Institution website', saved.website),
            ('Display order', '${saved.displayOrder}'),
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text('$label: ${value.isEmpty ? "Not provided" : value}'),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: const Text('View education list'),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final period = EducationRules.period(
      _read(_Field.start),
      _read(_Field.end),
      current: _current,
    );
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Add Education',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        backgroundColor: theme.scaffoldBackgroundColor,
        actions: [
          if (Navigator.of(context).canPop())
            IconButton(
              tooltip: 'Back to portfolio',
              icon: const Icon(Icons.arrow_back),
              onPressed: () => Navigator.pop(context),
            ),
        ],
      ),
      drawer: const LeftDrawer(currentPage: PortfolioPage.addEducation),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Form(
                key: _formKey,
                autovalidateMode: _showErrors
                    ? AutovalidateMode.onUserInteraction
                    : AutovalidateMode.disabled,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        'Academic record',
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Add a degree, exchange semester or other programme. Fields marked * are required.',
                    ),
                    const SizedBox(height: 24),
                    _input(
                      _Field.institution,
                      validator: (v) => EducationRules.text(
                        v,
                        requiredMessage: 'Enter the institution name.',
                        maxLength: 255,
                      ),
                    ),
                    _input(
                      _Field.degree,
                      validator: (v) => EducationRules.text(
                        v,
                        requiredMessage: 'Enter the degree or programme.',
                        maxLength: 255,
                      ),
                    ),
                    Semantics(
                      header: true,
                      child: Text(
                        'Study period',
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _input(
                      _Field.start,
                      keyboard: TextInputType.number,
                      hint: 'e.g. 2024',
                      validator: EducationRules.startYear,
                      updatesPeriod: true,
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Currently studying'),
                      value: _current,
                      onChanged: _saving
                          ? null
                          : (value) => setState(() => _current = value),
                    ),
                    const SizedBox(height: 8),
                    // Preserve a completed end year when trying the switch, but
                    // never validate it as required or include it for ongoing study.
                    Visibility(
                      visible: !_current,
                      maintainState: true,
                      child: _input(
                        _Field.end,
                        keyboard: TextInputType.number,
                        validator: (v) => EducationRules.endYear(
                          v,
                          start: _read(_Field.start),
                          current: _current,
                        ),
                        updatesPeriod: true,
                      ),
                    ),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Text(
                          period == null
                              ? 'Complete the years to preview your study period.'
                              : 'Portfolio timeline: $period',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onPrimaryContainer,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    _input(
                      _Field.description,
                      multiline: true,
                      validator: (v) => EducationRules.text(v),
                    ),
                    _input(
                      _Field.website,
                      keyboard: TextInputType.url,
                      hint: 'https://www.ui.ac.id',
                      validator: EducationRules.website,
                    ),
                    _input(
                      _Field.order,
                      initialValue: '0',
                      keyboard: TextInputType.number,
                      hint: '0 appears first',
                      validator: EducationRules.displayOrder,
                      action: TextInputAction.done,
                    ),
                    ElevatedButton.icon(
                      onPressed: _saving ? null : _save,
                      icon: const Icon(Icons.check_rounded),
                      label: const Text('Save'),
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
}
