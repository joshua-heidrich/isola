// material-helper.so, carried inside the plugin: Crystal.cpp loads it from memory

.section .rodata
.global isolaMaterialHelperStart
.balign 8
isolaMaterialHelperStart:
.incbin "src/liquid/material-helper.so"
.global isolaMaterialHelperEnd
isolaMaterialHelperEnd:

.section .note.GNU-stack,"",%progbits
