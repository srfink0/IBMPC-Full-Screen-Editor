	PUBLIC start, bytes_read, display_page
screen    segment at 0b800h
screen    ends
EQUAL	equ	1
LESS	equ 2
MORE	equ 3
ENTER_KEY equ 1c0dh
DEL_KEY   equ 5300h
BACKSPACE_KEY equ 0e08h
INSERT_KEY equ  5200h
RIGHT_ARROW equ 4d00h
LEFT_ARROW equ  4b00h
UP_ARROW equ 4800h
DOWN_ARROW equ  5000h
PAGE_DOWN equ 5100h
PAGE_UP   equ 4900h
HOME_KEY  equ 4700h
END_KEY   equ 4f00h
F3_KEY    equ 3d00h
F1_KEY    equ 3b00h
F4_KEY	equ	3eh
CTL_F10	equ	6700h
CTL_F10_KEY	 equ 67h
CTL_PAGE_DOWN equ 7600h
CTL_PAGE_UP equ 8400h
CTL_RIGHT_ARROW equ 7400h
CTL_LEFT_ARROW  equ 7300h
CTL_W   equ 1117h
CTL_B   equ 3002h
CTL_S   equ 1f13h 
TAB equ 0f09h
CTL_F equ 2106h
CTL_A equ 1e01h
SHIFT_TAB equ 0f00h
CTL_O   equ 180fh
CTL_M   equ 320dh
ALT_M   equ 3200h
ALT_O   equ 1800h
CTL_X   equ 2d18h
ALT_C   equ 2e00h
ALT_D   equ 2000h
CTL_L   equ 260ch
ALT_A	equ	1e00h
ALT_L   equ 2600h
ALT_Y   equ 1500h
CTL_P   equ 1910h
ALT_P   equ 1900h
CTL_H   equ 2308h
CTL_V   equ 2f16h
CTL_U	equ	1615h
ESCAPE  equ 011bh
ESCKEY	equ	1bh  ;For bios read key (char and scan codes are in ah/al)
CR      equ 13
LF      equ 10
BS      equ   8  ;Backspace character
EOF     equ 1ah
SPACE   equ ' '
COMMA	equ ','
COLON	equ	':'
UNDERSCORE equ '_'
NORMAL_ATTRIBUTE  equ 7
HIGHLIGHT_ATTRIBUTE equ 0fh
TRUE  equ 1
FALSE equ 0
INS_CHAR	equ	0
DEL_CHAR	equ	4
OVERSTRIKE_CHAR equ 1
CHG_WORD equ 2
DEL_WORD	equ 3
PASTE_WORD equ 5
INSERT_LINE equ 6
DELETE_LINE equ 7
PASTE_LINE equ 8
NUM_UNDO_STACK_ENTRIES equ 9
code_seg  segment public 'code'
        assume  cs:code_seg, ds:code_seg
        org   100h
entry:  jmp   start
visual_counter	db	0
insert_word_counter db 0
bytes_read  dw  0
line_counter   dw    0
delimiter_counter db 0
total_number_of_lines dw  0
save_line_total dw  0
file_handle dw  ?
status_port dw  03dah ;CGA graphics card
open_failed_msg  db    'Open file failed$'
read_failed_msg db    'Read file failed$'
create_failed_msg db  'Create file failed$'
save_msg	db	'Save file? <Y/N>$'
not_found_msg db  'Reached bottom of file, continuing at the top of file'
not_found_msg_len	equ $-not_found_msg
not_in_file_msg	db	'Not in file:                                        '
not_in_file_msg_len equ $-not_in_file_msg
new_file_msg  db  '*** New File ***$'
file_saved_msg db 'File saved$'
page_table_ptr dw ?
first_page  dw  ?
last_page   dw  ?
search_pos  dw  ?
last_file_line_ptr dw ?
last_byte_file_ptr dw  ?
current_col db  0
current_row db  0
current_row_in_file dw  0
previous_row  db  0
previous_col  db  0
save_current_col  db  0
save_current_row  db  0
select_col db  0
starting_select_col db  0
starting_select_pos dw  0
current_select_pos dw  0
current_data_ptr dw  ?
save_current_data_ptr dw ?
current_line_ptr dw  ?
top_of_page_ptr   dw  ?
insert_point  dw  ?
insert_mode db  0
visual_mode db  0
newfile_mode  db  0
sw	db	0
undo_shift_sw db 0
enter_sw  db  0
half_page_sw  db  0
up_down_sw  db  0
single_shift_sw db  0
column_zero_sw	db	0
open_line_sw  db  0
copy_word_sw  db  0
copy_paste_sw db  0
paste_line_sw db  0
change_line_sw db 0
blank_line_sw	db	0
tab_sw  db  0
append_sw db  0
not_in_file_sw	db 0
found_sw	db	0
saved_file_sw	db	0
found_str_len dw  0
prev_fnd_str_len  dw  0
attribute db  7
insert_len  db  ?
insert_chars  db  4 dup(SPACE)
insert_string db  'i',2,'n',2,'s',2,'e',2,'r',2,'t',2
visual_string  db  'v',2,'i',2,'s',2,'u',2,'a',2,'l',2
row_col_init_string db ' ',7,' ',7,'0',7,',',7,' ',7,'0',7 
row_col_init_stringl  equ $-row_col_init_string 
word_prompt_string	db	'Word: '
WORD_PROMPT_LEN	equ $-word_prompt_string
line_prompt_string	db	'New Line: '
LINE_PROMPT_LEN	equ $-line_prompt_string
copy_string db '   bytes copied'
COPY_STRING_LEN equ $-copy_string
undo_limit_string db 'Already at oldest change'
UNDO_LIMIT_STRING_LEN equ $-undo_limit_string
spaces  dw  20 dup (' ',7)
row_col_buffer db 6 dup (' ')
char_entered  db  ?
undo_save_area struc
undo_id	db	?
undo_char	db	?
undo_data_ptr	dw	?
undo_old_data_ptr dw ?
undo_data_length db ?
undo_old_data_length db ?
undo_current_line_ptr dw ?
undo_used_indicator db	?
undo_top_of_page_ptr dw ?
undo_row db ?
undo_col db ?
undo_save_area ends
undo_stack db 9 * size(undo_save_area) dup(0)
undo_stack_ptr dw 0
undo_jump_table dw 10 dup(0)
bookmark  struc
;bm_page_table_ptr dw  ?
bm_top_of_page_ptr dw ?
bm_current_data_ptr dw  ?
bm_current_line_ptr  dw  ?
bm_current_row db  ?
bm_current_col db  ?
bookmark  ends
copy  struc
starting_position dw  ?
ending_position   dw  ?
copy  ends
copy_word copy  <0,0>
bm  bookmark  <0,0,0,0,0>
undo undo_save_area <0,0,0>
new_word_len  db  ?
old_word_len  db  ?
end_of_old_word  dw  ?
psp	dw ?	;program segment prefix
help_text db  78 dup (' '),CR,LF
  db  '                          H E L P    S C R E E N',CR,LF
  db  78 dup (' '),CR,LF
  db  9,'left arrow: move cursor left one position',CR,LF
  db  9,'right arrow: move cursor right one position',CR,LF
  db  9,'up arrow: move cursor up one row',CR,LF
  db  9,'down arrow: move cursor down one row',CR,LF
  db  9,'home: top of file  end: end of file',CR,LF
  db  9,'page down: one page down',CR,LF
  db  9,'page up: one page up',CR,LF
  db  9,'ctl-page-down: half page down',CR,LF
  db  9,'ctl-page-up: half page up',CR,LF
  db  9,'ctl-right-arrow: move the cursor to the end of the line',CR,LF 
  db  9,'ctl-left-arrow: move the cursor to the start of the line',CR,LF
  db  9,'ctl-w: next word   ctl-b: previous word',CR,LF
  db  9,'ctl-f: find word <F3> repeat find',CR,LF
  db  9,'tab: tab forward   shift_tab:  tab backward',CR,LF
  db  9,'ctl-m: mark position     alt-m: goto mark',CR,LF
  db  9,'ctl-o: open new line after  alt-o: open new line before',CR,LF
  db  9,'alt-c: change word alt-d: delete word alt-y: copy word',CR,LF
  db  9,'alt-p: paste word   alt-a: change line',CR,LF 
  db  9,'ctl-l: copy line ctl-p: paste line  alt-l: delete line',CR,LF
  db  9,'ctl-s: save file   ctl-x: exit program',CR,LF
  db  9,'ctl-v: visual mode',CR,LF
  db  9,'ctl-h: display help  <ESC>: exit help screen',CR,LF,'$'
help_text_length  equ $-help_text
start:
      call  clear_screen
      call  display_row_col
	  mov	saved_file_sw,FALSE
;     mov   ah,41h
;     mov   dx,82h
;     int   21h     ;delete the new file, if it exists
	  mov	cs:psp,ds
      mov   ax,3d42h  ;read/write access
      mov   dx,82h
      int   21h     ;open the file
      jnc   open_ok
      jmp   create_file
open_ok:
	  mov	cx,cs
	  mov	ds,cx
	  mov	es,cx
      mov   file_handle,ax
read: mov   bx,file_handle
      lea   dx,data
      mov   first_page,dx     ;for going back too far
	  mov	top_of_page_ptr,dx
      inc   dx
      inc   dx  ;skip dummy CR and LF
      mov   cx,1024*50  ;read up to 50k
      mov   ah,3fh
      int   21h
      jnc   read_ok
      lea   dx,read_failed_msg
      jmp   error
read_ok:
      mov   bytes_read,ax
      mov   bx,data
      add   bx,ax   ;find end of file
      mov   di,bx
      dec   di    ;point to the 1a eof marker
	  mov	cx,bytes_read
	  mov	al,1ah
	  mov	si,di
	  std
repne scasb
	  je	eof_exists
	  mov	di,si
      mov   last_byte_file_ptr,di
	  inc	di
	  mov	byte ptr [di],1ah	;insert EOF marker, just in case it's not there
	  jmp	read_continue
eof_exists:
      mov   last_byte_file_ptr,di
read_continue:
;     sub   di,7  ;skip extra CR/LF at file end
	  mov	cx,bytes_read
      mov   al,CR  ;eof marker
      std
  repnz scasb   ;find beginning of the last line
      inc   di
      mov   last_file_line_ptr,di
      call	build_addr_tab
	  call	init_undo_stack
getkey:
      sub   ah,ah   ;read scan key and ascii code with wait
      int   16h
      push  dx
	  push	ax
      call  clear_input_area
	  pop	ax
      pop   dx
      cmp   ax,ENTER_KEY
      jne   chk_ctl_a
      mov   di,current_data_ptr
      inc   di
      mov   enter_sw,1
      call  enter_rtn
      mov   enter_sw,0
      jmp   getkey
chk_ctl_a:
      cmp   ax,CTL_A
      jne   chk_ctl_F10
      mov   insert_mode,1
      mov   append_sw,1
      jmp   getkey
chk_ctl_F10:
      cmp   ax,CTL_F10
      jne   chk_ctl_v
	  mov	current_row,0
      mov   current_col,0
      call  set_cursor_pos
	  jmp	start
chk_ctl_v:
	  cmp	ax,CTL_V
	  jne	chk_f1_key
      cmp   visual_mode,1
      jne   turn_on_visual_mode
      mov   visual_mode,0
      mov   di,(160*24) + (67*2)
      mov   cx,6
      call  display_spaces
      push  es
      mov   ax,screen
      mov   es,ax
      mov   di,current_select_pos
      sub   di,starting_select_pos
      mov   cx,di
      mov   di,starting_select_pos
      inc   di  ;point to the attribute byte
visual_loop:
;     mov   byte ptr es:[di],7 ;normal attribute
      add   di,2  ;next attribute byte
      loop  visual_loop
      pop   es
      jmp   do_visual   
turn_on_visual_mode:
      mov   visual_mode,1
	  mov	visual_counter,0
      push  es
      mov   ax,screen
      mov   es,ax
      mov   di,(160*24) + (67*2)
      lea   si,visual_string
      mov   cx,6
      cld
  rep movsw
      pop   es
do_visual:
      mov   dl,current_col
      mov   select_col,dl
      call  calc_screen_position
      mov   current_select_pos,bx
      mov   starting_select_pos,bx
      jmp   getkey
chk_f1_key:
      cmp   ax,F1_KEY
      jne   chk_ctl_h
      jmp   do_help
chk_ctl_h:
      cmp   ax,CTL_H
      jne   chk_escape
do_help:
      call  clear_screen
      mov   cx,help_text_length
      lea   dx,help_text
      mov   ah,9      
      int   21h ;display the help text
      jmp   getkey
chk_escape:
      cmp   ax,ESCAPE
      jne   chk_ctl_l
      mov   bx,top_of_page_ptr
      call  display_page
      call  display_row_col
      call  set_cursor_pos  ;restore the current cursor position
	  cmp	visual_mode,1
	  jne	getkey
	  mov	visual_mode,0
      mov   di,(160*24) + (67*2)
      mov   cx,6
      call  display_spaces
      jmp   getkey
chk_ctl_l:
;copy line
      cmp   ax,CTL_L
      jne   chk_alt_l
      mov   copy_word_sw,0  
      call  copy_data ;copy one line
      jmp   getkey
chk_alt_l:
;delete line
      cmp   ax,ALT_L
      jne   chk_alt_p
      mov   di,current_data_ptr
      mov   cx,80
      mov   al,CR
      cld
  repnz scasb   ;find the end of the current line in the data buffer
      mov   si,di ;and save it in si
      mov   di,current_data_ptr
      mov   cx,80
      std
  repnz scasb   ;find the beginning of the current line in data buffer
      sub   si,di ;find # of char pos to shift left
      mov   cx,si
      add   di,3  ;set dest ptr
	  mov	si,di
      mov   bx,cx
      mov   ax,cx 
      sub   ax,2  ;length of the line to be deleted
      mov   cx,bytes_read
      cld
	  push	bx
	  push	cx
	  push	si
	  push	di
	  mov	bx,undo_stack_ptr
	  sub	bx,sizeof(undo_save_area)
	  mov	undo_stack_ptr,bx
	  mov	di,work_buffer_ptr
	  mov	byte ptr [bx],DELETE_LINE
	  mov	word ptr [bx+4],si	;source for the undo right shift
	  mov	dx,si
	  add	dx,ax	
	  mov	word ptr [bx+8],di	;ptr to the current save area
	  mov	byte ptr [bx+7],al	;length of line to be deleted
	  mov	ch,current_row
	  mov	cl,current_col
	  mov	word ptr [bx+2],cx
	  mov	byte ptr [bx+10],0ffh	;Indicate stack entry is used
	  mov	cx,ax	;get length of line to be saved
	  call	cpy_word
	  add	di,80
	  mov	work_buffer_ptr,di
	  pop	di
	  pop	si
	  pop	cx
	  pop	bx
	  add	si,ax	;point to end of line
  rep movsb ;shift the data buffer left cx positions
	  mov	bx,last_byte_file_ptr
	  sub	bx,ax
	  mov	last_byte_file_ptr,bx
      call  adjust_page_table
      mov   bx,top_of_page_ptr
      call  display_page
      jmp   getkey
chk_alt_p:
;paste word
      cmp   ax,ALT_P
      jne   chk_ctl_p
      lea   si,input_buffer
      inc   si
      mov   cl,byte ptr[si] ;get copied word length
	  xor	ch,ch
      mov   new_word_len,cl
      mov   old_word_len,0
      mov   copy_paste_sw,1
	  mov	si,current_data_ptr
	  mov	bx,undo_stack_ptr
	  sub	bx,sizeof(undo_save_area)
	  mov	undo_stack_ptr,bx
	  push	cx
	  mov	cl,current_col
	  mov	ch,current_row
	  mov	byte ptr [bx],PASTE_WORD
	  mov	byte ptr [bx+1],0
	  mov	word ptr [bx+2],cx
	  mov	word ptr [bx+4],si
	  mov	byte ptr [bx+6],0
	  mov	byte ptr [bx+10],0ffh	;Indicate stack entry is used
	  mov	ax,top_of_page_ptr		;save ptr to the top of the changed page
	  mov	word ptr [bx+11],ax
	  mov	ax,current_line_ptr
	  mov	word ptr [bx+8],ax
	  pop	cx
	  ;inc	cl
	  mov	byte ptr [bx+7],cl
	  mov	ax,current_line_ptr
	  mov	word ptr [bx+8],ax
	  call	right_shift_to_eof
      mov   bx,top_of_page_ptr
      sub   cx,cx   ;clear the CR counter
      sub   ch,ch
      mov   cl,old_word_len
      mov   si,current_data_ptr ;point to start of old word in data buffer
      lea   di,input_buffer
      inc   di  ;skip to new word length
      mov   cl,byte ptr [di]  ;get the new word length
      inc   di  ;point to the new word data
