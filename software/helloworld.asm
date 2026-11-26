org 0x4000
bits 16

mov ax, 1
mov bx, hello
int 0x80

xor ax, ax
int 0x80

hello db "Hello, World!", 13, 10, 0
