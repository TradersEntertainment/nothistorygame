#!/bin/bash
# Semt betikleri ayrışıyor mu, ozel_* parçaları kitte mi. GODOT=… arac/ayris.sh   (tam denetim: tests/parse_check.tscn, ≈ 50 s)
cd "$(dirname "$0")/../../../.." && "${GODOT:-godot}" --headless --path . res://docs/_kanit_semt/s2/arac/ayris.tscn 2>&1 | grep -E "AYRIS|Parse Error|at: GDScript" | grep -v "Could not resolve\|depended" | cut -c1-240