replace_old_loop3:
      mov   al,byte ptr [di]
      mov   byte ptr [si],al
      inc   si  ;next data buffer position
      inc   di  ;next character
      loop  replace_old_loop3
	  push	current_data_ptr
	  push	current_line_ptr
      call	build_addr_tab
	  pop	current_line_ptr
	  pop	current_data_ptr
	  cbw
      mov   current_row_in_file,ax
      mov   copy_paste_sw,0
      jmp   getkey
chk_ctl_p:
;paste line
      cmp   ax,CTL_P
      jne   chk_alt_y
      mov   copy_paste_sw,1
      mov   paste_line_sw,1
      lea   si,input_buffer
      inc   si
      mov   cl,byte ptr[si] ;get copied word length
      mov   new_word_len,cl
      mov   insert_len,cl
      mov   di,current_data_ptr
      call  find_line_length
      mov   old_word_len,ch
;     cmp   cl,ch
;     jle   new_is_less
      mov   insert_mode,0
      mov   si,current_line_ptr
      mov   insert_point,si
      inc   si
      inc   si
	  mov	current_data_ptr,si
	  mov	di,si
	  sub	si,2
	  mov	current_line_ptr,si
	  mov	bx,undo_stack_ptr
	  sub	bx,sizeof(undo_save_area)	;The undo stack grows downward 
	  mov	undo_stack_ptr,bx	;update the current undo stack ptr
;push undo data unto the undo stack
	  mov	[bx],PASTE_LINE	;undo id
	  mov	[bx+1],0
	  mov	word ptr [bx+2],di
	  mov	word ptr [bx+4],0
	  mov	byte ptr [bx+6],0
	  inc	cl
	  mov	byte ptr [bx+7],cl
	  mov	byte ptr [bx+10],0ffh	;Indicate stack entry is used
      call  shift_data_buffer ;do right shift
	  push	current_line_ptr
	  push	current_data_ptr
      call	build_addr_tab
	  pop	current_data_ptr
	  pop	current_line_ptr
      mov   bx,top_of_page_ptr
      call  display_page
      mov   copy_paste_sw,0
      mov   paste_line_sw,0
      jmp   getkey
;new_is_less:
;     call  left_shift_row
;     mov   copy_paste_sw,0
;     jmp   getkey
chk_alt_y:
      cmp   ax,ALT_Y
      jne   chk_ctl_m
      mov   copy_word_sw,1
      call  copy_data
      jmp   getkey
chk_ctl_m:
      cmp   ax,CTL_M
      jne   chk_alt_m
;     mov   ax,page_table_ptr
;     mov   bm.bm_page_table_ptr,ax
	  mov	ax,top_of_page_ptr
	  mov	bm.bm_top_of_page_ptr,ax
      mov   ax,current_data_ptr
      mov   bm.bm_current_data_ptr,ax
      mov   al,current_row
      mov   bm.bm_current_row,al
      mov   al,current_col
      mov   bm.bm_current_col,al
      mov   ax,current_line_ptr
      mov   bm.bm_current_line_ptr,ax
      jmp   getkey
chk_alt_m:
      cmp   ax,ALT_M
      jne   chk_ctl_o
;     mov   ax,bm.bm_page_table_ptr
;     mov   page_table_ptr,ax
      mov   ax,bm.bm_current_data_ptr
      mov   current_data_ptr,ax
      mov   al,bm.bm_current_row
      mov   current_row,al
      mov   al,bm.bm_current_col
      mov   current_col,al
      mov   ax,bm.bm_current_line_ptr
      mov   current_line_ptr,ax
      mov   bx,bm.bm_top_of_page_ptr
      call  display_page
	  call	set_cursor_pos
      jmp   getkey
chk_ctl_o:
      cmp   ax,CTL_O
      jne   chk_alt_o
      call  add_line_after
;  mov	bx,last_byte_file_ptr
;  sub	bx,3
;  mov	last_byte_file_ptr,bx
	  mov	bx,last_file_line_ptr
	  add	bx,3
	  mov	last_file_line_ptr,bx
	  push	current_line_ptr
	  push	current_data_ptr
      call	build_addr_tab
	  pop	current_data_ptr
	  pop	current_line_ptr
      jmp   getkey
chk_alt_o:
      cmp   ax,ALT_O
      jne   chk_ins
      call  add_line_before
;  mov	bx,last_byte_file_ptr
;  dec	bx
;  sub	bx,2
;  mov	byte ptr [bx+2],EOF
;  mov	last_byte_file_ptr,bx
	  mov	bx,last_file_line_ptr
	  add	bx,3
	  mov	last_file_line_ptr,bx
	  push	current_line_ptr
	  push	current_data_ptr
      call	build_addr_tab
	  pop	current_data_ptr
	  pop	current_line_ptr
      jmp   getkey
chk_ins:
      cmp   ax,INSERT_KEY
      jne   chk_alt_a
      cmp   insert_mode,TRUE
      jne   turn_on_insert_mode
      mov   insert_mode,FALSE
      mov   di,(160*24) + (67*2)
      mov   cx,6
      call  display_spaces
	  mov	di,current_data_ptr
      jmp   getkey
turn_on_insert_mode:
      mov   insert_mode,TRUE
	  mov	di,current_data_ptr
	  mov	undo.undo_data_ptr,di
;  mov	di,current_data_ptr
;  mov	save_current_data_ptr,di
	  mov	dl,current_col
	  mov	save_current_col,dl
      call  display_insert_string
      jmp   getkey
chk_alt_a:
	  cmp	ax,ALT_A
	  jne	chk_alt_c
	  mov	change_line_sw,1
	  jmp	change_line0
; Change Word
chk_alt_c:
      cmp   ax,ALT_C
      jne   chk_alt_d
change_line0:
      mov   dh,current_row
      mov   dl,current_col
      mov   save_current_row,dh
      mov   save_current_col,dl
      mov   current_row,24  ;last row on the screen: command line
      mov   current_col,0   ;first column for command
      call  set_cursor_pos
	  cmp	change_line_sw,1
	  je	change_line1
	  lea	si,word_prompt_string
	  mov	bl,6	;color attribute of each character of the string
	  mov	dl,WORD_PROMPT_LEN
	  jmp	change_line2
change_line1:
	  lea	si,line_prompt_string
	  mov	bl,6	;color attribute of each character of the string
	  mov	dl,LINE_PROMPT_LEN
change_line2:
	  call	display_word_string
      mov   dx,offset input_buffer
      call  read_string
      mov   bx,dx   ;save addr of input buffer
      sub   ch,ch
      mov   cl,[bx+1]  ;save length of new string
      mov   di,current_data_ptr   ;start of word ptr
      mov   si,di
      cmp   byte ptr [si],SPACE
      jne   in_middle   
      sub   bl,bl   ;not in middle of word
      jmp   find_wl
in_middle:
      mov   bl,1    ;in middle of word
find_wl:
	  cmp	visual_mode,1
	  jne	find_wl1
	  mov	ch,visual_counter
	  mov	dh,save_current_row
	  mov	current_row,dh
      mov   dl,save_current_col
	  sub	dl,ch
      mov   current_col,dl
      call  set_cursor_pos
	  jmp	do_shift
find_wl1:
	  cmp	change_line_sw,1
	  je	change_line
      call  find_word_length ;find length of the old word to be changed (ch)
	  or	ch,ch
	  jnz	do_shift
	  jmp	set_cur	
change_line:
	  call	find_line_length
	  mov	current_data_ptr,si	;set current data ptr to the line start
do_shift:
      cmp   cl,ch
	  jne	check_low
; EQUAL CASE	old and new words have the save length
	  mov	undo.undo_id,EQUAL
	  mov	si,current_data_ptr
;  mov	undo.undo_old_data_ptr,si
	  mov	di,work_buffer_ptr
;  mov	undo.undo_data_ptr,di
;  mov	undo.undo_data_length,ch
;  mov	undo.undo_old_data_length,cl
	  mov	bx,undo_stack_ptr
	  sub	bx,sizeof(undo_save_area)
	  mov	undo_stack_ptr,bx
	  mov	byte ptr [bx],CHG_WORD
	  cmp	visual_mode,1
	  jne	not_visual_change
	  mov	al,cl
	  cbw
	  sub	di,ax
	  sub	si,ax
not_visual_change:
	  mov	word ptr [bx+2],di
	  mov	word ptr [bx+4],si
	  mov	byte ptr [bx+6],ch
	  mov	byte ptr [bx+7],cl
	  mov	byte ptr [bx+10],0ffh	;Indicate stack entry is used
	  mov	ax,top_of_page_ptr
	  mov	word ptr [bx+11],ax
	  mov	ax,current_line_ptr
	  mov	word ptr [bx+8],ax
	  mov	al,save_current_row
	  mov	byte ptr [bx+13],al
	  mov	al,save_current_col
	  mov	byte ptr[bx+14],al
	  call	cpy_word
	  add	di,80
	  mov	work_buffer_ptr,di
	  jmp	change_word
check_low:
	  jl	length_low
; HIGH CASE  The new word length > the old word length (cl > ch)
	  mov	undo.undo_id,MORE
;  mov	ax,current_data_ptr
;  mov	undo.undo_data_ptr,ax
;  mov	undo.undo_old_data_length,cl
;  mov	undo.undo_data_length,ch
	  mov	si,current_data_ptr
	  mov	di,work_buffer_ptr
;  mov	undo.undo_old_data_ptr,di
	  mov	bx,undo_stack_ptr
	  sub	bx,sizeof(undo_save_area)
	  mov	undo_stack_ptr,bx
	  mov	byte ptr [bx],CHG_WORD
	  mov	byte ptr [bx+1],0	;ffh	;signify new word len > old
	  mov	word ptr [bx+2],si
	  mov	word ptr [bx+4],di
	  mov	byte ptr [bx+6],ch
	  mov	byte ptr [bx+7],cl
	  mov	byte ptr [bx+10],0ffh	;Indicate stack entry is used
	  mov	ax,top_of_page_ptr
	  mov	word ptr [bx+11],ax
	  mov	ax,current_line_ptr
	  mov	word ptr [bx+8],ax
	  mov	al,save_current_row
	  mov	byte ptr [bx+13],al
	  mov	al,save_current_col
	  mov	byte ptr[bx+14],al
	  call	cpy_word
	  add	di,80
	  mov	work_buffer_ptr,di
      mov   new_word_len,cl
      mov   old_word_len,ch
	  mov	al,ch
	  cbw
	  add	si,ax	;find end of the old word
	  call	right_shift_to_eof
	  jmp	change_word
; LOW CASE  The new word length < the old word length (cl < ch)
length_low:
	  mov	undo.undo_id,LESS
	  mov	ax,current_data_ptr
	  mov	si,ax
	  mov	di,work_buffer_ptr
;  mov	undo.undo_old_data_ptr,di
	  push	cx
	  mov	bx,undo_stack_ptr
	  sub	bx,sizeof(undo_save_area)
	  mov	undo_stack_ptr,bx
	  mov	byte ptr [bx],CHG_WORD
	  mov	word ptr [bx+2],si
	  mov	word ptr [bx+4],di
	  mov	byte ptr [bx+6],ch
	  mov	byte ptr [bx+7],cl
	  mov	byte ptr [bx+10],0ffh	;Indicate stack entry is used
	  mov	ax,top_of_page_ptr
	  mov	word ptr [bx+11],ax
	  mov	ax,current_line_ptr
	  mov	word ptr [bx+8],ax
	  mov	al,save_current_row
	  mov	byte ptr [bx+13],al
	  mov	al,save_current_col
	  mov	byte ptr[bx+14],al
	  mov	cl,ch
	  xor	ch,ch
	  call	cpy_word
	  add	di,80
	  mov	work_buffer_ptr,di
	  pop	cx
;  mov	undo.undo_data_ptr,ax
;  mov	undo.undo_old_data_length,cl
;  mov	undo.undo_data_length,ch
      mov   old_word_len,ch
;     xchg	ch,cl
;  xor	ch,ch
	  call	left_shift_to_eof
change_word:
      mov   bx,top_of_page_ptr
      sub   cx,cx   ;clear the CR counter
	  cmp	visual_mode,1
	  jne	not_visual
	  mov	cl,visual_counter
not_visual:
      mov   si,current_data_ptr ;point to start of old word in data buffer
	  sub	si,cx
	  mov	current_data_ptr,si
      lea   di,input_buffer
      inc   di  ;skip to new word length
      mov   cl,byte ptr [di]  ;get the new word length
      inc   di  ;point to the new word data
	  push	cx
replace_old_loop1:
      mov   al,byte ptr [di]
      mov   byte ptr [si],al
      inc   si  ;next data buffer position
      inc   di  ;next character
      loop  replace_old_loop1
	  pop	cx
	  push	bp
	  push	current_line_ptr
	  push	current_data_ptr
	  push	page_table_ptr
      call	build_addr_tab
	  pop	page_table_ptr
	  pop	current_data_ptr
	  pop	current_line_ptr
	  pop	bp
;  cmp	visual_mode,1
;  jne	set_cur
;  mov	visual_mode,0
;  call	update_row_col_display
;  jmp	getkey
set_cur:
	  mov	dl,save_current_col
      mov   dh,save_current_row
	  mov	current_col,dl
	  mov	current_row,dh
	  call	set_cursor_pos
	  call	update_row_col_display
	  mov	al,dh
	  cbw
      mov   current_row,dh
      mov   current_row_in_file,ax
	  mov	change_line_sw,0
      jmp   getkey
chk_alt_d:
      cmp   ax,ALT_D
      jne   chk_backspace_key
	  cmp	visual_mode,1
	  jne	find_wl4
;  mov	visual_mode,0
	  mov	di,current_data_ptr
	  mov	ch,visual_counter
	  push	cx
	  mov	cl,ch
	  xor	ch,ch
	  mov	ax,di
	  sub	ax,cx
	  mov	current_data_ptr,ax
	  mov	si,di
	  sub	si,cx
      mov   dl,current_col
	  pop	cx
	  sub	dl,ch
      mov   current_col,dl
	  mov	dh,current_row
      call  set_cursor_pos
;  jmp	do_shift2
find_wl4:
	  mov	di,current_data_ptr
	  mov	bl,1	;assume middle of word
      call  find_word_length    ;find length of word to be changed
	  or	ch,ch
	  jz	getkey	;word length is zero so return
;  mov	undo.undo_old_data_length,1
;  mov	undo.undo_data_length,ch
;  mov	undo.undo_data_ptr,si
	  mov	di,work_buffer_ptr
	  mov	bx,undo_stack_ptr
	  sub	bx,sizeof(undo_save_area)	;The undo stack grows downward 
	  mov	undo_stack_ptr,bx	;update the current undo stack ptr
;push undo data unto the undo stack
	  mov	[bx],DEL_WORD	;undo id
	  mov	[bx+1],0
	  mov	word ptr [bx+2],si
	  mov	word ptr [bx+4],di
	  mov	byte ptr [bx+6],ch
	  mov	byte ptr [bx+7],0
	  mov	byte ptr [bx+10],0ffh	;Indicate stack entry is used
	  mov	ax,top_of_page_ptr		;save ptr to the top of the changed page
	  mov	word ptr [bx+11],ax
	  mov	ax,current_line_ptr
	  mov	word ptr [bx+8],ax
	  mov	al,current_row
	  mov	byte ptr [bx+13],al
	  mov	al,current_col
	  mov	byte ptr [bx+14],al
	  push	si
	  push	di
	  push	cx
	  mov	di,work_buffer_ptr
;  mov	undo.undo_old_data_ptr,di
	  mov	cl,ch
	  xor	ch,ch
	  call	cpy_word
	  add	di,80
	  mov	work_buffer_ptr,di
	  pop	cx
	  pop	di
	  pop	si
do_shift2:
	  mov	cl,0
      call left_shift_to_eof
	  push	bp
	  push	current_line_ptr
	  push	current_data_ptr
      call	build_addr_tab
	  pop	current_data_ptr
	  pop	current_line_ptr
	  pop	bp
      jmp   getkey
chk_backspace_key:
	  cmp	ax,BACKSPACE_KEY
	  jne	chk_del_key
      mov   dh,current_row
      mov   dl,current_col
      or    dl,dl
      jge   do_left_shift    ;disallow delete (left shift) at col 0
	  mov	current_col,0
	  call	set_cursor_pos
	  jmp	getkey
