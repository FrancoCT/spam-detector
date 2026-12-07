import 'package:flutter/material.dart';

import '../../core/controllers/theme_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/curved_bottom_nav_bar.dart';
import '../spam_checker/controllers/spam_checker_controller.dart';
import '../spam_checker/screens/analysis_insights_screen.dart';
import '../spam_checker/screens/spam_checker_screen.dart';

/// Contenedor principal móvil con navegación inferior curva de 2 secciones:
/// 0: Analizar | 1: Análisis (gráficos y cálculo SVM).
class AppShellScreen extends StatefulWidget {
  const AppShellScreen({
    super.key,
    required this.controller,
    required this.themeController,
    this.initialEmailText,
  });

  final SpamCheckerController controller;
  final ThemeController themeController;
  final String? initialEmailText;

  @override
  State<AppShellScreen> createState() => _AppShellScreenState();
}

class _AppShellScreenState extends State<AppShellScreen> {
  int _currentIndex = 0;

  static const List<CurvedNavItem> _navItems = <CurvedNavItem>[
    CurvedNavItem(
      icon: Icons.home_outlined,
      activeIcon: Icons.home_rounded,
      label: 'Analizar',
    ),
    CurvedNavItem(
      icon: Icons.pie_chart_outline_rounded,
      activeIcon: Icons.pie_chart_rounded,
      label: 'Análisis',
    ),
  ];

  void _selectTab(int index) {
    if (_currentIndex == index) return;
    FocusScope.of(context).unfocus();
    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      body: IndexedStack(
        index: _currentIndex,
        children: <Widget>[
          SpamCheckerScreen(
            controller: widget.controller,
            themeController: widget.themeController,
            initialEmailText: widget.initialEmailText,
            onOpenAnalysisTab: () => _selectTab(1),
          ),
          AnalysisInsightsScreen(
            controller: widget.controller,
            onGoToAnalyze: () => _selectTab(0),
          ),
        ],
      ),
      bottomNavigationBar: CurvedBottomNavBar(
        items: _navItems,
        currentIndex: _currentIndex,
        accentColor: AppColors.navBarAccent,
        onTap: _selectTab,
      ),
    );
  }
}
