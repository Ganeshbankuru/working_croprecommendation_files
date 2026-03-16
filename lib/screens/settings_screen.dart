import 'package:flutter/material.dart';
import '../utils/app_state.dart';
import '../utils/user_storage.dart';
import '../theme/app_theme.dart';
import '../widgets/common_background.dart';
import 'login_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool notificationsEnabled = true;
  bool highContrast = false;
  final TextEditingController _apiController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _apiController.text = AppState.instance.apiEndpoint;
  }

  @override
  void dispose() {
    _apiController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: AppState.instance,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(
            title: Text(AppState.instance.getString('settings')),
            centerTitle: true,
            backgroundColor: AppState.instance.isHighContrast ? Colors.black : AppColors.farmGreenDark,
            foregroundColor: Colors.white,
          ),
          body: CommonBackground(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // ======= API ENDPOINT SECTION =======
                Text('API Configuration', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.creamDark),
                    boxShadow: [BoxShadow(color: AppColors.earthBrown.withValues(alpha: 0.08), blurRadius: 12, offset: const Offset(0, 4))],
                  ),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Icon(Icons.api_rounded, color: AppColors.farmGreen, size: 22),
                      const SizedBox(width: 8),
                      const Text('LLM API Endpoint', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                    ]),
                    const SizedBox(height: 4),
                    Text('Used by Chatbot and Crop Suggestions', style: TextStyle(color: Colors.grey[600], fontSize: 12)),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _apiController,
                      decoration: InputDecoration(
                        hintText: 'https://your-api-endpoint.com/chat',
                        hintStyle: TextStyle(color: Colors.grey[400], fontSize: 13),
                        prefixIcon: const Icon(Icons.link, size: 20),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: AppColors.farmGreen, width: 2)),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                      ),
                      keyboardType: TextInputType.url,
                      style: const TextStyle(fontSize: 13),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(width: double.infinity, child: ElevatedButton.icon(
                      onPressed: () async {
                        await AppState.instance.setApiEndpoint(_apiController.text);
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: const Row(children: [Icon(Icons.check_circle, color: Colors.white, size: 20), SizedBox(width: 8), Text('API Endpoint saved!')]),
                            backgroundColor: AppColors.farmGreen,
                            behavior: SnackBarBehavior.floating,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                        );
                      },
                      icon: const Icon(Icons.save_rounded, size: 18),
                      label: const Text('Save Endpoint'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.farmGreen,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    )),
                    if (AppState.instance.apiEndpoint.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Builder(builder: (context) {
                        final ep = AppState.instance.apiEndpoint;
                        final display = ep.length > 40 ? '${ep.substring(0, 40)}...' : ep;
                        return Row(children: [
                          const Icon(Icons.check_circle, color: Colors.green, size: 14),
                          const SizedBox(width: 4),
                          Expanded(child: Text('Active: $display', style: const TextStyle(color: Colors.green, fontSize: 11))),
                        ]);
                      }),
                    ],
                  ]),
                ),
                const SizedBox(height: 24),
                // ======= LANGUAGE SECTION =======
                Text(AppState.instance.getString('language'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Container(
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.creamDark),
                    boxShadow: [BoxShadow(color: AppColors.earthBrown.withValues(alpha: 0.08), blurRadius: 12, offset: const Offset(0, 4))]),
                  child: Column(children: [
                    _buildLanguageTile('English', 'en'),
                    const Divider(height: 1),
                    _buildLanguageTile('हिंदी', 'hi'),
                    const Divider(height: 1),
                    _buildLanguageTile('தமிழ்', 'ta'),
                    const Divider(height: 1),
                    _buildLanguageTile('తెలుగు', 'te'),
                  ]),
                ),
                const SizedBox(height: 24),
                // ======= GENERAL SECTION =======
                Text(AppState.instance.getString('general'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Container(
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.creamDark),
                    boxShadow: [BoxShadow(color: AppColors.earthBrown.withValues(alpha: 0.08), blurRadius: 12, offset: const Offset(0, 4))]),
                  child: Column(children: [
                    _buildSwitchTile(title: AppState.instance.getString('weather_alert'), icon: Icons.notifications, value: notificationsEnabled, onChanged: (val) { setState(() => notificationsEnabled = val); }),
                    const Divider(height: 1),
                    _buildSwitchTile(title: AppState.instance.getString('high_contrast'), icon: Icons.contrast, value: highContrast, onChanged: (val) { setState(() => highContrast = val); AppState.instance.setHighContrast(val); }),
                  ]),
                ),
                const SizedBox(height: 24),
                // ======= ACCOUNT SECTION =======
                const Text('Account', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Container(
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.creamDark),
                    boxShadow: [BoxShadow(color: AppColors.earthBrown.withValues(alpha: 0.08), blurRadius: 12, offset: const Offset(0, 4))]),
                  child: ListTile(
                    leading: const Icon(Icons.logout, color: Colors.red),
                    title: Text(AppState.instance.getString('login'), style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                    subtitle: const Text('Sign out of this device'),
                    onTap: () async {
                      await UserStorage.setCurrentUser(null);
                      AppState.instance.setCurrentUserName(null);
                      if (!context.mounted) return;
                      Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const LoginScreen()), (_) => false);
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildLanguageTile(String label, String code) {
    final isSelected = AppState.instance.languageCode == code;
    return ListTile(title: Text(label), trailing: isSelected ? const Icon(Icons.check, color: AppColors.farmGreen) : null,
      onTap: () { AppState.instance.setLanguage(code); });
  }

  Widget _buildSwitchTile({required String title, required IconData icon, required bool value, required ValueChanged<bool> onChanged}) {
    return SwitchListTile(value: value, onChanged: onChanged, title: Text(title, style: const TextStyle(fontWeight: FontWeight.w500)),
      secondary: Icon(icon), activeColor: AppColors.farmGreen);
  }
}