do_left_shift:
	  mov	bx,current_data_ptr
	  cmp	byte ptr [bx],LF
	  je	getkey	;do not process line if at the first pos 
      call  single_left_shift
      mov   bx,top_of_page_ptr
      call  display_page
	  dec	current_col
	  cmp	current_col,0
	  jl	getkey
	  call	set_cursor_pos
      jmp   getkey
chk_del_key:
      cmp   ax,DEL_KEY
      jne   chk_ctl_s
	  mov	blank_line_sw,0
      mov   dh,current_row
      mov   dl,current_col
	  mov	si,current_data_ptr
	  mov	bp,si
	  mov	single_shift_sw,1
	  mov	ch,1
	  cmp	byte ptr [si],EOF
	  jne	not_eof3
	  dec	bp
	  mov	current_data_ptr,si
not_eof3:
	  cmp	byte ptr [si],CR
	  je	not_CR4
	  dec	bp
	  jmp	not_CR3
not_CR4:
	  mov	di,si
	  dec	di
	  dec	di
	  cmp	byte ptr [di],CR
	  je	blank_line
	  dec	bp
	  jmp	not_CR3
;we have a blank line (0d0a0d0a)
blank_line:
	  mov	blank_line_sw,1
	  dec	bp
	  dec	bp
	  dec	bp
	  mov	ch,2
	  mov	single_shift_sw,0
	  mov	dl,current_row
	  dec	dl
	  mov	current_row,dl
	  mov	dl,save_current_col
	  mov	current_col,dl
not_CR3:
	  mov	al,byte ptr [si]
	  mov	undo.undo_char,al
	  mov	di,undo_stack_ptr
	  sub	di,sizeof(undo_save_area)	;The undo stack grows downward 
	  mov	undo_stack_ptr,di	;update the current undo stack ptr
;push undo data unto the undo stack
	  mov	[di],DEL_CHAR	;undo id
	  mov	[di+1],al
	  mov	[di+2],0
	  mov	word ptr [di+4],si
	  mov	byte ptr [di+6],0
	  mov	byte ptr [di+7],0
	  mov	byte ptr [di+10],0ffh	;Indicate stack entry is used
	  call	left_shift_to_eof		
	  mov	current_data_ptr,bp
	  cmp	blank_line_sw,1
	  jne	dec_last
      mov   di,bp
      mov   al,LF
      mov   cx,80 ;maximum chars to search
      mov   dx,cx
      std
  repnz scasb     ;search for the CR of the previous line
      mov   current_line_ptr,di
dec_last:
;  mov	si,current_data_ptr
;  cmp	byte ptr [si],CR
;  jne	do_single_lshift2
;  call	left_shift_to_eof
;  dec	last_byte_file_ptr
;  mov	si,current_data_ptr
;  call	left_shift_to_eof
;  dec	last_byte_file_ptr
	  mov	di,undo_stack_ptr
	  mov	byte ptr [di+6],1
do_single_lshift2:
	  push	bp
	  push	current_line_ptr
	  push	current_data_ptr
      call	build_addr_tab
	  pop	current_data_ptr
	  pop	current_line_ptr
 	  mov	dl,current_col
 	  or	dl,dl
 	  jz	do_single_shift3
 	  dec	current_col
do_single_shift3:
	  mov	bx,top_of_page_ptr
	  call	display_page
	  pop	bp
 	  call	set_cursor_pos
      jmp   getkey
chk_ctl_s:
      cmp   ax,CTL_S
      jne   chk_f3
	  call	save_file
	  mov	bl,current_col
	  mov	bh,current_row
	  mov	current_col,0
	  mov	current_row,24
	  call	set_cursor_pos
	  mov	dx,offset file_saved_msg
      mov   ah,9
      int   21h
	  mov	current_col,bl
	  mov	current_row,bh
	  call	set_cursor_pos
	  mov	saved_file_sw,TRUE
      jmp   getkey
chk_f3:
      cmp   ax,F3_KEY
      jne   chk_ctl_f
	  mov	cx,found_str_len
      jmp   find_str_again 
chk_ctl_f:
      cmp   ax,CTL_F
      jne   chk_tab   
      mov   dh,current_row
      mov   dl,current_col
      mov   save_current_row,dh
      mov   save_current_col,dl
      mov   current_row,24  ;last row on the screen: command line
      mov   current_col,0   ;first column for command
      call  set_cursor_pos
	  lea	si,word_prompt_string
	  mov	bl,3	;color attribute of each character of the string
	  mov	dl,WORD_PROMPT_LEN
	  call	display_word_string
      mov   dx,offset input_buffer
      call  read_string
	  mov	bx,dx
	  cmp	byte ptr [bx + 1],-1
	  jne	find_str
	  cmp	byte ptr [bx + 2],F4_KEY
	  jne	chk_F10
	  jmp	exit_find
chk_F10:
	  cmp	byte ptr [bx + 2],CTL_F10_KEY
	  jne	find_str
exit_find:
	  call	clear_input_area
	  mov	dh,save_current_row
	  mov	current_row,dh
	  mov	dl,save_current_col
	  mov	current_col,dl
	  call	set_cursor_pos
	  jmp	getkey
find_str:
      mov   bl,save_current_col
      mov   current_col,bl
      mov   bh,save_current_row
	  push	ax
      mov   current_row,bh
	  mov	al,bh
	  cbw
      mov   current_row_in_file,ax
find_str_again:
      mov   di,search_pos ;search from the start of the file buffer
      mov   si,offset input_buffer
	  xor	ch,ch
	  mov	cl,[si + 1]	;get search word length
	  mov	found_str_len,cx
	  add	si,2	;point to the search string
      mov   dx,bytes_read ;length of the buffer
      add   dx,2  ;In case there is no CR/LF
      push  es
      call  find_string
      pop   es
      or    di,di
      jnz   found_string
      mov   di,first_page
      mov   search_pos,di
      mov   current_row,24
      mov   current_col,0
      call  set_cursor_pos
	  cmp	not_in_file_sw,1
	  jne	try_again
	  mov	not_in_file_sw,0
zzz:
	  call	clear_input_area
	  mov	di,offset not_in_file_msg
	  mov	dx,di
	  add	di,13
	  mov	bx,offset input_buffer
	  mov	si,bx	;source for move is the search string
	  add	si,2
	  mov	cl,[bx + 1]	;get length of search string
	  xor	ch,ch
	  push	cx
	  cld
rep	movsb
	  mov	si,dx
	  pop	cx
	  add	cx,13
	  mov	dl,cl
	  mov	bl,7	;normal attribute
	  call	display_word_string
	  mov	dh,save_current_row
      mov   current_row,dh
	  mov	dl,save_current_col
      mov   current_col,dl
      call  set_cursor_pos
	  jmp	getkey
try_again:
	  mov	not_in_file_sw,1
      lea   si,not_found_msg
	  mov	dl,not_found_msg_len
	  mov	bl,7	;normal attribute
	  call	display_word_string
;  mov	si,first_page
;  mov	search_pos,si	;start at top of page for next search
;  jmp	find_str
	mov	cx,found_str_len
	jmp	find_str_again
found_string:
	  mov	not_in_file_sw,0
      lea   si,page_table
      inc   si
      inc   si  ;skip the dummy entry 
      mov   bp,word ptr [si]
find_loop:
      cmp   di,bp 
      jb    found_page
      mov   bx,bp
      add   si,4  ;point to the next full page origin
      mov   bp,word ptr [si]
      jmp   find_loop
found_page:
      sub   si,4
      mov   word ptr page_table_ptr,si
      cmp   bx,top_of_page_ptr
      je    skip_display2
      push  bx
      call  display_page
      pop   bx
      mov   top_of_page_ptr,bx
skip_display2:
      mov   si,di ;save addr of found string
      mov   current_data_ptr,si   ;!!!!!!!!!
      inc   di
	  mov	ax,found_str_len
	  add	di,ax
      mov   search_pos,di ;save addr of found string for next search
      mov   di,bx ;point to the top of the new page
      inc   di
;     inc   di  ;skip the CR & LF
      mov   al,CR
      sub   cx,cx ;clear row counter
      cld
top3:
      mov   dx,cx
      mov   bp,di ;save current line origin
      dec   bp  ;back up to the CR
      mov   cx,80
  repnz scasb
      mov   cx,dx
      inc   cx    ;bump the row counter
      cmp   si,di
      jg    top3
      mov   current_line_ptr,bp
      dec   cl
      mov   current_row,cl
	  xor	ch,ch
      mov   current_row_in_file,cx
      mov   bx,si
      sub   bx,bp
      dec   bl
      dec   bl
      mov   current_col,bl
      mov   select_col,bl
	  mov	dl,bl
      call  calc_screen_position
      mov   current_select_pos,bx
      mov   starting_select_pos,bx
      call  set_cursor_pos
      call  highlight
      call  update_row_col_display
	  mov	visual_counter,0
      jmp   getkey
chk_tab:
      cmp   ax,TAB
      jne   chk_home
	  cmp	insert_mode,1
	  jne	getkey	;Do nothing if not in insert mode
      cmp   current_col,74
      jle	tab_not_eol
	  mov	al,LF
	  call	insert_one_char
	  mov	al,CR
	  call	insert_one_char
	  add	current_data_ptr,2
	  mov	ax,current_data_ptr
	  mov	current_line_ptr,ax	
      mov   current_col,0
	  inc	current_row
      call  set_cursor_pos
      add   bytes_read,2
	  push	current_line_ptr
	  push	current_data_ptr
      call	build_addr_tab
	  pop	current_data_ptr
	  pop	current_line_ptr
	  jmp	getkey
tab_not_eol:
      add   current_col,4
      mov   tab_sw,1
      call  update_row_col_display
      call  set_cursor_pos
      mov   di,current_data_ptr
	  sub	di,2
      mov   insert_point,di
      lea   bx,insert_chars
      mov   byte ptr[bx],SPACE
      mov   byte ptr[bx+1],SPACE
      mov   byte ptr[bx+2],SPACE
      mov   byte ptr[bx+3],SPACE
      mov   insert_len,4
      call  shift_data_buffer
      add   current_data_ptr,4
      mov   tab_sw,0
      mov   bx,top_of_page_ptr
      add   bytes_read,4
	  push	current_line_ptr
	  push	current_data_ptr
      call	build_addr_tab
	  pop	current_data_ptr
	  pop	current_line_ptr
      jmp   getkey
chk_home:
      cmp   ax,HOME_KEY
      jne   chk_end_key
      mov   di,top_of_page_ptr
      cmp   di,first_page
      jne   not_first_page2
      mov   current_line_ptr,di
      inc   di
      inc   di  ;skip the CR/LF
      mov   current_data_ptr,di
      mov   current_row,0
      mov   current_row_in_file,0
      mov   current_col,0
      call  update_row_col_display
      call  set_cursor_pos
      jmp   getkey
not_first_page2:
      lea	bx,page_table		;12/31/25 sf
	  inc	bx
	  inc	bx
	  mov	page_table_ptr,bx	;12/31/25 sf	
      mov   di,first_page
	  mov	search_pos,di
      mov   current_line_ptr,di
	  mov	top_of_page_ptr,di	;12/31/25 sf
      mov   bx,di
      inc   di
      inc   di
      mov   current_data_ptr,di
      call  display_page
      mov   current_row,0
      mov   current_row_in_file,0
      mov   current_col,0
      call  update_row_col_display
      call  set_cursor_pos
;     pop   di
      jmp   getkey
chk_end_key:
      cmp   ax,END_KEY
      jne   chk_exit
      mov   di,last_file_line_ptr
      mov   current_line_ptr,di
      inc   di
      inc   di  ;skip the CR/LF
      mov   current_data_ptr,di
      mov   bx,last_page
      call  display_page
	  mov	si,page_table_ptr
srch:
	  cmp	word ptr [si], 0FFFFh
	  je	srch_found_end
	  inc	si
	  inc	si
	  jmp	srch
srch_found_end:
	  dec	si
	  dec	si	;backup to the end of the table
	  mov	page_table_ptr,si	;update table to point to the last entry
      mov   di,last_page
      mov   top_of_page_ptr,di
top2:
      mov   al,byte ptr [di]
      cmp   al,CR
      jne   chk_end
      inc   cl    ;count number of lines from top of last page
      inc   di    ;next character
      jmp   top2
chk_end:
      cmp   al,EOF
      je    end2  ;done
      inc   di    ;next character
      jmp   top2
end2:
      mov   dh,cl
      dec   dh
      mov   current_row,dh
	  mov	dx,total_number_of_lines
      mov   current_row_in_file,dx
	  mov	ax,last_byte_file_ptr
	  sub	ax,current_data_ptr
	  mov	current_col,al
	mov	ax,last_byte_file_ptr
	dec	ax
	mov	current_data_ptr,ax
	mov	search_pos,ax
      call  set_cursor_pos
      call  update_row_col_display
;     pop   di
      jmp   getkey
chk_exit:
      cmp   ax,CTL_X
      je    exit  ;no message
      cmp   ax,RIGHT_ARROW
      jne   chk_left_arrow
      mov   bp,word ptr [current_data_ptr]
	  inc	bp
      cmp   byte ptr[bp],EOF  ;at 1 char past the end of the line?
      je    getkey
      cmp   byte ptr[bp],LF  ;at 1 char past the end of the line?
      je    getkey
      inc   current_data_ptr
      inc   current_col
      cmp   visual_mode,1
      jne   right_arrow_update_rc
      mov   di,current_select_pos
      inc   di    ;point to the attribute byte
      push  es
      mov   ax,screen
      mov   es,ax
      mov   byte ptr es:[di],70h ;reverse video for selected column
	  inc	di	;bump the next char
	  mov	current_select_pos,di
      pop   es
right_arrow_update_rc:
      call  set_cursor_pos
      call  update_row_col_display
	  inc	visual_counter
      jmp   getkey
chk_left_arrow:
      cmp   ax,LEFT_ARROW
      jne   chk_up_arrow
      mov   si,current_line_ptr
      inc   si
      inc   si
      cmp   si,current_data_ptr
      je    getkey    ;yes, ignore the right arrow keystroke
      dec   current_data_ptr
      dec   current_col
      cmp   visual_mode,1
      jne   left_arrow_update_rc
      mov   di,current_select_pos
      dec   di    ;point to the attribute byte
      sub   current_select_pos,2 ;next position
      push  es
      mov   ax,screen
      mov   es,ax
      mov   byte ptr es:[di],7 ;normal video for previously selected col
      pop   es
left_arrow_update_rc:
      call  set_cursor_pos
      call  update_row_col_display
	  mov	visual_counter,0
      jmp   getkey
chk_up_arrow:
      cmp   ax,UP_ARROW
      jne   chk_down_arrow
      cmp   current_row,0
      jne   not_at_top
      mov   di,current_line_ptr
      lea   si,page_table
      inc   si
      inc   si ;skip the high values sentinel at top of the page table
      mov   ax,[si]
      cmp   di,ax
      jne   not_first_page
      mov   page_table_ptr,si   ;reset to first page
	  mov	dl,current_col
      call  calc_screen_position
      mov   current_select_pos,bx
      mov   starting_select_pos,bx
      call  update_row_col_display
	  mov	visual_counter,0
      jmp   getkey
not_first_page:
      dec   line_counter
      mov   di,top_of_page_ptr
      dec   di
      mov   ax,ds
      mov   es,ax
      mov   al,CR
      mov   cx,80
	  push	di
      std
  repnz scasb     ;find start of previous line
      inc   di
      mov   current_line_ptr,di  
      mov   top_of_page_ptr,di  ;save for the next up arrow
      mov   bx,di
      call  display_page
	  pop	di
	  inc	di
	  jmp	skip_set_di
not_at_top:
      mov   di,current_line_ptr
      dec   current_row
skip_set_di:
      mov   si,di
      dec   si
      cmp   byte ptr [si],LF  ;check for a blank line
      jne   notblank
	  inc	di
notblank:
      dec   di
      mov   current_data_ptr,di
      mov   al,LF
      mov   cx,80 ;maximum chars to search
      mov   dx,cx
      std
  repnz scasb     ;search for the CR of the previous line
      mov   current_line_ptr,di
      sub   dx,cx
      sub   dx,2
	  cmp	current_col,dl
	  jg 	set_cur_col
	  mov	al,current_col
	  cbw
	  inc	ax
	  inc	ax
	  add	di,ax
	  mov	current_data_ptr,di
	  jmp	set_current_line_ptr
set_cur_col:
      mov   current_col,dl
set_current_line_ptr:
      dec   current_row_in_file
      call  set_cursor_pos
	  mov	dl,current_col
      call  update_row_col_display
	  mov	dl,current_col
      call  calc_screen_position
      mov   current_select_pos,bx
      mov   starting_select_pos,bx
      call  update_row_col_display
	  mov	visual_counter,0
      jmp   getkey
