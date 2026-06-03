import sys

bin_path = sys.argv[1]
coe_path = sys.argv[2]

data = bytearray(open(bin_path, "rb").read())

while len(data) % 4:
    data.append(0)

words = []

for i in range(0, len(data), 4):
    words.append(int.from_bytes(data[i:i+4], "little"))

with open(coe_path, "w") as f:
    f.write("memory_initialization_radix=16;\n")
    f.write("memory_initialization_vector=\n")

    for i, w in enumerate(words):
        end = ";" if i == len(words) - 1 else ","
        f.write(f"{w:08x}{end}\n")