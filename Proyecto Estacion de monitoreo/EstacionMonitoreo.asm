TITLE Estacion de monitoreo (simulado con USB)
INCLUDE Irvine32.inc

USAR_MODULO_C = 1               ; 1 = valida con sensor_util.c (hibrido), 0 = valida en ASM

GetLogicalDrives PROTO
SetErrorMode     PROTO :DWORD
MoveFileExA      PROTO :PTR BYTE, :PTR BYTE, :DWORD
DeleteFileA      PROTO :PTR BYTE
IF USAR_MODULO_C
ValidarTemperatura PROTO :PTR BYTE, :DWORD
ENDIF

C_ESPERA  = lightGray + (black * 16)
C_DETECT  = cyan + (black * 16)
C_LEYENDO = white + (blue * 16)
C_OK      = lightGreen + (black * 16)
C_ERROR   = lightRed + (black * 16)
F_ESTADO  = 4
COL   = 2
ANCHO = 60
POLL  = 500
T_PAUSA = 1500
MAXLIN = 16

.data
titulo   BYTE "ESTACION DE MONITOREO (SIMULADO CON USB)   ESC = salir",0
blancos  BYTE ANCHO DUP(' '),0
mEspera  BYTE "Esperando memoria USB...",0
mDetect  BYTE "USB detectada: ",0
mLeyendo BYTE "Leyendo archivo...",0
mLectura BYTE "Lectura ",0
mSep     BYTE ": ",0
mGrados  BYTE " C",0
mFin     BYTE "Proceso terminado. Puede retirar la USB.",0
mErrAbr  BYTE "Error al abrir lecturas.csv",0
mErrLee  BYTE "Error al leer lecturas.csv",0
mErrEsc  BYTE "Error al escribir resultados.csv",0
rIni     BYTE "?:\sensor.ini",0
rCsv     BYTE "?:\lecturas.csv",0
rTmp     BYTE "?:\resultados.tmp",0
rRes     BYTE "?:\resultados.csv",0
kSitio   BYTE "SITIO=",0
kInter   BYTE "INTERVALO_MS=",0
encab    BYTE "sitio,numero,temperatura_c",13,10
LENC = $ - encab
vistas    DWORD ?
bitU      DWORD ?
sitio     BYTE 33 DUP(?)
lenSitio  DWORD ?
intervalo DWORD ?
hIn       DWORD ?
hOut      DWORD ?
nLeidos   DWORD ?
nEscritos DWORD ?
lenLinea  DWORD ?
numLect   DWORD ?
linea     BYTE MAXLIN + 1 DUP(?)
bufFila      BYTE 64 DUP(?)
buf       BYTE 2048 DUP(?)

.code
; Ciclo principal: detecta unidades nuevas con GetLogicalDrives y operaciones de bits
main PROC
    cld
    INVOKE SetErrorMode, 8001h
    call Clrscr
    mov  dx, (1 SHL 8) + COL
    call Gotoxy
    mov  edx, OFFSET titulo
    call WriteString
    INVOKE GetLogicalDrives
    mov  vistas, eax
Espera:
    mov  edx, OFFSET mEspera
    mov  eax, C_ESPERA
    call Estado
Sondeo:
    call Pausa
    INVOKE GetLogicalDrives
    and  vistas, eax
    mov  ebx, vistas
    not  ebx
    and  ebx, eax
    jz   Sondeo
    mov  eax, 700
    call Delay
    xor  esi, esi
Bits:
    bt   ebx, esi
    jnc  Sig
    mov  ecx, esi
    mov  eax, 1
    shl  eax, cl
    mov  bitU, eax
    or   vistas, eax
    mov  eax, esi
    add  al, 'A'
    call LeerPerfil
    jc   Sig
    call Sesion
Retiro:
    call Pausa
    INVOKE GetLogicalDrives
    test eax, bitU
    jnz  Retiro
    jmp  Espera
Sig:
    inc  esi
    cmp  esi, 26
    jb   Bits
    jmp  Sondeo
main ENDP

; Espera POLL ms y termina el programa si se presiono ESC
Pausa PROC USES eax edx
    call ReadKey
    jz   Sigue
    cmp  al, 27
    jne  Sigue
    mov  eax, lightGray
    call SetTextColor
    mov  dx, (F_ESTADO + 2) SHL 8
    call Gotoxy
    exit
Sigue:
    mov  eax, POLL
    call Delay
    ret
Pausa ENDP

; Abre AL:\sensor.ini y carga SITIO e INTERVALO_MS (CF=1 si no hay perfil)
LeerPerfil PROC USES ebx esi edi
    mov  rIni, al
    mov  rCsv, al
    mov  rTmp, al
    mov  rRes, al
    mov  edi, 4
Abrir:
    INVOKE CreateFile, ADDR rIni, GENERIC_READ, 3, 0, OPEN_EXISTING, 0, 0
    cmp  eax, INVALID_HANDLE_VALUE
    jne  Leer
    call Pausa
    dec  edi
    jnz  Abrir
    stc
    ret
Leer:
    mov  ebx, eax
    xor  edi, edi
