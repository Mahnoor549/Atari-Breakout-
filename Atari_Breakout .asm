org 0x0100

jmp start

; ============= DATA SECTION =============
score:           dw 0
lives:           db 3
ballX:           dw 40
ballY:           dw 12
ballDirX:        db 1
ballDirY:        db 1
paddleX:         db 32
paddleWidth:     db 14
gameActive:      db 0
totalBricks:     dw 40
bricksRemaining: dw 40
gameSpeed:       db 4

level:           db 1
maxLevel:        db 3

bricks: times 40 db 1

; Enhanced brick colors - brighter and more distinct
brickColors:     db 0x4C, 0x4E, 0x4A, 0x4B
brickPoints:     dw 40, 30, 20, 10

highFileName:    db 'HIGHSCR.DAT',0
highScoreBuf:    dw 0

welcomeMsg: db '*** ATARI BREAKOUT ARCADE GAME***', 0
rulesTitle: db '========== RULES ==========', 0
rule1: db 'LEFT/RIGHT arrows = Move paddle', 0
rule2: db 'Break all bricks to win!', 0
rule3: db 'You have 3 lives', 0
rule4: db 'Brick Colors & Points:', 0
rule5: db 'Dont let the ball fall!', 0
colorRed: db '  RED = 40 points', 0
colorYellow: db '  YELLOW = 30 points', 0
colorGreen: db '  GREEN = 20 points', 0
colorCyan: db '  CYAN = 10 points', 0
startMsg: db 'Press ENTER to Start Game', 0
exitMsg: db 'Press ESC to Exit Program', 0
scoreLabel: db 'SCORE: ', 0
livesLabel: db 'LIVES: ', 0
gameOverMsg: db '*** GAME OVER ***', 0
winMsg: db '*** YOU WIN! ***', 0
finalScoreMsg: db 'FINAL SCORE: ', 0
playAgainMsg: db 'ENTER=Play Again | ESC=Exit', 0
newHighMsg: db 'NEW HIGH SCORE!', 0

oldKbdISR: dd 0
keyPressed: db 0
leftKey: db 0  
rightKey: db 0

; ============= START =============
start:
    mov ax, 0x0003
    int 0x10
    
    call showWelcome
    call waitForStart
    
    cmp al, 27
    je exit_program
    
mainGameStart:
    call initGame
    call hookKeyboard
    
gameLoop:
    cmp byte [gameActive], 0
    je gameEnd
    
    call delay
    call moveBall
    call movePaddle
    call drawGame
    
    cmp byte [keyPressed], 27
    je gameEnd
    
    jmp gameLoop

gameEnd:
    call unhookKeyboard
    call handleHighScore
    call showGameOver
    call waitForStart
    
    cmp al, 27
    je exit_program
    jmp mainGameStart

exit_program:
    call unhookKeyboard
    mov ax, 0x0003
    int 0x10
    mov ax, 0x4C00
    int 0x21

; ============= INIT GAME =============
initGame:
    pusha
    
    mov word [score], 0
    mov byte [lives], 3
    mov word [ballX], 40
    mov word [ballY], 18
    mov byte [ballDirX], 1
    mov byte [ballDirY], -1
    mov byte [paddleX], 32
    mov byte [gameActive], 1
    mov byte [level], 1
    mov byte [gameSpeed], 4
    mov word [bricksRemaining], 40
    
    mov cx, 40
    mov di, bricks
.resetLoop:
    mov byte [di], 1
    inc di
    loop .resetLoop
    
    popa
    ret

initLevel:
    pusha
    mov cx, 40
    mov di, bricks
.lreset:
    mov byte [di], 1
    inc di
    loop .lreset
    mov word [bricksRemaining], 40
    mov word [ballX], 40
    mov word [ballY], 18
    mov byte [paddleX], 32
    mov al, [gameSpeed]
    cmp al, 1
    jle .nskip
    dec byte [gameSpeed]
.nskip:
    popa
    ret

