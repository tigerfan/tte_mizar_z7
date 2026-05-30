#ifndef TTE_DRIVER_H
#define TTE_DRIVER_H

#include <linux/ioctl.h>

#define TTE_DEVICE_NAME "tte0"
#define TTE_CLASS_NAME  "tte"
#define TTE_IRQ_NAME    "tte_irq"

#define TTE_CTRL_ENABLE      (1 << 0)
#define TTE_CTRL_RESET       (1 << 1)
#define TTE_CTRL_START_SYNC  (1 << 2)
#define TTE_CTRL_STOP_SYNC   (1 << 3)

#define TTE_STATUS_ENABLED   (1 << 0)
#define TTE_STATUS_SYNC_STABLE (1 << 4)

#define SYNC_ROLE_SM 0x01
#define SYNC_ROLE_CM 0x02
#define SYNC_ROLE_SC 0x03

struct tte_sync_status {
    unsigned int sync_state;
    unsigned int integration_cycle;
    unsigned long long local_clock;
    int clock_correction;
};

struct tte_vl_config {
    unsigned short vl_id;
    unsigned int bag_ns;
    unsigned int max_jitter_ns;
    unsigned short max_frame_size;
};

struct tte_schedule_entry {
    unsigned short integration_cycle;
    unsigned short vl_id;
    unsigned int trigger_time_ns;
    unsigned char channel_mask;
    unsigned char frame_type;
};

struct tte_schedule {
    unsigned int num_entries;
    unsigned short cluster_cycle_len;
    struct tte_schedule_entry entries[];
};

struct tte_diagnostics {
    unsigned int sync_error_count;
    unsigned int clique_event_count;
    unsigned int sync_loss_count;
    unsigned int total_corrections;
    unsigned int tt_tx_count;
    unsigned int tt_rx_count;
    unsigned int rc_tx_count;
    unsigned int rc_rx_count;
    unsigned int tt_error_count;
    unsigned int rc_error_count;
};

struct tte_frame {
    unsigned short vl_id;
    unsigned char frame_type;
    unsigned short length;
    unsigned char data[];
};

#define TTE_IOC_MAGIC 'T'

#define TTE_IOC_LOAD_SCHEDULE   _IOW(TTE_IOC_MAGIC, 1, struct tte_schedule)
#define TTE_IOC_GET_SYNC_STATUS _IOR(TTE_IOC_MAGIC, 2, struct tte_sync_status)
#define TTE_IOC_SET_VL_CONFIG   _IOW(TTE_IOC_MAGIC, 3, struct tte_vl_config)
#define TTE_IOC_GET_DIAG        _IOR(TTE_IOC_MAGIC, 4, struct tte_diagnostics)
#define TTE_IOC_SEND_TT         _IOW(TTE_IOC_MAGIC, 5, struct tte_frame)
#define TTE_IOC_SEND_RC         _IOW(TTE_IOC_MAGIC, 6, struct tte_frame)
#define TTE_IOC_SET_SYNC_ROLE   _IOW(TTE_IOC_MAGIC, 7, unsigned int)
#define TTE_IOC_SET_SYNC_DOMAIN _IOW(TTE_IOC_MAGIC, 8, unsigned int)
#define TTE_IOC_SET_CHANNEL_MASK _IOW(TTE_IOC_MAGIC, 9, unsigned int)
#define TTE_IOC_GET_LOCAL_CLOCK _IOR(TTE_IOC_MAGIC, 10, unsigned long long)

#define REG_TTE_CTRL          0x0000
#define REG_TTE_STATUS        0x0004
#define REG_SYNC_CTRL         0x0008
#define REG_SYNC_STATUS       0x000C
#define REG_SYNC_ROLE         0x0010
#define REG_SYNC_DOMAIN       0x0014
#define REG_SYNC_PRIORITY     0x0018
#define REG_INTEGRATION_CYCLE 0x001C
#define REG_LOCAL_CLOCK_HI    0x0020
#define REG_LOCAL_CLOCK_LO    0x0024
#define REG_CLOCK_CORRECTION  0x0028
#define REG_PRECISION_WINDOW  0x002C
#define REG_MAX_TRANS_CLK     0x0030
#define REG_SCHED_CTRL        0x0040
#define REG_SCHED_STATUS      0x0044
#define REG_SCHED_TABLE_BASE  0x0048
#define REG_SCHED_TABLE_SIZE  0x004C
#define REG_CLUSTER_CYCLE_LEN 0x0050
#define REG_REDUND_CTRL       0x0060
#define REG_REDUND_STATUS     0x0064
#define REG_CHANNEL_MASK      0x0068
#define REG_DIAG_SYNC_ERR     0x0080
#define REG_DIAG_TT_ERR       0x0084
#define REG_DIAG_RC_ERR       0x0088
#define REG_DIAG_CLIQUE       0x008C

#endif