LeeMas:
    lea  edx, buf[edi]
    mov  ecx, SIZEOF buf - 1
    sub  ecx, edi
    jz   Cierra
    INVOKE ReadFile, ebx, edx, ecx, ADDR nLeidos, 0
    test eax, eax
    jz   Cierra
    add  edi, nLeidos
    cmp  nLeidos, 0
    jne  LeeMas
Cierra:
    push eax
    INVOKE CloseHandle, ebx
    pop  eax
    test eax, eax
    jz   NoPerfil
    mov  buf[edi], 0
    mov  lenSitio, 0
    mov  intervalo, 2000
    mov  esi, OFFSET buf
OtraLinea:
    mov  edi, OFFSET kSitio
    call Prefijo
    jne  NoSitio
    xor  ecx, ecx
CopiaSitio:
    mov  al, [esi + ecx]
    cmp  al, ' '
    jbe  FinSitio
    cmp  ecx, 32
    jae  FinSitio
    mov  sitio[ecx], al
    inc  ecx
    jmp  CopiaSitio
FinSitio:
    mov  sitio[ecx], 0
    mov  lenSitio, ecx
    jmp  SigLinea
NoSitio:
    mov  edi, OFFSET kInter
    call Prefijo
    jne  SigLinea
    xor  eax, eax
Digito:
    movzx ecx, BYTE PTR [esi]
    sub  ecx, '0'
    cmp  ecx, 9
    ja   FinNumero
    imul eax, 10
    add  eax, ecx
    cmp  eax, 600000
    ja   SigLinea
    inc  esi
    jmp  Digito
FinNumero:
    cmp  eax, 100
    jb   SigLinea
    mov  intervalo, eax
SigLinea:
    mov  al, [esi]
    test al, al
    jz   FinIni
    inc  esi
    cmp  al, 10
    jne  SigLinea
    jmp  OtraLinea
FinIni:
    cmp  lenSitio, 1
    ret
NoPerfil:
    stc
    ret
LeerPerfil ENDP

; Compara sin mayusculas ESI con la clave EDI; si coincide avanza ESI (ZF=1)
Prefijo PROC USES eax ebx edi
    mov  ebx, esi
Compara:
    mov  al, [edi]
    test al, al
    jz   Coincide
    mov  ah, [ebx]
    cmp  ah, 'a'
    jb   Mayus
    sub  ah, 32
Mayus:
    cmp  al, ah
    jne  Sale
    inc  ebx
    inc  edi
    jmp  Compara
Coincide:
    mov  esi, ebx
Sale:
    ret
Prefijo ENDP

; Etapas 2 a 5: muestra el sitio, lee lecturas.csv por bloques y genera resultados.csv
Sesion PROC USES ebx esi edi
    mov  edx, OFFSET mDetect
    mov  eax, C_DETECT
    call Estado
    mov  edx, OFFSET sitio
    call WriteString
    mov  eax, T_PAUSA
    call Delay
    mov  hOut, INVALID_HANDLE_VALUE
    INVOKE CreateFile, ADDR rCsv, GENERIC_READ, 3, 0, OPEN_EXISTING, 0, 0
    mov  hIn, eax
    mov  edx, OFFSET mErrAbr
    cmp  eax, INVALID_HANDLE_VALUE
    je   Error
    mov  edx, OFFSET mLeyendo
    mov  eax, C_LEYENDO
    call Estado
    mov  eax, T_PAUSA
    call Delay
    INVOKE CreateFile, ADDR rTmp, GENERIC_WRITE, 0, 0, CREATE_ALWAYS, 0, 0
    mov  hOut, eax
    cmp  eax, INVALID_HANDLE_VALUE
    je   ErrEsc
    mov  edx, OFFSET encab
    mov  ecx, LENC
    call Escribir
    jc   ErrEsc
    mov  numLect, 0
    mov  lenLinea, 0
Bloque:
    INVOKE ReadFile, hIn, ADDR buf, SIZEOF buf, ADDR nLeidos, 0
    test eax, eax
    jz   ErrLee
    mov  ecx, nLeidos
    jecxz FinArchivo
    mov  esi, OFFSET buf
Caracter:
    mov  al, [esi]
    cmp  al, 10
    je   FinLinea
    cmp  al, 13
    je   FinLinea
    cmp  al, ' '
    jbe  SigCar
    cmp  al, 7Fh
    jae  SigCar
    mov  edx, lenLinea
    inc  lenLinea
    cmp  edx, MAXLIN
    jae  SigCar
    mov  linea[edx], al
    jmp  SigCar
FinLinea:
    call Procesar
    jc   ErrEsc
SigCar:
    inc  esi
    loop Caracter
    jmp  Bloque
FinArchivo:
    call Procesar
    jc   ErrEsc
    mov  edx, OFFSET mErrLee
    cmp  numLect, 0
    je   ErrBorra
    INVOKE CloseHandle, hOut
    mov  hOut, INVALID_HANDLE_VALUE
    test eax, eax
    jz   ErrEsc
    INVOKE MoveFileExA, ADDR rTmp, ADDR rRes, 9
    test eax, eax
    jz   ErrEsc
    call Cerrar
    mov  edx, OFFSET mFin
    mov  eax, C_OK
    jmp  Mostrar
