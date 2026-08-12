import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:scalewealthestate/widgets/app_sidebar.dart';

/// Shell screen for Admin users.
///
/// Wraps [StatefulNavigationShell] with responsive [AppSidebar] navigation.
class AdminShell extends StatelessWidget {
  final StatefulNavigationShell navigationShell;
  const AdminShell({super.key, required this.navigationShell});

  @override
  Widget build(BuildContext context) {
    return AppSidebar(body: navigationShell);
  }
}