chk_down_arrow:
      cmp   ax,DOWN_ARROW
      jne   chk_page_down
      mov   di,current_line_ptr  ;get current line ptr
	  inc	di
	  inc	di	;point to the data
	  mov	al,CR
	  mov	cx,80
	  push	cx
	  cld
	repne scasb
	  mov	bx,cx
	  pop	cx
	  sub	cx,bx
	  dec	cl
	  mov	save_current_col,cl
;temp code
;     mov   si,di ;get data ptr in si
;     mov   cx,20 ;display 40 chars
;     mov   di,40*23  ;location on screen to display the data
;     mov   ah,0fh  ;high intensity white
;     call  debug
;     mov   si,last_file_line_ptr
;temp code
;     mov   cx,20 ;display 40 chars
;     mov   di,42*23  ;location on screen to display the data
;     mov   ah,4  ;green
;     call  debug
;end temp code
      cmp   last_file_line_ptr,di
      je    getkey    ;at last line of file, so exit
      cmp   current_row,23
      je    at_bottom
      inc   current_row
      jmp   not_at_bottom
at_bottom:      
      cmp   sw,1
      je    load_di
      mov   si,page_table_ptr
      inc   si
      inc   si
      mov   page_table_ptr,si
      mov   sw,1
load_di:
      mov   di,top_of_page_ptr
      inc   di
      inc   di  ;skip CR & LF
      mov   al,CR
      mov   cx,80
      cld
  repnz scasb
      dec   di  ;point to the start of the next line
      mov   top_of_page_ptr,di  ;save for the next down arrow
      mov   bx,di
      call  display_page
not_at_bottom:
      mov   di,current_line_ptr
      inc   di
      inc   di  ;skip CR & LF
      mov   al,CR
      mov   cx,80
      cld
  repnz scasb
      dec   di
      mov   current_line_ptr,di
      inc   di
      mov   si,di ;save for the next scasb
      mov   cx,80
      mov   al,EOF
  repnz scasb
      dec   di  ;point to the EOF
      mov   bx,di ;save for comparison
      mov   di,si ;restore previous scasb result
scan_again:
      mov   cx,80
      mov   al,CR
      mov   si,di
  repnz scasb
      cmp   di,bx ;Was there a CR found before the EOF?
      ja    no_cr_before_eof
      mov   bx,di
      dec   bx
;;;;;;
	  mov	ax,bx
	  dec	bx
	  cmp	byte ptr [bx],LF
	  je	xxx
	  jmp	yyy
xxx:
	mov	bx,ax
yyy:
      mov   current_data_ptr,bx
	  mov	ax,di
      sub   di,si
      mov   dx,di
      sub   dx,3
	  jge	no_blank_line
	  mov	di,ax
	  inc	di		;skip LF (because of blank source line)
	  jmp	scan_again
no_blank_line:
	  mov	dl,current_col
	  mov	save_current_col,dl
	  cmp	current_col,dl
	  jg	column_greater
	  mov	al,current_col
	  cbw
	  add	si,ax
	  inc	si
	  mov	current_data_ptr,si
	  jmp	update_row_in_display
column_greater:
      mov   current_col,dl
      jmp   update_row_in_display
no_cr_before_eof:
      dec   bx  ;point to the character right before the EOF
      cmp   byte ptr [bx],LF
      jne   update_data_ptr
      mov   current_col,0
      inc   bx
      mov   current_data_ptr,bx
      jmp   update_row_in_display
update_data_ptr:
      mov   current_data_ptr,bx
      mov   di,current_line_ptr
      sub   bx,2
      sub   bx,di   
      mov   current_col,bl
update_row_in_display:
      inc   current_row_in_file
      call  set_cursor_pos
      call  calc_screen_position
      mov   current_select_pos,bx
      mov   starting_select_pos,bx
      call  update_row_col_display
      inc   line_counter
	  mov	visual_counter,0
      jmp   getkey
chk_page_down:
      cmp   ax,PAGE_DOWN
      jne   chk_page_up
      mov   up_down_sw,0    ;down
      mov   half_page_sw,0  ;full page
      call  page_rtn
      jmp   getkey
chk_page_up:
      cmp   ax,PAGE_UP
      jne   chk_half_page_down
      mov   up_down_sw,1    ;up
      mov   half_page_sw,0  ;full page
      call  page_rtn
      jmp   getkey
chk_half_page_down:
      cmp   ax,CTL_PAGE_DOWN
      jne   chk_half_page_up
      mov   up_down_sw,0    ;down
      mov   half_page_sw,1  ;half page
      call  page_rtn
      jmp   getkey
chk_half_page_up:
      cmp   ax,CTL_PAGE_UP
      jne   chk_ctl_left_arrow
      mov   up_down_sw,1    ;up
      mov   half_page_sw,1  ;half page
      call  page_rtn
      jmp   getkey
chk_ctl_left_arrow:
      cmp   ax,CTL_LEFT_ARROW
      jne   chk_ctl_right_arrow
      mov   ax,current_line_ptr
      inc   ax
      inc   ax  ;skip the CR/LF
      mov   current_data_ptr,ax
      mov   current_col,0
      mov   dl,current_col
      lea   di,row_col_buffer
      mov   byte ptr [di],SPACE
      inc   di
      call  itoa
      mov   di,(160*24) + (78*2)
      lea   si,row_col_buffer
      mov   cx,2
      call  display_number
      call  set_cursor_pos
      jmp   getkey
chk_ctl_right_arrow:
      cmp   ax,CTL_RIGHT_ARROW
      jne   chk_ctl_w 
      mov   di,current_data_ptr
      push  di
      mov   al,EOF
      mov   cx,80
      cld
  repne scasb
  	  mov	si,di	;save addr of eof
	  pop	di
      mov   cx,80
      mov   al,CR
  repnz scasb
  	  cmp	si,di	;found eof before cr?
	  jg	cr_before_eof
	  mov	di,si	;use CR, not EOF
;Normal case: cr appears before eof
cr_before_eof:
      sub   di,2
      mov   current_data_ptr,di
      mov   si,current_line_ptr
      sub   di,si
      mov   dx,di
      sub   dx,2
      mov   current_col,dl
      jmp   get_row_col_buffer
      dec   di
      dec   di
      mov   current_data_ptr,di
      pop   si    ;di  -> si
      sub   di,si
      mov   al,current_col
      sub   ah,ah
      add   ax,di
      mov   current_col,al
      mov   dl,current_col
get_row_col_buffer:
      lea   di,row_col_buffer
      mov   byte ptr [di],SPACE
      inc   di
      call  itoa
      mov   di,(160*24) + (78*2)
      lea   si,row_col_buffer
      mov   cx,2
      call  display_number
      call  set_cursor_pos
      jmp   getkey
chk_ctl_w:
      cmp   ax,CTL_W
      jne   chk_ctl_b
      mov   di,current_data_ptr
      mov   di,current_line_ptr
      inc   di
      inc   di  ;skip the CR & LF
      mov   cx,80
      mov   al,CR
      cld
  repne scasb ;search for the end of the line
      mov   si,current_data_ptr
      mov   bx,di
      sub   bx,si
      mov   cx,bx
      mov   di,si
      mov   al,SPACE
      cld
      cmp   byte ptr[di],SPACE
      je    find_first_space
  repne scasb ;search for the first space char
      jnz   getkey  ;not found, so return to get next keypress
      cmp   byte ptr[di],SPACE
      jne   set_cursor
find_first_space:
  repe scasb ;find first non-space character
      jz     getkey  ;not found, so return to get next keypress
      dec   di  ;point to the start of the next word
set_cursor:
      mov   current_data_ptr,di
      mov   si,current_line_ptr
      inc   si
      inc   si  ;skip the CR & LF
      sub   di,si
      mov   cx,di
      mov   current_col,cl
      mov   dl,current_col
      lea   di,row_col_buffer
      mov   byte ptr [di],SPACE
      inc   di
      call  itoa
      mov   di,(160*24) + (78*2)
      lea   si,row_col_buffer
      mov   cx,2
      call  display_number
      call  set_cursor_pos
      jmp   getkey
      
chk_ctl_b:
      cmp   ax,CTL_B
      jne   chk_ctl_u
      mov   si,current_data_ptr
      mov   di,current_line_ptr
      mov   bx,si
      sub   bx,di
      mov   cx,bx
      inc   cx
      mov   di,si
      mov   al,SPACE
      std
      cmp   byte ptr[si],SPACE
      je    find_first_space2
	  mov	bx,cx
  repne scasb ;search for the first space char
      jnz   getkey  ;not found, so return to get next keypress
	  sub	bx,cx	;get length of current word
	  cmp	bx,2
	  jne	set_cursor2
      inc   di
      inc   cx
find_first_space2:
  repe scasb        ;search for the first non-space char
      jz    getkey  ;not found, so return to get next keypress
      inc   di
      inc   cx
      mov   dx,cx
      mov   si,di
  repne scasb     ;search for the first space char
;     or    cx,cx
;     jz    getkey  ;not found, so return to get next keypress
      jz    foundit
      mov   al,CR
      mov   cx,dx
      mov   di,si
  repne scasb
      jnz   getkey
foundit:
      or    cx,cx
      jz    add3
      jmp   set_cursor2
add3:
	  inc	di
set_cursor2:
	  add	di,2	;skip to the start of the word
      mov   current_data_ptr,di
      mov   si,current_line_ptr
      inc   si
      inc   si  ;skip the CR & LF
      sub   di,si
      mov   cx,di
      mov   current_col,cl
      push  dx
      mov   dl,current_col
      lea   di,row_col_buffer
      mov   byte ptr [di],SPACE
      inc   di
      call  itoa
      mov   di,(160*24) + (78*2)
      lea   si,row_col_buffer
      mov   cx,2
      call  display_number
      pop   dx
      call  set_cursor_pos
      jmp   getkey
chk_ctl_u:
	  cmp	ax,CTL_U
	  jne	process_char
	  push	bp
	  push	bx
	  push	ax
	  mov	bp,undo_stack_ptr
	  mov	bx,bp
	  add	bx,10	;check undo used indicator
	  mov	al,byte ptr [bx]
	  and	al,al
	  jnz	undo_ok
      mov   dh,current_row
      mov   dl,current_col
      mov   save_current_row,dh
      mov   save_current_col,dl
      mov   current_row,24  ;last row on the screen: command line
      mov   current_col,0   ;first column for command
      call  set_cursor_pos
	  mov	si,offset undo_limit_string
	  mov	bl,4	;color attribute of each character of the string
	  mov	dl,UNDO_LIMIT_STRING_LEN
	  call	display_word_string
	  mov	dh,save_current_row
	  mov	current_row,dh
	  mov	dl,save_current_col
	  mov	current_col,dl
	  call	set_cursor_pos
	  pop	ax
	  pop	bx
	  pop	bp
	  jmp	getkey
undo_ok:
	  xor	bh,bh
	  mov	bl,[bp]	;Get undo id code
	  mov	ax,bx
	  shl	ax,1
	  mov	bx,offset undo_jump_table
	  add	bx,ax
	  cmp	[bx],0
	  je	exit_ctl_u
	  push	bp
	  call	[bx]	;jump to undo handler
	  pop	bp
	  mov	undo_stack_ptr,bp	;update the current undo stack ptr
	  add	bp,sizeof(undo_save_area)	;The undo stack grows downward
	  mov	undo_stack_ptr,bp
	  mov	bx,work_buffer_ptr
	  sub	bx,80
	  mov	work_buffer_ptr,bx
exit_ctl_u:
	  pop	ax
	  pop	bx
	  pop	bp
	  jmp	getkey
;Undo handlers

undo_delete_word:
	  mov	si,word ptr [bp+2]	;undo_data_ptr
	  push  si
	  mov	bx,word ptr [bp+4]	;undo_old_data_ptr
	  mov	cl,byte ptr [bp+6]	;undo_data_length
	  mov	ch,byte ptr [bp+7]	;undo_old_data_length
	  call	right_shift_to_eof
	  mov	di,si
	  mov	si,bx
	  mov	cl,byte ptr [bp+6]	;undo_data_length
	  call	cpy_word
      call	build_addr_tab
	  pop	si
	  mov	current_data_ptr,si
	  mov	ax,word ptr[bp+8]
	  mov	current_line_ptr,ax
	  mov	bx,word ptr[bp+11]
	  mov	top_of_page_ptr,bx
	  mov	al,byte ptr [bp+13]
	  mov	current_row,al
	  mov	al,byte ptr [bp+14]
	  mov	current_col,al
	  call	display_page
	  call	set_cursor_pos
      ret
;Undo paste
undo_paste_word:
	  mov	bx,undo_stack_ptr
	  mov	si,word ptr [bx+4]	;undo_data_ptr
	  mov	dx,si
	  mov	cl,byte ptr [bx+6]	;undo_data_length
	  mov	ch,byte ptr [bx+7]	;undo_old_data_length
	  mov	ax,word ptr [bx+8]	;current_line_ptr
	  mov	byte ptr [bx+10],0ffh	;Indicate stack entry is used
	  mov	current_line_ptr,ax
	  call	left_shift_to_eof
	  push	bp
	  push	current_line_ptr
      call	build_addr_tab
	  pop	current_line_ptr
	  mov	bx,top_of_page_ptr
      call  update_row_col_display
	  mov	current_data_ptr,dx
	  mov	bx,undo_stack_ptr
	  mov	cx,word ptr [bx+2]	;get saved cursor pos
	  mov	bx,word ptr [bx+11]	;get top_of_page_ptr
	  mov	top_of_page_ptr,bx
	  call	display_page
	  mov	current_col,cl
	  mov	current_row,ch
	  call	set_cursor_pos
	  pop	bp
	  ret
;Undo insert line below
undo_insert_line:
	  mov	cl,1
	  mov	bx,undo_stack_ptr
	  mov	ch,byte ptr [bx+6]
	  inc	ch
	  mov	si,word ptr [bx+4]	;current data ptr
	  mov	current_data_ptr,si
	  mov	ax,word ptr [bx+8]	;current line ptr
	  mov	byte ptr [bx+10],0ffh	;Indicate stack entry is used
	  mov	ax,word ptr [bx+11]	;top of page ptr
	  mov	top_of_page_ptr,ax
	  mov	current_line_ptr,ax
	  mov	si,insert_point
	  call	left_shift_to_eof
	  push	bp
	  push	current_line_ptr
	  push	current_data_ptr
      call	build_addr_tab
	  pop	current_data_ptr
	  pop	current_line_ptr
	  mov	bx,undo_stack_ptr
	  mov	cx,word ptr [bx+2]	;get saved cursor pos
	  mov	current_col,cl
	  mov	current_row,ch
	  call	set_cursor_pos
	  pop	bp
undo_insert_line_end:
	  ret
undo_delete_line:
	  mov	bx,undo_stack_ptr
	  mov	al,byte ptr [bx+7]	;line length
	  mov	si,word ptr [bx+4]	;ptr to the data to be shifted right
	  mov	bx,word ptr [bx+8]	;ptr to work buffer area
	  mov	byte ptr [bx+10],0ffh	;Indicate stack entry is used
	  mov	cx,ax				;byte shift amount
	  call	right_shift_to_eof
	  cbw
	  mov	cx,ax
	  mov	di,si
	  mov	si,bx
	  call	cpy_word
	  push	current_line_ptr
	  push	current_data_ptr
      call	build_addr_tab
	  pop	current_data_ptr
	  pop	current_line_ptr
	  mov	cx,word ptr [bx+2]	;current row and col
	  call	set_cursor_pos
;  mov	current_line_ptr,di
	  mov	bx,top_of_page_ptr
	  call	display_page
	  ret
;Undo change word
undo_paste_line:
	  mov	bx,undo_stack_ptr
	  mov	cl,byte ptr [bx+6]	;old word(line) length
	  mov	ch,byte ptr [bx+7]	;new word(line) length
	  mov	si,word ptr [bx+2]	;ptr to start of line
	  mov	byte ptr [bx+10],0ffh	;Indicate stack entry is used
	  call	left_shift_to_eof
	  push	current_line_ptr
	  push	current_data_ptr
      call	build_addr_tab
	  pop	current_data_ptr
	  pop	current_line_ptr
	  mov	bx,top_of_page_ptr
	  call	display_page
	  call	set_cursor_pos
	  ret

undo_change_word:
	  mov	bx,undo_stack_ptr
	  mov	ax,word ptr [bx+2]
	  mov	si,ax
	  mov	ax,word ptr [bx+4]
	  mov	di,ax
	  mov	al,byte ptr [bx+6]
	  mov	cl,al
	  mov	al,byte ptr [bx+7]
	  mov	ch,al
	  push	cx
	  mov	byte ptr [bx+10],0ffh	;Indicate stack entry is used
	  mov	al,byte ptr [bx+1]	;new word len > old word len flag
	  cmp	al,0ffh
	  jne	check_case
	  mov	change_line_sw,1
	  jmp	high_case