; ============= KEYBOARD ISR =============
hookKeyboard:
    pusha
    
    mov ax, 0x3509
    int 0x21
    mov word [oldKbdISR], bx
    mov word [oldKbdISR+2], es
    
    push ds
    mov ax, cs
    mov ds, ax
    mov dx, kbdISR
    mov ax, 0x2509
    int 0x21
    pop ds
    
    popa
    ret

unhookKeyboard:
    pusha
    
    cmp word [oldKbdISR], 0
    je .done
    
    push ds
    mov dx, word [oldKbdISR]
    mov ax, word [oldKbdISR+2]
    mov ds, ax
    mov ax, 0x2509
    int 0x21
    pop ds
    
    mov word [oldKbdISR], 0
    
.done:
    popa
    ret

kbdISR:
    pusha
    push ds
    
    mov ax, cs
    mov ds, ax
    
    in al, 0x60
    mov byte [keyPressed], al
    
    cmp al, 0x4B
    je .setLeft
    cmp al, 0xCB
    je .clearLeft
    cmp al, 0x4D
    je .setRight
    cmp al, 0xCD
    je .clearRight
    jmp .done

.setLeft:
    mov byte [leftKey], 1
    jmp .done
.clearLeft:
    mov byte [leftKey], 0
    jmp .done
.setRight:
    mov byte [rightKey], 1
    jmp .done
.clearRight:
    mov byte [rightKey], 0

.done:
    mov al, 0x20
    out 0x20, al
    
    pop ds
    popa
    iret

; ============= MOVE PADDLE =============
movePaddle:
    pusha
    
    cmp byte [leftKey], 1
    jne .checkRight
    
    mov al, [paddleX]
    cmp al, 1
    jle .checkRight
    dec byte [paddleX]
    
.checkRight:
    cmp byte [rightKey], 1
    jne .done
    
    mov al, [paddleX]
    add al, [paddleWidth]
    cmp al, 78
    jge .done
    inc byte [paddleX]
    
.done:
    popa
    ret

; ============= MOVE BALL =============
moveBall:
    pusha
    
    mov al, [ballDirX]
    cbw
    add [ballX], ax
    
    mov al, [ballDirY]
    cbw
    add [ballY], ax
    
    mov ax, [ballX]
    cmp ax, 1
    jle .bounceX
    cmp ax, 78
    jge .bounceX
    jmp .checkY

.bounceX:
    neg byte [ballDirX]
    cmp word [ballX], 1
    jle .fixLeft
    mov word [ballX], 77
    jmp .fixDone
.fixLeft:
    mov word [ballX], 2
.fixDone:
    call playBounceSound
    
.checkY:
    mov ax, [ballY]
    cmp ax, 1
    jle .bounceTop
    jmp .checkPaddle

.bounceTop:
    neg byte [ballDirY]
    mov word [ballY], 2
    call playBounceSound

.checkPaddle:
    mov ax, [ballY]
    cmp ax, 22
    jne .checkBricks
    
    mov ax, [ballX]
    mov bl, [paddleX]
    mov bh, 0
    cmp ax, bx
    jl .checkBricks
    
    add bl, [paddleWidth]
    cmp ax, bx
    jge .checkBricks
    
    neg byte [ballDirY]
    mov word [ballY], 21
    call playPaddleSound
    jmp .checkBottom

.checkBricks:
    mov ax, [ballY]
    
    cmp ax, 5
    jl .checkBottom
    cmp ax, 8
    jg .checkBottom
    
    sub ax, 5
    mov si, ax
    mov bx, ax
    mov dx, 10
    mul dx
    mov bx, ax
    
    mov ax, [ballX]
    sub ax, 2
    cmp ax, 0
    jl .checkBottom
    
    mov dx, 0
    mov cx, 7
    div cx
    
    cmp ax, 10
    jge .checkBottom
    
    add bx, ax
    
    push bx
    mov di, bricks
    add di, bx
    cmp byte [di], 0
    pop bx
    je .checkBottom
    
    mov di, bricks
    add di, bx
    mov byte [di], 0
    dec word [bricksRemaining]
    
    mov bx, si
    shl bx, 1
    add bx, brickPoints
    mov ax, [bx]
    add word [score], ax
    
    neg byte [ballDirY]
    call playBrickSound
    
    cmp word [bricksRemaining], 0
    jne .checkBottom
    mov al, [level]
    cmp al, [maxLevel]
    jae .endGameLevel
    inc byte [level]
    call initLevel
    jmp .done
    
