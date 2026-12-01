import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:news_app_clean_architecture/core/widgets/app_feedback.dart';
import 'package:news_app_clean_architecture/core/widgets/app_section_scaffold.dart';
import 'package:news_app_clean_architecture/core/widgets/app_swipe_pages.dart';
import 'package:news_app_clean_architecture/core/widgets/app_state_views.dart';
import 'package:news_app_clean_architecture/features/finanzas/domain/entities/finance_enums.dart';
import 'package:news_app_clean_architecture/features/finanzas/presentation/bloc/finanzas_cubit.dart';
import 'package:news_app_clean_architecture/features/finanzas/presentation/bloc/finanzas_state.dart';
import 'package:news_app_clean_architecture/features/finanzas/presentation/finanzas_route_names.dart';
import 'package:news_app_clean_architecture/features/finanzas/presentation/pages/finance_movements_tab.dart';
import 'package:news_app_clean_architecture/features/finanzas/presentation/pages/finance_settings_page.dart';
import 'package:news_app_clean_architecture/features/finanzas/presentation/pages/finance_summary_tab.dart';

/// Finanzas section: Ingresos, Egresos and Resumen tabs.
class FinanzasWrapper extends StatefulWidget {
  const FinanzasWrapper({super.key});

  @override
  State<FinanzasWrapper> createState() => _FinanzasWrapperState();
}

class _FinanzasWrapperState extends State<FinanzasWrapper> {
  static const _titles = [
    'Finanzas · Ingresos',
    'Finanzas · Egresos',
    'Finanzas · Resumen',
  ];

  int _tabIndex = 0;

  @override
  Widget build(BuildContext context) {
    return BlocListener<FinanzasCubit, FinanzasState>(
      listenWhen: (previous, current) =>
          current.feedback != null && current.feedback != previous.feedback,
      listener: (context, state) {
        final feedback = state.feedback!;
        showAppSnackBar(
          context,
          message: feedback.message,
          variant: feedback.isError
              ? AppSnackBarVariant.error
              : AppSnackBarVariant.info,
        );
      },
      child: AppSectionScaffold(
        title: _titles[_tabIndex],
        currentRouteName: FinanzasRouteNames.finanzas,
        actions: [
          if (_tabIndex < 2)
            IconButton(
              key: const Key('finance_settings'),
              tooltip: 'Categorías y billeteras',
              icon: const Icon(Icons.settings_outlined),
              onPressed: () => FinanceSettingsPage.open(
                context,
                initialTab: _tabIndex == 0 ? 0 : 1,
              ),
            ),
        ],
        body: BlocBuilder<FinanzasCubit, FinanzasState>(
          buildWhen: (previous, current) => previous.status != current.status,
          builder: (context, state) {
            if (state.status == FinanzasStatus.loading) {
              return const AppLoadingState(label: 'Cargando tus finanzas...');
            }
            if (state.status == FinanzasStatus.error) {
              return AppCenteredMessageState(
                icon: Icons.cloud_off_outlined,
                title: 'No pudimos cargar tus finanzas',
                message: state.loadError ?? 'Probá de nuevo en un rato.',
              );
            }
            return Column(
              children: [
                Expanded(
                  child: AppSwipePages(
                    index: _tabIndex,
                    onPageChanged: (index) => setState(() => _tabIndex = index),
                    children: const [
                      FinanceMovementsTab(type: FinanceMovementType.income),
                      FinanceMovementsTab(type: FinanceMovementType.expense),
                      FinanceSummaryTab(),
                    ],
                  ),
                ),
                BottomNavigationBar(
                  currentIndex: _tabIndex,
                  type: BottomNavigationBarType.fixed,
                  onTap: (index) => setState(() => _tabIndex = index),
                  items: const [
                    BottomNavigationBarItem(
                      icon: Icon(Icons.north_east),
                      label: 'Ingresos',
                    ),
                    BottomNavigationBarItem(
                      icon: Icon(Icons.south_east),
                      label: 'Egresos',
                    ),
                    BottomNavigationBarItem(
                      icon: Icon(Icons.pie_chart_outline),
                      label: 'Resumen',
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
