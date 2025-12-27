import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/theme_provider.dart';
import '../providers/auth_provider.dart';
import '../../core/theme/hims_theme.dart';
import 'login_page.dart';
import 'admin_page.dart';

/// Страница настроек
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Настройки'),
      ),
      body: Consumer<AuthProvider>(
        builder: (context, authProvider, child) {
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Информация о пользователе
              if (authProvider.currentUser != null)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Профиль',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 16),
                        ListTile(
                          leading: CircleAvatar(
                            backgroundColor: HimsTheme.primaryBeige,
                            child: Text(
                              authProvider.currentUser!.username[0].toUpperCase(),
                              style: const TextStyle(
                                color: HimsTheme.black,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          title: Text(authProvider.currentUser!.username),
                          subtitle: Text(authProvider.currentUser!.email),
                          trailing: authProvider.isAdmin
                              ? Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: HimsTheme.primaryBeige,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: const Text(
                                    'Admin',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                )
                              : null,
                        ),
                      ],
                    ),
                  ),
                ),

              const SizedBox(height: 16),

              // Админ-панель
              if (authProvider.isAdmin)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Администрирование',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 16),
                        ListTile(
                          leading: const Icon(Icons.admin_panel_settings),
                          title: const Text('Админ-панель'),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const AdminPage(),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),

              if (authProvider.isAdmin) const SizedBox(height: 16),

              // Тема приложения
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Внешний вид',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),
                      ListTile(
                        title: const Text('Тема приложения'),
                        subtitle: Text(
                          themeProvider.themeMode == ThemeMode.light
                              ? 'Светлая'
                              : themeProvider.themeMode == ThemeMode.dark
                                  ? 'Темная'
                                  : 'Системная',
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () {
                          showDialog(
                            context: context,
                            builder: (context) => AlertDialog(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              title: const Text('Выберите тему'),
                              content: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  RadioListTile<ThemeMode>(
                                    title: const Text('Светлая'),
                                    value: ThemeMode.light,
                                    groupValue: themeProvider.themeMode,
                                    onChanged: (value) {
                                      if (value != null) {
                                        themeProvider.setThemeMode(value);
                                        Navigator.of(context).pop();
                                      }
                                    },
                                  ),
                                  RadioListTile<ThemeMode>(
                                    title: const Text('Темная'),
                                    value: ThemeMode.dark,
                                    groupValue: themeProvider.themeMode,
                                    onChanged: (value) {
                                      if (value != null) {
                                        themeProvider.setThemeMode(value);
                                        Navigator.of(context).pop();
                                      }
                                    },
                                  ),
                                  RadioListTile<ThemeMode>(
                                    title: const Text('Системная'),
                                    value: ThemeMode.system,
                                    groupValue: themeProvider.themeMode,
                                    onChanged: (value) {
                                      if (value != null) {
                                        themeProvider.setThemeMode(value);
                                        Navigator.of(context).pop();
                                      }
                                    },
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Выход
              if (authProvider.isAuthenticated)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ListTile(
                          leading: const Icon(
                            Icons.logout,
                            color: HimsTheme.accentRed,
                          ),
                          title: const Text(
                            'Выйти',
                            style: TextStyle(color: HimsTheme.accentRed),
                          ),
                          onTap: () async {
                            final confirmed = await showDialog<bool>(
                              context: context,
                              builder: (context) => AlertDialog(
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                title: const Text('Выход'),
                                content: const Text('Вы уверены, что хотите выйти?'),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.of(context).pop(false),
                                    child: const Text('Отмена'),
                                  ),
                                  TextButton(
                                    onPressed: () => Navigator.of(context).pop(true),
                                    style: TextButton.styleFrom(
                                      foregroundColor: HimsTheme.accentRed,
                                    ),
                                    child: const Text('Выйти'),
                                  ),
                                ],
                              ),
                            );

                            if (confirmed == true) {
                              await authProvider.logout();
                              if (context.mounted) {
                                Navigator.of(context).pushAndRemoveUntil(
                                  MaterialPageRoute(
                                    builder: (_) => const LoginPage(),
                                  ),
                                  (route) => false,
                                );
                              }
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                ),

              const SizedBox(height: 16),

              // О приложении
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'О приложении',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),
                      const ListTile(
                        leading: Icon(Icons.info_outline),
                        title: Text('Версия'),
                        subtitle: Text('1.0.0'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

