set +e
./vein test gallery; a=$?
./vein test gallery --on web; b=$?
exit $((a+b))