.endGameLevel:
    mov byte [gameActive], 0
    jmp .done

.checkBottom:
    mov ax, [ballY]
    cmp ax, 23
    jl .done
    
    dec byte [lives]
    call playLifeLostSound
    
    mov word [ballX], 40
    mov word [ballY], 18
    mov byte [ballDirX], 1
    mov byte [ballDirY], -1
    
    mov cx, 10
.pauseLoop:
    push cx
    call delay
    pop cx
    loop .pauseLoop
    
    cmp byte [lives], 0
    jne .done
    mov byte [gameActive], 0

.done:
    popa
    ret

; ============= DRAW GAME =============
drawGame:
    pusha
    
    ; Clear screen
    mov ax, 0x0600
    mov bh, 0x00
    mov cx, 0x0000
    mov dx, 0x184F
    int 0x10
    
    ; Draw SCORE label
    mov dh, 0
    mov dl, 1
    call setCursor
    mov si, scoreLabel
    mov bl, 0x0F
    call printStringColor
    
    mov ax, [score]
    call printNumberWhite
    
    ; Draw LIVES label
    mov dh, 0
    mov dl, 55
    call setCursor
    mov si, livesLabel
    mov bl, 0x0F
    call printStringColor
    
    mov al, [lives]
    mov ah, 0
    call printNumberWhite
    
    ; Draw top border
    mov dh, 2
    mov dl, 0
    call setCursor
    mov ah, 0x09
    mov al, 196
    mov bh, 0
    mov bl, 0x0F
    mov cx, 80
    int 0x10
    
    ; Draw bricks - FULL ROW (10 bricks per row, 4 rows)
    mov byte [.currentRow], 0
    
.drawRows:
    mov al, [.currentRow]
    cmp al, 4
    jge .doneBricks
    
    mov dh, al
    add dh, 4
    
    mov al, [.currentRow]
    mov bl, 10
    mul bl
    mov si, ax
    
    mov cx, 10
    mov dl, 2
    
.drawCols:
    push cx
    push dx
    
    mov bx, si
    add bx, bricks
    cmp byte [bx], 0
    je .skipBrick
    
    call setCursor
    
    mov al, [.currentRow]
    cmp al, 0
    je .color0
    cmp al, 1
    je .color1
    cmp al, 2
    je .color2
    jmp .color3
    
.color0:
    mov bl, 0x4C
    jmp .drawIt
.color1:
    mov bl, 0x6E
    jmp .drawIt
.color2:
    mov bl, 0x2A
    jmp .drawIt
.color3:
    mov bl, 0x3B

.drawIt:
    mov ah, 0x09
    mov al, 178
    mov bh, 0
    push cx
    mov cx, 7
    int 0x10
    pop cx
    
.skipBrick:
    pop dx
    add dl, 7
    inc si
    pop cx
    loop .drawCols
    
    inc byte [.currentRow]
    jmp .drawRows

.doneBricks:
    ; Draw paddle - ENHANCED DESIGN with gradient effect
    mov dh, 22
    mov dl, [paddleX]
    call setCursor
    
    ; Left edge (Bright Cyan)
    mov ah, 0x09
    mov al, 221
    mov bh, 0
    mov bl, 0x0B
    mov cx, 2
    int 0x10
    
    ; Middle section (Bright Blue)
    mov dl, [paddleX]
    add dl, 2
    call setCursor
    mov ah, 0x09
    mov al, 219
    mov bh, 0
    mov bl, 0x19
    mov cl, [paddleWidth]
    sub cl, 4
    mov ch, 0
    int 0x10
    
    ; Right edge (Bright Cyan)
    mov dl, [paddleX]
    add dl, [paddleWidth]
    sub dl, 2
    call setCursor
    mov ah, 0x09
    mov al, 222
    mov bh, 0
    mov bl, 0x0B
    mov cx, 2
    int 0x10
    
    ; Draw ball (Bright Yellow)
    mov ax, [ballY]
    mov dh, al
    mov ax, [ballX]
    mov dl, al
    call setCursor
    
    mov ah, 0x09
    mov al, '*'
    mov bh, 0
    mov bl, 0x0E
    mov cx, 1
    int 0x10
    
    ; Draw bottom border
    mov dh, 23
    mov dl, 0
    call setCursor
    mov cx, 80
    mov ah, 0x09
    mov al, 196
    mov bh, 0
    mov bl, 0x0F
    int 0x10
    
    popa
    ret

