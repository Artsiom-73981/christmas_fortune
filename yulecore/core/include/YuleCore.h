#ifndef YULE_CORE_H
#define YULE_CORE_H

#include <stddef.h>
#include <stdint.h>

typedef struct YuleEngine YuleEngine;

YuleEngine *yc_session_init(const uint8_t *save, size_t save_len, uint64_t entropy, uint64_t *session_token);
uint8_t *yc_session_dispatch(YuleEngine *engine, uint32_t opcode, const uint8_t *payload, size_t payload_len, size_t *out_len);
void yc_buffer_release(uint8_t *ptr, size_t len);
void yc_session_close(YuleEngine *engine);

#endif
