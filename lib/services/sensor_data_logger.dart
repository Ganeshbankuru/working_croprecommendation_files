import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

/// Logs sensor readings to a local JSON file and computes averaged values
/// for generating LLM prompts.
class SensorDataLogger {
  static final SensorDataLogger instance = SensorDataLogger._();
  SensorDataLogger._();

  List<Map<String, dynamic>> _readings = [];
  static const int maxReadings = 500; // Keep last 500 readings

  /// Log a single sensor reading with timestamp
  void logReading({
    required int moisture,
    required double soilTemp,
    required double humidity,
    required int nitrogen,
    required int phosphorus,
    required int potassium,
  }) {
    final entry = {
      'timestamp': DateTime.now().toIso8601String(),
      'moisture': moisture,
      'soilTemp': soilTemp,
      'humidity': humidity,
      'nitrogen': nitrogen,
      'phosphorus': phosphorus,
      'potassium': potassium,
    };
    _readings.add(entry);

    // Keep only last N readings in memory
    if (_readings.length > maxReadings) {
      _readings = _readings.sublist(_readings.length - maxReadings);
    }

    // Save to file periodically (every 10 readings)
    if (_readings.length % 10 == 0) {
      _saveToFile();
    }
  }

  /// Get the number of logged readings
  int get readingCount => _readings.length;

  /// Helper to find the most frequent (mode) element in a list
  T _getMode<T>(Iterable<T> values) {
    if (values.isEmpty) return null as T;
    final frequency = <T, int>{};
    for (var v in values) {
      frequency[v] = (frequency[v] ?? 0) + 1;
    }
    var mode = values.first;
    var maxFreq = 0;
    frequency.forEach((key, count) {
      if (count > maxFreq) {
        maxFreq = count;
        mode = key;
      }
    });
    return mode;
  }

  /// Compute normalized/generalized values from all logged readings using the Mode (most repeating value)
  Map<String, dynamic> getNormalizedValues() {
    if (_readings.isEmpty) {
      return {
        'moisture': 0,
        'soilTemp': 0.0,
        'humidity': 0.0,
        'nitrogen': 0,
        'phosphorus': 0,
        'potassium': 0,
        'readingCount': 0,
      };
    }

    final moistureList = _readings.map((r) => r['moisture'] as int).toList();
    final tempList = _readings.map((r) => r['soilTemp'] as double).toList();
    final humidityList = _readings.map((r) => r['humidity'] as double).toList();
    final nList = _readings.map((r) => r['nitrogen'] as int).toList();
    final pList = _readings.map((r) => r['phosphorus'] as int).toList();
    final kList = _readings.map((r) => r['potassium'] as int).toList();

    return {
      'moisture': _getMode(moistureList),
      'soilTemp': _getMode(tempList),
      'humidity': _getMode(humidityList),
      'nitrogen': _getMode(nList),
      'phosphorus': _getMode(pList),
      'potassium': _getMode(kList),
      'readingCount': _readings.length,
    };
  }

  /// Generate a standard prompt for crop suggestion based on normalized sensor data
  String generateCropPrompt() {
    final norm = getNormalizedValues();
    final count = norm['readingCount'] as int;

    String dataSource;
    if (count > 0) {
      dataSource = 'normalized from $count sensor readings collected at different locations';
    } else {
      dataSource = 'current sensor values (no historical data available)';
    }

    int moisture = norm['moisture'] as int;
    double soilTemp = norm['soilTemp'] as double;
    double humidity = norm['humidity'] as double;
    int nitrogen = norm['nitrogen'] as int;
    int phosphorus = norm['phosphorus'] as int;
    int potassium = norm['potassium'] as int;

    if (count == 0) {
      return '''Based on the following soil sensor data, suggest the top 5 most suitable crops to grow. For each crop, provide: the crop name, a suitability score (High/Medium/Low), and a brief reason why it suits these conditions.

Soil Conditions:
- Soil Moisture: Data not available
- Soil Temperature: Data not available  
- Air Humidity: Data not available
- Nitrogen (N): Data not available
- Phosphorus (P): Data not available
- Potassium (K): Data not available

Please respond in this exact JSON format:
[{"name":"CropName","score":"High","reason":"Brief reason"}]

Return ONLY the JSON array, no other text.''';
    }

    // Using the exact format from the normalized prompt generation module
    // The maximums are theoretical environmental bounds
    return '''Soil has N=$nitrogen (max 40), P=$phosphorus (max 30), K=$potassium (max 30), humidity=$humidity% (max 20), temperature=$soilTemp (max 45), moisture=$moisture% (max 100), Recommend the best crop and explain briefly.
    
Also suggest the top 5 most suitable crops to grow based on this data. For each crop, provide the crop name, a suitability score (High/Medium/Low), and a brief reason why it suits these conditions.
Please respond in this exact JSON format:
[{"name":"CropName","score":"High","reason":"Brief reason"},{"name":"CropName2","score":"Medium","reason":"Brief reason"}]

Return ONLY the JSON array, no other text.''';
  }

  /// Save readings to a local file
  Future<void> _saveToFile() async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/sensor_log.json');
      await file.writeAsString(jsonEncode(_readings));
    } catch (e) {
      debugPrint('SensorDataLogger save error: $e');
    }
  }

  /// Load readings from local file on app start
  Future<void> loadFromFile() async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/sensor_log.json');
      if (await file.exists()) {
        final content = await file.readAsString();
        final List<dynamic> data = jsonDecode(content);
        _readings = data.map((e) => Map<String, dynamic>.from(e)).toList();
        debugPrint('Loaded ${_readings.length} sensor readings from file');
      }
    } catch (e) {
      debugPrint('SensorDataLogger load error: $e');
    }
  }
}
