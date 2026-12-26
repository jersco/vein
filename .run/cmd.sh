a=0; ./vein test pkg/board || a=1; ./vein test pkg/testing || a=1; ./vein test pkg/ui || a=1; ./vein test pkg/vein || a=1; exit $a
