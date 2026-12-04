.intel_syntax noprefix
.code16
.arch i386
.text

# DOSBox text mode, 80 columns by 25 rows, two bytes per cell.
.equ ticks, 0x046c
.equ row, 160
.equ ship_left, 23 * row
.equ ship_right, ship_left + 158
.equ formation_right, 130

    mov ax, 3
    int 0x10
    push 0xb800
    pop es
    push 0
    pop ds
    cld
    mov bp, ship_left + 80
    mov bx, 2 * row
    mov cx, 0x0200              # CH = horizontal step, CL = horizontal offset.
    mov dx, 0xffff              # One bit for each enemy, top row first.
    xor si, si                  # Bullet offset, or zero when there is no shot.

frame:
    mov al, byte ptr [ticks]
wait_tick:
    cmp al, byte ptr [ticks]
    je wait_tick

    # Move the formation once every four BIOS ticks.
    test al, 3
    jnz keyboard
    add cl, ch
    movsx ax, ch
    add bx, ax
    test cl, cl
    jz descend
    cmp cl, formation_right
    jne keyboard
descend:
    neg ch
    add bx, row
    cmp bx, 22 * row
    jae result

keyboard:
    mov ah, 1
    int 0x16
    jz advance_shot
    xor ah, ah
    int 0x16
    cmp al, 27
    je exit
    cmp ah, 0x4b
    je left
    cmp ah, 0x4d
    je right
    or al, 0x20
    cmp al, 'a'
    je left
    cmp al, 'd'
    je right
    cmp al, ' '
    jne advance_shot
    test si, si
    jnz advance_shot
    mov si, bp
    jmp advance_shot
left:
    cmp bp, ship_left
    je advance_shot
    dec bp
    dec bp
    jmp advance_shot
right:
    cmp bp, ship_right
    je advance_shot
    inc bp
    inc bp

advance_shot:
    sub si, row
    jae draw
    xor si, si

draw:
    push cx
    xor di, di
    mov ax, 0x0720
    mov cx, 2000
    rep stosw
    mov di, bx
    mov cl, 16
enemy:
    ror dx, 1
    jnc next_enemy
    cmp si, di
    jne draw_enemy
    and dh, 0x7f                # Clear the bit just rotated into bit 15.
    xor si, si
    jmp next_enemy
draw_enemy:
    mov word ptr es:[di], 0x0a4d
next_enemy:
    add di, 4
    cmp cl, 9
    jne continue_row
    add di, row - 8 * 4
continue_row:
    loop enemy
    pop cx
    test dx, dx
    jz result
    mov word ptr es:[bp], 0x0b5e
    test si, si
    jz next_frame
    mov word ptr es:[si], 0x0e7c
next_frame:
    jmp frame

result:
    mov di, 76
    test dx, dx
    jz won
    mov ax, 0x0c4c
    stosw
    mov al, 'O'
    stosw
    mov al, 'S'
    stosw
    mov al, 'E'
    jmp show_result
won:
    mov ax, 0x0a57
    stosw
    mov al, 'I'
    stosw
    mov al, 'N'
show_result:
    stosw
    xor ah, ah
    int 0x16
exit:
    int 0x20