check_case:
	  cmp	cl,ch
	  je	equal_case	  
	  jg	low_case
high_case:
	  pop	cx
	  push	si
	  push	di
	  call	left_shift_to_eof
	  mov	change_line_sw,0
	  pop	si
	  pop	di
	  jmp	equal_case1
; LOW CASE:
low_case:
	  push	si
	  push	di
	  call	right_shift_to_eof
	  pop	si
	  pop	di
equal_case:
	  pop	cx
equal_case1:
	  xor	ch,ch
	  push	di
replace_new_loop1:
      mov   al,byte ptr [si]
      mov   byte ptr [di],al
      inc   si  ;next data buffer position
      inc   di  ;next character
      loop  replace_new_loop1
      call	build_addr_tab
	  mov	bx,undo_stack_ptr
	  mov	ax,word ptr [bx+8]
	  mov	current_line_ptr,ax
	  pop	di
	  mov	current_data_ptr,di
	  mov	ax,word ptr[bx+11]
	  mov	top_of_page_ptr,ax
	  push	bx
	  mov	bx,ax	;top of page ptr for the display page 
	  call	display_page
	  pop	bx
	  mov	al,byte ptr [bx+13]
	  mov	current_row,al
	  mov	al,byte ptr [bx+14]
	  mov	current_col,al
	  call	set_cursor_pos
	  ret
undo_insert_char:
	  mov	bx,undo_stack_ptr
	  mov	si,word ptr [bx+2]	;current data ptr minus 1
	  mov	current_data_ptr,si
	  mov	single_shift_sw,1
	  call	left_shift_to_eof
	  push	current_line_ptr
	  push	current_data_ptr
      call	build_addr_tab
	  pop	current_data_ptr
	  pop	current_line_ptr
	  mov	bx,undo_stack_ptr
	  mov	ax,word ptr[bx+8]
	  mov	current_line_ptr,ax
	  mov	ax,word ptr[bx+11]
	  mov	top_of_page_ptr,ax
	  mov	al,byte ptr [bx+13]
	  mov	current_row,al
	  mov	al,byte ptr [bx+14]
	  dec	al
	  mov	current_col,al
	  mov	bx,top_of_page_ptr
	  call	display_page
 	  call	set_cursor_pos
	  dec	last_byte_file_ptr
	  mov	insert_word_counter,0
	  ret	
undo_overstrike:
	  mov	bx,word ptr [bp+4]
	  mov	al,byte ptr [bp+1]
	  mov	byte ptr [bx],al
	  mov	bx,top_of_page_ptr
	  push	bp
	  call	display_page
	  pop	bp
	  dec	current_col
	  call	set_cursor_pos
      call  update_row_col_display
	  ret

undo_delete_char:
	  push	bp
	  cmp	byte ptr [bp+6],1
	  jne	not_newline	  
	  mov	si,current_data_ptr
;  call	insert_crlf
not_newline:
	  mov	si,word ptr [bp+4]	;undo old_data_ptr
	  mov	cl,1
	  call	right_shift_to_eof
	  mov	si,word ptr [bp+4]	;undo old_data_ptr
	  mov	al,byte ptr [bp+1]	;old char to be restored
	  mov	byte ptr [si],al
undo_delete_char1:
	  inc	last_file_line_ptr
	  push	current_line_ptr
	  push	current_data_ptr
      call	build_addr_tab
	  pop	current_data_ptr
	  pop	current_line_ptr
	  mov	bx,top_of_page_ptr
	  call	display_page
	  pop	bp
      ret

process_char:
      cmp   al,32
      jl    getkey    ;bypass the control characters
;     cmp   newfile_mode,TRUE
;     jne   process_char1
;     jmp   insert_char
;rocess_char1:
      cmp   insert_mode,TRUE
      je    insert_char
      mov   ah,0ah
      sub   bh,bh   ;page 0
      mov   cx,1    ;write one character
      int   10h     ;write character in al to screen at curr loc 
      inc   current_col
      call  set_cursor_pos
	  push	ax
      call  update_row_col_display
	  pop	ax
      mov   bx,current_data_ptr
	  mov	dl,byte ptr [bx]	;put old char in dl
	  cmp	dl,CR
	  je	insert_char
	  cmp	dl,LF
	  je	insert_char
      mov   byte ptr [bx],al  ;store the entered character
	  mov	al,byte ptr [bx]	;save for undo
	  mov	di,undo_stack_ptr
	  sub	di,sizeof(undo_save_area)	;The undo stack grows downward 
	  mov	undo_stack_ptr,di	;update the current undo stack ptr
;push undo data unto the undo stack
	  mov	[di],OVERSTRIKE_CHAR	;undo id
	  mov	[di+1],dl
	  mov	[di+2],0
	  mov	word ptr [di+4],bx
	  mov	byte ptr [di+6],0
	  mov	byte ptr [di+7],0
	  mov	byte ptr [di+10],0ffh	;Indicate stack entry is used
      inc   current_data_ptr
      jmp   getkey
insert_char:
      mov   char_entered,al
      mov   insert_point,bx
      cmp   append_sw,1
      jne   insert_char_1
      inc   current_col
      call  set_cursor_pos
insert_char_1:
	  mov	di,current_data_ptr
	  push	si
	  push	bx
	  push	ax
	  call	find_line_length
	  pop	ax
	  pop	bx
	  pop	si
	  inc	ch
	  cmp	ch,80
	  jle	not_end_of_line
	  call	insert_one_char	;insert the last character that caused the newline
	  mov	al,LF
	  call	insert_one_char
	  mov	al,CR
	  call	insert_one_char
      mov   current_col,0
      call  set_cursor_pos
	  mov	bx,top_of_page_ptr
	  call	display_page
      call  update_row_col_display
	  jmp	getkey
not_end_of_line:
	  call	insert_one_char
;     inc   current_col
;     call  set_cursor_pos
	  mov	di,current_data_ptr
	  mov	ax,di
	  cmp	byte ptr [di],CR
	  jne	not_cr
	  inc	ax
	  inc	ax
	  mov	current_data_ptr,ax
	  jmp	cr1
not_cr:
      inc   current_data_ptr
cr1:
	  mov	di,undo_stack_ptr
	  cmp	di,offset undo_stack
	  jg	no_shift_save_area
	  mov	undo_shift_sw,1
	  mov	di,offset undo_stack+sizeof(undo_save_area)*8
	  dec	di
	  mov	si,offset undo_stack+sizeof(undo_save_area)*7
	  dec	si
	  mov	cx,sizeof(undo_save_area)*7
	  std
	  rep movsb
no_shift_save_area:
	  mov	di,undo_stack_ptr
	  cmp	undo_shift_sw,1
	  je	update_undo_stack_ptr
	  sub	di,sizeof(undo_save_area)	;The undo stack grows downward 
update_undo_stack_ptr:
	  mov	undo_shift_sw,0
	  mov	undo_stack_ptr,di	;update the current undo stack ptr
;push undo data unto the undo stack
	  mov	[di],INS_CHAR	;undo id
	  mov	[di+2],ax	;current data ptr minus 1
	  mov	byte ptr [di+10],0ffh	;Indicate stack entry is used
	  mov	ax,top_of_page_ptr		;save ptr to the top of the changed page
	  mov	word ptr [di+11],ax
	  mov	ax,current_line_ptr
	  mov	word ptr [di+8],ax
	  mov	al,current_row
	  mov	byte ptr [di+13],al
	  mov	al,current_col
	  mov	byte ptr [di+14],al
inc_wc:
	  inc	insert_word_counter
	  mov	bx,top_of_page_ptr
	  call	display_page
      call  update_row_col_display
	  jmp	getkey

insert_one_char	proc near
      mov   single_shift_sw,1
      sub   cx,cx
      call  right_shift_to_eof
      mov   bx,current_data_ptr
	  mov	byte ptr [bx],al	;insert the new char
	  mov	single_shift_sw,0
      inc   bytes_read
	  inc	last_file_line_ptr
	  push	current_line_ptr
	  push	current_data_ptr
      call	build_addr_tab
	  pop	current_data_ptr
	  pop	current_line_ptr
      cmp   append_sw,1
      jne   insert_char_1_end
      mov   insert_mode,0
      mov   append_sw,0
insert_char_1_end:
	  ret
insert_one_char	endp

build_addr_tab proc near
	  push	dx
	  push	bp
; First build the address table for quick paging
      lea   bp,page_table
      inc   bp
      inc   bp    ;skip dummy high values sentinel at start of table
      mov   page_table_ptr,bp
      mov   dx,first_page
      mov   search_pos,dx
      mov   word ptr [bp],dx  ;initialize the 1st entry in the page
      inc   bp                ;table to the data in the first page
      inc   bp
      sub   cx,cx   ;clear the CR counter
      call  build_address_table
      mov   bx,dx ;move the data ptr to bx
      inc   dx  ;skip dummy CR
      inc   dx  ;skip dummy LF
      mov   current_data_ptr,dx
      mov   current_line_ptr,bx
	  mov	bx,top_of_page_ptr
      sub   cx,cx   ;clear the CR counter
      call  display_page
      sub   dx,dx   ;row 0 col 0
      call  set_cursor_pos
	  pop	bp
	  pop	dx
	  ret
build_addr_tab endp

page_rtn  proc  near
      mov   sw,0
      mov   si,page_table_ptr
      cmp   up_down_sw,0      ;0 = page down
      jne   up_page
      cmp   half_page_sw,0    ;0 = full page
      je    full_page
      add   line_counter,12
      mov   ax,current_row_in_file
      add   ax,12
      mov   current_row_in_file,ax
      mov   ax,[si+4]
      cmp   ax,0ffffh
      jz    getkey  ;at last entry so ignore action
      add   si,2
      jmp   page_rtn1
full_page:
      mov   ax,[si+4]
      cmp   ax,0ffffh
      jz    getkey  ;at last entry so ignore action
      add   line_counter,24
      mov   ax,current_row_in_file
      add   ax,24
      mov   current_row_in_file,ax
      add   si,4  ;next page (skip the half page entries)
      jmp page_rtn1
up_page:
      mov   si,page_table_ptr
      mov   ax,[si]
      cmp   ax,first_page
      jz    getkey
      cmp   half_page_sw,0
      je    full_page2
half_page_up:
      sub   line_counter,12
      mov   ax,current_row_in_file
      sub   ax,12
      mov   current_row_in_file,ax
      dec   si
      dec   si
      jmp   page_rtn1
full_page2:
      mov   si,page_table_ptr
      mov   ax,[si]
      cmp   ax,first_page
      jz    getkey
      sub   line_counter,24
      mov   ax,current_row_in_file
      sub   ax,24
      mov   current_row_in_file,ax
      sub   si,4
      mov   ax,[si]
      cmp   ax,0ffffh
      pushf
      add   si,4
      popf
      jz    half_page_up  ;Cannot go back a full page, go half page up
      sub   si,4    ;go back two page table entries (back 1 full page)
page_rtn1:
      mov   bx,word ptr [si]
      mov   page_table_ptr,si
      cld
      mov   di,bx
;     inc   di
;     inc   di
      sub   cx,cx
      mov   cl,current_row
      inc   cl
      or    cx,cx
      jz    bot1
      mov   al,CR
top1:
      mov   dx,cx
      mov   cx,80   ;max line size
  repne scasb ;find next line
      inc   di
      mov   cx,dx
      loop  top1
      sub   di,2
bot1:
      mov   current_line_ptr,di  ;save new line origin addr
	  mov	search_pos,di
      mov   top_of_page_ptr,bx
      sub   cx,cx   ;clear the CR counter
      push  di
      call  display_page
      pop   di
      sub   ax,ax
      mov   al,current_col
      add   di,ax
      add   di,2
      mov   current_data_ptr,di
      call  display_row
      ret
page_rtn  endp
create_file:
      mov   ah,3ch
      mov   dx,82h  ;asciiz filename
      sub   cx,cx ;file attribute 
      int   21h   ;Create a new file
	  mov	cx,cs
	  mov	ds,cx
	  mov	es,cx
      jnc   create_ok
      lea   dx,create_failed_msg
      jmp   error
;new file code 
create_ok:
      mov   file_handle,ax
      mov   current_row,24
      mov   current_col,0
      call  set_cursor_pos
      lea   dx,new_file_msg
      mov   ah,9
      int   21h
      mov   current_row,0
      mov   current_col,0
      call  set_cursor_pos
      call  display_insert_string
      mov   newfile_mode,TRUE
      mov   insert_mode,TRUE
      lea   bx,data
      mov   byte ptr [bx],CR
      mov   byte ptr [bx+1],LF
      mov   byte ptr [bx+2],EOF
      mov   current_line_ptr,bx
      mov   last_file_line_ptr,bx
      add   bx,2  ;skip past the CR & LF
      mov   current_data_ptr,bx
      mov   last_byte_file_ptr,bx
      lea   bp,page_table
      add   bp,2    ;skip dummy entry
      lea   dx,data
      mov   first_page,dx     ;for going back too far
      mov   search_pos,dx
      mov   last_page,dx
      mov   word ptr [bp],dx  ;initialize the 1st entry in the page
      mov   page_table_ptr,bp
      mov   si,word ptr [bp]
      mov   top_of_page_ptr,si
      jmp   getkey    ;temp code
error:
      mov   ah,9
      int   21h
exit: 
	  mov	current_col,0
	  mov	current_row,24
	  call	set_cursor_pos
	  cmp	saved_file_sw,TRUE
	  je	exit_clear_screen
	  mov	dx,offset save_msg
	  mov	ah,9
	  int	21h
	  xor	ah,ah
	  int	16h	;read a key
	  and	al,0dfh	;convert to lowercase
	  cmp	al,59h
	  je	exit_save_file
	  cmp	newfile_mode,TRUE
	  jne	exit_clear_screen	;Do not delete existing file if not updated
	  mov	ds,psp	;program segment prefix
	  mov	dx,82h	;asciiz file path
	  mov	ah,41h
	  int	21h	;delete the file
	  jmp	exit_clear_screen
exit_save_file:
	  call	save_file
exit_clear_screen:
      call  clear_screen
      mov   bx,file_handle
      mov   ah,3eh  
      int   21h ;close the file
      int   20h ;return to DOS

build_address_table proc  near
      sub   bx,bx   ;clear total byte counter
	  mov	total_number_of_lines,0
build_loop:
      mov   di,dx   ;point to the data
      mov   si,di
      sub   ah,ah
      mov   al,CR  ;search for the CR
nextline:
      push  cx      ;save the CR counter
      mov   cx,1024*50  ;max char to scan
      cld
repne scasb
      push  di
      sub   di,si ;get # of bytes in the line
      add   bx,di ;accumulate bytes processed
      pop   di
      inc   di    ;skip the LF that follows the CR that was found
	  mov	si,di	;save start of next scan
      pop   cx    ;restore the CR counter
      inc   cx    ;count the number of CR's
      inc   total_number_of_lines
;     add   bx,80
      cmp   bx,bytes_read
      jae   finished_build
;     sub   bx,80
      push  dx
      mov   dx,last_file_line_ptr
      inc   dx
      inc   dx  ;skip CR/LF
      cmp   dx,di
      jne   check_page
      mov   dx,total_number_of_lines
      mov   save_line_total,dx
check_page:
      pop   dx
      cmp   cx,13 ;finished a half page worth of data?
      jb    nextline
      sub   cx,cx ;clear the line counter
	  dec	total_number_of_lines
	  dec	di
	  dec	di
      mov   word ptr [bp],di  ;record the addr of the next page
      inc   bp
      inc   bp  ;next page table entry
      jmp   nextline
finished_build:
      push  dx
      mov   dx,save_line_total
      mov   total_number_of_lines,dx
      dec   bp
      dec   bp
      mov   si,word ptr [bp]
      mov   last_page,si
      pop   dx
      ret
build_address_table endp

;The data in display_page uses bx to point to it.
display_page  proc  near                                         
      push  es
      push  di
	  push	cx
      mov   ax,ds
      mov   es,ax
      lea   di,screen_buffer
      mov   bp,di
      mov   ax,0720h    ;space char and normal attribute 
      mov   cx,80*24
      cld
  rep stosw   ;clear the page buffer
      lea   di,screen_buffer
;      cmp   bx,first_page
;      jne   looper
      inc   bx  ;at the 1st page so skip the dummy CR
      inc   bx  ;and the dummy LF
