# 直接写二进制机器码（从在线汇编器获取）
insts = [
    ("lw   x1,0(x0)", 0x00002083),  # x1 = mem[0] = 0（未初始化）
    ("addi x2,x1,5",  0x00508113),  # x2 = x1 + 5，触发 load-use stall
    ("addi x3,x0,10", 0x00A00193),  # x3 = 10
    ("sw   x3,0(x0)", 0x00302023),  # mem[0] = 10
    ("lw   x1,0(x0)", 0x00002083),  # x1 = mem[0] = 10
    ("addi x2,x1,5",  0x00508113),  # x2 = x1 + 5 = 15，再次触发 stall
]
with open("sim/test.hex", "w") as f:
    for name, code in insts:
        f.write(f"{code:08X}  // {name}\n")
        
print("生成完成")
