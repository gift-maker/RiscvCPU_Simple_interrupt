typedef unsigned int  u32;
typedef unsigned char u8;

#define DISP_ADDR 0xE0000000u
#define LED_ADDR  0xF0000000u

static volatile u32* const DISP = (volatile u32*)DISP_ADDR;
static volatile u32* const LED  = (volatile u32*)LED_ADDR;

static const u32 BTN_ENTER_MASK = 1u << 16;  // BTN[0]
static const u32 BTN_START_MASK = 1u << 20;  // BTN[4]
static const u32 DEBOUNCE_DELAY = 200000u;
static const u32 SORT_DELAY     = 5000000u;

extern "C" void cover_37();
extern "C" void main_app();

extern "C" __attribute__((naked, section(".text.start")))
void _start() {
    asm volatile(
        ".option norvc\n"
        "lui sp, 0x1\n"
        "call cover_37\n"
        "call main_app\n"
        "1: jal x0, 1b\n"
    );
}

extern "C" __attribute__((naked, noinline, used))
void cover_37() {
    asm volatile(
        ".option norvc\n"

        // U-type
        "lui   x5, 0x12345\n"
        "auipc x6, 0\n"

        // I-type arithmetic and shifts
        "addi  x7,  x0, 1\n"
        "addi  x8,  x0, 2\n"
        "slti  x9,  x7, 2\n"
        "sltiu x10, x7, 2\n"
        "xori  x11, x7, 0x55\n"
        "ori   x12, x7, 0x20\n"
        "andi  x13, x12, 0xff\n"
        "slli  x14, x7, 3\n"
        "srli  x15, x14, 1\n"
        "addi  x16, x0, -8\n"
        "srai  x17, x16, 1\n"

        // R-type arithmetic and logic
        "add  x18, x7,  x8\n"
        "sub  x19, x8,  x7\n"
        "sll  x20, x7,  x8\n"
        "slt  x21, x7,  x8\n"
        "sltu x22, x7,  x8\n"
        "xor  x23, x7,  x8\n"
        "srl  x24, x20, x8\n"
        "sra  x25, x16, x8\n"
        "or   x26, x7,  x8\n"
        "and  x27, x7,  x8\n"

        // Stores and loads
        "addi x28, x0, 0\n"
        "addi x29, x0, -1\n"
        "sw   x29, 0(x28)\n"
        "lw   x30, 0(x28)\n"
        "sb   x29, 4(x28)\n"
        "lb   x30, 4(x28)\n"
        "lbu  x30, 4(x28)\n"
        "sh   x29, 8(x28)\n"
        "lh   x30, 8(x28)\n"
        "lhu  x30, 8(x28)\n"

        // Branches
        "beq  x7, x7, 1f\n"
        "addi x0, x0, 0\n"
        "1:\n"
        "bne  x7, x8, 2f\n"
        "addi x0, x0, 0\n"
        "2:\n"
        "blt  x7, x8, 3f\n"
        "addi x0, x0, 0\n"
        "3:\n"
        "bge  x8, x7, 4f\n"
        "addi x0, x0, 0\n"
        "4:\n"
        "bltu x7, x8, 5f\n"
        "addi x0, x0, 0\n"
        "5:\n"
        "bgeu x8, x7, 6f\n"
        "addi x0, x0, 0\n"
        "6:\n"

        // Jumps
        "jal  x29, 7f\n"
        "8:\n"
        "jalr x0, 0(ra)\n"
        "7:\n"
        "jalr x30, 0(x29)\n"
    );
}

static void delay(unsigned int n) {
    for (volatile unsigned int i = 0; i < n; i++) {
        asm volatile("");
    }
}

static u32 read_panel() {
    return *DISP;
}

static u8 read_digit() {
    return (read_panel() >> 8) & 0xF;
}

static void wait_button(u32 mask) {
    while ((read_panel() & mask) == 0) {
    }

    delay(DEBOUNCE_DELAY);

    while ((read_panel() & mask) != 0) {
    }

    delay(DEBOUNCE_DELAY);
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
    u8 a[8];

    *LED = 0x0000;

    for (int i = 0; i < 8; i++) {
        a[i] = 0;
    }

    show(a);

    for (int count = 0; count < 8; count++) {
        wait_button(BTN_ENTER_MASK);
        a[7 - count] = read_digit();
        show(a);
    }

    wait_button(BTN_START_MASK);

    for (int i = 0; i < 7; i++) {
        for (int j = 0; j < 7 - i; j++) {
            if (a[j] > a[j + 1]) {
                u8 t = a[j];
                a[j] = a[j + 1];
                a[j + 1] = t;

                show(a);
                delay(SORT_DELAY);
            }
        }
    }

    show(a);
    *LED = 0xFFFF;

    while (1) {
    }
}
