#include <stdlib.h>
#include "libpict.h"

struct PtpDeviceEntry *ptpusb_device_list(struct PtpRuntime *r) {
    (void)r;
    return NULL;
}

int ptp_device_open(struct PtpRuntime *r, struct PtpDeviceEntry *entry) {
    (void)r;
    (void)entry;
    return PTP_NO_DEVICE;
}

void ptp_comm_deinit(struct PtpRuntime *r) {
    (void)r;
}

void ptpusb_free_device_list_entry(void *entry) {
    (void)entry;
}

int ptpusb_get_status(struct PtpRuntime *r) {
    (void)r;
    return PTP_NO_DEVICE;
}
