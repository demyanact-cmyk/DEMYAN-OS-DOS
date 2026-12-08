[org 0x7c00]
[bits 16]

; === СЕКТОР 1: ЗАГРУЗЧИК ===
start:
    cli
    xor ax, ax
    mov ds, ax
    mov es, ax
    mov ss, ax
    mov sp, 0x7C00
    sti
    cld

    mov [boot_drive], dl

    ; Загружаем ядро (20 секторов) в память по адресу 0x7E00
    mov ah, 0x02
    mov al, 20
    mov ch, 0
    mov cl, 2
    mov dh, 0
    mov dl, [boot_drive]
    mov bx, 0x7E00
    int 0x13

    jmp 0x0000:kernel_start

boot_drive db 0

times 510-($-$$) db 0
dw 0xAA55

; === СЕКТОРЫ 2-21: ЯДРО DEMYAN•OS + DOSk + DOSZsh + DOSinder + DOSCalc + DOSSnake ===
kernel_start:
    mov ax, 0x0003
    int 0x10
    mov ah, 0x01
    mov cx, 0x2607
    int 0x10

    mov ax, 0xB800
    mov es, ax

    ; --- ЭКРАН ЗАПУСКА ---
    mov di, (8 * 80 + 35) * 2
    mov si, title1
    mov ah, 0x0E
    call vga_print

    mov di, (9 * 80 + 38) * 2
    mov si, title2
    mov ah, 0x0F
    call vga_print

    mov di, (11 * 80 + 27) * 2
    mov si, welcome
    mov ah, 0x0F
    call vga_print

    mov di, (14 * 80 + 39) * 2
    mov si, smile
    mov ah, 0x0E
    call vga_print

    mov di, (22 * 80 + 24) * 2
    mov si, hint
    mov ah, 0x0F
    call vga_print

    xor ax, ax
    int 0x16

; === РАБОЧИЙ СТОЛ: DOSk (Стиль macOS Dock) ===
dosk_start:
    mov ax, 0x0003
    int 0x10
    mov ah, 0x01
    mov cx, 0x2607
    int 0x10

    ; Отключаем мигание фона для яркого золотого (0xE0)
    mov ax, 0x1003
    xor bx, bx
    int 0x10

    mov ax, 0xB800
    mov es, ax

dosk_draw:
    ; Верхняя золотая панель (Menu Bar, строка 0)
    xor di, di
    mov ax, 0xE020
    mov cx, 80
    rep stosw
    mov di, 2
    mov si, dk_top_bar
    mov ah, 0xE0
    call vga_print

    ; Рисуем живые часы ЧЧ:ММ:СС
    call draw_clock

    ; Обои рабочего стола по центру
    mov di, (8 * 80 + 35) * 2
    mov si, title1
    mov ah, 0x0E
    call vga_print

    mov di, (10 * 80 + 34) * 2
    mov si, dk_wall_sub
    mov ah, 0x08
    call vga_print

    mov di, (12 * 80 + 38) * 2
    mov si, smile
    mov ah, 0x0E
    call vga_print

    ; --- НИЖНИЙ DOCK (строки 20..23, колонки 2..77) ---
    mov di, (20 * 80 + 2) * 2
    mov word [es:di], 0x0EC9
    add di, 2
    mov ax, 0x0ECD
    mov cx, 74
    rep stosw
    mov word [es:di], 0x0EBB

    mov di, (21 * 80 + 2) * 2
    mov word [es:di], 0x0EBA
    add di, 2
    mov ax, 0x0F20
    mov cx, 74
    rep stosw
    mov word [es:di], 0x0EBA

    mov di, (22 * 80 + 2) * 2
    mov word [es:di], 0x0EBA
    add di, 2
    mov ax, 0x0F20
    mov cx, 74
    rep stosw
    mov word [es:di], 0x0EBA

    mov di, (23 * 80 + 2) * 2
    mov word [es:di], 0x0EC8
    add di, 2
    mov ax, 0x0ECD
    mov cx, 74
    rep stosw
    mov word [es:di], 0x0EBC

    ; Отрисовка 6 иконок в Доке (строка 21) + точка-индикатор (строка 22)
    xor bx, bx
.dk_dock_loop:
    ; Колонка = 4 + bx * 12
    mov ax, bx
    mov dx, 12
    mul dx
    add ax, 4
    push ax

    add ax, 21 * 80
    shl ax, 1
    mov di, ax

    mov ah, 0x0F
    cmp bl, [dosk_sel]
    jne .dk_not_sel
    mov ah, 0xE0
.dk_not_sel:
    push bx
    shl bx, 1
    mov si, [dk_items + bx]
    call vga_print
    pop bx

    pop ax
    cmp bl, [dosk_sel]
    jne .dk_next_icon
    add ax, 6
    add ax, 22 * 80
    shl ax, 1
    mov di, ax
    mov word [es:di], 0x0E07

.dk_next_icon:
    inc bx
    cmp bx, 6
    jb .dk_dock_loop

    ; Подсказка в самом низу (строка 24)
    mov di, (24 * 80 + 13) * 2
    mov si, dk_bot_bar
    mov ah, 0x08
    call vga_print

dosk_input:
    call draw_clock
    mov ah, 0x01
    int 0x16
    jnz .dk_key
    hlt
    jmp dosk_input

.dk_key:
    xor ax, ax
    int 0x16
    cmp ah, 0x4B            ; Стрелка влево
    je .dk_left
    cmp ah, 0x4D            ; Стрелка вправо
    je .dk_right
    cmp al, 13              ; Enter
    je .dk_launch
    cmp al, '1'
    je doszsh_init
    cmp al, '2'
    je dosinder_start
    cmp al, '3'
    je doscalc_start
    cmp al, '4'
    je dossnake_start
    cmp al, '5'
    je .dk_reboot
    cmp al, '6'
    je dos_bad
    jmp dosk_input

.dk_left:
    cmp byte [dosk_sel], 0
    je dosk_input
    dec byte [dosk_sel]
    jmp dosk_draw

.dk_right:
    cmp byte [dosk_sel], 5
    jae dosk_input
    inc byte [dosk_sel]
    jmp dosk_draw

.dk_launch:
    cmp byte [dosk_sel], 0
    je doszsh_init
    cmp byte [dosk_sel], 1
    je dosinder_start
    cmp byte [dosk_sel], 2
    je doscalc_start
    cmp byte [dosk_sel], 3
    je dossnake_start
    cmp byte [dosk_sel], 4
    je .dk_reboot
    jmp dos_bad

