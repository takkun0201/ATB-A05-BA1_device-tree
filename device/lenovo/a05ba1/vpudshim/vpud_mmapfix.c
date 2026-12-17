/*
 * LD_PRELOAD shim for the stock vpud.mt8365.
 *
 * libvcodec_utility.so (eHalInit) maps the VENC register window
 * (/dev/vcu offset 0x71000000) with a length of only 0x1000, but
 * libvcodecdrv.so (H264_SeqLvlMMRSetting) writes VENC+0x1078 when the
 * encoder is not in GCE mode.  Enlarge that mapping to the full 0x10000
 * VENC window (the size the vcu node declares) so the write lands on the
 * hardware register instead of faulting.
 */
#include <stdint.h>
#include <sys/mman.h>
#include <sys/syscall.h>
#include <unistd.h>

void *mmap64(void *, size_t, int, int, int, int64_t);

#define VENC_PGOFF   0x71000000L
#define VENC_MAP_LEN 0x10000UL

static void *venc_addr[8];

static void *real_mmap(void *a, size_t l, int p, int f, int fd, int64_t o)
{
	return (void *)syscall(__NR_mmap, a, l, p, f, fd, o);
}

static void *do_mmap(void *addr, size_t len, int prot, int flags, int fd, int64_t off)
{
	if (off == VENC_PGOFF && len < VENC_MAP_LEN && fd >= 0) {
		void *r = real_mmap(addr, VENC_MAP_LEN, prot, flags, fd, off);
		if (r != MAP_FAILED) {
			for (int i = 0; i < 8; i++)
				if (!venc_addr[i]) { venc_addr[i] = r; break; }
			return r;
		}
	}
	return real_mmap(addr, len, prot, flags, fd, off);
}

void *mmap(void *addr, size_t len, int prot, int flags, int fd, off_t off)
{
	return do_mmap(addr, len, prot, flags, fd, off);
}

void *mmap64(void *addr, size_t len, int prot, int flags, int fd, int64_t off)
{
	return do_mmap(addr, len, prot, flags, fd, off);
}

int munmap(void *addr, size_t len)
{
	for (int i = 0; i < 8; i++)
		if (addr && venc_addr[i] == addr) {
			venc_addr[i] = 0;
			len = VENC_MAP_LEN;
			break;
		}
	return syscall(__NR_munmap, addr, len);
}
