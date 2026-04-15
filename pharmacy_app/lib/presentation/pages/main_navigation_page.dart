import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'home_page.dart';
import 'favorites_page.dart';
import 'enhanced_medicine_scanner.dart';
import 'family_cabinet_screen.dart';
import 'settings_page.dart';
import '../providers/medicine_provider.dart';
import '../../core/theme/hims_theme.dart';

/// Главная страница с навигацией
class MainNavigationPage extends StatefulWidget {
  const MainNavigationPage({super.key});

  @override
  State<MainNavigationPage> createState() => MainNavigationPageState();
}

class MainNavigationPageState extends State<MainNavigationPage> {
  int _currentIndex = 0;

  void switchToTab(int index) {
    if (index >= 0 && index < _pages.length) {
      setState(() {
        _currentIndex = index;
      });
    }
  }

  final List<Widget> _pages = [
    const HomePage(),
    const FavoritesPage(),
    const _MedicineScannerWrapper(),
    const FamilyCabinetScreen(),
    const SettingsPage(),
  ];
  
  @override
  void initState() {
    super.initState();
    print('!!! MAIN_NAVIGATION: Current tab index: $_currentIndex');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _pages,
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(
              color: HimsTheme.grayLight,
              width: 1,
            ),
          ),
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (index) {
            setState(() {
              _currentIndex = index;
            });
          },
          type: BottomNavigationBarType.fixed,
          selectedItemColor: HimsTheme.primaryBlue,
          unselectedItemColor: HimsTheme.grayMedium,
          backgroundColor: HimsTheme.white,
          elevation: 8,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home),
              label: 'Главная',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.favorite_border),
              activeIcon: Icon(Icons.favorite),
              label: 'Избранное',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.camera_alt_outlined),
              activeIcon: Icon(Icons.camera_alt),
              label: 'Распознать',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.notifications_outlined),
              activeIcon: Icon(Icons.notifications),
              label: 'Напоминания',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.settings_outlined),
              activeIcon: Icon(Icons.settings),
              label: 'Настройки',
            ),
          ],
        ),
      ),
    );
  }
}

/// Wrapper для MedicineScannerScreen с автоматическим поиском
class _MedicineScannerWrapper extends StatelessWidget {
  const _MedicineScannerWrapper();

  @override
  Widget build(BuildContext context) {
    return MedicineScannerScreen(
      onTextRecognized: (text) {
        // Ищем лекарства по распознанному тексту
        context.read<MedicineProvider>().searchMedicines(text);
        // Переключаемся на главную страницу для показа результатов
        final mainNavigationState = context.findAncestorStateOfType<MainNavigationPageState>();
        mainNavigationState?.setState(() {
          mainNavigationState._currentIndex = 0; // HomePage с результатами поиска
        });
      },
    );
  }
}
