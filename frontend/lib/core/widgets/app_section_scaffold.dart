import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:news_app_clean_architecture/core/navigation/auth_redirect.dart';
import 'package:news_app_clean_architecture/core/navigation/route_names.dart';
import 'package:news_app_clean_architecture/core/widgets/app_dialogs.dart';
import 'package:news_app_clean_architecture/core/widgets/module_icons.dart';
import 'package:news_app_clean_architecture/features/auth/presentation/bloc/auth_cubit.dart';
import 'package:news_app_clean_architecture/features/auth/presentation/bloc/auth_state.dart';
import 'package:news_app_clean_architecture/features/finanzas/presentation/finanzas_route_names.dart';
import 'package:news_app_clean_architecture/features/truco/presentation/truco_route_names.dart';

enum AppSectionDrawerVariant { full, auth }

class AppSectionScaffold extends StatelessWidget {
  final String title;
  final String currentRouteName;
  final Widget body;
  final List<Widget> actions;
  final Widget? floatingActionButton;
  final AppSectionDrawerVariant drawerVariant;
  final Object? redirectRouteName;
  final Future<bool> Function()? onWillLeaveSection;

  /// Shows the Noticias bottom bar on the news routes (off while editing a
  /// note, which is not one of its tabs).
  final bool showSectionNav;

  /// Routes of the Noticias module, in bottom bar order.
  static const newsSectionRoutes = [
    AppRouteNames.news,
    AppRouteNames.createArticle,
    AppRouteNames.myNotes,
    AppRouteNames.myFavorites,
  ];

  const AppSectionScaffold({
    super.key,
    required this.title,
    required this.currentRouteName,
    required this.body,
    this.actions = const [],
    this.floatingActionButton,
    this.drawerVariant = AppSectionDrawerVariant.full,
    this.redirectRouteName,
    this.onWillLeaveSection,
    this.showSectionNav = true,
  });

  @override
  Widget build(BuildContext context) {
    final navigator = Navigator.of(context);
    // A section opened as the first route (nothing below it) must go back
    // to Inicio instead of closing the app.
    final backGoesHome =
        currentRouteName != AppRouteNames.dashboard && !navigator.canPop();
    final showNewsNav =
        showSectionNav && newsSectionRoutes.contains(currentRouteName);

    return PopScope(
      canPop: !backGoesHome,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop || !backGoesHome) return;
        navigator.pushReplacementNamed(AppRouteNames.dashboard);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(title, style: const TextStyle(color: Colors.black)),
          actions: actions,
        ),
        drawer: _AppSectionDrawer(
          navigationContext: context,
          currentRouteName: currentRouteName,
          drawerVariant: drawerVariant,
          redirectRouteName: redirectRouteName,
          onWillLeaveSection: onWillLeaveSection,
        ),
        body: body,
        floatingActionButton: floatingActionButton,
        bottomNavigationBar: showNewsNav
            ? _NewsSectionNavBar(
                currentRouteName: currentRouteName,
                onWillLeaveSection: onWillLeaveSection,
              )
            : null,
      ),
    );
  }
}

/// Bottom bar of the Noticias module: Noticias, Crear noticia, Mis notas and
/// Mis favoritos. Switching tabs replaces the current page, so back still
/// returns to Inicio.
class _NewsSectionNavBar extends StatelessWidget {
  final String currentRouteName;
  final Future<bool> Function()? onWillLeaveSection;

  const _NewsSectionNavBar({
    required this.currentRouteName,
    required this.onWillLeaveSection,
  });

  static const _labels = [
    'Noticias',
    'Crear noticia',
    'Mis notas',
    'Mis favoritos',
  ];

  Future<void> _onTap(BuildContext context, int index) async {
    final routeName = AppSectionScaffold.newsSectionRoutes[index];
    if (routeName == currentRouteName) return;

    final leave = onWillLeaveSection;
    if (leave != null && !await leave()) return;
    if (!context.mounted) return;

    final isProtected = routeName != AppRouteNames.news;
    final isAuthenticated =
        context.read<AuthCubit>().state is AuthAuthenticated;
    if (isProtected && !isAuthenticated) {
      await navigateToProtectedRoute(
        context,
        navigationContext: context,
        currentRouteName: currentRouteName,
        routeName: routeName,
        label: _labels[index],
      );
      return;
    }
    Navigator.of(context).pushReplacementNamed(routeName);
  }