.dk_reboot:
    jmp 0xFFFF:0x0000

; === ЖИВЫЕ ЧАСЫ В ВЕРХНЕЙ ПАНЕЛИ (ЧЧ:ММ:СС) ===
draw_clock:
    mov ah, 0x02
    int 0x1A
    mov di, (0 * 80 + 71) * 2
    mov ah, 0xE0
    mov al, ch
    call vga_bcd
    mov al, ':'
    stosw
    mov al, cl
    call vga_bcd
    mov al, ':'
    stosw
    mov al, dh
    call vga_bcd
    ret

; === ПРИЛОЖЕНИЕ: DOSSnake (ЗМЕЙКА) ===
dossnake_start:
    mov ax, 0x0003
    int 0x10
    mov ah, 0x01
    mov cx, 0x2607
    int 0x10

    mov ax, 0x1003
    xor bx, bx
    int 0x10

    mov ax, 0xB800
    mov es, ax

    ; Верхняя золотая панель
    xor di, di
    mov ax, 0xE020
    mov cx, 80
    rep stosw
    mov di, 2
    mov si, sn_top_bar
    mov ah, 0xE0
    call vga_print
    call draw_clock

    ; Нижняя золотая панель
    mov di, 24 * 80 * 2
    mov ax, 0xE020
    mov cx, 80
    rep stosw
    mov di, (24 * 80 + 2) * 2
    mov si, sn_bot_bar
    mov ah, 0xE0
    call vga_print

    ; Рисуем золотую рамку арены (строки 2..22, колонки 2..77)
    mov di, (2 * 80 + 2) * 2
    mov word [es:di], 0x0EC9
    add di, 2
    mov ax, 0x0ECD
    mov cx, 74
    rep stosw
    mov word [es:di], 0x0EBB

    mov bx, 3
.sn_border:
    mov ax, bx
    mov dx, 80
    mul dx
    add ax, 2
    shl ax, 1
    mov di, ax
    mov word [es:di], 0x0EBA
    add di, 75 * 2
    mov word [es:di], 0x0EBA
    inc bx
    cmp bx, 22
    jb .sn_border

    mov di, (22 * 80 + 2) * 2
    mov word [es:di], 0x0EC8
    add di, 2
    mov ax, 0x0ECD
    mov cx, 74
    rep stosw
    mov word [es:di], 0x0EBC

    ; Начальное состояние змейки (длина 4, центр поля)
    mov byte [snake_len], 4
    mov byte [snake_dir], 0         ; 0=Right, 1=Down, 2=Left, 3=Up
    mov word [snake_score], 0

    mov byte [snake_x + 0], 40
    mov byte [snake_y + 0], 12
    mov byte [snake_x + 1], 39
    mov byte [snake_y + 1], 12
    mov byte [snake_x + 2], 38
    mov byte [snake_y + 2], 12
    mov byte [snake_x + 3], 37
    mov byte [snake_y + 3], 12

    ; Рисуем начальную змейку
    xor bx, bx
.sn_init_draw:
    mov dl, [snake_x + bx]
    mov dh, [snake_y + bx]
    mov ax, 0x0E07                  ; Тело — золотая точка/блок
    or bx, bx
    jnz .sn_id_put
    mov ax, 0x0EDB                  ; Голова — яркий золотой блок
.sn_id_put:
    call sn_put_xy
    inc bx
    cmp bl, [snake_len]
    jb .sn_init_draw

    call sn_draw_score
    call sn_spawn_food

    ; Запоминаем начальный тик таймера
    xor ah, ah
    int 0x1A
    mov [snake_tick], dx

sn_game_loop:
    call draw_clock

    ; Проверяем ввод с клавиатуры (без ожидания)
    mov ah, 0x01
    int 0x16
    jz .sn_check_tick

    xor ax, ax
    int 0x16
    cmp al, 27                      ; ESC -> DOSk
    je dosk_start
    cmp al, 'r'
    je dossnake_start
    cmp al, 'R'
    je dossnake_start

    ; Направления (стрелки + WASD)
    cmp ah, 0x4D                    ; Вправо
    je .dir_r
    cmp al, 'd'
    je .dir_r
    cmp al, 'D'
    je .dir_r

    cmp ah, 0x50                    ; Вниз
    je .dir_d
    cmp al, 's'
    je .dir_d
    cmp al, 'S'
    je .dir_d

    cmp ah, 0x4B                    ; Влево
    je .dir_l
    cmp al, 'a'
    je .dir_l
    cmp al, 'A'
    je .dir_l

    cmp ah, 0x48                    ; Вверх
    je .dir_u
    cmp al, 'w'
    je .dir_u
    cmp al, 'W'
    je .dir_u
    jmp .sn_check_tick

.dir_r:
    cmp byte [snake_dir], 2
    je .sn_check_tick
    mov byte [snake_dir], 0
    jmp .sn_check_tick
.dir_d:
    cmp byte [snake_dir], 3
    je .sn_check_tick
    mov byte [snake_dir], 1
    jmp .sn_check_tick
.dir_l:
    cmp byte [snake_dir], 0
    je .sn_check_tick
    mov byte [snake_dir], 2
    jmp .sn_check_tick
.dir_u:
    cmp byte [snake_dir], 1
    je .sn_check_tick
    mov byte [snake_dir], 3

.sn_check_tick:
    xor ah, ah
    int 0x1A
    mov ax, dx
    sub ax, [snake_tick]
    cmp ax, 2                       ; Скорость: 1 шаг каждые 2 тика (~9 кадров/сек)
    jae .sn_step
    hlt
    jmp sn_game_loop

.sn_step:
    mov [snake_tick], dx

    ; Сохраняем координаты хвоста на случай стирания
    xor bx, bx
    mov bl, [snake_len]
    dec bl
    mov dl, [snake_x + bx]
    mov dh, [snake_y + bx]
    mov [snake_old_tx], dl
    mov [snake_old_ty], dh

    ; Сдвигаем сегменты тела от хвоста к голове
.sn_shift:
    or bx, bx
    jz .sn_move_head
    mov al, [snake_x + bx - 1]
    mov [snake_x + bx], al
    mov al, [snake_y + bx - 1]
    mov [snake_y + bx], al
    dec bx
    jmp .sn_shift

