#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <fcntl.h>
#include <unistd.h>
#include <sys/ioctl.h>
#include <errno.h>

#include "tte_lib.h"

#define TTE_IOC_MAGIC 'T'

#define TTE_IOC_LOAD_SCHEDULE   _IOW(TTE_IOC_MAGIC, 1, void*)
#define TTE_IOC_GET_SYNC_STATUS _IOR(TTE_IOC_MAGIC, 2, tte_sync_status_t)
#define TTE_IOC_SET_VL_CONFIG   _IOW(TTE_IOC_MAGIC, 3, tte_vl_config_t)
#define TTE_IOC_GET_DIAG        _IOR(TTE_IOC_MAGIC, 4, tte_diagnostics_t)
#define TTE_IOC_SEND_TT         _IOW(TTE_IOC_MAGIC, 5, tte_frame_t)
#define TTE_IOC_SEND_RC         _IOW(TTE_IOC_MAGIC, 6, tte_frame_t)
#define TTE_IOC_SET_SYNC_ROLE   _IOW(TTE_IOC_MAGIC, 7, uint32_t)
#define TTE_IOC_SET_SYNC_DOMAIN _IOW(TTE_IOC_MAGIC, 8, uint32_t)
#define TTE_IOC_SET_CHANNEL_MASK _IOW(TTE_IOC_MAGIC, 9, uint32_t)
#define TTE_IOC_GET_LOCAL_CLOCK _IOR(TTE_IOC_MAGIC, 10, uint64_t)

#define TTE_CTRL_ENABLE     (1 << 0)
#define TTE_CTRL_RESET      (1 << 1)
#define TTE_CTRL_START_SYNC (1 << 2)

tte_handle_t *tte_open(const char *device_path)
{
    tte_handle_t *handle = calloc(1, sizeof(tte_handle_t));
    if (!handle)
        return NULL;

    handle->fd = open(device_path, O_RDWR);
    if (handle->fd < 0) {
        free(handle);
        return NULL;
    }

    return handle;
}

void tte_close(tte_handle_t *handle)
{
    if (!handle)
        return;

    if (handle->fd >= 0)
        close(handle->fd);

    free(handle);
}

int tte_enable(tte_handle_t *handle)
{
    if (!handle || handle->fd < 0)
        return -EINVAL;
    return ioctl(handle->fd, TTE_IOC_SET_SYNC_ROLE, (void*)0);
}

int tte_disable(tte_handle_t *handle)
{
    if (!handle || handle->fd < 0)
        return -EINVAL;
    return 0;
}

int tte_reset(tte_handle_t *handle)
{
    if (!handle || handle->fd < 0)
        return -EINVAL;
    return 0;
}

int tte_set_sync_role(tte_handle_t *handle, uint32_t role)
{
    if (!handle || handle->fd < 0)
        return -EINVAL;
    return ioctl(handle->fd, TTE_IOC_SET_SYNC_ROLE, &role);
}

int tte_set_sync_domain(tte_handle_t *handle, uint32_t domain)
{
    if (!handle || handle->fd < 0)
        return -EINVAL;
    return ioctl(handle->fd, TTE_IOC_SET_SYNC_DOMAIN, &domain);
}

int tte_set_channel_mask(tte_handle_t *handle, uint32_t mask)
{
    if (!handle || handle->fd < 0)
        return -EINVAL;
    return ioctl(handle->fd, TTE_IOC_SET_CHANNEL_MASK, &mask);
}

int tte_get_sync_status(tte_handle_t *handle, tte_sync_status_t *status)
{
    if (!handle || handle->fd < 0 || !status)
        return -EINVAL;
    return ioctl(handle->fd, TTE_IOC_GET_SYNC_STATUS, status);
}

int tte_get_local_clock(tte_handle_t *handle, uint64_t *clock)
{
    if (!handle || handle->fd < 0 || !clock)
        return -EINVAL;
    return ioctl(handle->fd, TTE_IOC_GET_LOCAL_CLOCK, clock);
}

int tte_get_diagnostics(tte_handle_t *handle, tte_diagnostics_t *diag)
{
    if (!handle || handle->fd < 0 || !diag)
        return -EINVAL;
    return ioctl(handle->fd, TTE_IOC_GET_DIAG, diag);
}

int tte_load_schedule(tte_handle_t *handle, const tte_schedule_t *schedule)
{
    if (!handle || handle->fd < 0 || !schedule)
        return -EINVAL;
    return ioctl(handle->fd, TTE_IOC_LOAD_SCHEDULE, (void*)schedule);
}

int tte_set_vl_config(tte_handle_t *handle, const tte_vl_config_t *config)
{
    if (!handle || handle->fd < 0 || !config)
        return -EINVAL;
    return ioctl(handle->fd, TTE_IOC_SET_VL_CONFIG, (void*)config);
}

int tte_send_tt_frame(tte_handle_t *handle, const tte_frame_t *frame)
{
    if (!handle || handle->fd < 0 || !frame)
        return -EINVAL;
    return ioctl(handle->fd, TTE_IOC_SEND_TT, (void*)frame);
}

int tte_send_rc_frame(tte_handle_t *handle, const tte_frame_t *frame)
{
    if (!handle || handle->fd < 0 || !frame)
        return -EINVAL;
    return ioctl(handle->fd, TTE_IOC_SEND_RC, (void*)frame);
}

const char *tte_sync_state_str(uint32_t state)
{
    switch (state) {
    case TTE_SYNC_OFF:       return "OFF";
    case TTE_SYNC_INIT:      return "INIT";
    case TTE_SYNC_INTEGRATE: return "INTEGRATE";
    case TTE_SYNC_TENTATIVE: return "TENTATIVE";
    case TTE_SYNC_STABLE:    return "STABLE";
    default:                 return "UNKNOWN";
    }
}
