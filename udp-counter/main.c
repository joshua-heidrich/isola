// isola-udp-counter: hands out the sums of count.bpf.c.
//
// systemd starts it when something connects to the socket (fd 3). Every byte
// a client sends is answered with the bytes sent and received so far, one
// "<pid> <bytes>" per line and an empty line at the end. Counting goes on as
// long as a client is connected; a while after the last one it exits, and
// the kernel is as it was.
#define _GNU_SOURCE            // accept4
#include <errno.h>
#include <poll.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/socket.h>
#include <unistd.h>
#include <bpf/bpf.h>
#include "count.skel.h"

#define CLIENTS 8
#define LINGER_MS 30000         // reopening the monitor finds it still running

static int answer(int fd, int map)
{
	char *text = NULL;
	size_t size = 0, done = 0;
	__u32 key, *prev = NULL;
	__u64 sum;
	FILE *out = open_memstream(&text, &size);

	if (!out)
		return -1;
	while (!bpf_map_get_next_key(map, prev, &key)) {
		if (!bpf_map_lookup_elem(map, &key, &sum))
			fprintf(out, "%u %llu\n", key, (unsigned long long)sum);
		prev = &key;
	}
	fputc('\n', out);
	fclose(out);
	while (done < size) {
		// A client that does not read is not worth waiting for
		ssize_t n = send(fd, text + done, size - done, MSG_NOSIGNAL | MSG_DONTWAIT);
		if (n <= 0)
			break;
		done += n;
	}
	free(text);
	return done == size ? 0 : -1;
}

int main(void)
{
	struct pollfd fds[1 + CLIENTS] = { { .fd = 3, .events = POLLIN } };
	struct count_bpf *bpf;
	int n = 1, ok;

	const char *given = getenv("LISTEN_FDS");
	if (!given || strcmp(given, "1")) {
		fprintf(stderr, "to be started by its systemd socket\n");
		return 1;
	}
	bpf = count_bpf__open_and_load();
	ok = bpf && !count_bpf__attach(bpf);
	// Clients are then sent away instead: failing here would make systemd
	// start this again and again
	if (!ok)
		fprintf(stderr, "this kernel does not let UDP be counted: %s\n", strerror(errno));

	for (;;) {
		int ready = poll(fds, n, n > 1 ? -1 : LINGER_MS);
		if (ready < 0 && errno != EINTR)
			break;
		if (ready == 0)
			break;
		if (ready < 0)
			continue;
		for (int i = n - 1; i > 0; i--) {
			char buf[64];
			if (!fds[i].revents)
				continue;
			ssize_t got = recv(fds[i].fd, buf, sizeof(buf), MSG_DONTWAIT);
			if (got <= 0 || answer(fds[i].fd, bpf_map__fd(bpf->maps.bytes))) {
				close(fds[i].fd);
				fds[i] = fds[--n];
			}
		}
		if (fds[0].revents) {
			int fd = accept4(3, NULL, NULL, SOCK_CLOEXEC);
			if (fd >= 0 && ok && n <= CLIENTS)
				fds[n++] = (struct pollfd){ .fd = fd, .events = POLLIN };
			else if (fd >= 0)
				close(fd);
		}
	}
	count_bpf__destroy(bpf);
	return 0;
}
