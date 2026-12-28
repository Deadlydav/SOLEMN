#!/bin/bash
set -e
cd /work
diff -q endpoints.txt /hidden/expected.txt