.sn_move_head:
    ; Старую голову перерисовываем как тело
    mov dl, [snake_x + 1]
    mov dh, [snake_y + 1]
    mov ax, 0x0E07
    call sn_put_xy

    ; Двигаем голову
    mov al, [snake_dir]
    cmp al, 0
    je .mv_r
    cmp al, 1
    je .mv_d
    cmp al, 2
    je .mv_l
    dec byte [snake_y + 0]          ; Вверх
    jmp .sn_collisions
.mv_r:
    inc byte [snake_x + 0]
    jmp .sn_collisions
.mv_d:
    inc byte [snake_y + 0]
    jmp .sn_collisions
.mv_l:
    dec byte [snake_x + 0]

.sn_collisions:
    mov dl, [snake_x + 0]
    mov dh, [snake_y + 0]

    ; Проверка столкновения со стенами (X: 3..76, Y: 3..21)
    cmp dl, 3
    jb sn_game_over
    cmp dl, 76
    ja sn_game_over
    cmp dh, 3
    jb sn_game_over
    cmp dh, 21
    ja sn_game_over

    ; Проверка столкновения с самим собой
    mov bx, 1
.sn_self_chk:
    cmp bl, [snake_len]
    jae .sn_check_food
    cmp dl, [snake_x + bx]
    jne .sn_self_next
    cmp dh, [snake_y + bx]
    je sn_game_over
.sn_self_next:
    inc bx
    jmp .sn_self_chk

.sn_check_food:
    ; Рисуем новую голову
    mov ax, 0x0EDB
    call sn_put_xy

    cmp dl, [food_x]
    jne .sn_erase_tail
    cmp dh, [food_y]
    jne .sn_erase_tail

    ; Съели яблоко!
    inc word [snake_score]
    call sn_draw_score
    cmp byte [snake_len], 95
    jae .sn_new_apple
    xor bx, bx
    mov bl, [snake_len]
    mov al, [snake_old_tx]
    mov [snake_x + bx], al
    mov al, [snake_old_ty]
    mov [snake_y + bx], al
    inc byte [snake_len]
.sn_new_apple:
    call sn_spawn_food
    jmp sn_game_loop

.sn_erase_tail:
    mov dl, [snake_old_tx]
    mov dh, [snake_old_ty]
    mov ax, 0x0F20
    call sn_put_xy
    jmp sn_game_loop

sn_game_over:
    ; Окно Game Over по центру
    mov di, (10 * 80 + 26) * 2
    mov ax, 0x4F20
    mov cx, 28
    rep stosw
    mov di, (11 * 80 + 26) * 2
    mov ax, 0x4F20
    mov cx, 28
    rep stosw
    mov di, (12 * 80 + 26) * 2
    mov ax, 0x4F20
    mov cx, 28
    rep stosw

    mov di, (10 * 80 + 35) * 2
    mov si, sn_over_msg
    mov ah, 0x4E
    call vga_print

    mov di, (12 * 80 + 28) * 2
    mov si, sn_over_hint
    mov ah, 0x4F
    call vga_print

.sn_over_wait:
    call draw_clock
    mov ah, 0x01
    int 0x16
    jnz .sn_over_key
    hlt
    jmp .sn_over_wait

.sn_over_key:
    xor ax, ax
    int 0x16
    cmp al, 27
    je dosk_start
    cmp al, 'r'
    je dossnake_start
    cmp al, 'R'
    je dossnake_start
    cmp al, 13
    je dossnake_start
    jmp .sn_over_wait

; Вспомогательные функции DOSSnake
sn_put_xy:
    push ax
    push bx
    push dx
    push di
    mov bx, ax
    xor ax, ax
    mov al, dh
    push dx
    mov dx, 80
    mul dx
    pop dx
    xor dh, dh
    add ax, dx
    shl ax, 1
    mov di, ax
    mov [es:di], bx
    pop di
    pop dx
    pop bx
    pop ax
    ret

sn_draw_score:
    mov di, (0 * 80 + 44) * 2
    mov ax, [snake_score]
    mov bh, 0xE0
    call vga_print_int
    ret

sn_spawn_food:
.retry:
    xor ah, ah
    int 0x1A
    mov ax, dx
    xor ax, [snake_seed]
    add ax, 25173
    mov [snake_seed], ax

    xor dx, dx
    mov bx, 74
    div bx
    add dl, 3
    mov [food_x], dl

    mov ax, [snake_seed]
    rol ax, 3
    add ax, 13849
    mov [snake_seed], ax

    xor dx, dx
    mov bx, 19
    div bx
    add dl, 3
    mov [food_y], dl

    xor bx, bx
    mov dl, [food_x]
    mov dh, [food_y]
.chk_body:
    cmp bl, [snake_len]
    jae .ok
    cmp dl, [snake_x + bx]
    jne .next_seg
    cmp dh, [snake_y + bx]
    je .retry
.next_seg:
    inc bx
    jmp .chk_body
.ok:
    mov ax, 0x0C04
    call sn_put_xy
    ret

; === ПРИЛОЖЕНИЕ: DOSCalc (КАЛЬКУЛЯТОР) ===
doscalc_start:
    mov ax, 0x0003
    int 0x10
    mov ah, 0x01
    mov cx, 0x2607
    int 0x10

    mov ax, 0x1003
    xor bx, bx
    int 0x10

    mov ax, 0xB800
    mov es, ax

    mov word [calc_num1], 0
    mov word [calc_num2], 0
    mov word [calc_res], 0
    mov byte [calc_op], 0
    mov byte [calc_state], 0

doscalc_draw:
    xor di, di
    mov ax, 0xE020
    mov cx, 80
    rep stosw
    mov di, 2
    mov si, dc_top_bar
    mov ah, 0xE0
    call vga_print
    call draw_clock

    mov di, 24 * 80 * 2
    mov ax, 0xE020
    mov cx, 80
    rep stosw
    mov di, (24 * 80 + 2) * 2
    mov si, dc_bot_bar
    mov ah, 0xE0
    call vga_print

    mov di, (4 * 80 + 24) * 2
    mov word [es:di], 0x0EC9
    add di, 2
    mov ax, 0x0ECD
    mov cx, 30
    rep stosw
    mov word [es:di], 0x0EBB

    mov bx, 5
