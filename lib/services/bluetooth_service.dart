import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:permission_handler/permission_handler.dart';
import '../utils/app_state.dart';
import 'sensor_data_logger.dart';

/// BLE Service UUIDs — must match ESP32 code
const String kServiceUUID = "12345678-1234-1234-1234-123456789abc";
const String kCharacteristicUUID = "abcd1234-ab12-cd34-ef56-123456789abc";

class BleService extends ChangeNotifier {
  static final BleService instance = BleService._();
  BleService._();

  // Connection state
  bool _isConnected = false;
  bool _isScanning = false;
  String _statusMessage = 'Disconnected';
  BluetoothDevice? _connectedDevice;
  StreamSubscription? _scanSubscription;
  StreamSubscription? _valueSubscription;
  StreamSubscription? _connectionSubscription;

  // Getters
  bool get isConnected => _isConnected;
  bool get isScanning => _isScanning;
  String get statusMessage => _statusMessage;

  /// Request Bluetooth & Location permissions (needed for Android 12+)
  Future<bool> _requestPermissions() async {
    Map<Permission, PermissionStatus> statuses = await [
      Permission.bluetoothScan,
      Permission.bluetoothConnect,
      Permission.location,
    ].request();

    return statuses.values.every(
      (status) => status.isGranted || status.isLimited,
    );
  }

  /// Main toggle: connect or disconnect
  Future<void> toggleConnection() async {
    if (_isConnected) {
      await disconnect();
    } else {
      await connect();
    }
  }

  /// Start scanning and connect to ESP32
  Future<void> connect() async {
    try {
      // Check if Bluetooth is supported
      if (await FlutterBluePlus.isSupported == false) {
        _updateStatus('Bluetooth not supported');
        return;
      }

      // Check if Bluetooth is turned on
      BluetoothAdapterState adapterState =
          await FlutterBluePlus.adapterState.first;
      if (adapterState != BluetoothAdapterState.on) {
        _updateStatus('Please turn on Bluetooth');
        try {
          await FlutterBluePlus.turnOn();
          await Future.delayed(const Duration(seconds: 2));
        } catch (e) {
          _updateStatus('Please turn on Bluetooth manually');
          return;
        }
      }

      // Request permissions
      bool permGranted = await _requestPermissions();
      if (!permGranted) {
        _updateStatus('Bluetooth permissions denied');
        return;
      }

      _isScanning = true;
      _updateStatus('Scanning for SmartAgri_ESP32...');
      notifyListeners();

      // Stop any existing scan
      await FlutterBluePlus.stopScan();

      // Start scan with fine location enabled for device name discovery
      await FlutterBluePlus.startScan(
        timeout: const Duration(seconds: 20),
        androidUsesFineLocation: true,
      );

      _scanSubscription = FlutterBluePlus.scanResults.listen((results) async {
        for (ScanResult r in results) {
          // Flexible name matching (case-insensitive, contains check)
          String pName = r.device.platformName.toLowerCase();
          String aName = r.advertisementData.advName.toLowerCase();
          String target = 'smartagri_esp32';
          if (pName == target || aName == target ||
              pName.contains('smartagri') || aName.contains('smartagri')) {
            // Found it! Stop scanning and connect
            await FlutterBluePlus.stopScan();
            _isScanning = false;
            _updateStatus('Found device! Connecting...');
            await _connectToDevice(r.device);
            return;
          }
        }
      });

      // Handle scan timeout
      Future.delayed(const Duration(seconds: 22), () {
        if (_isScanning && !_isConnected) {
          _isScanning = false;
          _updateStatus('Device not found. Turn ON ESP32, Bluetooth & Location on phone.');
          notifyListeners();
        }
      });
    } catch (e) {
      _isScanning = false;
      _updateStatus('Error: ${e.toString()}');
    }
  }

