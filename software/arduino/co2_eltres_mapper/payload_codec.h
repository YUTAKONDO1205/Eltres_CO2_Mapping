#ifndef PAYLOAD_CODEC_H
#define PAYLOAD_CODEC_H

#include <Arduino.h>
#include <EltresAddonBoard.h>

namespace PayloadCodec {

static constexpr uint8_t PAYLOAD_TYPE_GPS = 0x81;
static constexpr uint8_t PAYLOAD_TYPE_CO2 = 0x82;
static constexpr size_t PAYLOAD_SIZE = 16;

bool buildGpsPayload(uint8_t *payload, const eltres_board_gga_info &gga);
bool buildCo2Payload(uint8_t *payload, float co2ppm);

}

#endif