.dc_box_loop:
    mov ax, bx
    mov dx, 80
    mul dx
    add ax, 24
    shl ax, 1
    mov di, ax
    mov word [es:di], 0x0EBA
    add di, 2
    mov ax, 0x0F20
    mov cx, 30
    rep stosw
    mov word [es:di], 0x0EBA
    inc bx
    cmp bx, 19
    jb .dc_box_loop

    mov di, (19 * 80 + 24) * 2
    mov word [es:di], 0x0EC8
    add di, 2
    mov ax, 0x0ECD
    mov cx, 30
    rep stosw
    mov word [es:di], 0x0EBC

    mov di, (8 * 80 + 24) * 2
    mov word [es:di], 0x0ECC
    add di, 2
    mov ax, 0x0ECD
    mov cx, 30
    rep stosw
    mov word [es:di], 0x0EB9

    mov di, (10 * 80 + 28) * 2
    mov si, dc_row1
    mov ah, 0x0F
    call vga_print

    mov di, (12 * 80 + 28) * 2
    mov si, dc_row2
    mov ah, 0x0F
    call vga_print

    mov di, (14 * 80 + 28) * 2
    mov si, dc_row3
    mov ah, 0x0F
    call vga_print

    mov di, (16 * 80 + 28) * 2
    mov si, dc_row4
    mov ah, 0x0E
    call vga_print

    mov di, (6 * 80 + 26) * 2
    cmp byte [calc_state], 3
    je .dc_show_err

    mov ax, [calc_num1]
    mov bh, 0x0F
    call vga_print_int

    cmp byte [calc_op], 0
    je doscalc_input

    mov ah, 0x0E
    mov al, ' '
    stosw
    mov al, [calc_op]
    stosw
    mov al, ' '
    stosw

    mov ax, [calc_num2]
    mov bh, 0x0F
    call vga_print_int

    cmp byte [calc_state], 2
    jne doscalc_input

    mov ah, 0x0E
    mov al, ' '
    stosw
    mov al, '='
    stosw
    mov al, ' '
    stosw
    mov ax, [calc_res]
    mov bh, 0x0E
    call vga_print_int
    jmp doscalc_input

.dc_show_err:
    mov si, dc_err_div0
    mov ah, 0x0C
    call vga_print

doscalc_input:
    call draw_clock
    mov ah, 0x01
    int 0x16
    jnz .dc_key
    hlt
    jmp doscalc_input

.dc_key:
    xor ax, ax
    int 0x16
    cmp al, 27
    je dosk_start
    cmp al, 'c'
    je doscalc_start
    cmp al, 'C'
    je doscalc_start
    cmp al, 8
    je .dc_bs
    cmp al, '0'
    jb .dc_check_op
    cmp al, '9'
    jbe .dc_digit

.dc_check_op:
    cmp al, '+'
    je .dc_set_op
    cmp al, '-'
    je .dc_set_op
    cmp al, '*'
    je .dc_set_op
    cmp al, '/'
    je .dc_set_op
    cmp al, '='
    je .dc_eval
    cmp al, 13
    je .dc_eval
    jmp doscalc_input

.dc_digit:
    sub al, '0'
    xor ah, ah
    mov cx, ax

    cmp byte [calc_state], 2
    jb .dc_add_dig
    mov word [calc_num1], 0
    mov word [calc_num2], 0
    mov byte [calc_op], 0
    mov byte [calc_state], 0

.dc_add_dig:
    cmp byte [calc_state], 0
    jne .dc_dig_num2

    mov ax, [calc_num1]
    cmp ax, 3200
    jae doscalc_input
    mov bx, 10
    mul bx
    add ax, cx
    mov [calc_num1], ax
    jmp doscalc_draw

.dc_dig_num2:
    mov ax, [calc_num2]
    cmp ax, 3200
    jae doscalc_input
    mov bx, 10
    mul bx
    add ax, cx
    mov [calc_num2], ax
    jmp doscalc_draw

.dc_set_op:
    cmp byte [calc_state], 3
    je doscalc_input
    cmp byte [calc_state], 2
    jne .dc_op_normal
    mov bx, [calc_res]
    mov [calc_num1], bx
    mov word [calc_num2], 0
.dc_op_normal:
    mov [calc_op], al
    mov byte [calc_state], 1
    jmp doscalc_draw

.dc_bs:
    cmp byte [calc_state], 0
    je .dc_bs1
    cmp byte [calc_state], 1
    je .dc_bs2
    jmp doscalc_input
.dc_bs1:
    mov ax, [calc_num1]
    xor dx, dx
    mov bx, 10
    div bx
    mov [calc_num1], ax
    jmp doscalc_draw
.dc_bs2:
    mov ax, [calc_num2]
    xor dx, dx
    mov bx, 10
    div bx
    mov [calc_num2], ax
    jmp doscalc_draw

.dc_eval:
    cmp byte [calc_state], 1
    jne doscalc_input

    mov ax, [calc_num1]
    mov bx, [calc_num2]
    mov cl, [calc_op]

    cmp cl, '+'
    je .dc_do_add
    cmp cl, '-'
    je .dc_do_sub
    cmp cl, '*'
    je .dc_do_mul
    cmp cl, '/'
    je .dc_do_div
    jmp doscalc_input

.dc_do_add:
    add ax, bx
    jmp .dc_store
.dc_do_sub:
    sub ax, bx
    jmp .dc_store
.dc_do_mul:
    imul bx
    jmp .dc_store
.dc_do_div:
    or bx, bx
    jz .dc_div_err
    cwd
    idiv bx
    jmp .dc_store

.dc_div_err:
    mov byte [calc_state], 3
    jmp doscalc_draw

.dc_store:
    mov [calc_res], ax
    mov byte [calc_state], 2
    jmp doscalc_draw

; Печать знакового 16-битного числа AX в VGA (ES:DI), цвет в BH
vga_print_int:
    push ax
    push bx
    push cx
    push dx

    test ax, ax
    jns .pos
    push ax
    mov ah, bh
    mov al, '-'
    stosw
    pop ax
    neg ax
.pos:
    xor cx, cx
    mov si, 10
.div_l:
    xor dx, dx
    div si
    push dx
    inc cx
    or ax, ax
    jnz .div_l
.prt_l:
    pop ax
    add al, '0'
    mov ah, bh
    stosw
    loop .prt_l

    pop dx
    pop cx
    pop bx
    pop ax
    ret

; === ТЕРМИНАЛ: DOSZsh ===
doszsh_init:
    xor ax, ax
    mov es, ax
    mov ax, 0x0003
    int 0x10

    mov si, sh_banner
    mov bl, [accent_color]
    call tty_print

    mov si, sh_sub
    mov bl, 0x0F
    call tty_print

