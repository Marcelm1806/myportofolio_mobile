import 'package:flutter/material.dart';
import 'package:myportofolio_mobile/screens/education_form.dart';
import 'package:myportofolio_mobile/screens/menu.dart';
import 'package:myportofolio_mobile/screens/education_list_screen.dart';
import 'package:myportofolio_mobile/screens/project_form.dart';

import 'package:myportofolio_mobile/screens/project_list_screen.dart';

/// The card and drawer must open the same screen, even if a label changes.
enum PortfolioPage {
  home('Home', Icons.home_outlined),
  projects('View Projects', Icons.folder_open_outlined),
  addProject('Add Project', Icons.add_circle_outline),
  education('View Education', Icons.school),
  addEducation('Add Education', Icons.school_outlined);

  const PortfolioPage(this.label, this.icon);
  final String label;
  final IconData icon;

  bool get requiresLogin => this == addProject || this == addEducation;

  MaterialPageRoute<void> route() => MaterialPageRoute<void>(
    builder: (_) => switch (this) {
      PortfolioPage.home => const MyHomePage(),
      PortfolioPage.projects => const ProjectListScreen(),
      PortfolioPage.addProject => const ProjectFormPage(),
      PortfolioPage.education => const EducationListScreen(),
      PortfolioPage.addEducation => const EducationFormPage(),
    },
  );
}
