build:
	#!/bin/bash
	set -euo pipefail
	mkdir -p build
	nasm -f bin -o build/boot.bin boot.asm
	nasm -f bin -o build/kernel.bin kernel/kernel.asm -Ikernel
	cat build/boot.bin build/kernel.bin > build/os.img
	truncate -s 64K build/os.img
	dd if=assets/help.txt of=build/os.img bs=512 seek=16 conv=notrunc &>/dev/null

run:
	#!/bin/bash
	qemu-system-i386 -drive file=build/os.img,format=raw,if=ide

inject software sector:
	#!/bin/bash
	set -euo pipefail
	mkdir -p build
	nasm -f bin -o build/user.bin software/{{software}}.asm
	dd if=build/user.bin of=build/os.img bs=512 seek={{sector}} conv=notrunc

clean:
    rm -rf build/