doszsh_loop:
    mov si, sh_prompt
    mov bl, [accent_color]
    call tty_print

    call read_line

    mov si, cmd_buf
    cmp byte [si], 0
    je doszsh_loop

    mov di, cmd_help
    call strcmp
    jc .do_help

    mov si, cmd_buf
    mov di, cmd_ver
    call strcmp
    jc .do_ver

    mov si, cmd_buf
    mov di, cmd_info
    call strcmp
    jc .do_info

    mov si, cmd_buf
    mov di, cmd_time
    call strcmp
    jc .do_time

    mov si, cmd_buf
    mov di, cmd_color
    call strcmp
    jc .do_color

    mov si, cmd_buf
    mov di, cmd_dosk
    call strcmp
    jc dosk_start

    mov si, cmd_buf
    mov di, cmd_dosinder
    call strcmp
    jc dosinder_start

    mov si, cmd_buf
    mov di, cmd_calc
    call strcmp
    jc doscalc_start

    mov si, cmd_buf
    mov di, cmd_snake
    call strcmp
    jc dossnake_start

    mov si, cmd_buf
    mov di, cmd_clear
    call strcmp
    jc doszsh_init

    mov si, cmd_buf
    mov di, cmd_reboot
    call strcmp
    jc .do_reboot

    mov si, cmd_buf
    mov di, cmd_crash
    call strcmp
    jc dos_bad

    mov si, cmd_buf
    mov di, cmd_echo
    call startswith
    jc .do_echo

    mov si, msg_unknown
    mov bl, 0x0F
    call tty_print
    jmp doszsh_loop

.do_help:
    mov si, msg_help
    mov bl, 0x0F
    call tty_print
    jmp doszsh_loop

.do_ver:
    mov si, msg_ver
    mov bl, [accent_color]
    call tty_print
    jmp doszsh_loop

.do_info:
    mov si, info_top
    mov bl, [accent_color]
    call tty_print
    mov si, info_body
    mov bl, 0x0F
    call tty_print
    jmp doszsh_loop

.do_time:
    mov si, msg_time
    mov bl, [accent_color]
    call tty_print
    mov ah, 0x02
    int 0x1A
    mov bl, 0x0F
    mov al, ch
    call print_bcd
    mov al, ':'
    call tty_char
    mov al, cl
    call print_bcd
    mov al, ':'
    call tty_char
    mov al, dh
    call print_bcd
    mov si, newline
    call tty_print
    jmp doszsh_loop

.do_color:
    inc byte [color_idx]
    cmp byte [color_idx], 4
    jb .set_col
    mov byte [color_idx], 0
.set_col:
    xor bx, bx
    mov bl, [color_idx]
    mov al, [color_table + bx]
    mov [accent_color], al
    mov si, msg_color
    mov bl, [accent_color]
    call tty_print
    jmp doszsh_loop

.do_echo:
    mov bl, 0x0F
    call tty_print
    mov si, newline
    call tty_print
    jmp doszsh_loop

.do_reboot:
    jmp 0xFFFF:0x0000

; === ПРИЛОЖЕНИЕ: DOSinder ===
dosinder_start:
    mov ax, 0x0003
    int 0x10
    mov ah, 0x01
    mov cx, 0x2607
    int 0x10

    mov ax, 0x1003
    xor bx, bx
    int 0x10

    mov ax, 0xB800
    mov es, ax
    mov byte [dosinder_sel], 0

dosinder_draw:
    xor di, di
    mov ax, 0xE020
    mov cx, 80
    rep stosw
    mov di, 2
    mov si, di_top_bar
    mov ah, 0xE0
    call vga_print

    call draw_clock

    mov di, 24 * 80 * 2
    mov ax, 0xE020
    mov cx, 80
    rep stosw
    mov di, (24 * 80 + 1) * 2
    mov si, di_bot_bar
    mov ah, 0xE0
    call vga_print

    mov di, (2 * 80 + 2) * 2
    mov si, di_hdr_files
    mov ah, 0x0E
    call vga_print

    mov di, (2 * 80 + 29) * 2
    mov si, di_hdr_prev
    mov ah, 0x0E
    call vga_print

    mov bx, 2
.div_loop:
    mov ax, bx
    mov dx, 80
    mul dx
    add ax, 26
    shl ax, 1
    mov di, ax
    mov word [es:di], 0x0EB3
    inc bx
    cmp bx, 23
    jb .div_loop

    call clear_file_list
    call clear_preview

    cmp byte [file_count], 0
    jne .draw_files
    mov di, (4 * 80 + 2) * 2
    mov si, di_empty_list
    mov ah, 0x08
    call vga_print
    mov di, (4 * 80 + 29) * 2
    mov si, di_empty_prev
    mov ah, 0x0F
    call vga_print
    jmp dosinder_input

.draw_files:
    xor bx, bx
.file_loop:
    mov ax, bx
    shl ax, 1
    add ax, 4
    mov dx, 80
    mul dx
    add ax, 2
    shl ax, 1
    mov di, ax

    mov ah, 0x0F
    cmp bl, [dosinder_sel]
    jne .not_sel
    mov ah, 0xE0
.not_sel:
    push di
    mov al, ' '
    mov cx, 22
    rep stosw
    pop di

    cmp bl, [dosinder_sel]
    jne .no_arrow
    mov al, '>'
    stosw
    mov al, ' '
    stosw
    jmp .write_name
.no_arrow:
    add di, 4
.write_name:
    push bx
    shl bx, 1
    mov si, [file_names + bx]
    call vga_print
    pop bx

    inc bx
    cmp bl, [file_count]
    jb .file_loop

    xor bx, bx
    mov bl, [dosinder_sel]
    shl bx, 1
    mov si, [file_contents + bx]
    mov byte [ed_row], 4
    mov byte [ed_col], 29
.prev_char:
    lodsb
    or al, al
    jz dosinder_input
    cmp al, 10
    je .prev_nl
    call put_ed_char
    inc byte [ed_col]
    cmp byte [ed_col], 78
    jb .prev_char
.prev_nl:
    inc byte [ed_row]
    mov byte [ed_col], 29
    cmp byte [ed_row], 22
    jae dosinder_input
    jmp .prev_char

dosinder_input:
    call draw_clock
    mov ah, 0x01
    int 0x16
    jnz .di_key
    hlt
    jmp dosinder_input

