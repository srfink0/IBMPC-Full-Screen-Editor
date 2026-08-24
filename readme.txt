NOTES FOR THE DOS EDITOR
========================

The ed.com editor was created to supply a full screen text editor program for the original IBM PC/XT.
It is a very simple small full screen editor.  Unlike a few text full screen editors in existence, this 
editor correctly handles the "snow issue" with the old CGA monitors.  The goal in creating this editor
was to create a full screen text editor that would use straight forward keyboard commands.  Therefore, 
there are no actions taken that require both <ctl> and <alt> keys at the same time, unlike editors such 
as EMACS. There is also an avoidance of using modes such as the command/input modes of VI/VIM, which
can be very annoying and frustrating.  Likewise, this editor does not rely on the case of the key pressed, as does VI/VIM, 
which can cause unwanted behavior.
The downside of all of this is the following:
(1) There is an input file size of around 50k, which is rather small but sufficient for small files, such as 
    programming source files.
(2) The commands that can be issued are somewhat limited.  For example, the editor can search for strings in the
     forward direction only.  The search does wrap around to the top of the file, which is helpful.
(3) The input files must be terminated by the end of file character (1Ah), instead of using the file size
    to determine the end of the file.
There is a help screen that displays the various commands that can be issued.  This screen is invoked by
    pressing the <F1> key.  It is dismissed using the <ESC> key.
There is one exception to the non-use of modes, which is the visual mode.  This mode is activated by the 
key combination <ctl><v>.  Once in this mode the arrow keys can be used to select what text is worked on. 
The source file for this editor is ed.asm and anyone using this program is completely free to modify it
and do whatever they want with it.

Obviously, this program is in the old COM format and is written in 100% assembly language (MASM). It is also 
contained in a single file (ed.asm).
Hopefully, someone will get something out of this project.  It sure was fun creating it, and although it was 
tested quite a lot, there probably are a few remaining "bugs" in it that require correction!

