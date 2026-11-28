" OnWrite.vim: Execute other command when saving a file.
"
" DEPENDENCIES:
"
" Copyright: (C) 2026 Ingo Karkat
"   The VIM LICENSE applies to this script; see ':help copyright'.
"
" Maintainer:	Ingo Karkat <ingo@karkat.de>

" Avoid installing twice or when in unsupported Vim version.
if exists('g:loaded_OnWrite') || (v:version < 700)
    finish
endif
let g:loaded_OnWrite = 1

"- configuration ---------------------------------------------------------------

if ! exists('g:OnWrite_EventIgnore')
    let g:OnWrite_EventIgnore = 'BufWritePre,BufWritePost'
endif


"- commands --------------------------------------------------------------------

command! -bang -nargs=+ -complete=command OnWritePre if ! OnWrite#Pre(<bang>0, <q-args>) | echoerr ingo#err#Get() | endif
command! -bang -nargs=+ -complete=command OnWritePost if ! OnWrite#Post(<bang>0, <q-args>) | echoerr ingo#err#Get() | endif
command! -bar OnWriteOff if ! OnWrite#Off() | echoerr ingo#err#Get() | endif
command! -bar OnWriteList if ! OnWrite#List() | echoerr ingo#err#Get() | endif
command! -bar OnWriteListAll if ! OnWrite#ListAll() | echoerr ingo#err#Get() | endif

" vim: set ts=8 sts=4 sw=4 noexpandtab ff=unix fdm=syntax :