.currentRow: db 0

; ============= WELCOME SCREEN =============
showWelcome:
    pusha
    
    mov ax, 0x0600
    mov bh, 0x00
    mov cx, 0x0000
    mov dx, 0x184F
    int 0x10
    
    ; Draw border box (Cyan)
    mov dh, 5
    mov dl, 10
    call setCursor
    mov ah, 0x09
    mov al, 201
    mov bh, 0
    mov bl, 0x0B
    mov cx, 1
    int 0x10
    
    mov dl, 11
    call setCursor
    mov al, 205
    mov cx, 58
    int 0x10
    
    mov dl, 69
    call setCursor
    mov al, 187
    mov cx, 1
    int 0x10
    
    mov cx, 17
    mov dh, 6
.sideLoop:
    push cx
    mov dl, 10
    call setCursor
    mov ah, 0x09
    mov al, 186
    mov bh, 0
    mov bl, 0x0B
    mov cx, 1
    int 0x10
    
    mov dl, 69
    call setCursor
    int 0x10
    
    inc dh
    pop cx
    loop .sideLoop
    
    mov dh, 23
    mov dl, 10
    call setCursor
    mov ah, 0x09
    mov al, 200
    mov bh, 0
    mov bl, 0x0B
    mov cx, 1
    int 0x10
    
    mov dl, 11
    call setCursor
    mov al, 205
    mov cx, 58
    int 0x10
    
    mov dl, 69
    call setCursor
    mov al, 188
    mov cx, 1
    int 0x10
    
    ; Title (Bright Yellow)
    mov dh, 7
    mov dl, 22
    call setCursor
    mov si, welcomeMsg
    mov bl, 0x0E
    call printStringColor
    
    ; Rules title (Bright White)
    mov dh, 10
    mov dl, 26
    call setCursor
    mov si, rulesTitle
    mov bl, 0x0F
    call printStringColor
    
    ; Rule 1
    mov dh, 12
    mov dl, 24
    call setCursor
    mov si, rule1
    mov bl, 0x07
    call printStringColor
    
    ; Rule 2
    mov dh, 13
    mov dl, 26
    call setCursor
    mov si, rule2
    mov bl, 0x07
    call printStringColor
    
    ; Rule 3
    mov dh, 14
    mov dl, 29
    call setCursor
    mov si, rule3
    mov bl, 0x07
    call printStringColor
    
    ; Rule 4 - Brick Colors Title
    mov dh, 15
    mov dl, 25
    call setCursor
    mov si, rule4
    mov bl, 0x0F
    call printStringColor
    
    ; Red brick score (in RED color)
    mov dh, 16
    mov dl, 28
    call setCursor
    mov si, colorRed
    mov bl, 0x0C
    call printStringColor
    
    ; Yellow brick score (in YELLOW color)
    mov dh, 17
    mov dl, 25
    call setCursor
    mov si, colorYellow
    mov bl, 0x0E
    call printStringColor
    
    ; Green brick score (in GREEN color)
    mov dh, 18
    mov dl, 26
    call setCursor
    mov si, colorGreen
    mov bl, 0x0A
    call printStringColor
    
    ; Cyan brick score (in CYAN color)
    mov dh, 19
    mov dl, 27
    call setCursor
    mov si, colorCyan
    mov bl, 0x0B
    call printStringColor
    
    ; Rule 5
    mov dh, 20
    mov dl, 24
    call setCursor
    mov si, rule5
    mov bl, 0x07
    call printStringColor
    
    ; Controls (Bright Green)
    mov dh, 21
    mov dl, 27
    call setCursor
    mov si, startMsg
    mov bl, 0x0A
    call printStringColor
    
    ; Exit (Bright Red)
    mov dh, 22
    mov dl, 26
    call setCursor
    mov si, exitMsg
    mov bl, 0x0C
    call printStringColor
    
    popa
    ret

