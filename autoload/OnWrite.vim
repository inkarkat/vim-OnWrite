" OnWrite.vim: Execute other command when saving a file.
"
" DEPENDENCIES:
"   - ingo-library.vim plugin
"
" Copyright: (C) 2026 Ingo Karkat
"   The VIM LICENSE applies to this script; see ':help copyright'.
"
" Maintainer:	Ingo Karkat <ingo@karkat.de>

function! OnWrite#EnsureAutocmd( shouldExistAlready )
    if exists('#OnWrite#BufWritePre#<buffer>') && exists('#OnWrite#BufWritePost#<buffer>')
	return  | " Don't define twice.
    elseif a:shouldExistAlready && &verbose > 0
	call ingo#msg#WarningMsg('OnWrite: Need to redefine the autocmds as they got lost (:setlocal nobuflisted causes that)')
    endif

    augroup OnWrite
	autocmd! * <buffer>
	" Only execute when the buffer is written with its original name, not via
	" :write /somewhere/else.txt; we can find out via <afile>.

	if exists('b:OnWritePre') && ! empty(b:OnWritePre)
	    autocmd BufWritePre <buffer> nested
	    \   if ! exists('g:OnWrite#Working') && expand('<afile>') ==# expand('%') |
	    \       try |
	    \           let g:OnWrite#Working = 1 |
	    \           let g:OnWrite#SaveEventIgnore = &eventignore | let &eventignore = g:OnWrite_EventIgnore |
	    \           for g:OnWrite#Object in b:OnWritePre |
	    \               if !! g:OnWrite#Object.bang != !! v:cmdbang | continue | endif |
	    \               try |
	    \                   execute g:OnWrite#Object.command |
	    \               catch /^Vim\%((\a\+)\)\=:/ |
	    \                   call ingo#msg#VimExceptionMsg() |
	    \                   sleep 1 |
	    \               catch /^OnWrite:/ |
	    \                   call ingo#msg#CustomExceptionMsg('OnWrite') |
	    \                   sleep 1 |
	    \               endtry |
	    \           endfor |
	    \       finally |
	    \           let &eventignore = g:OnWrite#SaveEventIgnore |
	    \           unlet g:OnWrite#Object g:OnWrite#SaveEventIgnore g:OnWrite#Working |
	    \           call OnWrite#EnsureAutocmd(1) |
	    \       endtry |
	    \   endif
	endif

	if exists('b:OnWritePost') && ! empty(b:OnWritePost)
	    autocmd BufWritePost <buffer> nested
	    \   if ! exists('g:OnWrite#Working') && expand('<afile>') ==# expand('%') |
	    \       try |
	    \           let g:OnWrite#Working = 1 |
	    \           let g:OnWrite#SaveEventIgnore = &eventignore | let &eventignore = g:OnWrite_EventIgnore |
	    \           for g:OnWrite#Object in b:OnWritePost |
	    \               if !! g:OnWrite#Object.bang != !! v:cmdbang | continue | endif |
	    \               try |
	    \                   execute g:OnWrite#Object.command |
	    \               catch /^Vim\%((\a\+)\)\=:/ |
	    \                   call ingo#msg#VimExceptionMsg() |
	    \                   sleep 1 |
	    \               catch /^OnWrite:/ |
	    \                   call ingo#msg#CustomExceptionMsg('OnWrite') |
	    \                   sleep 1 |
	    \               endtry |
	    \           endfor |
	    \       finally |
	    \           let &eventignore = g:OnWrite#SaveEventIgnore |
	    \           unlet g:OnWrite#Object g:OnWrite#SaveEventIgnore g:OnWrite#Working |
	    \           call OnWrite#EnsureAutocmd(1) |
	    \       endtry |
	    \   endif
	endif
	" Use try...catch to prevent the first command error from cancelling all further
	" command executions.
	" To avoid that the error message is overwritten by subsequent successful
	" command executions (and their potentially triggered autocmds), wait for a
	" second. The user can recall the error with :messages later.

	" Clear the autocmds, as they survive when the :bdelete'd buffer is
	" revived via :buffer.
	" Note: netrw temporarily clears 'buflisted' during its operation (on
	" :write scp://hostname/path); that also triggers the BufDelete event,
	" even though the buffer eventually remains active. To prevent the
	" removal of our autocmds, add a condition on this plugin not being
	" working.
	" Note: When BufDelete is fired, the current buffer isn't necessarily
	" the one where the event was defined on. Need to explicitly encode the
	" buffer number in the action to target the same buffer.
	execute "autocmd BufDelete <buffer> if ! exists('g:OnWrite#Working') | execute 'autocmd! OnWrite * <buffer=" . bufnr('') . ">' | endif"
    augroup END
