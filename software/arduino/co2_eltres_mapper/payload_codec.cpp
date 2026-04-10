#include "payload_codec.h"
#include <math.h>
#include <string.h>

namespace {

uint8_t packTwoDigits(char tens, char ones) {
  return static_cast<uint8_t>(((tens - '0') << 4) | (ones - '0'));
}

bool isDigitChar(char value) {
  return value >= '0' && value <= '9';
}

bool hasExpectedCoordinateFormat(const String &value, size_t degreeDigits) {
  const size_t minimumLength = degreeDigits + 2 + 1 + 4;
  if (value.length() < minimumLength) {
    return false;
  }

  const int dotIndex = value.indexOf('.');
  if (dotIndex != static_cast<int>(degreeDigits + 2)) {
    return false;
  }

  for (size_t index = 0; index < value.length(); ++index) {
    if (static_cast<int>(index) == dotIndex) {
      continue;
    }

    if (!isDigitChar(value.charAt(index))) {
      return false;
    }
  }

  return true;
}

}

namespace PayloadCodec {

bool buildGpsPayload(uint8_t *payload, const eltres_board_gga_info &gga) {
  memset(payload, 0x00, PAYLOAD_SIZE);
  payload[0] = PAYLOAD_TYPE_GPS;

  String lat = String(reinterpret_cast<const char *>(gga.m_lat));
  String lon = String(reinterpret_cast<const char *>(gga.m_lon));

  if (gga.m_pos_status == 0) {
    return false;
  }

  if (!hasExpectedCoordinateFormat(lat, 2) || !hasExpectedCoordinateFormat(lon, 3)) {
    return false;
  }

  // 緯度 ddmm.mmmm を想定
  payload[1] = packTwoDigits(lat.charAt(0), lat.charAt(1));
  payload[2] = packTwoDigits(lat.charAt(2), lat.charAt(3));
  payload[3] = packTwoDigits(lat.charAt(5), lat.charAt(6));
  payload[4] = packTwoDigits(lat.charAt(7), lat.charAt(8));

  // 経度 dddmm.mmmm を想定
  payload[5] = static_cast<uint8_t>(lon.charAt(0) - '0');
  payload[6] = packTwoDigits(lon.charAt(1), lon.charAt(2));
  payload[7] = packTwoDigits(lon.charAt(3), lon.charAt(4));
  payload[8] = packTwoDigits(lon.charAt(6), lon.charAt(7));
  payload[9] = packTwoDigits(lon.charAt(8), lon.charAt(9));

  payload[14] = 0x00;
  payload[15] = static_cast<uint8_t>(gga.m_pos_status);
  return true;
}

bool buildCo2Payload(uint8_t *payload, float co2ppm) {
  memset(payload, 0x00, PAYLOAD_SIZE);
  payload[0] = PAYLOAD_TYPE_CO2;

  if (isnan(co2ppm) || isinf(co2ppm) || co2ppm < 0.0f) {
    return false;
  }

  uint32_t raw = 0;
  memcpy(&raw, &co2ppm, sizeof(float));

  payload[9]  = static_cast<uint8_t>((raw >> 24) & 0xFF);
  payload[10] = static_cast<uint8_t>((raw >> 16) & 0xFF);
  payload[11] = static_cast<uint8_t>((raw >> 8) & 0xFF);
  payload[12] = static_cast<uint8_t>((raw >> 0) & 0xFF);
  return true;
}

}
