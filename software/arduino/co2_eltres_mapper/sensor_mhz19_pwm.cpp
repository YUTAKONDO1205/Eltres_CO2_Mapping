#include "sensor_mhz19_pwm.h"
#include <math.h>

MHZ19PwmSensor::MHZ19PwmSensor(uint8_t pwmPin, uint32_t timeoutUs, uint16_t minPpm, uint16_t maxPpm)
  : pwmPin_(pwmPin), timeoutUs_(timeoutUs), minPpm_(minPpm), maxPpm_(maxPpm) {}

void MHZ19PwmSensor::begin() {
  pinMode(pwmPin_, INPUT);
}

bool MHZ19PwmSensor::readPpm(uint16_t &ppm) {
  unsigned long th = pulseIn(pwmPin_, HIGH, timeoutUs_);
  unsigned long tl = pulseIn(pwmPin_, LOW, timeoutUs_);

  if (th == 0 || tl == 0) {
    return false;
  }

  float period = static_cast<float>(th + tl);
  if (period <= 4000.0f) {
    return false;
  }

  const float numerator = static_cast<float>(th) - 2000.0f;
  if (numerator <= 0.0f) {
    return false;
  }

  float rawPpm = static_cast<float>(maxPpm_) * numerator / (period - 4000.0f);
  if (isnan(rawPpm) || isinf(rawPpm)) {
    return false;
  }

  if (rawPpm < static_cast<float>(minPpm_)) {
    rawPpm = static_cast<float>(minPpm_);
  }
  if (rawPpm > static_cast<float>(maxPpm_)) {
    rawPpm = static_cast<float>(maxPpm_);
  }

  ppm = static_cast<uint16_t>(lroundf(rawPpm));
  return true;
}
