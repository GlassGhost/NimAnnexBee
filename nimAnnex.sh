#!/usr/bin/env bash
#
# Permission is hereby granted, free of charge, to any person
# obtaining a copy of this software and associated documentation
# files (the "Software"), to deal in the Software without
# restriction, including without limitation the rights to use, copy,
# modify, merge, publish, distribute, sublicense, and/or sell copies
# of the Software, and to permit persons to whom the Software is
# furnished to do so.
#
# The above copyright notice and this permission notice shall be
# included in all copies or substantial portions of the Software.
# 
# THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND,
# EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF
# MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND
# NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT
# OWNER(S) BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY,
# WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
# OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER
# DEALINGS IN THE SOFTWARE.
#
#######################################################################
utcupdate() { utc=$(date -u "+%Y.%m.%dT%H.%M.%SZ"); } #UTC Time (filename safe)
utcupdate
owd="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )" #Path to THIS script.

cd "$owd"

# Create the directory structure
mkdir -p annexb

# 1. Create a c2nim configuration file to filter out C noise
# This prevents c2nim from crashing on GCC/Clang specific extensions
cat << 'EOF' > annexb.c2nim
#def __attribute__(x)
#def __restrict
#def __inline
#def __extension__
#def __const const
#def __BEGIN_DECLS
#def __END_DECLS
#def __THROW
#def __nonnull(x)
#def __wur
EOF

# 2. Define the list of headers based on Annex B
# We exclude complex.h and tgmath.h as they were commented out in the source
HEADERS=(
    "assert" "ctype" "errno" "fenv" "float" "inttypes" 
    "limits" "locale" "math" "setjmp" "signal" "stdarg" 
    "stdbool" "stddef" "stdint" "stdio" "stdlib" "string" 
    "time" "wchar" "wctype"
)

# Temporary file for gcc -M
TEMP_C="temp.c"

# 3. Generate individual modules
for header in "${HEADERS[@]}"; do
    echo "Processing <$header.h>..."
    
    # Create temp C file with include
    echo "#include <$header.h>" > "$TEMP_C"
    
    # Find the full path to the header using gcc -M
    HEADER_PATH=$(gcc -M "$TEMP_C" 2>/dev/null | grep -oE "/nix/store/[^ ]*/include/$header\.h")
    
    # Clean up temp file
    rm -f "$TEMP_C"
    
    if [ -z "$HEADER_PATH" ]; then
        echo "Error: Could not find path to <$header.h>. Ensure gcc is installed and headers are available."
        continue
    fi
    
    # Run c2nim with the discovered path
    # --header: wraps functions with {.importc, header: "<header.h>".}
    # --prefix: helps avoid name collisions
    c2nim --header --out:annexb/$header.nim annexb.c2nim "$HEADER_PATH"
done

# 4. Generate the special iso646 module manually 
# Since it's mostly defines like 'and' and 'or'
cat << 'EOF' > annexb/iso646.nim
# Manual mapping for iso646.h
template `and`*(a, b: untyped): untyped = a and b
template `or`*(a, b: untyped): untyped = a or b
template `not`*(a: untyped): untyped = not a
template `not_eq`*(a, b: untyped): untyped = a != b
EOF

# 5. Generate the master annexb.nim file
echo "Generating master annexb.nim..."
cat << 'EOF' > annexb.nim
# Master Annex B Module
import annexb/assert as `assert`; export `assert`
import annexb/ctype as ctype; export ctype
import annexb/errno as errno; export errno
import annexb/fenv as fenv; export fenv
import annexb/float as `float`; export `float`
import annexb/inttypes as inttypes; export inttypes
import annexb/iso646 as iso646; export iso646
import annexb/limits as limits; export limits
import annexb/locale as locale; export locale
import annexb/math as math; export math
import annexb/signal as signal; export signal
import annexb/stdbool as stdbool; export stdbool
import annexb/stddef as stddef; export stddef
import annexb/stdint as stdint; export stdint
import annexb/stdio as stdio; export stdio
import annexb/stdlib as stdlib; export stdlib
import annexb/string as string; export string
import annexb/time as `time`; export `time`
import annexb/wchar as wchar; export wchar
import annexb/wctype as wctype; export wctype
EOF

# removed parts of langauge that aren't explici libraries functions or named types
# import annexb/setjmp as setjmp; export setjmp
# import annexb/stdarg as stdarg; export stdarg


echo "Done! You can now use 'import annexb' and call 'annexb.stdlib.malloc()'."
