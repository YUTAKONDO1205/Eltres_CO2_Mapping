#include <Arduino.h>
#include <EltresAddonBoard.h>

#include "app_config.h"
#include "payload_codec.h"
#include "sensor_mhz19_pwm.h"

enum ProgramStatus {
  PROGRAM_STS_INIT = 0,
  PROGRAM_STS_RUNNING = 1,
  PROGRAM_STS_STOPPED = 3,
};

ProgramStatus programStatus = PROGRAM_STS_INIT;
volatile bool gnssReceiveTimeout = false;
volatile bool eventSendReady = false;
volatile bool hasValidGpsFix = false;
volatile uint32_t lastGpsFixMs = 0;
bool preferGpsPayload = true;
bool hasValidCo2 = false;
bool co2WarmupStartedLogged = false;
bool co2WarmupCompletedLogged = false;
uint32_t lastBlinkChangeMs = 0;
uint32_t lastCo2SampleAttemptMs = 0;
uint32_t lastCo2SuccessMs = 0;

uint8_t payload[PayloadCodec::PAYLOAD_SIZE];
eltres_board_gga_info lastValidGgaInfo = {};
uint16_t lastCo2 = 0;

MHZ19PwmSensor co2Sensor(
  MH_Z19B_PWM_PIN,
  CO2_PULSE_TIMEOUT_US,
  CO2_MIN_PPM,
  CO2_MAX_PPM
);

void setStatusLeds(bool run, bool gnss, bool snd, bool err) {
  digitalWrite(LED_RUN_PIN, run ? HIGH : LOW);
  digitalWrite(LED_GNSS_PIN, gnss ? HIGH : LOW);
  digitalWrite(LED_SND_PIN, snd ? HIGH : LOW);
  digitalWrite(LED_ERR_PIN, err ? HIGH : LOW);
}

void eltresEventCb(eltres_board_event event) {
  switch (event) {
    case ELTRES_BOARD_EVT_GNSS_TMOUT:
      Serial.println("GNSS受信タイムアウト");
      gnssReceiveTimeout = true;
      break;

    case ELTRES_BOARD_EVT_IDLE:
      Serial.println("ELTRES idle");
      digitalWrite(LED_SND_PIN, LOW);
      break;

    case ELTRES_BOARD_EVT_SEND_READY:
      Serial.println("送信準備完了: 5秒後に送信");
      eventSendReady = true;
      break;

    case ELTRES_BOARD_EVT_SENDING:
      Serial.println("送信開始");
      digitalWrite(LED_SND_PIN, HIGH);
      break;

    case ELTRES_BOARD_EVT_GNSS_UNRECEIVE:
      Serial.println("GNSS未受信");
      digitalWrite(LED_GNSS_PIN, LOW);
      break;

    case ELTRES_BOARD_EVT_GNSS_RECEIVE:
      Serial.println("GNSS受信");
      digitalWrite(LED_GNSS_PIN, HIGH);
      gnssReceiveTimeout = false;
      break;

    case ELTRES_BOARD_EVT_FAULT:
      Serial.println("ELTRES内部エラー");
      digitalWrite(LED_ERR_PIN, HIGH);
      break;
  }
}

void ggaEventCb(const eltres_board_gga_info *ggaInfo) {
  Serial.print("[GGA] pos_status=");
  Serial.print(ggaInfo->m_pos_status);
  Serial.print(", lat=");
  Serial.print(reinterpret_cast<const char *>(ggaInfo->m_lat));
  Serial.print(", lon=");
  Serial.println(reinterpret_cast<const char *>(ggaInfo->m_lon));

  if (ggaInfo->m_pos_status > 0) {
    lastValidGgaInfo = *ggaInfo;
    hasValidGpsFix = true;
    lastGpsFixMs = millis();
  }
}

bool isFreshData(uint32_t nowMs, uint32_t updatedMs, uint32_t maxAgeMs) {
  return static_cast<uint32_t>(nowMs - updatedMs) <= maxAgeMs;
}

bool hasSuspiciousCo2Jump(uint16_t ppm) {
  if (!hasValidCo2) {
    return false;
  }

  uint16_t delta = (ppm > lastCo2) ? (ppm - lastCo2) : (lastCo2 - ppm);
  return ppm > CO2_ANOMALY_THRESHOLD && delta > CO2_MAX_STEP_PPM;
}

void updateErrorLedByGnssTimeout() {
  if (!gnssReceiveTimeout) {
    digitalWrite(LED_ERR_PIN, LOW);
    return;
  }

  uint32_t nowMs = millis();
  if ((nowMs - lastBlinkChangeMs) >= ERROR_BLINK_INTERVAL_MS) {
    lastBlinkChangeMs = nowMs;
    bool current = digitalRead(LED_ERR_PIN);
    digitalWrite(LED_ERR_PIN, current ? LOW : HIGH);
  }
}

