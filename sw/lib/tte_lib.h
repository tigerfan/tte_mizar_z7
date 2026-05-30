#ifndef TTE_LIB_H
#define TTE_LIB_H

#include <stdint.h>
#include <stddef.h>

#ifdef __cplusplus
extern "C" {
#endif

#define TTE_SYNC_ROLE_SM 0x01
#define TTE_SYNC_ROLE_CM 0x02
#define TTE_SYNC_ROLE_SC 0x03

#define TTE_FRAME_TYPE_TT 0
#define TTE_FRAME_TYPE_RC 1
#define TTE_FRAME_TYPE_BE 2
#define TTE_FRAME_TYPE_PCF 3

#define TTE_SYNC_OFF       0
#define TTE_SYNC_INIT      1
#define TTE_SYNC_INTEGRATE 2
#define TTE_SYNC_TENTATIVE 3
#define TTE_SYNC_STABLE    4

typedef struct {
    int fd;
    uint32_t *mmap_base;
    size_t mmap_size;
} tte_handle_t;

typedef struct {
    uint32_t sync_state;
    uint32_t integration_cycle;
    uint64_t local_clock;
    int32_t  clock_correction;
} tte_sync_status_t;

typedef struct {
    uint16_t vl_id;
    uint32_t bag_ns;
    uint32_t max_jitter_ns;
    uint16_t max_frame_size;
} tte_vl_config_t;

typedef struct {
    uint16_t integration_cycle;
    uint16_t vl_id;
    uint32_t trigger_time_ns;
    uint8_t  channel_mask;
    uint8_t  frame_type;
} tte_schedule_entry_t;

typedef struct {
    uint32_t num_entries;
    uint16_t cluster_cycle_len;
    const tte_schedule_entry_t *entries;
} tte_schedule_t;

typedef struct {
    uint32_t sync_error_count;
    uint32_t clique_event_count;
    uint32_t sync_loss_count;
    uint32_t total_corrections;
    uint32_t tt_tx_count;
    uint32_t tt_rx_count;
    uint32_t rc_tx_count;
    uint32_t rc_rx_count;
    uint32_t tt_error_count;
    uint32_t rc_error_count;
} tte_diagnostics_t;

typedef struct {
    uint16_t vl_id;
    uint8_t  frame_type;
    uint16_t length;
    const uint8_t *data;
} tte_frame_t;

tte_handle_t *tte_open(const char *device_path);
void tte_close(tte_handle_t *handle);

int tte_enable(tte_handle_t *handle);
int tte_disable(tte_handle_t *handle);
int tte_reset(tte_handle_t *handle);

int tte_set_sync_role(tte_handle_t *handle, uint32_t role);
int tte_set_sync_domain(tte_handle_t *handle, uint32_t domain);
int tte_set_channel_mask(tte_handle_t *handle, uint32_t mask);

int tte_get_sync_status(tte_handle_t *handle, tte_sync_status_t *status);
int tte_get_local_clock(tte_handle_t *handle, uint64_t *clock);
int tte_get_diagnostics(tte_handle_t *handle, tte_diagnostics_t *diag);

int tte_load_schedule(tte_handle_t *handle, const tte_schedule_t *schedule);
int tte_set_vl_config(tte_handle_t *handle, const tte_vl_config_t *config);

int tte_send_tt_frame(tte_handle_t *handle, const tte_frame_t *frame);
int tte_send_rc_frame(tte_handle_t *handle, const tte_frame_t *frame);

const char *tte_sync_state_str(uint32_t state);

#ifdef __cplusplus
}
#endif

#endif