; ============= GAME OVER SCREEN =============
showGameOver:
    pusha
    
    mov ax, 0x0600
    mov bh, 0x00
    mov cx, 0x0000
    mov dx, 0x184F
    int 0x10
    
    ; Draw border (Cyan)
    mov dh, 7
    mov dl, 15
    call setCursor
    mov ah, 0x09
    mov al, 201
    mov bh, 0
    mov bl, 0x0B
    mov cx, 1
    int 0x10
    
    mov dh, 7
    mov dl, 16
    call setCursor
    mov ah, 0x09
    mov al, 205
    mov bh, 0
    mov bl, 0x0B
    mov cx, 48
    int 0x10
    
    mov dh, 7
    mov dl, 64
    call setCursor
    mov ah, 0x09
    mov al, 187
    mov bh, 0
    mov bl, 0x0B
    mov cx, 1
    int 0x10
    
    mov dh, 8
.loopVert:
    cmp dh, 16
    jge .drawBottom
    
    mov dl, 15
    call setCursor
    mov ah, 0x09
    mov al, 186
    mov bh, 0
    mov bl, 0x0B
    mov cx, 1
    int 0x10
    
    mov dl, 64
    call setCursor
    mov ah, 0x09
    mov al, 186
    mov bh, 0
    mov bl, 0x0B
    mov cx, 1
    int 0x10
    
    inc dh
    jmp .loopVert
    
.drawBottom:
    mov dh, 16
    mov dl, 15
    call setCursor
    mov ah, 0x09
    mov al, 200
    mov bh, 0
    mov bl, 0x0B
    mov cx, 1
    int 0x10
    
    mov dl, 16
    call setCursor
    mov ah, 0x09
    mov al, 205
    mov bh, 0
    mov bl, 0x0B
    mov cx, 48
    int 0x10
    
    mov dl, 64
    call setCursor
    mov ah, 0x09
    mov al, 188
    mov bh, 0
    mov bl, 0x0B
    mov cx, 1
    int 0x10
    
    cmp word [bricksRemaining], 0
    je .printWin
    
    ; GAME OVER (Bright Red)
    mov dh, 10
    mov dl, 31
    call setCursor
    mov si, gameOverMsg
    mov bl, 0x0C
    call printStringColor
    jmp .printScore
    
.printWin:
    ; YOU WIN (Bright Yellow)
    mov dh, 10
    mov dl, 32
    call setCursor
    mov si, winMsg
    mov bl, 0x0E
    call printStringColor
    
.printScore:
    ; FINAL SCORE (Bright White)
    mov dh, 12
    mov dl, 29
    call setCursor
    mov si, finalScoreMsg
    mov bl, 0x0F
    call printStringColor
    
    mov ax, [score]
    call printNumberWhite
    
    ; Play again message (White)
    mov dh, 14
    mov dl, 26
    call setCursor
    mov si, playAgainMsg
    mov bl, 0x0F
    call printStringColor
    
    popa
    ret

; ============= UTILITIES =============
setCursor:
    pusha
    mov ah, 0x02
    mov bh, 0
    int 0x10
    popa
    ret

printStringColor:
    pusha
    mov bh, 0
.loop:
    lodsb
    cmp al, 0
    je .done
    mov ah, 0x09
    mov cx, 1
    int 0x10
    
    push bx
    mov ah, 0x03
    mov bh, 0
    int 0x10
    inc dl
    mov ah, 0x02
    int 0x10
    pop bx
    
    jmp .loop
.done:
    popa
    ret

printNumberWhite:
    pusha
    mov bx, 10
    mov cx, 0
    
.convert:
    mov dx, 0
    div bx
    push dx
    inc cx
    cmp ax, 0
    jne .convert
    
