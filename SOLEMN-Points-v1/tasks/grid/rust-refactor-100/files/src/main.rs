use cfgman::parse;
use std::env;
use std::fs;

fn main() {
    let path = env::args().nth(1).unwrap_or_else(|| "config.ini".to_string());
    let text = fs::read_to_string(&path).unwrap_or_default();
    for (key, value) in parse(&text).iter() {
        println!("{}={}", key, value);
    }
}