ErrLee:
    mov  edx, OFFSET mErrLee
    jmp  ErrBorra
ErrEsc:
    mov  edx, OFFSET mErrEsc
ErrBorra:
    call Cerrar
    push edx
    INVOKE DeleteFileA, ADDR rTmp
    pop  edx
Error:
    mov  eax, C_ERROR
Mostrar:
    call Estado
    ret
Sesion ENDP

; Si el renglon es una temperatura la muestra, la guarda y espera el intervalo (CF=1 si falla la escritura)
Procesar PROC USES ecx esi edi
    mov  ecx, lenLinea
    mov  lenLinea, 0
    test ecx, ecx
    jz   Nada
    mov  esi, OFFSET linea
    call Validar
    test eax, eax
    jz   Nada
    inc  numLect
    mov  linea[ecx], 0
    mov  edx, OFFSET mLectura
    mov  eax, C_OK
    call Estado
    mov  eax, numLect
    call WriteDec
    mov  edx, OFFSET mSep
    call WriteString
    mov  edx, OFFSET linea
    call WriteString
    mov  edx, OFFSET mGrados
    call WriteString
    mov  edi, OFFSET bufFila
    push ecx
    mov  esi, OFFSET sitio
    mov  ecx, lenSitio
    rep  movsb
    mov  al, ','
    stosb
    mov  eax, numLect
    call Decimal
    mov  al, ','
    stosb
    pop  ecx
    mov  esi, OFFSET linea
    rep  movsb
    mov  ax, 0A0Dh
    stosw
    mov  edx, OFFSET bufFila
    mov  ecx, edi
    sub  ecx, edx
    call Escribir
    jc   Sale
    mov  eax, intervalo
    call Delay
Nada:
    clc
Sale:
    ret
Procesar ENDP

; Devuelve EAX=1 si ESI/ECX tiene el formato [+|-]digitos[.digitos]
Validar PROC USES ecx edx esi
IF USAR_MODULO_C
    INVOKE ValidarTemperatura, esi, ecx
ELSE
    cmp  ecx, 15
    ja   Invalida
    mov  al, [esi]
    cmp  al, '-'
    je   Signo
    cmp  al, '+'
    jne  Inicio
Signo:
    inc  esi
    dec  ecx
Inicio:
    xor  edx, edx
Revisa:
    jecxz Final
    lodsb
    dec  ecx
    cmp  al, '.'
    jne  Numero
    test dh, dh
    jnz  Invalida
    test dl, dl
    jz   Invalida
    mov  dx, 100h
    jmp  Revisa
Numero:
    sub  al, '0'
    cmp  al, 9
    ja   Invalida
    inc  dl
    jmp  Revisa
Final:
    test dl, dl
    jz   Invalida
    mov  eax, 1
    ret
Invalida:
    xor  eax, eax
ENDIF
    ret
Validar ENDP

; Escribe ECX bytes de EDX en el archivo de salida y comprueba los bytes guardados (CF=1 si falla)
Escribir PROC USES eax ecx edx
    push ecx
    INVOKE WriteFile, hOut, edx, ecx, ADDR nEscritos, 0
    pop  ecx
    test eax, eax
    jz   Falla
    cmp  ecx, nEscritos
    je   Listo
Falla:
    stc
Listo:
    ret
Escribir ENDP

; Convierte EAX a texto decimal a partir de EDI
Decimal PROC USES eax ecx edx
    mov  ecx, 10
    push -1
Divide:
    xor  edx, edx
    div  ecx
    push edx
    test eax, eax
    jnz  Divide
Saca:
    pop  eax
    cmp  eax, -1
    je   Fin
    add  al, '0'
    stosb
    jmp  Saca
Fin:
    ret
Decimal ENDP

; Cierra los archivos que sigan abiertos
Cerrar PROC USES eax ecx edx
    cmp  hIn, INVALID_HANDLE_VALUE
    je   Salida
    INVOKE CloseHandle, hIn
    mov  hIn, INVALID_HANDLE_VALUE
Salida:
    cmp  hOut, INVALID_HANDLE_VALUE
    je   Listo
    INVOKE CloseHandle, hOut
    mov  hOut, INVALID_HANDLE_VALUE
Listo:
    ret
Cerrar ENDP

; Limpia el renglon de estado y escribe EDX con el color EAX
Estado PROC USES eax edx
    push eax
    mov  eax, C_ESPERA
    call SetTextColor
    call IrEstado
    push edx
    mov  edx, OFFSET blancos
    call WriteString
    pop  edx
    pop  eax
    call SetTextColor
    call IrEstado
    call WriteString
    ret
Estado ENDP

; Coloca el cursor al inicio del renglon de estado
IrEstado PROC USES edx
    mov  dx, (F_ESTADO SHL 8) + COL
    call Gotoxy
    ret
IrEstado ENDP

END main