/* Starts a program and reports what the kernel measured: "peak_kb wall_us status" on file descriptor 3.
   The harness itself is a large Python process, and Linux carries its size into a direct child's peak: this small parent avoids that. */
#include <stdio.h>
#include <stdlib.h>
#include <sys/resource.h>
#include <sys/wait.h>
#include <time.h>
#include <unistd.h>
int main(int argc, char **argv) {
    struct timespec a, b; struct rusage u; int st;
    clock_gettime(CLOCK_MONOTONIC, &a);
    pid_t p = vfork();
    if (!p) { close(3); execvp(argv[1], argv + 1); _exit(127); }
    wait4(p, &st, 0, &u);
    clock_gettime(CLOCK_MONOTONIC, &b);
    dprintf(3, "%ld %ld %d\n", u.ru_maxrss, (b.tv_sec - a.tv_sec) * 1000000 + (b.tv_nsec - a.tv_nsec) / 1000, st);
    return argc < 2;
}