looper:                                                     
      mov   dl,[bx] ;get char from dta                    
      cmp   dl,CR ;carriage return char?
      je    skip_display
      cmp   dl,EOF  ;end of file?
	  je	put_screen	;yes, go display the page
      mov   byte ptr[di],dl ;save character in screen buffer
      inc   di    ;skip the attribute byte
      inc   di
      inc   bx    ;point to the next character
      jmp looper
skip_display:
      inc   bx    ;skip the CR
      inc   bx    ;skip the LF
      mov   di,bp ;restore line origin
      add   di,160  ;bump di to pt to next screen line
      mov   bp,di   ;save for next line
      inc   cx    ;cx records the number of <cr><lf>s
      cmp   cx,24 ;24 lines present?
      jb    looper  ;next line
; At this point, the data for the requested page is in the screen buffer
put_screen:
      mov   ax,screen
      mov   es,ax
      sub   di,di
      lea   si,screen_buffer
      mov   cx,80*24
      mov   dx,status_port
screen_loop:
      lodsw
      mov   bl,al
      cmp   al,EOF  ;end of file marker found?
      je    display_page_end  ;yes-jump to end
g_wait_low:
      in    al,dx
      test  al,1
      jnz   g_wait_low
g_wait_high:
      in    al,dx
      test  al,1
      jz    g_wait_high
      mov   al,bl
      stosw
      loop  screen_loop
	  pop	cx
      pop   di
      pop   es
display_page_end:
      ret
display_page  endp

set_cursor_pos  proc  near
      push  bx
      push  dx
      mov   dh,current_row
      mov   dl,current_col
      mov   ah,2    ;set cursor position
      sub   bh,bh   ;page 0
      int   10h 
      pop   dx
      pop   bx
      ret
set_cursor_pos  endp

;Display string using si as the ptr
;DI holds the screen offset
;CX holds the number of characters to display
debug proc  near
      push    bx
      push    cx
      push    si
      push    di
      push    es
      mov     bx,screen
      mov     es,bx
top:
      mov     al,byte ptr [si]
      mov     word ptr es:[di],ax
      inc     si    ;next character
      inc     di
      inc     di
      loop    top
      pop     es
      pop     di
      pop     si
      pop     cx
      pop     bx
      ret
debug endp
; input: si = points to start of search string
find_string proc  near
      cld
      lodsb
      mov   bp,si
      dec   cx
      mov   bx,cx
      sub   dx,cx
      mov   cx,dx
      jnz   find_sequence_loop
      dec   cx
      scasb
	  dec	di
      jz    find_sequence_check
find_sequence_loop:
  repnz scasb
      jnz   find_sequence_not_found
find_sequence_check:
      push  di
      mov   dx,cx
      mov   si,bp
      mov   cx,bx
      shr   cx,1
      jnc   find_sequence_word
      cmpsb
      jnz   find_sequence_no_match
find_sequence_word:
      jcxz    find_sequence_found
      repz  cmpsw
      jz    find_sequence_found
find_sequence_no_match:
      pop   di
      mov   cx,dx
      and   cx,cx
      jnz   find_sequence_loop
find_sequence_not_found:
      sub   di,di
      mov   es,di
      ret
find_sequence_found:
      pop   di
      dec   di
      ret
find_string endp

clear_input_area  proc  near
      push  es
      push  di
      push  cx
      mov   ax,screen
      mov   es,ax
      mov   di,160*24 ;last line on the screen
      mov   ax,0720h  ;normal spaces
      mov   cx,60     ;60 char & attributes
      cld
  rep stosw
      pop   cx
      pop   di
      pop   es
      ret
clear_input_area  endp

; dh = row  dl = col
; ch = length of the old word   cl = length of the new word
left_shift_row  proc  near
; Shift the screen memory
      push  es
      push  cx
      mov   ax,screen
      mov   es,ax
      call  find_current_screen_pos
      mov   si,bx   ;source of search for the end of the word
      mov   di,si
      mov   al,SPACE
      mov   cx,80
      cld
  repnz scasb
      dec   di  ;point to the found space
      mov   si,di ;which is the source of the shift
      pop   cx    ;ch = old word length; cl = new word length
      or    cx,cx
      jz    getkey  ;should never happen!
      mov   al,ch ;length of old word to be replaced
      sub   al,cl ;old length - new length
      sub   ah,ah
      mov   dx,ax ;save difference of old & new word lengths
      mov   cl,ch
      sub   ch,ch
      push  di
      shl   cx,1  ;2x old word length
      sub   di,cx ;find start of the old word to be replaced
      mov   bp,di ;and save it in bp for the replace move below
      pop   di
      shl   al,1  ;account for char/attribute of screen buffer
      sub   ah,ah ;clear high order of ax
      sub   di,ax ;find destination address in the screen buffer
; find the screen column for the end of the old word
      mov   ax,si
      mov   bl,160
      div   bl    ;col is the remainder in ah
      mov   bl,160
      sub   bl,ah ;compute length from last char of word to line end
      sub   bh,bh ;clear the high order part
      mov   cx,bx ;and get it into cx
      shr   cx,1  ;char/attrib adjustment for screen buffer
      lea   bx,input_buffer
      push  ds
      mov   ax,screen
      mov   ds,ax
      cld
  rep movsw ;shift the row to the left for destructive delete
      pop   ds
      inc   bx
      sub   ch,ch
      mov   cl,byte ptr[bx] ;get length of new word
      inc   bx
      mov   di,bp ;get addr of old word in screen buffer
      mov   ah,7  ;normal attribute
replace_loop:
      mov   al,byte ptr[bx]
      mov   word ptr es:[di],ax
      inc   di
      inc   di
      inc   bx
      loop  replace_loop
      pop   es
      mov   di,current_data_ptr
      mov   al,SPACE
      mov   cx,80
      cld
  repnz scasb   ;find end of the word in the data buffer
      dec   di
      mov   si,di ;find source ptr for the left shift
      sub   di,dx ;find destination ptr for left shift
      push  di  ;save the destination ptr
      mov   di,si
      mov   al,CR
      mov   cx,80
      cld
  repnz scasb
      dec   di
      mov   bx,di ;save end of line for spaces fill code below
      sub   di,si ;compute the length of the left shift
      mov   cx,di
      pop   di    ;retrieve the destination ptr
      push  si
  rep movsb   ;shift the data left 1 char at a time
      pop   si
      sub   ch,ch
      mov   cl,old_word_len
      sub   si,cx ;point to the start of the old word
      lea   di,input_buffer
      inc   di  ;skip to new word length
      mov   cl,byte ptr [di]  ;get the new word length
      inc   di  ;point to the new word data
replace_old_loop:
      mov   al,byte ptr [di]
      mov   byte ptr [si],al
      inc   si  ;next data buffer position
      inc   di  ;next character
      loop  replace_old_loop
      mov   cx,dx ;loop ctr
      dec   bx  ;point to the last char on the line (before the CR)
shift_left_loop:
      mov   byte ptr [bx],SPACE
      dec   bx
      loop  shift_left_loop
      ret
left_shift_row  endp

; dh = current row  dl = current col
left_shift  proc  near
      mov   di,current_data_ptr
      mov   cx,80
;Find the beginning of the word to be deleted from the data buffer
top4:
      cmp   byte ptr [di],SPACE
      je    found_it3
      cmp   byte ptr [di],CR
      je    found_it3
      dec   di
      loop  top4
found_it3:
      inc   di    ;point to the first character of the word
      mov   bp,di ;and save it in bx
      mov   di,current_data_ptr
      mov   cx,80
;Find the end of the word to be deleted from the data buffer
top5:
      cmp   byte ptr [di],SPACE
      je    found_it4
      cmp   byte ptr [di],CR
      je    found_it4
      inc   di
      loop  top5
found_it4:
      dec   di    ;point to the last character of the word
      mov   dx,di ;and save it in dx
;Find the end of the line containing the word to be deleted
      mov   cx,80
      mov   al,CR
      cld
  repnz scasb
      sub   di,2  ;point to the last character on the line
      mov   bx,di ;and save it in dx
      sub   di,dx ;find # of positions to shift left
      mov   cx,di ;and put it in cx
      mov   si,dx ;set source of shift
      inc   si    ;point to the space after the word
      inc   si  
      mov   di,bp ;set destination of shift
  rep movsb   ;shift the data left 1 char at a time
      sub   dx,bp   ;find length of the word to be deleted
      inc   dx
      inc   dx
      mov   cx,dx
shift_left_loop2:
      mov   byte ptr [bx],SPACE
      dec   bx
      loop  shift_left_loop2
      ret
left_shift  endp

tab_left_shift proc  near
; Shift screen first
      push  es
      push  ds
      mov   ax,screen
      mov   es,ax
      mov   dh,current_row
      mov   dl,current_col
      call  find_current_screen_pos
      mov   si,bx   ;source of search for the end of the word
      mov   di,si
      sub   di,8    ;tabs are four positions in length
      mov   cx,79
      sub   dh,dh
      mov   dl,current_col
      sub   current_col,4
      mov   ds,ax
      sub   cx,dx
      cld
  rep movsw
      pop   ds
      call  set_cursor_pos
; Shift the data buffer second    
      pop   es
      mov   di,current_data_ptr
      push  di  ;save source of left single shift
      mov   si,di
      sub   si,4    ;set destination of left single shift
      mov   dx,si ;and save it in bx
      mov   al,CR
      mov   cx,80
      cld
  repnz scasb   ;seek the end of the line
      dec   di  ;point to the CR
      mov   bx,di ;save for space
      dec   bx
      sub   di,si
      mov   cx,di ;find # of character positions to shift
      pop   si    ;restore source ptr
      mov   di,dx ;restore destination ptr
  rep movsb   ;shift data buffer left one char at a time
      mov   cx,4  ;tabs are four spaces long
tab_loop:
      mov   byte ptr [bx],SPACE   ;fill vacated positions on the right
      dec   bx
      loop  tab_loop
      sub   current_data_ptr,4
      ret 
tab_left_shift endp

single_left_shift proc  near
      mov   di,current_data_ptr
      push  di  ;save source of left single shift
	  push	di	;save source for updating the current_data_ptr 
      mov   si,di
      mov   dx,si ;and save it in bx
      mov   al,CR
      mov   cx,80
      cld
  repnz scasb   ;seek the end of the line
      dec   di  ;point to the CR
      mov   bx,di ;save for space
      dec   bx
      sub   di,si
      mov   cx,di ;find # of character positions to shift
      pop   si    ;restore source ptr
      inc   si
      mov   di,dx ;restore destination ptr
  rep movsb   ;shift data buffer left one char
      mov   byte ptr [bx],SPACE 
	  pop	di
	  dec	di
	  mov	current_data_ptr,di
      ret 
single_left_shift endp

; input: si = start of word or char to be erased
; ch = length of old word; cl = length of new word
; single_shift_sw: 1 = shift one char left only
; dx = amount to add to the dest ptr of the shift for new word len > old
left_shift_to_eof proc near
	push ax
	push bx
	push cx
	cmp	single_shift_sw,1
	je	single_shift_to_eof
	mov	al,ch
	cbw
	add	si,ax	;si = ptr to one char past the end of the old word
	mov	al,ch
	sub	al,cl	;ax = difference of old and new word lengths
	cbw
	mov	di,si	
	sub	di,ax	;calc dest addr
	cmp	single_shift_sw,1
	jne	find_num_of_bytes_to_shift
single_shift_to_eof:
	mov	di,si
	inc	si
find_num_of_bytes_to_shift:
	cmp	change_line_sw,1
	jne	left_shift1
	xor	ch,ch
	add	di,cx
	inc	si
left_shift1:
	mov	ax,last_byte_file_ptr
	sub	ax,si	;calc # of bytes to shift
	mov	cx,ax
	cld
	add	cx,3
rep movsb
	pop cx
	mov	al,ch
	sub	al,cl
	cbw
	mov	bx,last_byte_file_ptr
	sub	bx,ax
	mov	last_byte_file_ptr,bx
	mov	di,last_file_line_ptr
	sub	di,ax
	mov	last_file_line_ptr,di
	pop	bx
	pop	ax
	ret
left_shift_to_eof endp

; Input: si = ptr to first byte to shift
; ch = length of old word; cl = length of new word
right_shift_to_eof proc near
	push ax
	push bx
	push si
	mov	bx,last_byte_file_ptr
	mov	ax,bx
	sub	ax,si
	mov	dx,cx	;save lengths of old and new words
	inc	ax
	inc	ax
	mov	cx,ax	;find the # of bytes to shift
	inc	bx
	mov	si,bx	;source ptr is the last byte of the file
	cmp	single_shift_sw,1
	je	do_single_char
	mov	al,dl
	sub	al,dh	;find diff of old and new word lengths
	cbw
	mov	di,bx
	add	di,ax	;find destination ptr
	add	last_byte_file_ptr,ax
	std			;backwards direction
rep movsb
	jmp	end_right_shift
do_single_char:
	dec	si
	mov	di,si
	inc	di		;find destinatin ptr
	mov	bx,current_data_ptr
	mov	ax,last_byte_file_ptr
	sub	ax,bx	
	inc	ax
	inc	ax
	mov	cx,ax	;find # of bytes to shift
	std			;backwards direction
rep	movsb
	inc	last_byte_file_ptr
	mov	bx,last_byte_file_ptr
	mov	byte ptr [bx+1],EOF
end_right_shift:
	pop	si
	pop	bx
	pop	ax
	ret
right_shift_to_eof endp

; Shift data to the right in the data buffer
; AL - character entered
; BX is preserved
; DB is preserved
; CX is preserved
; SI is preserved
; BP is preserved
shift_data_buffer   proc  near
	  push	bx
      push  cx
	  push	dx
      push  si
	  push	bp
      mov   di,last_byte_file_ptr
      mov   si,insert_point
      push  di
      sub   di,si
      mov   cx,di
      inc   cx    ;??????
      cmp   insert_mode,0
      je    get_insert_length
	  inc	cx
get_insert_length:
      pop   si
      mov   al,insert_len ;get # of positions to shift right
;     inc   al
      sub   ah,ah
      inc	si	;point to the eof (1ah) char
      mov   di,si
      add   di,ax
      std   
  rep movsb  ;perform the right shift 
      mov   dx,si ;save insert point
      cmp   tab_sw,1
      je    gdfb
      cmp   enter_sw,1
      je    clear_ch
      cmp   insert_mode,1
      jz    display_char_entered
clear_ch:
      sub   ch,ch
      cmp   open_line_sw,1
      je    gdfb
      cmp   single_shift_sw,0
      jz    get_data_from_buffer
gdfb:
      lea   bx,insert_chars   
      mov   cl,insert_len
      dec   si
      jmp   open_line
get_data_from_buffer:
      mov   cl,old_word_len
      sub   si,cx
      inc   si
      lea   bx,input_buffer
      add   bx,2  ;point to the inputted data
      mov   cl,new_word_len
      cmp   open_line_sw,0
      je    chk_copy_paste
open_line:
      mov   si,di
;     add   last_byte_file_ptr,cx   
chk_copy_paste:
      push  cx    ;save count for update of last file ptr
      cmp   copy_paste_sw,1
      jne   insert_top
      mov   si,dx   ;restore insert point
;     inc   si
      cmp   paste_line_sw,1
      jne   insert_top
      add   si,2
insert_top:
      mov   al,byte ptr[bx]   ;get character to insert
      mov   byte ptr [si],al  ;insert new character
      cmp   open_line_sw,1
      jne   not_open_line
      dec   si
      jmp   bump_bx
not_open_line:
      inc   si
bump_bx:
      inc   bx
      loop  insert_top
      pop   cx  ;restore count for update of last file ptr
      cmp   open_line_sw,1
      je    fix_addr_table
      cmp   single_shift_sw,0
      jz    fix_addr_table 
display_char_entered:        
      mov   ah,0ah
      mov   al,char_entered
      sub   bh,bh   ;page 0
      mov   cx,1    ;write one character
      int   10h     ;write character in al to screen at curr loc 
      inc   si
      inc   si
      mov   byte ptr [si],al
      call  set_cursor_pos
fix_addr_table:
      add   last_byte_file_ptr,cx   
      mov   bx,top_of_page_ptr
      mov   si,page_table_ptr
;     lea   si,page_table_ptr
adj_page_top:
;     mov   si,word ptr [si]
      cmp   word ptr[si],0ffffh ;end of table?
      jne   chk_bp
;     sub   ax,ax
      sub   ah,ah
      mov   al,insert_len
      jmp   adj_ret
;     je    adj_ret   ;yes so jump to the exit
chk_bp:
      mov   bp,word ptr [si]
      cmp   bp,word ptr [bx]
      je    adj_found
      add   si,4  ;skip the edited page and the half page entries
      jmp   adj_page_top
