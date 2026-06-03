typedef unsigned int  u32;
typedef unsigned char u8;

#define DISP_ADDR 0xE0000000u
#define LED_ADDR  0xF0000000u

static volatile u32* const DISP = (volatile u32*)DISP_ADDR;
static volatile u32* const LED  = (volatile u32*)LED_ADDR;

extern "C" void main_app();

extern "C" __attribute__((naked, section(".text.start")))
void _start() {
    asm volatile(
        ".option norvc\n"
        "lui sp, 0x1\n"        // sp = 0x1000, data RAM 顶部
        "call main_app\n"
        "1: jal x0, 1b\n"
    );
}

static void delay(unsigned int n) {
    for (volatile unsigned int i = 0; i < n; i++) {
        asm volatile("");
    }
}

static u32 pack_digits(u8 a[8]) {
    u32 v = 0;

    for (int i = 0; i < 8; i++) {
        v = (v << 4) | (a[i] & 0xF);
    }

    return v;
}

static void show(u8 a[8]) {
    *DISP = pack_digits(a);
}

extern "C" void main_app() {
    while (1) {
        u8 a[8];

        a[0] = 8;
        a[1] = 3;
        a[2] = 6;
        a[3] = 1;
        a[4] = 7;
        a[5] = 2;
        a[6] = 5;
        a[7] = 4;

        *LED = 0x0000;
        show(a);
        delay(1000000);

        for (int i = 0; i < 7; i++) {
            for (int j = 0; j < 7 - i; j++) {
                if (a[j] > a[j + 1]) {
                    u8 t = a[j];
                    a[j] = a[j + 1];
                    a[j + 1] = t;

                    show(a);
                    delay(1000000);
                }
            }
        }

        show(a);
        *LED = 0xFFFF;
        delay(3000000);
    }
}