  /// Connect to a specific BLE device
  Future<void> _connectToDevice(BluetoothDevice device) async {
    try {
      await device.connect(timeout: const Duration(seconds: 10));
      _connectedDevice = device;
      _isConnected = true;
      _updateStatus('Connected to SmartAgri_ESP32');

      // Listen for disconnection
      _connectionSubscription = device.connectionState.listen((state) {
        if (state == BluetoothConnectionState.disconnected) {
          _isConnected = false;
          _connectedDevice = null;
          _updateStatus('Disconnected');
          _valueSubscription?.cancel();
          _connectionSubscription?.cancel();
          AppState.instance.setBluetoothConnected(false);
          notifyListeners();
        }
      });

      AppState.instance.setBluetoothConnected(true);

      // Discover services and subscribe to notifications
      await _discoverAndSubscribe(device);
    } catch (e) {
      _isConnected = false;
      _updateStatus('Connection failed: ${e.toString()}');
    }
  }

  /// Discover BLE services and subscribe to sensor data characteristic
  Future<void> _discoverAndSubscribe(BluetoothDevice device) async {
    try {
      List<BluetoothService> services = await device.discoverServices();

      for (BluetoothService service in services) {
        if (service.uuid.toString().toLowerCase() ==
            kServiceUUID.toLowerCase()) {
          for (BluetoothCharacteristic characteristic
              in service.characteristics) {
            if (characteristic.uuid.toString().toLowerCase() ==
                kCharacteristicUUID.toLowerCase()) {
              // Enable notifications
              await characteristic.setNotifyValue(true);

              // Listen for incoming data
              _valueSubscription =
                  characteristic.onValueReceived.listen((value) {
                String data = utf8.decode(value);
                _parseSensorData(data);
              });

              _updateStatus('Receiving live data ✓');
              return;
            }
          }
        }
      }

      _updateStatus('Sensor service not found on device');
    } catch (e) {
      _updateStatus('Service discovery failed');
    }
  }

  /// Parse CSV sensor data from ESP32: "moisture,soilTemp,humidity,N,P,K"
  void _parseSensorData(String data) {
    try {
      // Data format: "moisture,soilTemp,humidity,N,P,K"
      // Example: "45,27.5,65.0,80,60,55"
      List<String> parts = data.trim().split(',');
      if (parts.length >= 6) {
        int moisture = int.tryParse(parts[0].trim()) ?? 0;
        double soilTemp = double.tryParse(parts[1].trim()) ?? 0.0;
        double humidity = double.tryParse(parts[2].trim()) ?? 0.0;
        int nitrogen = int.tryParse(parts[3].trim()) ?? 0;
        int phosphorus = int.tryParse(parts[4].trim()) ?? 0;
        int potassium = int.tryParse(parts[5].trim()) ?? 0;

        // Update AppState with live values
        AppState.instance.updateSensorData(
          moisture: moisture,
          soilTemp: soilTemp,
          humidity: humidity,
          nitrogen: nitrogen,
          phosphorus: phosphorus,
          potassium: potassium,
        );

        // Log reading for analysis
        SensorDataLogger.instance.logReading(
          moisture: moisture,
          soilTemp: soilTemp,
          humidity: humidity,
          nitrogen: nitrogen,
          phosphorus: phosphorus,
          potassium: potassium,
        );
      }
    } catch (e) {
      debugPrint('Parse error: $e for data: $data');
    }
  }

  /// Disconnect from device
  Future<void> disconnect() async {
    try {
      _scanSubscription?.cancel();
      _valueSubscription?.cancel();
      _connectionSubscription?.cancel();
      await FlutterBluePlus.stopScan();

      if (_connectedDevice != null) {
        await _connectedDevice!.disconnect();
      }

      _connectedDevice = null;
      _isConnected = false;
      _isScanning = false;
      AppState.instance.setBluetoothConnected(false);
      _updateStatus('Disconnected');
    } catch (e) {
      _updateStatus('Disconnect error: ${e.toString()}');
    }
  }

  void _updateStatus(String msg) {
    _statusMessage = msg;
    notifyListeners();
  }
}
