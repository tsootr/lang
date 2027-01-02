# What the processor does for an interrupt. The arguments of `inject` are the entry, whether there
# is an error code, the code, and how far the address is from the right one.
define inject
  set $was = (long)$sp
  set $to = (long)$pc
  set $top = $was & ~15
  set {long}($top - 8) = $ss
  set {long}($top - 16) = $was
  set {long}($top - 24) = (int)$eflags
  set {long}($top - 32) = $segment
  set {long}($top - 40) = $to + $arg3
  if $arg1
    set {long}($top - 48) = $arg2
  end
  set $sp = $top - 40 - 8 * $arg1
  set $pc = $arg0
end
define check
  set $before = $rax ^ $rbx * 3 ^ $rcx * 5 ^ $rdx * 7 ^ $rsi * 9 ^ $rdi * 11 ^ $r8 * 13
  set $before = $before ^ $r9 * 15 ^ $r10 * 17 ^ $r11 * 19 ^ (long)$rbp * 21 ^ (int)$eflags * 23
  set $rules = (int)$mxcsr
  inject $arg0 $arg1 $arg2 $arg3
  tbreak *$to if (long)$sp == $was
  continue
  set $after = $rax ^ $rbx * 3 ^ $rcx * 5 ^ $rdx * 7 ^ $rsi * 9 ^ $rdi * 11 ^ $r8 * 13
  set $after = $after ^ $r9 * 15 ^ $r10 * 17 ^ $r11 * 19 ^ (long)$rbp * 21 ^ (int)$eflags * 23
  if $before != $after || $rules != (int)$mxcsr || (long)$pc != $to
    set $changed = $changed + 1
  end
end
set $changed = 0
set $segment = $cs