.di_key:
    xor ax, ax
    int 0x16
    cmp al, 27
    je dosk_start
    cmp ah, 0x48
    je .move_up
    cmp ah, 0x50
    je .move_down
    cmp al, 13
    je .open_item
    cmp al, 'n'
    je dosinder_new_file
    cmp al, 'N'
    je dosinder_new_file
    cmp al, 'e'
    je dosinder_edit
    cmp al, 'E'
    je dosinder_edit
    cmp al, 'd'
    je dosinder_delete
    cmp al, 'D'
    je dosinder_delete
    cmp ah, 0x53
    je dosinder_delete
    jmp dosinder_input

.move_up:
    cmp byte [file_count], 0
    je dosinder_input
    cmp byte [dosinder_sel], 0
    je dosinder_input
    dec byte [dosinder_sel]
    jmp dosinder_draw

.move_down:
    cmp byte [file_count], 0
    je dosinder_input
    mov al, [file_count]
    dec al
    cmp [dosinder_sel], al
    jae dosinder_input
    inc byte [dosinder_sel]
    jmp dosinder_draw

.open_item:
    cmp byte [file_count], 0
    je dosinder_input
    xor bx, bx
    mov bl, [dosinder_sel]
    shl bx, 1
    cmp word [file_names + bx], fn_dosbad
    je dos_bad
    jmp dosinder_input

; --- РЕДАКТОР ФАЙЛОВ ---
dosinder_edit:
    cmp byte [file_count], 0
    je dosinder_input

    xor bx, bx
    mov bl, [dosinder_sel]
    shl bx, 1
    mov si, [file_contents + bx]
    mov [ed_buf_ptr], si

    xor cx, cx
.len_loop:
    cmp byte [si], 0
    je .len_done
    inc si
    inc cx
    jmp .len_loop
.len_done:
    mov [ed_len], cx

.ed_redraw:
    call clear_preview

    mov di, (4 * 80 + 29) * 2
    mov si, di_edit_hdr
    mov ah, 0x0E
    call vga_print

    xor bx, bx
    mov bl, [dosinder_sel]
    shl bx, 1
    mov si, [file_names + bx]
    mov ah, 0x0E
    call vga_print

    mov di, (5 * 80 + 29) * 2
    mov si, di_edit_hint
    mov ah, 0x07
    call vga_print

    mov si, [ed_buf_ptr]
    mov byte [ed_row], 7
    mov byte [ed_col], 29
.ed_draw_loop:
    lodsb
    or al, al
    jz .ed_draw_cursor
    cmp al, 10
    je .ed_nl
    call put_ed_char
    inc byte [ed_col]
    cmp byte [ed_col], 78
    jb .ed_draw_loop
.ed_nl:
    inc byte [ed_row]
    mov byte [ed_col], 29
    cmp byte [ed_row], 22
    jae .ed_draw_cursor
    jmp .ed_draw_loop

.ed_draw_cursor:
    mov al, '_'
    mov ah, 0x0E
    call put_ed_char_attr

.ed_wait_key:
    call draw_clock
    mov ah, 0x01
    int 0x16
    jnz .ed_got_key
    hlt
    jmp .ed_wait_key

.ed_got_key:
    xor ax, ax
    int 0x16
    cmp al, 27
    je dosinder_draw
    cmp al, 8
    je .ed_bs
    cmp al, 13
    je .ed_enter
    cmp al, 32
    jb .ed_wait_key
    cmp al, 126
    ja .ed_wait_key
    jmp .ed_add_char

.ed_enter:
    mov al, 10
.ed_add_char:
    mov cx, [ed_len]
    cmp cx, 120
    jae .ed_wait_key
    mov bx, [ed_buf_ptr]
    add bx, cx
    mov [bx], al
    mov byte [bx + 1], 0
    inc word [ed_len]
    jmp .ed_redraw

.ed_bs:
    mov cx, [ed_len]
    or cx, cx
    jz .ed_wait_key
    dec cx
    mov [ed_len], cx
    mov bx, [ed_buf_ptr]
    add bx, cx
    mov byte [bx], 0
    jmp .ed_redraw

put_ed_char:
    mov ah, 0x0F
put_ed_char_attr:
    push ax
    push bx
    push dx
    push di
    mov bx, ax
    xor ax, ax
    mov al, [ed_row]
    mov dx, 80
    mul dx
    xor dx, dx
    mov dl, [ed_col]
    add ax, dx
    shl ax, 1
    mov di, ax
    mov [es:di], bx
    pop di
    pop dx
    pop bx
    pop ax
    ret

; --- УДАЛЕНИЕ ФАЙЛА ---
dosinder_delete:
    cmp byte [file_count], 0
    je dosinder_input

    xor bx, bx
    mov bl, [dosinder_sel]
.shift_loop:
    mov al, bl
    inc al
    cmp al, [file_count]
    jae .shift_done

    mov si, bx
    shl si, 1
    mov ax, [file_names + si + 2]
    mov [file_names + si], ax
    mov ax, [file_contents + si + 2]
    mov [file_contents + si], ax

    inc bx
    jmp .shift_loop

.shift_done:
    dec byte [file_count]
    cmp byte [file_count], 0
    je .zero_files
    mov al, [file_count]
    cmp [dosinder_sel], al
    jb dosinder_draw
    dec byte [dosinder_sel]
    jmp dosinder_draw
.zero_files:
    mov byte [dosinder_sel], 0
    jmp dosinder_draw

; --- СОЗДАНИЕ НОВОГО ФАЙЛА ---
dosinder_new_file:
    cmp byte [file_count], 9
    jae dosinder_input
    cmp byte [next_user_slot], 4
    jae dosinder_input

    call clear_preview

    mov di, (4 * 80 + 29) * 2
    mov si, di_new_title
    mov ah, 0x0E
    call vga_print

    mov di, (6 * 80 + 29) * 2
    mov si, di_new_name
    mov ah, 0x0F
    call vga_print

    xor ax, ax
    mov al, [next_user_slot]
    shl ax, 4
    add ax, user_names
    mov [tmp_name_ptr], ax

    mov di, ax
    mov bp, (6 * 80 + 44) * 2
    mov dx, 12
    call vga_input
    or cx, cx
    jz dosinder_draw

    mov di, (8 * 80 + 29) * 2
    mov si, di_new_text
    mov ah, 0x0F
    call vga_print

    xor ax, ax
    mov al, [next_user_slot]
    shl ax, 7
    add ax, user_contents
    mov [tmp_text_ptr], ax

    mov di, ax
    mov bp, (10 * 80 + 29) * 2
    mov dx, 45
    call vga_input

    xor bx, bx
    mov bl, [file_count]
    mov [dosinder_sel], bl
    shl bx, 1
    mov ax, [tmp_name_ptr]
    mov [file_names + bx], ax
    mov ax, [tmp_text_ptr]
    mov [file_contents + bx], ax

    inc byte [file_count]
    inc byte [next_user_slot]
    jmp dosinder_draw

