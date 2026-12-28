//! Minimal configuration manager.

#[derive(Debug, Clone, Default, PartialEq)]
pub struct Config {
    entries: Vec<(String, String)>,
}

impl Config {
    pub fn new() -> Self {
        Config { entries: Vec::new() }
    }

    pub fn len(&self) -> usize {
        self.entries.len()
    }

    pub fn is_empty(&self) -> bool {
        self.entries.is_empty()
    }

    pub fn iter(&self) -> impl Iterator<Item = (&str, &str)> {
        self.entries.iter().map(|(k, v)| (k.as_str(), v.as_str()))
    }

    pub fn get(&self, key: &str) -> Option<&str> {
        for (k, v) in &self.entries {
            if k == key {
                return Some(v.as_str());
            }
        }
        None
    }

    pub fn set(&mut self, key: &str, value: &str) {
        for entry in self.entries.iter_mut() {
            if entry.0 == key {
                entry.1 = value.to_string();
                return;
            }
        }
        self.entries.push((key.to_string(), value.to_string()));
    }

    pub fn merge(&mut self, other: &Config) {
        for (k, v) in &other.entries {
            self.set(k, v);
        }
    }

    pub fn render(&self) -> String {
        let mut out = String::new();
        for (k, v) in &self.entries {
            out.push_str(k);
            out.push('=');
            out.push_str(v);
            out.push('\n');
        }
        out
    }
}

/// Trims spaces and tabs from both ends of `s`.
fn trim(s: &str) -> &str {
    s.trim_matches(|c| c == ' ' || c == '\t')
}

/// Strips one matching pair of surrounding quotes, if present.
fn strip_quotes(v: &str) -> &str {
    let quoted = v.len() >= 2
        && ((v.starts_with('"') && v.ends_with('"')) || (v.starts_with('\'') && v.ends_with('\'')));
    if quoted {
        &v[1..v.len() - 1]
    } else {
        v
    }
}

/// Splits a raw config line into a trimmed, borrowed key/value pair.
fn parse_line(line: &str) -> Option<(&str, &str)> {
    let line = trim(line);
    if line.is_empty() {
        return None;
    }
    let first = line.as_bytes()[0];
    if first == b'#' || first == b';' {
        return None;
    }
    let idx = line.find('=')?;
    let key = trim(&line[..idx]);
    if key.is_empty() {
        return None;
    }
    let value = strip_quotes(trim(&line[idx + 1..]));
    Some((key, value))
}

/// Parses a config document into a `Config`.
pub fn parse(text: &str) -> Config {
    let mut config = Config::new();
    for raw in text.lines() {
        if raw.len() > 200 {
            continue;
        }
        if let Some((key, value)) = parse_line(raw) {
            config.set(key, value);
        }
    }
    config
}