endfunction

function! OnWrite#Off()
    unlet! b:OnWritePre b:OnWritePost

    try
	execute 'autocmd! OnWrite * <buffer>'
	return 1
    catch /^Vim\%((\a\+)\)\=:E216:/ " E216: No such group or event
	call ingo#err#Set('No command executions defined for this buffer')
	return 0
    endtry
endfunction

function! OnWrite#Pre( bang, command )
    if ! exists('b:OnWritePre') | let b:OnWritePre = [] | endif
    return OnWrite#Add(b:OnWritePre, a:bang, a:command)
endfunction
function! OnWrite#Post( bang, command )
    if ! exists('b:OnWritePost') | let b:OnWritePost = [] | endif
    return OnWrite#Add(b:OnWritePost, a:bang, a:command)
endfunction
function! OnWrite#Add( where, bang, command )
    let l:object = { 'command': a:command, 'bang': a:bang }

    let l:idx = index(
    \   map(
    \       copy(a:where),
    \       'v:val.command'
    \   ),
    \   a:command
    \)
    if l:idx == -1
	call add(a:where, l:object)
    elseif a:where[l:idx] ==# l:object
	call ingo#msg#WarningMsg('Command already defined: ' . a:command)
    else
	let a:where[l:idx] = l:object
	call ingo#msg#StatusMsg(printf('Updated to trigger on :write%s now: %s', (a:bang ? '!' : ''), a:command))
    endif

    call OnWrite#EnsureAutocmd(0)

    return 1
endfunction

function! s:ToString( sigil, object )
    return (a:object.bang ? '!' : ' ') . a:sigil . ' ' . a:object.command
endfunction
function! s:ToStrings( sigil, objects )
    return map(copy(a:objects), 's:ToString(a:sigil, v:val)')
endfunction
function! OnWrite#List()
    let l:hasCommands = 0
    if exists('b:OnWritePre')
	echo join(s:ToStrings('[', b:OnWritePre), "\n")
	let l:hasCommands = 1
    endif
    if exists('b:OnWritePost')
	echo join(s:ToStrings(']', b:OnWritePost), "\n")
	let l:hasCommands = 1
    endif
    if ! l:hasCommands
	call ingo#err#Set('No command executions defined for this buffer')
    endif
    return l:hasCommands
endfunction
function! s:ListBuf( bufNr, varName, sigil ) abort
    let l:onWrite = getbufvar(a:bufNr, a:varName)
    if ! empty(l:onWrite)
	echo printf('%3d  "%s" ->', a:bufNr, bufname(a:bufNr))
	echo '        ' . join(s:ToStrings(a:sigil, l:onWrite), "\n        ")
	return 1
    endif
    return 0
endfunction
function! OnWrite#ListAll()
    let l:isFound = 0
    for l:bufNr in range(1, bufnr('$'))
	let l:isFound += s:ListBuf(l:bufNr, 'OnWritePre', '[')
	let l:isFound += s:ListBuf(l:bufNr, 'OnWritePost', ']')
    endfor
    if ! l:isFound
	call ingo#err#Set('No command executions defined')
	return 0
    endif
    return 1
endfunction

" vim: set ts=8 sts=4 sw=4 noexpandtab ff=unix fdm=syntax :
