import 'package:flutter/material.dart';
import 'package:life_pilot/apps/page_main.dart';
import 'package:life_pilot/auth/page_auth_check.dart';

class AppShell extends StatelessWidget {
  const AppShell({
    super.key,
    this.appBar = const MainPageBar(),
    this.body = const PageMain(),
    this.bottomNavigationBar,
    this.floatingActionButton,
  });

  final PreferredSizeWidget appBar;
  final Widget body;
  final Widget? bottomNavigationBar;
  final Widget? floatingActionButton;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: appBar,
      body: body,
      bottomNavigationBar: bottomNavigationBar,
      floatingActionButton: floatingActionButton,
    );
  }
}
