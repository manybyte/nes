#include <nes/nmi.h>
#include <nes/nmi_jobs.h>
#include <nes/vbuf.h>
#include <nes/pal.h>
#include <nes/vram.h>

extern volatile uint8 job_executed, job_low[5], job_high[5], job_ids[5];
extern volatile uint8 reserve_jobs, queue_pal_dirty;
volatile uint8 result;

#define REQUIRE(test, code) do { if (!(test)) { result = code; for (;;) {} } } while (0)

void main(void)
{
    uint8 i, frame, value;
    REQUIRE(nmi_job_pending() == 0, 1);
    REQUIRE(!nmi_job_try_enqueue(2, 0), 2);
    for (i = 0; i < NMI_JOB_CAPACITY; ++i) {
        REQUIRE(nmi_job_try_enqueue(i & 1, 0x8200 + i), 3);
    }
    REQUIRE(nmi_job_pending() == NMI_JOB_CAPACITY, 4);
    REQUIRE(!nmi_job_try_enqueue(0, 0xffff), 5);
    REQUIRE(!nmi_job_try_enqueue(2, 0xffff), 6);
    REQUIRE(vbuf_try_put(0x23c0, 0x55), 7);
    pal_col(31, 0x21);
    frame = nmi_frames();
    while (nmi_frames() == frame) {}
    REQUIRE(!job_executed && nmi_job_pending() == 4, 8);
    reserve_jobs = 1;
    nmi_wait();
    REQUIRE(!job_executed && nmi_job_pending() == 4, 9);
    REQUIRE(vbuf_free() == VBUF_SIZE - 6 && queue_pal_dirty, 10);
    reserve_jobs = 0;
    nmi_wait();
    REQUIRE(job_executed == 1 && nmi_job_pending() == 3, 11);
    REQUIRE(vbuf_free() == VBUF_SIZE - 6 && queue_pal_dirty, 12);
    REQUIRE(nmi_job_try_enqueue(1, 0x9344), 13); /* ring wraps on fifth entry */
    reserve_jobs = 1;
    nmi_wait();
    REQUIRE(job_executed == 1 && nmi_job_pending() == 4, 14);
    reserve_jobs = 0;
    nmi_wait();
    REQUIRE(job_executed == 1 && nmi_job_pending() == 4, 15);
    REQUIRE(vbuf_free() == VBUF_SIZE && !queue_pal_dirty, 16);
    for (i = 1; i < 5; ++i) {
        nmi_wait();
        REQUIRE(job_executed == i + 1 && nmi_job_pending() == 4 - i, 17);
        nmi_wait();
        REQUIRE(job_executed == i + 1, 18);
    }
    REQUIRE(!nmi_job_pending(), 19);
    for (i = 0; i < 4; ++i) {
        REQUIRE(job_low[i] == i && job_high[i] == 0x82 && job_ids[i] == (i & 1), 20);
    }
    REQUIRE(job_low[4] == 0x44 && job_high[4] == 0x93 && job_ids[4] == 1, 21);
    /* Read the ordinary queue's physical nametable output. Rendering is off. */
    vram_addr(0x23c0);
    vram_read(&value, 1);
    REQUIRE(value == 0x55, 22);
    frame = nmi_frames();
    while (nmi_frames() == frame) {}
    REQUIRE(job_executed == 5, 23);
    result = 0x50;
    for (;;) {}
}