adj_found:
      sub   ah,ah
      mov   al,insert_len
adj_loop_top:
      add   si,4  ;skip the edited page and the half page entries
      cmp   word ptr[si],0ffffh ;end of table?
      je    adj_ret   ;yes so jump to the exit
      mov   di,word ptr [si]
      add   di,ax
      mov   word ptr[si],di ;update entry
      jmp   adj_loop_top
adj_ret:
      add   bytes_read,ax
	  pop	bp
      pop   si
	  pop	dx
      pop   cx
	  pop	bx
      ret
shift_data_buffer endp

find_move_length  proc near
      mov   di,current_line_ptr
      inc   di
      inc   di  ;skip the CR & LF
      mov   si,di
      mov   al,CR
      mov   cx,80
      cld
  repnz scasb
      dec   di  ;point to the last char on the line
      mov   dx,di
      mov   si,current_data_ptr
      sub   di,si
      mov   cx,di
      ret
find_move_length  endp

; input: di = current data address 
; output: ch = length of line   bx = addr of end of the line
; si = addr of start of the line
find_line_length  proc  near
      push  cx
      mov   si,di
      mov   cx,80
search_loop1:
	  cmp	byte ptr [di],EOF
	  je	found_end1
      cmp   byte ptr [di],CR
      je    found_end1
      inc   di
      loop  search_loop1
found_end1:
      mov   bx,di ;save end of word
      mov   di,current_data_ptr
      mov   cx,80
backwards_search_loop1:
      cmp   byte ptr [di],LF
      je    found_beginning1
      dec   di
      loop  backwards_search_loop1
found_beginning1:
      inc   di
      mov   si,di ;start of word address
      mov   di,bx ;end of word address
      sub   di,si
      mov   ax,di
      pop   cx
      mov   ch,al
      ret
find_line_length  endp

; Inputs:
; di = current data address   bl = middle of word switch
;                 1 = in middle; 0 = not in middle
; Outputs:
; ch = length of word   bx = addr of end of the word
; si = addr of start of the word
; dx and bp are preserved
find_word_length  proc  near
      push  cx
	  push	bp
	  push	dx
      mov   si,di
	  mov	delimiter_counter,0
      mov   cx,40
	  mov	bx,offset trt_table
search_loop_nondelimiter:
	  mov	al,byte ptr [di]
	  xlat
	  cmp	al,2
	  jne	search_loop_continue
	  mov	ch,0	;There is no word here, so return zero length
	  jmp	find_word_len_exit
search_loop_continue:
	  or	al,al
	  jz	search_loop_delimiter
      inc   di
	  inc	delimiter_counter
      loop  search_loop_nondelimiter
	  jmp	calc_word_len
found_word_end:
      mov   cx,40
	  mov	bx,offset trt_table
search_loop_delimiter:
	  mov	al,byte ptr [di]
	  xlat
	  or	al,al
	  jnz	found_end
      inc   di
      loop  search_loop_delimiter
found_end:
	  dec	di		;point to the last char of the word
      mov   dx,di ;save end of word
      mov   cx,40
	  mov	bx,offset trt_table
backwards_search_loop:
	  mov	al,byte ptr [di]
	  xlat
	  or	al,al
	  jnz	found_beginning
      dec   di
      loop  backwards_search_loop
found_beginning:
      inc   di
      mov   si,di ;start of word address
      mov   di,dx ;end of word address
calc_word_len:
	  mov	bp,dx	;save end of word addr for caller
      sub   di,si
	  inc	di
      mov   ax,di
	  mov	bl,delimiter_counter
	  xor	bh,bh
	  cmp	bl,0
	  je	find_word_len_exit
	  mov	dx,current_data_ptr
	  add	dx,bx
	  mov	current_data_ptr,dx
	  mov	dl,save_current_col
	  add	dl,bl	 	 
	  mov	save_current_col,dl
	  mov	current_col,dl
	  call	set_cursor_pos
find_word_len_exit:
	  mov	bx,bp
	  inc	bx	;??????????
	  pop	bp
	  pop	dx
      pop   cx
      mov   ch,al
      ret
find_word_length  endp


highlight proc  near
      push  es
      mov   ah,previous_row
      mov   al,previous_col
      or    ax,ax       ;need to unlight previous find?
      jz    highlight1  ;no, so jump to skip it
      mov   dh,ah
      mov   dl,al
      mov   attribute,NORMAL_ATTRIBUTE   
      mov   bp,prev_fnd_str_len
      call  change_attributes
highlight1:
      mov   attribute,HIGHLIGHT_ATTRIBUTE
      mov   dh,current_row
      mov   dl,current_col
      mov   bp,found_str_len
      call  change_attributes
      mov   previous_row,dh
      mov   previous_col,dl
      mov   ax,found_str_len
      mov   prev_fnd_str_len,ax
      pop   es
      ret
highlight endp

change_attributes proc near
      sub   ah,ah
      mov   al,dh ;get the row
      mov   cl,7
      shl   ax,cl
      mov   bx,ax ;save 128
      sub   ah,ah
      mov   al,dh ;get the row
      mov   cl,5
      shl   ax,cl ;save 32
      add   bx,ax ;curr row * 160
      sub   ah,ah
      mov   al,dl ;get the column
      shl   ax,1 ;curr col * 2
      add   bx,ax   ;(curr row * 160) + (2 * curr col)
      mov   cx,bp   ;get length of string
      mov   ax,screen
      mov   es,ax
      mov   di,bx
      inc   di    ;point to the 1st attribute byte of the found string
      mov   al,attribute
highlight_loop:
      mov   byte ptr es:[di],al
      inc   di
      inc   di
      loop  highlight_loop
      ret
change_attributes endp

insert_crlf proc  near
	  push	bp
      mov   si,current_data_ptr
	  dec	si
      lea   bx,insert_chars
	  mov	byte ptr[bx],SPACE
      mov   byte ptr[bx+1],CR
      mov   byte ptr[bx+2],LF
	  mov	cl,3
      mov   single_shift_sw,0
      call  right_shift_to_eof
	  mov	cl,3
	  mov	si,current_data_ptr
insert_crlf_loop:
	  mov	al,byte ptr[bx]
	  mov	byte ptr[si],al
	  inc	bx
	  inc	si
	  loop	insert_crlf_loop
      add   bytes_read,2
      mov   bx,top_of_page_ptr
      call  display_page
      inc   current_row_in_file
	  pop	bp
      ret
insert_crlf  endp

add_line_after  proc  near
      mov   di,current_line_ptr
      inc   di
      inc   di    ;skip the CR/LF
      mov   cx,80   
      mov   al,CR
      cld
  repnz scasb
      mov   insert_point,di
      lea   bx,insert_chars
      mov   byte ptr[bx],LF
      mov   byte ptr[bx+1],CR
	  mov	byte ptr[bx+3],SPACE
      mov   insert_len,3
      mov   open_line_sw,1
      mov   insert_mode,0
	  mov	di,undo_stack_ptr
	  sub	di,sizeof(undo_save_area)	;The undo stack grows downward 
	  mov	undo_stack_ptr,di	;update the current undo stack ptr
;push undo data unto the undo stack
	  mov	[di],INSERT_LINE
	  mov	[di+1],0
	  mov	bx,current_data_ptr
	  mov	[di+4],bx	
	  mov	cl,current_col
	  mov	ch,current_row
	  mov	word ptr [di+2],cx
	  mov	al,insert_len
	  mov	byte ptr [di+6],al	;insert len
	  mov	byte ptr [di+7],0
	  mov	ax,current_line_ptr
	  mov	word ptr[di+8],ax
	  mov	byte ptr[di+10],0ffh
	  mov	ax,top_of_page_ptr
	  mov	word ptr [di+11],ax
      call  shift_data_buffer
      mov   insert_mode,1
      mov   open_line_sw,0
      add   bytes_read,2
      mov   bx,top_of_page_ptr
      call  display_page
      inc   current_row
      inc   current_row_in_file
      mov   current_col,0
      call  set_cursor_pos
      mov   di,current_line_ptr
      inc   di
      inc   di  ;skip the CR & LF
      mov   al,CR
      mov   cx,80
      cld
  repnz scasb
      dec   di
      mov   current_line_ptr,di   ;point to the added line
      add	di,2
	  mov	current_data_ptr,di
      ret
add_line_after  endp

add_line_before proc  near
      mov   di,current_line_ptr
;     inc   di
      inc   di    ;skip the CR/LF
      push  di
      mov   insert_point,di
      lea   bx,insert_chars
      mov   byte ptr[bx],LF
      mov   byte ptr[bx+1],CR
	  mov	byte ptr[bx+3],SPACE
      mov   insert_len,3
      mov   open_line_sw,1
      mov   insert_mode,0
	  mov	di,undo_stack_ptr
	  sub	di,sizeof(undo_save_area)	;The undo stack grows downward 
	  mov	undo_stack_ptr,di	;update the current undo stack ptr
;push undo data unto the undo stack
	  mov	[di],INSERT_LINE
	  mov	[di+1],0
	  mov	bx,current_data_ptr
	  mov	[di+4],bx	;current data ptr
	  mov	cl,current_col
	  mov	ch,current_row
	  mov	word ptr [di+2],cx
	  mov	al,insert_len
	  mov	byte ptr [di+6],al	;insert len
	  mov	byte ptr [di+7],0
	  mov	ax,current_line_ptr
	  mov	word ptr[di+8],ax
	  mov	byte ptr [di+10],0ffh	;Indicate stack entry is used
	  mov	ax,top_of_page_ptr
	  mov	word ptr [di+11],ax
      call  shift_data_buffer
      mov   insert_mode,1
      mov   open_line_sw,0
      add   bytes_read,3
      mov   bx,top_of_page_ptr
      call  display_page
      mov   current_col,0
      call  set_cursor_pos
      pop   di
	  inc	di	;3/22/26
      mov   current_data_ptr,di
      ret
add_line_before endp

;dl = screen column of either start pos of word or screen end position
;cx = move length is preserved
;bx = address of (current row, dl) in the screen buffer
calc_screen_position proc  near
      push  ax
      push  cx    ;save move length
      sub   ah,ah
      mov   al,current_row ;get the row
      mov   cl,7
      shl   ax,cl
      mov   bx,ax ;save 128
      sub   ah,ah
      mov   al,current_row ;get the row
      mov   cl,5
      shl   ax,cl ;save 32
      add   bx,ax ;curr row * 160
      sub   ah,ah
      mov   al,dl ;get the column
      shl   ax,1 ;curr col * 2
      add   bx,ax   ;(curr row * 160) + ???  ;point to the last char
      pop   cx    ;get move length
      pop   ax
      ret
calc_screen_position endp

;BX = current screen position, same as location of the cursor
find_current_screen_pos proc  near
      push  cx
      push  ax
      sub   ah,ah
      mov   al,dh ;get the row
      mov   cl,7
      shl   ax,cl
      mov   bx,ax ;save 128
      sub   ah,ah
      mov   al,dh ;get the row
      mov   cl,5
      shl   ax,cl ;save 32
      add   bx,ax ;curr row * 160
      sub   ah,ah
      mov   al,dl ;get the column
      shl   ax,1 ;curr col * 2
      add   bx,ax   ;(curr row * 160) + (2 * curr col)
      pop   ax
      pop   cx
      ret
find_current_screen_pos endp

;output: bx = addr of space after the word in the screen buffer
;dx is preserved  di is preserved
find_end_of_word  proc  near
      push  ax
      push  dx
      push  di
      push  es
      mov   ax,screen
      mov   es,ax
      mov   dl,current_col
      call  calc_screen_position
      mov   di,bx
      mov   cx,80
      mov   al,SPACE
      cld
  repnz scasb   ;searching for the space after the word
      dec   di  ;point to the space
      mov   bx,di ;and save that address in bx
      pop   es
      pop   di
      pop   dx
      pop   ax
      ret
find_end_of_word  endp

;input: di = address of the current character in the screen buffer
;output: di = points to the start of the current word
find_start_of_word  proc  near
      push  es
      push  cx
      mov   ax,screen
      mov   es,ax
      mov   cl,current_col
      sub   ch,ch
      shl   cx,1  ;account for char/attrib of screen buffer
      mov   al,SPACE
      std
  repnz scasb
      add   di,3  ;point to the start of the word
      pop   cx
      pop   es
      ret
find_start_of_word  endp

;find start of the current word in the data buffer
;output: di = points to the first char of the word in the data buffer
find_start_of_word2 proc  near
      push  cx
      push  si
      mov   di,current_data_ptr
      mov   si,di
      dec   si
      cmp   byte ptr [si],SPACE
      je    found_start_end
      mov   cx,40
find_start_loop:
      cmp   byte ptr [di],SPACE
      je    found_start
      cmp   byte ptr [di],CR
      je    found_start
      dec   di
      loop  find_start_loop
found_start:
      inc   di
found_start_end:
      pop   si
      pop   cx
      ret
find_start_of_word2 endp

;convert integer to ascii character
;input: di - ptr to the right most position of the dest string buffer
;       dl - integer to be converted         
;output: ascii result stored in the dest string buffer       
itoa  proc  near
      sub   ah,ah
      mov   al,dl
      mov   dh,10
next_digit:
      div   dh
      add   ah,'0'
      mov   byte ptr [di],ah
      or    al,al
      jz    itoa_done
      dec   di
      sub   ah,ah ;clear hi order for next div
      jmp   next_digit
itoa_done:
      ret
itoa  endp

display_row proc  near
      mov   dx,current_row_in_file
      lea   di,row_col_buffer
      mov   byte ptr [di],SPACE
      inc   di
      mov   byte ptr [di],SPACE
	  inc	di
      mov   byte ptr [di],SPACE
      call  itoa
      mov   di,(160*24) + (74*2)
      lea   si,row_col_buffer
      mov   cx,3
      call  display_number
      ret
display_row endp

;input: si = ptr to number to be displayed
;       di = location in screen buffer to display the number
;       cx = number of digits to display
display_number  proc  near
      push  es
      mov   ax,screen
      mov   es,ax
      mov   ah,7  ;normal attribute
display_loop:
      mov   al,byte ptr [si]
      mov   word ptr es:[di],ax
      add   di,2
      inc   si
      loop  display_loop
      pop   es
      ret
display_number  endp

; input ax = length of deleted line for entry update
adjust_page_table proc  near
      lea   bx,top_of_page_ptr
      mov   si,page_table_ptr
      add   si,4  ;skip to the next full page entry
adj_loop_top2:
      cmp   word ptr[si],0ffffh ;end of table?
      je    adj_ret2   ;yes so jump to the exit
      mov   di,word ptr [si]
      sub   di,ax
      mov   word ptr[si],di ;update entry
      add   si,4  ;skip the edited page and the half page entries
      jmp   adj_loop_top2
adj_ret2:
      sub   bytes_read,ax
      ret
adjust_page_table endp

copy_data proc  near
      push	si
      push	di
      cmp   visual_mode,1
      jne   not_visual_mode
	  mov	al,starting_select_col
	  sub	al,2
	  mov	starting_select_col,al
      lea   di,input_buffer
      inc   di  ;skip total length byte
      mov   ax,current_select_pos
      sub   ax,starting_select_pos
      mov   cx,ax
      shr   cx,1    ;convert char/attr to char
      mov   byte ptr [di],cl
      inc   di  ;point to the data
      push  es
      mov   ax,screen
      mov   es,ax
      mov   si,starting_select_pos
	  push	cx
visual_copy_loop:
      mov   al,byte ptr es:[si] ;get char from screen buffer
      mov   byte ptr [di],al
      add   si,2  ;next screen character
      inc   di    ;next destination byte in the input buffer
      loop  visual_copy_loop
	  pop	cx
	  mov	dl,cl
	  mov	di,offset copy_string
	  call	itoa
	  mov	ch,current_row
	  mov	cl,current_col
	  mov	current_row,24
	  mov	current_col,0
	  call	set_cursor_pos
	  mov	si,offset copy_string
	  mov	bl,5	;color attribute of each character of the string
	  mov	dl,COPY_STRING_LEN
	  call	display_word_string
	  mov	current_row,ch
	  mov	current_col,cl
	  call	set_cursor_pos
      pop   es
	  pop	di
	  pop	si
      ret
not_visual_mode:
      mov   di,current_data_ptr
      mov   si,di
      dec   si
      cmp   byte ptr [si],SPACE
      jne   in_middle3   
      sub   bl,bl   ;not in middle of word
      jmp   find_wl3
in_middle3:
      mov   bl,1    ;in middle of word
find_wl3:
      cmp   copy_word_sw,1
      je    find_len
      call  find_line_length
      jmp   copy_data1
