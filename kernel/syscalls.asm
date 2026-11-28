syscall_exit:
	mov ah, 0x0F
	int 0x10
	cmp al, 3
	jz .skip_reset_mode
	xor bx, bx
	call syscall_change_mode
.skip_reset_mode:
	mov sp, [kernel_sp]
	popf
	popad
	jmp kernel_shell


syscall_write_string:
	mov si, bx
	mov bx, 0x0007
.start:
	lodsb
	test al, al
	jz .done
	mov ah, 0x0E
	int 0x10
	jmp .start
.done:
	xor ax, ax
	ret


syscall_read_sector:
	mov [disk_packet + 2], cx
	mov [disk_packet + 4], dx
	mov [disk_packet + 8], bx
	mov ah, 0x42
	mov si, disk_packet
	mov dl, [boot_drive]
	int 0x13
	setc al
	movzx ax, al
	ret


syscall_write_sector:
	mov [disk_packet + 2], cx
	mov [disk_packet + 4], dx
	mov [disk_packet + 8], bx
	mov ax, 0x4300
	mov si, disk_packet
	mov dl, [boot_drive]
	int 0x13
	setc al
	movzx ax, al
	ret


syscall_read_string:
	test cx, cx
	jz .exit_zero
	dec cx
	mov di, bx
	xor dx, dx
.read_loop:
	xor ax, ax
	int 0x16
	cmp al, 13
	jz .enter
	cmp al, 8
	jz .backspace
	cmp al, 32
	jb .read_loop
	test cx, cx
	jz .read_loop
	stosb
	dec cx
	inc dx
	mov ah, 0x0E
	mov bx, 0x0007
	int 0x10
	jmp .read_loop
.backspace:
	test dx, dx
	jz .read_loop
	dec di
	dec dx
	inc cx 
	mov ah, 0x0E
	mov bx, 0x0007
	mov al, 8
	int 0x10
	mov al, 32
	int 0x10
	mov al, 8
	int 0x10
	jmp .read_loop
.enter:
	mov ah, 0x0E
	mov bx, 0x0007
	mov al, 10
	int 0x10
.done:
	mov byte [di], 0
	mov ax, dx
	ret
.exit_zero:
	xor ax, ax
	ret


syscall_read_char:
	xor ah, ah
	int 0x16
	ret


syscall_write_char:
	mov al, bl
	mov ah, 0x0E
	mov bx, 0x0007
	int 0x10
	xor ax, ax
	ret


syscall_change_mode:
	cmp bx, 0
	jz .mode_text
	cmp bx, 1
	jz .mode_320x200
	mov ax, 1
	ret
.mode_text:
	mov bx, 0xB800
	mov ax, 0x0003
	jmp .done
.mode_320x200:
	mov bx, 0xA000
	mov ax, 0x0013
.done:
	mov gs, bx
	int 0x10
	xor ax, ax
	ret


syscall_sleep:
	test bx, bx
	jz .done
	mov ah, 0x86
	movzx ebx, bx
	imul ebx, ebx, 1000
	mov dx, bx
	shr ebx, 16
	mov cx, bx
	int 0x15
.done:
	xor ax, ax
	ret


syscall_print_quick:
	mov edx, ebx
	mov cx, 4
	mov bx, 0x0007
.start:
	mov al, dl
	test al, al
	jz .done
	mov ah, 0x0E
	int 0x10
	shr edx, 8
	loop .start
.done:
	xor ax, ax
	ret


syscall_handler:
	cld
	pushad
	mov bp, sp
	sti
	cmp ax, 10
	jae .invalid
	push bx
	mov bx, ax
	shl bx, 1
	mov ax, [syscall_table + bx]
	pop bx
	call ax
	mov [bp + 28], ax
	jmp .done
.invalid:
	mov word [bp + 28], 0xFFFF
.done:
	mov word [bp + 30], 0
	popad
	iret


syscall_table:
	dw syscall_exit
	dw syscall_write_string
	dw syscall_read_sector
	dw syscall_write_sector
	dw syscall_read_string
	dw syscall_write_char
	dw syscall_read_char
	dw syscall_change_mode
	dw syscall_sleep
	dw syscall_print_quick
