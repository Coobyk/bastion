#include <stdint.h>
#include <stddef.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>

static char g_home[512];
static int g_ready = 0;

static void ensure_dir(const char *path) {
    (void)mkdir(path, 0700);
}

const char *bastion_android_prepare(void) {
    if (g_ready) return g_home;
    g_ready = 1;
    char pkg[256] = {0};
    FILE *f = fopen("/proc/self/cmdline", "rb");
    if (f) {
        size_t n = fread(pkg, 1, sizeof(pkg) - 1, f);
        (void)n;
        fclose(f);
    }
    if (pkg[0] == 0) {
        strncpy(pkg, "sh.bastion.app", sizeof(pkg) - 1);
    }
    for (char *p = pkg; *p; ++p) {
        if (*p == ':') { *p = 0; break; }
    }
    snprintf(g_home, sizeof(g_home), "/data/data/%s/files", pkg);
    ensure_dir(g_home);
    char sub[600];
    snprintf(sub, sizeof(sub), "%s/.ssh", g_home);
    ensure_dir(sub);
    snprintf(sub, sizeof(sub), "%s/.ssh/bast", g_home);
    ensure_dir(sub);
    snprintf(sub, sizeof(sub), "%s/.cache", g_home);
    ensure_dir(sub);
    setenv("HOME", g_home, 1);
    return g_home;
}

const char *bastion_android_home(void) {
    if (!g_ready) return bastion_android_prepare();
    return g_home;
}