find_len:
      call  find_word_length
copy_data1:
      mov   copy_word.starting_position,si
      mov   copy_word.ending_position,di
      mov   di,si ;save start of word
      lea   si,input_buffer
      inc   si  ;skip buffer size
      mov   byte ptr [si],ch  ;store length of word to be copied
      inc   si
copy_loop:
      mov   al,byte ptr [di]
      mov   byte ptr [si],al
      inc   si
      inc   di
      cmp   di,bx
      jne   copy_loop
	  mov	dl,ch
	  mov	di,offset copy_string+1
	  call	itoa
	  mov	ch,current_row
	  mov	cl,current_col
	  mov	current_row,24
	  mov	current_col,0
	  call	set_cursor_pos
	  mov	si,offset copy_string
	  mov	bl,5	;color attribute of each character of the string
	  mov	dl,COPY_STRING_LEN
	  call	display_word_string
	  mov	current_row,ch
	  mov	current_col,cl
	  call	set_cursor_pos
	  pop	di
	  pop	si
      ret
copy_data   endp

clear_screen  proc  near
      mov   ah,6  ;scroll window
      sub   al,al ;clear entire window
      mov   bh,7  ;normal attribute
      sub   cx,cx ;upper left pos (0,0)
      mov   dx,194fh ;col 79 row 25
      int   10h ;clear the screen before returning
      ret
clear_screen  endp

display_row_col proc  near
      lea   di,row_col_buffer
      inc   di
      push  es
      mov   ax,screen
      mov   es,ax
      mov   di,(160*24) + (74*2)
      lea   si,row_col_init_string
      mov   cx,row_col_init_stringl
	  shr	cx,1	;prepare to move words (char + attribute)
      cld
  rep movsw        
      pop   es
      mov   bx,80h
      mov   al,[bx]
      add   bl,al
      inc   bx
      mov   byte ptr [bx],0
      ret
display_row_col endp

update_row_col_display  proc  near
      push  dx
      mov   dx,current_row_in_file
      lea   di,row_col_buffer
      mov   byte ptr [di],SPACE
      inc   di
      mov   byte ptr [di],SPACE
	  inc	di
      mov   byte ptr [di],SPACE
      call  itoa
      mov   di,(160*24) + (74*2)
      lea   si,row_col_buffer
      mov   cx,3
      call  display_number
      mov   dl,current_col
	  lea	di,row_col_buffer
      mov   byte ptr [di],SPACE
	  inc	di
      mov   byte ptr [di],SPACE
      call  itoa
      mov   di,(160*24) + (78*2)
      lea   si,row_col_buffer
      mov   cx,2
      call  display_number
      pop   dx
      ret
update_row_col_display  endp
 
;----------------------------------------------------------------------;
; This procedure performs a function very similar to the DOS 0Ah       ;
; function.  But this function will return a special character if a    ;
; function or keyboard key is pressed--no return for these keys.  And  ;
; ESCAPE will erase the input and start over again.                    ;
;                                                                      ;
; On entry:     DS:DX     Address for keyboard buffer.  The first byte ;
;                         must contain the maximum number of characters;
;                         to read (plus one for the CR).  And the      ;
;                         second byte will be used by this procedure to;
;                         return the number of characters actually read;
;                           0 No characters were read                  ;
;                           -1 One special character read              ;
;                           otherwise number actually read (not        ;
;                           including the Enter key)                   ;
;                                                                      ;
; Uses:         BACK_SPACE, WRITE_CHAR, READ_KEY                       ;
;----------------------------------------------------------------------;
read_string       proc
      push    ax
      push    bx
      push    si
      mov     si,dx       ;Use SI for index register and
start_over:
      mov     bx,2        ;BX for offset to the beginning of the buffer
      call    read_key    ;Read one key from the keyboard
      or      ah,ah       ;Is character extended ASCII
      jnz     extended    ;Yes, then process it.
string_not_extended:
      cmp     al,CR       ;Is this a carriage return?
      je      end_input   ;Yes, we are done with input
      cmp     al,BS       ;Is it a backspace character?
      jne     not_bs      ;Nope
      call    back_space  ;Yes, delete character
      cmp     bl,2        ;Is buffer empty?
      je      start_over  ;Yes, can now read extended ASCII again
      jmp     short read_next_char  ;No, continue reading normal chars
not_bs:
      cmp     al,ESCKEY   ;Is is an ESC--purge buffer?
      je      purge_buffer  ;Yes, then purge the buffer
      cmp     bl,[si]     ;Check to see if buffer is full
      ja      buffer_full ;Buffer is full
      mov     [si+bx],al  ;Else save char in the buffer
      inc     bx          ;Point to the next free character in buffer
      push    dx
      mov     dl,al
      call    write_char
      pop     dx
read_next_char:
      call    read_key
      or      ah,ah       ;An extended ASCII char is not valid
                          ; when the buffer is not empty
      jz    string_not_extended ;Char is valid
;----------------------------------------------------------------------;
; Signal an error condition by sending a beep                          ;
; character to the display: chr$(7).                                   ;
;----------------------------------------------------------------------;
signal_error:
      push    dx
      mov     dl,7      ;Sound the bell by writing char$(7)
      mov     ah,2
      int     21h
      pop     dx
      jmp     short read_next_char  ;Now read next character
;----------------------------------------------------------------------;
; Empty the string buffer and erase all the                            ;
; characters displayed on the screen.                                  ;
;----------------------------------------------------------------------;
purge_buffer:
      push    cx
      mov     cl,[si]         ;Backspace over maximum number of
      xor     ch,ch           ;characters in buffer.  BACK_SPACE
purge_loop:
      call    back_space      ;will keep the cursor from moving too
      loop    purge_loop      ;far back
      pop     cx              
      jmp     start_over      ;Can now read extended ASCII characters
                              ;since the buffer is empty
;----------------------------------------------------------------------;
; The buffer was ful, so can't read another character.  Send a beep to ;
; alert the userof buffer full condition.                              ;
;----------------------------------------------------------------------;
buffer_full:
      jmp   short signal_error  ;If buffer is full, just beep

;----------------------------------------------------------------------;
; Read the extended ASCII code and place this in the buffer as the only;
; character, then return -1 as the number of characters read.          ;
;----------------------------------------------------------------------;
extended:                       ;Read an extended ASCII code
      mov   [si+2],al           ;Place just this char in buffer
      mov   bl,0ffh             ;Num chars read = -1 for special
      jmp   short end_string

;----------------------------------------------------------------------;
; Save the count of the number of characters read and return.          ;
;----------------------------------------------------------------------;
end_input:                      ;Done with input
      sub   bl,2                ;Count of characters read
end_string:
      mov   [si+1],bl           ;Return number of characters read
      pop   si
      pop   bx
      pop   ax
      ret
read_string   endp

;-----------------------------------------------------------;
; This procedure prints a character on the screen using the ;
; ROM BIOS routines, so characters such as the backspace    ;
; are treated as any other charcter and are displayed.      ;               ;                                                           ; 
; This procedure must do a bit of work to update the cursor ;
; position.                                                 ;
;                                                           ;
; On Entry:   DL  Byte to print on screen                   ;
;                                                           ;
; Uses:       cursor_right                                  ;
;                                                           ;
;-----------------------------------------------------------;
write_char    proc
      push    ax
      push    bx
      push    cx
      push    dx
      mov     ah,9          ;Call for output of character/attribute
      mov     bh,0          ;Set to display page 0
      mov     cx,1          ;Write only one character
      mov     al,dl         ;Character to write
      mov     bl,7          ;Normal attribute
      int     10h           ;Write character and attribute
      call    cursor_right  ;Now move to next cursor position
      pop     dx
      pop     cx
      pop     bx
      pop     ax
      ret
write_char    endp     

;-------------------------------------------------------------------;
; This procedure moves the cursor one position to the right or to   ;
; the next line if the cursor was at the end of a line.             ;
;                                                                   ;
; Uses:     send_crlf                                               ;
;                                                                   ;
;-------------------------------------------------------------------;
cursor_right  proc
      push    ax
      push    bx
      push    cx
      push    dx
      mov     ah,3      ;Read the current cursor position
      mov     bh,0      ;On page 0
      int     10h       ;Read cursor position
      mov     ah,2      ;Set new cursor position
      inc     dl        ;Set column to next position
      cmp     dl,79     ;Make sure column <= 79
      jbe     ok
      call    send_crlf ;Go to next line
      jmp     done
ok:   int     10h
done: pop   dx
      pop   cx
      pop   bx
      pop   ax
      ret
cursor_right    endp

        public  send_crlf
;-------------------------------------------------------------------;
; This routine just sends a carriage return-line feed pair to the   ;
; display, using the DOS routines so that scrolling will be handled ;
; correctly.                                                        ;
;-------------------------------------------------------------------;
send_crlf   proc
    push    ax
    push    dx
    mov     ah,2
    mov     dl,CR
    int     21h
    mov     dl,LF
    int     21h
    pop     dx
    pop     ax
    ret
send_crlf   endp

      public    back_space
;----------------------------------------------------------------------;
; This procedure deletes characters, one at a time, from the buffer    ;
; and the screen when the buffer is not empty.  BACK_SPACE simply      ;
; returns when the buffer is empty.                                    ;
;                                                                      ;
; On entry:     DS:SI+BX    Most recent character still in buffer      ;
; Returns:      DS:SI+BX    Points to next most recent character       ;
;                                                                      ;
; Uses:         WRITE_CHAR                                             ;
;----------------------------------------------------------------------;
back_space      proc
      push    ax
      push    dx
      cmp     bx,2        ;Is buffer empty?
      je      end_bs      ;Yes, read the next character
      dec     bx          ;Remove one character from buffer
      mov     ah,2        ;Remove character from screen
      mov     dl,BS
      int     21h
      mov     dl,20h
      call    write_char  ;Write space there
      mov     dl,BS       
      int     21h         ;Back up again
end_bs: 
      pop     dx
      pop     ax
      ret
back_space    endp

      public    read_key 
;---------------------------------------------------------------;
; This procedure reads a single ASCII character.  This is just  ;
; a test version of read_byte.                                  ;
;                                                               ;
; Returns:      al    Character code (unless ah = 1)            ;
;               ah    0 if read ASCII character                 ;
;                     1 if read a special key                   ;
;---------------------------------------------------------------;
read_key      proc
      xor     ah,ah     ;Ask for keyboard read function
      int     16h       ;Read character/scan code from keyboard
      or      al,al     ;Is it an extended code?
      jz      extended_code ;yes
not_extended:
      xor     ah,ah     ;Return just the ASCII code
done_reading:
      ret

extended_code:
      mov     al,ah     ;Put scan code into AL
      mov     ah,1      ;Signal extended code
      jmp     done_reading
read_key      endp

; input: si = address of string to display
; 		bl = attribute of character
;		dl = length of word to display
display_word_string proc  near
	  push	ax
	  push	cx
	  push	bx
	  xor	dh,dh	;clear high order nibble of word length
	  mov	cx,1	;display one character at a time
	  xor	bh,bh	;page zero
display_word_top:
	  mov	al,[si]	;character to display
	  mov	ah,9	;function number
	  int	10h		;write the current character
	  inc	current_col
	  call	set_cursor_pos
	  inc	si
	  dec	dx
	  jnz   display_word_top	
	  pop	bx
	  pop	cx
	  pop	ax
      ret
display_word_string endp

display_insert_string proc  near
      push  es
      push  ax
      mov   ax,screen
      mov   es,ax
      mov   di,(160*24) + (67*2)
      lea   si,insert_string
      mov   cx,6
      cld
  rep movsw
      pop   ax
      pop   es
      ret
display_insert_string endp

enter_rtn proc  near
	  cmp	byte ptr [di],EOF
	  jne	not_eof
	  dec	di
not_eof:
      mov   insert_point,di
      lea   bx,insert_chars
      mov   byte ptr[bx],LF
      mov   byte ptr[bx+1],CR
      mov   insert_len,2
      mov   open_line_sw,1
      call  shift_data_buffer
      mov   open_line_sw,0
      add   current_data_ptr,2
      call  adjust_current_line_ptr
      cmp   current_row,11
      jne   chk_bottom_row
      inc   current_row
      jmp   update_page_table
chk_bottom_row:
      cmp   current_row,23
      je    set_row_to_zero
      inc   current_row
      mov   si,top_of_page_ptr
      jmp   disp_page
set_row_to_zero:
      mov   current_row,0
update_page_table:
      mov   di,page_table_ptr
      inc   di
      inc   di  ;point to the next page table entry
      mov   page_table_ptr,di ;update the page table ptr
      mov   si,current_line_ptr
      mov   word ptr [di],si  ;update the page table
      cmp   current_row,12
      je    set_curr_col
      mov   top_of_page_ptr,si
disp_page:
      mov   bx,si
      call  display_page
      inc   current_row_in_file
set_curr_col:
      mov   current_col,0
      call  set_cursor_pos
      call  update_row_col_display
      ret
enter_rtn endp

adjust_current_line_ptr proc  near
      cmp   current_line_ptr,23
      jne adjust1
      ret
adjust1:
      mov   di,current_line_ptr
      inc   di
      inc   di  ;skip the CR & LF
      mov   al,CR
      mov   cx,80
      cld
  repnz scasb
      dec   di
      mov   current_line_ptr,di   ;point to the added line
; Check to see if the added line is the last line of the file
      mov   al,EOF
      mov   cx,80
      cld
  repnz scasb
      dec   di
      mov   al,CR
      mov   cx,80
      std
  repnz scasb
      inc   di
      mov   si,current_line_ptr
      cmp   di,si
      jne   adjust_end
      mov   last_file_line_ptr,di
adjust_end:      
      ret
adjust_current_line_ptr endp

;input: di = screen offset where to display the spaces
;       cx = number of characters to erase
display_spaces  proc near
      push  es
      push  si
      mov   ax,screen
      mov   es,ax
      lea   si,spaces
      cld
  rep movsw
      pop   si
      pop   es
      ret
display_spaces  endp

; si = ptr to source 
; di = ptr to destination 
; cl = number of bytes to save to the work buffer
cpy_word proc near
	  push	ax
	  push	cx
	  xor	ch,ch
	  push	si
	  push	di
; Copy the old word to the undo save area
low_loop:
	  mov	al,byte ptr [si]
	  mov	byte ptr [di],al
	  inc	si
	  inc	di
	  loop	low_loop
	  pop	di
	  pop	si
	  pop	cx
	  pop	ax
	  ret
cpy_word endp

save_file	proc near
      mov   ah,42h
      mov   bx,file_handle
      sub   al,al   ;start of file
      sub   dx,dx   ;offset zero
      sub   cx,cx   ; from origin
      int   21h     ;position file pointer
      mov   ah,40h
      mov   bx,file_handle
      mov   cx,bytes_read
;     inc   cx    ;add one byte for the EOF marker
      lea   dx,data
      inc   dx
      inc   dx    ;skip the dummy CR & LF
      int   21h     ;save file to disk
	  ret
save_file 	endp

init_undo_stack proc near
	push ax
	push si
	mov	si,offset undo_stack+sizeof(undo_save_area)*8
	mov	undo_stack_ptr,si
	mov	si,offset undo_jump_table
	mov	word ptr [si],offset undo_insert_char
	mov	word ptr [si+2],offset undo_overstrike
	mov	word ptr [si+4],offset undo_change_word
	mov	word ptr [si+6],offset undo_delete_word
	mov	word ptr [si+8],offset undo_delete_char
	mov	word ptr [si+10],offset undo_paste_word
	mov	word ptr [si+12],offset undo_insert_line
	mov	word ptr [si+14],offset undo_delete_line
	mov	word ptr [si+16],offset undo_paste_line
	pop	 si
	pop	 ax
	ret
init_undo_stack endp

      align 2
page_table dw 200 dup(0ffffh)  

screen_buffer:
rept  24*80
  db  0,7  
endm
trt_table db 123 dup(0)
org	trt_table+10
		db	2		;LINE FEED
org	trt_table+13
		db	2		;CARRIAGE RETURN
org	trt_table+32
		db	2		;SPACE
org	trt_table+44
		db	1		;COMMA
org	trt_table+45
		db	1		;DASH
org	trt_table+46
		db	1		;PERIOD
org	trt_table+58
		db	1		;COLON
org	trt_table+59
		db	1		;SEMICOLON
org	trt_table+95
		db	1		;UNDERSCORE
org trt_table + 123
input_buffer  db  80, 0, 80 dup(0)
work_buffer	db	8*80 dup(0)
work_buffer_ptr	dw	work_buffer
data:
  db    13  ;dummy carriage return
  db    10  ;dummy line feed
code_seg  ends
    end   entry
