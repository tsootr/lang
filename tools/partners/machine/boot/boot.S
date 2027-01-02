# Starts a program for `none-x64` in QEMU. The emulator loads this file in
# 32-bit mode (multiboot). It turns on 64-bit mode, copies the program to its
# place, and jumps to it. The test sets these numbers:
#
#   IMAGE_AT, IMAGE_SIZE, ZERO_SIZE   where the image goes, its size, and how
#                                     many zeros are behind it
#   ENTRY, START                      its first instruction, and its start value
#   TRAPS                             1: a trap after every instruction, which
#                                     overwrites the memory below the stack
#                                     pointer. The start value is then the
#                                     address of the number of traps.
.code32
.section .text
.align 4
.long 0x1BADB002, 0, -0x1BADB002
.globl _start
_start:
  cld
  mov $stack, %esp
  # The first 4 GiB of the memory are at their own address, in pages of 2 MiB.
  # The first 2 GiB are at the top of the address space too.
  mov $pdpt, %eax
  or $3, %eax
  mov %eax, pml4
  mov $pd, %eax
  or $3, %eax
  mov $pdpt, %edi
  mov $4, %ecx
1: mov %eax, (%edi)
  add $4096, %eax
  add $8, %edi
  loop 1b
  mov $high, %eax
  or $3, %eax
  mov %eax, pml4 + 511 * 8
  mov $pd, %eax
  or $3, %eax
  mov %eax, high + 510 * 8
  add $4096, %eax
  mov %eax, high + 511 * 8
  mov $pd, %edi
  mov $0x83, %eax
  xor %edx, %edx
  mov $2048, %ecx
2: mov %eax, (%edi)
  mov %edx, 4(%edi)
  add $0x200000, %eax
  add $8, %edi
  loop 2b
  # The program: its image, and zeros behind it.
  mov $image, %esi
  mov $IMAGE_AT, %edi
  mov $IMAGE_SIZE, %ecx
  rep movsb
  mov $ZERO_SIZE, %ecx
  xor %eax, %eax
  rep stosb
  # SSE2, the large addresses, and 64-bit mode.
  mov %cr4, %eax
  or $0x620, %eax
  mov %eax, %cr4
  mov %cr0, %eax
  and $~4, %eax
  or $2, %eax
  mov %eax, %cr0
  mov $pml4, %eax
  mov %eax, %cr3
  mov $0xC0000080, %ecx
  rdmsr
  or $0x100, %eax
  wrmsr
  mov %cr0, %eax
  or $0x80000000, %eax
  mov %eax, %cr0
  lgdt gdtr
  ljmp $8, $long
.code64
long:
  mov $16, %eax
  mov %eax, %ds
  mov %eax, %es
  mov %eax, %ss
  movabs $ENTRY, %rax
.if TRAPS
  mov $trap, %ecx
  mov %cx, idt+16(%rip)
  movw $8, idt+18(%rip)
  movw $0x8E00, idt+20(%rip)
  shr $16, %ecx
  mov %cx, idt+22(%rip)
  lidt idtr(%rip)
  mov $traps, %edi
  mov $stack, %esp
  pushq $0x102
  popfq
  jmp *%rax
trap:
  # What the processor saved is already below the stack pointer.
  push %rdi
  push %rcx
  push %rax
  incq traps(%rip)
  lea -1024(%rsp), %rdi
  mov $128, %ecx
  mov $0x5A5A5A5A5A5A5A5A, %rax
  rep stosq
  pop %rax
  pop %rcx
  pop %rdi
  iretq
.else
  mov $START, %edi
  jmp *%rax
.endif
.align 8
gdt: .quad 0, 0x00AF9A000000FFFF, 0x00CF92000000FFFF
gdtr: .word 23
  .long gdt
idtr: .word 31
  .long idt, 0
image: .incbin "image.bin"
.bss
.align 4096
pml4: .skip 4096
pdpt: .skip 4096
pd: .skip 16384
high: .skip 4096
idt: .skip 32
traps: .skip 8
.skip 4096
stack:
