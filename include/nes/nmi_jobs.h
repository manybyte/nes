#ifndef NES_NMI_JOBS_H
#define NES_NMI_JOBS_H
#include <nes/sys.h>

#define NMI_JOB_CAPACITY 4
#define NMI_JOB_HANDLER_MAX_CYCLES 256

/* Register handlers in one assembly nmi_jobs_begin/end table.
   Mainline only: true copies a 16-bit argument into the FIFO. False
   (invalid handler index or full queue) leaves all queued work unchanged. */
bool __fastcall__ nmi_job_try_enqueue(uint8 handler, uint16 argument);
uint8 __fastcall__ nmi_job_pending(void);
#endif
