# 直接写二进制机器码（从在线汇编器获取）
insts = [
    ("addi x1,x0,10",  0x00A00093),  # x1=10
    ("addi x2,x0,3",   0x00300113),  # x2=3
    ("add  x3,x1,x2",  0x002081B3),  # x3=13  ← EX-EX forwarding
    ("sub  x4,x3,x2",  0x40218233), # x4=10  ← EX-MEM forwarding
    ("sw   x3,0(x0)",  0x00302023),  # mem[0]=13
    ("lw   x5,0(x0)",  0x00002283),  # x5=13
    ("addi x5,x5,1",   0x00128293),  # x5=14  ← load-use stall
    ("addi x6,x0,13",  0x00D00313),  # x6=13
    ("beq  x5,x6,+8",  0x00628463),  # x5!=x6(14!=13)，不跳转
    ("addi x7,x0,99",  0x06300393),  # x7=99  ← 不跳转，执行这条
    ("addi x8,x0,55",  0x03700413),  # x8=55
]
with open("sim/test.hex", "w") as f:
    for name, code in insts:
        f.write(f"{code:08X}  // {name}\n")
        
print("生成完成")
