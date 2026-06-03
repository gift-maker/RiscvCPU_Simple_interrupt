ENTRY(_start)

SECTIONS
{
    . = 0x00000000;

    .text : {
        KEEP(*(.text.start))
        *(.text*)
    }

    .rodata : {
        *(.rodata*)
    }

    .data : {
        *(.sdata*)
        *(.data*)
    }

    .bss : {
        *(.sbss*)
        *(.bss*)
        *(COMMON)
    }
}
