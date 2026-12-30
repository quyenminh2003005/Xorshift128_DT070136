#include "xil_io.h"
#include "xil_printf.h"
#include "xparameters.h"

#define RNG_CTRL     0x00U
#define RNG_DATA     0x08U
#define RNG_RESTART  0x02U
#define RNG_STEP     0x04U
#define RNG_SEED_W   0x05491333U

/* Same base address as the Vivado Address Editor. */
#ifndef XPAR_XORSHIFT_AXI_0_BASEADDR
#define XPAR_XORSHIFT_AXI_0_BASEADDR 0x44A00000U
#endif
#define RNG_BASE XPAR_XORSHIFT_AXI_0_BASEADDR

int main(void)
{
    static const u32 expected[] = {
        0xDCA345EAU, 0x1B5116E6U, 0x951049AAU, 0xD88D00B0U,
        0x1EC7825EU, 0x8DB24146U, 0x9AF81443U, 0x2AC00F2CU
    };
    unsigned int errors = 0U;

    for (unsigned int pass = 1U; pass <= 2U; ++pass) {
        Xil_Out32(RNG_BASE + RNG_CTRL, RNG_RESTART);
        if (Xil_In32(RNG_BASE + RNG_DATA) != RNG_SEED_W) {
            xil_printf("Seed mismatch\r\n");
            ++errors;
        }

        for (unsigned int i = 0U; i < sizeof(expected) / sizeof(expected[0]); ++i) {
            Xil_Out32(RNG_BASE + RNG_CTRL, RNG_STEP);
            const u32 actual = Xil_In32(RNG_BASE + RNG_DATA);
            const int correct = actual == expected[i];
            xil_printf("Run %d  sample %d  got %08x  expected %08x  %s\r\n",
                       pass, i + 1U, actual, expected[i], correct ? "OK" : "FAIL");
            if (!correct)
                ++errors;
        }
    }
    xil_printf("Xorshift128 %s, errors = %d\r\n", errors == 0U ? "PASS" : "FAIL", errors);
    return errors != 0U;
}