clear_file_list:
    mov bx, 4
.clr_fl:
    mov ax, bx
    mov dx, 80
    mul dx
    add ax, 2
    shl ax, 1
    mov di, ax
    mov ax, 0x0F20
    mov cx, 23
    rep stosw
    inc bx
    cmp bx, 22
    jb .clr_fl
    ret

clear_preview:
    mov bx, 4
.clr_loop:
    mov ax, bx
    mov dx, 80
    mul dx
    add ax, 29
    shl ax, 1
    mov di, ax
    mov ax, 0x0F20
    mov cx, 50
    rep stosw
    inc bx
    cmp bx, 22
    jb .clr_loop
    ret

vga_input:
    xor cx, cx
    mov word [es:bp], 0x0E5F
.loop:
    xor ax, ax
    int 0x16
    cmp al, 13
    je .done
    cmp al, 27
    je .cancel
    cmp al, 8
    je .bs
    cmp al, 32
    jb .loop
    cmp al, 126
    ja .loop
    cmp cx, dx
    jae .loop

    mov [di], al
    inc di
    inc cx
    mov ah, 0x0F
    mov [es:bp], ax
    add bp, 2
    mov word [es:bp], 0x0E5F
    jmp .loop

.bs:
    or cx, cx
    jz .loop
    mov word [es:bp], 0x0F20
    dec cx
    dec di
    sub bp, 2
    mov word [es:bp], 0x0E5F
    jmp .loop

.cancel:
    mov word [es:bp], 0x0F20
    xor cx, cx
    mov byte [di], 0
    ret

.done:
    mov word [es:bp], 0x0F20
    mov byte [di], 0
    ret

; --- ЭКРАН СМЕРТИ (DOS BAD) ---
dos_bad:
    mov ax, 0x0003
    int 0x10
    mov ah, 0x01
    mov cx, 0x2607
    int 0x10

    xor ax, ax
    mov es, ax
    mov ax, 0x1100
    mov bx, 0x1000
    mov cx, 1
    mov dx, 0x007E
    mov bp, custom_tilde
    int 0x10

    mov ax, 0xB800
    mov es, ax

    mov di, (8 * 80 + 35) * 2
    mov si, title1
    mov ah, 0x0E
    call vga_print

    mov di, (9 * 80 + 38) * 2
    mov si, title2
    mov ah, 0x0F
    call vga_print

    mov di, (11 * 80 + 22) * 2
    mov si, bad_msg
    mov ah, 0x0F
    call vga_print

    mov di, (14 * 80 + 38) * 2
    mov si, dead_face
    mov ah, 0x0E
    call vga_print

halt:
    cli
    hlt
    jmp halt

; === ФУНКЦИИ ===
vga_print:
    lodsb
    or al, al
    jz .done
    stosw
    jmp vga_print
.done:
    ret

vga_bcd:
    push ax
    shr al, 4
    add al, '0'
    stosw
    pop ax
    and al, 0x0F
    add al, '0'
    stosw
    ret

tty_char:
    push bx
    push cx
    mov ah, 0x09
    mov bh, 0
    mov cx, 1
    int 0x10
    mov ah, 0x0E
    int 0x10
    pop cx
    pop bx
    ret

tty_print:
    lodsb
    or al, al
    jz .done
    cmp al, 13
    je .raw
    cmp al, 10
    je .raw
    call tty_char
    jmp tty_print
.raw:
    mov ah, 0x0E
    mov bh, 0
    int 0x10
    jmp tty_print
.done:
    ret

print_bcd:
    push ax
    shr al, 4
    add al, '0'
    call tty_char
    pop ax
    and al, 0x0F
    add al, '0'
    call tty_char
    ret

read_line:
    mov di, cmd_buf
    xor cx, cx
.wait:
    xor ax, ax
    int 0x16
    cmp al, 13
    je .enter
    cmp al, 8
    je .backspace
    cmp al, 32
    jb .wait
    cmp al, 126
    ja .wait
    cmp cx, 60
    jae .wait

    stosb
    inc cx
    mov bl, 0x0F
    call tty_char
    jmp .wait

.backspace:
    or cx, cx
    jz .wait
    dec cx
    dec di
    mov ah, 0x0E
    mov al, 8
    int 0x10
    mov al, ' '
    int 0x10
    mov al, 8
    int 0x10
    jmp .wait

.enter:
    mov byte [di], 0
    mov si, newline
    mov bl, 0x0F
    call tty_print
    ret

strcmp:
.loop:
    mov al, [si]
    mov bl, [di]
    cmp al, bl
    jne .not_equal
    or al, al
    jz .equal
    inc si
    inc di
    jmp .loop
.not_equal:
    clc
    ret
.equal:
    stc
    ret

startswith:
.loop:
    mov bl, [di]
    or bl, bl
    jz .match
    mov al, [si]
    cmp al, bl
    jne .no_match
    inc si
    inc di
    jmp .loop
.match:
    stc
    ret
.no_match:
    clc
    ret

; === ДАННЫЕ ===
accent_color   db 0x0E
color_idx      db 0
color_table    db 0x0E, 0x0B, 0x0A, 0x0D
dosk_sel       db 0
dosinder_sel   db 0
file_count     db 5
next_user_slot db 0
tmp_name_ptr   dw 0
tmp_text_ptr   dw 0
ed_buf_ptr     dw 0
ed_len         dw 0
ed_row         db 0
ed_col         db 0

calc_num1      dw 0
calc_num2      dw 0
calc_res       dw 0
calc_op        db 0
calc_state     db 0

snake_len      db 4
snake_dir      db 0
snake_score    dw 0
snake_tick     dw 0
snake_seed     dw 0x1337
snake_old_tx   db 0
snake_old_ty   db 0
food_x         db 20
food_y         db 10
snake_x        times 100 db 0
snake_y        times 100 db 0

custom_tilde:
    db 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    db 0x70, 0xDB, 0x0E
    db 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00

