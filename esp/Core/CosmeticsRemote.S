// Generated from CosmeticsRemote.c; one signed RX page, no external relocations.
.section __TEXT,__cosmetics,regular,pure_instructions
.p2align 14
.globl _CosmeticsRemoteStart
.globl _CosmeticsRemoteEnd
_CosmeticsRemoteStart:
 adr x2, _CosmeticsRemoteEnd
 b _CosmeticsRemoteDispatch
	.p2align	3, 0x0                          ; -- Begin function CosmeticsRemoteDispatch
lCPI0_0:
	.long	1                               ; 0x1
	.long	0                               ; 0x0
lCPI0_1:
	.long	2                               ; 0x2
	.long	0                               ; 0x0
	.private_extern	_CosmeticsRemoteDispatch
	.globl	_CosmeticsRemoteDispatch
	.p2align	2
_CosmeticsRemoteDispatch:               ; @CosmeticsRemoteDispatch
; %bb.0:
	sub	sp, sp, #304
	stp	x28, x27, [sp, #208]            ; 16-byte Folded Spill
	stp	x26, x25, [sp, #224]            ; 16-byte Folded Spill
	stp	x24, x23, [sp, #240]            ; 16-byte Folded Spill
	stp	x22, x21, [sp, #256]            ; 16-byte Folded Spill
	stp	x20, x19, [sp, #272]            ; 16-byte Folded Spill
	stp	x29, x30, [sp, #288]            ; 16-byte Folded Spill
	add	x29, sp, #288
	mov	x19, x2
	ldr	x8, [x2, #8]
	cbz	x8, LBB0_2
; %bb.1:
	blr	x8
LBB0_2:
	ldr	x8, [x19, #16]
	cmp	x8, #0
	csel	x19, x19, x8, eq
	ldr	x8, [x19]
	mov	x9, #12849                      ; =0x3231
	movk	x9, #21298, lsl #16
	movk	x9, #17231, lsl #32
	movk	x9, #19802, lsl #48
	cmp	x8, x9
	b.ne	LBB0_45
; %bb.3:
	ldr	x8, [x19, #24]
	cbz	x8, LBB0_45
; %bb.4:
	ldr	w9, [x19, #376]
	cbnz	w9, LBB0_45
; %bb.5:
	blr	x8
	add	x8, x19, #296
	ldar	x8, [x8]
	cmp	x8, #0
	ccmp	x0, x8, #2, ne
	b.lo	LBB0_12
; %bb.6:
	ldr	w8, [x19, #380]
	cbnz	w8, LBB0_45
; %bb.7:
	mov	w8, #1                          ; =0x1
	str	w8, [x19, #376]
	add	x20, x19, #328
LBB0_8:                                 ; =>This Inner Loop Header: Depth=1
	ldxr	w8, [x20]
	add	w8, w8, #1
	stlxr	w9, w8, [x20]
	cbnz	w9, LBB0_8
; %bb.9:
	mov	x0, x19
	mov	w1, #-1                         ; =0xffffffff
	bl	_restore
	mov	w8, #7                          ; =0x7
	str	w8, [x19, #332]
LBB0_10:                                ; =>This Inner Loop Header: Depth=1
	ldxr	w8, [x20]
	add	w8, w8, #1
	stlxr	w9, w8, [x20]
	cbnz	w9, LBB0_10
; %bb.11:
	mov	w8, #1                          ; =0x1
	str	w8, [x19, #380]
	b	LBB0_44
LBB0_12:
	mov	x20, x0
	add	x8, x19, #31, lsl #12           ; =126976
	add	x21, x8, #2156
	add	x8, x19, #28, lsl #12           ; =114688
	add	x25, x8, #432
	ldr	x8, [x19, #368]
	cmp	x0, x8
	b.hs	LBB0_22
; %bb.13:
	mov	w8, #1                          ; =0x1
	str	w8, [x19, #376]
	ldr	w8, [x25, #284]
	cbz	w8, LBB0_15
; %bb.14:
	mov	x0, x19
	bl	_backTick
LBB0_15:
	ldr	w8, [x21]
	cbz	w8, LBB0_44
; %bb.16:
	mov	x21, #0                         ; =0x0
	add	x8, x19, #37, lsl #12           ; =151552
	add	x22, x8, #3572
Lloh0:
	adrp	x20, l_.str@PAGE
Lloh1:
	add	x20, x20, l_.str@PAGEOFF
LBB0_17:                                ; =>This Inner Loop Header: Depth=1
	cmp	x21, #176
	b.eq	LBB0_44
; %bb.18:                               ;   in Loop: Header=BB0_17 Depth=1
	ldr	w0, [x22, x21]
	cbz	w0, LBB0_20
; %bb.19:                               ;   in Loop: Header=BB0_17 Depth=1
	bl	_OUTLINED_FUNCTION_15
	mov	x1, x0
	b	LBB0_21
LBB0_20:                                ;   in Loop: Header=BB0_17 Depth=1
	mov	x1, #0                          ; =0x0
LBB0_21:                                ;   in Loop: Header=BB0_17 Depth=1
	bl	_OUTLINED_FUNCTION_59
	add	x21, x21, #88
	b	LBB0_17
LBB0_22:
	add	x8, sp, #80
	add	x22, x8, #12
	add	x24, x8, #48
	ldr	x8, [x19, #32]
	mov	w9, #10                         ; =0xa
	udiv	x8, x8, x9
	add	x8, x8, x20
Lloh2:
	adrp	x9, lCPI0_0@PAGE
Lloh3:
	ldr	d0, [x9, lCPI0_0@PAGEOFF]
	str	d0, [x19, #376]
	add	x23, x19, #328
	ldr	x9, [x19, #360]
	add	x9, x9, #1
	stp	x9, x8, [x19, #360]
LBB0_23:                                ; =>This Inner Loop Header: Depth=1
	ldxr	w8, [x23]
	add	w8, w8, #1
	stlxr	w9, w8, [x23]
	cbnz	w9, LBB0_23
; %bb.24:
	str	wzr, [x19, #384]
	ldr	x8, [x19, #416]
	cbnz	x8, LBB0_26
; %bb.25:
Lloh4:
	adrp	x1, l_.str.68@PAGE
Lloh5:
	add	x1, x1, l_.str.68@PAGEOFF
Lloh6:
	adrp	x2, l_.str.69@PAGE
Lloh7:
	add	x2, x2, l_.str.69@PAGEOFF
	bl	_OUTLINED_FUNCTION_28
	str	x0, [x19, #416]
LBB0_26:
	ldr	x8, [x19, #424]
	cbnz	x8, LBB0_28
; %bb.27:
Lloh8:
	adrp	x1, l_.str.68@PAGE
Lloh9:
	add	x1, x1, l_.str.68@PAGEOFF
Lloh10:
	adrp	x2, l_.str.70@PAGE
Lloh11:
	add	x2, x2, l_.str.70@PAGEOFF
	bl	_OUTLINED_FUNCTION_28
	str	x0, [x19, #424]
LBB0_28:
	ldr	x8, [x19, #392]
	cbnz	x8, LBB0_30
; %bb.29:
Lloh12:
	adrp	x1, l_.str.68@PAGE
Lloh13:
	add	x1, x1, l_.str.68@PAGEOFF
Lloh14:
	adrp	x2, l_.str.71@PAGE
Lloh15:
	add	x2, x2, l_.str.71@PAGEOFF
	bl	_OUTLINED_FUNCTION_41
	str	x0, [x19, #392]
LBB0_30:
	ldr	x8, [x19, #400]
	cbnz	x8, LBB0_32
; %bb.31:
Lloh16:
	adrp	x1, l_.str.68@PAGE
Lloh17:
	add	x1, x1, l_.str.68@PAGEOFF
Lloh18:
	adrp	x2, l_.str.72@PAGE
Lloh19:
	add	x2, x2, l_.str.72@PAGEOFF
	bl	_OUTLINED_FUNCTION_41
	str	x0, [x19, #400]
LBB0_32:
	ldr	x8, [x19, #408]
	cbz	x8, LBB0_34
; %bb.33:
	mov	w9, #0                          ; =0x0
	b	LBB0_35
LBB0_34:
Lloh20:
	adrp	x1, l_.str.73@PAGE
Lloh21:
	add	x1, x1, l_.str.73@PAGEOFF
Lloh22:
	adrp	x2, l_.str.74@PAGE
Lloh23:
	add	x2, x2, l_.str.74@PAGEOFF
	bl	_OUTLINED_FUNCTION_41
	str	x0, [x19, #408]
	cmp	x0, #0
	cset	w9, eq
LBB0_35:
	ldr	x1, [x19, #392]
	cbz	x1, LBB0_42
; %bb.36:
	ldr	x8, [x19, #400]
	cmp	x8, #0
	cset	w10, eq
	orr	w9, w10, w9
	tbnz	w9, #0, LBB0_42
; %bb.37:
	ldr	x9, [x19, #416]
	cbz	x9, LBB0_42
; %bb.38:
	ldr	x9, [x19, #424]
	cbz	x9, LBB0_42
; %bb.39:
	ldr	w9, [x25]
	cmp	w9, #1
	stp	x21, x25, [sp, #40]             ; 16-byte Folded Spill
	str	x22, [sp, #32]                  ; 8-byte Folded Spill
	b.ls	LBB0_46
; %bb.40:
	str	x24, [sp, #24]                  ; 8-byte Folded Spill
LBB0_41:
	mov	w21, #1                         ; =0x1
	b	LBB0_115
LBB0_42:
	str	wzr, [x19, #332]
LBB0_43:                                ; =>This Inner Loop Header: Depth=1
	ldxr	w8, [x23]
	add	w8, w8, #1
	stlxr	w9, w8, [x23]
	cbnz	w9, LBB0_43
LBB0_44:
	str	wzr, [x19, #376]
LBB0_45:
	ldp	x29, x30, [sp, #288]            ; 16-byte Folded Reload
	ldp	x20, x19, [sp, #272]            ; 16-byte Folded Reload
	ldp	x22, x21, [sp, #256]            ; 16-byte Folded Reload
	ldp	x24, x23, [sp, #240]            ; 16-byte Folded Reload
	ldp	x26, x25, [sp, #224]            ; 16-byte Folded Reload
	ldp	x28, x27, [sp, #208]            ; 16-byte Folded Reload
	add	sp, sp, #304
	ret
LBB0_46:
	b.ne	LBB0_59
; %bb.47:
	ldr	w0, [x21, #132]
	str	x24, [sp, #24]                  ; 8-byte Folded Spill
	cbz	w0, LBB0_93
LBB0_48:
	bl	_OUTLINED_FUNCTION_15
	mov	x21, x0
LBB0_49:
	add	x8, x19, #37, lsl #12           ; =151552
	add	x28, x8, #3748
	mov	w24, #128                       ; =0x80
Lloh24:
	adrp	x22, l_.str.78@PAGE
Lloh25:
	add	x22, x22, l_.str.78@PAGEOFF
Lloh26:
	adrp	x25, l_.str.81@PAGE
Lloh27:
	add	x25, x25, l_.str.81@PAGEOFF
	cbz	w24, LBB0_57
LBB0_50:                                ; =>This Inner Loop Header: Depth=1
	bl	_OUTLINED_FUNCTION_13
	mov	x2, x22
	bl	_OUTLINED_FUNCTION_3
	cbz	x0, LBB0_57
; %bb.51:                               ;   in Loop: Header=BB0_50 Depth=1
	bl	_OUTLINED_FUNCTION_34
	ldrb	w8, [x0]
	cbz	w8, LBB0_101
; %bb.52:                               ;   in Loop: Header=BB0_50 Depth=1
	bl	_OUTLINED_FUNCTION_13
Lloh28:
	adrp	x2, l_.str.79@PAGE
Lloh29:
	add	x2, x2, l_.str.79@PAGEOFF
	bl	_OUTLINED_FUNCTION_3
	mov	x27, x0
	bl	_OUTLINED_FUNCTION_23
Lloh30:
	adrp	x2, l_.str.80@PAGE
Lloh31:
	add	x2, x2, l_.str.80@PAGEOFF
	bl	_number
	mov	x26, x0
	bl	_OUTLINED_FUNCTION_23
	mov	x2, x25
	bl	_byte
	cbz	w26, LBB0_56
; %bb.53:                               ;   in Loop: Header=BB0_50 Depth=1
	sub	w8, w0, #15
	sub	w9, w0, #9
	cmn	w8, #14
	ccmp	w9, #2, #0, hs
	b.lo	LBB0_56
; %bb.54:                               ;   in Loop: Header=BB0_50 Depth=1
	ldr	w8, [x19, #340]
	cmp	w8, #8, lsl #12                 ; =32768
	b.hs	LBB0_104
; %bb.55:                               ;   in Loop: Header=BB0_50 Depth=1
	add	w9, w8, #1
	str	w9, [x19, #340]
	mov	w9, #12                         ; =0xc
	umaddl	x8, w8, w9, x28
	stp	w26, wzr, [x8]
	strb	w0, [x8, #9]
	mov	w9, #2                          ; =0x2
	strb	w9, [x8, #8]
	strb	wzr, [x8, #10]
LBB0_56:                                ;   in Loop: Header=BB0_50 Depth=1
	sub	w24, w24, #1
	cbnz	w24, LBB0_50
LBB0_57:
	mov	w21, #9                         ; =0x9
LBB0_58:
	ldr	x25, [sp, #48]                  ; 8-byte Folded Reload
	b	LBB0_115
LBB0_59:
	ldr	w0, [x25, #8]
	cbz	w0, LBB0_96
LBB0_60:
	bl	_OUTLINED_FUNCTION_15
	cbz	x0, LBB0_100
; %bb.61:
	str	x24, [sp, #24]                  ; 8-byte Folded Spill
	ldr	w8, [x25, #4]
	add	w9, w8, #256
	ldr	w10, [x25, #12]
	cmp	w9, w10
	csel	w26, w9, w10, lo
	add	x24, x0, #32
	add	x9, x19, #37, lsl #12           ; =151552
	add	x22, x9, #3748
	mov	w9, #50020                      ; =0xc364
	movk	w9, #1, lsl #16
	add	x9, x19, x9
	str	x9, [sp, #16]                   ; 8-byte Folded Spill
Lloh32:
	adrp	x21, l_.str.80@PAGE
Lloh33:
	add	x21, x21, l_.str.80@PAGEOFF
LBB0_62:                                ; =>This Loop Header: Depth=1
                                        ;     Child Loop BB0_88 Depth 2
	cmp	w8, w26
	b.hs	LBB0_106
; %bb.63:                               ;   in Loop: Header=BB0_62 Depth=1
	add	w8, w8, w8, lsl #1
	lsl	w8, w8, #3
	add	x28, x24, x8
	sub	x0, x29, #112
	mov	x1, x28
	bl	_OUTLINED_FUNCTION_54
	sub	x0, x29, #100
	add	x1, x28, #8
	bl	_OUTLINED_FUNCTION_54
	add	x0, sp, #80
	add	x1, x28, #16
	bl	_OUTLINED_FUNCTION_36
	ldur	w8, [x29, #-112]
	tbnz	w8, #31, LBB0_84
; %bb.64:                               ;   in Loop: Header=BB0_62 Depth=1
	ldur	w8, [x29, #-100]
	cbz	w8, LBB0_84
; %bb.65:                               ;   in Loop: Header=BB0_62 Depth=1
	ldr	x1, [sp, #80]
	cbz	x1, LBB0_84
; %bb.66:                               ;   in Loop: Header=BB0_62 Depth=1
	bl	_OUTLINED_FUNCTION_30
	ldur	w8, [x29, #-100]
	cmp	w0, w8
	b.ne	LBB0_84
; %bb.67:                               ;   in Loop: Header=BB0_62 Depth=1
	ldr	w8, [x19, #340]
	cmp	w8, #8, lsl #12                 ; =32768
	b.eq	LBB0_105
; %bb.68:                               ;   in Loop: Header=BB0_62 Depth=1
	mov	w9, #12                         ; =0xc
	umaddl	x28, w8, w9, x22
	str	w0, [x28]
	ldr	x25, [sp, #48]                  ; 8-byte Folded Reload
	ldr	w8, [x25]
	cbz	w8, LBB0_70
; %bb.69:                               ;   in Loop: Header=BB0_62 Depth=1
	mov	x27, x28
	str	wzr, [x27, #4]!
	b	LBB0_71
LBB0_70:                                ;   in Loop: Header=BB0_62 Depth=1
	bl	_OUTLINED_FUNCTION_64
Lloh34:
	adrp	x2, l_.str.1@PAGE
Lloh35:
	add	x2, x2, l_.str.1@PAGEOFF
	bl	_number
	ldr	w8, [x25]
	mov	x27, x28
	str	w0, [x27, #4]!
	cbz	w8, LBB0_74
LBB0_71:                                ;   in Loop: Header=BB0_62 Depth=1
	bl	_OUTLINED_FUNCTION_64
Lloh36:
	adrp	x2, l_.str.81@PAGE
Lloh37:
	add	x2, x2, l_.str.81@PAGEOFF
	bl	_byte
	ldr	w8, [x25]
	mov	x25, x28
	strb	w0, [x25, #9]!
	cbz	w8, LBB0_73
; %bb.72:                               ;   in Loop: Header=BB0_62 Depth=1
	mov	w8, #2                          ; =0x2
	strb	w8, [x28, #8]
	strb	wzr, [x28, #10]
	b	LBB0_80
LBB0_73:                                ;   in Loop: Header=BB0_62 Depth=1
	ldr	w0, [x27]
	b	LBB0_75
LBB0_74:                                ;   in Loop: Header=BB0_62 Depth=1
	mov	x25, x28
	strb	wzr, [x25, #9]!
LBB0_75:                                ;   in Loop: Header=BB0_62 Depth=1
	cmp	w0, #1
	cset	w8, eq
	strb	w8, [x28, #8]
	bl	_OUTLINED_FUNCTION_64
Lloh38:
	adrp	x2, l_.str.86@PAGE
Lloh39:
	add	x2, x2, l_.str.86@PAGEOFF
	bl	_byte
	ldrb	w8, [x28, #8]
	strb	w0, [x28, #10]
	cmp	w8, #1
	b.hi	LBB0_78
; %bb.76:                               ;   in Loop: Header=BB0_62 Depth=1
	bl	_OUTLINED_FUNCTION_64
Lloh40:
	adrp	x2, l_.str.29@PAGE
Lloh41:
	add	x2, x2, l_.str.29@PAGEOFF
	bl	_number
	cbz	w0, LBB0_84
; %bb.77:                               ;   in Loop: Header=BB0_62 Depth=1
	ldrb	w8, [x28, #8]
	cbz	w8, LBB0_85
LBB0_78:                                ;   in Loop: Header=BB0_62 Depth=1
	cmp	w8, #2
	b.ne	LBB0_83
; %bb.79:                               ;   in Loop: Header=BB0_62 Depth=1
	ldrb	w0, [x25]
LBB0_80:                                ;   in Loop: Header=BB0_62 Depth=1
	and	w8, w0, #0xff
	cmp	w8, #14
	b.hi	LBB0_84
; %bb.81:                               ;   in Loop: Header=BB0_62 Depth=1
	cmp	w8, #10
	b.hi	LBB0_83
; %bb.82:                               ;   in Loop: Header=BB0_62 Depth=1
	mov	w9, #1                          ; =0x1
	lsl	w8, w9, w8
	mov	w9, #1537                       ; =0x601
	tst	w8, w9
	b.ne	LBB0_84
LBB0_83:                                ;   in Loop: Header=BB0_62 Depth=1
	ldr	w8, [x19, #340]
	add	w8, w8, #1
	str	w8, [x19, #340]
LBB0_84:                                ;   in Loop: Header=BB0_62 Depth=1
	ldr	x25, [sp, #48]                  ; 8-byte Folded Reload
	ldr	w8, [x25, #4]
	add	w8, w8, #1
	str	w8, [x25, #4]
	b	LBB0_62
LBB0_85:                                ;   in Loop: Header=BB0_62 Depth=1
	ldr	w8, [x27]
	cmp	w8, #2
	b.lo	LBB0_84
; %bb.86:                               ;   in Loop: Header=BB0_62 Depth=1
	ldr	w9, [x19, #340]
	add	w9, w9, #1
	str	w9, [x19, #340]
	ldr	x9, [sp, #48]                   ; 8-byte Folded Reload
	ldr	w9, [x9, #292]
	cmp	w9, #127
	b.hi	LBB0_84
; %bb.87:                               ;   in Loop: Header=BB0_62 Depth=1
	add	x9, x9, #1
	mov	w10, #50020                     ; =0xc364
	movk	w10, #1, lsl #16
LBB0_88:                                ;   Parent Loop BB0_62 Depth=1
                                        ; =>  This Inner Loop Header: Depth=2
	subs	x9, x9, #1
	b.eq	LBB0_90
; %bb.89:                               ;   in Loop: Header=BB0_88 Depth=2
	ldr	w11, [x19, x10]
	add	x10, x10, #100
	cmp	w11, w8
	b.ne	LBB0_88
	b	LBB0_84
LBB0_90:                                ;   in Loop: Header=BB0_62 Depth=1
	mov	x0, x19
Lloh42:
	adrp	x1, l_.str.87@PAGE
Lloh43:
	add	x1, x1, l_.str.87@PAGEOFF
	bl	_model
	mov	x1, x0
	sub	x8, x29, #96
	str	x27, [x8]
	bl	_OUTLINED_FUNCTION_38
Lloh44:
	adrp	x2, l_.str.88@PAGE
Lloh45:
	add	x2, x2, l_.str.88@PAGEOFF
	bl	_OUTLINED_FUNCTION_10
	cbz	x0, LBB0_84
; %bb.91:                               ;   in Loop: Header=BB0_62 Depth=1
	ldr	w8, [x0, #16]
	sub	w9, w8, #1
	cmp	w9, #510
	b.hi	LBB0_84
; %bb.92:                               ;   in Loop: Header=BB0_62 Depth=1
	ldr	x11, [sp, #48]                  ; 8-byte Folded Reload
	ldr	w9, [x11, #292]
	add	w10, w9, #1
	str	w10, [x11, #292]
	ldr	x10, [sp, #16]                  ; 8-byte Folded Reload
	mov	w11, #100                       ; =0x64
	umaddl	x28, w9, w11, x10
	ldr	w9, [x27]
	str	w9, [x28], #4
	cmp	w8, #47
	mov	w9, #47                         ; =0x2f
	csel	w25, w8, w9, lo
	lsl	w2, w25, #1
	add	x1, x0, #20
	mov	x0, x28
	bl	_copy
	strh	wzr, [x28, w25, uxtw #1]
	b	LBB0_84
LBB0_93:
Lloh46:
	adrp	x2, l_.str.76@PAGE
Lloh47:
	add	x2, x2, l_.str.76@PAGEOFF
	mov	x0, x19
	mov	x1, x8
	bl	_OUTLINED_FUNCTION_3
	mov	x1, x0
Lloh48:
	adrp	x2, l_.str.77@PAGE
Lloh49:
	add	x2, x2, l_.str.77@PAGEOFF
	mov	x0, x19
	bl	_OUTLINED_FUNCTION_3
	cbz	x0, LBB0_114
; %bb.94:
	ldr	x8, [x19, #184]
	bl	_OUTLINED_FUNCTION_18
	str	w0, [x21, #132]
	cbnz	w0, LBB0_48
; %bb.95:
	mov	x21, #0                         ; =0x0
	b	LBB0_49
LBB0_96:
Lloh50:
	adrp	x2, l_.str.83@PAGE
Lloh51:
	add	x2, x2, l_.str.83@PAGEOFF
	mov	x0, x19
	bl	_OUTLINED_FUNCTION_3
	mov	x22, x0
Lloh52:
	adrp	x2, l_.str.84@PAGE
Lloh53:
	add	x2, x2, l_.str.84@PAGEOFF
	bl	_OUTLINED_FUNCTION_14
	bl	_ref
	cbnz	x0, LBB0_98
; %bb.97:
Lloh54:
	adrp	x2, l_.str.85@PAGE
Lloh55:
	add	x2, x2, l_.str.85@PAGEOFF
	bl	_OUTLINED_FUNCTION_14
	bl	_ref
	cbz	x0, LBB0_113
LBB0_98:
	mov	x21, x0
	bl	_OUTLINED_FUNCTION_45
	cmp	x0, #32, lsl #12                ; =131072
	b.hi	LBB0_100
; %bb.99:
	mov	x22, x0
	bl	_OUTLINED_FUNCTION_9
	stp	w0, w22, [x25, #8]
	str	wzr, [x25, #4]
	cbnz	w0, LBB0_60
LBB0_100:
	mov	w8, #6                          ; =0x6
	str	w8, [x19, #332]
	b	LBB0_43
LBB0_101:
	ldr	x21, [sp, #40]                  ; 8-byte Folded Reload
	ldr	w0, [x21, #132]
	cbz	w0, LBB0_103
; %bb.102:
	bl	_OUTLINED_FUNCTION_19
LBB0_103:
	str	wzr, [x21, #132]
	mov	w8, #2                          ; =0x2
	ldr	x25, [sp, #48]                  ; 8-byte Folded Reload
	str	w8, [x25]
	b	LBB0_41
LBB0_104:
	mov	w21, #1                         ; =0x1
	str	w21, [x19, #356]
	b	LBB0_58
LBB0_105:
	mov	w8, #1                          ; =0x1
	str	w8, [x19, #356]
	ldr	x25, [sp, #48]                  ; 8-byte Folded Reload
	ldr	w8, [x25, #4]
LBB0_106:
	ldr	w9, [x25, #12]
	cmp	w8, w9
	b.hs	LBB0_108
; %bb.107:
	ldr	w8, [x19, #340]
	cmp	w8, #8, lsl #12                 ; =32768
	b.ne	LBB0_111
LBB0_108:
	ldr	w0, [x25, #8]
	cbz	w0, LBB0_110
; %bb.109:
	bl	_OUTLINED_FUNCTION_19
LBB0_110:
	str	wzr, [x25, #8]
	ldr	w8, [x25]
	add	w8, w8, #1
	str	w8, [x25]
	b	LBB0_112
LBB0_111:
	ldr	w8, [x25]
LBB0_112:
	cmp	w8, #1
	mov	w8, #9                          ; =0x9
	csinc	w21, w8, wzr, ls
	b	LBB0_115
LBB0_113:
	str	x24, [sp, #24]                  ; 8-byte Folded Spill
LBB0_114:
	mov	w21, #9                         ; =0x9
LBB0_115:
	add	x22, x19, #304
	ldar	w24, [x22]
	add	x0, sp, #60
	add	x1, x19, #308
	mov	w2, #16                         ; =0x10
	bl	_copy
	tbnz	w24, #0, LBB0_131
; %bb.116:
	ldar	w8, [x22]
	cmp	w24, w8
	b.ne	LBB0_131
; %bb.117:
	ldr	w8, [sp, #60]
	ldr	w9, [x19, #336]
	cmp	w8, w9
	b.eq	LBB0_131
; %bb.118:
	str	w8, [x19, #336]
	ldp	w9, w8, [sp, #64]
	sub	w10, w9, #3
	cmp	w10, #1
	b.hi	LBB0_120
; %bb.119:
	cmp	w9, #3
	csinv	w1, w8, wzr, ne
	mov	x0, x19
	bl	_restore
	mov	w8, #5                          ; =0x5
	b	LBB0_130
LBB0_120:
	cmp	w9, #2
	ccmp	w8, #2, #2, eq
	b.ls	LBB0_127
; %bb.121:
	cmp	w9, #1
	b.ne	LBB0_131
; %bb.122:
	ldr	w0, [x25, #8]
	cbz	w0, LBB0_124
; %bb.123:
	bl	_OUTLINED_FUNCTION_19
LBB0_124:
	ldp	x8, x9, [sp, #40]               ; 16-byte Folded Reload
	str	wzr, [x9, #8]
	ldr	w0, [x8, #132]
	cbz	w0, LBB0_126
; %bb.125:
	bl	_OUTLINED_FUNCTION_19
LBB0_126:
	ldp	x8, x25, [sp, #40]              ; 16-byte Folded Reload
	str	wzr, [x8, #132]
	str	wzr, [x19, #340]
	mov	w8, #9                          ; =0x9
	str	xzr, [x25]
	b	LBB0_130
LBB0_127:
	ldr	w9, [sp, #72]
	stp	w9, w8, [x25, #16]
	str	wzr, [x25, #24]
	cmp	w8, #2
	b.ne	LBB0_129
; %bb.128:
	str	wzr, [x25, #304]
	ldr	x8, [sp, #40]                   ; 8-byte Folded Reload
	str	wzr, [x8, #124]
LBB0_129:
	mov	w8, #8                          ; =0x8
LBB0_130:
	str	w8, [x19, #332]
LBB0_131:
	ldr	w22, [x25, #16]
	cbz	w22, LBB0_135
; %bb.132:
	ldr	w8, [x25, #20]
	cmp	w8, #1
	b.eq	LBB0_138
; %bb.133:
	cbnz	w8, LBB0_145
; %bb.134:
	bl	_OUTLINED_FUNCTION_66
	bl	_gun
	b	LBB0_139
LBB0_135:
	ldr	x22, [sp, #40]                  ; 8-byte Folded Reload
	ldr	w1, [x22]
	cbz	w1, LBB0_147
; %bb.136:
	mov	x0, x19
	bl	_fist
	cmp	w0, #2
	b.eq	LBB0_159
; %bb.137:
	str	w0, [x19, #332]
	b	LBB0_159
LBB0_138:
	bl	_OUTLINED_FUNCTION_66
	bl	_fist
LBB0_139:
	str	w0, [x19, #332]
	cmp	w0, #2
	ldr	x22, [sp, #40]                  ; 8-byte Folded Reload
	b.ne	LBB0_143
; %bb.140:
	ldp	w1, w8, [x25, #16]
	add	x8, x19, x8, lsl #2
	str	w1, [x8, #344]
	ldr	w8, [x25, #20]
	cbz	w8, LBB0_150
; %bb.141:
	cmp	w8, #1
	b.ne	LBB0_157
; %bb.142:
	str	w1, [x22]
	b	LBB0_157
LBB0_143:
	and	w8, w0, #0xfffffffd
	cmp	w8, #4
	b.eq	LBB0_158
; %bb.144:
	ldr	w8, [x25, #24]
	add	w8, w8, #1
	str	w8, [x25, #24]
	cmp	w8, #480
	b.hs	LBB0_158
	b	LBB0_159
LBB0_145:
	stur	wzr, [x29, #-120]
	sub	x1, x29, #116
	bl	_OUTLINED_FUNCTION_61
	mov	x21, x0
	cbz	x0, LBB0_205
; %bb.146:
	ldur	w2, [x29, #-116]
	sub	x3, x29, #120
	bl	_OUTLINED_FUNCTION_13
	bl	_clothes
	mov	x24, x0
	ldur	w28, [x29, #-120]
	b	LBB0_206
LBB0_147:
	ldr	w8, [x19, #332]
	cmp	w8, #9
	b.hi	LBB0_159
; %bb.148:
	mov	w9, #1                          ; =0x1
	lsl	w8, w9, w8
	mov	w9, #641                        ; =0x281
	tst	w8, w9
	b.eq	LBB0_159
; %bb.149:
	str	w21, [x19, #332]
	b	LBB0_159
LBB0_150:
	bl	_OUTLINED_FUNCTION_31
	mov	x1, x0
Lloh56:
	adrp	x21, l_.str.1@PAGE
Lloh57:
	add	x21, x21, l_.str.1@PAGEOFF
	bl	_OUTLINED_FUNCTION_30
	mov	x22, x0
	mov	x24, #0                         ; =0x0
	add	x8, x19, #28, lsl #12           ; =114688
	add	x25, x8, #460
LBB0_151:                               ; =>This Inner Loop Header: Depth=1
	ldr	x8, [sp, #48]                   ; 8-byte Folded Reload
	ldr	w8, [x8, #284]
	cmp	x24, x8
	b.hs	LBB0_154
; %bb.152:                              ;   in Loop: Header=BB0_151 Depth=1
	ldr	w1, [x25, x24, lsl #2]
	bl	_OUTLINED_FUNCTION_31
	bl	_OUTLINED_FUNCTION_16
	mov	x2, x21
	bl	_number
	cmp	w0, w22
	b.eq	LBB0_154
; %bb.153:                              ;   in Loop: Header=BB0_151 Depth=1
	add	x24, x24, #1
	b	LBB0_151
LBB0_154:
	cmp	x24, #63
	ldr	x22, [sp, #40]                  ; 8-byte Folded Reload
	b.hi	LBB0_157
; %bb.155:
	ldr	x9, [sp, #48]                   ; 8-byte Folded Reload
	ldr	w8, [x9, #16]
	str	w8, [x25, x24, lsl #2]
	ldr	w8, [x9, #284]
	cmp	w8, w24
	b.ne	LBB0_157
; %bb.156:
	add	w8, w24, #1
	ldr	x9, [sp, #48]                   ; 8-byte Folded Reload
	str	w8, [x9, #284]
LBB0_157:
	ldr	x25, [sp, #48]                  ; 8-byte Folded Reload
LBB0_158:
	str	wzr, [x25, #16]
LBB0_159:
	add	x21, x22, #144
	ldar	w22, [x21]
	add	x0, sp, #80
	add	x8, x19, #31, lsl #12           ; =126976
	add	x1, x8, #2304
	mov	w2, #48                         ; =0x30
	bl	_copy
	tbnz	w22, #0, LBB0_174
; %bb.160:
	ldar	w8, [x21]
	cmp	w22, w8
	b.ne	LBB0_174
; %bb.161:
	mov	x27, #0                         ; =0x0
	mov	w8, #63792                      ; =0xf930
	movk	w8, #1, lsl #16
	add	x8, x19, x8
	str	x8, [sp, #32]                   ; 8-byte Folded Spill
	add	x28, sp, #80
	sub	x21, x29, #112
Lloh58:
	adrp	x22, l_.str.126@PAGE
Lloh59:
	add	x22, x22, l_.str.126@PAGEOFF
Lloh60:
	adrp	x26, l_.str.127@PAGE
Lloh61:
	add	x26, x26, l_.str.127@PAGEOFF
Lloh62:
	adrp	x24, l_.str.128@PAGE
Lloh63:
	add	x24, x24, l_.str.128@PAGEOFF
LBB0_162:                               ; =>This Loop Header: Depth=1
                                        ;     Child Loop BB0_165 Depth 2
	cmp	x27, #12
	b.eq	LBB0_174
; %bb.163:                              ;   in Loop: Header=BB0_162 Depth=1
	ldr	w8, [x28, x27, lsl #2]
	stur	w8, [x29, #-112]
	cbz	w8, LBB0_173
; %bb.164:                              ;   in Loop: Header=BB0_162 Depth=1
	ldr	x9, [sp, #40]                   ; 8-byte Folded Reload
	ldr	w9, [x9, #136]
	add	x9, x9, #1
	mov	w10, #63792                     ; =0xf930
	movk	w10, #1, lsl #16
LBB0_165:                               ;   Parent Loop BB0_162 Depth=1
                                        ; =>  This Inner Loop Header: Depth=2
	subs	x9, x9, #1
	b.eq	LBB0_167
; %bb.166:                              ;   in Loop: Header=BB0_165 Depth=2
	ldr	w11, [x19, x10]
	add	x10, x10, #196
	cmp	w11, w8
	b.ne	LBB0_165
	b	LBB0_173
LBB0_167:                               ;   in Loop: Header=BB0_162 Depth=1
	sub	x8, x29, #96
	str	x21, [x8]
	mov	x0, x19
Lloh64:
	adrp	x1, l_.str.68@PAGE
Lloh65:
	add	x1, x1, l_.str.68@PAGEOFF
	mov	x2, x22
	bl	_singleton
	mov	x1, x0
	bl	_OUTLINED_FUNCTION_38
	mov	x2, x26
	bl	_OUTLINED_FUNCTION_10
	bl	_OUTLINED_FUNCTION_16
	mov	x2, x24
	bl	_OUTLINED_FUNCTION_3
	cbz	x0, LBB0_173
; %bb.168:                              ;   in Loop: Header=BB0_162 Depth=1
	ldr	w8, [x0, #16]
	sub	w9, w8, #1025
	cmn	w9, #1024
	b.lo	LBB0_173
; %bb.169:                              ;   in Loop: Header=BB0_162 Depth=1
	ldr	x11, [sp, #40]                  ; 8-byte Folded Reload
	ldr	w9, [x11, #136]
	cmp	w9, #127
	b.hi	LBB0_171
; %bb.170:                              ;   in Loop: Header=BB0_162 Depth=1
	add	w10, w9, #1
	str	w10, [x11, #136]
	b	LBB0_172
LBB0_171:                               ;   in Loop: Header=BB0_162 Depth=1
	ldr	w9, [x11, #140]
	add	w10, w9, #1
	str	w10, [x11, #140]
	and	w9, w9, #0x7f
LBB0_172:                               ;   in Loop: Header=BB0_162 Depth=1
	ldr	x10, [sp, #32]                  ; 8-byte Folded Reload
	mov	w11, #196                       ; =0xc4
	umaddl	x25, w9, w11, x10
	ldur	w9, [x29, #-112]
	str	w9, [x25], #4
	cmp	w8, #95
	mov	w9, #95                         ; =0x5f
	csel	w21, w8, w9, lo
	lsl	w2, w21, #1
	add	x1, x0, #20
	mov	x0, x25
	bl	_copy
	strh	wzr, [x25, w21, uxtw #1]
	ldr	x25, [sp, #48]                  ; 8-byte Folded Reload
	sub	x21, x29, #112
LBB0_173:                               ;   in Loop: Header=BB0_162 Depth=1
	add	x27, x27, #1
	b	LBB0_162
LBB0_174:
	ldr	w8, [x25, #284]
	cbz	w8, LBB0_191
; %bb.175:
	add	x9, x19, #28, lsl #12           ; =114688
	add	x28, x9, #460
	ldr	w9, [x25, #288]
	add	w10, w9, #1
	str	w10, [x25, #288]
	udiv	w10, w9, w8
	msub	w8, w10, w8, w9
	ldr	w1, [x28, w8, uxtw #2]
	mov	x0, x19
	str	w1, [sp, #24]                   ; 4-byte Folded Spill
	bl	_skin
	mov	x22, x0
Lloh66:
	adrp	x2, l_.str.1@PAGE
Lloh67:
	add	x2, x2, l_.str.1@PAGEOFF
	bl	_OUTLINED_FUNCTION_11
	stur	w0, [x29, #-96]
Lloh68:
	adrp	x2, l_.str.29@PAGE
Lloh69:
	add	x2, x2, l_.str.29@PAGEOFF
	bl	_OUTLINED_FUNCTION_11
	mov	x22, x0
	sub	x8, x29, #96
	str	x8, [sp, #80]
	ldr	x1, [x19, #408]
Lloh70:
	adrp	x2, l_.str.91@PAGE
Lloh71:
	add	x2, x2, l_.str.91@PAGEOFF
	add	x4, sp, #80
	mov	x0, x19
	bl	_OUTLINED_FUNCTION_10
	mov	x1, x0
Lloh72:
	adrp	x2, l_.str.28@PAGE
Lloh73:
	add	x2, x2, l_.str.28@PAGEOFF
	mov	x0, x19
	bl	_ref
	cbz	x0, LBB0_177
; %bb.176:
	mov	x1, x0
Lloh74:
	adrp	x2, l_.str.30@PAGE
Lloh75:
	add	x2, x2, l_.str.30@PAGEOFF
	mov	x0, x19
	bl	_number
	cmp	w0, w22
	cset	w8, eq
	b	LBB0_178
LBB0_177:
	mov	w8, #1                          ; =0x1
LBB0_178:
	str	w8, [sp, #32]                   ; 4-byte Folded Spill
	bl	_OUTLINED_FUNCTION_58
	mov	x1, x0
Lloh76:
	adrp	x2, l_.str.104@PAGE
Lloh77:
	add	x2, x2, l_.str.104@PAGEOFF
	mov	x0, x19
	bl	_OUTLINED_FUNCTION_3
	mov	x27, x0
Lloh78:
	adrp	x2, l_.str.25@PAGE
Lloh79:
	add	x2, x2, l_.str.25@PAGEOFF
	bl	_OUTLINED_FUNCTION_23
	bl	_ref
	cbz	x0, LBB0_188
; %bb.179:
	mov	x24, x0
Lloh80:
	adrp	x2, l_.str.26@PAGE
Lloh81:
	add	x2, x2, l_.str.26@PAGEOFF
	bl	_OUTLINED_FUNCTION_21
	bl	_OUTLINED_FUNCTION_3
	bl	_OUTLINED_FUNCTION_4
	mov	x22, x0
	mov	x21, #0                         ; =0x0
Lloh82:
	adrp	x26, l_.str.1@PAGE
Lloh83:
	add	x26, x26, l_.str.1@PAGEOFF
LBB0_180:                               ; =>This Inner Loop Header: Depth=1
	ldr	w8, [x25, #284]
	cmp	x21, x8
	b.hs	LBB0_188
; %bb.181:                              ;   in Loop: Header=BB0_180 Depth=1
	ldr	w1, [x28, x21, lsl #2]
	bl	_OUTLINED_FUNCTION_31
	mov	x25, x0
	bl	_OUTLINED_FUNCTION_67
	mov	x2, x26
	bl	_number
	cmp	w0, w22
	b.ne	LBB0_183
; %bb.182:                              ;   in Loop: Header=BB0_180 Depth=1
	bl	_OUTLINED_FUNCTION_66
	bl	_liveWeapon
	cbnz	x0, LBB0_184
LBB0_183:                               ;   in Loop: Header=BB0_180 Depth=1
	add	x21, x21, #1
	ldr	x25, [sp, #48]                  ; 8-byte Folded Reload
	b	LBB0_180
LBB0_184:
Lloh84:
	adrp	x2, l_.str.28@PAGE
Lloh85:
	add	x2, x2, l_.str.28@PAGEOFF
	bl	_OUTLINED_FUNCTION_21
	bl	_ref
	mov	x26, x0
Lloh86:
	adrp	x2, l_.str.27@PAGE
Lloh87:
	add	x2, x2, l_.str.27@PAGEOFF
	bl	_OUTLINED_FUNCTION_23
	bl	_ref
	mov	x27, x0
Lloh88:
	adrp	x2, l_.str.29@PAGE
Lloh89:
	add	x2, x2, l_.str.29@PAGEOFF
	bl	_OUTLINED_FUNCTION_67
	bl	_number
	mov	x24, x0
	ldr	x25, [sp, #48]                  ; 8-byte Folded Reload
	cbz	x26, LBB0_186
; %bb.185:
Lloh90:
	adrp	x2, l_.str.30@PAGE
Lloh91:
	add	x2, x2, l_.str.30@PAGEOFF
	bl	_OUTLINED_FUNCTION_68
	bl	_number
	cmp	w0, w24
	b.ne	LBB0_217
LBB0_186:
	cbz	x27, LBB0_188
; %bb.187:
Lloh92:
	adrp	x2, l_.str.29@PAGE
Lloh93:
	add	x2, x2, l_.str.29@PAGEOFF
	bl	_OUTLINED_FUNCTION_23
	bl	_number
	cmp	w0, w24
	b.ne	LBB0_217
LBB0_188:
	ldr	w8, [sp, #32]                   ; 4-byte Folded Reload
	tbnz	w8, #0, LBB0_190
LBB0_189:
	mov	x0, x19
	ldr	w1, [sp, #24]                   ; 4-byte Folded Reload
	bl	_gun
LBB0_190:
	mov	x0, x19
	bl	_backTick
LBB0_191:
	ldr	w8, [x25, #16]
	cbnz	w8, LBB0_43
; %bb.192:
	ldr	w8, [x19, #352]
	cbz	w8, LBB0_43
; %bb.193:
	stur	wzr, [x29, #-96]
	add	x1, sp, #80
	bl	_OUTLINED_FUNCTION_61
	mov	x24, x0
	ldr	w22, [sp, #80]
	cbz	x0, LBB0_197
; %bb.194:
	sub	x3, x29, #96
	bl	_OUTLINED_FUNCTION_21
	mov	x2, x22
	bl	_clothes
	mov	x21, x0
	cbz	x0, LBB0_198
; %bb.195:
	cbnz	w22, LBB0_198
; %bb.196:
Lloh94:
	adrp	x2, l_.str.2@PAGE
Lloh95:
	add	x2, x2, l_.str.2@PAGEOFF
	bl	_OUTLINED_FUNCTION_21
	bl	_ref
	mov	x1, x0
Lloh96:
	adrp	x2, l_.str.3@PAGE
Lloh97:
	add	x2, x2, l_.str.3@PAGEOFF
	mov	x0, x19
	bl	_OUTLINED_FUNCTION_3
	cmp	x0, #0
	csel	x21, x21, x0, eq
	b	LBB0_198
LBB0_197:
	mov	x21, #0                         ; =0x0
LBB0_198:
	ldr	x8, [sp, #40]                   ; 8-byte Folded Reload
	ldr	w0, [x8, #8]
	cbz	w0, LBB0_200
; %bb.199:
	bl	_OUTLINED_FUNCTION_15
	b	LBB0_201
LBB0_200:
	mov	x0, #0                          ; =0x0
LBB0_201:
	cmp	x24, x0
	b.eq	LBB0_203
; %bb.202:
	mov	w8, #1                          ; =0x1
	ldr	x10, [sp, #40]                  ; 8-byte Folded Reload
	b	LBB0_219
LBB0_203:
	ldr	x10, [sp, #40]                  ; 8-byte Folded Reload
	ldr	w8, [x10, #24]
	cmp	w22, w8
	b.ne	LBB0_218
; %bb.204:
	ldur	w8, [x29, #-96]
	ldr	w9, [x10, #20]
	cmp	w8, w9
	cset	w8, ne
	b	LBB0_219
LBB0_205:
	mov	w28, #0                         ; =0x0
	mov	x24, #0                         ; =0x0
LBB0_206:
	mov	w0, #0                          ; =0x0
	cbz	x21, LBB0_139
; %bb.207:
	cbz	x24, LBB0_139
; %bb.208:
	cbz	w28, LBB0_139
; %bb.209:
Lloh98:
	adrp	x2, l_.str.22@PAGE
Lloh99:
	add	x2, x2, l_.str.22@PAGEOFF
	bl	_OUTLINED_FUNCTION_21
	bl	_OUTLINED_FUNCTION_3
	bl	_OUTLINED_FUNCTION_4
	cbnz	w0, LBB0_211
; %bb.210:
	bl	_OUTLINED_FUNCTION_55
	cmp	x0, #0
	csel	x24, x24, x0, eq
LBB0_211:
	bl	_OUTLINED_FUNCTION_66
	bl	_cloth
	mov	x26, x0
Lloh100:
	adrp	x2, l_.str.81@PAGE
Lloh101:
	add	x2, x2, l_.str.81@PAGEOFF
	bl	_OUTLINED_FUNCTION_68
	bl	_byte
	mov	x27, x0
	mov	w0, #4                          ; =0x4
	cbz	x26, LBB0_139
; %bb.212:
	cmp	w27, #21
	b.hi	LBB0_139
; %bb.213:
	str	w22, [sp, #4]                   ; 4-byte Folded Spill
	ldur	w3, [x29, #-116]
	bl	_OUTLINED_FUNCTION_68
	mov	x2, x21
	str	w3, [sp, #16]                   ; 4-byte Folded Spill
	mov	x4, x28
	bl	_recipeReady
	tbnz	w0, #31, LBB0_226
; %bb.214:
	str	w27, [sp]                       ; 4-byte Folded Spill
	str	x21, [sp, #8]                   ; 8-byte Folded Spill
	cbz	w0, LBB0_231
; %bb.215:
	ldr	x8, [sp, #40]                   ; 8-byte Folded Reload
	ldr	w0, [x8, #8]
	cbz	w0, LBB0_232
; %bb.216:
	bl	_OUTLINED_FUNCTION_15
	b	LBB0_233
LBB0_217:
	ldr	w1, [x28, x21, lsl #2]
	mov	x0, x19
	bl	_gun
	ldur	w8, [x29, #-96]
	cmp	w22, w8
	cset	w8, eq
	ldr	w9, [sp, #32]                   ; 4-byte Folded Reload
	orr	w8, w8, w9
	tbz	w8, #0, LBB0_189
	b	LBB0_190
LBB0_218:
	mov	w8, #1                          ; =0x1
LBB0_219:
	cbz	x21, LBB0_43
; %bb.220:
	tbz	w8, #0, LBB0_223
; %bb.221:
	mov	w8, #0                          ; =0x0
	str	wzr, [x10, #124]
LBB0_222:
	ldr	x9, [x19, #32]
	lsl	x8, x9, x8
	add	x8, x8, x20
	stur	x8, [x10, #116]
	ldr	w8, [x19, #352]
	str	w8, [x25, #16]
Lloh102:
	adrp	x8, lCPI0_1@PAGE
Lloh103:
	ldr	d0, [x8, lCPI0_1@PAGEOFF]
	stur	d0, [x25, #20]
	b	LBB0_43
LBB0_223:
	ldur	x8, [x10, #116]
	cmp	x20, x8
	b.lo	LBB0_43
; %bb.224:
	ldr	w0, [x10, #16]
	cbz	w0, LBB0_227
; %bb.225:
	bl	_OUTLINED_FUNCTION_15
	mov	x2, x0
	b	LBB0_228
LBB0_226:
	mov	w0, #4                          ; =0x4
	b	LBB0_139
LBB0_227:
	mov	x2, #0                          ; =0x0
LBB0_228:
	bl	_OUTLINED_FUNCTION_13
	bl	_listEqual
	ldp	x10, x25, [sp, #40]             ; 16-byte Folded Reload
	cbnz	w0, LBB0_43
; %bb.229:
	ldr	w8, [x10, #124]
	cmp	w8, #4
	b.hi	LBB0_222
; %bb.230:
	add	w8, w8, #1
	str	w8, [x10, #124]
	b	LBB0_222
LBB0_231:
	mov	w0, #3                          ; =0x3
	b	LBB0_139
LBB0_232:
	mov	x0, #0                          ; =0x0
LBB0_233:
	ldr	x8, [sp, #8]                    ; 8-byte Folded Reload
	cmp	x0, x8
	ldr	x22, [sp, #40]                  ; 8-byte Folded Reload
	b.ne	LBB0_237
; %bb.234:
	ldr	w8, [x22, #20]
	cmp	w8, w28
	b.ne	LBB0_237
; %bb.235:
	ldr	w8, [x22, #24]
	ldr	w9, [sp, #16]                   ; 4-byte Folded Reload
	cmp	w8, w9
	b.ne	LBB0_237
; %bb.236:
	ldr	w0, [x22, #12]
	b	LBB0_245
LBB0_237:
	mov	w21, #63624                     ; =0xf888
	movk	w21, #1, lsl #16
	add	x0, sp, #80
	add	x1, x19, x21
	bl	_OUTLINED_FUNCTION_46
	mov	x0, x19
	bl	_outfitRestore
	add	x0, x19, x21
	add	x1, sp, #80
	bl	_OUTLINED_FUNCTION_46
	ldr	x8, [x19, #184]
	ldr	x0, [sp, #8]                    ; 8-byte Folded Reload
	bl	_OUTLINED_FUNCTION_18
	str	w0, [x22, #8]
	ldr	x21, [x19, #160]
	ldr	x8, [x19, #96]
	bl	_OUTLINED_FUNCTION_37
	blr	x21
	cbz	x0, LBB0_244
; %bb.238:
	mov	x22, x0
Lloh104:
	adrp	x2, l_.str.14@PAGE
Lloh105:
	add	x2, x2, l_.str.14@PAGEOFF
	bl	_OUTLINED_FUNCTION_14
	bl	_OUTLINED_FUNCTION_3
Lloh106:
	adrp	x2, l_.str.22@PAGE
Lloh107:
	add	x2, x2, l_.str.22@PAGEOFF
	bl	_OUTLINED_FUNCTION_21
	bl	_OUTLINED_FUNCTION_3
	bl	_OUTLINED_FUNCTION_4
	cmp	w0, #64
	b.ls	LBB0_240
; %bb.239:
	mov	w0, #0                          ; =0x0
	b	LBB0_244
LBB0_240:
	mov	x28, x0
	mov	w8, #0                          ; =0x0
	sub	x25, x29, #100
Lloh108:
	adrp	x26, l_.str.23@PAGE
Lloh109:
	add	x26, x26, l_.str.23@PAGEOFF
	sub	x21, x29, #104
Lloh110:
	adrp	x27, l_.str.103@PAGE
Lloh111:
	add	x27, x27, l_.str.103@PAGEOFF
LBB0_241:                               ; =>This Inner Loop Header: Depth=1
	stur	w8, [x29, #-100]
	cmp	w8, w28
	b.hs	LBB0_243
; %bb.242:                              ;   in Loop: Header=BB0_241 Depth=1
	sub	x8, x29, #96
	str	x25, [x8]
	sub	x4, x29, #96
	bl	_OUTLINED_FUNCTION_21
	mov	x2, x26
	bl	_OUTLINED_FUNCTION_10
	bl	_OUTLINED_FUNCTION_4
	stur	w0, [x29, #-104]
	stur	x21, [x29, #-112]
	sub	x4, x29, #112
	bl	_OUTLINED_FUNCTION_14
	mov	x2, x27
	bl	_OUTLINED_FUNCTION_10
	ldur	w8, [x29, #-100]
	add	w8, w8, #1
	b	LBB0_241
LBB0_243:
	ldr	x8, [x19, #184]
	mov	x0, x22
	bl	_OUTLINED_FUNCTION_18
LBB0_244:
	ldr	x8, [sp, #40]                   ; 8-byte Folded Reload
	str	w0, [x8, #12]
	ldp	w28, w9, [x29, #-120]
	stp	w28, w9, [x8, #20]
	str	w9, [sp, #16]                   ; 4-byte Folded Spill
LBB0_245:
	cbz	w0, LBB0_257
; %bb.246:
	ldr	x8, [sp, #40]                   ; 8-byte Folded Reload
	ldr	w8, [x8, #8]
	cbz	w8, LBB0_257
; %bb.247:
	mov	w8, #63624                      ; =0xf888
	movk	w8, #1, lsl #16
	add	x21, sp, #80
	add	x0, sp, #80
	add	x1, x19, x8
	bl	_OUTLINED_FUNCTION_46
	ldp	w9, w8, [sp]                    ; 8-byte Folded Reload
	str	w8, [x21, w9, uxtw #2]
	cmp	w9, #12
	b.ne	LBB0_249
; %bb.248:
	str	xzr, [sp, #96]
	ldr	x8, [sp, #32]                   ; 8-byte Folded Reload
	str	x8, [sp, #24]                   ; 8-byte Folded Spill
	b	LBB0_250
LBB0_249:
	ldr	w8, [sp]                        ; 4-byte Folded Reload
	sub	w8, w8, #3
	cmp	w8, #2
	b.hi	LBB0_251
LBB0_250:
	ldr	x8, [sp, #24]                   ; 8-byte Folded Reload
	str	wzr, [x8]
LBB0_251:
	ldr	x8, [sp, #40]                   ; 8-byte Folded Reload
	ldr	w0, [x8, #12]
	cbz	w0, LBB0_254
; %bb.252:
	bl	_OUTLINED_FUNCTION_15
	mov	x24, x0
	ldr	x21, [x19, #160]
	cbz	x0, LBB0_255
; %bb.253:
	ldr	x8, [x19, #96]
	bl	_OUTLINED_FUNCTION_37
	b	LBB0_255
LBB0_254:
	mov	x24, #0                         ; =0x0
	mov	x0, #0                          ; =0x0
	ldr	x21, [x19, #160]
LBB0_255:
	blr	x21
	str	x0, [sp, #32]                   ; 8-byte Folded Spill
	cbz	x0, LBB0_257
; %bb.256:
Lloh112:
	adrp	x2, l_.str.14@PAGE
Lloh113:
	add	x2, x2, l_.str.14@PAGEOFF
	mov	x0, x19
	ldr	x1, [sp, #32]                   ; 8-byte Folded Reload
	bl	_OUTLINED_FUNCTION_3
Lloh114:
	adrp	x2, l_.str.22@PAGE
Lloh115:
	add	x2, x2, l_.str.22@PAGEOFF
	bl	_OUTLINED_FUNCTION_21
	bl	_OUTLINED_FUNCTION_3
	bl	_OUTLINED_FUNCTION_4
	cmp	w0, #64
	b.ls	LBB0_259
LBB0_257:
	mov	w0, #6                          ; =0x6
LBB0_258:
	ldr	x25, [sp, #48]                  ; 8-byte Folded Reload
	b	LBB0_139
LBB0_259:
	mov	x25, x0
	mov	w8, #0                          ; =0x0
	sub	x22, x29, #100
Lloh116:
	adrp	x26, l_.str.23@PAGE
Lloh117:
	add	x26, x26, l_.str.23@PAGEOFF
Lloh118:
	adrp	x27, l_.str.81@PAGE
Lloh119:
	add	x27, x27, l_.str.81@PAGEOFF
	mov	w21, #1                         ; =0x1
LBB0_260:                               ; =>This Inner Loop Header: Depth=1
	stur	w8, [x29, #-100]
	cmp	w8, w25
	b.hs	LBB0_270
; %bb.261:                              ;   in Loop: Header=BB0_260 Depth=1
	sub	x8, x29, #96
	str	x22, [x8]
	sub	x4, x29, #96
	bl	_OUTLINED_FUNCTION_21
	mov	x2, x26
	bl	_OUTLINED_FUNCTION_10
	bl	_OUTLINED_FUNCTION_4
	bl	_OUTLINED_FUNCTION_39
	bl	_OUTLINED_FUNCTION_16
	mov	x2, x27
	bl	_byte
	cmp	w0, #21
	b.hi	LBB0_269
; %bb.262:                              ;   in Loop: Header=BB0_260 Depth=1
	add	x8, sp, #80
	ldr	w8, [x8, w0, uxtw #2]
	cbnz	w8, LBB0_269
; %bb.263:                              ;   in Loop: Header=BB0_260 Depth=1
	ldr	w8, [sp, #128]
	cbz	w8, LBB0_266
; %bb.264:                              ;   in Loop: Header=BB0_260 Depth=1
	cmp	w0, #12
	b.hi	LBB0_266
; %bb.265:                              ;   in Loop: Header=BB0_260 Depth=1
	lsl	w8, w21, w0
	mov	w9, #4152                       ; =0x1038
	tst	w8, w9
	b.ne	LBB0_269
LBB0_266:                               ;   in Loop: Header=BB0_260 Depth=1
	bl	_OUTLINED_FUNCTION_63
	cmp	w8, #0
	cset	w8, ne
	cmp	w0, #12
	b.ne	LBB0_268
; %bb.267:                              ;   in Loop: Header=BB0_260 Depth=1
	tbnz	w8, #0, LBB0_269
LBB0_268:                               ;   in Loop: Header=BB0_260 Depth=1
	bl	_OUTLINED_FUNCTION_49
Lloh120:
	adrp	x2, l_.str.103@PAGE
Lloh121:
	add	x2, x2, l_.str.103@PAGEOFF
	bl	_OUTLINED_FUNCTION_10
LBB0_269:                               ;   in Loop: Header=BB0_260 Depth=1
	ldur	w8, [x29, #-100]
	add	w8, w8, #1
	b	LBB0_260
LBB0_270:
	mov	x22, #0                         ; =0x0
	add	x25, sp, #80
Lloh122:
	adrp	x24, l_.str.103@PAGE
Lloh123:
	add	x24, x24, l_.str.103@PAGEOFF
LBB0_271:                               ; =>This Inner Loop Header: Depth=1
	cmp	x22, #88
	b.eq	LBB0_276
; %bb.272:                              ;   in Loop: Header=BB0_271 Depth=1
	add	x21, x25, x22
	ldr	w1, [x21]
	cbz	w1, LBB0_275
; %bb.273:                              ;   in Loop: Header=BB0_271 Depth=1
	mov	x0, x19
	bl	_cloth
	bl	_OUTLINED_FUNCTION_16
	ldr	x2, [sp, #8]                    ; 8-byte Folded Reload
	ldr	w3, [sp, #16]                   ; 4-byte Folded Reload
	mov	x4, x28
	bl	_recipeReady
	cmp	w0, #1
	b.ne	LBB0_280
; %bb.274:                              ;   in Loop: Header=BB0_271 Depth=1
	sub	x8, x29, #96
	str	x21, [x8]
	bl	_OUTLINED_FUNCTION_38
	ldr	x1, [sp, #32]                   ; 8-byte Folded Reload
	mov	x2, x24
	bl	_OUTLINED_FUNCTION_10
LBB0_275:                               ;   in Loop: Header=BB0_271 Depth=1
	add	x22, x22, #4
	b	LBB0_271
LBB0_276:
	bl	_OUTLINED_FUNCTION_63
	cbz	w8, LBB0_292
; %bb.277:
	ldr	w8, [sp, #128]
	cbnz	w8, LBB0_292
; %bb.278:
	bl	_OUTLINED_FUNCTION_55
	str	x0, [sp, #24]                   ; 8-byte Folded Spill
	cbz	x0, LBB0_281
; %bb.279:
Lloh124:
	adrp	x2, l_.str.22@PAGE
Lloh125:
	add	x2, x2, l_.str.22@PAGEOFF
	mov	x0, x19
	ldr	x1, [sp, #24]                   ; 8-byte Folded Reload
	bl	_OUTLINED_FUNCTION_3
	bl	_OUTLINED_FUNCTION_4
	mov	x21, x0
	cmp	w0, #64
	b.hi	LBB0_257
	b	LBB0_282
LBB0_280:
	mov	w0, #3                          ; =0x3
	b	LBB0_258
LBB0_281:
	mov	w21, #0                         ; =0x0
LBB0_282:
	mov	w8, #0                          ; =0x0
Lloh126:
	adrp	x25, l_.str.23@PAGE
Lloh127:
	add	x25, x25, l_.str.23@PAGEOFF
Lloh128:
	adrp	x26, l_.str.81@PAGE
Lloh129:
	add	x26, x26, l_.str.81@PAGEOFF
	ldr	x27, [sp, #32]                  ; 8-byte Folded Reload
LBB0_283:                               ; =>This Loop Header: Depth=1
                                        ;     Child Loop BB0_287 Depth 2
	stur	w8, [x29, #-100]
	cmp	w8, w21
	b.hs	LBB0_292
; %bb.284:                              ;   in Loop: Header=BB0_283 Depth=1
	sub	x8, x29, #96
	sub	x9, x29, #100
	str	x9, [x8]
	bl	_OUTLINED_FUNCTION_38
	ldr	x1, [sp, #24]                   ; 8-byte Folded Reload
	mov	x2, x25
	bl	_OUTLINED_FUNCTION_10
	bl	_OUTLINED_FUNCTION_4
	bl	_OUTLINED_FUNCTION_39
	bl	_OUTLINED_FUNCTION_16
	mov	x2, x26
	bl	_byte
	sub	w8, w0, #6
	cmn	w8, #3
	b.lo	LBB0_291
; %bb.285:                              ;   in Loop: Header=BB0_283 Depth=1
	mov	x28, x0
	add	x8, sp, #80
	ldr	w8, [x8, w0, uxtw #2]
	cbnz	w8, LBB0_291
; %bb.286:                              ;   in Loop: Header=BB0_283 Depth=1
	bl	_OUTLINED_FUNCTION_23
Lloh130:
	adrp	x2, l_.str.22@PAGE
Lloh131:
	add	x2, x2, l_.str.22@PAGEOFF
	bl	_OUTLINED_FUNCTION_3
	bl	_OUTLINED_FUNCTION_4
	mov	x24, x0
	mov	w8, #0                          ; =0x0
	mov	w22, #0                         ; =0x0
LBB0_287:                               ;   Parent Loop BB0_283 Depth=1
                                        ; =>  This Inner Loop Header: Depth=2
	str	w8, [sp, #76]
	cmp	w8, w24
	b.hs	LBB0_289
; %bb.288:                              ;   in Loop: Header=BB0_287 Depth=2
	add	x8, sp, #76
	stur	x8, [x29, #-112]
	sub	x4, x29, #112
	bl	_OUTLINED_FUNCTION_23
	mov	x2, x25
	bl	_OUTLINED_FUNCTION_10
	bl	_OUTLINED_FUNCTION_4
	mov	x1, x0
	mov	x0, x19
	bl	_cloth
	bl	_OUTLINED_FUNCTION_16
	mov	x2, x26
	bl	_byte
	cmp	w0, w28
	csinc	w22, w22, wzr, ne
	ldr	w8, [sp, #76]
	add	w8, w8, #1
	b	LBB0_287
LBB0_289:                               ;   in Loop: Header=BB0_283 Depth=1
	cbnz	w22, LBB0_291
; %bb.290:                              ;   in Loop: Header=BB0_283 Depth=1
	bl	_OUTLINED_FUNCTION_49
Lloh132:
	adrp	x2, l_.str.103@PAGE
Lloh133:
	add	x2, x2, l_.str.103@PAGEOFF
	bl	_OUTLINED_FUNCTION_10
LBB0_291:                               ;   in Loop: Header=BB0_283 Depth=1
	ldur	w8, [x29, #-100]
	add	w8, w8, #1
	b	LBB0_283
LBB0_292:
	mov	x0, x19
	ldr	x1, [sp, #8]                    ; 8-byte Folded Reload
	ldr	w2, [sp, #16]                   ; 4-byte Folded Reload
	ldr	x3, [sp, #32]                   ; 8-byte Folded Reload
	bl	_dress
	cbz	w0, LBB0_257
; %bb.293:
	ldr	x8, [x19, #368]
	ldr	x9, [x19, #32]
	add	x8, x8, x9, lsl #1
	ldr	x9, [sp, #40]                   ; 8-byte Folded Reload
	ldur	x9, [x9, #116]
	cmp	x9, x8
	b.hs	LBB0_295
; %bb.294:
	ldr	x9, [sp, #40]                   ; 8-byte Folded Reload
	stur	x8, [x9, #116]
LBB0_295:
	ldr	x8, [sp, #40]                   ; 8-byte Folded Reload
	ldr	w0, [x8, #16]
	cbz	w0, LBB0_297
; %bb.296:
	bl	_OUTLINED_FUNCTION_19
LBB0_297:
	ldp	x0, x21, [sp, #32]              ; 16-byte Folded Reload
	str	wzr, [x21, #16]
	ldr	x8, [x19, #184]
	bl	_OUTLINED_FUNCTION_18
	str	w0, [x21, #16]
	mov	w8, #63624                      ; =0xf888
	movk	w8, #1, lsl #16
	add	x0, x19, x8
	add	x1, sp, #80
	bl	_OUTLINED_FUNCTION_46
	mov	w0, #2                          ; =0x2
	b	LBB0_258
	.loh AdrpAdd	Lloh0, Lloh1
	.loh AdrpLdr	Lloh2, Lloh3
	.loh AdrpAdd	Lloh6, Lloh7
	.loh AdrpAdd	Lloh4, Lloh5
	.loh AdrpAdd	Lloh10, Lloh11
	.loh AdrpAdd	Lloh8, Lloh9
	.loh AdrpAdd	Lloh14, Lloh15
	.loh AdrpAdd	Lloh12, Lloh13
	.loh AdrpAdd	Lloh18, Lloh19
	.loh AdrpAdd	Lloh16, Lloh17
	.loh AdrpAdd	Lloh22, Lloh23
	.loh AdrpAdd	Lloh20, Lloh21
	.loh AdrpAdd	Lloh26, Lloh27
	.loh AdrpAdd	Lloh24, Lloh25
	.loh AdrpAdd	Lloh30, Lloh31
	.loh AdrpAdd	Lloh28, Lloh29
	.loh AdrpAdd	Lloh32, Lloh33
	.loh AdrpAdd	Lloh34, Lloh35
	.loh AdrpAdd	Lloh36, Lloh37
	.loh AdrpAdd	Lloh38, Lloh39
	.loh AdrpAdd	Lloh40, Lloh41
	.loh AdrpAdd	Lloh44, Lloh45
	.loh AdrpAdd	Lloh42, Lloh43
	.loh AdrpAdd	Lloh48, Lloh49
	.loh AdrpAdd	Lloh46, Lloh47
	.loh AdrpAdd	Lloh52, Lloh53
	.loh AdrpAdd	Lloh50, Lloh51
	.loh AdrpAdd	Lloh54, Lloh55
	.loh AdrpAdd	Lloh56, Lloh57
	.loh AdrpAdd	Lloh62, Lloh63
	.loh AdrpAdd	Lloh60, Lloh61
	.loh AdrpAdd	Lloh58, Lloh59
	.loh AdrpAdd	Lloh64, Lloh65
	.loh AdrpAdd	Lloh72, Lloh73
	.loh AdrpAdd	Lloh70, Lloh71
	.loh AdrpAdd	Lloh68, Lloh69
	.loh AdrpAdd	Lloh66, Lloh67
	.loh AdrpAdd	Lloh74, Lloh75
	.loh AdrpAdd	Lloh78, Lloh79
	.loh AdrpAdd	Lloh76, Lloh77
	.loh AdrpAdd	Lloh82, Lloh83
	.loh AdrpAdd	Lloh80, Lloh81
	.loh AdrpAdd	Lloh88, Lloh89
	.loh AdrpAdd	Lloh86, Lloh87
	.loh AdrpAdd	Lloh84, Lloh85
	.loh AdrpAdd	Lloh90, Lloh91
	.loh AdrpAdd	Lloh92, Lloh93
	.loh AdrpAdd	Lloh96, Lloh97
	.loh AdrpAdd	Lloh94, Lloh95
	.loh AdrpAdd	Lloh98, Lloh99
	.loh AdrpAdd	Lloh100, Lloh101
	.loh AdrpLdr	Lloh102, Lloh103
	.loh AdrpAdd	Lloh106, Lloh107
	.loh AdrpAdd	Lloh104, Lloh105
	.loh AdrpAdd	Lloh110, Lloh111
	.loh AdrpAdd	Lloh108, Lloh109
	.loh AdrpAdd	Lloh114, Lloh115
	.loh AdrpAdd	Lloh112, Lloh113
	.loh AdrpAdd	Lloh118, Lloh119
	.loh AdrpAdd	Lloh116, Lloh117
	.loh AdrpAdd	Lloh120, Lloh121
	.loh AdrpAdd	Lloh122, Lloh123
	.loh AdrpAdd	Lloh124, Lloh125
	.loh AdrpAdd	Lloh128, Lloh129
	.loh AdrpAdd	Lloh126, Lloh127
	.loh AdrpAdd	Lloh130, Lloh131
	.loh AdrpAdd	Lloh132, Lloh133
                                        ; -- End function
	.p2align	2                               ; -- Begin function restore
_restore:                               ; @restore
; %bb.0:
	stp	x24, x23, [sp, #-64]!           ; 16-byte Folded Spill
	stp	x22, x21, [sp, #16]             ; 16-byte Folded Spill
	stp	x20, x19, [sp, #32]             ; 16-byte Folded Spill
	stp	x29, x30, [sp, #48]             ; 16-byte Folded Spill
	add	x29, sp, #48
	mov	x20, x1
	mov	x19, x0
	add	x8, x0, #31, lsl #12            ; =126976
	add	x23, x8, #1384
	add	x8, x0, #28, lsl #12            ; =114688
	add	x22, x8, #448
	cmp	w1, #0
	b.le	LBB1_2
; %bb.1:
	tbz	w20, #31, LBB1_6
	b	LBB1_7
LBB1_2:
	add	x8, x19, #37, lsl #12           ; =151552
	add	x21, x8, #2864
	mov	w24, #8                         ; =0x8
LBB1_3:                                 ; =>This Inner Loop Header: Depth=1
	mov	x0, x19
	cbz	x24, LBB1_5
; %bb.4:                                ;   in Loop: Header=BB1_3 Depth=1
	mov	x1, x21
	bl	_visualClear
	sub	x24, x24, #1
	add	x21, x21, #88
	b	LBB1_3
LBB1_5:
	mov	w1, #0                          ; =0x0
	bl	_undo
	mov	x0, x19
	bl	_refresh
	str	wzr, [x19, #344]
	str	wzr, [x22, #268]
	tbnz	w20, #31, LBB1_7
LBB1_6:
	cmp	w20, #1
	b.ne	LBB1_8
LBB1_7:
	bl	_OUTLINED_FUNCTION_60
	str	wzr, [x23, #772]
	str	wzr, [x19, #348]
LBB1_8:
	mov	w21, #49600                     ; =0xc1c0
	movk	w21, #1, lsl #16
	tbnz	w20, #31, LBB1_10
; %bb.9:
	cmp	w20, #2
	b.ne	LBB1_19
LBB1_10:
	mov	x0, x19
	bl	_outfitRestore
	str	wzr, [x19, #352]
	str	wzr, [x22]
	tbz	w20, #31, LBB1_20
; %bb.11:
	mov	x20, #0                         ; =0x0
LBB1_12:                                ; =>This Inner Loop Header: Depth=1
	ldr	w8, [x22, #280]
	cmp	x20, x8
	b.hs	LBB1_16
; %bb.13:                               ;   in Loop: Header=BB1_12 Depth=1
	ldr	w0, [x23]
	cbz	w0, LBB1_15
; %bb.14:                               ;   in Loop: Header=BB1_12 Depth=1
	bl	_OUTLINED_FUNCTION_19
LBB1_15:                                ;   in Loop: Header=BB1_12 Depth=1
	str	wzr, [x23], #12
	add	x20, x20, #1
	b	LBB1_12
LBB1_16:
	str	wzr, [x22, #280]
	ldr	w0, [x22, #284]
	cbz	w0, LBB1_18
; %bb.17:
	bl	_OUTLINED_FUNCTION_19
LBB1_18:
	str	wzr, [x22, #284]
	add	x21, x21, #288
LBB1_19:
	str	wzr, [x19, x21]
LBB1_20:
	ldp	x29, x30, [sp, #48]             ; 16-byte Folded Reload
	ldp	x20, x19, [sp, #32]             ; 16-byte Folded Reload
	ldp	x22, x21, [sp, #16]             ; 16-byte Folded Reload
	ldp	x24, x23, [sp], #64             ; 16-byte Folded Reload
	ret
                                        ; -- End function
	.p2align	2                               ; -- Begin function backTick
_backTick:                              ; @backTick
; %bb.0:
	sub	sp, sp, #288
	stp	x28, x27, [sp, #192]            ; 16-byte Folded Spill
	stp	x26, x25, [sp, #208]            ; 16-byte Folded Spill
	stp	x24, x23, [sp, #224]            ; 16-byte Folded Spill
	stp	x22, x21, [sp, #240]            ; 16-byte Folded Spill
	stp	x20, x19, [sp, #256]            ; 16-byte Folded Spill
	stp	x29, x30, [sp, #272]            ; 16-byte Folded Spill
	add	x29, sp, #272
	bl	_OUTLINED_FUNCTION_50
	cbz	x0, LBB2_5
; %bb.1:
	mov	x24, x0
Lloh134:
	adrp	x2, l_.str.19@PAGE
Lloh135:
	add	x2, x2, l_.str.19@PAGEOFF
	bl	_OUTLINED_FUNCTION_21
	bl	_boolean
	cbz	w0, LBB2_5
; %bb.2:
Lloh136:
	adrp	x2, l_.str.9@PAGE
Lloh137:
	add	x2, x2, l_.str.9@PAGEOFF
	bl	_OUTLINED_FUNCTION_21
	bl	_OUTLINED_FUNCTION_3
	str	x0, [sp, #32]                   ; 8-byte Folded Spill
Lloh138:
	adrp	x2, l_.str.20@PAGE
Lloh139:
	add	x2, x2, l_.str.20@PAGEOFF
	bl	_OUTLINED_FUNCTION_21
	bl	_OUTLINED_FUNCTION_3
	mov	x1, x0
Lloh140:
	adrp	x2, l_.str.21@PAGE
Lloh141:
	add	x2, x2, l_.str.21@PAGEOFF
	mov	x0, x19
	bl	_OUTLINED_FUNCTION_3
	mov	x20, x0
	cbz	x0, LBB2_7
; %bb.3:
Lloh142:
	adrp	x2, l_.str.22@PAGE
Lloh143:
	add	x2, x2, l_.str.22@PAGEOFF
	bl	_OUTLINED_FUNCTION_17
	bl	_OUTLINED_FUNCTION_3
	bl	_OUTLINED_FUNCTION_4
	mov	x22, x0
	cmp	w0, #16
	b.ls	LBB2_8
LBB2_4:
	ldp	x29, x30, [sp, #272]            ; 16-byte Folded Reload
	ldp	x20, x19, [sp, #256]            ; 16-byte Folded Reload
	ldp	x22, x21, [sp, #240]            ; 16-byte Folded Reload
	ldp	x24, x23, [sp, #224]            ; 16-byte Folded Reload
	ldp	x26, x25, [sp, #208]            ; 16-byte Folded Reload
	ldp	x28, x27, [sp, #192]            ; 16-byte Folded Reload
	add	sp, sp, #288
	ret
LBB2_5:
	add	x8, x19, #37, lsl #12           ; =151552
	add	x20, x8, #2864
	mov	w21, #8                         ; =0x8
	cbz	x21, LBB2_4
LBB2_6:                                 ; =>This Inner Loop Header: Depth=1
	bl	_OUTLINED_FUNCTION_17
	bl	_visualClear
	sub	x21, x21, #1
	add	x20, x20, #88
	cbz	x21, LBB2_4
	b	LBB2_6
LBB2_7:
	mov	w22, #0                         ; =0x0
LBB2_8:
	mov	w8, #0                          ; =0x0
	mov	x27, #0                         ; =0x0
	add	x9, x19, #37, lsl #12           ; =151552
	add	x9, x9, #2880
	str	x9, [sp]                        ; 8-byte Folded Spill
	add	x9, x19, #28, lsl #12           ; =114688
	add	x23, x9, #460
	movi.16b	v0, #0
	stp	q0, q0, [sp, #128]
	add	x9, x19, #37, lsl #12           ; =151552
	add	x9, x9, #2864
	stp	x9, x24, [sp, #16]              ; 16-byte Folded Spill
	add	x25, sp, #92
	stp	q0, q0, [sp, #96]
Lloh144:
	adrp	x26, l_.str.23@PAGE
Lloh145:
	add	x26, x26, l_.str.23@PAGEOFF
Lloh146:
	adrp	x28, l_.str.1@PAGE
Lloh147:
	add	x28, x28, l_.str.1@PAGEOFF
	str	x20, [sp, #56]                  ; 8-byte Folded Spill
	str	w22, [sp, #52]                  ; 4-byte Folded Spill
LBB2_9:                                 ; =>This Loop Header: Depth=1
                                        ;     Child Loop BB2_14 Depth 2
                                        ;     Child Loop BB2_24 Depth 2
                                        ;     Child Loop BB2_31 Depth 2
                                        ;     Child Loop BB2_63 Depth 2
                                        ;     Child Loop BB2_69 Depth 2
	str	w8, [sp, #92]
	cmp	w8, w22
	ccmp	x27, #8, #2, lo
	b.hs	LBB2_76
; %bb.10:                               ;   in Loop: Header=BB2_9 Depth=1
	str	x25, [sp, #80]
	add	x4, sp, #80
	bl	_OUTLINED_FUNCTION_17
	mov	x2, x26
	bl	_OUTLINED_FUNCTION_10
	cbz	x0, LBB2_57
; %bb.11:                               ;   in Loop: Header=BB2_9 Depth=1
	mov	x21, x0
	bl	_OUTLINED_FUNCTION_13
Lloh148:
	adrp	x2, l_.str.24@PAGE
Lloh149:
	add	x2, x2, l_.str.24@PAGEOFF
	bl	_OUTLINED_FUNCTION_3
	cbz	x0, LBB2_13
; %bb.12:                               ;   in Loop: Header=BB2_9 Depth=1
	cmp	x0, x24
	b.ne	LBB2_57
LBB2_13:                                ;   in Loop: Header=BB2_9 Depth=1
	bl	_OUTLINED_FUNCTION_13
Lloh150:
	adrp	x2, l_.str.25@PAGE
Lloh151:
	add	x2, x2, l_.str.25@PAGEOFF
	bl	_ref
	mov	x25, x0
	bl	_OUTLINED_FUNCTION_67
Lloh152:
	adrp	x2, l_.str.26@PAGE
Lloh153:
	add	x2, x2, l_.str.26@PAGEOFF
	bl	_OUTLINED_FUNCTION_3
	bl	_OUTLINED_FUNCTION_4
	mov	x26, x0
	mov	x20, #0                         ; =0x0
	mov	x22, x23
LBB2_14:                                ;   Parent Loop BB2_9 Depth=1
                                        ; =>  This Inner Loop Header: Depth=2
	ldr	w8, [x23, #256]
	cmp	x20, x8
	b.hs	LBB2_56
; %bb.15:                               ;   in Loop: Header=BB2_14 Depth=2
	ldr	w1, [x22], #4
	bl	_OUTLINED_FUNCTION_31
	bl	_OUTLINED_FUNCTION_16
	mov	x2, x28
	bl	_number
	add	x20, x20, #1
	cmp	w0, w26
	b.ne	LBB2_14
; %bb.16:                               ;   in Loop: Header=BB2_9 Depth=1
	ldur	w1, [x22, #-4]
	cbz	w1, LBB2_56
; %bb.17:                               ;   in Loop: Header=BB2_9 Depth=1
	str	x27, [sp, #40]                  ; 8-byte Folded Spill
	add	x8, sp, #96
	str	x21, [x8, x27, lsl #3]
	bl	_OUTLINED_FUNCTION_31
	mov	x24, x0
	bl	_OUTLINED_FUNCTION_13
Lloh154:
	adrp	x2, l_.str.27@PAGE
Lloh155:
	add	x2, x2, l_.str.27@PAGEOFF
	bl	_ref
	mov	x27, x0
	bl	_OUTLINED_FUNCTION_67
Lloh156:
	adrp	x2, l_.str.28@PAGE
Lloh157:
	add	x2, x2, l_.str.28@PAGEOFF
	bl	_ref
	mov	x22, x0
	bl	_OUTLINED_FUNCTION_21
Lloh158:
	adrp	x2, l_.str.29@PAGE
Lloh159:
	add	x2, x2, l_.str.29@PAGEOFF
	bl	_number
	mov	x20, x0
	cbz	x22, LBB2_19
; %bb.18:                               ;   in Loop: Header=BB2_9 Depth=1
	bl	_OUTLINED_FUNCTION_14
Lloh160:
	adrp	x2, l_.str.30@PAGE
Lloh161:
	add	x2, x2, l_.str.30@PAGEOFF
	bl	_number
	cmp	w0, w20
	b.ne	LBB2_21
LBB2_19:                                ;   in Loop: Header=BB2_9 Depth=1
	cbz	x27, LBB2_22
; %bb.20:                               ;   in Loop: Header=BB2_9 Depth=1
	bl	_OUTLINED_FUNCTION_23
Lloh162:
	adrp	x2, l_.str.29@PAGE
Lloh163:
	add	x2, x2, l_.str.29@PAGEOFF
	bl	_number
	cmp	w0, w20
	b.eq	LBB2_22
LBB2_21:                                ;   in Loop: Header=BB2_9 Depth=1
	bl	_OUTLINED_FUNCTION_21
	mov	x2, x25
	mov	x3, x27
	mov	x4, x26
	bl	_gunStage
LBB2_22:                                ;   in Loop: Header=BB2_9 Depth=1
	str	xzr, [sp, #72]
	add	x3, sp, #72
	bl	_OUTLINED_FUNCTION_13
Lloh164:
	adrp	x2, l_.str.31@PAGE
Lloh165:
	add	x2, x2, l_.str.31@PAGEOFF
	bl	_get
	add	x8, sp, #72
	str	x8, [sp, #64]
	add	x4, sp, #64
	mov	x0, x19
	ldr	x1, [sp, #32]                   ; 8-byte Folded Reload
Lloh166:
	adrp	x2, l_.str.32@PAGE
Lloh167:
	add	x2, x2, l_.str.32@PAGEOFF
	bl	_OUTLINED_FUNCTION_10
	mov	x27, x0
	bl	_OUTLINED_FUNCTION_23
	bl	_alive
	cbz	w0, LBB2_55
; %bb.23:                               ;   in Loop: Header=BB2_9 Depth=1
	bl	_OUTLINED_FUNCTION_21
Lloh168:
	adrp	x2, l_.str.33@PAGE
Lloh169:
	add	x2, x2, l_.str.33@PAGEOFF
	bl	_number
	mov	x22, #0                         ; =0x0
	cmp	w0, #0
	csel	w8, w20, w0, eq
	str	w8, [sp, #12]                   ; 4-byte Folded Spill
	mov	w20, #23360                     ; =0x5b40
	movk	w20, #2, lsl #16
LBB2_24:                                ;   Parent Loop BB2_9 Depth=1
                                        ; =>  This Inner Loop Header: Depth=2
	cmp	x22, #8
	b.eq	LBB2_30
; %bb.25:                               ;   in Loop: Header=BB2_24 Depth=2
	ldr	w0, [x19, x20]
	cbz	w0, LBB2_27
; %bb.26:                               ;   in Loop: Header=BB2_24 Depth=2
	bl	_OUTLINED_FUNCTION_15
	b	LBB2_28
LBB2_27:                                ;   in Loop: Header=BB2_24 Depth=2
	mov	x0, #0                          ; =0x0
LBB2_28:                                ;   in Loop: Header=BB2_24 Depth=2
	cmp	x0, x21
	b.eq	LBB2_34
; %bb.29:                               ;   in Loop: Header=BB2_24 Depth=2
	add	x22, x22, #1
	add	x20, x20, #88
	b	LBB2_24
LBB2_30:                                ;   in Loop: Header=BB2_9 Depth=1
	mov	x22, #0                         ; =0x0
	ldr	x8, [sp]                        ; 8-byte Folded Reload
LBB2_31:                                ;   Parent Loop BB2_9 Depth=1
                                        ; =>  This Inner Loop Header: Depth=2
	cmp	x22, #8
	b.eq	LBB2_55
; %bb.32:                               ;   in Loop: Header=BB2_31 Depth=2
	ldr	w9, [x8]
	cbz	w9, LBB2_34
; %bb.33:                               ;   in Loop: Header=BB2_31 Depth=2
	add	x22, x22, #1
	add	x8, x8, #88
	b	LBB2_31
LBB2_34:                                ;   in Loop: Header=BB2_9 Depth=1
	ldr	x8, [sp, #16]                   ; 8-byte Folded Reload
	mov	w9, #88                         ; =0x58
	umaddl	x26, w22, w9, x8
	ldr	w0, [x26]
	cbz	w0, LBB2_36
; %bb.35:                               ;   in Loop: Header=BB2_9 Depth=1
	bl	_OUTLINED_FUNCTION_15
	b	LBB2_37
LBB2_36:                                ;   in Loop: Header=BB2_9 Depth=1
	mov	x0, #0                          ; =0x0
LBB2_37:                                ;   in Loop: Header=BB2_9 Depth=1
	cmp	x0, x27
	b.ne	LBB2_45
; %bb.38:                               ;   in Loop: Header=BB2_9 Depth=1
	ldr	w8, [x26, #12]
	ldr	w9, [sp, #12]                   ; 4-byte Folded Reload
	cmp	w8, w9
	b.ne	LBB2_45
; %bb.39:                               ;   in Loop: Header=BB2_9 Depth=1
	ldr	w0, [x26, #4]
	cbz	w0, LBB2_41
; %bb.40:                               ;   in Loop: Header=BB2_9 Depth=1
	bl	_OUTLINED_FUNCTION_15
	mov	x1, x0
	b	LBB2_42
LBB2_41:                                ;   in Loop: Header=BB2_9 Depth=1
	mov	x1, #0                          ; =0x0
LBB2_42:                                ;   in Loop: Header=BB2_9 Depth=1
	bl	_OUTLINED_FUNCTION_42
	cbz	w0, LBB2_45
LBB2_43:                                ;   in Loop: Header=BB2_9 Depth=1
	ldr	w0, [x26, #4]
	cbz	w0, LBB2_50
; %bb.44:                               ;   in Loop: Header=BB2_9 Depth=1
	bl	_OUTLINED_FUNCTION_15
	mov	x20, x0
	b	LBB2_51
LBB2_45:                                ;   in Loop: Header=BB2_9 Depth=1
	bl	_OUTLINED_FUNCTION_68
	bl	_visualClear
	bl	_OUTLINED_FUNCTION_23
Lloh170:
	adrp	x2, l_.str.34@PAGE
Lloh171:
	add	x2, x2, l_.str.34@PAGEOFF
	bl	_OUTLINED_FUNCTION_3
	mov	x20, x0
	bl	_OUTLINED_FUNCTION_23
	bl	_renderers
	cbz	x0, LBB2_55
; %bb.46:                               ;   in Loop: Header=BB2_9 Depth=1
	mov	x24, x0
	bl	_OUTLINED_FUNCTION_45
	sub	x8, x0, #65
	cmn	x8, #64
	b.lo	LBB2_55
; %bb.47:                               ;   in Loop: Header=BB2_9 Depth=1
	mov	x25, x0
	mov	x0, x19
	ldr	w1, [sp, #12]                   ; 4-byte Folded Reload
	mov	x2, x20
	bl	_OUTLINED_FUNCTION_51
	cbz	x0, LBB2_55
; %bb.48:                               ;   in Loop: Header=BB2_9 Depth=1
	mov	x22, x0
	bl	_OUTLINED_FUNCTION_9
	str	w0, [x26, #16]
	cbz	x27, LBB2_58
; %bb.49:                               ;   in Loop: Header=BB2_9 Depth=1
	ldr	x8, [x19, #184]
	mov	x0, x27
	bl	_OUTLINED_FUNCTION_18
	b	LBB2_59
LBB2_50:                                ;   in Loop: Header=BB2_9 Depth=1
	mov	x20, #0                         ; =0x0
LBB2_51:                                ;   in Loop: Header=BB2_9 Depth=1
	bl	_OUTLINED_FUNCTION_17
	bl	_alive
	cbz	w0, LBB2_55
; %bb.52:                               ;   in Loop: Header=BB2_9 Depth=1
	bl	_OUTLINED_FUNCTION_17
Lloh172:
	adrp	x2, l_.str@PAGE
Lloh173:
	add	x2, x2, l_.str@PAGEOFF
	bl	_show
	ldr	w0, [x26, #20]
	cbz	w0, LBB2_55
; %bb.53:                               ;   in Loop: Header=BB2_9 Depth=1
	bl	_OUTLINED_FUNCTION_15
	cbz	x0, LBB2_55
; %bb.54:                               ;   in Loop: Header=BB2_9 Depth=1
	mov	x20, x0
	bl	_OUTLINED_FUNCTION_45
	cmp	x0, #64
	b.ls	LBB2_68
LBB2_55:                                ;   in Loop: Header=BB2_9 Depth=1
	ldr	x27, [sp, #40]                  ; 8-byte Folded Reload
	add	x27, x27, #1
	ldr	x24, [sp, #24]                  ; 8-byte Folded Reload
LBB2_56:                                ;   in Loop: Header=BB2_9 Depth=1
	ldr	x20, [sp, #56]                  ; 8-byte Folded Reload
	ldr	w22, [sp, #52]                  ; 4-byte Folded Reload
	add	x25, sp, #92
Lloh174:
	adrp	x26, l_.str.23@PAGE
Lloh175:
	add	x26, x26, l_.str.23@PAGEOFF
LBB2_57:                                ;   in Loop: Header=BB2_9 Depth=1
	ldr	w8, [sp, #92]
	add	w8, w8, #1
	b	LBB2_9
LBB2_58:                                ;   in Loop: Header=BB2_9 Depth=1
	mov	w0, #0                          ; =0x0
LBB2_59:                                ;   in Loop: Header=BB2_9 Depth=1
	str	w0, [x26]
	ldr	x8, [x19, #184]
	mov	x0, x22
	bl	_OUTLINED_FUNCTION_18
	str	w0, [x26, #4]
	cbz	x20, LBB2_61
; %bb.60:                               ;   in Loop: Header=BB2_9 Depth=1
	ldr	x8, [x19, #184]
	mov	x0, x20
	bl	_OUTLINED_FUNCTION_18
	b	LBB2_62
LBB2_61:                                ;   in Loop: Header=BB2_9 Depth=1
	mov	w0, #0                          ; =0x0
LBB2_62:                                ;   in Loop: Header=BB2_9 Depth=1
	str	w0, [x26, #8]
	ldr	x8, [x19, #184]
	mov	x0, x24
	bl	_OUTLINED_FUNCTION_18
	mov	w20, #0                         ; =0x0
	mov	w27, #0                         ; =0x0
	str	w0, [x26, #20]
	ldr	w8, [sp, #12]                   ; 4-byte Folded Reload
	str	w8, [x26, #12]
	add	x21, x24, #32
	add	x22, x26, #24
LBB2_63:                                ;   Parent Loop BB2_9 Depth=1
                                        ; =>  This Inner Loop Header: Depth=2
	cmp	x25, w27, uxtw
	b.ls	LBB2_43
; %bb.64:                               ;   in Loop: Header=BB2_63 Depth=2
	stur	xzr, [x29, #-96]
	add	x1, x21, w20, uxtw
	sub	x0, x29, #96
	bl	_OUTLINED_FUNCTION_36
	ldur	x1, [x29, #-96]
	cbz	x1, LBB2_66
; %bb.65:                               ;   in Loop: Header=BB2_63 Depth=2
	mov	x0, x19
Lloh176:
	adrp	x2, l_.str.35@PAGE
Lloh177:
	add	x2, x2, l_.str.35@PAGEOFF
	bl	_boolean
	cmp	w0, #0
	cset	w8, ne
	b	LBB2_67
LBB2_66:                                ;   in Loop: Header=BB2_63 Depth=2
	mov	w8, #0                          ; =0x0
LBB2_67:                                ;   in Loop: Header=BB2_63 Depth=2
	mov	w9, w27
	strb	w8, [x22, x9]
	add	w27, w9, #1
	add	w20, w20, #8
	b	LBB2_63
LBB2_68:                                ;   in Loop: Header=BB2_9 Depth=1
	mov	x21, x0
	add	x24, x20, #32
	cbz	x21, LBB2_55
LBB2_69:                                ;   Parent Loop BB2_9 Depth=1
                                        ; =>  This Inner Loop Header: Depth=2
	stur	xzr, [x29, #-96]
	sub	x0, x29, #96
	mov	x1, x24
	bl	_OUTLINED_FUNCTION_36
	ldur	x1, [x29, #-96]
	bl	_OUTLINED_FUNCTION_42
	cbz	w0, LBB2_75
; %bb.70:                               ;   in Loop: Header=BB2_69 Depth=2
	ldr	x20, [x19, #272]
	ldur	x0, [x29, #-96]
	cbz	x0, LBB2_72
; %bb.71:                               ;   in Loop: Header=BB2_69 Depth=2
	ldr	x8, [x19, #96]
	blr	x8
LBB2_72:                                ;   in Loop: Header=BB2_69 Depth=2
	blr	x20
	mov	x20, x0
Lloh178:
	adrp	x1, l_.str.66@PAGE
Lloh179:
	add	x1, x1, l_.str.66@PAGEOFF
	bl	_same
	cbnz	w0, LBB2_74
; %bb.73:                               ;   in Loop: Header=BB2_69 Depth=2
	mov	x0, x20
Lloh180:
	adrp	x1, l_.str.67@PAGE
Lloh181:
	add	x1, x1, l_.str.67@PAGEOFF
	bl	_same
	cbz	w0, LBB2_75
LBB2_74:                                ;   in Loop: Header=BB2_69 Depth=2
	sturb	wzr, [x29, #-97]
	sub	x8, x29, #97
	stur	x8, [x29, #-112]
	ldur	x1, [x29, #-96]
	sub	x4, x29, #112
	mov	x0, x19
Lloh182:
	adrp	x2, l_.str.4@PAGE
Lloh183:
	add	x2, x2, l_.str.4@PAGEOFF
	bl	_OUTLINED_FUNCTION_10
LBB2_75:                                ;   in Loop: Header=BB2_69 Depth=2
	add	x24, x24, #8
	sub	x21, x21, #1
	cbnz	x21, LBB2_69
	b	LBB2_55
LBB2_76:
	mov	x21, #0                         ; =0x0
	mov	w22, #88                        ; =0x58
	ldr	x23, [sp, #16]                  ; 8-byte Folded Reload
LBB2_77:                                ; =>This Loop Header: Depth=1
                                        ;     Child Loop BB2_81 Depth 2
	cmp	x21, #8
	b.eq	LBB2_4
; %bb.78:                               ;   in Loop: Header=BB2_77 Depth=1
	madd	x20, x21, x22, x23
	ldr	w0, [x20, #16]
	cbz	w0, LBB2_85
; %bb.79:                               ;   in Loop: Header=BB2_77 Depth=1
	bl	_OUTLINED_FUNCTION_15
	cbz	x0, LBB2_85
; %bb.80:                               ;   in Loop: Header=BB2_77 Depth=1
	add	x8, sp, #96
	mov	x9, x27
	cbz	x9, LBB2_84
LBB2_81:                                ;   Parent Loop BB2_77 Depth=1
                                        ; =>  This Inner Loop Header: Depth=2
	ldr	x10, [x8]
	cmp	x10, x0
	b.eq	LBB2_83
; %bb.82:                               ;   in Loop: Header=BB2_81 Depth=2
	sub	x9, x9, #1
	add	x8, x8, #8
	cbz	x9, LBB2_84
	b	LBB2_81
LBB2_83:                                ;   in Loop: Header=BB2_77 Depth=1
	cbnz	w9, LBB2_85
LBB2_84:                                ;   in Loop: Header=BB2_77 Depth=1
	bl	_OUTLINED_FUNCTION_17
	bl	_visualClear
LBB2_85:                                ;   in Loop: Header=BB2_77 Depth=1
	add	x21, x21, #1
	b	LBB2_77
	.loh AdrpAdd	Lloh134, Lloh135
	.loh AdrpAdd	Lloh140, Lloh141
	.loh AdrpAdd	Lloh138, Lloh139
	.loh AdrpAdd	Lloh136, Lloh137
	.loh AdrpAdd	Lloh142, Lloh143
	.loh AdrpAdd	Lloh146, Lloh147
	.loh AdrpAdd	Lloh144, Lloh145
	.loh AdrpAdd	Lloh148, Lloh149
	.loh AdrpAdd	Lloh152, Lloh153
	.loh AdrpAdd	Lloh150, Lloh151
	.loh AdrpAdd	Lloh158, Lloh159
	.loh AdrpAdd	Lloh156, Lloh157
	.loh AdrpAdd	Lloh154, Lloh155
	.loh AdrpAdd	Lloh160, Lloh161
	.loh AdrpAdd	Lloh162, Lloh163
	.loh AdrpAdd	Lloh166, Lloh167
	.loh AdrpAdd	Lloh164, Lloh165
	.loh AdrpAdd	Lloh168, Lloh169
	.loh AdrpAdd	Lloh170, Lloh171
	.loh AdrpAdd	Lloh172, Lloh173
	.loh AdrpAdd	Lloh174, Lloh175
	.loh AdrpAdd	Lloh176, Lloh177
	.loh AdrpAdd	Lloh178, Lloh179
	.loh AdrpAdd	Lloh180, Lloh181
	.loh AdrpAdd	Lloh182, Lloh183
                                        ; -- End function
	.p2align	2                               ; -- Begin function show
_show:                                  ; @show
; %bb.0:
	sub	sp, sp, #32
	stp	x29, x30, [sp, #16]             ; 16-byte Folded Spill
	add	x29, sp, #16
	mov	w8, #1                          ; =0x1
	sturb	w8, [x29, #-1]
	sub	x8, x29, #1
	str	x8, [sp]
	mov	x4, sp
	bl	_OUTLINED_FUNCTION_10
	ldp	x29, x30, [sp, #16]             ; 16-byte Folded Reload
	add	sp, sp, #32
	ret
                                        ; -- End function
	.p2align	2                               ; -- Begin function copy
_copy:                                  ; @copy
; %bb.0:
	cbz	x2, LBB4_2
LBB4_1:                                 ; =>This Inner Loop Header: Depth=1
	sub	x2, x2, #1
	ldrb	w8, [x1], #1
	strb	w8, [x0], #1
	cbnz	x2, LBB4_1
LBB4_2:
	ret
                                        ; -- End function
	.p2align	2                               ; -- Begin function gun
_gun:                                   ; @gun
; %bb.0:
	sub	sp, sp, #80
	stp	x24, x23, [sp, #16]             ; 16-byte Folded Spill
	stp	x22, x21, [sp, #32]             ; 16-byte Folded Spill
	stp	x20, x19, [sp, #48]             ; 16-byte Folded Spill
	stp	x29, x30, [sp, #64]             ; 16-byte Folded Spill
	add	x29, sp, #64
	mov	x19, x0
	bl	_skin
	mov	x20, x0
Lloh184:
	adrp	x2, l_.str.1@PAGE
Lloh185:
	add	x2, x2, l_.str.1@PAGEOFF
	bl	_OUTLINED_FUNCTION_17
	bl	_number
	mov	x8, x0
	str	w0, [sp, #12]
	mov	w0, #4                          ; =0x4
	cbz	x20, LBB5_13
; %bb.1:
	cmp	w8, #2
	b.lo	LBB5_13
; %bb.2:
	bl	_OUTLINED_FUNCTION_17
	bl	_assetsReady
	cbz	w0, LBB5_10
; %bb.3:
	add	x8, sp, #12
	str	x8, [sp]
	ldr	x1, [x19, #408]
Lloh186:
	adrp	x2, l_.str.91@PAGE
Lloh187:
	add	x2, x2, l_.str.91@PAGEOFF
	mov	x4, sp
	mov	x0, x19
	bl	_OUTLINED_FUNCTION_10
	cbz	x0, LBB5_13
; %bb.4:
	mov	x21, x0
Lloh188:
	adrp	x2, l_.str.26@PAGE
Lloh189:
	add	x2, x2, l_.str.26@PAGEOFF
	bl	_OUTLINED_FUNCTION_2
	bl	_OUTLINED_FUNCTION_4
	ldr	w8, [sp, #12]
	cmp	w0, w8
	b.ne	LBB5_11
; %bb.5:
Lloh190:
	adrp	x2, l_.str.92@PAGE
Lloh191:
	add	x2, x2, l_.str.92@PAGEOFF
	bl	_OUTLINED_FUNCTION_5
	mov	x1, x0
	bl	_OUTLINED_FUNCTION_31
	mov	x22, x0
	bl	_OUTLINED_FUNCTION_52
	ldr	w4, [sp, #12]
	bl	_OUTLINED_FUNCTION_17
	mov	x2, x21
	mov	x3, x22
	bl	_gunStage
	cbz	w0, LBB5_12
; %bb.6:
	ldr	w1, [sp, #12]
	mov	x0, x19
	bl	_liveWeapon
	cbz	x0, LBB5_9
; %bb.7:
	mov	x24, x0
Lloh192:
	adrp	x2, l_.str.25@PAGE
Lloh193:
	add	x2, x2, l_.str.25@PAGEOFF
	bl	_OUTLINED_FUNCTION_21
	bl	_ref
	mov	x23, x0
Lloh194:
	adrp	x2, l_.str.27@PAGE
Lloh195:
	add	x2, x2, l_.str.27@PAGEOFF
	bl	_OUTLINED_FUNCTION_21
	bl	_ref
	cmp	x23, x21
	ccmp	x0, x22, #0, eq
	b.eq	LBB5_9
; %bb.8:
	mov	x3, x0
	ldr	w4, [sp, #12]
	bl	_OUTLINED_FUNCTION_17
	mov	x2, x23
	bl	_gunStage
	cbz	w0, LBB5_12
LBB5_9:
	mov	x0, x19
	bl	_refresh
	mov	w0, #2                          ; =0x2
	b	LBB5_13
LBB5_10:
	mov	w0, #3                          ; =0x3
	b	LBB5_13
LBB5_11:
	mov	w0, #0                          ; =0x0
	b	LBB5_13
LBB5_12:
	bl	_OUTLINED_FUNCTION_52
	mov	w0, #6                          ; =0x6
LBB5_13:
	ldp	x29, x30, [sp, #64]             ; 16-byte Folded Reload
	ldp	x20, x19, [sp, #48]             ; 16-byte Folded Reload
	ldp	x22, x21, [sp, #32]             ; 16-byte Folded Reload
	ldp	x24, x23, [sp, #16]             ; 16-byte Folded Reload
	add	sp, sp, #80
	ret
	.loh AdrpAdd	Lloh184, Lloh185
	.loh AdrpAdd	Lloh186, Lloh187
	.loh AdrpAdd	Lloh188, Lloh189
	.loh AdrpAdd	Lloh190, Lloh191
	.loh AdrpAdd	Lloh194, Lloh195
	.loh AdrpAdd	Lloh192, Lloh193
                                        ; -- End function
	.p2align	2                               ; -- Begin function fist
_fist:                                  ; @fist
; %bb.0:
	sub	sp, sp, #128
	stp	x28, x27, [sp, #32]             ; 16-byte Folded Spill
	stp	x26, x25, [sp, #48]             ; 16-byte Folded Spill
	stp	x24, x23, [sp, #64]             ; 16-byte Folded Spill
	stp	x22, x21, [sp, #80]             ; 16-byte Folded Spill
	stp	x20, x19, [sp, #96]             ; 16-byte Folded Spill
	stp	x29, x30, [sp, #112]            ; 16-byte Folded Spill
	add	x29, sp, #112
	mov	x20, x1
	mov	x19, x0
	bl	_skin
	cbz	x0, LBB6_5
; %bb.1:
	mov	x22, x0
Lloh196:
	adrp	x2, l_.str.1@PAGE
Lloh197:
	add	x2, x2, l_.str.1@PAGEOFF
	bl	_OUTLINED_FUNCTION_11
	cmp	w0, #1
	b.ne	LBB6_5
; %bb.2:
	ldr	x1, [x19, #416]
Lloh198:
	adrp	x3, l_.str.102@PAGE
Lloh199:
	add	x3, x3, l_.str.102@PAGEOFF
	mov	x0, x19
	bl	_OUTLINED_FUNCTION_7
	cbz	x0, LBB6_7
; %bb.3:
	bl	_OUTLINED_FUNCTION_58
	cbz	x0, LBB6_6
; %bb.4:
	mov	x21, x0
Lloh200:
	adrp	x2, l_.str.19@PAGE
Lloh201:
	add	x2, x2, l_.str.19@PAGEOFF
	bl	_OUTLINED_FUNCTION_13
	bl	_boolean
	cbz	w0, LBB6_6
	b	LBB6_10
LBB6_5:
	mov	w0, #4                          ; =0x4
LBB6_6:
	ldp	x29, x30, [sp, #112]            ; 16-byte Folded Reload
	b	_OUTLINED_FUNCTION_24
LBB6_7:
Lloh202:
	adrp	x1, l_.str.68@PAGE
Lloh203:
	add	x1, x1, l_.str.68@PAGEOFF
Lloh204:
	adrp	x2, l_.str.106@PAGE
Lloh205:
	add	x2, x2, l_.str.106@PAGEOFF
	bl	_OUTLINED_FUNCTION_28
	mov	x1, x0
Lloh206:
	adrp	x3, l_.str.107@PAGE
Lloh207:
	add	x3, x3, l_.str.107@PAGEOFF
	mov	x0, x19
	bl	_OUTLINED_FUNCTION_7
	cbz	x0, LBB6_6
; %bb.8:
	mov	x21, x0
Lloh208:
	adrp	x2, l_.str.108@PAGE
Lloh209:
	add	x2, x2, l_.str.108@PAGEOFF
	bl	_OUTLINED_FUNCTION_13
	bl	_boolean
	cbz	w0, LBB6_6
; %bb.9:
Lloh210:
	adrp	x2, l_.str.13@PAGE
Lloh211:
	add	x2, x2, l_.str.13@PAGEOFF
	bl	_OUTLINED_FUNCTION_2
	mov	x1, x0
Lloh212:
	adrp	x2, l_.str.109@PAGE
Lloh213:
	add	x2, x2, l_.str.109@PAGEOFF
	mov	x0, x19
	bl	_byte
	cbz	w0, LBB6_6
LBB6_10:
	bl	_OUTLINED_FUNCTION_13
	mov	w2, #0                          ; =0x0
	bl	_bone
	mov	x24, x0
	str	x0, [sp, #16]
	bl	_OUTLINED_FUNCTION_13
	mov	w2, #1                          ; =0x1
	bl	_bone
	mov	x23, x0
	str	x0, [sp, #24]
	bl	_OUTLINED_FUNCTION_21
	bl	_alive
	cbz	w0, LBB6_6
; %bb.11:
	bl	_OUTLINED_FUNCTION_33
	bl	_alive
	cbz	w0, LBB6_6
; %bb.12:
	bl	_OUTLINED_FUNCTION_14
	bl	_assetsReady
	cbz	w0, LBB6_40
; %bb.13:
	add	x8, x19, #31, lsl #12           ; =126976
	add	x25, x8, #2148
	ldr	w0, [x25]
	cbz	w0, LBB6_15
; %bb.14:
	bl	_OUTLINED_FUNCTION_15
	b	LBB6_16
LBB6_15:
	mov	x0, #0                          ; =0x0
LBB6_16:
	add	x8, x19, #37, lsl #12           ; =151552
	add	x9, x8, #3572
	cmp	x0, x21
	str	x25, [sp]                       ; 8-byte Folded Spill
	b.eq	LBB6_18
; %bb.17:
	mov	w25, #1                         ; =0x1
	b	LBB6_19
LBB6_18:
	ldr	w8, [x25, #12]
	cmp	w8, w20
	cset	w25, ne
LBB6_19:
	mov	x26, #0                         ; =0x0
	str	x9, [sp, #8]                    ; 8-byte Folded Spill
	add	x27, x9, #4
	add	x28, sp, #16
LBB6_20:                                ; =>This Inner Loop Header: Depth=1
	cmp	x26, #16
	b.eq	LBB6_31
; %bb.21:                               ;   in Loop: Header=BB6_20 Depth=1
	ldur	w0, [x27, #-4]
	cbz	w0, LBB6_23
; %bb.22:                               ;   in Loop: Header=BB6_20 Depth=1
	bl	_OUTLINED_FUNCTION_15
	mov	x1, x0
	b	LBB6_24
LBB6_23:                                ;   in Loop: Header=BB6_20 Depth=1
	mov	x1, #0                          ; =0x0
LBB6_24:                                ;   in Loop: Header=BB6_20 Depth=1
	bl	_OUTLINED_FUNCTION_42
	cbz	w0, LBB6_29
; %bb.25:                               ;   in Loop: Header=BB6_20 Depth=1
	ldr	w0, [x27]
	cbz	w0, LBB6_27
; %bb.26:                               ;   in Loop: Header=BB6_20 Depth=1
	bl	_OUTLINED_FUNCTION_15
	b	LBB6_28
LBB6_27:                                ;   in Loop: Header=BB6_20 Depth=1
	mov	x0, #0                          ; =0x0
LBB6_28:                                ;   in Loop: Header=BB6_20 Depth=1
	ldr	x8, [x28, x26]
	cmp	x0, x8
	b.eq	LBB6_30
LBB6_29:                                ;   in Loop: Header=BB6_20 Depth=1
	mov	w25, #1                         ; =0x1
LBB6_30:                                ;   in Loop: Header=BB6_20 Depth=1
	add	x26, x26, #8
	add	x27, x27, #88
	b	LBB6_20
LBB6_31:
	cbz	w25, LBB6_43
; %bb.32:
	bl	_OUTLINED_FUNCTION_60
Lloh214:
	adrp	x2, l_.str.29@PAGE
Lloh215:
	add	x2, x2, l_.str.29@PAGEOFF
	bl	_OUTLINED_FUNCTION_11
	mov	x26, x0
Lloh216:
	adrp	x2, l_.str.97@PAGE
Lloh217:
	add	x2, x2, l_.str.97@PAGEOFF
	bl	_OUTLINED_FUNCTION_14
	bl	_OUTLINED_FUNCTION_3
	bl	_OUTLINED_FUNCTION_4
	cmp	w0, #0
	cset	w22, eq
	csel	w25, w26, w0, eq
	mov	x0, x19
	mov	x1, x26
	mov	x2, x24
	bl	_OUTLINED_FUNCTION_51
	cbz	x0, LBB6_40
; %bb.33:
	ldr	x8, [x19, #184]
	bl	_OUTLINED_FUNCTION_18
	ldr	x26, [sp, #8]                   ; 8-byte Folded Reload
	str	w0, [x26]
	cbz	x24, LBB6_35
; %bb.34:
	ldr	x8, [x19, #184]
	mov	x0, x24
	bl	_OUTLINED_FUNCTION_18
	b	LBB6_36
LBB6_35:
	mov	w0, #0                          ; =0x0
LBB6_36:
	str	w0, [x26, #4]
	mov	x0, x19
	mov	x1, x25
	mov	x2, x23
	mov	w3, #1                          ; =0x1
	mov	x4, x22
	bl	_instance
	cbz	x0, LBB6_39
; %bb.37:
	ldr	x8, [x19, #184]
	bl	_OUTLINED_FUNCTION_18
	str	w0, [x26, #88]
	cbz	x23, LBB6_41
; %bb.38:
	ldr	x8, [x19, #184]
	mov	x0, x23
	bl	_OUTLINED_FUNCTION_18
	b	LBB6_42
LBB6_39:
	bl	_OUTLINED_FUNCTION_60
LBB6_40:
	mov	w0, #3                          ; =0x3
	b	LBB6_6
LBB6_41:
	mov	w0, #0                          ; =0x0
LBB6_42:
	ldr	x22, [sp]                       ; 8-byte Folded Reload
	str	w0, [x26, #92]
	bl	_OUTLINED_FUNCTION_9
	str	w0, [x22]
	str	w20, [x22, #12]
LBB6_43:
	mov	x21, #0                         ; =0x0
	add	x8, x19, #37, lsl #12           ; =151552
	add	x22, x8, #3572
Lloh218:
	adrp	x20, l_.str@PAGE
Lloh219:
	add	x20, x20, l_.str@PAGEOFF
LBB6_44:                                ; =>This Inner Loop Header: Depth=1
	cmp	x21, #176
	b.eq	LBB6_49
; %bb.45:                               ;   in Loop: Header=BB6_44 Depth=1
	ldr	w0, [x22, x21]
	cbz	w0, LBB6_47
; %bb.46:                               ;   in Loop: Header=BB6_44 Depth=1
	bl	_OUTLINED_FUNCTION_15
	mov	x1, x0
	b	LBB6_48
LBB6_47:                                ;   in Loop: Header=BB6_44 Depth=1
	mov	x1, #0                          ; =0x0
LBB6_48:                                ;   in Loop: Header=BB6_44 Depth=1
	bl	_OUTLINED_FUNCTION_59
	add	x21, x21, #88
	b	LBB6_44
LBB6_49:
	mov	w0, #2                          ; =0x2
	b	LBB6_6
	.loh AdrpAdd	Lloh196, Lloh197
	.loh AdrpAdd	Lloh198, Lloh199
	.loh AdrpAdd	Lloh200, Lloh201
	.loh AdrpAdd	Lloh206, Lloh207
	.loh AdrpAdd	Lloh204, Lloh205
	.loh AdrpAdd	Lloh202, Lloh203
	.loh AdrpAdd	Lloh208, Lloh209
	.loh AdrpAdd	Lloh212, Lloh213
	.loh AdrpAdd	Lloh210, Lloh211
	.loh AdrpAdd	Lloh216, Lloh217
	.loh AdrpAdd	Lloh214, Lloh215
	.loh AdrpAdd	Lloh218, Lloh219
                                        ; -- End function
	.p2align	2                               ; -- Begin function number
_number:                                ; @number
; %bb.0:
	sub	sp, sp, #32
	stp	x29, x30, [sp, #16]             ; 16-byte Folded Spill
	add	x29, sp, #16
	stur	wzr, [x29, #-4]
	sub	x3, x29, #4
	bl	_get
	ldur	w0, [x29, #-4]
	ldp	x29, x30, [sp, #16]             ; 16-byte Folded Reload
	b	_OUTLINED_FUNCTION_40
                                        ; -- End function
	.p2align	2                               ; -- Begin function skin
_skin:                                  ; @skin
; %bb.0:
	sub	sp, sp, #32
	stp	x29, x30, [sp, #16]             ; 16-byte Folded Spill
	bl	_OUTLINED_FUNCTION_65
	ldr	x1, [x0, #392]
Lloh220:
	adrp	x2, l_.str.125@PAGE
Lloh221:
	add	x2, x2, l_.str.125@PAGEOFF
	mov	x4, sp
	bl	_OUTLINED_FUNCTION_10
	ldp	x29, x30, [sp, #16]             ; 16-byte Folded Reload
	b	_OUTLINED_FUNCTION_53
	.loh AdrpAdd	Lloh220, Lloh221
                                        ; -- End function
	.p2align	2                               ; -- Begin function avatar
_avatar:                                ; @avatar
; %bb.0:
	stp	x20, x19, [sp, #-32]!           ; 16-byte Folded Spill
	stp	x29, x30, [sp, #16]             ; 16-byte Folded Spill
	add	x29, sp, #16
	mov	x20, x1
	mov	x19, x0
	ldr	x1, [x0, #416]
Lloh222:
	adrp	x3, l_.str.102@PAGE
Lloh223:
	add	x3, x3, l_.str.102@PAGEOFF
	bl	_OUTLINED_FUNCTION_7
	cmp	x0, #0
	cset	w8, eq
	str	w8, [x20]
	cbz	x0, LBB9_4
; %bb.1:
	bl	_OUTLINED_FUNCTION_58
	cbz	x0, LBB9_7
; %bb.2:
	mov	x20, x0
Lloh224:
	adrp	x2, l_.str.19@PAGE
Lloh225:
	add	x2, x2, l_.str.19@PAGEOFF
	bl	_OUTLINED_FUNCTION_17
	bl	_boolean
	cbz	w0, LBB9_6
; %bb.3:
Lloh226:
	adrp	x2, l_.str.9@PAGE
Lloh227:
	add	x2, x2, l_.str.9@PAGEOFF
	bl	_OUTLINED_FUNCTION_6
	ldp	x29, x30, [sp, #16]             ; 16-byte Folded Reload
	ldp	x20, x19, [sp], #32             ; 16-byte Folded Reload
	b	_call
LBB9_4:
Lloh228:
	adrp	x1, l_.str.68@PAGE
Lloh229:
	add	x1, x1, l_.str.68@PAGEOFF
Lloh230:
	adrp	x2, l_.str.106@PAGE
Lloh231:
	add	x2, x2, l_.str.106@PAGEOFF
	bl	_OUTLINED_FUNCTION_28
	mov	x1, x0
Lloh232:
	adrp	x3, l_.str.107@PAGE
Lloh233:
	add	x3, x3, l_.str.107@PAGEOFF
	mov	x0, x19
	bl	_OUTLINED_FUNCTION_7
	cbz	x0, LBB9_7
; %bb.5:
	mov	x20, x0
Lloh234:
	adrp	x2, l_.str.108@PAGE
Lloh235:
	add	x2, x2, l_.str.108@PAGEOFF
	bl	_OUTLINED_FUNCTION_17
	bl	_boolean
	cmp	w0, #0
	csel	x0, xzr, x20, eq
	b	LBB9_7
LBB9_6:
	mov	x0, #0                          ; =0x0
LBB9_7:
	ldp	x29, x30, [sp, #16]             ; 16-byte Folded Reload
	b	_OUTLINED_FUNCTION_44
	.loh AdrpAdd	Lloh222, Lloh223
	.loh AdrpAdd	Lloh224, Lloh225
	.loh AdrpAdd	Lloh226, Lloh227
	.loh AdrpAdd	Lloh232, Lloh233
	.loh AdrpAdd	Lloh230, Lloh231
	.loh AdrpAdd	Lloh228, Lloh229
	.loh AdrpAdd	Lloh234, Lloh235
                                        ; -- End function
	.p2align	2                               ; -- Begin function clothes
_clothes:                               ; @clothes
; %bb.0:
	stp	x22, x21, [sp, #-48]!           ; 16-byte Folded Spill
	stp	x20, x19, [sp, #16]             ; 16-byte Folded Spill
	stp	x29, x30, [sp, #32]             ; 16-byte Folded Spill
	add	x29, sp, #32
	mov	x20, x3
	mov	x21, x1
	mov	x19, x0
	cbz	w2, LBB10_4
; %bb.1:
Lloh236:
	adrp	x2, l_.str.13@PAGE
Lloh237:
	add	x2, x2, l_.str.13@PAGEOFF
	bl	_OUTLINED_FUNCTION_2
	mov	x21, x0
Lloh238:
	adrp	x2, l_.str.109@PAGE
Lloh239:
	add	x2, x2, l_.str.109@PAGEOFF
	bl	_OUTLINED_FUNCTION_13
	bl	_byte
	cbz	w0, LBB10_5
; %bb.2:
Lloh240:
	adrp	x2, l_.str.129@PAGE
Lloh241:
	add	x2, x2, l_.str.129@PAGEOFF
	bl	_OUTLINED_FUNCTION_5
	str	w0, [x20]
Lloh242:
	adrp	x2, l_.str.130@PAGE
Lloh243:
	add	x2, x2, l_.str.130@PAGEOFF
LBB10_3:
	bl	_OUTLINED_FUNCTION_13
	ldp	x29, x30, [sp, #32]             ; 16-byte Folded Reload
	ldp	x20, x19, [sp, #16]             ; 16-byte Folded Reload
	ldp	x22, x21, [sp], #48             ; 16-byte Folded Reload
	b	_ref
LBB10_4:
Lloh244:
	adrp	x2, l_.str.131@PAGE
Lloh245:
	add	x2, x2, l_.str.131@PAGEOFF
	bl	_OUTLINED_FUNCTION_13
	bl	_byte
	cbz	w0, LBB10_6
LBB10_5:
	mov	x0, #0                          ; =0x0
	ldp	x29, x30, [sp, #32]             ; 16-byte Folded Reload
	b	_OUTLINED_FUNCTION_26
LBB10_6:
Lloh246:
	adrp	x2, l_.str.132@PAGE
Lloh247:
	add	x2, x2, l_.str.132@PAGEOFF
	bl	_OUTLINED_FUNCTION_13
	bl	_boolean
	cbz	w0, LBB10_5
; %bb.7:
Lloh248:
	adrp	x2, l_.str.133@PAGE
Lloh249:
	add	x2, x2, l_.str.133@PAGEOFF
	bl	_OUTLINED_FUNCTION_13
	bl	_ref
	mov	x21, x0
Lloh250:
	adrp	x2, l_.str.134@PAGE
Lloh251:
	add	x2, x2, l_.str.134@PAGEOFF
	bl	_OUTLINED_FUNCTION_5
	str	w0, [x20]
Lloh252:
	adrp	x2, l_.str.135@PAGE
Lloh253:
	add	x2, x2, l_.str.135@PAGEOFF
	b	LBB10_3
	.loh AdrpAdd	Lloh238, Lloh239
	.loh AdrpAdd	Lloh236, Lloh237
	.loh AdrpAdd	Lloh242, Lloh243
	.loh AdrpAdd	Lloh240, Lloh241
	.loh AdrpAdd	Lloh244, Lloh245
	.loh AdrpAdd	Lloh246, Lloh247
	.loh AdrpAdd	Lloh252, Lloh253
	.loh AdrpAdd	Lloh250, Lloh251
	.loh AdrpAdd	Lloh248, Lloh249
                                        ; -- End function
	.p2align	2                               ; -- Begin function call
_call:                                  ; @call
; %bb.0:
	cbz	x1, LBB11_4
; %bb.1:
	stp	x24, x23, [sp, #-64]!           ; 16-byte Folded Spill
	stp	x22, x21, [sp, #16]             ; 16-byte Folded Spill
	stp	x20, x19, [sp, #32]             ; 16-byte Folded Spill
	stp	x29, x30, [sp, #48]             ; 16-byte Folded Spill
	add	x29, sp, #48
	mov	x19, x4
	mov	x20, x3
	mov	x21, x2
	mov	x23, x1
	mov	x22, x0
	bl	_OUTLINED_FUNCTION_20
	mov	x24, x0
	ldr	x8, [x22, #144]
	blr	x8
	cbz	w0, LBB11_3
; %bb.2:
	ldr	x8, [x22, #168]
	mov	x0, x23
	blr	x8
	mov	x23, x0
LBB11_3:
	mov	x0, x22
	mov	x1, x24
	mov	x2, x23
	mov	x3, x21
	mov	x4, x20
	mov	x5, x19
	ldp	x29, x30, [sp, #48]             ; 16-byte Folded Reload
	ldp	x20, x19, [sp, #32]             ; 16-byte Folded Reload
	ldp	x22, x21, [sp, #16]             ; 16-byte Folded Reload
	ldp	x24, x23, [sp], #64             ; 16-byte Folded Reload
	b	_invoke
LBB11_4:
	mov	x0, #0                          ; =0x0
	ret
                                        ; -- End function
	.p2align	2                               ; -- Begin function ref
_ref:                                   ; @ref
; %bb.0:
	sub	sp, sp, #32
	stp	x29, x30, [sp, #16]             ; 16-byte Folded Spill
	add	x29, sp, #16
	str	xzr, [sp, #8]
	add	x3, sp, #8
	bl	_get
	ldr	x0, [sp, #8]
	ldp	x29, x30, [sp, #16]             ; 16-byte Folded Reload
	b	_OUTLINED_FUNCTION_53
                                        ; -- End function
	.p2align	2                               ; -- Begin function listEqual
_listEqual:                             ; @listEqual
; %bb.0:
	sub	sp, sp, #128
	stp	x28, x27, [sp, #32]             ; 16-byte Folded Spill
	stp	x26, x25, [sp, #48]             ; 16-byte Folded Spill
	stp	x24, x23, [sp, #64]             ; 16-byte Folded Spill
	stp	x22, x21, [sp, #80]             ; 16-byte Folded Spill
	stp	x20, x19, [sp, #96]             ; 16-byte Folded Spill
	stp	x29, x30, [sp, #112]            ; 16-byte Folded Spill
	add	x29, sp, #112
	mov	x21, x0
	mov	w0, #0                          ; =0x0
	cbz	x1, LBB13_11
; %bb.1:
	mov	x19, x2
	cbz	x2, LBB13_11
; %bb.2:
	mov	x20, x1
Lloh254:
	adrp	x2, l_.str.22@PAGE
Lloh255:
	add	x2, x2, l_.str.22@PAGEOFF
	mov	x0, x21
	bl	_OUTLINED_FUNCTION_3
	bl	_OUTLINED_FUNCTION_25
	cmp	w0, #64
	b.hi	LBB13_9
; %bb.3:
	mov	x22, x0
Lloh256:
	adrp	x2, l_.str.22@PAGE
Lloh257:
	add	x2, x2, l_.str.22@PAGEOFF
	mov	x0, x21
	mov	x1, x19
	bl	_OUTLINED_FUNCTION_3
	bl	_OUTLINED_FUNCTION_25
	cmp	w0, w22
	b.ne	LBB13_9
; %bb.4:
	mov	w25, #0                         ; =0x0
	add	x26, sp, #28
Lloh258:
	adrp	x23, l_.str.23@PAGE
Lloh259:
	add	x23, x23, l_.str.23@PAGEOFF
	add	x27, sp, #12
Lloh260:
	adrp	x24, l_.str.136@PAGE
Lloh261:
	add	x24, x24, l_.str.136@PAGEOFF
LBB13_5:                                ; =>This Inner Loop Header: Depth=1
	str	w25, [sp, #28]
	cmp	w25, w22
	b.hs	LBB13_10
; %bb.6:                                ;   in Loop: Header=BB13_5 Depth=1
	str	x26, [sp, #16]
	add	x4, sp, #16
	mov	x0, x21
	mov	x1, x20
	mov	x2, x23
	bl	_OUTLINED_FUNCTION_10
	bl	_OUTLINED_FUNCTION_25
	str	w0, [sp, #12]
	str	x27, [sp]
	mov	x4, sp
	mov	x0, x21
	mov	x1, x19
	mov	x2, x24
	bl	_OUTLINED_FUNCTION_10
	cbz	x0, LBB13_10
; %bb.7:                                ;   in Loop: Header=BB13_5 Depth=1
	ldr	x8, [x21, #168]
	blr	x8
	ldrb	w8, [x0]
	cbz	w8, LBB13_10
; %bb.8:                                ;   in Loop: Header=BB13_5 Depth=1
	ldr	w8, [sp, #28]
	add	w25, w8, #1
	b	LBB13_5
LBB13_9:
	mov	w0, #0                          ; =0x0
	b	LBB13_11
LBB13_10:
	cmp	w25, w22
	cset	w0, hs
LBB13_11:
	ldp	x29, x30, [sp, #112]            ; 16-byte Folded Reload
	b	_OUTLINED_FUNCTION_24
	.loh AdrpAdd	Lloh254, Lloh255
	.loh AdrpAdd	Lloh256, Lloh257
	.loh AdrpAdd	Lloh260, Lloh261
	.loh AdrpAdd	Lloh258, Lloh259
                                        ; -- End function
	.p2align	2                               ; -- Begin function visualClear
_visualClear:                           ; @visualClear
; %bb.0:
	sub	sp, sp, #96
	stp	x26, x25, [sp, #16]             ; 16-byte Folded Spill
	stp	x24, x23, [sp, #32]             ; 16-byte Folded Spill
	stp	x22, x21, [sp, #48]             ; 16-byte Folded Spill
	stp	x20, x19, [sp, #64]             ; 16-byte Folded Spill
	stp	x29, x30, [sp, #80]             ; 16-byte Folded Spill
	add	x29, sp, #80
	bl	_OUTLINED_FUNCTION_48
	ldr	w0, [x1, #4]
	cbz	w0, LBB14_3
; %bb.1:
	ldr	x8, [x20, #192]
	blr	x8
	cbz	x0, LBB14_3
; %bb.2:
	mov	x1, x0
	mov	x0, x20
	bl	_destroy
LBB14_3:
	ldr	w0, [x19, #20]
	cbz	w0, LBB14_12
; %bb.4:
	ldr	x8, [x20, #192]
	blr	x8
	cbz	x0, LBB14_12
; %bb.5:
	mov	x22, x0
	ldr	x8, [x20, #208]
	blr	x8
	cmp	x0, #64
	b.hi	LBB14_12
; %bb.6:
	mov	x21, x0
	mov	w23, #0                         ; =0x0
	mov	x24, #0                         ; =0x0
	add	x25, x22, #32
	add	x26, x19, #24
Lloh262:
	adrp	x22, l_.str.4@PAGE
Lloh263:
	add	x22, x22, l_.str.4@PAGEOFF
LBB14_7:                                ; =>This Inner Loop Header: Depth=1
	cmp	w24, w21
	b.hs	LBB14_12
; %bb.8:                                ;   in Loop: Header=BB14_7 Depth=1
	str	xzr, [sp, #8]
	add	x1, x25, w23, uxtw
	add	x0, sp, #8
	bl	_OUTLINED_FUNCTION_36
	ldr	x1, [sp, #8]
	mov	x0, x20
	bl	_alive
	cbz	w0, LBB14_11
; %bb.9:                                ;   in Loop: Header=BB14_7 Depth=1
	ldrb	w8, [x26, x24]
	cbz	w8, LBB14_11
; %bb.10:                               ;   in Loop: Header=BB14_7 Depth=1
	ldr	x1, [sp, #8]
	mov	x0, x20
	mov	x2, x22
	bl	_show
LBB14_11:                               ;   in Loop: Header=BB14_7 Depth=1
	add	x24, x24, #1
	add	w23, w23, #8
	b	LBB14_7
LBB14_12:
	ldr	w0, [x19]
	cbz	w0, LBB14_14
; %bb.13:
	bl	_OUTLINED_FUNCTION_35
LBB14_14:
	str	wzr, [x19]
	ldr	w0, [x19, #4]
	cbz	w0, LBB14_16
; %bb.15:
	bl	_OUTLINED_FUNCTION_35
LBB14_16:
	str	wzr, [x19, #4]
	ldr	w0, [x19, #8]
	cbz	w0, LBB14_18
; %bb.17:
	bl	_OUTLINED_FUNCTION_35
LBB14_18:
	str	wzr, [x19, #8]
	ldr	w0, [x19, #16]
	cbz	w0, LBB14_20
; %bb.19:
	bl	_OUTLINED_FUNCTION_35
LBB14_20:
	str	wzr, [x19, #16]
	ldr	w0, [x19, #20]
	cbz	w0, LBB14_22
; %bb.21:
	bl	_OUTLINED_FUNCTION_35
LBB14_22:
	str	wzr, [x19, #20]
	str	wzr, [x19, #12]
	ldp	x29, x30, [sp, #80]             ; 16-byte Folded Reload
	ldp	x20, x19, [sp, #64]             ; 16-byte Folded Reload
	ldp	x22, x21, [sp, #48]             ; 16-byte Folded Reload
	ldp	x24, x23, [sp, #32]             ; 16-byte Folded Reload
	ldp	x26, x25, [sp, #16]             ; 16-byte Folded Reload
	add	sp, sp, #96
	ret
	.loh AdrpAdd	Lloh262, Lloh263
                                        ; -- End function
	.p2align	2                               ; -- Begin function undo
_undo:                                  ; @undo
; %bb.0:
	sub	sp, sp, #112
	stp	x28, x27, [sp, #16]             ; 16-byte Folded Spill
	stp	x26, x25, [sp, #32]             ; 16-byte Folded Spill
	stp	x24, x23, [sp, #48]             ; 16-byte Folded Spill
	stp	x22, x21, [sp, #64]             ; 16-byte Folded Spill
	stp	x20, x19, [sp, #80]             ; 16-byte Folded Spill
	stp	x29, x30, [sp, #96]             ; 16-byte Folded Spill
	add	x29, sp, #96
	mov	x20, x1
	mov	x19, x0
	mov	x22, #0                         ; =0x0
	ldr	w8, [x0, #388]
	lsl	x9, x8, #6
	sub	x23, x9, x8, lsl #3
	mov	x24, x0
LBB15_1:                                ; =>This Inner Loop Header: Depth=1
	cmp	x23, x22
	b.eq	LBB15_14
; %bb.2:                                ;   in Loop: Header=BB15_1 Depth=1
	add	x25, x24, x23
	ldrb	w8, [x25, #394]
	cbz	w8, LBB15_13
; %bb.3:                                ;   in Loop: Header=BB15_1 Depth=1
	ldrb	w8, [x25, #393]
	cbnz	w8, LBB15_13
; %bb.4:                                ;   in Loop: Header=BB15_1 Depth=1
	cbz	w20, LBB15_6
; %bb.5:                                ;   in Loop: Header=BB15_1 Depth=1
	add	x8, x24, x23
	ldr	w8, [x8, #388]
	cmp	w8, w20
	b.ne	LBB15_13
LBB15_6:                                ;   in Loop: Header=BB15_1 Depth=1
	add	x26, x24, x23
	ldr	w0, [x26, #384]
	cbz	w0, LBB15_12
; %bb.7:                                ;   in Loop: Header=BB15_1 Depth=1
	bl	_OUTLINED_FUNCTION_15
	stp	xzr, xzr, [sp]
	cbz	x0, LBB15_10
; %bb.8:                                ;   in Loop: Header=BB15_1 Depth=1
	mov	x21, x0
	ldr	x8, [x19, #112]
	ldr	x1, [x25, #376]
	mov	x2, sp
	blr	x8
	add	x27, x24, x23
	ldrb	w2, [x27, #392]
	mov	x0, sp
	add	x1, x27, #412
	bl	_equal
	cbz	w0, LBB15_10
; %bb.9:                                ;   in Loop: Header=BB15_1 Depth=1
	ldr	x8, [x19, #120]
	ldr	x1, [x25, #376]
	add	x2, x27, #396
	mov	x0, x21
	blr	x8
LBB15_10:                               ;   in Loop: Header=BB15_1 Depth=1
	ldr	w0, [x26, #384]
	cbz	w0, LBB15_12
; %bb.11:                               ;   in Loop: Header=BB15_1 Depth=1
	bl	_OUTLINED_FUNCTION_19
LBB15_12:                               ;   in Loop: Header=BB15_1 Depth=1
	str	wzr, [x26, #384]
	strb	wzr, [x25, #394]
LBB15_13:                               ;   in Loop: Header=BB15_1 Depth=1
	sub	x24, x24, #56
	add	x22, x22, #56
	b	LBB15_1
LBB15_14:
	ldr	w8, [x19, #388]
	add	x9, x19, #450
	mov	w10, #56                        ; =0x38
	cbz	x8, LBB15_17
LBB15_15:                               ; =>This Inner Loop Header: Depth=1
	sub	w11, w8, #1
	umull	x11, w11, w10
	ldrb	w11, [x9, x11]
	cbnz	w11, LBB15_17
; %bb.16:                               ;   in Loop: Header=BB15_15 Depth=1
	sub	x8, x8, #1
	str	w8, [x19, #388]
	cbnz	x8, LBB15_15
LBB15_17:
	ldp	x29, x30, [sp, #96]             ; 16-byte Folded Reload
	ldp	x20, x19, [sp, #80]             ; 16-byte Folded Reload
	ldp	x22, x21, [sp, #64]             ; 16-byte Folded Reload
	ldp	x24, x23, [sp, #48]             ; 16-byte Folded Reload
	ldp	x26, x25, [sp, #32]             ; 16-byte Folded Reload
	ldp	x28, x27, [sp, #16]             ; 16-byte Folded Reload
	add	sp, sp, #112
	ret
                                        ; -- End function
	.p2align	2                               ; -- Begin function refresh
_refresh:                               ; @refresh
; %bb.0:
	stp	x20, x19, [sp, #-32]!           ; 16-byte Folded Spill
	stp	x29, x30, [sp, #16]             ; 16-byte Folded Spill
	add	x29, sp, #16
	bl	_OUTLINED_FUNCTION_50
	mov	x1, x0
Lloh264:
	adrp	x2, l_.str.9@PAGE
Lloh265:
	add	x2, x2, l_.str.9@PAGEOFF
	mov	x0, x19
	bl	_OUTLINED_FUNCTION_3
	cbz	x0, LBB16_2
; %bb.1:
	mov	x20, x0
Lloh266:
	adrp	x2, l_.str.10@PAGE
Lloh267:
	add	x2, x2, l_.str.10@PAGEOFF
	bl	_OUTLINED_FUNCTION_17
	bl	_OUTLINED_FUNCTION_3
Lloh268:
	adrp	x2, l_.str.11@PAGE
Lloh269:
	add	x2, x2, l_.str.11@PAGEOFF
	bl	_OUTLINED_FUNCTION_6
	ldp	x29, x30, [sp, #16]             ; 16-byte Folded Reload
	ldp	x20, x19, [sp], #32             ; 16-byte Folded Reload
	b	_call
LBB16_2:
	ldp	x29, x30, [sp, #16]             ; 16-byte Folded Reload
	ldp	x20, x19, [sp], #32             ; 16-byte Folded Reload
	ret
	.loh AdrpAdd	Lloh264, Lloh265
	.loh AdrpAdd	Lloh268, Lloh269
	.loh AdrpAdd	Lloh266, Lloh267
                                        ; -- End function
	.p2align	2                               ; -- Begin function fistClear
_fistClear:                             ; @fistClear
; %bb.0:
	stp	x22, x21, [sp, #-48]!           ; 16-byte Folded Spill
	stp	x20, x19, [sp, #16]             ; 16-byte Folded Spill
	stp	x29, x30, [sp, #32]             ; 16-byte Folded Spill
	add	x29, sp, #32
	mov	x19, x0
	add	x21, x0, #31, lsl #12           ; =126976
	add	x8, x0, #37, lsl #12            ; =151552
	add	x20, x8, #3568
	mov	w22, #2                         ; =0x2
	cbz	x22, LBB17_2
LBB17_1:                                ; =>This Inner Loop Header: Depth=1
	bl	_OUTLINED_FUNCTION_17
	bl	_visualClear
	sub	x22, x22, #1
	add	x20, x20, #88
	cbnz	x22, LBB17_1
LBB17_2:
	ldr	w0, [x21, #2148]
	cbz	w0, LBB17_4
; %bb.3:
	bl	_OUTLINED_FUNCTION_19
LBB17_4:
	str	wzr, [x21, #2148]
	str	wzr, [x21, #2160]
	ldp	x29, x30, [sp, #32]             ; 16-byte Folded Reload
	ldp	x20, x19, [sp, #16]             ; 16-byte Folded Reload
	ldp	x22, x21, [sp], #48             ; 16-byte Folded Reload
	ret
                                        ; -- End function
	.p2align	2                               ; -- Begin function outfitRestore
_outfitRestore:                         ; @outfitRestore
; %bb.0:
	sub	sp, sp, #80
	stp	x24, x23, [sp, #16]             ; 16-byte Folded Spill
	stp	x22, x21, [sp, #32]             ; 16-byte Folded Spill
	stp	x20, x19, [sp, #48]             ; 16-byte Folded Spill
	stp	x29, x30, [sp, #64]             ; 16-byte Folded Spill
	add	x29, sp, #64
	mov	x19, x0
	add	x23, x0, #31, lsl #12           ; =126976
	ldr	w0, [x23, #2164]
	cbz	w0, LBB18_18
; %bb.1:
	bl	_OUTLINED_FUNCTION_15
	cbz	x0, LBB18_16
; %bb.2:
	mov	x20, x0
	str	wzr, [sp, #8]
	add	x1, sp, #12
	bl	_OUTLINED_FUNCTION_61
	mov	x21, x0
	cbz	x0, LBB18_4
; %bb.3:
	ldr	w2, [sp, #12]
	add	x3, sp, #8
	bl	_OUTLINED_FUNCTION_13
	bl	_clothes
	mov	x22, x0
	b	LBB18_5
LBB18_4:
	mov	x22, #0                         ; =0x0
LBB18_5:
	cmp	x21, x20
	b.ne	LBB18_16
; %bb.6:
	ldr	w21, [sp, #12]
	ldr	w8, [x23, #2180]
	cmp	w21, w8
	b.ne	LBB18_16
; %bb.7:
	ldr	w8, [sp, #8]
	ldr	w9, [x23, #2176]
	cmp	w8, w9
	b.ne	LBB18_16
; %bb.8:
	ldr	w0, [x23, #2172]
	cbz	w0, LBB18_10
; %bb.9:
	bl	_OUTLINED_FUNCTION_15
	mov	x2, x0
	b	LBB18_11
LBB18_10:
	mov	x2, #0                          ; =0x0
LBB18_11:
	bl	_OUTLINED_FUNCTION_14
	bl	_listEqual
	cbz	w0, LBB18_16
; %bb.12:
	ldr	w0, [x23, #2168]
	cbz	w0, LBB18_14
; %bb.13:
	bl	_OUTLINED_FUNCTION_15
	mov	x3, x0
	b	LBB18_15
LBB18_14:
	mov	x3, #0                          ; =0x0
LBB18_15:
	bl	_OUTLINED_FUNCTION_17
	mov	x2, x21
	bl	_dress
LBB18_16:
	ldr	w0, [x23, #2164]
	cbz	w0, LBB18_18
; %bb.17:
	bl	_OUTLINED_FUNCTION_19
LBB18_18:
	str	wzr, [x23, #2164]
	ldr	w0, [x23, #2168]
	cbz	w0, LBB18_20
; %bb.19:
	bl	_OUTLINED_FUNCTION_19
LBB18_20:
	str	wzr, [x23, #2168]
	ldr	w0, [x23, #2172]
	cbz	w0, LBB18_22
; %bb.21:
	bl	_OUTLINED_FUNCTION_19
LBB18_22:
	mov	x8, #0                          ; =0x0
	str	wzr, [x23, #2172]
	add	x9, x19, #31, lsl #12           ; =126976
	add	x9, x9, #2184
LBB18_23:                               ; =>This Inner Loop Header: Depth=1
	cmp	x8, #88
	b.eq	LBB18_25
; %bb.24:                               ;   in Loop: Header=BB18_23 Depth=1
	str	wzr, [x9, x8]
	add	x8, x8, #4
	b	LBB18_23
LBB18_25:
	ldp	x29, x30, [sp, #64]             ; 16-byte Folded Reload
	ldp	x20, x19, [sp, #48]             ; 16-byte Folded Reload
	ldp	x22, x21, [sp, #32]             ; 16-byte Folded Reload
	ldp	x24, x23, [sp, #16]             ; 16-byte Folded Reload
	add	sp, sp, #80
	ret
                                        ; -- End function
	.p2align	2                               ; -- Begin function destroy
_destroy:                               ; @destroy
; %bb.0:
	sub	sp, sp, #64
	stp	x22, x21, [sp, #16]             ; 16-byte Folded Spill
	stp	x20, x19, [sp, #32]             ; 16-byte Folded Spill
	stp	x29, x30, [sp, #48]             ; 16-byte Folded Spill
	add	x29, sp, #48
	mov	x20, x1
	mov	x19, x0
	bl	_alive
	cbz	w0, LBB19_5
; %bb.1:
Lloh270:
	adrp	x1, l_.str.5@PAGE
Lloh271:
	add	x1, x1, l_.str.5@PAGEOFF
Lloh272:
	adrp	x2, l_.str.6@PAGE
Lloh273:
	add	x2, x2, l_.str.6@PAGEOFF
	bl	_OUTLINED_FUNCTION_28
	mov	x21, x0
	cbz	x20, LBB19_3
; %bb.2:
	bl	_OUTLINED_FUNCTION_32
	mov	x5, x0
	b	LBB19_4
LBB19_3:
	mov	x5, #0                          ; =0x0
LBB19_4:
Lloh274:
	adrp	x2, l_.str.7@PAGE
Lloh275:
	add	x2, x2, l_.str.7@PAGEOFF
	bl	_OUTLINED_FUNCTION_13
	mov	w3, #1                          ; =0x1
	mov	w4, #0                          ; =0x0
	bl	_typedMethod
	mov	x1, x0
	str	x20, [sp, #8]
	add	x3, sp, #8
	bl	_OUTLINED_FUNCTION_29
	bl	_invokeMethod
LBB19_5:
	ldp	x29, x30, [sp, #48]             ; 16-byte Folded Reload
	ldp	x20, x19, [sp, #32]             ; 16-byte Folded Reload
	ldp	x22, x21, [sp, #16]             ; 16-byte Folded Reload
	add	sp, sp, #64
	ret
	.loh AdrpAdd	Lloh272, Lloh273
	.loh AdrpAdd	Lloh270, Lloh271
	.loh AdrpAdd	Lloh274, Lloh275
                                        ; -- End function
	.p2align	2                               ; -- Begin function alive
_alive:                                 ; @alive
; %bb.0:
	sub	sp, sp, #32
	stp	x29, x30, [sp, #16]             ; 16-byte Folded Spill
	add	x29, sp, #16
	str	xzr, [sp, #8]
	cbz	x1, LBB20_3
; %bb.1:
Lloh276:
	adrp	x2, l_.str.8@PAGE
Lloh277:
	add	x2, x2, l_.str.8@PAGEOFF
	add	x3, sp, #8
	bl	_get
	cbz	w0, LBB20_4
; %bb.2:
	ldr	x8, [sp, #8]
	cmp	x8, #0
	cset	w0, ne
	b	LBB20_4
LBB20_3:
	mov	w0, #0                          ; =0x0
LBB20_4:
	ldp	x29, x30, [sp, #16]             ; 16-byte Folded Reload
	b	_OUTLINED_FUNCTION_40
	.loh AdrpAdd	Lloh276, Lloh277
                                        ; -- End function
	.p2align	2                               ; -- Begin function type
_type:                                  ; @type
; %bb.0:
	sub	sp, sp, #80
	stp	x24, x23, [sp, #16]             ; 16-byte Folded Spill
	stp	x22, x21, [sp, #32]             ; 16-byte Folded Spill
	stp	x20, x19, [sp, #48]             ; 16-byte Folded Spill
	stp	x29, x30, [sp, #64]             ; 16-byte Folded Spill
	add	x29, sp, #64
	mov	x19, x2
	mov	x20, x1
	mov	x21, x0
	str	xzr, [sp, #8]
	ldr	x8, [x0, #48]
	blr	x8
	ldr	x8, [x21, #56]
	add	x1, sp, #8
	blr	x8
	mov	x22, x0
	mov	x0, #0                          ; =0x0
	cbz	x22, LBB21_6
; %bb.1:
	ldr	x8, [sp, #8]
	cmp	x8, #512
	b.hi	LBB21_6
; %bb.2:
	mov	x23, #0                         ; =0x0
LBB21_3:                                ; =>This Inner Loop Header: Depth=1
	ldr	x8, [sp, #8]
	cmp	x23, x8
	b.hs	LBB21_5
; %bb.4:                                ;   in Loop: Header=BB21_3 Depth=1
	ldr	x8, [x21, #64]
	ldr	x0, [x22, x23, lsl #3]
	blr	x8
	ldr	x8, [x21, #72]
	mov	x1, x20
	mov	x2, x19
	blr	x8
	add	x23, x23, #1
	cbz	x0, LBB21_3
	b	LBB21_6
LBB21_5:
	mov	x0, #0                          ; =0x0
LBB21_6:
	ldp	x29, x30, [sp, #64]             ; 16-byte Folded Reload
	ldp	x20, x19, [sp, #48]             ; 16-byte Folded Reload
	ldp	x22, x21, [sp, #32]             ; 16-byte Folded Reload
	ldp	x24, x23, [sp, #16]             ; 16-byte Folded Reload
	add	sp, sp, #80
	ret
                                        ; -- End function
	.p2align	2                               ; -- Begin function typedMethod
_typedMethod:                           ; @typedMethod
; %bb.0:
	sub	sp, sp, #112
	stp	x28, x27, [sp, #16]             ; 16-byte Folded Spill
	stp	x26, x25, [sp, #32]             ; 16-byte Folded Spill
	stp	x24, x23, [sp, #48]             ; 16-byte Folded Spill
	stp	x22, x21, [sp, #64]             ; 16-byte Folded Spill
	stp	x20, x19, [sp, #80]             ; 16-byte Folded Spill
	stp	x29, x30, [sp, #96]             ; 16-byte Folded Spill
	add	x29, sp, #96
	mov	x19, x5
	mov	x20, x4
	mov	x21, x3
	mov	x22, x2
	mov	x24, x1
	mov	x23, x0
	mov	w26, #0                         ; =0x0
LBB22_1:                                ; =>This Loop Header: Depth=1
                                        ;     Child Loop BB22_4 Depth 2
	mov	x25, #0                         ; =0x0
	cbz	x24, LBB22_11
; %bb.2:                                ;   in Loop: Header=BB22_1 Depth=1
	cmp	w26, #15
	b.hi	LBB22_11
; %bb.3:                                ;   in Loop: Header=BB22_1 Depth=1
	str	xzr, [sp, #8]
LBB22_4:                                ;   Parent Loop BB22_1 Depth=1
                                        ; =>  This Inner Loop Header: Depth=2
	ldr	x8, [x23, #248]
	add	x1, sp, #8
	mov	x0, x24
	blr	x8
	cbz	x0, LBB22_10
; %bb.5:                                ;   in Loop: Header=BB22_4 Depth=2
	mov	x25, x0
	ldr	x8, [x23, #264]
	blr	x8
	cbnz	w0, LBB22_4
; %bb.6:                                ;   in Loop: Header=BB22_4 Depth=2
	ldr	x8, [x23, #288]
	mov	x0, x25
	blr	x8
	cmp	w0, w21
	b.ne	LBB22_4
; %bb.7:                                ;   in Loop: Header=BB22_4 Depth=2
	ldr	x8, [x23, #280]
	mov	x0, x25
	blr	x8
	mov	x1, x22
	bl	_same
	cbz	w0, LBB22_4
; %bb.8:                                ;   in Loop: Header=BB22_4 Depth=2
	ldr	x27, [x23, #136]
	ldr	x8, [x23, #240]
	mov	x0, x25
	mov	x1, x20
	blr	x8
	blr	x27
	cbz	x0, LBB22_4
; %bb.9:                                ;   in Loop: Header=BB22_4 Depth=2
	ldr	x8, [x23, #256]
	mov	x1, x19
	blr	x8
	cbz	w0, LBB22_4
	b	LBB22_11
LBB22_10:                               ;   in Loop: Header=BB22_1 Depth=1
	add	w26, w26, #1
	ldr	x8, [x23, #80]
	bl	_OUTLINED_FUNCTION_37
	mov	x24, x0
	b	LBB22_1
LBB22_11:
	mov	x0, x25
	ldp	x29, x30, [sp, #96]             ; 16-byte Folded Reload
	ldp	x20, x19, [sp, #80]             ; 16-byte Folded Reload
	ldp	x22, x21, [sp, #64]             ; 16-byte Folded Reload
	ldp	x24, x23, [sp, #48]             ; 16-byte Folded Reload
	ldp	x26, x25, [sp, #32]             ; 16-byte Folded Reload
	ldp	x28, x27, [sp, #16]             ; 16-byte Folded Reload
	add	sp, sp, #112
	ret
                                        ; -- End function
	.p2align	2                               ; -- Begin function invokeMethod
_invokeMethod:                          ; @invokeMethod
; %bb.0:
	sub	sp, sp, #48
	stp	x20, x19, [sp, #16]             ; 16-byte Folded Spill
	stp	x29, x30, [sp, #32]             ; 16-byte Folded Spill
	add	x29, sp, #32
	str	xzr, [sp, #8]
	cbz	x1, LBB23_3
; %bb.1:
	mov	x8, x3
	mov	x19, x0
	ldr	x9, [x0, #176]
	add	x3, sp, #8
	mov	x0, x1
	mov	x1, x2
	mov	x2, x8
	blr	x9
	ldr	x8, [sp, #8]
	cbz	x8, LBB23_4
; %bb.2:
	mov	x0, #0                          ; =0x0
	mov	w8, #1                          ; =0x1
	str	w8, [x19, #384]
	b	LBB23_4
LBB23_3:
	mov	x0, #0                          ; =0x0
LBB23_4:
	ldp	x29, x30, [sp, #32]             ; 16-byte Folded Reload
	b	_OUTLINED_FUNCTION_27
                                        ; -- End function
	.p2align	2                               ; -- Begin function same
_same:                                  ; @same
; %bb.0:
	mov	w8, #0                          ; =0x0
	cbz	x0, LBB24_5
; %bb.1:
	cbnz	x1, LBB24_3
	b	LBB24_5
LBB24_2:                                ;   in Loop: Header=BB24_3 Depth=1
	add	x0, x0, #1
	add	x1, x1, #1
LBB24_3:                                ; =>This Inner Loop Header: Depth=1
	ldrb	w8, [x0]
	ldrb	w9, [x1]
	cmp	w8, #0
	ccmp	w8, w9, #0, ne
	b.eq	LBB24_2
; %bb.4:
	cmp	w8, w9
	cset	w8, eq
LBB24_5:
	mov	x0, x8
	ret
                                        ; -- End function
	.p2align	2                               ; -- Begin function get
_get:                                   ; @get
; %bb.0:
	stp	x22, x21, [sp, #-48]!           ; 16-byte Folded Spill
	stp	x20, x19, [sp, #16]             ; 16-byte Folded Spill
	stp	x29, x30, [sp, #32]             ; 16-byte Folded Spill
	add	x29, sp, #32
	mov	x19, x3
	mov	x20, x1
	mov	x21, x0
	bl	_field
	cbz	x0, LBB25_2
; %bb.1:
	mov	x1, x0
	ldr	x8, [x21, #112]
	mov	x0, x20
	mov	x2, x19
	blr	x8
	mov	w0, #1                          ; =0x1
LBB25_2:
	ldp	x29, x30, [sp, #32]             ; 16-byte Folded Reload
	ldp	x20, x19, [sp, #16]             ; 16-byte Folded Reload
	ldp	x22, x21, [sp], #48             ; 16-byte Folded Reload
	ret
                                        ; -- End function
	.p2align	2                               ; -- Begin function field
_field:                                 ; @field
; %bb.0:
	stp	x20, x19, [sp, #-32]!           ; 16-byte Folded Spill
	stp	x29, x30, [sp, #16]             ; 16-byte Folded Spill
	add	x29, sp, #16
	cbz	x1, LBB26_3
; %bb.1:
	mov	x19, x2
	mov	x20, x0
	bl	_OUTLINED_FUNCTION_20
	cbz	x0, LBB26_3
; %bb.2:
	ldr	x2, [x20, #104]
	mov	x1, x19
	ldp	x29, x30, [sp, #16]             ; 16-byte Folded Reload
	ldp	x20, x19, [sp], #32             ; 16-byte Folded Reload
	br	x2
LBB26_3:
	mov	x0, #0                          ; =0x0
	ldp	x29, x30, [sp, #16]             ; 16-byte Folded Reload
	b	_OUTLINED_FUNCTION_44
                                        ; -- End function
	.p2align	2                               ; -- Begin function equal
_equal:                                 ; @equal
; %bb.0:
LBB27_1:                                ; =>This Inner Loop Header: Depth=1
	cbz	x2, LBB27_4
; %bb.2:                                ;   in Loop: Header=BB27_1 Depth=1
	sub	x2, x2, #1
	ldrb	w8, [x0], #1
	ldrb	w9, [x1], #1
	cmp	w8, w9
	b.eq	LBB27_1
; %bb.3:
	mov	w0, #0                          ; =0x0
	ret
LBB27_4:
	mov	w0, #1                          ; =0x1
	ret
                                        ; -- End function
	.p2align	2                               ; -- Begin function local
_local:                                 ; @local
; %bb.0:
	ldr	x1, [x0, #416]
Lloh278:
	adrp	x3, l_.str.12@PAGE
Lloh279:
	add	x3, x3, l_.str.12@PAGEOFF
	mov	x2, #0                          ; =0x0
	mov	w4, #0                          ; =0x0
	mov	x5, #0                          ; =0x0
	b	_invoke
	.loh AdrpAdd	Lloh278, Lloh279
                                        ; -- End function
	.p2align	2                               ; -- Begin function invoke
_invoke:                                ; @invoke
; %bb.0:
	sub	sp, sp, #64
	stp	x22, x21, [sp, #16]             ; 16-byte Folded Spill
	stp	x20, x19, [sp, #32]             ; 16-byte Folded Spill
	stp	x29, x30, [sp, #48]             ; 16-byte Folded Spill
	add	x29, sp, #48
	mov	x20, x5
	mov	x21, x2
	mov	x19, x0
	mov	x2, x3
	mov	x3, x4
	bl	_method
	str	xzr, [sp, #8]
	cbz	x0, LBB29_2
; %bb.1:
	ldr	x8, [x19, #176]
	add	x3, sp, #8
	mov	x1, x21
	mov	x2, x20
	blr	x8
	ldr	x8, [sp, #8]
	cbz	x8, LBB29_3
LBB29_2:
	mov	x0, #0                          ; =0x0
	mov	w8, #1                          ; =0x1
	str	w8, [x19, #384]
LBB29_3:
	ldp	x29, x30, [sp, #48]             ; 16-byte Folded Reload
	ldp	x20, x19, [sp, #32]             ; 16-byte Folded Reload
	ldp	x22, x21, [sp, #16]             ; 16-byte Folded Reload
	add	sp, sp, #64
	ret
                                        ; -- End function
	.p2align	2                               ; -- Begin function method
_method:                                ; @method
; %bb.0:
	stp	x24, x23, [sp, #-64]!           ; 16-byte Folded Spill
	stp	x22, x21, [sp, #16]             ; 16-byte Folded Spill
	stp	x20, x19, [sp, #32]             ; 16-byte Folded Spill
	stp	x29, x30, [sp, #48]             ; 16-byte Folded Spill
	add	x29, sp, #48
	mov	x19, x3
	mov	x20, x2
	mov	x22, x1
	mov	x21, x0
	mov	w23, #0                         ; =0x0
LBB30_1:                                ; =>This Inner Loop Header: Depth=1
	mov	x0, #0                          ; =0x0
	cbz	x22, LBB30_5
; %bb.2:                                ;   in Loop: Header=BB30_1 Depth=1
	cmp	w23, #15
	b.hi	LBB30_5
; %bb.3:                                ;   in Loop: Header=BB30_1 Depth=1
	ldr	x8, [x21, #88]
	mov	x0, x22
	mov	x1, x20
	mov	x2, x19
	blr	x8
	cbnz	x0, LBB30_5
; %bb.4:                                ;   in Loop: Header=BB30_1 Depth=1
	add	w23, w23, #1
	ldr	x8, [x21, #80]
	bl	_OUTLINED_FUNCTION_43
	mov	x22, x0
	b	LBB30_1
LBB30_5:
	ldp	x29, x30, [sp, #48]             ; 16-byte Folded Reload
	ldp	x20, x19, [sp, #32]             ; 16-byte Folded Reload
	ldp	x22, x21, [sp, #16]             ; 16-byte Folded Reload
	ldp	x24, x23, [sp], #64             ; 16-byte Folded Reload
	ret
                                        ; -- End function
	.p2align	2                               ; -- Begin function dress
_dress:                                 ; @dress
; %bb.0:
	sub	sp, sp, #128
	stp	x24, x23, [sp, #64]             ; 16-byte Folded Spill
	stp	x22, x21, [sp, #80]             ; 16-byte Folded Spill
	stp	x20, x19, [sp, #96]             ; 16-byte Folded Spill
	stp	x29, x30, [sp, #112]            ; 16-byte Folded Spill
	add	x29, sp, #112
	mov	x21, x3
	mov	x20, x1
	mov	x19, x0
	str	wzr, [x0, #384]
	cbz	w2, LBB31_4
; %bb.1:
Lloh280:
	adrp	x2, l_.str.13@PAGE
Lloh281:
	add	x2, x2, l_.str.13@PAGEOFF
	bl	_OUTLINED_FUNCTION_17
	bl	_OUTLINED_FUNCTION_3
	cbz	x0, LBB31_6
; %bb.2:
	mov	x23, x0
	ldr	x22, [x19, #160]
	ldr	x8, [x19, #96]
	blr	x8
	blr	x22
	cbz	x0, LBB31_6
; %bb.3:
	mov	x22, x0
Lloh282:
	adrp	x2, l_.str.14@PAGE
Lloh283:
	add	x2, x2, l_.str.14@PAGEOFF
	bl	_OUTLINED_FUNCTION_14
	bl	_OUTLINED_FUNCTION_3
	str	x22, [sp, #56]
Lloh284:
	adrp	x2, l_.str.15@PAGE
Lloh285:
	add	x2, x2, l_.str.15@PAGEOFF
	mov	w24, #1                         ; =0x1
	add	x4, sp, #56
	bl	_OUTLINED_FUNCTION_33
	bl	_OUTLINED_FUNCTION_10
	str	xzr, [sp, #48]
	strb	w24, [sp, #47]
	add	x8, sp, #48
	stp	x21, x8, [sp, #16]
	add	x8, sp, #47
	str	x8, [sp, #32]
Lloh286:
	adrp	x2, l_.str.16@PAGE
Lloh287:
	add	x2, x2, l_.str.16@PAGEOFF
	add	x4, sp, #16
	bl	_OUTLINED_FUNCTION_14
	mov	w3, #3                          ; =0x3
	bl	_call
	str	x22, [sp, #8]
Lloh288:
	adrp	x2, l_.str.17@PAGE
Lloh289:
	add	x2, x2, l_.str.17@PAGEOFF
	add	x4, sp, #8
	bl	_OUTLINED_FUNCTION_17
	mov	w3, #1                          ; =0x1
	b	LBB31_5
LBB31_4:
	strb	wzr, [sp, #56]
	add	x8, sp, #56
	stp	x21, x8, [sp, #16]
Lloh290:
	adrp	x2, l_.str.18@PAGE
Lloh291:
	add	x2, x2, l_.str.18@PAGEOFF
	add	x4, sp, #16
	bl	_OUTLINED_FUNCTION_17
	mov	w3, #2                          ; =0x2
LBB31_5:
	bl	_call
	ldr	w8, [x19, #384]
	cmp	w8, #0
	cset	w0, eq
LBB31_6:
	ldp	x29, x30, [sp, #112]            ; 16-byte Folded Reload
	ldp	x20, x19, [sp, #96]             ; 16-byte Folded Reload
	ldp	x22, x21, [sp, #80]             ; 16-byte Folded Reload
	ldp	x24, x23, [sp, #64]             ; 16-byte Folded Reload
	add	sp, sp, #128
	ret
	.loh AdrpAdd	Lloh280, Lloh281
	.loh AdrpAdd	Lloh288, Lloh289
	.loh AdrpAdd	Lloh286, Lloh287
	.loh AdrpAdd	Lloh284, Lloh285
	.loh AdrpAdd	Lloh282, Lloh283
	.loh AdrpAdd	Lloh290, Lloh291
                                        ; -- End function
	.p2align	2                               ; -- Begin function boolean
_boolean:                               ; @boolean
; %bb.0:
	stp	x20, x19, [sp, #-32]!           ; 16-byte Folded Spill
	stp	x29, x30, [sp, #16]             ; 16-byte Folded Spill
	add	x29, sp, #16
	mov	x19, x0
	bl	_OUTLINED_FUNCTION_3
	cbz	x0, LBB32_2
; %bb.1:
	bl	_OUTLINED_FUNCTION_34
	ldrb	w8, [x0]
	cmp	w8, #0
	cset	w0, ne
LBB32_2:
	ldp	x29, x30, [sp, #16]             ; 16-byte Folded Reload
	ldp	x20, x19, [sp], #32             ; 16-byte Folded Reload
	ret
                                        ; -- End function
	.p2align	2                               ; -- Begin function value
_value:                                 ; @value
; %bb.0:
	cbz	x1, LBB33_4
; %bb.1:
	sub	sp, sp, #32
	stp	x29, x30, [sp, #16]             ; 16-byte Folded Spill
	add	x29, sp, #16
	ldr	x8, [x0, #168]
	mov	x0, x1
	blr	x8
	stur	wzr, [x29, #-4]
	cbz	x0, LBB33_3
; %bb.2:
	mov	x1, x0
	sub	x0, x29, #4
	bl	_OUTLINED_FUNCTION_54
	ldur	w0, [x29, #-4]
LBB33_3:
	ldp	x29, x30, [sp, #16]             ; 16-byte Folded Reload
	b	_OUTLINED_FUNCTION_40
LBB33_4:
	mov	w0, #0                          ; =0x0
	ret
                                        ; -- End function
	.p2align	2                               ; -- Begin function gunStage
_gunStage:                              ; @gunStage
; %bb.0:
	stp	x24, x23, [sp, #-64]!           ; 16-byte Folded Spill
	stp	x22, x21, [sp, #16]             ; 16-byte Folded Spill
	stp	x20, x19, [sp, #32]             ; 16-byte Folded Spill
	stp	x29, x30, [sp, #48]             ; 16-byte Folded Spill
	add	x29, sp, #48
	mov	x19, x4
	mov	x20, x3
	mov	x8, x2
	mov	x21, x1
	mov	x22, x0
Lloh292:
	adrp	x2, l_.str.28@PAGE
Lloh293:
	add	x2, x2, l_.str.28@PAGEOFF
	mov	x1, x8
	bl	_ref
	cbz	x0, LBB34_28
; %bb.1:
	mov	x23, x0
Lloh294:
	adrp	x2, l_.str.29@PAGE
Lloh295:
	add	x2, x2, l_.str.29@PAGEOFF
	bl	_OUTLINED_FUNCTION_62
	cbz	w0, LBB34_28
; %bb.2:
Lloh296:
	adrp	x2, l_.str.36@PAGE
Lloh297:
	add	x2, x2, l_.str.36@PAGEOFF
Lloh298:
	adrp	x4, l_.str.29@PAGE
Lloh299:
	add	x4, x4, l_.str.29@PAGEOFF
	bl	_OUTLINED_FUNCTION_12
	cbz	w0, LBB34_28
; %bb.3:
Lloh300:
	adrp	x2, l_.str.30@PAGE
Lloh301:
	add	x2, x2, l_.str.30@PAGEOFF
Lloh302:
	adrp	x4, l_.str.29@PAGE
Lloh303:
	add	x4, x4, l_.str.29@PAGEOFF
	bl	_OUTLINED_FUNCTION_12
	cbz	w0, LBB34_28
; %bb.4:
Lloh304:
	adrp	x2, l_.str.37@PAGE
Lloh305:
	add	x2, x2, l_.str.37@PAGEOFF
	bl	_OUTLINED_FUNCTION_62
	cbz	w0, LBB34_6
; %bb.5:
Lloh306:
	adrp	x2, l_.str.38@PAGE
Lloh307:
	add	x2, x2, l_.str.38@PAGEOFF
Lloh308:
	adrp	x4, l_.str.37@PAGE
Lloh309:
	add	x4, x4, l_.str.37@PAGEOFF
	bl	_OUTLINED_FUNCTION_12
	cbz	w0, LBB34_28
LBB34_6:
	mov	w0, #1                          ; =0x1
	cbz	x20, LBB34_28
; %bb.7:
	cmp	x20, x21
	b.eq	LBB34_28
; %bb.8:
Lloh310:
	adrp	x3, l_.str.37@PAGE
Lloh311:
	add	x3, x3, l_.str.37@PAGEOFF
	bl	_OUTLINED_FUNCTION_0
	cbz	w0, LBB34_28
; %bb.9:
Lloh312:
	adrp	x3, l_.str.39@PAGE
Lloh313:
	add	x3, x3, l_.str.39@PAGEOFF
	bl	_OUTLINED_FUNCTION_0
	cbz	w0, LBB34_28
; %bb.10:
Lloh314:
	adrp	x3, l_.str.29@PAGE
Lloh315:
	add	x3, x3, l_.str.29@PAGEOFF
	bl	_OUTLINED_FUNCTION_0
	cbz	w0, LBB34_28
; %bb.11:
Lloh316:
	adrp	x3, l_.str.40@PAGE
Lloh317:
	add	x3, x3, l_.str.40@PAGEOFF
	bl	_OUTLINED_FUNCTION_0
	cbz	w0, LBB34_28
; %bb.12:
Lloh318:
	adrp	x3, l_.str.33@PAGE
Lloh319:
	add	x3, x3, l_.str.33@PAGEOFF
	bl	_OUTLINED_FUNCTION_0
	cbz	w0, LBB34_28
; %bb.13:
Lloh320:
	adrp	x3, l_.str.41@PAGE
Lloh321:
	add	x3, x3, l_.str.41@PAGEOFF
	bl	_OUTLINED_FUNCTION_0
	cbz	w0, LBB34_28
; %bb.14:
Lloh322:
	adrp	x3, l_.str.42@PAGE
Lloh323:
	add	x3, x3, l_.str.42@PAGEOFF
	bl	_OUTLINED_FUNCTION_0
	cbz	w0, LBB34_28
; %bb.15:
Lloh324:
	adrp	x3, l_.str.43@PAGE
Lloh325:
	add	x3, x3, l_.str.43@PAGEOFF
	bl	_OUTLINED_FUNCTION_0
	cbz	w0, LBB34_28
; %bb.16:
Lloh326:
	adrp	x3, l_.str.44@PAGE
Lloh327:
	add	x3, x3, l_.str.44@PAGEOFF
	bl	_OUTLINED_FUNCTION_0
	cbz	w0, LBB34_28
; %bb.17:
Lloh328:
	adrp	x3, l_.str.45@PAGE
Lloh329:
	add	x3, x3, l_.str.45@PAGEOFF
	bl	_OUTLINED_FUNCTION_0
	cbz	w0, LBB34_28
; %bb.18:
Lloh330:
	adrp	x3, l_.str.46@PAGE
Lloh331:
	add	x3, x3, l_.str.46@PAGEOFF
	bl	_OUTLINED_FUNCTION_0
	cbz	w0, LBB34_28
; %bb.19:
Lloh332:
	adrp	x3, l_.str.47@PAGE
Lloh333:
	add	x3, x3, l_.str.47@PAGEOFF
	bl	_OUTLINED_FUNCTION_0
	cbz	w0, LBB34_28
; %bb.20:
Lloh334:
	adrp	x3, l_.str.48@PAGE
Lloh335:
	add	x3, x3, l_.str.48@PAGEOFF
	bl	_OUTLINED_FUNCTION_0
	cbz	w0, LBB34_28
; %bb.21:
Lloh336:
	adrp	x3, l_.str.49@PAGE
Lloh337:
	add	x3, x3, l_.str.49@PAGEOFF
	bl	_OUTLINED_FUNCTION_0
	cbz	w0, LBB34_28
; %bb.22:
Lloh338:
	adrp	x3, l_.str.50@PAGE
Lloh339:
	add	x3, x3, l_.str.50@PAGEOFF
	bl	_OUTLINED_FUNCTION_0
	cbz	w0, LBB34_28
; %bb.23:
Lloh340:
	adrp	x3, l_.str.51@PAGE
Lloh341:
	add	x3, x3, l_.str.51@PAGEOFF
	bl	_OUTLINED_FUNCTION_0
	cbz	w0, LBB34_28
; %bb.24:
Lloh342:
	adrp	x3, l_.str.52@PAGE
Lloh343:
	add	x3, x3, l_.str.52@PAGEOFF
	bl	_OUTLINED_FUNCTION_0
	cbz	w0, LBB34_28
; %bb.25:
Lloh344:
	adrp	x3, l_.str.53@PAGE
Lloh345:
	add	x3, x3, l_.str.53@PAGEOFF
	bl	_OUTLINED_FUNCTION_0
	cbz	w0, LBB34_28
; %bb.26:
Lloh346:
	adrp	x3, l_.str.54@PAGE
Lloh347:
	add	x3, x3, l_.str.54@PAGEOFF
	bl	_OUTLINED_FUNCTION_0
	cbz	w0, LBB34_28
; %bb.27:
Lloh348:
	adrp	x3, l_.str.55@PAGE
Lloh349:
	add	x3, x3, l_.str.55@PAGEOFF
	mov	x0, x22
	mov	x1, x20
	mov	x2, x21
	mov	x4, x19
	ldp	x29, x30, [sp, #48]             ; 16-byte Folded Reload
	ldp	x20, x19, [sp, #32]             ; 16-byte Folded Reload
	ldp	x22, x21, [sp, #16]             ; 16-byte Folded Reload
	ldp	x24, x23, [sp], #64             ; 16-byte Folded Reload
	b	_patch
LBB34_28:
	ldp	x29, x30, [sp, #48]             ; 16-byte Folded Reload
	ldp	x20, x19, [sp, #32]             ; 16-byte Folded Reload
	ldp	x22, x21, [sp, #16]             ; 16-byte Folded Reload
	ldp	x24, x23, [sp], #64             ; 16-byte Folded Reload
	ret
	.loh AdrpAdd	Lloh292, Lloh293
	.loh AdrpAdd	Lloh294, Lloh295
	.loh AdrpAdd	Lloh298, Lloh299
	.loh AdrpAdd	Lloh296, Lloh297
	.loh AdrpAdd	Lloh302, Lloh303
	.loh AdrpAdd	Lloh300, Lloh301
	.loh AdrpAdd	Lloh304, Lloh305
	.loh AdrpAdd	Lloh308, Lloh309
	.loh AdrpAdd	Lloh306, Lloh307
	.loh AdrpAdd	Lloh310, Lloh311
	.loh AdrpAdd	Lloh312, Lloh313
	.loh AdrpAdd	Lloh314, Lloh315
	.loh AdrpAdd	Lloh316, Lloh317
	.loh AdrpAdd	Lloh318, Lloh319
	.loh AdrpAdd	Lloh320, Lloh321
	.loh AdrpAdd	Lloh322, Lloh323
	.loh AdrpAdd	Lloh324, Lloh325
	.loh AdrpAdd	Lloh326, Lloh327
	.loh AdrpAdd	Lloh328, Lloh329
	.loh AdrpAdd	Lloh330, Lloh331
	.loh AdrpAdd	Lloh332, Lloh333
	.loh AdrpAdd	Lloh334, Lloh335
	.loh AdrpAdd	Lloh336, Lloh337
	.loh AdrpAdd	Lloh338, Lloh339
	.loh AdrpAdd	Lloh340, Lloh341
	.loh AdrpAdd	Lloh342, Lloh343
	.loh AdrpAdd	Lloh344, Lloh345
	.loh AdrpAdd	Lloh346, Lloh347
	.loh AdrpAdd	Lloh348, Lloh349
                                        ; -- End function
	.p2align	2                               ; -- Begin function renderers
_renderers:                             ; @renderers
; %bb.0:
	sub	sp, sp, #96
	stp	x24, x23, [sp, #32]             ; 16-byte Folded Spill
	stp	x22, x21, [sp, #48]             ; 16-byte Folded Spill
	stp	x20, x19, [sp, #64]             ; 16-byte Folded Spill
	stp	x29, x30, [sp, #80]             ; 16-byte Folded Spill
	add	x29, sp, #80
	bl	_OUTLINED_FUNCTION_48
Lloh350:
	adrp	x1, l_.str.5@PAGE
Lloh351:
	add	x1, x1, l_.str.5@PAGEOFF
Lloh352:
	adrp	x2, l_.str.56@PAGE
Lloh353:
	add	x2, x2, l_.str.56@PAGEOFF
	bl	_type
	mov	x22, x0
Lloh354:
	adrp	x1, l_.str.57@PAGE
Lloh355:
	add	x1, x1, l_.str.57@PAGEOFF
Lloh356:
	adrp	x2, l_.str.58@PAGE
Lloh357:
	add	x2, x2, l_.str.58@PAGEOFF
	mov	x0, x20
	bl	_type
	mov	x21, x0
	mov	x0, #0                          ; =0x0
	cbz	x22, LBB35_6
; %bb.1:
	cbz	x21, LBB35_6
; %bb.2:
	ldp	x8, x23, [x20, #224]
	bl	_OUTLINED_FUNCTION_43
	blr	x23
	mov	w8, #1                          ; =0x1
	strb	w8, [sp, #31]
	add	x8, sp, #31
	stp	x0, x8, [sp, #8]
	cbz	x19, LBB35_4
; %bb.3:
	ldr	x8, [x20, #96]
	mov	x0, x19
	blr	x8
	mov	x1, x0
	b	LBB35_5
LBB35_4:
	mov	x1, #0                          ; =0x0
LBB35_5:
Lloh358:
	adrp	x2, l_.str.59@PAGE
Lloh359:
	add	x2, x2, l_.str.59@PAGEOFF
	mov	x0, x20
	mov	w3, #2                          ; =0x2
	mov	w4, #0                          ; =0x0
	mov	x5, x21
	bl	_typedMethod
	mov	x1, x0
	add	x3, sp, #8
	mov	x0, x20
	mov	x2, x19
	bl	_invokeMethod
LBB35_6:
	ldp	x29, x30, [sp, #80]             ; 16-byte Folded Reload
	ldp	x20, x19, [sp, #64]             ; 16-byte Folded Reload
	ldp	x22, x21, [sp, #48]             ; 16-byte Folded Reload
	ldp	x24, x23, [sp, #32]             ; 16-byte Folded Reload
	add	sp, sp, #96
	ret
	.loh AdrpAdd	Lloh356, Lloh357
	.loh AdrpAdd	Lloh354, Lloh355
	.loh AdrpAdd	Lloh352, Lloh353
	.loh AdrpAdd	Lloh350, Lloh351
	.loh AdrpAdd	Lloh358, Lloh359
                                        ; -- End function
	.p2align	2                               ; -- Begin function instance
_instance:                              ; @instance
; %bb.0:
	sub	sp, sp, #192
	stp	x24, x23, [sp, #128]            ; 16-byte Folded Spill
	stp	x22, x21, [sp, #144]            ; 16-byte Folded Spill
	stp	x20, x19, [sp, #160]            ; 16-byte Folded Spill
	stp	x29, x30, [sp, #176]            ; 16-byte Folded Spill
	add	x29, sp, #176
	stur	w1, [x29, #-52]
	cbz	w1, LBB36_21
; %bb.1:
	mov	x21, x4
	mov	x22, x3
	mov	x20, x2
	mov	x19, x0
	mov	x1, x2
	bl	_alive
	cbz	w0, LBB36_21
; %bb.2:
Lloh360:
	adrp	x1, l_.str.60@PAGE
Lloh361:
	add	x1, x1, l_.str.60@PAGEOFF
Lloh362:
	adrp	x2, l_.str.61@PAGE
Lloh363:
	add	x2, x2, l_.str.61@PAGEOFF
	bl	_OUTLINED_FUNCTION_28
	mov	x23, x0
	cbz	x20, LBB36_4
; %bb.3:
	bl	_OUTLINED_FUNCTION_32
	mov	x5, x0
	b	LBB36_5
LBB36_4:
	mov	x5, #0                          ; =0x0
LBB36_5:
Lloh364:
	adrp	x2, l_.str.62@PAGE
Lloh365:
	add	x2, x2, l_.str.62@PAGEOFF
	bl	_OUTLINED_FUNCTION_33
	mov	w3, #6                          ; =0x6
	mov	w4, #1                          ; =0x1
	bl	_typedMethod
	mov	x1, x0
	stur	wzr, [x29, #-56]
	stur	xzr, [x29, #-64]
Lloh366:
	adrp	x8, l___const.instance.rotation@PAGE
Lloh367:
	add	x8, x8, l___const.instance.rotation@PAGEOFF
Lloh368:
	ldr	q0, [x8]
	stur	q0, [x29, #-80]
	sturb	wzr, [x29, #-81]
	mov	w8, #5                          ; =0x5
	str	w8, [sp, #88]
	sub	x8, x29, #52
	stp	x8, x20, [sp, #40]
	sub	x8, x29, #81
	sub	x9, x29, #64
	stp	x8, x9, [sp, #56]
	sub	x8, x29, #80
	add	x9, sp, #88
	stp	x8, x9, [sp, #72]
	add	x3, sp, #40
	bl	_OUTLINED_FUNCTION_29
	bl	_invokeMethod
	mov	x20, x0
	bl	_OUTLINED_FUNCTION_17
	bl	_alive
	cbz	w0, LBB36_21
; %bb.6:
Lloh369:
	adrp	x2, l_.str.34@PAGE
Lloh370:
	add	x2, x2, l_.str.34@PAGEOFF
	bl	_OUTLINED_FUNCTION_17
	bl	_OUTLINED_FUNCTION_3
	mov	x23, x0
	cbz	w22, LBB36_8
; %bb.7:
	mov	w8, #1065353216                 ; =0x3f800000
	stur	w8, [x29, #-76]
	stur	wzr, [x29, #-68]
LBB36_8:
	sub	x8, x29, #80
	str	x8, [sp, #32]
Lloh371:
	adrp	x2, l_.str.63@PAGE
Lloh372:
	add	x2, x2, l_.str.63@PAGEOFF
	add	x4, sp, #32
	bl	_OUTLINED_FUNCTION_33
	bl	_OUTLINED_FUNCTION_10
	cbz	w21, LBB36_12
; %bb.9:
Lloh373:
	adrp	x2, l_.str.64@PAGE
Lloh374:
	add	x2, x2, l_.str.64@PAGEOFF
	bl	_OUTLINED_FUNCTION_33
	bl	_OUTLINED_FUNCTION_3
	cbz	x0, LBB36_12
; %bb.10:
	bl	_OUTLINED_FUNCTION_34
	cbz	x0, LBB36_12
; %bb.11:
	mov	x1, x0
	add	x21, sp, #16
	add	x0, sp, #16
	mov	w2, #12                         ; =0xc
	bl	_copy
	ldr	s0, [sp, #16]
	fneg	s1, s0
	fcmp	s0, #0.0
	fcsel	s0, s1, s0, gt
	str	s0, [sp, #16]
	str	x21, [sp, #8]
Lloh375:
	adrp	x2, l_.str.65@PAGE
Lloh376:
	add	x2, x2, l_.str.65@PAGEOFF
	add	x4, sp, #8
	bl	_OUTLINED_FUNCTION_33
	bl	_OUTLINED_FUNCTION_10
LBB36_12:
	bl	_OUTLINED_FUNCTION_17
	bl	_alive
	cbz	w0, LBB36_20
; %bb.13:
Lloh377:
	adrp	x2, l_.str@PAGE
Lloh378:
	add	x2, x2, l_.str@PAGEOFF
	bl	_OUTLINED_FUNCTION_17
	bl	_show
	bl	_OUTLINED_FUNCTION_17
	bl	_renderers
	cbz	x0, LBB36_20
; %bb.14:
	mov	x22, x0
	bl	_OUTLINED_FUNCTION_45
	cmp	x0, #128
	b.hi	LBB36_20
; %bb.15:
	mov	x21, x0
	mov	w24, #0                         ; =0x0
	add	x22, x22, #32
Lloh379:
	adrp	x23, l_.str.4@PAGE
Lloh380:
	add	x23, x23, l_.str.4@PAGEOFF
	cbz	x21, LBB36_19
LBB36_16:                               ; =>This Inner Loop Header: Depth=1
	str	xzr, [sp, #16]
	add	x0, sp, #16
	mov	x1, x22
	bl	_OUTLINED_FUNCTION_36
	ldr	x1, [sp, #16]
	bl	_OUTLINED_FUNCTION_42
	cbz	w0, LBB36_18
; %bb.17:                               ;   in Loop: Header=BB36_16 Depth=1
	ldr	x1, [sp, #16]
	mov	x0, x19
	mov	x2, x23
	bl	_show
	mov	w24, #1                         ; =0x1
LBB36_18:                               ;   in Loop: Header=BB36_16 Depth=1
	add	x22, x22, #8
	sub	x21, x21, #1
	cbnz	x21, LBB36_16
LBB36_19:
	cbnz	w24, LBB36_22
LBB36_20:
	bl	_OUTLINED_FUNCTION_17
	bl	_destroy
LBB36_21:
	mov	x20, #0                         ; =0x0
LBB36_22:
	mov	x0, x20
	ldp	x29, x30, [sp, #176]            ; 16-byte Folded Reload
	ldp	x20, x19, [sp, #160]            ; 16-byte Folded Reload
	ldp	x22, x21, [sp, #144]            ; 16-byte Folded Reload
	ldp	x24, x23, [sp, #128]            ; 16-byte Folded Reload
	add	sp, sp, #192
	ret
	.loh AdrpAdd	Lloh362, Lloh363
	.loh AdrpAdd	Lloh360, Lloh361
	.loh AdrpAddLdr	Lloh366, Lloh367, Lloh368
	.loh AdrpAdd	Lloh364, Lloh365
	.loh AdrpAdd	Lloh369, Lloh370
	.loh AdrpAdd	Lloh371, Lloh372
	.loh AdrpAdd	Lloh373, Lloh374
	.loh AdrpAdd	Lloh375, Lloh376
	.loh AdrpAdd	Lloh377, Lloh378
	.loh AdrpAdd	Lloh379, Lloh380
                                        ; -- End function
	.p2align	2                               ; -- Begin function patchResource
_patchResource:                         ; @patchResource
; %bb.0:
	sub	sp, sp, #96
	stp	x26, x25, [sp, #16]             ; 16-byte Folded Spill
	stp	x24, x23, [sp, #32]             ; 16-byte Folded Spill
	stp	x22, x21, [sp, #48]             ; 16-byte Folded Spill
	stp	x20, x19, [sp, #64]             ; 16-byte Folded Spill
	stp	x29, x30, [sp, #80]             ; 16-byte Folded Spill
	add	x29, sp, #80
	mov	x23, x5
	mov	x24, x4
	mov	x21, x3
	mov	x22, x2
	bl	_OUTLINED_FUNCTION_48
	bl	_OUTLINED_FUNCTION_20
	cbz	x0, LBB37_2
; %bb.1:
	ldr	x8, [x20, #104]
	mov	x1, x22
	blr	x8
	mov	x22, x0
	b	LBB37_3
LBB37_2:
	mov	x22, #0                         ; =0x0
LBB37_3:
	bl	_OUTLINED_FUNCTION_47
	mov	w25, #0                         ; =0x0
	cbz	x22, LBB37_22
; %bb.4:
	mov	x24, x0
	cbz	x0, LBB37_22
; %bb.5:
	ldp	x8, x25, [x20, #128]
	bl	_OUTLINED_FUNCTION_43
	blr	x25
	mov	x26, x0
	ldp	x8, x25, [x20, #128]
	bl	_OUTLINED_FUNCTION_37
	blr	x25
	mov	w25, #0                         ; =0x0
	str	wzr, [sp, #12]
	cbz	x26, LBB37_22
; %bb.6:
	cmp	x26, x0
	b.ne	LBB37_22
; %bb.7:
	ldr	x8, [x20, #144]
	mov	x0, x26
	blr	x8
	cbz	w0, LBB37_21
; %bb.8:
	ldr	x8, [x20, #152]
	add	x1, sp, #12
	mov	x0, x26
	blr	x8
	cmp	w0, #4
	b.ne	LBB37_21
; %bb.9:
	stp	wzr, wzr, [sp, #4]
	ldr	x8, [x20, #112]
	add	x2, sp, #8
	bl	_OUTLINED_FUNCTION_8
	ldr	x8, [x20, #112]
	add	x2, sp, #4
	bl	_OUTLINED_FUNCTION_22
	ldp	w9, w8, [sp, #4]
	cmp	w8, w9
	b.ne	LBB37_11
; %bb.10:
	mov	w25, #1                         ; =0x1
	b	LBB37_22
LBB37_11:
	mov	x8, #0                          ; =0x0
	ldr	w9, [x20, #388]
	add	x10, x20, #450
LBB37_12:                               ; =>This Inner Loop Header: Depth=1
	cmp	x9, x8
	b.eq	LBB37_15
; %bb.13:                               ;   in Loop: Header=BB37_12 Depth=1
	ldrb	w11, [x10]
	cbz	w11, LBB37_16
; %bb.14:                               ;   in Loop: Header=BB37_12 Depth=1
	add	x8, x8, #1
	add	x10, x10, #56
	b	LBB37_12
LBB37_15:
	mov	x8, x9
LBB37_16:
	cmp	w8, #2048
	b.eq	LBB37_21
; %bb.17:
	cmp	w8, w9
	b.ne	LBB37_19
; %bb.18:
	add	w9, w9, #1
	str	w9, [x20, #388]
LBB37_19:
	mov	w9, #56                         ; =0x38
	umaddl	x25, w8, w9, x20
	ldr	x8, [x20, #184]
	mov	x0, x19
	bl	_OUTLINED_FUNCTION_18
	str	w0, [x25, #440]
	cbz	w0, LBB37_21
; %bb.20:
	add	x26, x25, #432
	str	x22, [x26]
	str	w23, [x26, #12]
	mov	w8, #4                          ; =0x4
	strh	w8, [x26, #16]
	ldr	x8, [x20, #112]
	add	x2, x26, #20
	bl	_OUTLINED_FUNCTION_8
	ldr	x8, [x20, #112]
	add	x2, x26, #36
	bl	_OUTLINED_FUNCTION_22
	mov	w25, #1                         ; =0x1
	strb	w25, [x26, #18]
	ldr	x8, [x20, #120]
	add	x2, x26, #36
	bl	_OUTLINED_FUNCTION_8
	b	LBB37_22
LBB37_21:
	mov	w25, #0                         ; =0x0
LBB37_22:
	mov	x0, x25
	ldp	x29, x30, [sp, #80]             ; 16-byte Folded Reload
	ldp	x20, x19, [sp, #64]             ; 16-byte Folded Reload
	ldp	x22, x21, [sp, #48]             ; 16-byte Folded Reload
	ldp	x24, x23, [sp, #32]             ; 16-byte Folded Reload
	ldp	x26, x25, [sp, #16]             ; 16-byte Folded Reload
	add	sp, sp, #96
	ret
                                        ; -- End function
	.p2align	2                               ; -- Begin function patch
_patch:                                 ; @patch
; %bb.0:
	sub	sp, sp, #144
	stp	x28, x27, [sp, #48]             ; 16-byte Folded Spill
	stp	x26, x25, [sp, #64]             ; 16-byte Folded Spill
	stp	x24, x23, [sp, #80]             ; 16-byte Folded Spill
	stp	x22, x21, [sp, #96]             ; 16-byte Folded Spill
	stp	x20, x19, [sp, #112]            ; 16-byte Folded Spill
	stp	x29, x30, [sp, #128]            ; 16-byte Folded Spill
	add	x29, sp, #128
	mov	x23, x4
	mov	x24, x3
	mov	x21, x2
	bl	_OUTLINED_FUNCTION_48
	bl	_OUTLINED_FUNCTION_20
	cbz	x0, LBB38_2
; %bb.1:
	ldr	x8, [x20, #104]
	mov	x1, x24
	blr	x8
	mov	x22, x0
	b	LBB38_3
LBB38_2:
	mov	x22, #0                         ; =0x0
LBB38_3:
	bl	_OUTLINED_FUNCTION_47
	mov	w26, #0                         ; =0x0
	cbz	x22, LBB38_22
; %bb.4:
	mov	x24, x0
	cbz	x0, LBB38_22
; %bb.5:
	ldp	x8, x25, [x20, #128]
	bl	_OUTLINED_FUNCTION_43
	blr	x25
	mov	x25, x0
	ldp	x8, x26, [x20, #128]
	bl	_OUTLINED_FUNCTION_37
	blr	x26
	mov	w26, #0                         ; =0x0
	cbz	x25, LBB38_22
; %bb.6:
	cmp	x25, x0
	b.ne	LBB38_22
; %bb.7:
	ldr	x8, [x20, #144]
	mov	x0, x25
	blr	x8
	cbz	w0, LBB38_21
; %bb.8:
	str	wzr, [sp, #44]
	ldr	x8, [x20, #152]
	add	x1, sp, #44
	mov	x0, x25
	blr	x8
	mov	w26, #0                         ; =0x0
	sub	w8, w0, #17
	cmn	w8, #16
	b.lo	LBB38_22
; %bb.9:
	mov	x25, x0
	ldr	x8, [x20, #112]
	add	x2, sp, #28
	bl	_OUTLINED_FUNCTION_8
	ldr	x8, [x20, #112]
	add	x2, sp, #12
	bl	_OUTLINED_FUNCTION_22
	mov	w2, w25
	add	x0, sp, #28
	add	x1, sp, #12
	bl	_equal
	cbz	w0, LBB38_11
; %bb.10:
	mov	w26, #1                         ; =0x1
	b	LBB38_22
LBB38_11:
	mov	x8, #0                          ; =0x0
	ldr	w9, [x20, #388]
	add	x10, x20, #450
LBB38_12:                               ; =>This Inner Loop Header: Depth=1
	cmp	x9, x8
	b.eq	LBB38_15
; %bb.13:                               ;   in Loop: Header=BB38_12 Depth=1
	ldrb	w11, [x10]
	cbz	w11, LBB38_16
; %bb.14:                               ;   in Loop: Header=BB38_12 Depth=1
	add	x8, x8, #1
	add	x10, x10, #56
	b	LBB38_12
LBB38_15:
	mov	x8, x9
LBB38_16:
	cmp	w8, #2048
	b.eq	LBB38_21
; %bb.17:
	cmp	w8, w9
	b.ne	LBB38_19
; %bb.18:
	add	w9, w9, #1
	str	w9, [x20, #388]
LBB38_19:
	mov	w9, #56                         ; =0x38
	umaddl	x26, w8, w9, x20
	strb	wzr, [x26, #450]
	ldr	x8, [x20, #184]
	mov	x0, x19
	bl	_OUTLINED_FUNCTION_18
	str	w0, [x26, #440]
	cbz	w0, LBB38_21
; %bb.20:
	add	x27, x26, #432
	str	x22, [x27]
	str	w23, [x27, #12]
	strb	wzr, [x27, #17]
	strb	w25, [x27, #16]
	ldr	x8, [x20, #112]
	add	x2, x27, #20
	bl	_OUTLINED_FUNCTION_8
	ldr	x8, [x20, #112]
	add	x2, x27, #36
	bl	_OUTLINED_FUNCTION_22
	mov	w26, #1                         ; =0x1
	strb	w26, [x27, #18]
	ldr	x8, [x20, #120]
	add	x2, x27, #36
	bl	_OUTLINED_FUNCTION_8
	b	LBB38_22
LBB38_21:
	mov	w26, #0                         ; =0x0
LBB38_22:
	mov	x0, x26
	ldp	x29, x30, [sp, #128]            ; 16-byte Folded Reload
	ldp	x20, x19, [sp, #112]            ; 16-byte Folded Reload
	ldp	x22, x21, [sp, #96]             ; 16-byte Folded Reload
	ldp	x24, x23, [sp, #80]             ; 16-byte Folded Reload
	ldp	x26, x25, [sp, #64]             ; 16-byte Folded Reload
	ldp	x28, x27, [sp, #48]             ; 16-byte Folded Reload
	add	sp, sp, #144
	ret
                                        ; -- End function
	.p2align	2                               ; -- Begin function singleton
_singleton:                             ; @singleton
; %bb.0:
	stp	x20, x19, [sp, #-32]!           ; 16-byte Folded Spill
	stp	x29, x30, [sp, #16]             ; 16-byte Folded Spill
	add	x29, sp, #16
	mov	x19, x0
	bl	_type
	cbz	x0, LBB39_2
; %bb.1:
	mov	x1, x0
Lloh381:
	adrp	x3, l_.str.75@PAGE
Lloh382:
	add	x3, x3, l_.str.75@PAGEOFF
	bl	_OUTLINED_FUNCTION_29
	mov	w4, #0                          ; =0x0
	mov	x5, #0                          ; =0x0
	ldp	x29, x30, [sp, #16]             ; 16-byte Folded Reload
	ldp	x20, x19, [sp], #32             ; 16-byte Folded Reload
	b	_invoke
LBB39_2:
	ldp	x29, x30, [sp, #16]             ; 16-byte Folded Reload
	b	_OUTLINED_FUNCTION_44
	.loh AdrpAdd	Lloh381, Lloh382
                                        ; -- End function
	.p2align	2                               ; -- Begin function byte
_byte:                                  ; @byte
; %bb.0:
	sub	sp, sp, #32
	stp	x29, x30, [sp, #16]             ; 16-byte Folded Spill
	add	x29, sp, #16
	sturb	wzr, [x29, #-1]
	sub	x3, x29, #1
	bl	_get
	ldurb	w0, [x29, #-1]
	ldp	x29, x30, [sp, #16]             ; 16-byte Folded Reload
	b	_OUTLINED_FUNCTION_40
                                        ; -- End function
	.p2align	2                               ; -- Begin function model
_model:                                 ; @model
; %bb.0:
	sub	sp, sp, #48
	stp	x20, x19, [sp, #16]             ; 16-byte Folded Spill
	stp	x29, x30, [sp, #32]             ; 16-byte Folded Spill
	add	x29, sp, #32
	mov	x2, x1
	mov	x19, x0
Lloh383:
	adrp	x1, l_.str.68@PAGE
Lloh384:
	add	x1, x1, l_.str.68@PAGEOFF
	bl	_type
	cbz	x0, LBB41_2
; %bb.1:
	ldp	x8, x20, [x19, #224]
	blr	x8
	blr	x20
	str	x0, [sp, #8]
Lloh385:
	adrp	x1, l_.str.60@PAGE
Lloh386:
	add	x1, x1, l_.str.60@PAGEOFF
Lloh387:
	adrp	x2, l_.str.89@PAGE
Lloh388:
	add	x2, x2, l_.str.89@PAGEOFF
	bl	_OUTLINED_FUNCTION_41
	mov	x1, x0
Lloh389:
	adrp	x2, l_.str.90@PAGE
Lloh390:
	add	x2, x2, l_.str.90@PAGEOFF
	add	x4, sp, #8
	mov	x0, x19
	bl	_OUTLINED_FUNCTION_10
LBB41_2:
	ldp	x29, x30, [sp, #32]             ; 16-byte Folded Reload
	b	_OUTLINED_FUNCTION_27
	.loh AdrpAdd	Lloh383, Lloh384
	.loh AdrpAdd	Lloh389, Lloh390
	.loh AdrpAdd	Lloh387, Lloh388
	.loh AdrpAdd	Lloh385, Lloh386
                                        ; -- End function
	.p2align	2                               ; -- Begin function assetsReady
_assetsReady:                           ; @assetsReady
; %bb.0:
	sub	sp, sp, #160
	stp	x28, x27, [sp, #64]             ; 16-byte Folded Spill
	stp	x26, x25, [sp, #80]             ; 16-byte Folded Spill
	stp	x24, x23, [sp, #96]             ; 16-byte Folded Spill
	stp	x22, x21, [sp, #112]            ; 16-byte Folded Spill
	stp	x20, x19, [sp, #128]            ; 16-byte Folded Spill
	stp	x29, x30, [sp, #144]            ; 16-byte Folded Spill
	add	x29, sp, #144
	mov	x21, x1
	mov	x19, x0
Lloh391:
	adrp	x2, l_.str.80@PAGE
Lloh392:
	add	x2, x2, l_.str.80@PAGEOFF
	bl	_number
	str	w0, [sp, #60]
	cbz	w0, LBB42_35
; %bb.1:
	mov	x22, x0
Lloh393:
	adrp	x1, l_.str.93@PAGE
Lloh394:
	add	x1, x1, l_.str.93@PAGEOFF
	bl	_OUTLINED_FUNCTION_56
	cbz	x0, LBB42_35
; %bb.2:
	mov	x20, x0
	mov	x25, #0                         ; =0x0
	add	x8, x19, #31, lsl #12           ; =126976
	add	x9, x8, #1384
	mov	w8, #49880                      ; =0xc2d8
	movk	w8, #1, lsl #16
	add	x10, x19, #31, lsl #12          ; =126976
	add	x28, x10, #1380
	ldr	w27, [x19, x8]
LBB42_3:                                ; =>This Inner Loop Header: Depth=1
	cmp	x27, x25
	b.eq	LBB42_7
; %bb.4:                                ;   in Loop: Header=BB42_3 Depth=1
	ldur	w10, [x9, #-4]
	cmp	w10, w22
	b.eq	LBB42_6
; %bb.5:                                ;   in Loop: Header=BB42_3 Depth=1
	add	x25, x25, #1
	add	x9, x9, #12
	b	LBB42_3
LBB42_6:
	cmp	w27, w25
	b.ne	LBB42_16
LBB42_7:
	cmp	w27, #64
	b.lo	LBB42_11
; %bb.8:
	and	w27, w22, #0x3f
	add	w8, w27, w27, lsl #1
	lsl	w8, w8, #2
	add	x22, x28, x8
	ldr	w0, [x22, #4]
	cbz	w0, LBB42_10
; %bb.9:
	bl	_OUTLINED_FUNCTION_19
LBB42_10:
	str	wzr, [x22, #4]
	b	LBB42_12
LBB42_11:
	add	w9, w27, #1
	str	w9, [x19, x8]
LBB42_12:
	bl	_OUTLINED_FUNCTION_32
	mov	x1, x0
Lloh395:
	adrp	x2, l_.str.94@PAGE
Lloh396:
	add	x2, x2, l_.str.94@PAGEOFF
	bl	_OUTLINED_FUNCTION_57
	cbz	x0, LBB42_35
; %bb.13:
	bl	_OUTLINED_FUNCTION_16
	mov	w2, #0                          ; =0x0
	bl	_parameterList
	cbz	x0, LBB42_35
; %bb.14:
	mov	x22, x0
	add	x8, sp, #60
	str	x8, [sp, #8]
Lloh397:
	adrp	x1, l_.str.95@PAGE
Lloh398:
	add	x1, x1, l_.str.95@PAGEOFF
	bl	_OUTLINED_FUNCTION_56
	mov	x1, x0
Lloh399:
	adrp	x2, l_.str.96@PAGE
Lloh400:
	add	x2, x2, l_.str.96@PAGEOFF
	add	x4, sp, #8
	mov	x0, x19
	bl	_OUTLINED_FUNCTION_10
	mov	x23, x0
	cbz	x0, LBB42_18
; %bb.15:
Lloh401:
	adrp	x2, l_.str.22@PAGE
Lloh402:
	add	x2, x2, l_.str.22@PAGEOFF
	bl	_OUTLINED_FUNCTION_33
	bl	_OUTLINED_FUNCTION_3
	bl	_OUTLINED_FUNCTION_4
	mov	x24, x0
	cmp	w0, #256
	b.ls	LBB42_19
	b	LBB42_25
LBB42_16:
	ldr	w0, [x9]
	cbz	w0, LBB42_23
LBB42_17:
	bl	_OUTLINED_FUNCTION_15
	mov	x21, x0
	b	LBB42_24
LBB42_18:
	mov	w24, #0                         ; =0x0
LBB42_19:
	mov	w8, #0                          ; =0x0
	add	x26, sp, #56
Lloh403:
	adrp	x25, l_.str.23@PAGE
Lloh404:
	add	x25, x25, l_.str.23@PAGEOFF
LBB42_20:                               ; =>This Inner Loop Header: Depth=1
	str	w8, [sp, #56]
	cmp	w8, w24
	b.hs	LBB42_22
; %bb.21:                               ;   in Loop: Header=BB42_20 Depth=1
	str	x26, [sp, #48]
	add	x4, sp, #48
	bl	_OUTLINED_FUNCTION_33
	mov	x2, x25
	bl	_OUTLINED_FUNCTION_10
	bl	_OUTLINED_FUNCTION_4
	bl	_OUTLINED_FUNCTION_1
	ldr	w8, [sp, #56]
	add	w8, w8, #1
	b	LBB42_20
LBB42_22:
Lloh405:
	adrp	x2, l_.str.29@PAGE
Lloh406:
	add	x2, x2, l_.str.29@PAGEOFF
	bl	_OUTLINED_FUNCTION_5
	bl	_OUTLINED_FUNCTION_1
Lloh407:
	adrp	x2, l_.str.39@PAGE
Lloh408:
	add	x2, x2, l_.str.39@PAGEOFF
	bl	_OUTLINED_FUNCTION_5
	bl	_OUTLINED_FUNCTION_1
Lloh409:
	adrp	x2, l_.str.33@PAGE
Lloh410:
	add	x2, x2, l_.str.33@PAGEOFF
	bl	_OUTLINED_FUNCTION_5
	bl	_OUTLINED_FUNCTION_1
Lloh411:
	adrp	x2, l_.str.41@PAGE
Lloh412:
	add	x2, x2, l_.str.41@PAGEOFF
	bl	_OUTLINED_FUNCTION_5
	bl	_OUTLINED_FUNCTION_1
Lloh413:
	adrp	x2, l_.str.42@PAGE
Lloh414:
	add	x2, x2, l_.str.42@PAGEOFF
	bl	_OUTLINED_FUNCTION_5
	bl	_OUTLINED_FUNCTION_1
Lloh415:
	adrp	x2, l_.str.43@PAGE
Lloh416:
	add	x2, x2, l_.str.43@PAGEOFF
	bl	_OUTLINED_FUNCTION_5
	bl	_OUTLINED_FUNCTION_1
Lloh417:
	adrp	x2, l_.str.46@PAGE
Lloh418:
	add	x2, x2, l_.str.46@PAGEOFF
	bl	_OUTLINED_FUNCTION_5
	bl	_OUTLINED_FUNCTION_1
Lloh419:
	adrp	x2, l_.str.44@PAGE
Lloh420:
	add	x2, x2, l_.str.44@PAGEOFF
	bl	_OUTLINED_FUNCTION_5
	bl	_OUTLINED_FUNCTION_1
Lloh421:
	adrp	x2, l_.str.45@PAGE
Lloh422:
	add	x2, x2, l_.str.45@PAGEOFF
	bl	_OUTLINED_FUNCTION_5
	bl	_OUTLINED_FUNCTION_1
Lloh423:
	adrp	x2, l_.str.97@PAGE
Lloh424:
	add	x2, x2, l_.str.97@PAGEOFF
	bl	_OUTLINED_FUNCTION_2
	bl	_OUTLINED_FUNCTION_4
	bl	_OUTLINED_FUNCTION_1
Lloh425:
	adrp	x2, l_.str.98@PAGE
Lloh426:
	add	x2, x2, l_.str.98@PAGEOFF
	bl	_OUTLINED_FUNCTION_2
	bl	_OUTLINED_FUNCTION_4
	bl	_OUTLINED_FUNCTION_1
Lloh427:
	adrp	x2, l_.str.99@PAGE
Lloh428:
	add	x2, x2, l_.str.99@PAGEOFF
	bl	_OUTLINED_FUNCTION_2
	bl	_OUTLINED_FUNCTION_4
	bl	_OUTLINED_FUNCTION_1
Lloh429:
	adrp	x2, l_.str.100@PAGE
Lloh430:
	add	x2, x2, l_.str.100@PAGEOFF
	bl	_OUTLINED_FUNCTION_2
	bl	_OUTLINED_FUNCTION_4
	bl	_OUTLINED_FUNCTION_1
	ldr	w8, [sp, #60]
	mov	w25, w27
	mov	w9, #12                         ; =0xc
	umaddl	x21, w27, w9, x28
	str	w8, [x21]
	ldr	x8, [x19, #184]
	mov	x0, x22
	bl	_OUTLINED_FUNCTION_18
	stp	w0, wzr, [x21, #4]
	cbnz	w0, LBB42_17
LBB42_23:
	mov	x21, #0                         ; =0x0
LBB42_24:
Lloh431:
	adrp	x2, l_.str.22@PAGE
Lloh432:
	add	x2, x2, l_.str.22@PAGEOFF
	bl	_OUTLINED_FUNCTION_2
	bl	_OUTLINED_FUNCTION_4
	cmp	w0, #320
	b.ls	LBB42_26
LBB42_25:
	mov	w0, #0                          ; =0x0
	b	LBB42_35
LBB42_26:
	mov	x22, x0
	str	x28, [sp]                       ; 8-byte Folded Spill
	mov	w8, #0                          ; =0x0
	mov	w27, #0                         ; =0x0
	add	x28, sp, #56
Lloh433:
	adrp	x23, l_.str.23@PAGE
Lloh434:
	add	x23, x23, l_.str.23@PAGEOFF
	add	x26, sp, #44
Lloh435:
	adrp	x24, l_.str.101@PAGE
Lloh436:
	add	x24, x24, l_.str.101@PAGEOFF
LBB42_27:                               ; =>This Inner Loop Header: Depth=1
	str	w8, [sp, #56]
	cmp	w8, w22
	b.hs	LBB42_30
; %bb.28:                               ;   in Loop: Header=BB42_27 Depth=1
	str	x28, [sp, #8]
	add	x4, sp, #8
	bl	_OUTLINED_FUNCTION_13
	mov	x2, x23
	bl	_OUTLINED_FUNCTION_10
	bl	_OUTLINED_FUNCTION_4
	str	w0, [sp, #44]
	str	x26, [sp, #48]
	add	x4, sp, #48
	bl	_OUTLINED_FUNCTION_17
	mov	x2, x24
	bl	_OUTLINED_FUNCTION_10
	cbz	x0, LBB42_35
; %bb.29:                               ;   in Loop: Header=BB42_27 Depth=1
	bl	_OUTLINED_FUNCTION_34
	ldrb	w8, [x0]
	cmp	w8, #0
	csinc	w27, w27, wzr, eq
	ldr	w8, [sp, #56]
	add	w8, w8, #1
	b	LBB42_27
LBB42_30:
	cbz	w27, LBB42_34
; %bb.31:
	mov	w8, #12                         ; =0xc
	ldr	x9, [sp]                        ; 8-byte Folded Reload
	madd	x22, x25, x8, x9
	ldr	w8, [x22, #8]
	cbnz	w8, LBB42_34
; %bb.32:
	strb	wzr, [sp, #48]
	mov	w23, #1                         ; =0x1
	strb	w23, [sp, #56]
	ldr	x1, [x19, #416]
Lloh437:
	adrp	x3, l_.str.102@PAGE
Lloh438:
	add	x3, x3, l_.str.102@PAGEOFF
	mov	x0, x19
	bl	_OUTLINED_FUNCTION_7
	cmp	x0, #0
	cset	w8, ne
	strb	w8, [sp, #44]
	add	x8, sp, #48
	stp	x21, x8, [sp, #8]
	add	x8, sp, #44
	add	x9, sp, #56
	stp	x8, x9, [sp, #24]
	str	wzr, [x19, #384]
Lloh439:
	adrp	x2, l_.str.94@PAGE
Lloh440:
	add	x2, x2, l_.str.94@PAGEOFF
	add	x4, sp, #8
	bl	_OUTLINED_FUNCTION_17
	mov	w3, #4                          ; =0x4
	bl	_call
	ldr	w8, [x19, #384]
	cbnz	w8, LBB42_34
; %bb.33:
	str	w23, [x22, #8]
LBB42_34:
	eor	w0, w27, #0x1
LBB42_35:
	ldp	x29, x30, [sp, #144]            ; 16-byte Folded Reload
	ldp	x20, x19, [sp, #128]            ; 16-byte Folded Reload
	ldp	x22, x21, [sp, #112]            ; 16-byte Folded Reload
	ldp	x24, x23, [sp, #96]             ; 16-byte Folded Reload
	ldp	x26, x25, [sp, #80]             ; 16-byte Folded Reload
	ldp	x28, x27, [sp, #64]             ; 16-byte Folded Reload
	add	sp, sp, #160
	ret
	.loh AdrpAdd	Lloh391, Lloh392
	.loh AdrpAdd	Lloh393, Lloh394
	.loh AdrpAdd	Lloh395, Lloh396
	.loh AdrpAdd	Lloh399, Lloh400
	.loh AdrpAdd	Lloh397, Lloh398
	.loh AdrpAdd	Lloh401, Lloh402
	.loh AdrpAdd	Lloh403, Lloh404
	.loh AdrpAdd	Lloh429, Lloh430
	.loh AdrpAdd	Lloh427, Lloh428
	.loh AdrpAdd	Lloh425, Lloh426
	.loh AdrpAdd	Lloh423, Lloh424
	.loh AdrpAdd	Lloh421, Lloh422
	.loh AdrpAdd	Lloh419, Lloh420
	.loh AdrpAdd	Lloh417, Lloh418
	.loh AdrpAdd	Lloh415, Lloh416
	.loh AdrpAdd	Lloh413, Lloh414
	.loh AdrpAdd	Lloh411, Lloh412
	.loh AdrpAdd	Lloh409, Lloh410
	.loh AdrpAdd	Lloh407, Lloh408
	.loh AdrpAdd	Lloh405, Lloh406
	.loh AdrpAdd	Lloh431, Lloh432
	.loh AdrpAdd	Lloh435, Lloh436
	.loh AdrpAdd	Lloh433, Lloh434
	.loh AdrpAdd	Lloh439, Lloh440
	.loh AdrpAdd	Lloh437, Lloh438
                                        ; -- End function
	.p2align	2                               ; -- Begin function liveWeapon
_liveWeapon:                            ; @liveWeapon
; %bb.0:
	stp	x22, x21, [sp, #-48]!           ; 16-byte Folded Spill
	stp	x20, x19, [sp, #16]             ; 16-byte Folded Spill
	stp	x29, x30, [sp, #32]             ; 16-byte Folded Spill
	add	x29, sp, #32
	mov	x21, x1
	bl	_OUTLINED_FUNCTION_50
	mov	x1, x0
Lloh441:
	adrp	x2, l_.str.104@PAGE
Lloh442:
	add	x2, x2, l_.str.104@PAGEOFF
	mov	x0, x19
	bl	_OUTLINED_FUNCTION_3
	mov	x20, x0
Lloh443:
	adrp	x2, l_.str.25@PAGE
Lloh444:
	add	x2, x2, l_.str.25@PAGEOFF
	bl	_OUTLINED_FUNCTION_17
	bl	_ref
	cbz	x0, LBB43_4
; %bb.1:
	mov	x22, x0
Lloh445:
	adrp	x2, l_.str.26@PAGE
Lloh446:
	add	x2, x2, l_.str.26@PAGEOFF
	bl	_OUTLINED_FUNCTION_14
	bl	_OUTLINED_FUNCTION_3
	bl	_OUTLINED_FUNCTION_4
	cmp	w0, w21
	b.ne	LBB43_3
; %bb.2:
Lloh447:
	adrp	x2, l_.str.105@PAGE
Lloh448:
	add	x2, x2, l_.str.105@PAGEOFF
	bl	_OUTLINED_FUNCTION_17
	bl	_number
	mov	x21, x0
Lloh449:
	adrp	x2, l_.str.92@PAGE
Lloh450:
	add	x2, x2, l_.str.92@PAGEOFF
	bl	_OUTLINED_FUNCTION_11
	cmp	w21, w0
	ccmp	w21, #0, #4, ne
	csel	x0, x20, xzr, eq
	b	LBB43_4
LBB43_3:
	mov	x0, #0                          ; =0x0
LBB43_4:
	ldp	x29, x30, [sp, #32]             ; 16-byte Folded Reload
	b	_OUTLINED_FUNCTION_26
	.loh AdrpAdd	Lloh443, Lloh444
	.loh AdrpAdd	Lloh441, Lloh442
	.loh AdrpAdd	Lloh445, Lloh446
	.loh AdrpAdd	Lloh449, Lloh450
	.loh AdrpAdd	Lloh447, Lloh448
                                        ; -- End function
	.p2align	2                               ; -- Begin function parameterList
_parameterList:                         ; @parameterList
; %bb.0:
	stp	x20, x19, [sp, #-32]!           ; 16-byte Folded Spill
	stp	x29, x30, [sp, #16]             ; 16-byte Folded Spill
	add	x29, sp, #16
	mov	x19, x0
	ldr	x8, [x0, #240]
	mov	x0, x1
	mov	x1, x2
	blr	x8
	cbz	x0, LBB44_4
; %bb.1:
	ldr	x8, [x19, #136]
	blr	x8
	cbz	x0, LBB44_4
; %bb.2:
	ldr	x8, [x19, #160]
	blr	x8
	mov	x20, x0
	cbz	x0, LBB44_5
; %bb.3:
Lloh451:
	adrp	x2, l_.str.14@PAGE
Lloh452:
	add	x2, x2, l_.str.14@PAGEOFF
	bl	_OUTLINED_FUNCTION_17
	bl	_OUTLINED_FUNCTION_3
	b	LBB44_5
LBB44_4:
	mov	x20, #0                         ; =0x0
LBB44_5:
	mov	x0, x20
	ldp	x29, x30, [sp, #16]             ; 16-byte Folded Reload
	b	_OUTLINED_FUNCTION_44
	.loh AdrpAdd	Lloh451, Lloh452
                                        ; -- End function
	.p2align	2                               ; -- Begin function addResource
_addResource:                           ; @addResource
; %bb.0:
	sub	sp, sp, #32
	stp	x29, x30, [sp, #16]             ; 16-byte Folded Spill
	add	x29, sp, #16
	stur	w2, [x29, #-4]
	cbz	w2, LBB45_2
; %bb.1:
	sub	x8, x29, #4
	str	x8, [sp]
Lloh453:
	adrp	x2, l_.str.103@PAGE
Lloh454:
	add	x2, x2, l_.str.103@PAGEOFF
	mov	x4, sp
	bl	_OUTLINED_FUNCTION_10
LBB45_2:
	ldp	x29, x30, [sp, #16]             ; 16-byte Folded Reload
	add	sp, sp, #32
	ret
	.loh AdrpAdd	Lloh453, Lloh454
                                        ; -- End function
	.p2align	2                               ; -- Begin function bone
_bone:                                  ; @bone
; %bb.0:
	stp	x22, x21, [sp, #-48]!           ; 16-byte Folded Spill
	stp	x20, x19, [sp, #16]             ; 16-byte Folded Spill
	stp	x29, x30, [sp, #32]             ; 16-byte Folded Spill
	add	x29, sp, #32
	mov	x21, x2
	bl	_OUTLINED_FUNCTION_48
Lloh455:
	adrp	x8, l_.str.110@PAGE
Lloh456:
	add	x8, x8, l_.str.110@PAGEOFF
Lloh457:
	adrp	x9, l_.str.111@PAGE
Lloh458:
	add	x9, x9, l_.str.111@PAGEOFF
	cmp	w2, #0
	csel	x2, x9, x8, eq
	bl	_OUTLINED_FUNCTION_3
	mov	x22, x0
	mov	x0, x20
	mov	x1, x22
	bl	_alive
	cbz	w0, LBB46_2
; %bb.1:
	mov	x0, x22
	ldp	x29, x30, [sp, #32]             ; 16-byte Folded Reload
	b	_OUTLINED_FUNCTION_26
LBB46_2:
Lloh459:
	adrp	x8, l_.str.112@PAGE
Lloh460:
	add	x8, x8, l_.str.112@PAGEOFF
Lloh461:
	adrp	x9, l_.str.113@PAGE
Lloh462:
	add	x9, x9, l_.str.113@PAGEOFF
	cmp	w21, #0
	csel	x2, x9, x8, eq
	mov	x0, x20
	mov	x1, x19
	mov	w3, #0                          ; =0x0
	mov	x4, #0                          ; =0x0
	ldp	x29, x30, [sp, #32]             ; 16-byte Folded Reload
	ldp	x20, x19, [sp, #16]             ; 16-byte Folded Reload
	ldp	x22, x21, [sp], #48             ; 16-byte Folded Reload
	b	_call
	.loh AdrpAdd	Lloh457, Lloh458
	.loh AdrpAdd	Lloh455, Lloh456
	.loh AdrpAdd	Lloh461, Lloh462
	.loh AdrpAdd	Lloh459, Lloh460
                                        ; -- End function
	.p2align	2                               ; -- Begin function defaults
_defaults:                              ; @defaults
; %bb.0:
	sub	sp, sp, #48
	stp	x20, x19, [sp, #16]             ; 16-byte Folded Spill
	stp	x29, x30, [sp, #32]             ; 16-byte Folded Spill
	add	x29, sp, #32
	mov	x19, x0
	str	w1, [sp, #12]
	add	x8, sp, #12
	str	x8, [sp]
Lloh463:
	adrp	x1, l_.str.68@PAGE
Lloh464:
	add	x1, x1, l_.str.68@PAGEOFF
Lloh465:
	adrp	x2, l_.str.114@PAGE
Lloh466:
	add	x2, x2, l_.str.114@PAGEOFF
	bl	_singleton
	mov	x1, x0
Lloh467:
	adrp	x2, l_.str.115@PAGE
Lloh468:
	add	x2, x2, l_.str.115@PAGEOFF
	mov	x4, sp
	mov	x0, x19
	bl	_OUTLINED_FUNCTION_10
	mov	x1, x0
Lloh469:
	adrp	x2, l_.str.116@PAGE
Lloh470:
	add	x2, x2, l_.str.116@PAGEOFF
	mov	x0, x19
	bl	_OUTLINED_FUNCTION_3
	ldp	x29, x30, [sp, #32]             ; 16-byte Folded Reload
	b	_OUTLINED_FUNCTION_27
	.loh AdrpAdd	Lloh469, Lloh470
	.loh AdrpAdd	Lloh467, Lloh468
	.loh AdrpAdd	Lloh465, Lloh466
	.loh AdrpAdd	Lloh463, Lloh464
                                        ; -- End function
	.p2align	2                               ; -- Begin function cloth
_cloth:                                 ; @cloth
; %bb.0:
	sub	sp, sp, #32
	stp	x29, x30, [sp, #16]             ; 16-byte Folded Spill
	bl	_OUTLINED_FUNCTION_65
	ldr	x1, [x0, #400]
Lloh471:
	adrp	x2, l_.str.117@PAGE
Lloh472:
	add	x2, x2, l_.str.117@PAGEOFF
	mov	x4, sp
	bl	_OUTLINED_FUNCTION_10
	ldp	x29, x30, [sp, #16]             ; 16-byte Folded Reload
	b	_OUTLINED_FUNCTION_53
	.loh AdrpAdd	Lloh471, Lloh472
                                        ; -- End function
	.p2align	2                               ; -- Begin function recipeReady
_recipeReady:                           ; @recipeReady
; %bb.0:
	sub	sp, sp, #224
	stp	x24, x23, [sp, #160]            ; 16-byte Folded Spill
	stp	x22, x21, [sp, #176]            ; 16-byte Folded Spill
	stp	x20, x19, [sp, #192]            ; 16-byte Folded Spill
	stp	x29, x30, [sp, #208]            ; 16-byte Folded Spill
	add	x29, sp, #208
	mov	x20, x3
	mov	x21, x2
	mov	x22, x1
	mov	x19, x0
	stur	w4, [x29, #-52]
Lloh473:
	adrp	x8, l_.str.118@PAGE
Lloh474:
	add	x8, x8, l_.str.118@PAGEOFF
Lloh475:
	adrp	x9, l_.str.119@PAGE
Lloh476:
	add	x9, x9, l_.str.119@PAGEOFF
	cmp	w3, #0
	csel	x2, x9, x8, eq
Lloh477:
	adrp	x8, l_.str.120@PAGE
Lloh478:
	add	x8, x8, l_.str.120@PAGEOFF
Lloh479:
	adrp	x9, l_.str.121@PAGE
Lloh480:
	add	x9, x9, l_.str.121@PAGEOFF
	csel	x23, x9, x8, eq
	mov	x1, x21
	bl	_boolean
	sturb	w0, [x29, #-53]
	sub	x8, x29, #52
	sub	x9, x29, #53
	stp	x8, x9, [x29, #-72]
	sub	x4, x29, #72
	bl	_OUTLINED_FUNCTION_14
	mov	x2, x23
	mov	w3, #2                          ; =0x2
	bl	_call
	bl	_OUTLINED_FUNCTION_4
	stur	w0, [x29, #-76]
	cbz	w0, LBB49_3
; %bb.1:
	add	x22, x19, #28, lsl #12          ; =114688
	mov	w8, #1                          ; =0x1
	sturb	w8, [x29, #-77]
	cbz	w20, LBB49_4
; %bb.2:
	mov	x0, #0                          ; =0x0
	b	LBB49_5
LBB49_3:
	mov	w0, #-1                         ; =0xffffffff
	b	LBB49_26
LBB49_4:
Lloh481:
	adrp	x2, l_.str.122@PAGE
Lloh482:
	add	x2, x2, l_.str.122@PAGEOFF
	bl	_OUTLINED_FUNCTION_13
	bl	_ref
LBB49_5:
	sub	x8, x29, #76
	sub	x9, x29, #77
	stp	x8, x9, [sp, #96]
	stp	x9, x0, [sp, #112]
	ldr	w0, [x22, #732]
	cbz	w0, LBB49_9
; %bb.6:
	bl	_OUTLINED_FUNCTION_15
	cmp	x0, x21
	b.eq	LBB49_10
; %bb.7:
	ldr	w0, [x22, #732]
	cbz	w0, LBB49_9
; %bb.8:
	bl	_OUTLINED_FUNCTION_19
LBB49_9:
	str	wzr, [x22, #732]
	bl	_OUTLINED_FUNCTION_9
	mov	w10, #0                         ; =0x0
	str	w0, [x22, #732]
	str	wzr, [x22, #736]
	b	LBB49_11
LBB49_10:
	ldr	w10, [x22, #736]
LBB49_11:
	mov	w8, #49892                      ; =0xc2e4
	movk	w8, #1, lsl #16
	add	x21, x19, x8
	ldur	w9, [x29, #-76]
	mov	w23, w10
	mov	x10, x23
	cbz	x10, LBB49_17
LBB49_12:                               ; =>This Inner Loop Header: Depth=1
	ldr	w11, [x19, x8]
	cmp	w11, w9
	b.eq	LBB49_14
; %bb.13:                               ;   in Loop: Header=BB49_12 Depth=1
	sub	x10, x10, #1
	add	x8, x8, #4
	cbz	x10, LBB49_17
	b	LBB49_12
LBB49_14:
	cbz	w10, LBB49_17
LBB49_15:
	ldr	x1, [x19, #424]
Lloh483:
	adrp	x3, l_.str.124@PAGE
Lloh484:
	add	x3, x3, l_.str.124@PAGEOFF
	add	x5, sp, #96
	bl	_OUTLINED_FUNCTION_29
	mov	w4, #4                          ; =0x4
	bl	_invoke
	cbz	x0, LBB49_26
; %bb.16:
	bl	_OUTLINED_FUNCTION_34
	ldrb	w8, [x0]
	cmp	w8, #0
	cset	w0, ne
	b	LBB49_26
LBB49_17:
	ldr	x1, [x19, #424]
Lloh485:
	adrp	x2, l_.str.123@PAGE
Lloh486:
	add	x2, x2, l_.str.123@PAGEOFF
	bl	_OUTLINED_FUNCTION_57
	cbz	x0, LBB49_26
; %bb.18:
	bl	_OUTLINED_FUNCTION_16
	mov	w2, #1                          ; =0x1
	bl	_parameterList
	str	x0, [sp, #88]
	strb	wzr, [sp, #87]
	sub	x8, x29, #76
	add	x9, sp, #88
	stp	x8, x9, [sp, #48]
	add	x8, sp, #87
	sub	x9, x29, #77
	stp	x8, x9, [sp, #64]
	str	wzr, [x19, #384]
	ldr	x1, [x19, #424]
Lloh487:
	adrp	x3, l_.str.123@PAGE
Lloh488:
	add	x3, x3, l_.str.123@PAGEOFF
	add	x5, sp, #48
	bl	_OUTLINED_FUNCTION_29
	mov	w4, #4                          ; =0x4
	bl	_invoke
	ldr	w8, [x19, #384]
	cbnz	w8, LBB49_25
; %bb.19:
	ldr	x8, [sp, #88]
	cbz	x8, LBB49_25
; %bb.20:
Lloh489:
	adrp	x1, l_.str.93@PAGE
Lloh490:
	add	x1, x1, l_.str.93@PAGEOFF
	bl	_OUTLINED_FUNCTION_56
	cbz	x0, LBB49_25
; %bb.21:
	mov	x1, x0
	cmp	w20, #0
	cset	w8, eq
	strb	w8, [sp, #47]
	ldr	x8, [sp, #88]
	add	x9, sp, #87
	stp	x8, x9, [sp, #8]
	add	x8, sp, #47
	sub	x9, x29, #77
	stp	x8, x9, [sp, #24]
Lloh491:
	adrp	x2, l_.str.94@PAGE
Lloh492:
	add	x2, x2, l_.str.94@PAGEOFF
	add	x4, sp, #8
	mov	x0, x19
	mov	w3, #4                          ; =0x4
	bl	_call
	ldr	w8, [x19, #384]
	cmp	w23, #31
	b.hi	LBB49_24
; %bb.22:
	cbnz	w8, LBB49_24
; %bb.23:
	ldur	w8, [x29, #-76]
	ldr	w9, [x22, #736]
	add	w10, w9, #1
	str	w10, [x22, #736]
	str	w8, [x21, x9, lsl #2]
	b	LBB49_15
LBB49_24:
	cbz	w8, LBB49_15
LBB49_25:
	mov	w0, #0                          ; =0x0
LBB49_26:
	ldp	x29, x30, [sp, #208]            ; 16-byte Folded Reload
	ldp	x20, x19, [sp, #192]            ; 16-byte Folded Reload
	ldp	x22, x21, [sp, #176]            ; 16-byte Folded Reload
	ldp	x24, x23, [sp, #160]            ; 16-byte Folded Reload
	add	sp, sp, #224
	ret
	.loh AdrpAdd	Lloh479, Lloh480
	.loh AdrpAdd	Lloh477, Lloh478
	.loh AdrpAdd	Lloh475, Lloh476
	.loh AdrpAdd	Lloh473, Lloh474
	.loh AdrpAdd	Lloh481, Lloh482
	.loh AdrpAdd	Lloh483, Lloh484
	.loh AdrpAdd	Lloh485, Lloh486
	.loh AdrpAdd	Lloh487, Lloh488
	.loh AdrpAdd	Lloh489, Lloh490
	.loh AdrpAdd	Lloh491, Lloh492
                                        ; -- End function
	.p2align	2                               ; -- Begin function OUTLINED_FUNCTION_0
_OUTLINED_FUNCTION_0:                   ; @OUTLINED_FUNCTION_0 Thunk
; %bb.0:
	mov	x0, x22
	mov	x1, x20
	mov	x2, x21
	mov	x4, x19
	b	_patch
                                        ; -- End function
	.p2align	2                               ; -- Begin function OUTLINED_FUNCTION_1
_OUTLINED_FUNCTION_1:                   ; @OUTLINED_FUNCTION_1 Thunk
; %bb.0:
	mov	x2, x0
	mov	x0, x19
	mov	x1, x22
	b	_addResource
                                        ; -- End function
	.p2align	2                               ; -- Begin function OUTLINED_FUNCTION_2
_OUTLINED_FUNCTION_2:                   ; @OUTLINED_FUNCTION_2 Thunk
; %bb.0:
	mov	x0, x19
	mov	x1, x21
	mov	w3, #0                          ; =0x0
	mov	x4, #0                          ; =0x0
	b	_call
                                        ; -- End function
	.p2align	2                               ; -- Begin function OUTLINED_FUNCTION_3
_OUTLINED_FUNCTION_3:                   ; @OUTLINED_FUNCTION_3 Thunk
; %bb.0:
	mov	w3, #0                          ; =0x0
	mov	x4, #0                          ; =0x0
	b	_call
                                        ; -- End function
	.p2align	2                               ; -- Begin function OUTLINED_FUNCTION_4
_OUTLINED_FUNCTION_4:                   ; @OUTLINED_FUNCTION_4 Thunk
; %bb.0:
	mov	x1, x0
	mov	x0, x19
	b	_value
                                        ; -- End function
	.p2align	2                               ; -- Begin function OUTLINED_FUNCTION_5
_OUTLINED_FUNCTION_5:                   ; @OUTLINED_FUNCTION_5 Thunk
; %bb.0:
	mov	x0, x19
	mov	x1, x21
	b	_number
                                        ; -- End function
	.p2align	2                               ; -- Begin function OUTLINED_FUNCTION_6
_OUTLINED_FUNCTION_6:                   ; @OUTLINED_FUNCTION_6 Function
; %bb.0:
	mov	x0, x19
	mov	x1, x20
	mov	w3, #0                          ; =0x0
	mov	x4, #0                          ; =0x0
	ret
                                        ; -- End function
	.p2align	2                               ; -- Begin function OUTLINED_FUNCTION_7
_OUTLINED_FUNCTION_7:                   ; @OUTLINED_FUNCTION_7 Thunk
; %bb.0:
	mov	x2, #0                          ; =0x0
	mov	w4, #0                          ; =0x0
	mov	x5, #0                          ; =0x0
	b	_invoke
                                        ; -- End function
	.p2align	2                               ; -- Begin function OUTLINED_FUNCTION_8
_OUTLINED_FUNCTION_8:                   ; @OUTLINED_FUNCTION_8 Thunk
; %bb.0:
	mov	x0, x19
	mov	x1, x22
	br	x8
                                        ; -- End function
	.p2align	2                               ; -- Begin function OUTLINED_FUNCTION_9
_OUTLINED_FUNCTION_9:                   ; @OUTLINED_FUNCTION_9 Thunk
; %bb.0:
	ldr	x8, [x19, #184]
	mov	x0, x21
	mov	w1, #0                          ; =0x0
	br	x8
                                        ; -- End function
	.p2align	2                               ; -- Begin function OUTLINED_FUNCTION_10
_OUTLINED_FUNCTION_10:                  ; @OUTLINED_FUNCTION_10 Thunk
; %bb.0:
	mov	w3, #1                          ; =0x1
	b	_call
                                        ; -- End function
	.p2align	2                               ; -- Begin function OUTLINED_FUNCTION_11
_OUTLINED_FUNCTION_11:                  ; @OUTLINED_FUNCTION_11 Thunk
; %bb.0:
	mov	x0, x19
	mov	x1, x22
	b	_number
                                        ; -- End function
	.p2align	2                               ; -- Begin function OUTLINED_FUNCTION_12
_OUTLINED_FUNCTION_12:                  ; @OUTLINED_FUNCTION_12 Thunk
; %bb.0:
	mov	x0, x22
	mov	x1, x23
	mov	x3, x21
	mov	x5, x19
	b	_patchResource
                                        ; -- End function
	.p2align	2                               ; -- Begin function OUTLINED_FUNCTION_13
_OUTLINED_FUNCTION_13:                  ; @OUTLINED_FUNCTION_13 Function
; %bb.0:
	mov	x0, x19
	mov	x1, x21
	ret
                                        ; -- End function
	.p2align	2                               ; -- Begin function OUTLINED_FUNCTION_14
_OUTLINED_FUNCTION_14:                  ; @OUTLINED_FUNCTION_14 Function
; %bb.0:
	mov	x0, x19
	mov	x1, x22
	ret
                                        ; -- End function
	.p2align	2                               ; -- Begin function OUTLINED_FUNCTION_15
_OUTLINED_FUNCTION_15:                  ; @OUTLINED_FUNCTION_15 Thunk
; %bb.0:
	ldr	x8, [x19, #192]
	br	x8
                                        ; -- End function
	.p2align	2                               ; -- Begin function OUTLINED_FUNCTION_16
_OUTLINED_FUNCTION_16:                  ; @OUTLINED_FUNCTION_16 Function
; %bb.0:
	mov	x1, x0
	mov	x0, x19
	ret
                                        ; -- End function
	.p2align	2                               ; -- Begin function OUTLINED_FUNCTION_17
_OUTLINED_FUNCTION_17:                  ; @OUTLINED_FUNCTION_17 Function
; %bb.0:
	mov	x0, x19
	mov	x1, x20
	ret
                                        ; -- End function
	.p2align	2                               ; -- Begin function OUTLINED_FUNCTION_18
_OUTLINED_FUNCTION_18:                  ; @OUTLINED_FUNCTION_18 Thunk
; %bb.0:
	mov	w1, #0                          ; =0x0
	br	x8
                                        ; -- End function
	.p2align	2                               ; -- Begin function OUTLINED_FUNCTION_19
_OUTLINED_FUNCTION_19:                  ; @OUTLINED_FUNCTION_19 Thunk
; %bb.0:
	ldr	x8, [x19, #200]
	br	x8
                                        ; -- End function
	.p2align	2                               ; -- Begin function OUTLINED_FUNCTION_20
_OUTLINED_FUNCTION_20:                  ; @OUTLINED_FUNCTION_20 Thunk
; %bb.0:
	ldr	x8, [x0, #96]
	mov	x0, x1
	br	x8
                                        ; -- End function
	.p2align	2                               ; -- Begin function OUTLINED_FUNCTION_21
_OUTLINED_FUNCTION_21:                  ; @OUTLINED_FUNCTION_21 Function
; %bb.0:
	mov	x0, x19
	mov	x1, x24
	ret
                                        ; -- End function
	.p2align	2                               ; -- Begin function OUTLINED_FUNCTION_22
_OUTLINED_FUNCTION_22:                  ; @OUTLINED_FUNCTION_22 Thunk
; %bb.0:
	mov	x0, x21
	mov	x1, x24
	br	x8
                                        ; -- End function
	.p2align	2                               ; -- Begin function OUTLINED_FUNCTION_23
_OUTLINED_FUNCTION_23:                  ; @OUTLINED_FUNCTION_23 Function
; %bb.0:
	mov	x0, x19
	mov	x1, x27
	ret
                                        ; -- End function
	.p2align	2                               ; -- Begin function OUTLINED_FUNCTION_24
_OUTLINED_FUNCTION_24:                  ; @OUTLINED_FUNCTION_24 Tail Call
; %bb.0:
	ldp	x20, x19, [sp, #96]
	ldp	x22, x21, [sp, #80]
	ldp	x24, x23, [sp, #64]
	ldp	x26, x25, [sp, #48]
	ldp	x28, x27, [sp, #32]
	add	sp, sp, #128
	ret
                                        ; -- End function
	.p2align	2                               ; -- Begin function OUTLINED_FUNCTION_25
_OUTLINED_FUNCTION_25:                  ; @OUTLINED_FUNCTION_25 Thunk
; %bb.0:
	mov	x1, x0
	mov	x0, x21
	b	_value
                                        ; -- End function
	.p2align	2                               ; -- Begin function OUTLINED_FUNCTION_26
_OUTLINED_FUNCTION_26:                  ; @OUTLINED_FUNCTION_26 Tail Call
; %bb.0:
	ldp	x20, x19, [sp, #16]
	ldp	x22, x21, [sp], #48
	ret
                                        ; -- End function
	.p2align	2                               ; -- Begin function OUTLINED_FUNCTION_27
_OUTLINED_FUNCTION_27:                  ; @OUTLINED_FUNCTION_27 Tail Call
; %bb.0:
	ldp	x20, x19, [sp, #16]
	add	sp, sp, #48
	ret
                                        ; -- End function
	.p2align	2                               ; -- Begin function OUTLINED_FUNCTION_28
_OUTLINED_FUNCTION_28:                  ; @OUTLINED_FUNCTION_28 Thunk
; %bb.0:
	mov	x0, x19
	b	_type
                                        ; -- End function
	.p2align	2                               ; -- Begin function OUTLINED_FUNCTION_29
_OUTLINED_FUNCTION_29:                  ; @OUTLINED_FUNCTION_29 Function
; %bb.0:
	mov	x0, x19
	mov	x2, #0                          ; =0x0
	ret
                                        ; -- End function
	.p2align	2                               ; -- Begin function OUTLINED_FUNCTION_30
_OUTLINED_FUNCTION_30:                  ; @OUTLINED_FUNCTION_30 Thunk
; %bb.0:
	mov	x0, x19
	mov	x2, x21
	b	_number
                                        ; -- End function
	.p2align	2                               ; -- Begin function OUTLINED_FUNCTION_31
_OUTLINED_FUNCTION_31:                  ; @OUTLINED_FUNCTION_31 Thunk
; %bb.0:
	mov	x0, x19
	b	_skin
                                        ; -- End function
	.p2align	2                               ; -- Begin function OUTLINED_FUNCTION_32
_OUTLINED_FUNCTION_32:                  ; @OUTLINED_FUNCTION_32 Thunk
; %bb.0:
	ldr	x8, [x19, #96]
	mov	x0, x20
	br	x8
                                        ; -- End function
	.p2align	2                               ; -- Begin function OUTLINED_FUNCTION_33
_OUTLINED_FUNCTION_33:                  ; @OUTLINED_FUNCTION_33 Function
; %bb.0:
	mov	x0, x19
	mov	x1, x23
	ret
                                        ; -- End function
	.p2align	2                               ; -- Begin function OUTLINED_FUNCTION_34
_OUTLINED_FUNCTION_34:                  ; @OUTLINED_FUNCTION_34 Thunk
; %bb.0:
	ldr	x8, [x19, #168]
	br	x8
                                        ; -- End function
	.p2align	2                               ; -- Begin function OUTLINED_FUNCTION_35
_OUTLINED_FUNCTION_35:                  ; @OUTLINED_FUNCTION_35 Thunk
; %bb.0:
	ldr	x8, [x20, #200]
	br	x8
                                        ; -- End function
	.p2align	2                               ; -- Begin function OUTLINED_FUNCTION_36
_OUTLINED_FUNCTION_36:                  ; @OUTLINED_FUNCTION_36 Thunk
; %bb.0:
	mov	w2, #8                          ; =0x8
	b	_copy
                                        ; -- End function
	.p2align	2                               ; -- Begin function OUTLINED_FUNCTION_37
_OUTLINED_FUNCTION_37:                  ; @OUTLINED_FUNCTION_37 Thunk
; %bb.0:
	mov	x0, x24
	br	x8
                                        ; -- End function
	.p2align	2                               ; -- Begin function OUTLINED_FUNCTION_38
_OUTLINED_FUNCTION_38:                  ; @OUTLINED_FUNCTION_38 Function
; %bb.0:
	sub	x4, x29, #96
	mov	x0, x19
	ret
                                        ; -- End function
	.p2align	2                               ; -- Begin function OUTLINED_FUNCTION_39
_OUTLINED_FUNCTION_39:                  ; @OUTLINED_FUNCTION_39 Thunk
; %bb.0:
	mov	x1, x0
	stur	w0, [x29, #-104]
	mov	x0, x19
	b	_cloth
                                        ; -- End function
	.p2align	2                               ; -- Begin function OUTLINED_FUNCTION_40
_OUTLINED_FUNCTION_40:                  ; @OUTLINED_FUNCTION_40 Tail Call
; %bb.0:
	add	sp, sp, #32
	ret
                                        ; -- End function
	.p2align	2                               ; -- Begin function OUTLINED_FUNCTION_41
_OUTLINED_FUNCTION_41:                  ; @OUTLINED_FUNCTION_41 Thunk
; %bb.0:
	mov	x0, x19
	b	_singleton
                                        ; -- End function
	.p2align	2                               ; -- Begin function OUTLINED_FUNCTION_42
_OUTLINED_FUNCTION_42:                  ; @OUTLINED_FUNCTION_42 Thunk
; %bb.0:
	mov	x0, x19
	b	_alive
                                        ; -- End function
	.p2align	2                               ; -- Begin function OUTLINED_FUNCTION_43
_OUTLINED_FUNCTION_43:                  ; @OUTLINED_FUNCTION_43 Thunk
; %bb.0:
	mov	x0, x22
	br	x8
                                        ; -- End function
	.p2align	2                               ; -- Begin function OUTLINED_FUNCTION_44
_OUTLINED_FUNCTION_44:                  ; @OUTLINED_FUNCTION_44 Tail Call
; %bb.0:
	ldp	x20, x19, [sp], #32
	ret
                                        ; -- End function
	.p2align	2                               ; -- Begin function OUTLINED_FUNCTION_45
_OUTLINED_FUNCTION_45:                  ; @OUTLINED_FUNCTION_45 Thunk
; %bb.0:
	ldr	x8, [x19, #208]
	br	x8
                                        ; -- End function
	.p2align	2                               ; -- Begin function OUTLINED_FUNCTION_46
_OUTLINED_FUNCTION_46:                  ; @OUTLINED_FUNCTION_46 Thunk
; %bb.0:
	mov	w2, #88                         ; =0x58
	b	_copy
                                        ; -- End function
	.p2align	2                               ; -- Begin function OUTLINED_FUNCTION_47
_OUTLINED_FUNCTION_47:                  ; @OUTLINED_FUNCTION_47 Thunk
; %bb.0:
	mov	x0, x20
	mov	x1, x21
	mov	x2, x24
	b	_field
                                        ; -- End function
	.p2align	2                               ; -- Begin function OUTLINED_FUNCTION_48
_OUTLINED_FUNCTION_48:                  ; @OUTLINED_FUNCTION_48 Function
; %bb.0:
	mov	x19, x1
	mov	x20, x0
	ret
                                        ; -- End function
	.p2align	2                               ; -- Begin function OUTLINED_FUNCTION_49
_OUTLINED_FUNCTION_49:                  ; @OUTLINED_FUNCTION_49 Function
; %bb.0:
	sub	x8, x29, #104
	stur	x8, [x29, #-112]
	sub	x4, x29, #112
	mov	x0, x19
	ldr	x1, [sp, #32]
	ret
                                        ; -- End function
	.p2align	2                               ; -- Begin function OUTLINED_FUNCTION_50
_OUTLINED_FUNCTION_50:                  ; @OUTLINED_FUNCTION_50 Thunk
; %bb.0:
	mov	x19, x0
	b	_local
                                        ; -- End function
	.p2align	2                               ; -- Begin function OUTLINED_FUNCTION_51
_OUTLINED_FUNCTION_51:                  ; @OUTLINED_FUNCTION_51 Thunk
; %bb.0:
	mov	w3, #0                          ; =0x0
	mov	w4, #0                          ; =0x0
	b	_instance
                                        ; -- End function
	.p2align	2                               ; -- Begin function OUTLINED_FUNCTION_52
_OUTLINED_FUNCTION_52:                  ; @OUTLINED_FUNCTION_52 Thunk
; %bb.0:
	ldr	w1, [sp, #12]
	mov	x0, x19
	b	_undo
                                        ; -- End function
	.p2align	2                               ; -- Begin function OUTLINED_FUNCTION_53
_OUTLINED_FUNCTION_53:                  ; @OUTLINED_FUNCTION_53 Tail Call
; %bb.0:
	add	sp, sp, #32
	ret
                                        ; -- End function
	.p2align	2                               ; -- Begin function OUTLINED_FUNCTION_54
_OUTLINED_FUNCTION_54:                  ; @OUTLINED_FUNCTION_54 Thunk
; %bb.0:
	mov	w2, #4                          ; =0x4
	b	_copy
                                        ; -- End function
	.p2align	2                               ; -- Begin function OUTLINED_FUNCTION_55
_OUTLINED_FUNCTION_55:                  ; @OUTLINED_FUNCTION_55 Thunk
; %bb.0:
	mov	x0, x19
	mov	x1, x28
	b	_defaults
                                        ; -- End function
	.p2align	2                               ; -- Begin function OUTLINED_FUNCTION_56
_OUTLINED_FUNCTION_56:                  ; @OUTLINED_FUNCTION_56 Thunk
; %bb.0:
	mov	x0, x19
	b	_model
                                        ; -- End function
	.p2align	2                               ; -- Begin function OUTLINED_FUNCTION_57
_OUTLINED_FUNCTION_57:                  ; @OUTLINED_FUNCTION_57 Thunk
; %bb.0:
	mov	x0, x19
	mov	w3, #4                          ; =0x4
	b	_method
                                        ; -- End function
	.p2align	2                               ; -- Begin function OUTLINED_FUNCTION_58
_OUTLINED_FUNCTION_58:                  ; @OUTLINED_FUNCTION_58 Thunk
; %bb.0:
	mov	x0, x19
	b	_local
                                        ; -- End function
	.p2align	2                               ; -- Begin function OUTLINED_FUNCTION_59
_OUTLINED_FUNCTION_59:                  ; @OUTLINED_FUNCTION_59 Thunk
; %bb.0:
	mov	x0, x19
	mov	x2, x20
	b	_show
                                        ; -- End function
	.p2align	2                               ; -- Begin function OUTLINED_FUNCTION_60
_OUTLINED_FUNCTION_60:                  ; @OUTLINED_FUNCTION_60 Thunk
; %bb.0:
	mov	x0, x19
	b	_fistClear
                                        ; -- End function
	.p2align	2                               ; -- Begin function OUTLINED_FUNCTION_61
_OUTLINED_FUNCTION_61:                  ; @OUTLINED_FUNCTION_61 Thunk
; %bb.0:
	mov	x0, x19
	b	_avatar
                                        ; -- End function
	.p2align	2                               ; -- Begin function OUTLINED_FUNCTION_62
_OUTLINED_FUNCTION_62:                  ; @OUTLINED_FUNCTION_62 Thunk
; %bb.0:
	mov	x0, x22
	mov	x1, x21
	b	_number
                                        ; -- End function
	.p2align	2                               ; -- Begin function OUTLINED_FUNCTION_63
_OUTLINED_FUNCTION_63:                  ; @OUTLINED_FUNCTION_63 Function
; %bb.0:
	ldp	w8, w9, [sp, #92]
	orr	w8, w8, w9
	ldr	w9, [sp, #100]
	orr	w8, w8, w9
	ret
                                        ; -- End function
	.p2align	2                               ; -- Begin function OUTLINED_FUNCTION_64
_OUTLINED_FUNCTION_64:                  ; @OUTLINED_FUNCTION_64 Function
; %bb.0:
	ldr	x1, [sp, #80]
	mov	x0, x19
	ret
                                        ; -- End function
	.p2align	2                               ; -- Begin function OUTLINED_FUNCTION_65
_OUTLINED_FUNCTION_65:                  ; @OUTLINED_FUNCTION_65 Function
; %bb.0:
	add	x29, sp, #16
	stur	w1, [x29, #-4]
	sub	x8, x29, #4
	str	x8, [sp]
	ret
                                        ; -- End function
	.p2align	2                               ; -- Begin function OUTLINED_FUNCTION_66
_OUTLINED_FUNCTION_66:                  ; @OUTLINED_FUNCTION_66 Function
; %bb.0:
	mov	x0, x19
	mov	x1, x22
	ret
                                        ; -- End function
	.p2align	2                               ; -- Begin function OUTLINED_FUNCTION_67
_OUTLINED_FUNCTION_67:                  ; @OUTLINED_FUNCTION_67 Function
; %bb.0:
	mov	x0, x19
	mov	x1, x25
	ret
                                        ; -- End function
	.p2align	2                               ; -- Begin function OUTLINED_FUNCTION_68
_OUTLINED_FUNCTION_68:                  ; @OUTLINED_FUNCTION_68 Function
; %bb.0:
	mov	x0, x19
	mov	x1, x26
	ret
                                        ; -- End function
l_.str:                                 ; @.str
	.asciz	"SetActive"

l_.str.1:                               ; @.str.1
	.asciz	"WeaponID"

l_.str.2:                               ; @.str.2
	.asciz	"LHEDBMJJOLM"

l_.str.3:                               ; @.str.3
	.asciz	"GetIds"

l_.str.4:                               ; @.str.4
	.asciz	"set_enabled"

l_.str.5:                               ; @.str.5
	.asciz	"UnityEngine"

l_.str.6:                               ; @.str.6
	.asciz	"Object"

l_.str.7:                               ; @.str.7
	.asciz	"Destroy"

l_.str.8:                               ; @.str.8
	.asciz	"m_CachedPtr"

l_.str.9:                               ; @.str.9
	.asciz	"GetAvatarManager"

l_.str.10:                              ; @.str.10
	.asciz	"RefreshWeaponModel"

l_.str.11:                              ; @.str.11
	.asciz	"RefreshBackMountWeapon"

l_.str.12:                              ; @.str.12
	.asciz	"GetLocalPlayerOrObServer"

l_.str.13:                              ; @.str.13
	.asciz	"GetCurrentState"

l_.str.14:                              ; @.str.14
	.asciz	".ctor"

l_.str.15:                              ; @.str.15
	.asciz	"CloneTo"

l_.str.16:                              ; @.str.16
	.asciz	"SetClothes"

l_.str.17:                              ; @.str.17
	.asciz	"ForceUpdateState"

l_.str.18:                              ; @.str.18
	.asciz	"ChangeAvatarCloth"

l_.str.19:                              ; @.str.19
	.asciz	"IsLocalPlayer"

l_.str.20:                              ; @.str.20
	.asciz	"GetInventoryManager"

l_.str.21:                              ; @.str.21
	.asciz	"EIPOOHHKICN"

l_.str.22:                              ; @.str.22
	.asciz	"get_Count"

l_.str.23:                              ; @.str.23
	.asciz	"get_Item"

l_.str.24:                              ; @.str.24
	.asciz	"DHNEEGMCLNO"

l_.str.25:                              ; @.str.25
	.asciz	"PIILKNEHNLB"

l_.str.26:                              ; @.str.26
	.asciz	"GetId"

l_.str.27:                              ; @.str.27
	.asciz	"AACBEDHIPMG"

l_.str.28:                              ; @.str.28
	.asciz	"MHMGCLILKGJ"

l_.str.29:                              ; @.str.29
	.asciz	"inGameRes3P"

l_.str.30:                              ; @.str.30
	.asciz	"MCKPDFBBAHA"

l_.str.31:                              ; @.str.31
	.asciz	"ODFDGMOCJLL"

l_.str.32:                              ; @.str.32
	.asciz	"GetBackWeaponGameObject"

l_.str.33:                              ; @.str.33
	.asciz	"BackRes"

l_.str.34:                              ; @.str.34
	.asciz	"get_transform"

l_.str.35:                              ; @.str.35
	.asciz	"get_enabled"

l_.str.36:                              ; @.str.36
	.asciz	"PCEHLBBMCPE"

l_.str.37:                              ; @.str.37
	.asciz	"previewRes"

l_.str.38:                              ; @.str.38
	.asciz	"BNBJAEJAAGA"

l_.str.39:                              ; @.str.39
	.asciz	"inGameRes1P"

l_.str.40:                              ; @.str.40
	.asciz	"PreviewBackRes"

l_.str.41:                              ; @.str.41
	.asciz	"ParticleRes"

l_.str.42:                              ; @.str.42
	.asciz	"FireEffect"

l_.str.43:                              ; @.str.43
	.asciz	"SecondFireEffect"

l_.str.44:                              ; @.str.44
	.asciz	"IngameHitEffect"

l_.str.45:                              ; @.str.45
	.asciz	"HUDHitEffect"

l_.str.46:                              ; @.str.46
	.asciz	"IngameKillEffect"

l_.str.47:                              ; @.str.47
	.asciz	"PreviewKillEffect"

l_.str.48:                              ; @.str.48
	.asciz	"PreviewShootEffect"

l_.str.49:                              ; @.str.49
	.asciz	"PreviewHitEffect"

l_.str.50:                              ; @.str.50
	.asciz	"IngameSwitchGunFemale"

l_.str.51:                              ; @.str.51
	.asciz	"IngameSwitchGunMale"

l_.str.52:                              ; @.str.52
	.asciz	"FireSoundMuffler"

l_.str.53:                              ; @.str.53
	.asciz	"SecondFireSound"

l_.str.54:                              ; @.str.54
	.asciz	"KnockDownUIFXRes"

l_.str.55:                              ; @.str.55
	.asciz	"HudKillNotiEmoteRes"

l_.str.56:                              ; @.str.56
	.asciz	"Renderer"

l_.str.57:                              ; @.str.57
	.asciz	"System"

l_.str.58:                              ; @.str.58
	.asciz	"Type"

l_.str.59:                              ; @.str.59
	.asciz	"GetComponentsInChildren"

l_.str.60:                              ; @.str.60
	.asciz	"GCommon"

l_.str.61:                              ; @.str.61
	.asciz	"ResourceManager"

l_.str.62:                              ; @.str.62
	.asciz	"InstantByResId"

	.p2align	2, 0x0                          ; @__const.instance.rotation
l___const.instance.rotation:
	.long	0x00000000                      ; float 0
	.long	0x00000000                      ; float 0
	.long	0x00000000                      ; float 0
	.long	0x3f800000                      ; float 1

l_.str.63:                              ; @.str.63
	.asciz	"set_localRotation"

l_.str.64:                              ; @.str.64
	.asciz	"get_localScale"

l_.str.65:                              ; @.str.65
	.asciz	"set_localScale"

l_.str.66:                              ; @.str.66
	.asciz	"MeshRenderer"

l_.str.67:                              ; @.str.67
	.asciz	"SkinnedMeshRenderer"

l_.str.68:                              ; @.str.68
	.asciz	"COW"

l_.str.69:                              ; @.str.69
	.asciz	"GameFacade"

l_.str.70:                              ; @.str.70
	.asciz	"UIModelAvatar"

l_.str.71:                              ; @.str.71
	.asciz	"CollectionDataManager"

l_.str.72:                              ; @.str.72
	.asciz	"AvatarWardrobeDataManager"

l_.str.73:                              ; @.str.73
	.asciz	"COW.GamePlay"

l_.str.74:                              ; @.str.74
	.asciz	"KFBMEEECGKD"

l_.str.75:                              ; @.str.75
	.asciz	"get_instance"

l_.str.76:                              ; @.str.76
	.asciz	"FindAllAvatarWardrobeData"

l_.str.77:                              ; @.str.77
	.asciz	"GetEnumerator"

l_.str.78:                              ; @.str.78
	.asciz	"MoveNext"

l_.str.79:                              ; @.str.79
	.asciz	"get_Current"

l_.str.80:                              ; @.str.80
	.asciz	"iID"

l_.str.81:                              ; @.str.81
	.asciz	"wardrobeType"

l_.str.83:                              ; @.str.83
	.asciz	"GetAllWeaponSkinData"

l_.str.84:                              ; @.str.84
	.asciz	"entries"

l_.str.85:                              ; @.str.85
	.asciz	"_entries"

l_.str.86:                              ; @.str.86
	.asciz	"SkinLevel"

l_.str.87:                              ; @.str.87
	.asciz	"UIModelMatch"

l_.str.88:                              ; @.str.88
	.asciz	"GetWeaponName"

l_.str.89:                              ; @.str.89
	.asciz	"UIModelManager"

l_.str.90:                              ; @.str.90
	.asciz	"GetModel"

l_.str.91:                              ; @.str.91
	.asciz	"BNEMDOBCFDJ"

l_.str.92:                              ; @.str.92
	.asciz	"ENDGMIAMJMJ"

l_.str.93:                              ; @.str.93
	.asciz	"UIModelOptionalDownload"

l_.str.94:                              ; @.str.94
	.asciz	"DownloadMutileRes"

l_.str.95:                              ; @.str.95
	.asciz	"UIModelWeaponSkinUpgrader"

l_.str.96:                              ; @.str.96
	.asciz	"GetNeedDownloadResListBySkinId"

l_.str.97:                              ; @.str.97
	.asciz	"get_inGameRes3PSecond"

l_.str.98:                              ; @.str.98
	.asciz	"get_ParticleResSecond"

l_.str.99:                              ; @.str.99
	.asciz	"get_PreviewMeleeRunEffect"

l_.str.100:                             ; @.str.100
	.asciz	"get_FireSound"

l_.str.101:                             ; @.str.101
	.asciz	"NeedDownloadRes"

l_.str.102:                             ; @.str.102
	.asciz	"CurrentMatch"

l_.str.103:                             ; @.str.103
	.asciz	"Add"

l_.str.104:                             ; @.str.104
	.asciz	"GetWeaponOnHand"

l_.str.105:                             ; @.str.105
	.asciz	"IEBKOLOPAMP"

l_.str.106:                             ; @.str.106
	.asciz	"UIMaleAvatar"

l_.str.107:                             ; @.str.107
	.asciz	"GetLocalAvatar"

l_.str.108:                             ; @.str.108
	.asciz	"get_IsAvatarReady"

l_.str.109:                             ; @.str.109
	.asciz	"IsLocalAvatar"

l_.str.110:                             ; @.str.110
	.asciz	"get_WeaponSecondaryMountTF"

l_.str.111:                             ; @.str.111
	.asciz	"get_WeaponMountTF"

l_.str.112:                             ; @.str.112
	.asciz	"get_LeftHandTF"

l_.str.113:                             ; @.str.113
	.asciz	"get_RightHandTF"

l_.str.114:                             ; @.str.114
	.asciz	"AvatarProfileDataManager"

l_.str.115:                             ; @.str.115
	.asciz	"GetDefaultAvatarSuitDataByAvatarID"

l_.str.116:                             ; @.str.116
	.asciz	"GetClothesIDs"

l_.str.117:                             ; @.str.117
	.asciz	"FindAvatarWardrobeDataById"

l_.str.118:                             ; @.str.118
	.asciz	"IsCurrentModelFemale"

l_.str.119:                             ; @.str.119
	.asciz	"IsFemale"

l_.str.120:                             ; @.str.120
	.asciz	"GetLobbyRecipeForAvatar"

l_.str.121:                             ; @.str.121
	.asciz	"GetGameRecipeForAvatar"

l_.str.122:                             ; @.str.122
	.asciz	"INFLAFGHMLA"

l_.str.123:                             ; @.str.123
	.asciz	"GetRecipeResID"

l_.str.124:                             ; @.str.124
	.asciz	"IsRecipeAbReady"

l_.str.125:                             ; @.str.125
	.asciz	"FindWeaponSkinDataById"

l_.str.126:                             ; @.str.126
	.asciz	"CSSharedItemDataManager"

l_.str.127:                             ; @.str.127
	.asciz	"FindCSSharedItemDataById"

l_.str.128:                             ; @.str.128
	.asciz	"get_name"

l_.str.129:                             ; @.str.129
	.asciz	"AvatarID"

l_.str.130:                             ; @.str.130
	.asciz	"Clothes"

l_.str.131:                             ; @.str.131
	.asciz	"IsRecycled"

l_.str.132:                             ; @.str.132
	.asciz	"get_DynamicAvatarReady"

l_.str.133:                             ; @.str.133
	.asciz	"m_PAvatarData"

l_.str.134:                             ; @.str.134
	.asciz	"OHCOPGAAJOE"

l_.str.135:                             ; @.str.135
	.asciz	"AILGCJDJFPE"

l_.str.136:                             ; @.str.136
	.asciz	"Contains"

.section __TEXT,__cosmetics,regular,pure_instructions
.space 32768-(.-_CosmeticsRemoteStart),0
_CosmeticsRemoteEnd:
