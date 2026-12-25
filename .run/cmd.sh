brew install llvm lld >/dev/null 2>&1; export BLOOD_CC="$(brew --prefix llvm)/bin/clang" PATH="$(brew --prefix lld)/bin:$PATH"; sh scripts/saving/run.sh web firefox
