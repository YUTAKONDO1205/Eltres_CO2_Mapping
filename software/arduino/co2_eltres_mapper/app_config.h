#ifndef APP_CONFIG_H
#define APP_CONFIG_H

#include <Arduino.h>

// ===== MH-Z19B =====
static constexpr uint8_t MH_Z19B_PWM_PIN = 3;
static constexpr uint16_t CO2_MIN_PPM = 400;
static constexpr uint16_t CO2_MAX_PPM = 5000;
static constexpr uint16_t CO2_ANOMALY_THRESHOLD = 1500;
static constexpr uint16_t CO2_MAX_STEP_PPM = 300;
static constexpr uint32_t CO2_PULSE_TIMEOUT_US = 2000000UL;
static constexpr uint32_t CO2_SAMPLE_INTERVAL_MS = 5000;
static constexpr uint32_t CO2_WARMUP_MS = 180000;
static constexpr uint32_t CO2_MAX_STALE_MS = 180000;

// ===== ELTRES =====
// 送信周期はライブラリ側モードに依存
// ここでは 1 分周期を想定
static constexpr uint32_t GPS_MAX_STALE_MS = 180000;

// ===== LED =====
static constexpr uint8_t LED_RUN_PIN  = PIN_LED0;
static constexpr uint8_t LED_GNSS_PIN = PIN_LED1;
static constexpr uint8_t LED_SND_PIN  = PIN_LED2;
static constexpr uint8_t LED_ERR_PIN  = PIN_LED3;

// ===== 動作設定 =====
static constexpr uint32_t SERIAL_BAUD_RATE = 115200;
static constexpr uint32_t LOOP_DELAY_MS = 100;
static constexpr uint32_t ERROR_BLINK_INTERVAL_MS = 1000;

#endif