.print:
    pop dx
    add dl, '0'
    mov al, dl
    mov ah, 0x09
    mov bh, 0
    mov bl, 0x0F
    push cx
    mov cx, 1
    int 0x10
    pop cx
    
    push cx
    mov ah, 0x03
    mov bh, 0
    int 0x10
    inc dl
    mov ah, 0x02
    int 0x10
    pop cx
    loop .print
    
    popa
    ret

waitForStart:
    mov ah, 0x00
    int 0x16
    ret

delay:
    pusha
    movzx ax, byte [gameSpeed]
    mov cx, ax
.outer:
    push cx
    mov cx, 0x8FFF
.loop:
    nop
    nop
    loop .loop
    pop cx
    loop .outer
    popa
    ret

; ============= SOUND =============
playPaddleSound:
    pusha
    mov al, 0xB6
    out 0x43, al
    mov ax, 1193
    out 0x42, al
    mov al, ah
    out 0x42, al
    in al, 0x61
    or al, 0x03
    out 0x61, al
    call soundDelay
    in al, 0x61
    and al, 0xFC
    out 0x61, al
    popa
    ret

playBounceSound:
    pusha
    mov al, 0xB6
    out 0x43, al
    mov ax, 796
    out 0x42, al
    mov al, ah
    out 0x42, al
    in al, 0x61
    or al, 0x03
    out 0x61, al
    call soundDelay
    in al, 0x61
    and al, 0xFC
    out 0x61, al
    popa
    ret

playBrickSound:
    pusha
    mov al, 0xB6
    out 0x43, al
    mov ax, 1491
    out 0x42, al
    mov al, ah
    out 0x42, al
    in al, 0x61
    or al, 0x03
    out 0x61, al
    call soundDelay
    in al, 0x61
    and al, 0xFC
    out 0x61, al
    popa
    ret

playLifeLostSound:
    pusha
    mov al, 0xB6
    out 0x43, al
    mov ax, 2386
    out 0x42, al
    mov al, ah
    out 0x42, al
    in al, 0x61
    or al, 0x03
    out 0x61, al
    mov cx, 3
.loop:
    push cx
    call soundDelay
    pop cx
    loop .loop
    in al, 0x61
    and al, 0xFC
    out 0x61, al
    popa
    ret

soundDelay:
    push cx
    mov cx, 0x1FFF
.loop:
    nop
    loop .loop
    pop cx
    ret

; ============= HIGH SCORE HANDLING =============
handleHighScore:
    pusha
    
    lea dx, [highFileName]
    mov al, 0
    mov ah, 0x3D
    int 0x21
    jc .create_file
    mov bx, ax
    lea dx, [highScoreBuf]
    mov cx, 2
    mov ah, 0x3F
    int 0x21
    mov ah, 0x3E
    int 0x21
    jmp .compare

.create_file:
    lea dx, [highFileName]
    mov cx, 0
    mov ah, 0x3C
    int 0x21
    jc .no_create
    mov bx, ax
    mov ax, 0
    mov dx, ax
    lea dx, [highScoreBuf]
    mov cx, 2
    mov ah, 0x40
    int 0x21
    mov ah, 0x3E
    int 0x21
    jmp .compare
    
.no_create:
    mov word [highScoreBuf], 0

.compare:
    mov ax, [score]
    mov bx, [highScoreBuf]
    cmp ax, bx
    jle .done_handle
    mov [highScoreBuf], ax
    lea dx, [highFileName]
    mov ah, 0x3D
    mov al, 0
    int 0x21
    jc .try_create2
    mov bx, ax
    jmp .write_score
    
.try_create2:
    lea dx, [highFileName]
    mov cx, 0
    mov ah, 0x3C
    int 0x21
    jc .done_handle
    mov bx, ax

.write_score:
    mov ah, 0x3E
    mov dx, bx
    int 0x21
    lea dx, [highFileName]
    mov al, 0
    mov ah, 0x3D
    int 0x21
    jc .done_handle
    mov bx, ax
    mov ah, 0x42
    mov al, 0
    mov cx, 0
    mov dx, 0
    int 0x21
    lea dx, [highScoreBuf]
    mov cx, 2
    mov ah, 0x40
    int 0x21
    mov ah, 0x3E
    int 0x21

.done_handle:
    popa
    ret