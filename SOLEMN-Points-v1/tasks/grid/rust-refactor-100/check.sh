#!/bin/bash
cd /work
#!/usr/bin/env bash
set -euo pipefail
cd /work

grep -q 'fn parse_line' src/lib.rs || { echo "FAIL: parse_line helper missing"; exit 1; }
grep -q 'fn trim' src/lib.rs || { echo "FAIL: trim helper missing"; exit 1; }

body=$(awk '/^pub fn parse\(/{f=1} f{print} f&&/^}/{exit}' src/lib.rs | wc -l)
if [ "$body" -gt 14 ]; then
  echo "FAIL: parse() is still $body lines long"
  exit 1
fi

slices=$( { grep -o 'as_bytes()' src/lib.rs || true; } | wc -l )
if [ "$slices" -gt 3 ]; then
  echo "FAIL: byte-slicing still duplicated ($slices occurrences)"
  exit 1
fi

mkdir -p tests
cat > tests/hidden.rs <<'RUST'
use cfgman::{parse, Config};

#[test]
fn basic_pairs() {
    let c = parse("a=1\nb = 2\n  c  =  3  \n");
    assert_eq!(c.get("a"), Some("1"));
    assert_eq!(c.get("b"), Some("2"));
    assert_eq!(c.get("c"), Some("3"));
    assert_eq!(c.len(), 3);
}

#[test]
fn comments_and_blanks() {
    let c = parse("\n# comment\n; another\na=1\n   \n");
    assert_eq!(c.len(), 1);
    assert_eq!(c.get("a"), Some("1"));
}

#[test]
fn last_wins() {
    let c = parse("k=1\nk=2\nk=3\n");
    assert_eq!(c.len(), 1);
    assert_eq!(c.get("k"), Some("3"));
}

#[test]
fn quotes_stripped() {
    let c = parse("a=\"hello world\"\nb='x y'\nc=\"unterminated\nd=ab\n");
    assert_eq!(c.get("a"), Some("hello world"));
    assert_eq!(c.get("b"), Some("x y"));
    assert_eq!(c.get("c"), Some("\"unterminated"));
    assert_eq!(c.get("d"), Some("ab"));
}

#[test]
fn skips_long_lines() {
    let long = format!("big={}\n", "x".repeat(300));
    let c = parse(&format!("a=1\n{}b=2\n", long));
    assert_eq!(c.len(), 2);
    assert_eq!(c.get("big"), None);
}

#[test]
fn skips_lines_without_eq_and_empty_keys() {
    let c = parse("nokey\n=value\na=1\n");
    assert_eq!(c.len(), 1);
    assert_eq!(c.get("a"), Some("1"));
}

#[test]
fn merge_and_render() {
    let mut a = parse("x=1\ny=2\n");
    let b = parse("y=20\nz=30\n");
    a.merge(&b);
    assert_eq!(a.get("y"), Some("20"));
    assert_eq!(a.render(), "x=1\ny=20\nz=30\n");
}

#[test]
fn set_updates_in_place() {
    let mut c = Config::new();
    c.set("a", "1");
    c.set("b", "2");
    c.set("a", "9");
    assert_eq!(c.len(), 2);
    assert_eq!(c.get("a"), Some("9"));
    assert_eq!(c.render(), "a=9\nb=2\n");
}
RUST

cargo test --offline --quiet

