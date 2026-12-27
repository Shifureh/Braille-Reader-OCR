#include <SCServo.h>
#include <BLEDevice.h>
#include <BLEServer.h>
#include <BLEUtils.h>

#define DEVICE_NAME "BrailleReader"
#define SERVICE_UUID "93716FFD-0DD7-438E-B596-A8298F18D997"
#define CHAR_UUID "01069FFE-EAA7-498D-B8F2-EC743793D64B"

// UART pins
#define RX_PIN 16
#define TX_PIN 17

const int NUM_CELLS = 4;
const int NUM_SERVOS = NUM_CELLS * 2;

SMS_STS busServo;
String receivedText = "";

bool deviceConnected = false;
bool newText = false;

SemaphoreHandle_t textMutex;

uint8_t motor[NUM_CELLS][2] = {0};



uint8_t servoID[NUM_SERVOS] = {
  1, 2,
  3, 4,
  5, 6,
  7, 8
};

// Odd-numbered servos
const int anglesA[8] = {
  0, 512, 1024, 1536,
  2048, 2560, 3072, 3584
};

// Even-numbered servos
const int anglesB[8] = {
  0, 2048, 3072, 1024,
  3584, 1536, 2560, 512
};

int offset[NUM_SERVOS] = {0};

s16 Position[NUM_SERVOS];
u16 Speed[NUM_SERVOS];
uint8_t ACC[NUM_SERVOS];

const uint8_t BRAILLE[26][2] = {
  {4, 0}, {6, 0}, {4, 4}, {4, 6}, // A B C D
  {4, 2}, {6, 4}, {6, 6}, {6, 2}, // E F G H
  {2, 4}, {2, 6}, {5, 0}, {7, 0}, // I J K L
  {5, 4}, {5, 6}, {5, 2}, {7, 4}, // M N O P
  {7, 6}, {7, 2}, {3, 4}, {3, 6}, // Q R S T
  {5, 1}, {7, 1}, {2, 7}, {5, 5}, // U V W X
  {5, 7}, {5, 3}                  // Y Z
};

int normalizePosition(int position) {
  return ((position % 4096) + 4096) % 4096;
}

void moveServo() {
  for (int i = 0; i < NUM_CELLS; i++) {
      Position[i * 2] = normalizePosition(
          anglesA[motor[i][0]] + offset[i * 2]
      );

      Position[i * 2 + 1] = normalizePosition(
          anglesB[motor[i][1]] + offset[i * 2 + 1]
      );
  }

  busServo.SyncWritePosEx(
      servoID,
      NUM_SERVOS,
      Position,
      Speed,
      ACC
  );
}


class ServerCallback : public BLEServerCallbacks {
  void onConnect(BLEServer* pServer) {
      deviceConnected = true;
      Serial.println("Device connected");
  }
  void onDisconnect(BLEServer* pServer) {
      deviceConnected = false;
      Serial.println("Device disconnected");
      BLEDevice::startAdvertising();
  }
};

class WriteCallback : public BLECharacteristicCallbacks {
  void onWrite(BLECharacteristic* pCharacteristic) {
      xSemaphoreTake(textMutex, portMAX_DELAY);
      receivedText = pCharacteristic->getValue().c_str();
      receivedText.toLowerCase();
      Serial.print("Received: ");
      Serial.println(receivedText);
      newText = true;
      xSemaphoreGive(textMutex);
  }
};

void setup() {
  Serial.begin(115200);
  textMutex = xSemaphoreCreateMutex();
  Serial2.begin(
      1000000,
      SERIAL_8N1,
      RX_PIN,
      TX_PIN
  );

  busServo.pSerial = &Serial2;

  for (int i = 0; i < NUM_SERVOS; i++) {
      Speed[i] = 500;
      ACC[i] = 50;
  }

  delay(1000);

  for (int i = 0; i < NUM_SERVOS; i++) {
      Serial.print("Servo ");
      Serial.print(servoID[i]);
      if (busServo.Ping(servoID[i]) != -1) {
          Serial.println(" connected");
      } else {
          Serial.println(" not detected");
      }
  }

  BLEDevice::init(DEVICE_NAME);

  BLEServer* pServer =
      BLEDevice::createServer();

  pServer->setCallbacks(new ServerCallback());

  BLEService* pService =
      pServer->createService(SERVICE_UUID);

  BLECharacteristic* pCharacteristic =
      pService->createCharacteristic(
          CHAR_UUID,
          BLECharacteristic::PROPERTY_WRITE |
          BLECharacteristic::PROPERTY_WRITE_NR
      );

  pCharacteristic->setCallbacks(
      new WriteCallback()
  );

  pService->start();

  BLEAdvertising* pAdvertising =
      BLEDevice::getAdvertising();

  pAdvertising->addServiceUUID(SERVICE_UUID);
  pAdvertising->setScanResponse(true);

  BLEDevice::startAdvertising();
  Serial.println("BrailleReader ready");
}

void loop() {
  String text;
  xSemaphoreTake(textMutex, portMAX_DELAY);
  bool update = newText;
  if (update) {
      text = receivedText;
      newText = false;
  }
  xSemaphoreGive(textMutex);
  if (!update) {
      delay(20);
      return;
  }

  for (int i = 0; i < NUM_CELLS; i++) {
      if (i < text.length() &&
          text[i] >= 'a' &&
          text[i] <= 'z') {
          motor[i][0] =
              BRAILLE[text[i] - 'a'][0];
          motor[i][1] =
              BRAILLE[text[i] - 'a'][1];
      } else {
          motor[i][0] = 7;
          motor[i][1] = 7;
      }
  }
  moveServo();
  delay(20);
}
