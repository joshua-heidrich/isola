// Counts the UDP bytes of every process. The kernel keeps such counters for
// TCP only, so this looks at what udp_sendmsg() and its kin return.
// Nothing but process ids and sums is kept: no addresses, no contents.
#include <linux/bpf.h>
#include <bpf/bpf_helpers.h>
#include <bpf/bpf_endian.h>

#define AF_INET 2
#define AF_INET6 10
#define MSG_PEEK 0x2
#define MSG_ERRQUEUE 0x2000

// The few kernel fields needed; libbpf finds their offsets on the running
// kernel (BTF), so one build fits all versions
#pragma clang attribute push(__attribute__((preserve_access_index)), apply_to = record)
struct in6_addr { union { __u32 u6_addr32[4]; } in6_u; };
struct sock_common {
	__u32 skc_daddr;
	unsigned short skc_family;
	struct in6_addr skc_v6_daddr;
};
struct sock { struct sock_common __sk_common; };
struct msghdr { void *msg_name; };
#pragma clang attribute pop

struct {
	__uint(type, BPF_MAP_TYPE_LRU_HASH);
	__uint(max_entries, 8192);
	__type(key, __u32);
	__type(value, __u64);
} bytes SEC(".maps");

static __always_inline int loop4(__u32 addr)
{
	return (addr & bpf_htonl(0xff000000)) == bpf_htonl(0x7f000000);
}

static __always_inline int loop6(const __u32 *a)
{
	if (a[0] || a[1])
		return 0;
	return (!a[2] && a[3] == bpf_htonl(1)) ||
	       (a[2] == bpf_htonl(0xffff) && loop4(a[3]));
}

// Traffic that stays on the machine (the DNS stub, mostly) is left out, as
// for TCP. The other end is in the message, or in the socket if connected.
static __always_inline int stays_here(struct sock *sk, struct msghdr *msg)
{
	struct { __u16 family, port; __u32 v4_or_flow; __u32 v6[4]; } to = {};
	void *name = msg->msg_name;

	if (name && !bpf_probe_read_kernel(&to, 8, name)) {
		if (to.family == AF_INET)
			return loop4(to.v4_or_flow);
		if (to.family == AF_INET6 && !bpf_probe_read_kernel(&to, sizeof(to), name))
			return loop6(to.v6);
	}
	if (sk->__sk_common.skc_family == AF_INET6) {
		__u32 a[4];
		a[0] = sk->__sk_common.skc_v6_daddr.in6_u.u6_addr32[0];
		a[1] = sk->__sk_common.skc_v6_daddr.in6_u.u6_addr32[1];
		a[2] = sk->__sk_common.skc_v6_daddr.in6_u.u6_addr32[2];
		a[3] = sk->__sk_common.skc_v6_daddr.in6_u.u6_addr32[3];
		return loop6(a);
	}
	return loop4(sk->__sk_common.skc_daddr);
}

static __always_inline int count(__u64 *ctx, struct sock *sk, struct msghdr *msg)
{
	__u64 ret = 0, *sum;
	__u32 pid = bpf_get_current_pid_tgid() >> 32;

	if (bpf_get_func_ret(ctx, &ret) || (int)ret <= 0 || stays_here(sk, msg))
		return 0;
	ret = (__u32)ret;
	sum = bpf_map_lookup_elem(&bytes, &pid);
	if (sum)
		__sync_fetch_and_add(sum, ret);
	else
		bpf_map_update_elem(&bytes, &pid, &ret, BPF_ANY);
	return 0;
}

// (sk, msg, len)
SEC("fexit/udp_sendmsg")
int send4(__u64 *ctx)
{
	struct sock *sk = (void *)ctx[0];

	// IPv6 sockets hand IPv4 destinations on to here; send6 counts them
	if (sk->__sk_common.skc_family == AF_INET6)
		return 0;
	return count(ctx, sk, (void *)ctx[1]);
}

SEC("fexit/udpv6_sendmsg")
int send6(__u64 *ctx)
{
	return count(ctx, (void *)ctx[0], (void *)ctx[1]);
}

// (sk, msg, len, flags): looking ahead is not receiving, and the error queue
// returns what was sent
SEC("fexit/udp_recvmsg")
int recv4(__u64 *ctx)
{
	if (ctx[3] & (MSG_PEEK | MSG_ERRQUEUE))
		return 0;
	return count(ctx, (void *)ctx[0], (void *)ctx[1]);
}

SEC("fexit/udpv6_recvmsg")
int recv6(__u64 *ctx)
{
	if (ctx[3] & (MSG_PEEK | MSG_ERRQUEUE))
		return 0;
	return count(ctx, (void *)ctx[0], (void *)ctx[1]);
}

char LICENSE[] SEC("license") = "Dual MIT/GPL";
