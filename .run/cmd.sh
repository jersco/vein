r=0; ./vein test gallery 2>&1 | tail -40 || r=1; ./vein test gallery --on web 2>&1 | tail -30 || r=1; exit $r
