import 'dart:convert';
import 'package:flutter/material.dart';
import '../utils/app_state.dart';
import '../theme/app_theme.dart';
import '../services/llm_service.dart';
import '../services/sensor_data_logger.dart';

class CropsScreen extends StatefulWidget {
  const CropsScreen({super.key});
  @override
  State<CropsScreen> createState() => _CropsScreenState();
}

class _CropsScreenState extends State<CropsScreen> {
  List<Map<String, dynamic>> _crops = [];
  bool _isLoading = false;
  String? _errorMessage;

  Future<void> _getSuggestions() async {
    if (AppState.instance.apiEndpoint.isEmpty) {
      setState(() { _errorMessage = 'Please configure API endpoint in Settings first.'; });
      return;
    }
    setState(() { _isLoading = true; _errorMessage = null; _crops = []; });

    final prompt = SensorDataLogger.instance.generateCropPrompt();
    final response = await LlmService.instance.getCropSuggestions(prompt);

    // Try to parse JSON array from response
    try {
      // Find JSON array in response (it might have surrounding text)
      String jsonStr = response;
      final startIdx = response.indexOf('[');
      final endIdx = response.lastIndexOf(']');
      if (startIdx != -1 && endIdx != -1 && endIdx > startIdx) {
        jsonStr = response.substring(startIdx, endIdx + 1);
      }
      final List<dynamic> parsed = jsonDecode(jsonStr);
      setState(() {
        _crops = parsed.map((e) => Map<String, dynamic>.from(e)).toList();
        _isLoading = false;
      });
    } catch (e) {
      // If parsing fails, show the raw response as error or info
      setState(() {
        _errorMessage = response;
        _isLoading = false;
      });
    }
  }

  Color _scoreColor(String score) {
    switch (score.toLowerCase()) {
      case 'high': return Colors.green;
      case 'medium': return AppColors.wheatGold;
      case 'low': return Colors.orange;
      default: return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: AppState.instance,
      builder: (context, _) {
        final hc = AppState.instance.isHighContrast;
        final logger = SensorDataLogger.instance;
        final avg = logger.getAveragedValues();
        final count = avg['readingCount'] as int;

        return ListView(padding: const EdgeInsets.all(16), children: [
          // Sensor data summary card
          Container(padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: hc ? Colors.green.withValues(alpha: 0.15) : AppColors.skyLight,
              borderRadius: BorderRadius.circular(20),
              border: Border(left: BorderSide(color: hc ? Colors.greenAccent : AppColors.farmGreen, width: 4))),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('AI Crop Analysis', style: TextStyle(color: hc ? Colors.greenAccent : AppColors.farmGreenDark, fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 6),
              Text(count > 0
                ? 'Based on $count sensor readings collected from your IoT device.'
                : 'Connect IoT device to collect sensor data for better suggestions.',
                style: TextStyle(color: hc ? Colors.white : AppColors.soil, fontSize: 13)),
              if (count > 0) ...[
                const SizedBox(height: 10),
                Wrap(spacing: 8, runSpacing: 6, children: [
                  _miniChip('Moisture: ${avg['moisture']}%', Icons.water_drop, hc),
                  _miniChip('Temp: ${avg['soilTemp']}\u00B0C', Icons.thermostat, hc),
                  _miniChip('N:${avg['nitrogen']} P:${avg['phosphorus']} K:${avg['potassium']}', Icons.science, hc),
                ]),
              ],
            ])),
          const SizedBox(height: 20),

          // ======= GET SUGGESTIONS BUTTON =======
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: LinearGradient(colors: [AppColors.farmGreen, AppColors.farmGreenDark]),
              boxShadow: [BoxShadow(color: AppColors.farmGreen.withValues(alpha: 0.4), blurRadius: 12, offset: const Offset(0, 4))],
            ),
            child: Material(color: Colors.transparent, child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: _isLoading ? null : _getSuggestions,
              child: Padding(padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  if (_isLoading)
                    const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                  else
                    const Icon(Icons.auto_awesome, color: Colors.white, size: 22),
                  const SizedBox(width: 12),
                  Text(_isLoading ? 'Analyzing Soil Data...' : 'Get Crop Suggestions',
                    style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 0.5)),
                ])),
            )),
          ),
          const SizedBox(height: 20),

          // Error message
          if (_errorMessage != null)
            Container(padding: const EdgeInsets.all(14), margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(color: Colors.red.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.red.withValues(alpha: 0.3))),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Icon(Icons.error_outline, color: Colors.red, size: 20),
                const SizedBox(width: 8),
                Expanded(child: Text(_errorMessage!, style: const TextStyle(color: Colors.red, fontSize: 13))),
              ])),

          // Crop suggestion cards
          ..._crops.asMap().entries.map((entry) {
            final i = entry.key;
            final crop = entry.value;
            final name = crop['name'] ?? 'Unknown';
            final score = crop['score'] ?? 'Medium';
            final reason = crop['reason'] ?? '';
            return _buildCropCard(i + 1, name, score, reason, hc);
          }),

          // Empty state
          if (_crops.isEmpty && !_isLoading && _errorMessage == null)
            Container(padding: const EdgeInsets.all(40), alignment: Alignment.center,
              child: Column(children: [
                Icon(Icons.eco_rounded, size: 64, color: Colors.grey[300]),
                const SizedBox(height: 12),
                Text('Tap the button above to get AI-powered crop suggestions based on your soil data.',
                  textAlign: TextAlign.center, style: TextStyle(color: Colors.grey[500], fontSize: 14)),
              ])),
        ]);
      });
  }

  Widget _miniChip(String label, IconData icon, bool hc) {
    return Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: hc ? Colors.grey[800] : Colors.white, borderRadius: BorderRadius.circular(8),
        border: Border.all(color: hc ? Colors.grey[600]! : AppColors.creamDark)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 12, color: hc ? Colors.greenAccent : AppColors.farmGreen),
        const SizedBox(width: 4),
        Text(label, style: TextStyle(fontSize: 11, color: hc ? Colors.white70 : AppColors.soil)),
      ]));
  }

  Widget _buildCropCard(int rank, String name, String score, String reason, bool hc) {
    final sColor = _scoreColor(score);
    return Container(margin: const EdgeInsets.only(bottom: 14), padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: hc ? Colors.black : Colors.white, borderRadius: BorderRadius.circular(16),
        border: Border(left: BorderSide(color: sColor, width: 5)),
        boxShadow: hc ? [] : [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 10, offset: const Offset(0, 3))]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Row(children: [
            Container(width: 28, height: 28,
              decoration: BoxDecoration(color: sColor.withValues(alpha: 0.15), shape: BoxShape.circle),
              child: Center(child: Text('#$rank', style: TextStyle(color: sColor, fontWeight: FontWeight.bold, fontSize: 12)))),
            const SizedBox(width: 10),
            Text(name, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: hc ? Colors.white : Colors.black87)),
          ]),
          Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(color: sColor.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
            child: Text(score, style: TextStyle(color: sColor, fontWeight: FontWeight.bold, fontSize: 12))),
        ]),
        const SizedBox(height: 10),
        Text(reason, style: TextStyle(color: hc ? Colors.white70 : Colors.grey[700], height: 1.4, fontSize: 13)),
      ]));
  }
}
