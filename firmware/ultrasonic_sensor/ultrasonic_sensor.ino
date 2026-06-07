#include <esp_now.h>
#include <WiFi.h>

// --- CHANGE THIS FOR EACH C3 NODE ---
// 1 = Bed1, 2 = Desk, 3 = Bed2
#define MY_NODE_ID 1 
// ------------------------------------

#define TRIG_PIN D5 
#define ECHO_PIN D6

// Replace with your Central Hub's actual MAC address
uint8_t broadcastAddress[] = {0x00, 0x4B, 0x12, 0xBD, 0x6D, 0xF8}; 

// PACKED STRUCT
typedef struct __attribute__((packed)) struct_message {
  int id;          
  float distance;  
  bool isActive;   
} struct_message;

struct_message myData;
esp_now_peer_info_t peerInfo;

// --- EDGE COMPUTING VARIABLES ---
const int numReadings = 10;
float readings[numReadings];
int readIndex = 0;
float total = 0;
float averageDistance = 0;

bool isOccupied = false;
bool lastOccupiedState = false;

// --- DIFFERENTIAL SENSING VARIABLES ---
float emptyBaseline = 0.0; 

// The object must be 15cm closer than the empty baseline to count as Occupied
const float TRIGGER_DELTA = 15.0; 

// TIME DEBOUNCING VARIABLES
unsigned long stateChangeStartTime = 0;
const unsigned long DEBOUNCE_TIME_MS = 3000; 
bool pendingOccupiedState = false;
bool isTiming = false;

// Callback for packet delivery status
void OnDataSent(const uint8_t *mac_addr, esp_now_send_status_t status) {
  // Only print on failure to keep the serial monitor clean
  if (status != ESP_NOW_SEND_SUCCESS) {
    Serial.println("State Change Packet: Delivery Fail");
  }
}

// Helper to trigger the sensor and calculate distance
float readSonar() {
  digitalWrite(TRIG_PIN, LOW);
  delayMicroseconds(2);
  digitalWrite(TRIG_PIN, HIGH);
  delayMicroseconds(10);
  digitalWrite(TRIG_PIN, LOW);
  
  long duration = pulseIn(ECHO_PIN, HIGH, 30000); // 30ms timeout
  if (duration == 0) return 0.0;
  return (duration * 0.0343) / 2.0;
}

// Helper to calibrate the empty room distance on startup
void calibrateBaseline() {
  Serial.println("Calibrating empty baseline... PLEASE STAND CLEAR OF SENSOR.");
  float calibrationTotal = 0;
  int validReadings = 0;

  for (int i = 0; i < 20; i++) {
    float dist = readSonar();
    if (dist > 0.0) {
      calibrationTotal += dist;
      validReadings++;
    }
    delay(100);
  }

  if (validReadings > 0) {
    emptyBaseline = calibrationTotal / validReadings;
    Serial.print("Calibration Complete. Empty Baseline set to: ");
    Serial.print(emptyBaseline);
    Serial.println(" cm");
  } else {
    Serial.println("Calibration Failed! Defaulting to 150.0 cm");
    emptyBaseline = 150.0;
  }
}

void setup() {
  Serial.begin(115200);
  pinMode(TRIG_PIN, OUTPUT);
  pinMode(ECHO_PIN, INPUT);

  WiFi.mode(WIFI_STA);

  if (esp_now_init() != ESP_OK) {
    Serial.println("Error initializing ESP-NOW");
    return;
  }

  esp_now_register_send_cb((esp_now_send_cb_t)OnDataSent);

  memcpy(peerInfo.peer_addr, broadcastAddress, 6);
  peerInfo.channel = 0;  
  peerInfo.encrypt = false;
  if (esp_now_add_peer(&peerInfo) != ESP_OK){
    Serial.println("Failed to add peer");
    return;
  }

  for (int i = 0; i < numReadings; i++) {
    readings[i] = 0;
  }
  
  Serial.print("C3 Smart Node ");
  Serial.print(MY_NODE_ID);
  Serial.println(" initialized.");
  
  calibrateBaseline();
}

void loop() {
  // 1. Take a reading & Calculate Moving Average
  float currentDist = readSonar();
  
  total = total - readings[readIndex];
  readings[readIndex] = currentDist;
  total = total + readings[readIndex];
  readIndex = (readIndex + 1) % numReadings;
  averageDistance = total / numReadings;

  // 2. Evaluate Physical State using a SINGLE Differential Threshold
  bool newState = isOccupied; 

  if (averageDistance > 0.0) {
    float differenceFromBaseline = emptyBaseline - averageDistance;

    // If the object is more than 15cm thicker than the baseline, it's occupied.
    if (differenceFromBaseline > TRIGGER_DELTA) {
      newState = true;  
    } else {
      newState = false; 
    }
  }

  // 3. Apply Time Debouncing (Absorbs noise instead of hysteresis)
  if (newState != isOccupied) {
    if (!isTiming) {
      stateChangeStartTime = millis();
      pendingOccupiedState = newState;
      isTiming = true;
    } else if (newState == pendingOccupiedState) {
      if (millis() - stateChangeStartTime >= DEBOUNCE_TIME_MS) {
        isOccupied = pendingOccupiedState; 
        isTiming = false;                  
      }
    } else {
      isTiming = false; 
    }
  } else {
    isTiming = false;
  }

  // 4. EVENT TRIGGER: Transmit only on a committed state change
  if (isOccupied != lastOccupiedState) {
    myData.id = MY_NODE_ID;
    myData.distance = averageDistance; 
    myData.isActive = isOccupied; 

    esp_now_send(broadcastAddress, (uint8_t *) &myData, sizeof(myData));
    
    Serial.print("Confirmed State Transition: ");
    Serial.println(isOccupied ? "OCCUPIED" : "EMPTY");
    
    lastOccupiedState = isOccupied;
  }

  delay(50); 
}