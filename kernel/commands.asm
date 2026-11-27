kernel_shell:
	mov ax, 1
	mov bx, shell_prompt
	int 0x80

	mov ax, 4
	mov bx, input_buffer
	mov cx, 64
	int 0x80

	test ax, ax
	jz kernel_shell

	mov si, input_buffer
	call scan_for_spaces
	mov si, input_buffer
	mov bx, command_table
.loop:
	cmp word [bx], 0
	je .not_found
	mov di, [bx]
	call streq
	jnc .found
	mov si, input_buffer
	add bx, 5
	jmp .loop
.found:
	inc cl
	cmp cl, [bx + 4]
	jnz .invalid_count
	jmp word [bx + 2]
	ret
.not_found:
	mov ax, 1
	mov bx, unknown_cmd_msg
	int 0x80
	jmp kernel_shell
.invalid_count:
	mov ax, 1
	mov bx, incorrect_arg_count_msg
	int 0x80
	jmp kernel_shell


parse_number:
	xor bx, bx
	xor cx, cx
.start:
	lodsb
	test al, al
	jz .done
	cmp al, '0'
	jb .invalid
	cmp al, '9'
	ja .invalid
	sub al, '0'
	movzx ax, al
	imul bx, bx, 10
	add bx, ax
	inc cx
	jmp .start
.invalid:
	stc
	ret
.done:
	test cx, cx
	jz .invalid
	clc
	ret


scan_for_spaces:
	mov cx, 0
.start:
	lodsb
	test al, al
	jz .done
	cmp al, 32
	jnz .start
	mov byte [si - 1], 0
	inc cx
	jmp .start
.done:
	ret


streq:
	lodsb
	scasb
	jnz .not_equal
	test al, al
	jnz streq
.equal:
	clc
	ret
.not_equal:
	stc
	ret


command_disk_error:
	mov ax, 1
	mov bx, disk_err_msg
	int 0x80
	jmp kernel_shell


command_bad_argument:
	mov ax, 1
	mov bx, bad_argument_msg
	int 0x80
	jmp kernel_shell



builtin_run:
	call parse_number
	jc command_bad_argument
	mov di, bx
	call parse_number
	jc command_bad_argument
	test bx, bx
	jz command_bad_argument
	cmp bx, 40
	ja command_bad_argument

	push di
	push bx

	cld
	xor eax, eax
	mov cx, 5120
	mov di, 0x4000
	rep stosd

	pop cx
	pop bx
	mov dx, 0x4000
	mov ax, 2
	int 0x80

	test ax, ax
	jnz command_disk_error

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



builtin_halt:
	mov dx, 0x604
	mov ax, 0x2000
	out dx, ax

	mov ax, 1
	mov bx, halt_msg
	int 0x80

.halt:
	cli
	hlt
	jmp .halt



builtin_clear:
	mov ax, 7
	xor bx, bx
	int 0x80
	jmp kernel_shell



builtin_help:
	mov ax, 1
	mov bx, help_document
	int 0x80
	jmp kernel_shell



builtin_optic:
	call parse_number
	jc command_bad_argument
	mov di, bx
	cmp byte [si + 1], 0
	jnz command_bad_argument

	push di
	xor eax, eax
	mov cx, 150
	mov di, 0x4000
	rep stosd
	pop di

	cmp byte [si], 'v'
	jz .view_mode
	cmp byte [si], 'e'
	jz .edit_mode
	cmp byte [si], 'z'
	jz .save_buffer

	jmp command_bad_argument

.view_mode:
	mov ax, 2
	mov bx, di
	mov cx, 1
	mov dx, 0x4000
	int 0x80
	test ax, ax
	jnz command_disk_error

	mov ax, 1
	mov bx, 0x4000
	int 0x80

	jmp kernel_shell
.edit_mode:
	push di
	xor di, di
.edit_loop:
	mov ax, 4
	lea bx, [0x4000 + di]
	mov cx, 73
	int 0x80
	add di, ax

	cmp ax, 1
	jz .check_for_end
.not_termination_char:
	cmp di, 512
	jae .edit_loop_done

	mov byte [0x4000 + di], 13
	inc di
	mov byte [0x4000 + di], 10
	inc di

	cmp di, 512
	jb .edit_loop
	jmp .edit_loop_done
.check_for_end:
	cmp byte [0x4000 + di - 1], '.'
	jnz .not_termination_char
	mov byte [0x4000 + di - 1], 0
.edit_loop_done:
	pop di

.save_buffer:
	mov ax, 3
	mov bx, di
	mov cx, 1
	mov dx, 0x4000
	int 0x80
	test ax, ax
	jnz command_disk_error

	cmp byte [si], 'z'
	jnz kernel_shell

	mov ax, 1
	mov bx, sector_zeroed_msg
	int 0x80

	jmp kernel_shell



cmd_help db "help", 0
cmd_optic db "optic", 0
cmd_run db "run", 0
cmd_clear db "clear", 0
cmd_halt db "halt", 0

command_table:
	dw cmd_run
	dw builtin_run
	db 3
	dw cmd_halt
	dw builtin_halt
	db 1
	dw cmd_clear
	dw builtin_clear
	db 1
	dw cmd_help
	dw builtin_help
	db 1
	dw cmd_optic
	dw builtin_optic
	db 3
	dw 0
