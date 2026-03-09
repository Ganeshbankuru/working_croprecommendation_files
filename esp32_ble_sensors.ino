#include <ModbusMaster.h>
#include <OneWire.h>
#include <DallasTemperature.h>
#include <DHT.h>
#include <BLEDevice.h>
#include <BLEServer.h>
#include <BLEUtils.h>
#include <BLE2902.h>

/* ---- SOIL MOISTURE ---- */
#define SOIL_PIN 34

/* ---- NPK SENSOR (RS485) ---- */
#define DE_RE 4
ModbusMaster node;

/* ---- DS18B20 ---- */
#define ONE_WIRE_BUS 13
OneWire oneWire(ONE_WIRE_BUS);
DallasTemperature ds18b20(&oneWire);

/* ---- DHT11 ---- */
#define DHTPIN 27
#define DHTTYPE DHT11
DHT dht(DHTPIN, DHTTYPE);

/* ---- BLE CONFIG ---- */
#define SERVICE_UUID        "12345678-1234-1234-1234-123456789abc"
#define CHARACTERISTIC_UUID "abcd1234-ab12-cd34-ef56-123456789abc"
#define DEVICE_NAME         "SmartAgri_ESP32"

BLEServer* pServer = NULL;
BLECharacteristic* pCharacteristic = NULL;
bool deviceConnected = false;
bool oldDeviceConnected = false;

/* ---- RS485 CONTROL ---- */
void preTransmission() { digitalWrite(DE_RE, HIGH); }
void postTransmission() { digitalWrite(DE_RE, LOW); }

/* ---- BLE CALLBACKS ---- */
class MyServerCallbacks: public BLEServerCallbacks {
  void onConnect(BLEServer* pServer) {
    deviceConnected = true;
    Serial.println("BLE Client Connected!");
  }
  void onDisconnect(BLEServer* pServer) {
    deviceConnected = false;
    Serial.println("BLE Client Disconnected!");
  }
};

void setup() {
  Serial.begin(115200);

  /* Soil moisture ADC */
  analogReadResolution(12);
  analogSetAttenuation(ADC_11db);

  /* RS485 */
  pinMode(DE_RE, OUTPUT);
  digitalWrite(DE_RE, LOW);
  Serial2.begin(4800, SERIAL_8N1, 16, 17);
  node.begin(1, Serial2);
  node.preTransmission(preTransmission);
  node.postTransmission(postTransmission);

  /* DS18B20 */
  ds18b20.begin();

  /* DHT11 */
  dht.begin();

  /* ---- BLE SETUP ---- */
  BLEDevice::init(DEVICE_NAME);
  pServer = BLEDevice::createServer();
  pServer->setCallbacks(new MyServerCallbacks());

  BLEService *pService = pServer->createService(SERVICE_UUID);
  pCharacteristic = pService->createCharacteristic(
    CHARACTERISTIC_UUID,
    BLECharacteristic::PROPERTY_READ |
    BLECharacteristic::PROPERTY_NOTIFY
  );
  pCharacteristic->addDescriptor(new BLE2902());
  pService->start();

  BLEAdvertising *pAdvertising = BLEDevice::getAdvertising();
  pAdvertising->addServiceUUID(SERVICE_UUID);
  pAdvertising->setScanResponse(true);
  pAdvertising->setMinPreferred(0x06);
  pAdvertising->setMinPreferred(0x12);
  BLEDevice::startAdvertising();

  Serial.println("All sensors + BLE initialized");
  Serial.println("Waiting for BLE connection...");
}

void loop() {
  /* ---- SOIL MOISTURE ---- */
  int raw = analogRead(SOIL_PIN);
  int moisture = map(raw, 3500, 1200, 0, 100);
  moisture = constrain(moisture, 0, 100);

  /* ---- DS18B20 TEMP ---- */
  ds18b20.requestTemperatures();
  float soilTemp = ds18b20.getTempCByIndex(0);
  if (soilTemp == DEVICE_DISCONNECTED_C) soilTemp = 0.0;

  /* ---- DHT11 HUMIDITY ---- */
  float humidity = dht.readHumidity();
  if (isnan(humidity)) humidity = 0.0;

  /* ---- NPK SENSOR ---- */
  uint16_t N = 0, P = 0, K = 0;
  uint8_t result = node.readHoldingRegisters(0x001E, 3);
  if (result == node.ku8MBSuccess) {
    N = node.getResponseBuffer(0);
    P = node.getResponseBuffer(1);
    K = node.getResponseBuffer(2);
  }

  /* ---- SERIAL OUTPUT ---- */
  Serial.printf("Moisture:%d%% Temp:%.1fC Humidity:%.1f%% N:%d P:%d K:%d\n",
    moisture, soilTemp, humidity, N, P, K);

  /* ---- SEND VIA BLE ---- */
  if (deviceConnected) {
    // Format: "moisture,soilTemp,humidity,N,P,K"
    char data[64];
    snprintf(data, sizeof(data), "%d,%.1f,%.1f,%d,%d,%d",
      moisture, soilTemp, humidity, N, P, K);
    pCharacteristic->setValue(data);
    pCharacteristic->notify();
    Serial.printf("BLE Sent: %s\n", data);
  }

  /* Handle reconnection */
  if (!deviceConnected && oldDeviceConnected) {
    delay(500);
    pServer->startAdvertising();
    Serial.println("Restarted advertising...");
    oldDeviceConnected = deviceConnected;
  }
  if (deviceConnected && !oldDeviceConnected) {
    oldDeviceConnected = deviceConnected;
  }

  delay(2000);
}