  @override
  Widget build(BuildContext context) {
    final index = AppSectionScaffold.newsSectionRoutes.indexOf(
      currentRouteName,
    );
    return BottomNavigationBar(
      key: const ValueKey('news-section-nav'),
      currentIndex: index < 0 ? 0 : index,
      type: BottomNavigationBarType.fixed,
      onTap: (tapped) => _onTap(context, tapped),
      items: const [
        BottomNavigationBarItem(
          icon: Icon(Icons.article_outlined),
          label: 'Noticias',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.add_circle_outline),
          label: 'Crear noticia',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.edit_note),
          label: 'Mis notas',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.favorite_outline),
          label: 'Mis favoritos',
        ),
      ],
    );
  }
}

Future<void> navigateToProtectedRoute(
  BuildContext context, {
  required BuildContext navigationContext,
  required String currentRouteName,
  required String routeName,
  required String label,
  bool closeCurrentDrawer = false,
  Object? redirectArguments,
}) async {
  await navigateRequiringAuthentication(
    context,
    navigationContext: navigationContext,
    currentRouteName: currentRouteName,
    destination: AuthRedirectDestination(
      routeName: routeName,
      arguments: redirectArguments,
    ),
    actionLabel: 'abrir "$label"',
    closeCurrentNavigator: closeCurrentDrawer,
  );
}

class _AppSectionDrawer extends StatelessWidget {
  final BuildContext navigationContext;
  final String currentRouteName;
  final AppSectionDrawerVariant drawerVariant;
  final Object? redirectRouteName;
  final Future<bool> Function()? onWillLeaveSection;

  const _AppSectionDrawer({
    required this.navigationContext,
    required this.currentRouteName,
    required this.drawerVariant,
    required this.redirectRouteName,
    required this.onWillLeaveSection,
  });

