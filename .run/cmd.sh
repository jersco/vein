r=0; for p in testing vein ui; do echo "== $p"; ./vein test $p 2>&1 | tail -30 || r=1; done; exit $r
