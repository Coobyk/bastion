#define _GNU_SOURCE
#include <sys/types.h>
#include <unistd.h>
#include <errno.h>
#include <stddef.h>

/* Bionic gained copy_file_range() at API 30; the cdylib targets API 28.
   A pread/pwrite loop keeps std's file-copy paths linking and working. */
ssize_t copy_file_range(int fd_in, off64_t *off_in, int fd_out, off64_t *off_out,
                        size_t len, unsigned int flags) {
    (void)flags;
    if (len == 0) return 0;
    char buf[65536];
    size_t want = len < sizeof(buf) ? len : sizeof(buf);
    ssize_t n;
    if (off_in != NULL) {
        n = pread(fd_in, buf, want, (off_t)*off_in);
    } else {
        n = read(fd_in, buf, want);
    }
    if (n <= 0) return n;
    ssize_t w;
    if (off_out != NULL) {
        w = pwrite(fd_out, buf, (size_t)n, (off_t)*off_out);
    } else {
        w = write(fd_out, buf, (size_t)n);
    }
    if (w < 0) return -1;
    if (off_in != NULL) *off_in += w;
    if (off_out != NULL) *off_out += w;
    return w;
}
