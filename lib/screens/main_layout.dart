import 'package:flutter/material.dart';
import '../widgets/common_background.dart';
import '../theme/app_theme.dart';
import 'home_screen.dart';
import 'sensors_screen.dart';
import 'chatbot_screen.dart';
import 'crops_screen.dart';
import 'settings_screen.dart';
import '../utils/app_state.dart';
import '../utils/user_storage.dart';
import '../services/bluetooth_service.dart';

class MainLayout extends StatefulWidget {
  const MainLayout({super.key});

  @override
  State<MainLayout> createState() => _MainLayoutState();
}

class _MainLayoutState extends State<MainLayout> {
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _loadCurrentUserName();
    // Listen to BLE changes to update UI
    BleService.instance.addListener(_onBleChanged);
  }

  @override
  void dispose() {
    BleService.instance.removeListener(_onBleChanged);
    super.dispose();
  }

  void _onBleChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _loadCurrentUserName() async {
    if (AppState.instance.currentUserName != null) return;
    final name = await UserStorage.getCurrentUserName();
    if (mounted && name != null) {
      AppState.instance.setCurrentUserName(name);
    }
  }

  final List<Widget> _screens = const [
    HomeScreen(),
    SensorsScreen(),
    ChatbotScreen(),
    CropsScreen(),
  ];

  String _getWelcomeTitle() {
    final name = AppState.instance.currentUserName;
    if (name != null && name.isNotEmpty) {
      return 'Hello, $name!';
    }
    return AppState.instance.getString('welcome');
  }

  List<String> get _titles => [
        _getWelcomeTitle(),
        AppState.instance.getString('sensors'),
        AppState.instance.getString('chatbot'),
        AppState.instance.getString('crops'),
      ];

  void _onBluetoothToggle() async {
    await BleService.instance.toggleConnection();
  }

  void _showBluetoothStatus(BuildContext context) {
    final ble = BleService.instance;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              ble.isConnected ? Icons.bluetooth_connected : Icons.bluetooth_disabled,
              color: Colors.white,
              size: 20,
            ),
            const SizedBox(width: 8),
            Expanded(child: Text(ble.statusMessage)),
          ],
        ),
        backgroundColor: ble.isConnected
            ? AppColors.farmGreen
            : Colors.redAccent,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: AppState.instance,
      builder: (context, _) {
        final ble = BleService.instance;
        final isHC = AppState.instance.isHighContrast;

        return Scaffold(
          appBar: AppBar(
            title: Text(_titles[_currentIndex]),
            backgroundColor: isHC ? Colors.black : AppColors.farmGreenDark,
            foregroundColor: Colors.white,
            leading: Padding(
              padding: const EdgeInsets.only(left: 8),
              child: GestureDetector(
                onTap: () {
                  _onBluetoothToggle();
                  _showBluetoothStatus(context);
                },
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: ble.isConnected
                            ? Colors.green.withValues(alpha: 0.3)
                            : ble.isScanning
                                ? Colors.orange.withValues(alpha: 0.3)
                                : Colors.transparent,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        ble.isConnected
                            ? Icons.bluetooth_connected
                            : ble.isScanning
                                ? Icons.bluetooth_searching
                                : Icons.bluetooth,
                        color: ble.isConnected
                            ? Colors.greenAccent
                            : ble.isScanning
                                ? Colors.orangeAccent
                                : Colors.white70,
                        size: 22,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              // Show connection indicator chip
              if (ble.isConnected)
                Container(
                  margin: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.green.withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.greenAccent.withValues(alpha: 0.5)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                          color: Colors.greenAccent,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Text(
                        'LIVE',
                        style: TextStyle(
                          color: Colors.greenAccent,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              IconButton(
                icon: const Icon(Icons.settings),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const SettingsScreen(),
                    ),
                  );
                },
              ),
            ],
          ),
          body: CommonBackground(
            child: _screens[_currentIndex],
          ),
          bottomNavigationBar: Container(
            decoration: BoxDecoration(
              color: isHC ? Colors.black : Colors.white,
              boxShadow: [
                BoxShadow(
                  color: AppColors.earthBrown.withValues(alpha: 0.15),
                  blurRadius: 12,
                  offset: const Offset(0, -4),
                ),
              ],
            ),
            child: BottomNavigationBar(
              currentIndex: _currentIndex,
              type: BottomNavigationBarType.fixed,
              selectedItemColor: isHC
                  ? const Color(0xFF00FF00)
                  : AppColors.farmGreen,
              unselectedItemColor: AppColors.earthBrownLight,
              backgroundColor: Colors.transparent,
              elevation: 0,
              onTap: (index) {
                setState(() {
                  _currentIndex = index;
                });
              },
              items: [
                BottomNavigationBarItem(
                  icon: const Icon(Icons.home_rounded),
                  label: AppState.instance.getString('home'),
                ),
                BottomNavigationBarItem(
                  icon: const Icon(Icons.sensors_rounded),
                  label: AppState.instance.getString('sensors'),
                ),
                BottomNavigationBarItem(
                  icon: const Icon(Icons.chat_rounded),
                  label: AppState.instance.getString('chatbot'),
                ),
                BottomNavigationBarItem(
                  icon: const Icon(Icons.eco_rounded),
                  label: AppState.instance.getString('crops'),
                ),
              ],
            ),
          ),
          floatingActionButton: FloatingActionButton(
            onPressed: () => _showAccessibilityOptions(context),
            backgroundColor: isHC
                ? Colors.grey[800]
                : AppColors.farmGreenDark,
            child: const Icon(Icons.accessibility_new_rounded,
                color: Colors.white),
          ),
        );
      },
    );
  }

  void _showAccessibilityOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return AnimatedBuilder(
          animation: AppState.instance,
          builder: (context, _) {
            return Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppState.instance.isHighContrast
                    ? Colors.black
                    : Colors.white,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(24)),
                border: Border.all(color: AppColors.creamDark),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppState.instance.getString('accessibility_options'),
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppState.instance.isHighContrast
                          ? const Color(0xFF00FF00)
                          : AppColors.farmGreen,
                    ),
                  ),
                  const SizedBox(height: 20),
                  ListTile(
                    leading: Icon(Icons.text_fields_rounded,
                        color: AppColors.earthBrownLight),
                    title: Text(
                        AppState.instance.getString('large_text')),
                    trailing: Switch(
                      value: AppState.instance.isLargeText,
                      onChanged: (val) =>
                          AppState.instance.setLargeText(val),
                      activeColor: AppColors.farmGreen,
                    ),
                  ),
                  ListTile(
                    leading: Icon(Icons.contrast_rounded,
                        color: AppColors.earthBrownLight),
                    title: Text(
                        AppState.instance.getString('high_contrast')),
                    trailing: Switch(
                      value: AppState.instance.isHighContrast,
                      onChanged: (val) =>
                          AppState.instance.setHighContrast(val),
                      activeColor: AppColors.farmGreen,
                    ),
                  ),
                  ListTile(
                    leading: Icon(Icons.record_voice_over_rounded,
                        color: AppColors.earthBrownLight),
                    title: Text(
                        AppState.instance.getString('screen_reader')),
                    trailing: Switch(
                      value: false,
                      onChanged: (_) {},
                      activeColor: AppColors.farmGreen,
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
