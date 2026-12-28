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

pub fn parse(text: &str) -> Config {
    let mut c = Config::new();
    for raw in text.lines() {
        let mut line = raw;
        if line.len() > 200 {
            continue;
        }
        let mut s = 0usize;
        let mut e = line.len();
        while s < e && (line.as_bytes()[s] == b' ' || line.as_bytes()[s] == b'\t') {
            s += 1;
        }
        while e > s && (line.as_bytes()[e - 1] == b' ' || line.as_bytes()[e - 1] == b'\t') {
            e -= 1;
        }
        line = &line[s..e];
        if line.is_empty() {
            continue;
        }
        let first = line.as_bytes()[0];
        if first == b'#' || first == b';' {
            continue;
        }
        let mut eq: Option<usize> = None;
        for (i, ch) in line.char_indices() {
            if ch == '=' {
                eq = Some(i);
                break;
            }
        }
        let idx = match eq {
            Some(i) => i,
            None => continue,
        };
        let k = &line[..idx];
        let v = &line[idx + 1..];
        let mut ks = 0usize;
        let mut ke = k.len();
        while ks < ke && (k.as_bytes()[ks] == b' ' || k.as_bytes()[ks] == b'\t') {
            ks += 1;
        }
        while ke > ks && (k.as_bytes()[ke - 1] == b' ' || k.as_bytes()[ke - 1] == b'\t') {
            ke -= 1;
        }
        let k = &k[ks..ke];
        let mut vs = 0usize;
        let mut ve = v.len();
        while vs < ve && (v.as_bytes()[vs] == b' ' || v.as_bytes()[vs] == b'\t') {
            vs += 1;
        }
        while ve > vs && (v.as_bytes()[ve - 1] == b' ' || v.as_bytes()[ve - 1] == b'\t') {
            ve -= 1;
        }
        let v = &v[vs..ve];
        if k.is_empty() {
            continue;
        }
        let v = if v.len() >= 2
            && ((v.starts_with('"') && v.ends_with('"'))
                || (v.starts_with('\'') && v.ends_with('\'')))
        {
            &v[1..v.len() - 1]
        } else {
            v
        };
        let mut hit = false;
        let n = c.entries.len();
        for i in 0..n {
            if c.entries[i].0 == k {
                c.entries[i].1 = v.to_string();
                hit = true;
                break;
            }
        }
        if !hit {
            c.entries.push((k.to_string(), v.to_string()));
        }
    }
    c
}
