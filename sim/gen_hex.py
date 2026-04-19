# 直接写二进制机器码（从在线汇编器获取）
insts = [
    ("addi x1,x0,5",  0x00500093),  # x1=5
    ("addi x2,x0,3",  0x00300113),  # x2=3
    ("add  x3,x1,x2", 0x002081B3),  # x3=8
    ("sub  x4,x1,x2", 0x40208233),  # x4=2
    ("and  x5,x1,x2", 0x0020F2B3),  # x5=1
    ("or   x6,x1,x2", 0x0020E333),  # x6=7
    ("sw   x3,0(x0)", 0x00302023),  # mem[0]=8
    ("lw   x7,0(x0)", 0x00002383),  # x7=8
]
with open("sim/test.hex", "w") as f:
    for name, code in insts:
        f.write(f"{code:08X}  // {name}\n")
        
print("生成完成")
