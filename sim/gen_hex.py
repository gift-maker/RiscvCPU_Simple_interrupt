# 直接写二进制机器码（从在线汇编器获取）
insts = [
    ("addi x1,x0,5",   0x00500093),
    ("addi x2,x0,3",   0x00300113),
    ("add  x3,x1,x2",  0x002081B3),
    ("sub  x4,x1,x2",  0x40208233),
    ("and  x5,x1,x2",  0x0020F2B3),
    ("or   x6,x1,x2",  0x0020E333),
    ("xor  x7,x1,x2",  0x0020C3B3),
    ("sll  x8,x1,x2",  0x00209433),
    ("srl  x9,x1,x2",  0x002054B3),
    ("slt  x10,x2,x1", 0x00112533),
    ("sw   x3,0(x0)",  0x00302023),
    ("lw   x11,0(x0)", 0x00002583),
    ("lui  x12,0x1",   0x00001637),   # 原来是 0x000010B7
]

with open("sim/test.hex", "w") as f:
    for name, code in insts:
        f.write(f"{code:08X}  // {name}\n")
        
print("生成完成")