bool trySetGpsPayload(uint32_t nowMs) {
  eltres_board_gga_info ggaSnapshot = {};
  bool gpsReady = false;
  uint32_t gpsUpdatedMs = 0;

  noInterrupts();
  ggaSnapshot = lastValidGgaInfo;
  gpsReady = hasValidGpsFix;
  gpsUpdatedMs = lastGpsFixMs;
  interrupts();

  if (!gpsReady) {
    return false;
  }

  if (!isFreshData(nowMs, gpsUpdatedMs, GPS_MAX_STALE_MS)) {
    Serial.println("GPS payload をスキップしました: 測位が古くなっています");
    return false;
  }

  if (!PayloadCodec::buildGpsPayload(payload, ggaSnapshot)) {
    Serial.println("GPS payload の生成に失敗しました");
    return false;
  }

  EltresAddonBoard.set_payload(payload);
  Serial.println("GPS payload を設定しました");
  return true;
}

bool trySetCo2Payload(uint32_t nowMs) {
  if (!hasValidCo2) {
    return false;
  }

  if (!isFreshData(nowMs, lastCo2SuccessMs, CO2_MAX_STALE_MS)) {
    Serial.println("CO2 payload をスキップしました: センサー値が古くなっています");
    return false;
  }

  if (!PayloadCodec::buildCo2Payload(payload, static_cast<float>(lastCo2))) {
    Serial.println("CO2 payload の生成に失敗しました");
    return false;
  }

  EltresAddonBoard.set_payload(payload);
  Serial.print("CO2 payload を設定しました: ");
  Serial.println(lastCo2);
  return true;
}

void prepareAndSetPayload() {
  const uint32_t nowMs = millis();

  if (preferGpsPayload) {
    if (trySetGpsPayload(nowMs)) {
      preferGpsPayload = false;
      return;
    }

    if (trySetCo2Payload(nowMs)) {
      Serial.println("GPS が未準備のため CO2 payload を代わりに送信します");
      return;
    }
  } else {
    if (trySetCo2Payload(nowMs)) {
      preferGpsPayload = true;
      return;
    }

    if (trySetGpsPayload(nowMs)) {
      Serial.println("CO2 が未準備のため GPS payload を代わりに送信します");
      return;
    }
  }

  Serial.println("有効な payload がないため今回は送信データを更新しません");
}

void readCo2SensorIfDue() {
  const uint32_t nowMs = millis();

  if (nowMs < CO2_WARMUP_MS) {
    if (!co2WarmupStartedLogged) {
      Serial.println("MH-Z19B ウォームアップ中です");
      co2WarmupStartedLogged = true;
    }
    return;
  }

  if (!co2WarmupCompletedLogged) {
    Serial.println("MH-Z19B ウォームアップ完了");
    co2WarmupCompletedLogged = true;
  }

  if ((nowMs - lastCo2SampleAttemptMs) < CO2_SAMPLE_INTERVAL_MS) {
    return;
  }

  lastCo2SampleAttemptMs = nowMs;

  uint16_t ppm = 0;
  if (!co2Sensor.readPpm(ppm)) {
    Serial.println("[MH-Z19B] PWM読み取り失敗");
    return;
  }

  if (hasSuspiciousCo2Jump(ppm)) {
    Serial.print("[MH-Z19B] 急激な変化を検出したため値を保留: ");
    Serial.println(ppm);
    return;
  }

  lastCo2 = ppm;
  hasValidCo2 = true;
  lastCo2SuccessMs = nowMs;

  Serial.print("[MH-Z19B] CO2 = ");
  Serial.print(lastCo2);
  Serial.println(" ppm");
}

void setup() {
  Serial.begin(SERIAL_BAUD_RATE);

  pinMode(LED_RUN_PIN, OUTPUT);
  pinMode(LED_GNSS_PIN, OUTPUT);
  pinMode(LED_SND_PIN, OUTPUT);
  pinMode(LED_ERR_PIN, OUTPUT);
  setStatusLeds(true, false, false, false);

  co2Sensor.begin();

  eltres_board_result ret = EltresAddonBoard.begin(
    ELTRES_BOARD_SEND_MODE_1MIN,
    eltresEventCb,
    ggaEventCb
  );

  if (ret != ELTRES_BOARD_RESULT_OK) {
    Serial.print("ELTRES起動失敗: ");
    Serial.println(ret);
    setStatusLeds(false, false, false, true);
    programStatus = PROGRAM_STS_STOPPED;
    return;
  }

  Serial.println("システム起動完了");
  programStatus = PROGRAM_STS_RUNNING;
}

void loop() {
  switch (programStatus) {
    case PROGRAM_STS_RUNNING:
      updateErrorLedByGnssTimeout();

      if (eventSendReady) {
        eventSendReady = false;
        prepareAndSetPayload();
      }

      readCo2SensorIfDue();
      break;

    case PROGRAM_STS_STOPPED:
      delay(1000);
      break;

    default:
      break;
  }

  delay(LOOP_DELAY_MS);
}
