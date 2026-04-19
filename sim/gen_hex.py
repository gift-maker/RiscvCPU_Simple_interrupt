# 直接写二进制机器码（从在线汇编器获取）
insts = [
    ("addi x1,x0,5",   0x00500093),  # x1=5
    ("addi x2,x0,5",   0x00500113),  # x2=5
    ("addi x3,x0,1",   0x00100193),  # x3=1 (跳转成立时写入)
    ("beq  x1,x2,+8",  0x00208463),  # x1==x2 → 跳过下一条
    ("addi x3,x0,99",  0x06300193),  # 这条应该被跳过
    ("addi x4,x0,7",   0x00700213),  # x4=7（跳转后执行这里）
]

with open("sim/test.hex", "w") as f:
    for name, code in insts:
        f.write(f"{code:08X}  // {name}\n")
        
print("生成完成")
