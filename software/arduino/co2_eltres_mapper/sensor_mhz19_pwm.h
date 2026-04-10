#ifndef SENSOR_MHZ19_PWM_H
#define SENSOR_MHZ19_PWM_H

#include <Arduino.h>

class MHZ19PwmSensor {
public:
  MHZ19PwmSensor(uint8_t pwmPin, uint32_t timeoutUs, uint16_t minPpm, uint16_t maxPpm);

  void begin();
  bool readPpm(uint16_t &ppm);

private:
  uint8_t pwmPin_;
  uint32_t timeoutUs_;
  uint16_t minPpm_;
  uint16_t maxPpm_;
};

#endif
