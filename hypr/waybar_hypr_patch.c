#define _GNU_SOURCE
#include <stdio.h>
#include <string.h>
#include <stdlib.h>
#include <unistd.h>
#include <dlfcn.h>
#include <sys/types.h>
#include <sys/socket.h>

static ssize_t (*real_write)(int fd, const void *buf, size_t count) = NULL;
static ssize_t (*real_send)(int sockfd, const void *buf, size_t len, int flags) = NULL;

static int transform_cmd(const void *buf, size_t count, char *out_buf, size_t out_size) {
    if (!buf || count == 0) return 0;
    const char *msg = (const char *)buf;

    if (strncmp(msg, "dispatch workspace ", 19) == 0) {
        char ws[128] = {0};
        size_t ws_len = count - 19;
        if (ws_len >= sizeof(ws)) ws_len = sizeof(ws) - 1;
        strncpy(ws, msg + 19, ws_len);
        while (ws_len > 0 && (ws[ws_len-1] == '\n' || ws[ws_len-1] == '\r' || ws[ws_len-1] == ' ')) {
            ws[--ws_len] = '\0';
        }
        return snprintf(out_buf, out_size, "dispatch hl.dsp.focus({ workspace = \"%s\" })", ws);
    }

    if (strncmp(msg, "dispatch focusworkspaceoncurrentmonitor ", 40) == 0) {
        char ws[128] = {0};
        size_t ws_len = count - 40;
        if (ws_len >= sizeof(ws)) ws_len = sizeof(ws) - 1;
        strncpy(ws, msg + 40, ws_len);
        while (ws_len > 0 && (ws[ws_len-1] == '\n' || ws[ws_len-1] == '\r' || ws[ws_len-1] == ' ')) {
            ws[--ws_len] = '\0';
        }
        return snprintf(out_buf, out_size, "dispatch hl.dsp.focus({ workspace = \"%s\", on_current_monitor = true })", ws);
    }

    if (strncmp(msg, "dispatch togglespecialworkspace ", 32) == 0) {
        char ws[128] = {0};
        size_t ws_len = count - 32;
        if (ws_len >= sizeof(ws)) ws_len = sizeof(ws) - 1;
        strncpy(ws, msg + 32, ws_len);
        while (ws_len > 0 && (ws[ws_len-1] == '\n' || ws[ws_len-1] == '\r' || ws[ws_len-1] == ' ')) {
            ws[--ws_len] = '\0';
        }
        return snprintf(out_buf, out_size, "dispatch hl.dsp.workspace.toggle_special(\"%s\")", ws);
    }

    if (strncmp(msg, "dispatch togglespecialworkspace", 31) == 0 && (count == 31 || msg[31] == '\n' || msg[31] == ' ')) {
        return snprintf(out_buf, out_size, "dispatch hl.dsp.workspace.toggle_special()");
    }

    return 0;
}

ssize_t write(int fd, const void *buf, size_t count) {
    if (!real_write) {
        real_write = dlsym(RTLD_NEXT, "write");
    }

    char new_msg[512];
    int new_len = transform_cmd(buf, count, new_msg, sizeof(new_msg));
    if (new_len > 0) {
        ssize_t res = real_write(fd, new_msg, new_len);
        if (res < 0) return res;
        return count; // Return original count so caller loop completes cleanly
    }

    return real_write(fd, buf, count);
}

ssize_t send(int sockfd, const void *buf, size_t len, int flags) {
    if (!real_send) {
        real_send = dlsym(RTLD_NEXT, "send");
    }

    char new_msg[512];
    int new_len = transform_cmd(buf, len, new_msg, sizeof(new_msg));
    if (new_len > 0) {
        ssize_t res = real_send(sockfd, new_msg, new_len, flags);
        if (res < 0) return res;
        return len;
    }

    return real_send(sockfd, buf, len, flags);
}