  @override
  Widget build(BuildContext context) {
    final authState = context.watch<AuthCubit>().state;
    final isAuthenticated = authState is AuthAuthenticated;

    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          DrawerHeader(
            decoration: BoxDecoration(color: Theme.of(context).primaryColor),
            child: const Align(
              alignment: Alignment.bottomLeft,
              child: Text(
                'MultiApp',
                style: TextStyle(color: Colors.white, fontSize: 24),
              ),
            ),
          ),
          _DrawerRouteTile(
            icon: const Icon(Icons.home),
            label: 'Inicio',
            onTap: () => _openSection(context, AppRouteNames.dashboard),
          ),
          _DrawerRouteTile(
            icon: const Icon(Icons.article_outlined),
            label: 'Noticias',
            onTap: () => _openSection(context, AppRouteNames.news),
          ),
          _DrawerRouteTile(
            icon: const ModuleIcon(ModuleIconKind.spade),
            label: 'La Loba',
            onTap: () => _openSection(context, AppRouteNames.laLoba),
          ),
          _DrawerRouteTile(
            icon: const ModuleIcon(ModuleIconKind.dartboard),
            label: 'Dardos',
            onTap: () => _openSection(context, AppRouteNames.dardos),
          ),
          _DrawerRouteTile(
            icon: const ModuleIcon(ModuleIconKind.swordAce),
            label: 'Truco',
            onTap: () => _openSection(context, TrucoRouteNames.truco),
          ),
          _DrawerRouteTile(
            icon: const Icon(Icons.account_balance_wallet_outlined),
            label: 'Finanzas',
            onTap: () => _navigateToProtectedRoute(
              context,
              routeName: FinanzasRouteNames.finanzas,
              label: 'Finanzas',
            ),
          ),
          const Divider(),
          _DrawerRouteTile(
            icon: const Icon(Icons.person),
            label: 'Mi perfil',
            onTap: () => _navigateToProtectedRoute(
              context,
              routeName: AppRouteNames.userProfile,
              label: 'Mi perfil',
            ),
          ),
          if (drawerVariant == AppSectionDrawerVariant.full && isAuthenticated)
            _DrawerRouteTile(
              icon: const Icon(Icons.logout),
              label: 'Cerrar sesión',
              onTap: () => _onLogoutTapped(context),
            )
          else if (drawerVariant == AppSectionDrawerVariant.full) ...[
            _DrawerRouteTile(
              icon: const Icon(Icons.person_add_alt),
              label: 'Crear cuenta',
              onTap: () => _navigateToRoute(
                context,
                routeName: AppRouteNames.register,
                arguments: redirectRouteName,
              ),
            ),
            _DrawerRouteTile(
              icon: const Icon(Icons.login),
              label: 'Iniciar sesión',
              onTap: () => _navigateToRoute(
                context,
                routeName: AppRouteNames.login,
                arguments: redirectRouteName,
              ),
            ),
          ] else if (currentRouteName == AppRouteNames.login)
            _DrawerRouteTile(
              icon: const Icon(Icons.person_add_alt),
              label: 'Crear cuenta',
              onTap: () => _navigateToRoute(
                context,
                routeName: AppRouteNames.register,
                arguments: redirectRouteName,
                replaceCurrent: true,
              ),
            )
          else
            _DrawerRouteTile(
              icon: const Icon(Icons.login),
              label: 'Iniciar sesión',
              onTap: () => _navigateToRoute(
                context,
                routeName: AppRouteNames.login,
                arguments: redirectRouteName,
                replaceCurrent: true,
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _navigateToProtectedRoute(
    BuildContext context, {
    required String routeName,
    required String label,
  }) async {
    final shouldLeave = await _confirmLeaveSectionIfNeeded(
      routeName: routeName,
    );
    if (!shouldLeave) {
      return;
    }

    await navigateToProtectedRoute(
      context,
      navigationContext: navigationContext,
      currentRouteName: currentRouteName,
      routeName: routeName,
      label: label,
      closeCurrentDrawer: true,
      redirectArguments: null,
    );
  }

  /// Opens a top-level section on top of Inicio, so the back button always
  /// returns to Inicio (never stacks sections or closes the app).
  Future<void> _openSection(BuildContext context, String routeName) async {
    Navigator.of(context).pop();
    if (currentRouteName == routeName) return;

    final shouldLeave = await _confirmLeaveSectionIfNeeded(
      routeName: routeName,
    );
    if (!shouldLeave || !navigationContext.mounted) return;

    final navigator = Navigator.of(navigationContext);
    if (routeName == AppRouteNames.dashboard) {
      navigator.pushNamedAndRemoveUntil(routeName, (_) => false);
      return;
    }
    navigator.pushNamedAndRemoveUntil(
      routeName,
      (route) => route.settings.name == AppRouteNames.dashboard,
    );
  }

  Future<void> _onLogoutTapped(BuildContext context) async {
    final shouldLeave = await _confirmLeaveSectionIfNeeded();
    if (!shouldLeave) {
      return;
    }

    Navigator.of(context).pop();

    final shouldLogout = await showConfirmationDialog(
      navigationContext,
      title: 'Cerrar sesión',
      message: '¿Querés cerrar tu sesión actual?',
      confirmLabel: 'Cerrar sesión',
    );

    if (shouldLogout != true || !navigationContext.mounted) {
      return;
    }

    Navigator.of(navigationContext).popUntil((route) => route.isFirst);
    navigationContext.read<AuthCubit>().logout();
    Navigator.of(
      navigationContext,
    ).pushReplacementNamed(AppRouteNames.dashboard);
  }

  Future<void> _navigateToRoute(
    BuildContext context, {
    required String routeName,
    Object? arguments,
    bool replaceCurrent = false,
    bool closeDrawer = true,
  }) async {
    if (currentRouteName == routeName && arguments == redirectRouteName) {
      if (closeDrawer) {
        Navigator.of(context).pop();
      }
      return;
    }

    final shouldLeave = await _confirmLeaveSectionIfNeeded(
      routeName: routeName,
      arguments: arguments,
      skipIfSameDestination: true,
    );
    if (!shouldLeave) {
      return;
    }

    if (closeDrawer) {
      Navigator.of(context).pop();
    }

    if (replaceCurrent) {
      Navigator.of(
        navigationContext,
      ).pushReplacementNamed(routeName, arguments: arguments);
      return;
    }

    Navigator.of(navigationContext).pushNamed(routeName, arguments: arguments);
  }

  Future<bool> _confirmLeaveSectionIfNeeded({
    String? routeName,
    Object? arguments,
    bool skipIfSameDestination = false,
  }) async {
    final isSameDestination = skipIfSameDestination &&
        routeName != null &&
        currentRouteName == routeName &&
        arguments == redirectRouteName;

    if (isSameDestination || onWillLeaveSection == null) {
      return true;
    }

    return await onWillLeaveSection!();
  }
}

class _DrawerRouteTile extends StatelessWidget {
  final Widget icon;
  final String label;
  final VoidCallback onTap;

  const _DrawerRouteTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(leading: icon, title: Text(label), onTap: onTap);
  }
}
