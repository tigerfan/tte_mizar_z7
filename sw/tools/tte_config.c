#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <getopt.h>
#include <signal.h>
#include <unistd.h>
#include "../lib/tte_lib.h"

static volatile int g_running = 1;

static void signal_handler(int sig)
{
    (void)sig;
    g_running = 0;
}

static void print_usage(const char *prog)
{
    printf("Usage: %s [OPTIONS]\n", prog);
    printf("Options:\n");
    printf("  -d, --device PATH    Device path (default: /dev/tte0)\n");
    printf("  -r, --role ROLE      Sync role: sm, cm, sc\n");
    printf("  -m, --domain DOMAIN  Sync domain (0-255)\n");
    printf("  -c, --channels MASK  Channel mask (bit0=ch0, bit1=ch1)\n");
    printf("  -s, --status         Show sync status\n");
    printf("  -t, --clock          Show local clock\n");
    printf("  -D, --diag           Show diagnostics\n");
    printf("  -M, --monitor        Continuous monitoring\n");
    printf("  -h, --help           Show this help\n");
}

static int parse_role(const char *str)
{
    if (strcmp(str, "sm") == 0) return TTE_SYNC_ROLE_SM;
    if (strcmp(str, "cm") == 0) return TTE_SYNC_ROLE_CM;
    if (strcmp(str, "sc") == 0) return TTE_SYNC_ROLE_SC;
    return -1;
}

static int show_status(tte_handle_t *handle)
{
    tte_sync_status_t status;
    int ret = tte_get_sync_status(handle, &status);
    if (ret < 0) {
        fprintf(stderr, "Failed to get sync status: %s\n", strerror(-ret));
        return ret;
    }

    printf("Sync State:       %s (%u)\n",
           tte_sync_state_str(status.sync_state), status.sync_state);
    printf("Integration Cycle: %u\n", status.integration_cycle);
    printf("Local Clock:       %llu ns\n", (unsigned long long)status.local_clock);
    printf("Clock Correction:  %d ns\n", status.clock_correction);
    return 0;
}

static int show_clock(tte_handle_t *handle)
{
    uint64_t clock;
    int ret = tte_get_local_clock(handle, &clock);
    if (ret < 0) {
        fprintf(stderr, "Failed to get local clock: %s\n", strerror(-ret));
        return ret;
    }
    printf("Local Clock: %llu ns\n", (unsigned long long)clock);
    return 0;
}

static int show_diagnostics(tte_handle_t *handle)
{
    tte_diagnostics_t diag;
    int ret = tte_get_diagnostics(handle, &diag);
    if (ret < 0) {
        fprintf(stderr, "Failed to get diagnostics: %s\n", strerror(-ret));
        return ret;
    }

    printf("Sync Errors:     %u\n", diag.sync_error_count);
    printf("Clique Events:   %u\n", diag.clique_event_count);
    printf("Sync Losses:     %u\n", diag.sync_loss_count);
    printf("Corrections:     %u\n", diag.total_corrections);
    printf("TT TX Count:     %u\n", diag.tt_tx_count);
    printf("TT RX Count:     %u\n", diag.tt_rx_count);
    printf("RC TX Count:     %u\n", diag.rc_tx_count);
    printf("RC RX Count:     %u\n", diag.rc_rx_count);
    printf("TT Errors:       %u\n", diag.tt_error_count);
    printf("RC Errors:       %u\n", diag.rc_error_count);
    return 0;
}

static int monitor_mode(tte_handle_t *handle)
{
    printf("Entering monitor mode (Ctrl+C to exit)...\n\n");

    while (g_running) {
        tte_sync_status_t status;
        int ret = tte_get_sync_status(handle, &status);
        if (ret < 0) break;

        printf("\r[%s] Cycle=%u Clock=%llu Correction=%d   ",
               tte_sync_state_str(status.sync_state),
               status.integration_cycle,
               (unsigned long long)status.local_clock,
               status.clock_correction);
        fflush(stdout);
        usleep(100000);
    }

    printf("\nMonitor stopped.\n");
    return 0;
}

int main(int argc, char *argv[])
{
    const char *device = "/dev/tte0";
    int role = -1;
    int domain = -1;
    int channel_mask = -1;
    int show_stat = 0;
    int show_clk = 0;
    int show_diag = 0;
    int monitor = 0;

    static struct option long_opts[] = {
        {"device",   required_argument, 0, 'd'},
        {"role",     required_argument, 0, 'r'},
        {"domain",   required_argument, 0, 'm'},
        {"channels", required_argument, 0, 'c'},
        {"status",   no_argument,       0, 's'},
        {"clock",    no_argument,       0, 't'},
        {"diag",     no_argument,       0, 'D'},
        {"monitor",  no_argument,       0, 'M'},
        {"help",     no_argument,       0, 'h'},
        {0, 0, 0, 0}
    };

    int opt;
    while ((opt = getopt_long(argc, argv, "d:r:m:c:stDMh", long_opts, NULL)) != -1) {
        switch (opt) {
        case 'd': device = optarg; break;
        case 'r': role = parse_role(optarg); break;
        case 'm': domain = atoi(optarg); break;
        case 'c': channel_mask = atoi(optarg); break;
        case 's': show_stat = 1; break;
        case 't': show_clk = 1; break;
        case 'D': show_diag = 1; break;
        case 'M': monitor = 1; break;
        case 'h': print_usage(argv[0]); return 0;
        default:  print_usage(argv[0]); return 1;
        }
    }

    signal(SIGINT, signal_handler);

    tte_handle_t *handle = tte_open(device);
    if (!handle) {
        fprintf(stderr, "Failed to open device %s: %s\n", device, strerror(errno));
        return 1;
    }

    if (role > 0) {
        printf("Setting sync role to %d\n", role);
        tte_set_sync_role(handle, role);
    }

    if (domain >= 0) {
        printf("Setting sync domain to %d\n", domain);
        tte_set_sync_domain(handle, domain);
    }

    if (channel_mask >= 0) {
        printf("Setting channel mask to 0x%x\n", channel_mask);
        tte_set_channel_mask(handle, channel_mask);
    }

    int ret = 0;
    if (show_stat) ret = show_status(handle);
    if (show_clk && ret == 0) ret = show_clock(handle);
    if (show_diag && ret == 0) ret = show_diagnostics(handle);
    if (monitor && ret == 0) ret = monitor_mode(handle);

    if (!show_stat && !show_clk && !show_diag && !monitor && role < 0 && domain < 0) {
        show_status(handle);
    }

    tte_close(handle);
    return ret;
}