title1       db 'DEMYAN', 0x07, 'OS', 0
title2       db 'DOS', 0
welcome      db 'Welcome to the system DOS!', 0
smile        db '=)', 0
hint         db '[Press any key to start DOSk]', 0
bad_msg      db 'DOS Bad, system reboot required DOS', 0
dead_face    db 'X~X', 0

; Данные DOSk (macOS Dock — 6 приложений)
dk_top_bar   db 'DEMYAN', 0x07, 'OS  |  DOSk Desktop  |  v0000.1', 0
dk_wall_sub  db 'DOS v0000.1', 0
dk_bot_bar   db '[LEFT/RIGHT] Select    [ENTER] Open    [1-6] Quick Launch', 0
dk_items     dw dk_i1, dk_i2, dk_i3, dk_i4, dk_i5, dk_i6
dk_i1        db ' 1:DOSZsh   ', 0
dk_i2        db ' 2:DOSinder ', 0
dk_i3        db ' 3:DOSCalc  ', 0
dk_i4        db ' 4:DOSSnake ', 0
dk_i5        db ' 5:Reboot   ', 0
dk_i6        db ' 6:DOSBad   ', 0

; Данные DOSSnake
sn_top_bar   db 'DEMYAN', 0x07, 'OS  |  DOSSnake v0000.1  |  SCORE: ', 0
sn_bot_bar   db '[ARROWS / WASD] Move    [R] Restart    [ESC] DOSk', 0
sn_over_msg  db 'GAME OVER!', 0
sn_over_hint db '[R] Play Again  [ESC] DOSk', 0

; Данные DOSCalc
dc_top_bar   db 'DEMYAN', 0x07, 'OS  |  DOSCalc v0000.1', 0
dc_bot_bar   db '[0-9] Num  [+ - * /] Op  [=] Calc  [C] Clear  [ESC] DOSk', 0
dc_row1      db ' [7]   [8]   [9]   [/] ', 0
dc_row2      db ' [4]   [5]   [6]   [*] ', 0
dc_row3      db ' [1]   [2]   [3]   [-] ', 0
dc_row4      db ' [C]   [0]   [=]   [+] ', 0
dc_err_div0  db 'ERR: DIV BY ZERO', 0

sh_banner    db 'DEMYAN', 0xFA, 'OS v0000.1 - DOSZsh Terminal', 13, 10, 0
sh_sub       db 'Type "help" for commands or "dosk" for Desktop.', 13, 10, 13, 10, 0
sh_prompt    db 'DOSZsh> ', 0
newline      db 13, 10, 0

cmd_help     db 'help', 0
cmd_ver      db 'ver', 0
cmd_info     db 'info', 0
cmd_time     db 'time', 0
cmd_color    db 'color', 0
cmd_dosk     db 'dosk', 0
cmd_dosinder db 'dosinder', 0
cmd_calc     db 'calc', 0
cmd_snake    db 'snake', 0
cmd_clear    db 'clear', 0
cmd_reboot   db 'reboot', 0
cmd_crash    db 'crash', 0
cmd_echo     db 'echo ', 0

msg_help     db 'Commands: help, ver, info, time, echo, color, dosk, dosinder, calc, snake, clear, reboot, crash', 13, 10, 0
msg_ver      db 'DEMYAN', 0xFA, 'OS v0000.1 (16-bit Real Mode)', 13, 10, 0
msg_time     db 'RTC Time: ', 0
msg_color    db 'Accent color switched!', 13, 10, 0
msg_unknown  db 'Unknown command. Type "help".', 13, 10, 0

info_top     db '  ==== DEMYAN', 0xFA, 'OS ====', 13, 10, 0
info_body    db '  OS:     DEMYAN', 0xFA, 'OS v0000.1', 13, 10
             db '  Desk:   DOSk 16-bit', 13, 10
             db '  Shell:  DOSZsh 16-bit', 13, 10
             db '  Author: DEMYAN', 13, 10, 0

; Данные DOSinder
di_top_bar    db 'DEMYAN', 0x07, 'OS  |  DOSinder v0000.1', 0
di_bot_bar    db '[N] New  [E] Edit  [D] Del  [ENTER] Run  [ESC] DOSk', 0
di_hdr_files  db 'FILES (C:\)', 0
di_hdr_prev   db 'PREVIEW', 0
di_new_title  db '--- CREATE NEW FILE ---', 0
di_new_name   db 'File name: ', 0
di_new_text   db 'File text (press ENTER to save):', 0
di_edit_hdr   db 'EDITING: ', 0
di_edit_hint  db '[ENTER] New line   [ESC] Save & Exit', 0
di_empty_list db '(Empty)', 0
di_empty_prev db 'No files. Press [N] to create one.', 0

file_names    dw fn_readme, fn_syscfg, fn_about, fn_secret, fn_dosbad, 0, 0, 0, 0
file_contents dw fc_readme, fc_syscfg, fc_about, fc_secret, fc_dosbad, 0, 0, 0, 0

fn_readme    db 'README.TXT', 0
fn_syscfg    db 'SYSTEM.CFG', 0
fn_about     db 'ABOUT.TXT', 0
fn_secret    db 'SECRET.TXT', 0
fn_dosbad    db 'DOSBAD.EXE', 0

fc_readme:
    db 'Welcome to DOSinder!', 10, 10
    db '[N] New  [E] Edit  [D] Delete', 0
    times 128 - ($ - fc_readme) db 0

fc_syscfg:
    db '[KERNEL]', 10
    db 'NAME=DEMYAN', 0x07, 'OS', 10
    db 'VERSION=v0000.1', 10
    db 'THEME=BLACK & GOLD', 0
    times 128 - ($ - fc_syscfg) db 0

fc_about:
    db 'DEMYAN', 0x07, 'OS Project', 10, 10
    db 'Created from scratch in x86 ASM.', 10
    db 'DOSk | DOSZsh | DOSinder | DOSCalc | DOSSnake', 0
    times 128 - ($ - fc_about) db 0

fc_secret:
    db '  =)  DEMYAN', 0x07, 'OS RULEZ!  =)', 10, 10
    db 'You found the secret system file!', 0
    times 128 - ($ - fc_secret) db 0

fc_dosbad:
    db '[EXECUTABLE BINARY]', 10, 10
    db 'Press [ENTER] to trigger DOS Bad!', 0
    times 128 - ($ - fc_dosbad) db 0

user_names    times 4 * 16 db 0
user_contents times 4 * 128 db 0
cmd_buf       times 64 db 0

times 10240-($-$$) db 0
