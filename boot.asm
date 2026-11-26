org 0x7C00
bits 16

jmp 0x0000:start

start:
	cli
	mov ax, cs
	mov ds, ax
	mov es, ax
	mov ss, ax
	mov sp, 0x7C00
	sti

	cld

	cmp dl, 0x80
	jb .floppy_err

	mov si, loading_msg
	call print

	mov ah, 0x42
	mov si, disk_packet
	int 0x13
	jc .disk_err

	cli
	mov ax, 0x1000
	mov ds, ax
	mov es, ax
	mov ss, ax
	xor sp, sp
	xor ax, ax
	mov fs, ax
	sti
	jmp 0x1000:0x0000

.disk_err:
	mov si, disk_err_msg
	call print

	jmp .halt

.floppy_err:
	mov si, floppy_msg
	call print

.halt:
	cli
	hlt
	jmp $

print:
	mov bx, 0x0007
.start:
	lodsb
	test al, al
	jz .done
	mov ah, 0x0E
	int 0x10
	jmp .start
.done:
	ret

loading_msg db "Loading kernel...", 13, 10, 0
disk_err_msg db "Disk error!", 13, 10, 0
floppy_msg db "Cannot boot via floppy disk!", 13, 10, 0

align 4
disk_packet:
	db 0x10
	db 0
	dw 15
	dw 0x0000
	dw 0x1000
	dq 1

times 510 - ($ - $$) db 0
dw 0xAA55
