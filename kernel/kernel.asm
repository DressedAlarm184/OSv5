org 0
bits 16

mov [boot_drive], dl

cli

mov word [fs:0x80 * 4], syscall_handler
mov word [fs:0x80 * 4 + 2], cs

mov ax, [fs:0x0040]
mov [old_int10_off], ax
mov ax, [fs:0x0042]
mov [old_int10_seg], ax
mov word [fs:0x0040], int10_handler
mov [fs:0x0042], cs

sti

mov eax, cr0
and eax, ~(1 << 2)
or  eax,  (1 << 5)
mov cr0, eax

mov ax, 7
xor bx, bx
int 0x80

mov ax, 1
mov bx, welcome_msg
int 0x80

%include "commands.asm"
%include "syscalls.asm"

int10_handler:
	cmp ax, 0x0E0A
	jne .pass_through
	push ax
	mov al, 0x0D
	pushf
	call far [cs:old_int10_off]
	pop ax
.pass_through:
	jmp far [cs:old_int10_off]


; --- PROGRAM RUNNER ---

execute_program:
	pushad
	pushf

	xor eax, eax
	movzx ebx, bx
	xor ecx, ecx
	xor edx, edx
	xor esi, esi
	xor edi, edi
	xor ebp, ebp

	push word 0x0202
	popf

	mov [kernel_sp], sp
	fninit
	jmp 0x4000


; --- DATA SECTION ---

align 4
disk_packet:
	db 0x10
	db 0
	dw 0
	dw 0
	dw 0x1000
	dq 0

kernel_sp dw 0
boot_drive db 0
halt_msg db "System halted!", 10, 0
shell_prompt db "> ", 0
disk_err_msg db "Disk error!", 10, 0
sector_zeroed_msg db "Sector has been zeroed!", 10, 0

unknown_cmd_msg db "Unknown command!", 10, 0
bad_argument_msg db "Invalid command argument!", 10, 0
incorrect_arg_count_msg db "Incorrect argument count!", 10, 0

old_int10_off dw 0
old_int10_seg dw 0

help_document:
	db " * help  - show this very help message", 10
	db " * optic - basic disk sector editor", 10
	db " * exec  - exec software located on the disk", 10
	db " * clear - wipe the screen clean", 10
	db " * halt  - shut down or halt the machine", 10
	db 0

welcome_msg:
	db "Welcome to DressedAlarm184's operating system!", 10
	db "Use the 'help' command for a list of available commands.", 10
	db 10
	db 0
